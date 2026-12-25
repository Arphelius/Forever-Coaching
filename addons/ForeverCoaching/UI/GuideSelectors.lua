local FC=ForeverCoaching
local CreateFrame=FC.CreateLocalizedFrame or CreateFrame
local browser={};FC.GuideBrowser=browser
local function mainTree(build)
 local points={0,0,0};for _,talent in ipairs(build and build.talents or {}) do if points[talent.treeIndex] then points[talent.treeIndex]=points[talent.treeIndex]+(talent.rank or 0) end end
 local tree;local highest=0;local tied=false
 for i,value in ipairs(points) do if value>highest then tree=i;highest=value;tied=false elseif value==highest and value>0 then tied=true end end
 return not tied and tree or nil
end
-- The first listed build in the character's own tree, preferring the same role.
local function ownSpec(live,builds,options)
 if not (FC.SpecScenarios and FC.SpecScenarios.ForCurrent) then return end
 local current=FC.SpecScenarios:ForCurrent(live,true)
 if not current.treeIndex then return end
 local sameTree
 for _,option in ipairs(options) do
  for _,build in ipairs(builds) do
   if build.id==option.value and mainTree(build)==current.treeIndex then
    if build.role==current.role then return option end
    sameTree=sameTree or option
   end
  end
 end
 return sameTree
end
-- Browsing a guide must never select a live talent build or change combat advice.
function browser:GetContext()
 local live=FC.EncounterCoach:GetBuildContext()
 local class=self.class or live.class
 local builds=FC.BuildPlanner:GetBuilds(class)
 local build
 for _,candidate in ipairs(builds) do if candidate.id==(self.buildID or live.id) then build=candidate;break end end
 local options=self:BuildOptions(class)
 local label=build and (FC.BuildPlanner.GetBuildDisplayName and FC.BuildPlanner:GetBuildDisplayName(class,build) or build.title)
 local chosen
 for _,option in ipairs(options) do if option.value==(build and build.id) or option.label==label then chosen=option;break end end
 if not chosen and live.class and class==live.class then chosen=ownSpec(live,builds,options) end
 chosen=chosen or options[1]
 if chosen then for _,candidate in ipairs(builds) do if candidate.id==chosen.value then build=candidate;break end end else build=nil end
 return class,build,live,self.class~=nil
