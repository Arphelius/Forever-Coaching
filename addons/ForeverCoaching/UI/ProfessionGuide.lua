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
local professionSkills={
 Alchemy={171,2259}, Blacksmithing={164,2018}, Enchanting={333,7411},
 Engineering={202,4036}, Herbalism={182,2366}, Leatherworking={165,2108},
 Mining={186,2575}, Skinning={393,8613}, Tailoring={197,3908},
}
FC.ProfessionSkills=professionSkills
FC.ProfessionIcons=professionIcons

local function learnedProfession(rankings)
 local crafted=FC.CraftedItems
 if not crafted or not crafted.GetProfessionRank then return end
 local learned,bestRank=nil,0
 for _,entry in ipairs(rankings) do
  local skill=professionSkills[entry.value]
  local rank=crafted:GetProfessionRank(skill[1],skill[2])
  if rank and rank>bestRank then learned,bestRank=entry.value,rank end
 end
 return learned
end

function FC:BuildProfessionGuidePage(parent)
 local theme,provider=self.ClassicTheme:ForFrame(parent),self.ProfessionGuide
 local document=theme:Document(parent,theme.METRICS.documentTop-34,'papyrus')
 local destination=parent.journeyDestination
 local goal,profession=destination and destination.goal or 'leveling',destination and destination.profession
 local goalPicker,professionPicker,views
 local links={}
 for i=1,2 do
  local box=CreateFrame('EditBox',nil,document.content,'InputBoxTemplate')
  box:SetHeight(28);box:SetFont('Fonts\\FRIZQT__.TTF',15,'');box:SetAutoFocus(false)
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
  profession=profession or learnedProfession(guide.rankings) or guide.rankings[1].value
  local isGuide=views.selected==2
  local options,selected={},nil
  for rank,entry in ipairs(guide.rankings) do
   options[rank]={value=entry.value,label=isGuide and entry.label or rank..'. '..entry.label,icon='Interface\\Icons\\'..professionIcons[entry.value]}
   if entry.value==profession then selected=entry end
  end
  if isGuide then table.sort(options,function(a,b)return a.label<b.label end) end
  professionPicker:SetOptions(options,selected.value)
  document:Line(guide.spec..' / '..guide.role,true)
  if not isGuide then document:Line('Top pick for '..goalPicker:GetText()..': '..guide.rankings[1].label,true) end
  if isGuide then
   document:Group(selected.label,selected.benefit)
   document:Group('What to craft for '..guide.spec,selected.buildCraft)
   document:Group('Profession specialization',selected.specialization)
   theme:SetPapyrusTitle(document:Line('Leveling route',true),25)
   document:Line('The ranges are skill brackets. Check recipe color before buying materials. Yellow and green recipes may take extra crafts.',false,'muted')
   for _,step in ipairs(selected.training) do document:Group(step[1],step[2]) end
   theme:SetPapyrusTitle(document:Line('Trainers and skill requirements',true),25)
   for _,rank in ipairs(selected.trainers) do document:Group(rank[1],rank[2]) end
   document:Group('Useful recipes and materials',selected.recipes)
   local urls={selected.wowhead,selected.leveling}
   document:Line('Select a guide link and press Ctrl+C to copy it.')
   for i,label in ipairs({'Wowhead Forever','WoW-Professions Forever'}) do
    document:Line(label,true)
    links[i]:SetText(urls[i]);links[i]:Show();document:AddWidget(links[i],28)
   end
  elseif views.selected==3 then
   for _,pick in ipairs(provider:PreparationForProfession(guide,selected)) do document:Group(pick.title,pick.body) end
   document:Line('Wowhead Forever reference (Ctrl+C to copy)',true)
   links[1]:SetText(guide.preparationSource);links[1]:Show();document:AddWidget(links[1],28)
  else
   document:Line('Choose up to two primary professions.')
   theme:SetPapyrusTitle(document:Line('Recommended pairs',true),26)
   for i,pair in ipairs(guide.pairs) do document:Group(i..'. '..pair.name,pair.why) end
   theme:SetPapyrusTitle(document:Line('Primary professions, ranked for this goal',true),26)
   document:Line(guide.approach,false,'muted')
   for rank,entry in ipairs(guide.rankings) do
    document:Group(rank..'. '..entry.label,entry.benefit)
   end
  end
  document:Finish()
 end

 local _,toolbar=self:BuildGuideSelectors(parent,draw,175)
 local function layoutToolbar()
  local isGuide=views.selected==2
  local isRankings=views.selected==1
  goalPicker:SetShown(not isGuide)
  professionPicker:SetShown(not isRankings)
  toolbar:Layout()
  if isGuide then
   professionPicker:ClearAllPoints();professionPicker:SetPoint('TOPLEFT',goalPicker,'TOPLEFT',0,0)
  end
  crafted:ClearAllPoints();crafted:SetPoint('TOPLEFT',isRankings and goalPicker or professionPicker,'TOPRIGHT',6,0)
 end
 local function turnPapyrus()
  layoutToolbar()
  document:TurnPapyrus(draw)
 end
 goalPicker=self:GuidePicker(parent,0,0,145,function(value)
  goal=value;goalPicker:SetOptions(provider.goals,goal);turnPapyrus()
 end)
 goalPicker:SetOptions(provider.goals,goal)
 professionPicker=self:GuidePicker(parent,0,0,160,function(value)
  profession=value;views:Select(2);turnPapyrus()
 end)
 toolbar:Add(goalPicker);toolbar:Add(professionPicker);toolbar:Add(crafted)
 views=theme:Segmented(parent,{'Rankings','Profession guide','Preparation'},turnPapyrus,true,{height=28,fontSize=13,padding=24})
 views:SetPoint('TOPLEFT',theme.METRICS.pagePadding,theme.METRICS.documentTop)
 views:Select(destination and destination.professionView=='preparation' and 3 or profession and 2 or 1)
 layoutToolbar()
 document:OpenPapyrus(draw)
end
