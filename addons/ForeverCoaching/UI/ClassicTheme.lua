local CreateFrame = ForeverCoaching and ForeverCoaching.CreateLocalizedFrame or CreateFrame
local FC=ForeverCoaching
local unpack=unpack or table.unpack
local Theme={};FC.ClassicTheme=Theme
local root='Interface\\AddOns\\ForeverCoaching\\Media\\ClassicTheme\\'
-- One set of sizes for the dashboard, following SimGear Forever's panel: a slim two-row
-- header (title row, then tabs sized to their text), one toolbar row per page, and
-- translucent panels so the background shows while text sits on darker strips.
Theme.METRICS={
 width=820,height=540,gutter=8,headerHeight=51,tabHeight=17,buttonHeight=20,
 pageTop=-10,toolbarTop=-32,documentTop=-60,pagePadding=14,
 contentAlpha=.43,readingAlpha=.82,
}
Theme.MUTED={.85,.83,.78}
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
  texture:SetTexture(root..'CopperPatina.tga')
  frame.copperSurface=texture
 end
 frame.copperSurface:SetAlpha(alpha or .74)
end
-- Controls. One vocabulary on every tab: tabs read as tabs (text + gold underline),
-- dropdowns as dropdowns (field + arrow), buttons as flat bordered buttons. No red
-- panel-button template, so the controls stay small next to the background art.
local WHITE='Interface\\Buttons\\WHITE8X8'
Theme.COLORS={fill={.06,.05,.035,.88},edge={.42,.33,.20},hover={1,.76,.32},gold={1,.76,.32},text={.9,.89,.85}}
local function flat(frame)
 if not frame.SetBackdrop then return end
 frame:SetBackdrop({bgFile=WHITE,edgeFile=WHITE,edgeSize=1})
 local c=Theme.COLORS;frame:SetBackdropColor(c.fill[1],c.fill[2],c.fill[3],c.fill[4]);frame:SetBackdropBorderColor(c.edge[1],c.edge[2],c.edge[3],1)
end
local function edge(frame)
 if not frame.SetBackdropBorderColor then return end
 local c=frame.themeHover and Theme.COLORS.hover or ((frame.themeSelected or frame.themeArrow and frame.themeOpen) and Theme.COLORS.gold or Theme.COLORS.edge)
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
 if label and label.SetTextColor then local c=selected and self.COLORS.gold or self.COLORS.text;label:SetTextColor(c[1],c[2],c[3]) end
end
function Theme:Tab(parent,label)
 local b=CreateFrame('Button',nil,parent)
 b:SetHeight(self.METRICS.tabHeight)
 b:SetNormalFontObject('GameFontHighlightSmall');b:SetHighlightFontObject('GameFontHighlightSmall')
 b:SetText(label or '')
 local glow=b:CreateTexture(nil,'HIGHLIGHT');glow:SetAllPoints(b);glow:SetTexture(WHITE);glow:SetVertexColor(1,.85,.5,.07)
 b.underline=b:CreateTexture(nil,'ARTWORK');b.underline:SetTexture(WHITE);b.underline:SetVertexColor(1,.76,.32,1)
 b.underline:SetPoint('BOTTOMLEFT',6,0);b.underline:SetPoint('BOTTOMRIGHT',-6,0);b.underline:SetHeight(2);b.underline:Hide()
 self:FitButton(b,32,12)
 return b
end
function Theme:SelectTab(tab,selected)
 if selected then tab.underline:Show() else tab.underline:Hide() end
 local label=tab.GetFontString and tab:GetFontString()
 if label and label.SetTextColor then local c=selected and self.COLORS.gold or self.COLORS.text;label:SetTextColor(c[1],c[2],c[3]) end
