local FC=ForeverCoaching
local CreateFrame=FC.CreateLocalizedFrame or CreateFrame
local professionIcons={
 Alchemy='Trade_Alchemy',
 Blacksmithing='Trade_BlackSmithing',
 Enchanting='Trade_Engraving',
 Engineering='Trade_Engineering',
 Herbalism='Spell_Nature_NatureTouchGrow',
 Leatherworking='Trade_LeatherWorking',
 Mining='Trade_Mining',
 Skinning='INV_Misc_Pelt_Wolf_01',
 Tailoring='Trade_Tailoring',
}

function FC:BuildProfessionGuidePage(parent)
 local theme,provider=self.ClassicTheme,self.ProfessionGuide
 local document=theme:Document(parent,theme.METRICS.documentTop-26,'faction')
 local goal,profession='leveling'
 local goalPicker,professionPicker,views
 local links={}
 for i=1,2 do
  local box=CreateFrame('EditBox',nil,document.content,'InputBoxTemplate')
  box:SetHeight(24);box:SetAutoFocus(false)
  box:SetScript('OnEditFocusGained',function(self)self:HighlightText()end)
  box:SetScript('OnEscapePressed',function(self)self:ClearFocus()end)
  links[i]=box
 end
 local crafted=theme:NewButton(parent,'Crafted items: On',130)
 local function updateCrafted()
  crafted:SetText(FC.CraftedItems and FC.CraftedItems:IsEnabled() and 'Crafted items: On' or 'Crafted items: Off')
 end
 crafted:SetScript('OnClick',function()
  if FC.CraftedItems then FC.CraftedItems:SetEnabled(not FC.CraftedItems:IsEnabled()) end
  updateCrafted()
 end)
 updateCrafted()

 local function draw()
  local class,build=FC.GuideBrowser:GetContext()
  local guide=provider:ForBuild(class,build,goal)
  document:Reset()
  for _,box in ipairs(links) do box:ClearFocus();box:Hide() end
  if not guide.available then
   professionPicker:SetOptions({})
   document:Line(guide.notice)
   document:Finish()
   return
  end
  local options,selected={},nil
  for rank,entry in ipairs(guide.rankings) do
   options[rank]={value=entry.value,label=rank..'. '..entry.label,icon='Interface\\Icons\\'..professionIcons[entry.value]}
   if entry.value==profession then selected=entry end
  end
  selected=selected or guide.rankings[1]
  professionPicker:SetOptions(options,selected.value)
  document:Line(guide.spec..' / '..guide.role,true)
  if views.selected==2 then
   document:Group(selected.label,selected.benefit)
   local urls={selected.wowhead,selected.leveling}
   document:Line('Select a guide link and press Ctrl+C to copy it.')
   for i,label in ipairs({'Wowhead Forever','WoW-Professions Forever'}) do
    document:Line(label,true)
    links[i]:SetText(urls[i]);links[i]:Show();document:AddWidget(links[i],28)
   end
  elseif views.selected==3 then
   document:Group('Secondary professions',guide.secondary)
   document:Group('Using crafted items',guide.use)
   document:Group('Before combat',guide.preparation)
   document:Group('Automatic crafted items',guide.items)
  else
   document:Line('Choose up to two primary professions.')
   document:Line('Recommended pairs',true):SetFont('Fonts\\FRIZQT__.TTF',23,'OUTLINE')
   for i,pair in ipairs(guide.pairs) do document:Group(i..'. '..pair.name,pair.why) end
   document:Line('Primary professions, ranked for this goal',true):SetFont('Fonts\\FRIZQT__.TTF',23,'OUTLINE')
   document:Line(guide.approach,false,'muted')
   for rank,entry in ipairs(guide.rankings) do
    document:Group(rank..'. '..entry.label,entry.benefit)
   end
  end
  document:Finish()
 end

 local _,toolbar=self:BuildGuideSelectors(parent,draw,175)
 goalPicker=self:GuidePicker(parent,0,0,100,function(value)
  goal=value;goalPicker:SetOptions(provider.goals,goal);draw()
 end)
 goalPicker:SetOptions(provider.goals,goal)
 professionPicker=self:GuidePicker(parent,0,0,146,function(value)
  profession=value;views:Select(2);draw()
 end)
 toolbar:Add(goalPicker);toolbar:Add(professionPicker);toolbar:Add(crafted)
 views=theme:Segmented(parent,{'Rankings','Profession guide','Preparation'},draw,true)
 views:SetPoint('TOPLEFT',theme.METRICS.pagePadding,theme.METRICS.documentTop)
 views:Select(1)
 draw()
end
