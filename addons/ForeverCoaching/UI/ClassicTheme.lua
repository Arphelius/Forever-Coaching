local CreateFrame = ForeverCoaching and ForeverCoaching.CreateLocalizedFrame or CreateFrame
local FC=ForeverCoaching
local unpack=unpack or table.unpack
local Theme={};FC.ClassicTheme=Theme
local root='Interface\\AddOns\\ForeverCoaching\\Media\\ClassicTheme\\'
-- One set of sizes for the dashboard, following SimGear Forever's panel: a slim two-row
-- header (title row, then tabs sized to their text), one toolbar row per page, and
-- translucent panels so the background shows while text sits on darker strips.
Theme.METRICS={
 width=820,height=560,gutter=8,headerHeight=71,tabHeight=21,buttonHeight=20,
 pageTop=-10,toolbarTop=-32,documentTop=-60,pagePadding=14,
 contentAlpha=.43,readingAlpha=.82,
}
function Theme:IsAlliance()
 return UnitFactionGroup and UnitFactionGroup('player')=='Alliance'
end
function Theme:Palette(copper,alliance)
 if self:IsAlliance() then return alliance end
 return copper
end
Theme.MUTED=Theme:Palette({.85,.83,.78},{.76,.83,.92})
local sharedTheme=setmetatable({IsAlliance=function()return false end,MUTED={.85,.83,.78}},{__index=Theme})
function Theme:ForFrame(frame)
 while frame do
  if frame.sharedFactionStyle then return sharedTheme end
  frame=frame.GetParent and frame:GetParent()
 end
 return self
end
-- Widen a button to its label. GetStringWidth can be 0 before the font is ready
-- (and is absent in tests), so fall back to an estimate from the text length.
function Theme:FitButton(button,minimum,padding)
 local label=button.caption or (button.GetFontString and button:GetFontString())
 local width=label and label.GetStringWidth and label:GetStringWidth()
 if type(width)~='number' or width<=0 then
  local text=(label and label.GetText and label:GetText()) or (button.GetText and button:GetText()) or ''
  width=#tostring(text)*7
 end
 button:SetWidth(math.max(minimum or 64,math.ceil(width)+(padding or 24)))
 return button