end
-- A dropdown field: value left-aligned and cut with "...", arrow at the right.
function Theme:Dropdown(parent,width)
 local b=self:NewButton(parent,' ',false)
 b:SetWidth(width or 160);b.themeArrow=true
 self:CopperSurface(b,.92)
 local upper=b:CreateTexture(nil,'BORDER')
 upper:SetTexture(WHITE);upper:SetVertexColor(.95,.67,.38,.76)
 upper:SetPoint('TOPLEFT',3,-2);upper:SetPoint('TOPRIGHT',-3,-2);upper:SetHeight(1)
 local lower=b:CreateTexture(nil,'BORDER')
 lower:SetTexture(WHITE);lower:SetVertexColor(.10,.04,.02,.94)
 lower:SetPoint('BOTTOMLEFT',3,2);lower:SetPoint('BOTTOMRIGHT',-3,2);lower:SetHeight(1)
 for _,side in ipairs({'LEFT','RIGHT'}) do
  local endcap=b:CreateTexture(nil,'BORDER')
  local inset=side=='LEFT' and 2 or -2
  endcap:SetTexture(WHITE);endcap:SetVertexColor(.78,.49,.25,.70)
  endcap:SetPoint('TOP'..side,inset,-3);endcap:SetPoint('BOTTOM'..side,inset,3);endcap:SetWidth(1)
  for _,vertical in ipairs({'TOP','BOTTOM'}) do
   local pin=b:CreateTexture(nil,'ARTWORK')
   pin:SetTexture(WHITE);pin:SetSize(4,4);pin:SetRotation(math.pi/4)
   pin:SetVertexColor(.81,.50,.24,1)
   pin:SetPoint(vertical..side,inset,vertical=='TOP' and -2 or 2)
  end
 end
 local socket=b:CreateTexture(nil,'ARTWORK')
 socket:SetTexture(WHITE);socket:SetVertexColor(.63,.39,.18,1)
 socket:SetSize(17,14);socket:SetPoint('RIGHT',-5,0)
 local recess=b:CreateTexture(nil,'ARTWORK',nil,1)
 recess:SetTexture(WHITE);recess:SetVertexColor(.18,.087,.041,1)
 recess:SetPoint('TOPLEFT',socket,'TOPLEFT',1,-1);recess:SetPoint('BOTTOMRIGHT',socket,'BOTTOMRIGHT',-1,1)
 local label=b:GetFontString()
 if label and label.ClearAllPoints then
  label:ClearAllPoints();label:SetPoint('LEFT',b,'LEFT',8,0);label:SetPoint('RIGHT',b,'RIGHT',-22,0)
  label:SetJustifyH('LEFT');label:SetWordWrap(false)
 end
 b.arrow=b:CreateTexture(nil,'OVERLAY');b.arrow:SetTexture('Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Up')
 b.arrow:SetSize(12,12);b.arrow:SetPoint('CENTER',socket,'CENTER')
 return b
end
function Theme:SetOpen(dropdown,open)dropdown.themeOpen=open and true or false;edge(dropdown)end
-- A pop-up list under a control, always above the dashboard's panels.
function Theme:Menu(owner,width)
 local menu=CreateFrame('Frame',nil,owner,'BackdropTemplate')
 menu:SetPoint('TOPLEFT',owner,'BOTTOMLEFT',0,-2);menu:SetSize(width or owner:GetWidth() or 160,10)
 menu:SetFrameStrata('FULLSCREEN_DIALOG');menu:EnableMouse(true)
 flat(menu);if menu.SetBackdropColor then menu:SetBackdropColor(.035,.03,.02,.98) end
 menu:Hide()
 return menu