end
function browser:ClassOptions()
 local options={}
 for _,class in ipairs(FC.BuildPlanner.classes or {}) do options[#options+1]={value=class,class=class,label=class:sub(1,1)..class:sub(2):lower()} end
 return options
end
function browser:BuildOptions(class)
 local options,seen={},{}
 local level=UnitLevel and UnitLevel('player') or 60
 local activity=self.activity or (level<60 and 'leveling' or 'raids')
 local choices=FC.BuildPlanner.GetVisibleSpecBuilds and FC.BuildPlanner:GetVisibleSpecBuilds(class,activity,60)
 if not choices then choices={};for _,build in ipairs(FC.BuildPlanner:GetBuilds(class)) do choices[#choices+1]={build=build} end end
 for _,choice in ipairs(choices) do
  local build=choice.build
  if build then
   local label=FC.BuildPlanner.GetBuildDisplayName and FC.BuildPlanner:GetBuildDisplayName(class,build) or build.title
   if not seen[label] then
    seen[label]=true
    options[#options+1]={value=build.id,label=label,icon=FC.ClassicTheme:SpecIcon(class,choice.specIndex,label)}
   end
  end
 end
 return options
end
function browser:GetReviewFilter()
 if not self.class then return end
 local class,build=self:GetContext()
 return {class=class,tree=mainTree(build),role=build and build.role}
end
function browser:LessonsFor(class,build)
 local reference=FC.GuideSources and FC.GuideSources:ForBuild(class,build)
 local guide=FC.SpecScenarios and FC.SpecScenarios.ForPreview and FC.SpecScenarios:ForPreview(class,build)
 local catalog={};for _,lesson in ipairs(FC.AbilityLessons and FC.AbilityLessons[class] or {}) do catalog[lesson.name]=lesson end
 local lessons,seen={},{}
 local function append(name,source,step)
  if seen[name] then return end
  seen[name]=true
  local data=FC.ForeverSpellCatalog and FC.ForeverSpellCatalog.classes[class]
  local spell=data and data.spells[name]
  local first=spell and spell.rankEffects and spell.rankEffects[1]
  local effect=first and first.text or spell and spell.description or source.description
  local id=first and first.id or source.ids[#source.ids]
  local level=UnitLevel and UnitLevel('player') or 60
  local selectedLevel=-1
  for _,rank in ipairs(spell and spell.rankEffects or {}) do
   if rank and type(rank.text)=='string' and rank.text~='' and rank.level<=level and rank.level>=selectedLevel then
    effect=rank.text;id=rank.id;selectedLevel=rank.level
   end
  end
  local when=step and step.when or source.when
  local how=step and step.action or source.how
  if spell and spell.passive then
   when='Applies automatically when learned and its listed conditions are met.'
   how='No button press is required; follow the conditions in the effect description.'
  elseif spell and spell.level and spell.level>level then
   when='Available from level '..spell.level..'. '..(when or '')
  end
  lessons[#lessons+1]={name=name,spellID=id,description=effect or 'Effect unavailable in the reviewed spellbook.',
   when=when,how=how,why=step and step.why or source.why,sourceUrl=source.sourceUrl or data and data.sourceUrl,
   sourceBuild=source.sourceBuild,guideUrl=step and step.guideUrl or (reference and reference.url),
   effectReferenceUrl=FC.GuideSources and FC.GuideSources:SpellUrl(id)}
 end
 -- Put the selected spec's practical examples first, then include its shared
 -- class toolkit. Scenario membership must not hide buffs, utility or pet spells.
 for _,scenario in ipairs(guide and guide.scenarios or {}) do
  for _,step in ipairs(scenario.steps or {}) do
   local source=step.spell and catalog[step.spell]
   if source and not seen[step.spell] then
    append(step.spell,source,step)
   end
  end
 end
 for _,source in ipairs(FC.AbilityLessons and FC.AbilityLessons[class] or {}) do append(source.name,source) end
 return lessons
end
-- A dropdown: the field shows the choice (cut with "..."), the list opens under it and
-- above every panel. Up to ten rows show at once; longer lists scroll. Entries with a
-- class token or an explicit icon use the taller rows.
local ROW_H,ICON_ROW_H,VISIBLE=24,28,10
local function rowHeight(entry) return (entry.class or entry.icon) and ICON_ROW_H or ROW_H end
function FC:GuidePicker(parent,x,y,width,choose,referenceSpecs,fitLabels)
 local Theme=FC.ClassicTheme:ForFrame(parent)
 local function setIcon(texture,entry)
  if not entry then return false end
  if entry.portrait and entry.portrait(texture) then return true end
  if entry.class and not entry.icon then return Theme:SetClassIcon(texture,entry.class) end
  if not entry.icon then return false end
  texture:SetTexture(entry.icon);texture:SetTexCoord(.06,.94,.06,.94);texture:SetVertexColor(1,1,1,1)
  return true
 end
 local button=Theme:Dropdown(parent,width);button:SetPoint('TOPLEFT',x,y)
 button:SetHeight(26)
 button:GetFontString():SetFont('Fonts\\FRIZQT__.TTF',13,'')
 button.arrow:SetSize(19,19)
 local fieldIcon=button:CreateTexture(nil,'OVERLAY');fieldIcon:SetSize(20,20);fieldIcon:SetPoint('LEFT',button,'LEFT',5,0);fieldIcon:Hide();fieldIcon.pickerIcon=true
 local function placeFieldLabel(withIcon)
  local label=button:GetFontString()
  if label and label.ClearAllPoints then
   label:ClearAllPoints();label:SetPoint('LEFT',button,'LEFT',withIcon and 29 or 9,0);label:SetPoint('RIGHT',button,'RIGHT',-25,0)
  end
 end
 local menu=Theme:Menu(button,width)
 local scroll=CreateFrame('ScrollFrame',nil,menu);scroll:SetPoint('TOPLEFT',4,-4);scroll:SetPoint('BOTTOMRIGHT',-4,4)
 local scrollbar=Theme:ScrollBar(menu,scroll);scrollbar:Hide()
 local list=CreateFrame('Frame',nil,scroll);list:SetSize(math.max(90,width-8),1);scroll:SetScrollChild(list)
 local measure
 if fitLabels then
  measure=button:CreateFontString(nil,'OVERLAY','GameFontNormal')
  measure:Hide();measure:SetWordWrap(true)
  button:GetFontString():SetWordWrap(true)
 end
 local function labelSize(text,size,available)
  measure:SetFont('Fonts\\FRIZQT__.TTF',size,'')
  measure:SetWidth(available or 4096)
  measure:SetText(text)
  local natural=measure.GetUnboundedStringWidth and measure:GetUnboundedStringWidth() or measure:GetStringWidth()
  return natural or 0,measure:GetStringHeight() or size
 end
 scroll:EnableMouseWheel(true)
 scroll:SetScript('OnMouseWheel',function(self,delta)
  local maximum=math.max(0,(list:GetHeight() or 0)-(self:GetHeight() or 0))
  self:SetVerticalScroll(math.max(0,math.min(maximum,(self:GetVerticalScroll() or 0)-delta*ROW_H*3)))
 end)
 local function tooltip(widget,entry)
  widget.pickerTooltip=entry and entry.tooltip
  if not widget.pickerTooltip or widget.hasPickerTooltip then return end
  widget.hasPickerTooltip=true
  widget:HookScript('OnEnter',function(self)
   local lines=self.pickerTooltip
   if not lines or not GameTooltip then return end
   GameTooltip:SetOwner(self,'ANCHOR_RIGHT')
   GameTooltip:SetText(lines[1])
   for i=2,#lines do GameTooltip:AddLine(lines[i]) end
   GameTooltip:Show()
  end)
  widget:HookScript('OnLeave',function(self)
   if self.pickerTooltip and GameTooltip then GameTooltip:Hide() end
  end)
 end
 local rows={};local entries={};local current
 function button:SetOptions(options,selected,placeholder)
  entries=options or {};current=selected;local caption=placeholder or 'Select';local chosen
  if referenceSpecs then
   entries={}
   for _,option in ipairs(options or {}) do
    local class,name=tostring(option.value):match('^([A-Z]+):(.+)$')
    class=class or option.class
    name=name or option.label:match('/%s*(.*)') or option.label
    entries[#entries+1]={value=option.value,label=option.label,class=class,color=option.color,
     icon=option.icon or Theme:SpecIcon(class,nil,name)}
   end
  end
  for _,entry in ipairs(entries) do if entry.value==selected then caption=entry.label;chosen=entry end end
  self:SetText(caption)
  tooltip(self,chosen)
  local withIcon=setIcon(fieldIcon,chosen)
  fieldIcon:SetShown(withIcon);placeFieldLabel(withIcon)
  if fitLabels then
   local available=fitLabels()
   local desired=labelSize(caption,13)+62
   for _,entry in ipairs(entries) do desired=math.max(desired,labelSize(entry.label,12)+66) end
   local fitted=math.min(available,math.max(width,math.ceil(desired)))
   self:SetWidth(fitted)
   local _,height=labelSize(caption,13,math.max(1,fitted-54))
   self:SetHeight(math.max(26,math.ceil(height)+8))
   self:SetText(caption)
   local color=chosen and chosen.color or Theme:Colors().text
   self:GetFontString():SetTextColor(color.r or color[1],color.g or color[2],color.b or color[3])
  end
  self:SetEnabled(#entries>0);menu:Hide();Theme:SetOpen(self,false)
 end
 button:SetScript('OnClick',function()
  if menu:IsShown() then menu:Hide();Theme:SetOpen(button,false);return end
  if FC.openGuidePicker and FC.openGuidePicker~=menu then FC.openGuidePicker:Hide() end;FC.openGuidePicker=menu
  local w=button:GetWidth() or width
  local scrolls=#entries>VISIBLE
  scrollbar:SetShown(scrolls)
  local inner=math.max(90,w-8-(scrolls and 20 or 0))
  menu:SetWidth(math.max(w,120));list:SetWidth(inner)
  scroll:ClearAllPoints();scroll:SetPoint('TOPLEFT',4,-4);scroll:SetPoint('BOTTOMRIGHT',scrolls and -24 or -4,4)
  local top,visibleHeight=0,0
  for i,entry in ipairs(entries) do
   local row=rows[i]
   if not row then
    row=CreateFrame('Button',nil,list)
    row:SetNormalFontObject('GameFontHighlightSmall');row:SetHighlightFontObject('GameFontNormalSmall')
    row:SetText(' ')
    row:GetFontString():SetFont('Fonts\\FRIZQT__.TTF',12,'')
    row.icon=row:CreateTexture(nil,'ARTWORK');row.icon:SetSize(20,20);row.icon:SetPoint('LEFT',row,'LEFT',5,0);row.icon:Hide();row.icon.pickerIcon=true
    local glow=row:CreateTexture(nil,'HIGHLIGHT');glow:SetAllPoints(row);glow:SetTexture('Interface\\Buttons\\WHITE8X8');glow:SetVertexColor((unpack or table.unpack)(Theme:Palette({1,.85,.5,.10},{.70,.85,1,.16})))
    rows[i]=row
   end
   local h=rowHeight(entry)
   if fitLabels then
    local _,height=labelSize(entry.label,12,math.max(1,inner-35))
    h=math.max(h,math.ceil(height)+8)
   end
   row:ClearAllPoints();row:SetPoint('TOPLEFT',0,-top);row:SetWidth(inner);row:SetHeight(h)
   local value=entry.value;row:SetText(entry.label)
   tooltip(row,entry)
   local withIcon=setIcon(row.icon,entry)
   row.icon:SetShown(withIcon)
   local label=row:GetFontString()
   if label and label.ClearAllPoints then label:ClearAllPoints();label:SetPoint('LEFT',withIcon and 29 or 6,0);label:SetPoint('RIGHT',-6,0);label:SetJustifyH('LEFT');label:SetWordWrap(fitLabels~=nil) end
   if fitLabels then row:SetText(entry.label) end
   if label and label.SetTextColor then
    local color=entry.color or entry.class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[entry.class]
    local colors=Theme:Colors()
    if color and fitLabels then label:SetTextColor(color.r,color.g,color.b) elseif value==current then label:SetTextColor(colors.gold[1],colors.gold[2],colors.gold[3]) elseif color then label:SetTextColor(color.r,color.g,color.b) else label:SetTextColor(colors.text[1],colors.text[2],colors.text[3]) end
   end
   row:SetScript('OnClick',function()menu:Hide();Theme:SetOpen(button,false);choose(value)end);row:Show()
   top=top+h;if i<=VISIBLE then visibleHeight=top end
  end
  for i=#entries+1,#rows do rows[i]:Hide() end
  list:SetHeight(math.max(1,top))
  menu:SetHeight(visibleHeight+8)
  scroll:SetVerticalScroll(0);menu:Show();Theme:SetOpen(button,true)
 end)
 button:HookScript('OnHide',function()menu:Hide();Theme:SetOpen(button,false)end)
 button.guideMenu=menu
 return button
end
-- Class and specialization pickers open the page's toolbar row; pages add their own
-- controls after them. Returns refresh and that toolbar.
function FC:BuildGuideSelectors(parent,changed,specWidth,toolbar)
 local Theme=FC.ClassicTheme
 toolbar=toolbar or Theme:Toolbar(parent,Theme.METRICS.toolbarTop)
 local classPicker,specPicker
 local function refresh()
  local class,build=browser:GetContext()
  classPicker:SetOptions(browser:ClassOptions(),class,'Class')
  specPicker:SetOptions(browser:BuildOptions(class),build and build.id,'Specialization')
 end
 classPicker=self:GuidePicker(parent,0,0,132,function(class)browser.class=class;browser.buildID=nil;refresh();changed()end)
 specPicker=self:GuidePicker(parent,0,0,specWidth or 200,function(id)browser.buildID=id;local class=browser:GetContext();browser.class=class;refresh();changed()end)
 toolbar:Add(classPicker);toolbar:Add(specPicker)
 refresh()
 return refresh,toolbar
end