end
-- A row of widgets placed left to right from their actual widths, so translated
-- labels never push one control on top of the next.
function Theme:Toolbar(parent,y,x)
 local row={parent=parent,y=y,x=x or self.METRICS.pagePadding,widgets={},
  maxRight=self.METRICS.width-2*self.METRICS.gutter-self.METRICS.pagePadding}
 function row:Add(widget,gap,fit)
  if fit then Theme:FitButton(widget,fit) end
  self.widgets[#self.widgets+1]={widget=widget,gap=gap or 6}
  self:Layout()
  return widget
 end
 -- The flexible widget (a picker that cuts its label with "...") gives up width
 -- when the row would run past the content panel, e.g. with longer translations.
 function row:SetFlexible(widget,minimum)self.flex=widget;self.flexWidth=widget:GetWidth();self.flexMinimum=minimum or 120;self:Layout()end
 function row:Layout()
  if self.flex then self.flex:SetWidth(self.flexWidth) end
  for pass=1,2 do
   local offset=self.x
   for index,entry in ipairs(self.widgets) do
    if index>1 then offset=offset+entry.gap end
    local widget=entry.widget
    widget:ClearAllPoints();widget:SetPoint('TOPLEFT',self.parent,'TOPLEFT',offset,self.y)
    offset=offset+(widget:GetWidth() or 0)
   end
   self.right=offset
   if pass==2 or not self.flex or offset<=self.maxRight then break end
   self.flex:SetWidth(math.max(self.flexMinimum,self.flexWidth-(offset-self.maxRight)))
  end
 end
 return row
end
function Theme:Artwork(frame,alpha)
 if not frame.classicArtwork then
  -- BackdropTemplate paints an opaque background above negative BACKGROUND
  -- sublayers. Keep the art above that fill and below content and text.
  local texture=frame:CreateTexture(nil,'BORDER',nil,-2)
  texture:SetPoint('TOPLEFT',5,-5);texture:SetPoint('BOTTOMRIGHT',-5,5)
  texture:SetTexture(root..'ClassicBackdrop.tga');frame.classicArtwork=texture
 end
 frame.classicArtwork:SetAlpha(alpha or .30)
end
function Theme:CopperSurface(frame,alpha,height)
 if not frame.copperSurface then
  local texture=frame:CreateTexture(nil,'BORDER',nil,-1)
  texture:SetPoint('TOPLEFT',1,-1)
  if height then texture:SetPoint('TOPRIGHT',-1,-1);texture:SetHeight(height)
  else texture:SetPoint('BOTTOMRIGHT',-1,1) end
  frame.alliancePatina=self:IsAlliance()
  texture:SetTexture(root..(frame.alliancePatina and 'AlliancePatina.tga' or 'CopperPatina.tga'))
  frame.copperSurface=texture
 end
 frame.copperSurface:SetAlpha(alpha or .74)
end
-- Controls. One vocabulary on every tab: tabs read as tabs (text + gold underline),
-- dropdowns as dropdowns (field + arrow), buttons as flat bordered buttons. No red
-- panel-button template, so the controls stay small next to the background art.
local WHITE='Interface\\Buttons\\WHITE8X8'
local copperColors={fill={.06,.05,.035,.88},edge={.42,.33,.20},hover={1,.76,.32},gold={1,.76,.32},text={.9,.89,.85}}
local allianceColors={fill={.035,.060,.115,.92},edge={.34,.46,.65},hover={.75,.89,1},gold={.66,.84,1},text={.89,.94,1}}
function Theme:Colors()
 return self:Palette(copperColors,allianceColors)
end
local function flat(frame)
 if not frame.SetBackdrop then return end
 frame:SetBackdrop({bgFile=WHITE,edgeFile=WHITE,edgeSize=1})
 local c=Theme:ForFrame(frame):Colors();frame:SetBackdropColor(unpack(c.fill));frame:SetBackdropBorderColor(c.edge[1],c.edge[2],c.edge[3],1)
end
local function edge(frame)
 if not frame.SetBackdropBorderColor then return end
 local colors=Theme:ForFrame(frame):Colors()
 local c=frame.themeHover and not frame.themeStaticHover and colors.hover or ((frame.themeSelected or frame.themeArrow and frame.themeOpen) and colors.gold or colors.edge)
 frame:SetBackdropBorderColor(c[1],c[2],c[3],1)
end
local function hover(frame)
 frame:HookScript('OnEnter',function(self)self.themeHover=true;edge(self)end)
 frame:HookScript('OnLeave',function(self)self.themeHover=false;edge(self)end)
end
-- Restyle an existing BackdropTemplate button flat (kept for pages that build their own).
function Theme:Button(button)
 flat(button);hover(button)
 return button
end
function Theme:NewButton(parent,label,minimum)
 local b=CreateFrame('Button',nil,parent,'BackdropTemplate')
 b:SetHeight(self.METRICS.buttonHeight)
 b:SetNormalFontObject('GameFontHighlightSmall');b:SetHighlightFontObject('GameFontHighlightSmall');b:SetDisabledFontObject('GameFontDisableSmall')
 flat(b);hover(b)
 b:SetText(label or '')
 if minimum~=false then self:FitButton(b,minimum or 48,18) end
 return b
end
-- Selected (or primary) buttons get a gold border and gold label.
function Theme:SetSelected(button,selected)
 button.themeSelected=selected and true or false;edge(button)
 local label=button.GetFontString and button:GetFontString()
 if label and label.SetTextColor then local c=self:Colors();label:SetTextColor(unpack(selected and c.gold or c.text)) end
end
function Theme:OutlineOnHover(button)
 for _,side in ipairs({'TOP','BOTTOM','LEFT','RIGHT'}) do
  local line=button:CreateTexture(nil,'HIGHLIGHT')
  line:SetColorTexture(.74,1,.87,1)
  if side=='TOP' or side=='BOTTOM' then
   line:SetPoint(side..'LEFT');line:SetPoint(side..'RIGHT');line:SetHeight(3)
  else
   line:SetPoint('TOP'..side);line:SetPoint('BOTTOM'..side);line:SetWidth(3)
  end
 end
end
function Theme:OutlineOnHover(button)
 for _,side in ipairs({'TOP','BOTTOM','LEFT','RIGHT'}) do
  local line=button:CreateTexture(nil,'HIGHLIGHT')
  line:SetColorTexture(.74,1,.87,1)
  if side=='TOP' or side=='BOTTOM' then
   line:SetPoint(side..'LEFT');line:SetPoint(side..'RIGHT');line:SetHeight(3)
  else
   line:SetPoint('TOP'..side);line:SetPoint('BOTTOM'..side);line:SetWidth(3)
  end
 end
end
function Theme:Tab(parent,label)
 local b=self:NewButton(parent,label,false)
 b:SetHeight(self.METRICS.tabHeight)
 local glow=b:CreateTexture(nil,'HIGHLIGHT');glow:SetAllPoints(b);glow:SetTexture(WHITE);glow:SetVertexColor(unpack(self:Palette({1,.85,.5,.07},{.72,.87,1,.12})))
 b.underline=b:CreateTexture(nil,'ARTWORK');b.underline:SetTexture(WHITE);b.underline:SetVertexColor(unpack(self:Colors().gold))
 b.underline:SetPoint('BOTTOMLEFT',2,1);b.underline:SetPoint('BOTTOMRIGHT',-2,1);b.underline:SetHeight(2);b.underline:Hide()
 self:SelectTab(b,false)
 self:FitButton(b,32,12)
 return b
end
function Theme:SelectTab(tab,selected)
 self:SetSelected(tab,selected)
 tab.underline:SetShown(selected)
 local fill=selected and self:Palette({.27,.155,.065,.97},{.125,.23,.37,.98})
  or self:Palette({.115,.078,.045,.94},{.065,.105,.17,.95})
 tab:SetBackdropColor(unpack(fill))
end
-- A dropdown field: value left-aligned and cut with "...", arrow at the right.
function Theme:Dropdown(parent,width,copper)
 local b=self:NewButton(parent,' ',false)
 b:SetWidth(width or 160);b.themeArrow=true
 if copper~=false then self:CopperSurface(b,.92);edge(b) end
 local label=b:GetFontString()
 if label and label.ClearAllPoints then
  label:ClearAllPoints();label:SetPoint('LEFT',b,'LEFT',8,0);label:SetPoint('RIGHT',b,'RIGHT',-22,0)
  label:SetJustifyH('LEFT');label:SetWordWrap(false)
 end
 b.arrow=b:CreateTexture(nil,'OVERLAY');b.arrow:SetTexture('Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Up')
 b.arrow:SetSize(16,16);b.arrow:SetPoint('RIGHT',b,'RIGHT',-3,0)
 return b
end
function Theme:SetOpen(dropdown,open)dropdown.themeOpen=open and true or false;edge(dropdown)end
-- A pop-up list under a control, always above the dashboard's panels.
function Theme:Menu(owner,width)
 local menu=CreateFrame('Frame',nil,owner,'BackdropTemplate')
 menu:SetPoint('TOPLEFT',owner,'BOTTOMLEFT',0,-2);menu:SetSize(width or owner:GetWidth() or 160,10)
 menu:SetFrameStrata('FULLSCREEN_DIALOG');menu:EnableMouse(true)
 flat(menu);if menu.SetBackdropColor then menu:SetBackdropColor(unpack(self:Palette({.035,.03,.02,.98},{.025,.044,.085,.98}))) end
 menu:Hide()
 return menu
end
-- Joined choices (Published / Custom, Dungeons / Leveling / Raids / PvP); the selected one is gold.
function Theme:Segmented(parent,labels,choose,copper,size)
 local theme=self
 local group=CreateFrame('Frame',nil,parent);group.buttons={}
 local height=size and size.height or self.METRICS.buttonHeight
 local x=0
 for index,label in ipairs(labels) do
  local b=self:NewButton(group,label,56)
  if size then
   b:SetHeight(height)
   b:GetFontString():SetFont('Fonts\\FRIZQT__.TTF',size.fontSize,'')
   if FC.Localization then FC.Localization:RefreshWidget(b) end
   self:FitButton(b,56,size.padding)
  end
  if copper then self:CopperSurface(b) end
  b:SetPoint('TOPLEFT',group,'TOPLEFT',x,0);x=x+(b:GetWidth() or 56)-1
  b:SetScript('OnClick',function()group:Select(index);if choose then choose(index)end end)
  group.buttons[index]=b
 end
 group:SetSize(x+1,height)
 function group:Select(selected)
  self.selected=selected
  for index,b in ipairs(self.buttons) do
   local active=index==selected
   theme:SetSelected(b,active)
   if copper then theme:CopperSurface(b,active and .87 or .68) end
   if active and b.SetFrameLevel then b:SetFrameLevel((group:GetFrameLevel() or 1)+2) end
  end
 end
 return group
end
-- Shared document layout: measure wrapped text at the viewport's actual width,
-- and keep all overflow inside a scrollable, opaque reading panel.
local readingStyles={
 book={panel={.80,.67,.47,1},border={.42,.25,.12,1},fill={.43,.24,.10,.06},accent={.49,.29,.16,.48},
  title={.25,.12,.065},ink={.19,.11,.065},muted={.32,.21,.13},warning={.52,.18,.10}},
 legacy={panel={.24,.145,.078,.86},border={.65,.43,.23,1},fill={.17,.104,.06,.72},accent={.87,.64,.36,.72},
  title={1,.83,.58},ink={.92,.87,.82},muted={.83,.77,.70},warning={1,.62,.39}},
 faction={panel={0,0,0,0},border={.53,.36,.20,1},fill={.18,.115,.067,.91},accent={.75,.52,.26,.86},
  title={1,.83,.57},ink={.94,.88,.79},muted={.83,.76,.65},warning={1,.69,.47}},
 papyrus={panel={.79,.67,.46,.99},border={.43,.30,.16,1},fill={.49,.32,.15,.10},accent={.42,.26,.11,.60},
  title={.25,.13,.045},ink={.18,.11,.06},muted={.31,.20,.10},warning={.48,.14,.07}},
}
local allianceReadingStyles={
 book={panel={.67,.77,.88,1},border={.28,.42,.63,1},fill={.17,.30,.49,.10},accent={.23,.40,.63,.56},
  title={.075,.16,.32},ink={.06,.12,.24},muted={.13,.24,.41},warning={.28,.16,.43}},
 legacy={panel={.10,.17,.29,.91},border={.34,.50,.72,1},fill={.06,.11,.21,.82},accent={.50,.70,.92,.78},
  title={.75,.88,1},ink={.90,.95,1},muted={.72,.81,.93},warning={.91,.77,1}},
 faction={panel={0,0,0,0},border={.31,.46,.67,1},fill={.08,.15,.27,.91},accent={.46,.65,.88,.86},
  title={.75,.88,1},ink={.90,.95,1},muted={.72,.81,.93},warning={.91,.77,1}},
 papyrus={panel={.69,.76,.80,.99},border={.33,.46,.57,1},fill={.25,.38,.49,.14},accent={.20,.35,.47,.57},
  title={.09,.19,.28},ink={.08,.15,.23},muted={.18,.28,.38},warning={.32,.15,.33}},
}
local reportStyle={panel={.045,.105,.093,1},border={.44,.63,.67,1},fill={.065,.16,.135,.97},accent={.62,.83,.76,1},
 title={.78,.93,.84},ink={.93,.96,.90},muted={.72,.83,.77},warning={1,.77,.53}}
local bronzeReportStyle=setmetatable({border={.66,.47,.29,1},accent={.80,.65,.41,1}},{__index=reportStyle})
function Theme:ReadingStyle(kind)
 if kind=='report' then return self:Palette(bronzeReportStyle,reportStyle) end
 return self:Palette(readingStyles,allianceReadingStyles)[kind]
end
function Theme:DressReportJournal(panel,catalog)
 local style=self:ReadingStyle('report')
 panel:SetBackdrop({bgFile=WHITE,edgeFile=WHITE,edgeSize=3})
 panel:SetBackdropColor(unpack(style.panel))
 panel:SetBackdropBorderColor(unpack(style.border))
 local mist=panel:CreateTexture(nil,'BORDER',nil,-2)
 mist:SetPoint('TOPLEFT',4,-4);mist:SetPoint('BOTTOMRIGHT',-4,4)
 mist:SetTexture(root..'JadeMistJournal.tga')
 if catalog then mist:SetTexCoord(.31,.69,0,1) end
 mist:SetAlpha(catalog and .60 or .80)
 for _,side in ipairs({'TOP','BOTTOM'}) do
  local rule=panel:CreateTexture(nil,'BORDER')
  local y=side=='TOP' and -5 or 5
  rule:SetPoint(side..'LEFT',5,y);rule:SetPoint(side..'RIGHT',-5,y)
  rule:SetHeight(1);rule:SetColorTexture(style.accent[1],style.accent[2],style.accent[3],.66)
 end
end
function Theme:AlliancePaper(frame)
 if self:IsAlliance() then self:CopperSurface(frame,.23) end
end
function Theme:DressLessonBook(book)
 local function sheet(layer,left,top,right,bottom,r,g,b)
  local texture=book:CreateTexture(nil,'BACKGROUND',nil,layer)
  texture:SetPoint('TOPLEFT',book,'TOPLEFT',left,top)
  texture:SetPoint('BOTTOMRIGHT',book,'BOTTOMRIGHT',right,bottom)
  texture:SetColorTexture(r,g,b,1)
 end
 -- A leather cover, page block and a clean writing surface. The staggered
 -- margins expose the leaves at the right and along the foot of the book.
 sheet(-7,0,0,0,0,unpack(self:Palette({.24,.13,.065},{.14,.20,.30})))
 sheet(-6,2,-2,-2,2,.48,.29,.135)
 sheet(-5,5,-4,-4,4,.64,.43,.235)
 sheet(-4,7,-4,-7,7,.79,.57,.34)
 sheet(-3,9,-4,-9,9,.68,.46,.25)
 sheet(-2,11,-4,-12,12,.87,.72,.48)
 local grain=book:CreateTexture(nil,'BACKGROUND',nil,-1)
 grain:SetPoint('TOPLEFT',book,'TOPLEFT',11,-4)
 grain:SetPoint('BOTTOMRIGHT',book,'BOTTOMRIGHT',-12,12)
 grain:SetTexture(root..'CopperPatina.tga')
 grain:SetDesaturated(true);grain:SetAlpha(.13)
 local function shade(side,width,alpha)
  local texture=book:CreateTexture(nil,'BACKGROUND')
  if side=='LEFT' then
   texture:SetPoint('TOPLEFT',book,'TOPLEFT',11,-4)
   texture:SetPoint('BOTTOMLEFT',book,'BOTTOMLEFT',11,12);texture:SetWidth(width)
  elseif side=='RIGHT' then
   texture:SetPoint('TOPRIGHT',book,'TOPRIGHT',-12,-4)
   texture:SetPoint('BOTTOMRIGHT',book,'BOTTOMRIGHT',-12,12);texture:SetWidth(width)
  elseif side=='TOP' then
   texture:SetPoint('TOPLEFT',book,'TOPLEFT',11,-4)
   texture:SetPoint('TOPRIGHT',book,'TOPRIGHT',-12,-4);texture:SetHeight(width)
  else
   texture:SetPoint('BOTTOMLEFT',book,'BOTTOMLEFT',11,12)
   texture:SetPoint('BOTTOMRIGHT',book,'BOTTOMRIGHT',-12,12);texture:SetHeight(width)
  end
  texture:SetColorTexture(.39,.17,.055,alpha*.42)
  if texture.SetGradient and CreateColor then
   local dark=CreateColor(.39,.17,.055,alpha)
   local clear=CreateColor(.39,.17,.055,0)
   local reverse=side=='RIGHT' or side=='TOP'
   texture:SetGradient((side=='LEFT' or side=='RIGHT') and 'HORIZONTAL' or 'VERTICAL',
    reverse and clear or dark,reverse and dark or clear)
  end
 end
 shade('LEFT',39,.55);shade('RIGHT',29,.37)
 shade('TOP',28,.34);shade('BOTTOM',31,.38)
end
local function dressPapyrus(panel,style)
 panel:SetBackdrop(nil)
 local sheet=panel:CreateTexture(nil,'BACKGROUND')
 sheet:SetAllPoints(panel)
 sheet:SetTexture(root..'ProfessionsPapyrus.tga')
 if Theme:ForFrame(panel):IsAlliance() then
  sheet:SetDesaturated(true)
  sheet:SetVertexColor(.80,.90,1)
 end
 -- Break up the interior with silt flecks. Keep their opacity below the ink.
 local flecks={}
 for i=1,82 do
  local dust=panel:CreateTexture(nil,'BORDER')
  dust:SetColorTexture(style.ink[1],style.ink[2],style.ink[3],.09+(i%5)*.045)
  dust:SetSize(i%3+1,i%7==0 and 2 or 1)
  local depth=33+(i*61)%286
  dust:SetPoint('TOPLEFT',43+(i*137)%640,-depth)
  flecks[i]={texture=dust,depth=depth}
 end
 return sheet,flecks
end

local function addPapyrusRoll(doc,parent,top,inset,sheet,flecks,style)
 local panel,scroll=doc.panel,doc.scroll
 local opening,closedHeight=.64,40
 local current,desired,travel=0,0,0
 local turning=false
 local rows={}
 local alliance=Theme:ForFrame(panel):IsAlliance()
 for i=1,16 do
  local t=(i-.5)/16
  local arc=math.sqrt(1-(2*t-1)^2)
  local highlight=.62+.37*arc+.10*math.exp(-((t-.68)*8)^2)
  local strip=panel:CreateTexture(nil,'OVERLAY')
  strip:SetTexture(root..'ProfessionsPapyrus.tga')
  strip:SetTexCoord(.09,.91,.14+t*.09,.14+(t+.0625)*.09)
  if alliance then strip:SetDesaturated(true) end
  strip:SetVertexColor(highlight*(alliance and .80 or 1),highlight*(alliance and .90 or 1),highlight)
  local caps={}
  for j=1,2 do
   local cap=panel:CreateTexture(nil,'OVERLAY',nil,1)
   local shade=j==1 and .71 or .96
   cap:SetColorTexture(style.border[1]*shade,style.border[2]*shade,style.border[3]*shade,1)
   caps[j]=cap
  end
  rows[i]={strip=strip,caps=caps,arc=arc}
 end
 local function fullHeight()
  return math.max(190,parent:GetHeight()+top-14)
 end
 local function setOpening(value)
  current=value
  local height=fullHeight()
  local visible=closedHeight+(height-closedHeight)*value
  local radius=18-11*value
  local rowHeight=2*radius/#rows
  panel:SetPoint('BOTTOMRIGHT',-inset,14+height-visible)
  sheet:SetTexCoord(0,1,0,visible/height)
  sheet:SetShown(value>.008)
  scroll:SetShown(visible>104)
  for _,fleck in ipairs(flecks) do fleck.texture:SetShown(value>.008 and fleck.depth<visible-18) end
  for i,row in ipairs(rows) do
   local inset=16+(1-row.arc)*radius*.85
   local y=2+(i-1)*rowHeight
   local strip=row.strip
   strip:ClearAllPoints()
   strip:SetPoint('BOTTOMLEFT',panel,'BOTTOMLEFT',inset,y)
   strip:SetPoint('BOTTOMRIGHT',panel,'BOTTOMRIGHT',-inset,y)
   strip:SetHeight(rowHeight+.1)
   strip:SetAlpha(math.min(1,(1-value)*8))
   for j,cap in ipairs(row.caps) do
    local side=j==1 and 'LEFT' or 'RIGHT'
    local direction=j==1 and 1 or -1
    cap:ClearAllPoints()
    cap:SetPoint('BOTTOM'..side,panel,'BOTTOM'..side,direction*inset,y)
    cap:SetSize(math.max(.3,row.arc*radius*.52),rowHeight+.1)
    cap:SetAlpha(math.min(1,(1-value)*8))
   end
  end
 end
 local function animate(target,duration,after)
  local from,elapsed=current,0
  panel:SetScript('OnUpdate',function(_,delta)
   elapsed=elapsed+delta
   local t=math.min(1,elapsed/duration)
   setOpening(from+(target-from)*t*t*(3-2*t))
   if t==1 then
    panel:SetScript('OnUpdate',nil)
    if after then after() end
   end
  end)
 end
 function doc:OpenPapyrus(draw)
  turning=true
  travel,desired=0,opening
  setOpening(0)
  draw()
  animate(opening,.38,function()turning=false end)
 end
 function doc:TurnPapyrus(draw)
  turning=true
  animate(0,.22,function()self:OpenPapyrus(draw)end)
 end
 local function reveal(offset)
  if turning then return end
  travel=math.max(0,offset)
  -- Scale the remaining roll to the distance through this document.
  local distance=math.max(100,doc.content:GetHeight()-(fullHeight()-79))
  local target=opening+(1-opening)*math.min(1,travel/distance)
  if target~=desired then
   desired=target
   animate(target,.16)
  end
 end
 function doc:ScrollPapyrus(delta)
  if turning then return end
  local offset=scroll:GetVerticalScroll() or 0
  local moved=offset-delta*40
  local maximum=math.max(0,doc.content:GetHeight()-scroll:GetHeight())
  scroll:SetVerticalScroll(math.max(0,math.min(maximum,moved)))
  if delta>0 then
   reveal(moved<=0 and 0 or travel-delta*40)
  elseif delta<0 then
   reveal(offset>=maximum and math.max(moved,travel-delta*40) or moved)
  end
 end
 scroll:HookScript('OnVerticalScroll',function(_,offset)
  if offset>travel then reveal(offset) end
 end)
 panel:HookScript('OnHide',function()panel:SetScript('OnUpdate',nil)end)
 setOpening(0)
end

function Theme:SetPapyrusTitle(label,size)
 if not label:SetFont(root..'CaesarDressing-Regular.ttf',size,'') then
  label:SetFont('Fonts\\MORPHEUS.TTF',size,'')
 end
 label:SetShadowColor(0,0,0,0)
end
function Theme:ScrollBar(parent,scroll)
 local bar=CreateFrame('Slider',nil,parent,'BackdropTemplate')
 bar:SetPoint('TOPLEFT',scroll,'TOPRIGHT',5,-2);bar:SetPoint('BOTTOMLEFT',scroll,'BOTTOMRIGHT',5,2)
 bar:SetWidth(10);bar:SetOrientation('VERTICAL')
 bar:SetBackdrop({bgFile=WHITE,edgeFile=WHITE,edgeSize=1})
 bar:SetBackdropColor(unpack(self:Palette({.09,.06,.035,1},{.04,.08,.16,1})))
 bar:SetBackdropBorderColor(unpack(self:Palette({.52,.36,.18,1},{.32,.49,.72,1})))
 local thumb=bar:CreateTexture(nil,'OVERLAY')
 thumb:SetSize(10,27);thumb:SetColorTexture(unpack(self:Palette({.78,.56,.25,1},{.49,.68,.91,1})));bar:SetThumbTexture(thumb)
 bar:SetMinMaxValues(0,0)
 bar:SetScript('OnValueChanged',function(_,value)
  if scroll:GetVerticalScroll()~=value then scroll:SetVerticalScroll(value) end
 end)
 scroll:SetScript('OnVerticalScroll',function(_,value)bar:SetValue(value)end)
 scroll:SetScript('OnScrollRangeChanged',function(_,_,range)
  bar:SetMinMaxValues(0,range);bar:SetValue(scroll:GetVerticalScroll());thumb:SetShown(range>0)
 end)
 thumb:Hide()
 return bar
end
function Theme:Document(parent,top,kind)
 local theme=self
 local style=self:ReadingStyle(kind)
 local panel=CreateFrame('Frame',nil,parent,'BackdropTemplate')
 local inset=kind=='book' and 72 or kind=='papyrus' and 32 or 14
 panel:SetPoint('TOPLEFT',inset,top);panel:SetPoint('BOTTOMRIGHT',-inset,kind=='book' and 34 or 14)
 panel:SetBackdrop({bgFile='Interface\\Buttons\\WHITE8X8',edgeFile='Interface\\Buttons\\WHITE8X8',edgeSize=1})
 panel:SetBackdropColor(unpack(self:Palette({.035,.028,.02,self.METRICS.readingAlpha},{.025,.048,.093,self.METRICS.readingAlpha})))
 panel:SetBackdropBorderColor(unpack(self:Palette({.24,.19,.12,1},{.23,.35,.53,1})))
 if style then
  panel:SetBackdropColor(unpack(style.panel));panel:SetBackdropBorderColor(unpack(style.border))
 end
 if kind=='faction' then panel:SetBackdropBorderColor(0,0,0,0) end
 if kind=='report' then self:DressReportJournal(panel) end
 local useBronzeScroll=kind=='legacy' or kind=='faction' or kind=='papyrus' or kind=='report'
 local scroll=CreateFrame('ScrollFrame',nil,panel,not useBronzeScroll and 'UIPanelScrollFrameTemplate' or nil)
 local gutter=kind=='book' and 54 or kind=='papyrus' and 59 or 16
 local pagePadding=kind=='papyrus' and 40 or 20
 scroll:SetPoint('TOPLEFT',gutter,-pagePadding)
 scroll:SetPoint('BOTTOMRIGHT',kind=='book' and -50 or kind=='papyrus' and -59 or -30,kind=='papyrus' and 39 or 16)
 if scroll.SetClipsChildren then scroll:SetClipsChildren(true) end
 local content=CreateFrame('Frame',nil,scroll);content:SetSize(480,1);scroll:SetScrollChild(content)
 if useBronzeScroll then self:ScrollBar(panel,scroll) end
 local sheet,flecks
 if kind=='papyrus' then
  sheet,flecks=dressPapyrus(panel,style)
 elseif kind=='book' then
  self:AlliancePaper(panel)
  local shade=panel:CreateTexture(nil,'BORDER')
  shade:SetPoint('TOPLEFT',11,-2);shade:SetPoint('BOTTOMRIGHT',-2,2)
  shade:SetTexture(WHITE)
  if shade.SetGradient and CreateColor then
   shade:SetGradient('HORIZONTAL',CreateColor(unpack(self:Palette({.56,.32,.13,.16},{.18,.32,.52,.16}))),CreateColor(unpack(self:Palette({1,.91,.70,.21},{.86,.94,1,.21}))))
  else shade:SetVertexColor(unpack(self:Palette({1,.91,.70,.12},{.86,.94,1,.12}))) end
  local spine=panel:CreateTexture(nil,'BORDER')
  spine:SetTexture(WHITE);spine:SetVertexColor(unpack(self:Palette({.44,.24,.12,.34},{.16,.30,.51,.34})))
  spine:SetPoint('TOPLEFT',2,-2);spine:SetPoint('BOTTOMLEFT',2,2);spine:SetWidth(8)
  local edge=panel:CreateTexture(nil,'BORDER')
  edge:SetTexture(WHITE);edge:SetVertexColor(unpack(self:Palette({.98,.87,.64,.45},{.85,.93,1,.45})))
  edge:SetPoint('TOPLEFT',10,-2);edge:SetPoint('BOTTOMLEFT',10,2);edge:SetWidth(1)
  local binding=panel:CreateTexture(nil,'BORDER')
  binding:SetTexture(WHITE);binding:SetVertexColor(unpack(self:Palette({.31,.16,.08,.28},{.10,.22,.41,.28})))
  binding:SetPoint('TOPLEFT',33,-2);binding:SetPoint('BOTTOMLEFT',33,2);binding:SetWidth(3)
  for i=1,3 do
   local leaf=panel:CreateTexture(nil,'BORDER')
   leaf:SetTexture(WHITE);leaf:SetVertexColor(unpack(self:Palette({.38,.22,.11,.26},{.16,.29,.47,.26})))
   leaf:SetPoint('TOPRIGHT',-i*3,-2);leaf:SetPoint('BOTTOMRIGHT',-i*3,2);leaf:SetWidth(1)
  end
 elseif kind=='legacy' then
  local patina=panel:CreateTexture(nil,'BORDER',nil,-3)
  patina:SetPoint('TOPLEFT',2,-2);patina:SetPoint('BOTTOMRIGHT',-2,2);patina:SetTexture(WHITE)
  if patina.SetGradient and CreateColor then
   patina:SetGradient('VERTICAL',CreateColor(unpack(self:Palette({.075,.038,.019,.8},{.025,.055,.12,.8}))),CreateColor(unpack(self:Palette({.71,.46,.23,.30},{.36,.55,.82,.30}))))
  else patina:SetVertexColor(unpack(self:Palette({.43,.25,.12,.18},{.26,.44,.70,.18}))) end
  self:Artwork(panel,.14)
  if self:IsAlliance() then self:CopperSurface(panel,.24) end
  for i=1,52 do
   local speck=panel:CreateTexture(nil,'BORDER')
   local tint=self:Palette({.88,.66,.38},{.66,.84,1})
   speck:SetTexture(WHITE);speck:SetVertexColor(tint[1],tint[2],tint[3],.12+(i%4)*.032)
   speck:SetSize(i%5==0 and 2 or 1,1)
   if i%2==0 then speck:SetPoint('TOPLEFT',8+(i*113)%725,-6-(i*17)%18)
   else speck:SetPoint('BOTTOMLEFT',8+(i*113)%725,6+(i*17)%18) end
  end
 end
 local doc={panel=panel,scroll=scroll,content=content,rows={},pool={},used=0,dividers={},groups={},groupCount=0,style=kind}
 function doc:Layout()
  local width=math.max(180,(self.scroll:GetWidth() or 0)>0 and self.scroll:GetWidth() or (parent:GetWidth() or 560)-76)
  self.layoutWidth=width
  self.content:SetWidth(width)
  local offset,dividerCount=0,0
  for _,row in ipairs(self.rows) do
   if row.title and offset>0 then
    offset=offset+10;dividerCount=dividerCount+1
    local divider=self.dividers[dividerCount]
    if not divider then divider=self.content:CreateTexture(nil,'BACKGROUND');divider:SetTexture(WHITE);divider:SetVertexColor(unpack(theme:Palette({.55,.43,.24,.3},{.46,.63,.85,.3})));self.dividers[dividerCount]=divider end
    divider:ClearAllPoints();divider:SetPoint('TOPLEFT',0,-offset+6);divider:SetSize(width,1);divider:Show()
   end
   local widget=row.widget;widget:ClearAllPoints();widget:SetPoint('TOPLEFT',0,-offset);widget:SetWidth(width)
   local height=row.height or row.measureWidget and widget:GetHeight()
   if row.tiles then
    local columns=width>=630 and 3 or width>=420 and 2 or 1
    local tileWidth=(width-(columns-1)*10)/columns
    height=0
    for first=1,row.tiles,columns do
     local rowHeight=0
     for i=first,math.min(first+columns-1,row.tiles)do
      local tile=widget.tiles[i]
      tile:SetWidth(tileWidth);tile.heading:SetWidth(tileWidth-24);tile.body:SetWidth(tileWidth-24)
      local titleHeight=math.max(18,tile.heading:GetStringHeight())
      tile.body:ClearAllPoints();tile.body:SetPoint('TOPLEFT',12,-30-titleHeight)
      rowHeight=math.max(rowHeight,42+titleHeight+tile.body:GetStringHeight())
     end
     for i=first,math.min(first+columns-1,row.tiles)do
      local tile=widget.tiles[i]
      tile:ClearAllPoints();tile:SetPoint('TOPLEFT',(i-first)*(tileWidth+10),-height);tile:SetHeight(rowHeight)
     end
     height=height+rowHeight+10
    end
    widget:SetHeight(height)
   elseif row.meter then
    widget.heading:SetWidth(width-28)
    local top=12+math.max(20,widget.heading:GetStringHeight())+8
    for i,bar in ipairs(widget.meterRows)do if i<=#row.meter then
     bar:ClearAllPoints();bar:SetPoint('TOPLEFT',14,-top-(i-1)*27);bar:SetSize(width-28,25)
     bar.fill:SetWidth(math.max(1,(width-28)*row.meter[i].share/100))
     bar.name:SetWidth((width-28)*.48);bar.value:SetWidth((width-28)*.51)
    end end
    height=top+#row.meter*27+10;widget:SetHeight(height)
   elseif row.group then
    widget.heading:SetWidth(width-28);widget.body:SetWidth(width-28)
    local titleHeight=math.max(20,widget.heading:GetStringHeight())
    widget.body:ClearAllPoints();widget.body:SetPoint('TOPLEFT',14,-12-titleHeight-10)
    height=12+titleHeight+10+math.max(20,widget.body:GetStringHeight())+14
    widget:SetHeight(height)
   end
   offset=offset+(height or math.max(20,widget:GetStringHeight()))+(row.title and 8 or 12)
  end
  for i=dividerCount+1,#self.dividers do self.dividers[i]:Hide() end
  self.content:SetHeight(math.max(1,offset))
 end
 function doc:Reset()self.rows={};self.used=0;self.groupCount=0 end
 function doc:Group(title,body,large)
  self.groupCount=self.groupCount+1
  local group=self.groups[self.groupCount]
  if not group then
   -- Plain frames and textures avoid extra templates and button states.
   group=CreateFrame('Frame',nil,self.content)
   local fill=group:CreateTexture(nil,'BACKGROUND');fill:SetAllPoints(group);fill:SetTexture(WHITE);fill:SetVertexColor(unpack(theme:Palette({.065,.052,.035,1},{.043,.075,.14,1})))
   if kind~='book' and kind~='legacy' and kind~='papyrus' and kind~='report' then theme:CopperSurface(group,.74,38) end
   local edge=group:CreateTexture(nil,'BORDER');edge:SetTexture(WHITE);edge:SetPoint('TOPLEFT');edge:SetPoint('BOTTOMLEFT');edge:SetWidth(2);edge:SetVertexColor(unpack(theme:Palette({.65,.49,.24,1},{.35,.53,.77,1})))
   group.heading=group:CreateFontString(nil,'OVERLAY','GameFontNormalLarge');group.heading:SetPoint('TOPLEFT',14,-12);group.heading:SetTextColor(unpack(theme:Palette({1,.79,.4},theme:Colors().gold)))
   group.body=group:CreateFontString(nil,'OVERLAY','GameFontHighlight');group.body:SetTextColor(.82,.84,.86)
   if style then
    fill:SetVertexColor(unpack(style.fill));edge:SetVertexColor(unpack(style.accent))
    group.heading:SetTextColor(unpack(style.title));group.body:SetTextColor(unpack(style.ink))
    if kind=='papyrus' then
     edge:ClearAllPoints();edge:SetPoint('TOPLEFT',group,'TOPLEFT',8,0);edge:SetPoint('TOPRIGHT',group,'TOPRIGHT',-8,0);edge:SetHeight(1)
     Theme:SetPapyrusTitle(group.heading,22)
     group.body:SetShadowColor(0,0,0,0)
    elseif kind=='book' then
     edge:ClearAllPoints();edge:SetPoint('BOTTOMLEFT',group,'BOTTOMLEFT',14,1);edge:SetPoint('BOTTOMRIGHT',group,'BOTTOMRIGHT',-14,1);edge:SetHeight(1)
    elseif kind=='legacy' then
     edge:ClearAllPoints();edge:SetPoint('TOPLEFT',group,'TOPLEFT',0,0);edge:SetPoint('TOPRIGHT',group,'TOPRIGHT',0,0);edge:SetHeight(1)
     local node=group:CreateTexture(nil,'ARTWORK')
     node:SetTexture(WHITE);node:SetVertexColor(unpack(style.accent));node:SetSize(6,6)
     node:SetPoint('TOPLEFT',4,-13);node:SetRotation(math.pi/4)
    end
   end
   for _,label in ipairs({group.heading,group.body}) do
    label:SetWordWrap(true);label:SetJustifyH('LEFT');label:SetJustifyV('TOP');if label.SetNonSpaceWrap then label:SetNonSpaceWrap(true) end
    if label.SetSpacing then label:SetSpacing(2) end
   end
   self.groups[self.groupCount]=group
  end
  for _,bar in ipairs(group.meterRows or {})do bar:Hide()end
  group.body:Show();group.body:SetFontObject(large and 'GameFontHighlightLarge' or 'GameFontHighlight')
  if kind=='papyrus' then group.body:SetFont('Fonts\\FRIZQT__.TTF',16,'') end
  if group.body.SetSpacing then group.body:SetSpacing(large and 1 or 2)end
  if kind=='book' and body then body=body:gsub('|cffffcc66',Theme:Palette('|cff694124','|cff233f6d')) end
  group.heading:SetText(title or '');group.body:SetText(body or '');group:Show()
  self.rows[#self.rows+1]={widget=group,group=true}
  return group
 end
 function doc:Tiles(entries)
  if #entries==0 then return end
  local grid=self.tileGrid or CreateFrame('Frame',nil,self.content)
  self.tileGrid=grid;grid.tiles=grid.tiles or {};grid:Show()
  for i,entry in ipairs(entries)do
   local tile=grid.tiles[i]
   if not tile then
    tile=CreateFrame('Frame',nil,grid,'BackdropTemplate')
    tile:SetBackdrop({bgFile=WHITE,edgeFile=WHITE,edgeSize=1})
    tile:SetBackdropColor(unpack(style.fill));tile:SetBackdropBorderColor(unpack(style.border))
    local rail=tile:CreateTexture(nil,'ARTWORK');rail:SetTexture(WHITE);rail:SetVertexColor(unpack(style.accent))
    rail:SetPoint('TOPLEFT',12,-13);rail:SetPoint('TOPRIGHT',-12,-13);rail:SetHeight(2)
    tile.heading=tile:CreateFontString(nil,'OVERLAY','GameFontNormal');tile.heading:SetPoint('TOPLEFT',12,-22)
    tile.heading:SetTextColor(unpack(style.title));tile.heading:SetJustifyH('LEFT');tile.heading:SetWordWrap(true)
    tile.body=tile:CreateFontString(nil,'OVERLAY','GameFontHighlightSmall')
    tile.body:SetTextColor(unpack(style.ink));tile.body:SetJustifyH('LEFT');tile.body:SetWordWrap(true)
    grid.tiles[i]=tile
   end
   tile.heading:SetText(entry.name);tile.body:SetText(entry.why);tile:Show()
  end
  for i=#entries+1,#grid.tiles do grid.tiles[i]:Hide() end
  self.rows[#self.rows+1]={widget=grid,tiles=#entries}
 end
 function doc:Meter(title,entries)
  local group=self:Group(title,'',true);group.body:Hide();group.meterRows=group.meterRows or {}
  for i,entry in ipairs(entries)do
   local bar=group.meterRows[i]
   if not bar then
    bar=CreateFrame('Button',nil,group)
    bar.fill=bar:CreateTexture(nil,'BACKGROUND');bar.fill:SetPoint('TOPLEFT');bar.fill:SetPoint('BOTTOMLEFT');bar.fill:SetTexture(WHITE);bar.fill:SetVertexColor(unpack(Theme:Palette({.48,.35,.12,.65},{.24,.42,.68,.65})))
    bar.name=bar:CreateFontString(nil,'OVERLAY','GameFontHighlightLarge');bar.name:SetPoint('LEFT',5,0);bar.name:SetJustifyH('LEFT');bar.name:SetWordWrap(false)
    bar.value=bar:CreateFontString(nil,'OVERLAY','GameFontHighlightLarge');bar.value:SetPoint('RIGHT',-5,0);bar.value:SetJustifyH('RIGHT');bar.value:SetWordWrap(false)
    group.meterRows[i]=bar
   end
   bar.name:SetText(entry.name);bar.value:SetText(entry.value)
   bar:SetScript('OnClick',entry.onClick)
   bar:SetScript('OnEnter',entry.onEnter)
   bar:SetScript('OnLeave',entry.onLeave)
   bar:EnableMouse(entry.onClick~=nil or entry.onEnter~=nil);bar:Show()
  end
  self.rows[#self.rows].meter=entries
 end
 function doc:Line(value,title,tone)
  self.used=self.used+1
  local fs=self.pool[self.used] or self.content:CreateFontString(nil,'OVERLAY','GameFontHighlight')
  self.pool[self.used]=fs;fs:Show();fs:SetFontObject(title and 'GameFontNormal' or 'GameFontHighlight')
  if kind=='papyrus' then
   if title then Theme:SetPapyrusTitle(fs,20)
   else fs:SetFont('Fonts\\FRIZQT__.TTF',16,'') end
   fs:SetShadowColor(0,0,0,0)
  end
  if fs.SetSpacing then fs:SetSpacing(2) end
  if style then fs:SetTextColor(unpack(tone=='caution' and style.warning or tone=='muted' and style.muted or title and style.title or style.ink))
  elseif tone=='caution' then fs:SetTextColor(unpack(theme:Palette({1,.55,.3},{.91,.77,1}))) elseif tone=='muted' then fs:SetTextColor(unpack(theme.MUTED)) elseif title then fs:SetTextColor(unpack(theme:Colors().gold)) else fs:SetTextColor(.88,.91,.94) end
  fs:SetWordWrap(true);if fs.SetNonSpaceWrap then fs:SetNonSpaceWrap(true) end
  fs:SetJustifyH('LEFT');fs:SetJustifyV('TOP');fs:SetText(value or '')
  self.rows[#self.rows+1]={widget=fs,title=title}
  return fs
 end
 function doc:ReportHeading(value)
  local heading=self:Line(value,true)
  heading:SetFont('Fonts\\FRIZQT__.TTF',18,'THICKOUTLINE')
  if FC.Localization then FC.Localization:RefreshWidget(heading) end
  return heading
 end
 function doc:AddWidget(widget,height)self.rows[#self.rows+1]={widget=widget,height=height,measureWidget=height==nil} end
 function doc:Finish()
  for i=self.used+1,#self.pool do self.pool[i]:Hide() end
  for i=self.groupCount+1,#self.groups do self.groups[i]:Hide() end
  if self.tileGrid then
   local hasTiles=false
   for _,row in ipairs(self.rows)do if row.tiles then hasTiles=true;break end end
   self.tileGrid:SetShown(hasTiles)
  end
  self:Layout();self.scroll:SetVerticalScroll(0)
 end
 scroll:SetScript('OnSizeChanged',function(_,width)
  if kind~='papyrus' or doc.layoutWidth~=width then doc:Layout() end
 end)
 scroll:EnableMouseWheel(true)
 scroll:SetScript('OnMouseWheel',function(_,delta)
  if doc.ScrollPapyrus then doc:ScrollPapyrus(delta);return end
  local maximum=math.max(0,content:GetHeight()-(scroll:GetHeight() or 0))
  scroll:SetVerticalScroll(math.max(0,math.min(maximum,(scroll:GetVerticalScroll() or 0)-delta*40)))
 end)
 if kind=='papyrus' then addPapyrusRoll(doc,parent,top,inset,sheet,flecks,style) end
 return doc
end
function Theme:Talent(panel,class,index)
 if not panel.classicTalentArt then
  local texture=panel:CreateTexture(nil,'BORDER',nil,-2)
  texture:SetPoint('TOPLEFT',1,-25);texture:SetPoint('BOTTOMRIGHT',-1,1)
  texture:SetAlpha(.65);panel.classicTalentArt=texture
 end
 panel.classicTalentArt:SetTexture(root..class..'-'..index..'.tga')
 if panel.emblem then panel.emblem:Hide() end
end
-- Class icons from the client's character-creation sheet (the same art Talent Builds uses).
local CLASS_SHEET='Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES'
local CLASS_COORDS={WARRIOR={0,.25,0,.25},MAGE={.25,.5,0,.25},ROGUE={.5,.75,0,.25},DRUID={.75,1,0,.25},HUNTER={0,.25,.25,.5},SHAMAN={.25,.5,.25,.5},PRIEST={.5,.75,.25,.5},WARLOCK={.75,1,.25,.5},PALADIN={0,.25,.5,.75}}
Theme.CLASS_SHEET=CLASS_SHEET
function Theme:ClassCoords(token)
 return CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[token] or CLASS_COORDS[token]
end
function Theme:SpecIcon(class,index,name)
 local key=(name or ''):lower():gsub('[^%w]','')
 if class=='WARRIOR' and (index==2 or key:find('fury',1,true)) then
  return 'Interface\\Icons\\INV_Axe_09'
 end
 local trees=FC.TalentTrees and FC.TalentTrees[class]
 if not trees then return end
 if not index then
  local specs=FC.GuideSources and FC.GuideSources.specs and FC.GuideSources.specs[class]
  for i,tree in ipairs(trees) do
   local slug=specs and specs[i] and specs[i][1] or tree.name
   slug=slug:lower():gsub('[^%w]','')
   if key:sub(1,#slug)==slug then index=i;break end
  end
  if class=='DRUID' and key:sub(1,8)=='guardian' then index=2 end
  if class=='MAGE' and key=='frostfire' then index=2 end
  if class=='SHAMAN' and key=='elehance' then index=2 end
 end
 local nodes=index and trees[index] and trees[index].nodes
 local signature=nodes and nodes[#nodes]
 if not signature then return end
 if signature.icon then return signature.icon end
 local id=signature.spellId
 if id then return C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(id) or GetSpellTexture and GetSpellTexture(id) end
end
function Theme:SetClassIcon(texture,token)
 local coords=self:ClassCoords(token)
 if not coords then texture:SetTexture('Interface\\Icons\\INV_Misc_QuestionMark');texture:SetTexCoord(0,1,0,1);return false end
 texture:SetTexture(CLASS_SHEET);texture:SetTexCoord((unpack or table.unpack)(coords));texture:SetVertexColor(1,1,1,1)
 return true
end