end
-- Joined choices (Published / Custom, Dungeons / Leveling / Raids / PvP); the selected one is gold.
function Theme:Segmented(parent,labels,choose,copper)
 local group=CreateFrame('Frame',nil,parent);group.buttons={}
 local x=0
 for index,label in ipairs(labels) do
  local b=self:NewButton(group,label,56)
  if copper then self:CopperSurface(b) end
  b:SetPoint('TOPLEFT',group,'TOPLEFT',x,0);x=x+(b:GetWidth() or 56)-1
  b:SetScript('OnClick',function()group:Select(index);if choose then choose(index)end end)
  group.buttons[index]=b
 end
 group:SetSize(x+1,self.METRICS.buttonHeight)
 function group:Select(selected)
  self.selected=selected
  for index,b in ipairs(self.buttons) do
   local active=index==selected
   Theme:SetSelected(b,active)
   if copper then Theme:CopperSurface(b,active and .87 or .68) end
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
}
function Theme:Document(parent,top,kind)
 local style=readingStyles[kind]
 local panel=CreateFrame('Frame',nil,parent,'BackdropTemplate')
 local inset=kind=='book' and 72 or 14
 panel:SetPoint('TOPLEFT',inset,top);panel:SetPoint('BOTTOMRIGHT',-inset,kind=='book' and 34 or 14)
 panel:SetBackdrop({bgFile='Interface\\Buttons\\WHITE8X8',edgeFile='Interface\\Buttons\\WHITE8X8',edgeSize=1})
 panel:SetBackdropColor(.035,.028,.02,self.METRICS.readingAlpha);panel:SetBackdropBorderColor(.24,.19,.12,1)
 if style then
  panel:SetBackdropColor(unpack(style.panel));panel:SetBackdropBorderColor(unpack(style.border))
 end
 if kind=='faction' then panel:SetBackdropBorderColor(0,0,0,0) end
 local scroll=CreateFrame('ScrollFrame',nil,panel,'UIPanelScrollFrameTemplate')
 local gutter=kind=='book' and 54 or 16
 scroll:SetPoint('TOPLEFT',gutter,-20);scroll:SetPoint('BOTTOMRIGHT',kind=='book' and -50 or -30,16)
 if scroll.SetClipsChildren then scroll:SetClipsChildren(true) end
 local content=CreateFrame('Frame',nil,scroll);content:SetSize(480,1);scroll:SetScrollChild(content)
 if kind=='book' then
  local shade=panel:CreateTexture(nil,'BORDER')
  shade:SetPoint('TOPLEFT',11,-2);shade:SetPoint('BOTTOMRIGHT',-2,2)
  shade:SetTexture(WHITE)
  if shade.SetGradient and CreateColor then
   shade:SetGradient('HORIZONTAL',CreateColor(.56,.32,.13,.16),CreateColor(1,.91,.70,.21))
  else shade:SetVertexColor(1,.91,.70,.12) end
  local spine=panel:CreateTexture(nil,'BORDER')
  spine:SetTexture(WHITE);spine:SetVertexColor(.44,.24,.12,.34)
  spine:SetPoint('TOPLEFT',2,-2);spine:SetPoint('BOTTOMLEFT',2,2);spine:SetWidth(8)
  local edge=panel:CreateTexture(nil,'BORDER')
  edge:SetTexture(WHITE);edge:SetVertexColor(.98,.87,.64,.45)
  edge:SetPoint('TOPLEFT',10,-2);edge:SetPoint('BOTTOMLEFT',10,2);edge:SetWidth(1)
  local binding=panel:CreateTexture(nil,'BORDER')
  binding:SetTexture(WHITE);binding:SetVertexColor(.31,.16,.08,.28)
  binding:SetPoint('TOPLEFT',33,-2);binding:SetPoint('BOTTOMLEFT',33,2);binding:SetWidth(3)
  for i=1,3 do
   local leaf=panel:CreateTexture(nil,'BORDER')
   leaf:SetTexture(WHITE);leaf:SetVertexColor(.38,.22,.11,.26)
   leaf:SetPoint('TOPRIGHT',-i*3,-2);leaf:SetPoint('BOTTOMRIGHT',-i*3,2);leaf:SetWidth(1)
  end
 elseif kind=='legacy' then
  local patina=panel:CreateTexture(nil,'BORDER',nil,-3)
  patina:SetPoint('TOPLEFT',2,-2);patina:SetPoint('BOTTOMRIGHT',-2,2);patina:SetTexture(WHITE)
  if patina.SetGradient and CreateColor then
   patina:SetGradient('VERTICAL',CreateColor(.075,.038,.019,.8),CreateColor(.71,.46,.23,.30))
  else patina:SetVertexColor(.43,.25,.12,.18) end
  self:Artwork(panel,.14)
  for i=1,52 do
   local speck=panel:CreateTexture(nil,'BORDER')
   speck:SetTexture(WHITE);speck:SetVertexColor(.88,.66,.38,.12+(i%4)*.032)
   speck:SetSize(i%5==0 and 2 or 1,1)
   if i%2==0 then speck:SetPoint('TOPLEFT',8+(i*113)%725,-6-(i*17)%18)
   else speck:SetPoint('BOTTOMLEFT',8+(i*113)%725,6+(i*17)%18) end
  end
  local rail=panel:CreateTexture(nil,'BORDER')
  rail:SetTexture(WHITE);rail:SetVertexColor(.7,.46,.25,.43)
  rail:SetPoint('TOPLEFT',22,-16);rail:SetPoint('BOTTOMLEFT',22,16);rail:SetWidth(1)
 end
 local doc={panel=panel,scroll=scroll,content=content,rows={},pool={},used=0,dividers={},groups={},groupCount=0,style=kind}
 function doc:Layout()
  local width=math.max(180,(self.scroll:GetWidth() or 0)>0 and self.scroll:GetWidth() or (parent:GetWidth() or 560)-76)
  self.content:SetWidth(width)
  local offset,dividerCount=0,0
  for _,row in ipairs(self.rows) do
   if row.title and offset>0 then
    offset=offset+10;dividerCount=dividerCount+1
    local divider=self.dividers[dividerCount]
    if not divider then divider=self.content:CreateTexture(nil,'BACKGROUND');divider:SetTexture('Interface\\Buttons\\WHITE8X8');divider:SetVertexColor(.55,.43,.24,.3);self.dividers[dividerCount]=divider end
    divider:ClearAllPoints();divider:SetPoint('TOPLEFT',0,-offset+6);divider:SetSize(width,1);divider:Show()
   end
   local widget=row.widget;widget:ClearAllPoints();widget:SetPoint('TOPLEFT',0,-offset);widget:SetWidth(width)
   local height=row.height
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
   local fill=group:CreateTexture(nil,'BACKGROUND');fill:SetAllPoints(group);fill:SetTexture('Interface\\Buttons\\WHITE8X8');fill:SetVertexColor(.065,.052,.035,1)
   if kind~='book' and kind~='legacy' then Theme:CopperSurface(group,.74,38) end
   local edge=group:CreateTexture(nil,'BORDER');edge:SetTexture('Interface\\Buttons\\WHITE8X8');edge:SetPoint('TOPLEFT');edge:SetPoint('BOTTOMLEFT');edge:SetWidth(2);edge:SetVertexColor(.65,.49,.24,1)
   group.heading=group:CreateFontString(nil,'OVERLAY','GameFontNormalLarge');group.heading:SetPoint('TOPLEFT',14,-12);group.heading:SetTextColor(1,.79,.4)
   group.body=group:CreateFontString(nil,'OVERLAY','GameFontHighlight');group.body:SetTextColor(.82,.84,.86)
   if style then
    fill:SetVertexColor(unpack(style.fill));edge:SetVertexColor(unpack(style.accent))
    group.heading:SetTextColor(unpack(style.title));group.body:SetTextColor(unpack(style.ink))
    if kind=='book' then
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
  if group.body.SetSpacing then group.body:SetSpacing(large and 1 or 2)end
  if kind=='book' and body then body=body:gsub('|cffffcc66','|cff694124') end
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
    bar=CreateFrame('Frame',nil,group)
    bar.fill=bar:CreateTexture(nil,'BACKGROUND');bar.fill:SetPoint('TOPLEFT');bar.fill:SetPoint('BOTTOMLEFT');bar.fill:SetTexture('Interface\\Buttons\\WHITE8X8');bar.fill:SetVertexColor(.48,.35,.12,.65)
    bar.name=bar:CreateFontString(nil,'OVERLAY','GameFontHighlightLarge');bar.name:SetPoint('LEFT',5,0);bar.name:SetJustifyH('LEFT');bar.name:SetWordWrap(false)
    bar.value=bar:CreateFontString(nil,'OVERLAY','GameFontHighlightLarge');bar.value:SetPoint('RIGHT',-5,0);bar.value:SetJustifyH('RIGHT');bar.value:SetWordWrap(false)
    group.meterRows[i]=bar
   end
   bar.name:SetText(entry.name);bar.value:SetText(entry.value);bar:Show()
  end
  self.rows[#self.rows].meter=entries
 end
 function doc:Line(value,title,tone)
  self.used=self.used+1
  local fs=self.pool[self.used] or self.content:CreateFontString(nil,'OVERLAY','GameFontHighlight')
  self.pool[self.used]=fs;fs:Show();fs:SetFontObject(title and 'GameFontNormal' or 'GameFontHighlight')
  if fs.SetSpacing then fs:SetSpacing(2) end
  if style then fs:SetTextColor(unpack(tone=='caution' and style.warning or tone=='muted' and style.muted or title and style.title or style.ink))
  elseif tone=='caution' then fs:SetTextColor(1,.55,.3) elseif tone=='muted' then fs:SetTextColor(Theme.MUTED[1],Theme.MUTED[2],Theme.MUTED[3]) elseif title then fs:SetTextColor(1,.76,.32) else fs:SetTextColor(.88,.91,.94) end
  fs:SetWordWrap(true);if fs.SetNonSpaceWrap then fs:SetNonSpaceWrap(true) end
  fs:SetJustifyH('LEFT');fs:SetJustifyV('TOP');fs:SetText(value or '')
  self.rows[#self.rows+1]={widget=fs,title=title}
 end
 function doc:AddWidget(widget,height)self.rows[#self.rows+1]={widget=widget,height=height} end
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
 scroll:SetScript('OnSizeChanged',function()doc:Layout()end)
 scroll:EnableMouseWheel(true)
 scroll:SetScript('OnMouseWheel',function(_,delta)
  local maximum=math.max(0,content:GetHeight()-(scroll:GetHeight() or 0))
  scroll:SetVerticalScroll(math.max(0,math.min(maximum,(scroll:GetVerticalScroll() or 0)-delta*40)))
 end)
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
function Theme:SetClassIcon(texture,token)
 local coords=self:ClassCoords(token)
 if not coords then texture:SetTexture('Interface\\Icons\\INV_Misc_QuestionMark');texture:SetTexCoord(0,1,0,1);return false end
 texture:SetTexture(CLASS_SHEET);texture:SetTexCoord((unpack or table.unpack)(coords));texture:SetVertexColor(1,1,1,1)
 return true
end
