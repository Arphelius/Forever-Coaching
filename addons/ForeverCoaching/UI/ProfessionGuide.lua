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
 Cooking='INV_Misc_Food_15',
 Fishing='Trade_Fishing',
 ['First Aid']='Spell_Holy_SealOfSacrifice',
}
local professionSkills={
 Alchemy={171,2259}, Blacksmithing={164,2018}, Enchanting={333,7411},
 Engineering={202,4036}, Herbalism={182,2366}, Leatherworking={165,2108},
 Mining={186,2575}, Skinning={393,8613}, Tailoring={197,3908},
}
FC.SecondaryProfessionSkills={Cooking={185,2550},Fishing={356,7620},['First Aid']={129,3273}}
FC.ProfessionSkills=professionSkills
FC.ProfessionIcons=professionIcons

local secondaryGuide={
 Cooking={source='cooking', body='professions.secondary.cooking'},
 Fishing={source='fishing', body='professions.secondary.fishing'},
 ['First Aid']={source='first-aid', body='professions.secondary.first_aid'},
}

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
 local locale=FC.Localization
 local function message(key,values)
  return locale:Message(key,values)
 end
 local function auditedGroup(title,original,key,source)
  local group=document:Group(title,key or original)
  if locale then locale:TraceBody('Professions',source,original,key,group.body) end
 end
 local function rankingBody(entry)
  local body=locale:Text(entry.benefitKey)
  return entry.benefitDetail and (body..' '..locale:Text(entry.benefitDetail)) or body
 end
 local destination=parent.journeyDestination
 local goal,profession=destination and destination.goal or 'leveling',destination and destination.profession
 local goalPicker,professionPicker,views
 local progressControls=CreateFrame('Frame',nil,document.content)
 progressControls:SetHeight(26)
 -- An ordinary button: a secure one would protect the whole addon window in combat.
 local openProfession=theme:NewButton(progressControls,'Open Profession',144)
 openProfession:SetSize(144,26)
 openProfession:SetPoint('LEFT')
 local training=theme:NewButton(progressControls,"What's Training?",142)
 training:SetPoint('LEFT',openProfession,'RIGHT',8,0)
 local selectRecipe=theme:NewButton(progressControls,'Select Recipe',120)
 selectRecipe:SetPoint('LEFT',training,'RIGHT',8,0)
 local bar=CreateFrame('StatusBar',nil,document.content)
 bar:SetSize(240,7);bar:SetStatusBarTexture('Interface\\Buttons\\WHITE8X8')
 bar:SetStatusBarColor(.66,.38,.16)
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

 local function drawProgress()
  local learned=FC.ReadProfessions and FC.ReadProfessions(true) or {}
  local options,chosen={},nil
  for _,entry in ipairs(learned) do
   options[#options+1]={value=entry.name,label=entry.name,icon='Interface\\Icons\\'..entry.icon}
   if entry.name==profession then chosen=entry end
  end
  chosen=chosen or learned[1]
  professionPicker:SetOptions(options,chosen and chosen.name)
  if not chosen then document:Line('No readable learned professions.');return end
  profession=chosen.name
  local plan=FC.ProfessionProgress and FC.ProfessionProgress:ForProfession(chosen)
  local icon='|TInterface\\Icons\\'..chosen.icon..':19|t '
  document:Group(icon..chosen.name,message('professions.progress.skill',{skill=chosen.rank,cap=chosen.cap or '?'}))
  bar:SetMinMaxValues(0,math.max(chosen.rank,chosen.cap or 300));bar:SetValue(chosen.rank)
  bar:Show();document:AddWidget(bar,11)
  local spell=FC.ProfessionProgress and FC.ProfessionProgress:ProfessionSpell(chosen.name)
  local skill=professionSkills[chosen.name] or FC.SecondaryProfessionSkills[chosen.name]
  local canOpen=spell~=nil and skill~=nil and C_TradeSkillUI~=nil and C_TradeSkillUI.OpenTradeSkill~=nil
  openProfession:SetShown(canOpen)
  openProfession:SetScript('OnClick',function()
   if not canOpen or InCombatLockdown and InCombatLockdown() then return end
   pcall(C_TradeSkillUI.OpenTradeSkill,skill[1])
  end)
  local canTrain=FC.OpenProfessionTraining and SlashCmdList and type(SlashCmdList.WHATSTRAINING)=='function'
  training:SetShown(canTrain==true)
  training:SetScript('OnClick',function()FC:OpenProfessionTraining(plan and plan.recipe and plan.recipe.name)end)
  selectRecipe:SetShown(plan and plan.live and plan.observed and plan.observed.index~=nil or false)
  selectRecipe:SetScript('OnClick',function()FC.ProfessionProgress:SelectObserved(plan and plan.observed)end)
  if canOpen or canTrain then progressControls:Show();document:AddWidget(progressControls,32) end
  local coach=FC.EncounterCoach
  local context=coach and coach.GetCombatContext and coach:GetCombatContext()
  local recipes=FC.ProfessionProgress and FC.ProfessionProgress:RareRecipes(chosen.name,context) or {}
  if #recipes>0 or spell and chosen.name~='Mining' then
   document:Line('Rare & Epic Recipes',true)
   if #recipes==0 then document:Line('No verified recipes are listed for this profession and specialization.',false,'muted') end
   local qualityNames={[0]='Poor',[1]='Common',[2]='Uncommon',[3]='Rare',[4]='Epic',[5]='Legendary'}
   local function itemName(id,fallback)
    return FC.Localization and FC.Localization:GameName('item',id,fallback) or fallback
   end
   for _,entry in ipairs(recipes) do
    local recipe=entry.recipe
    local icon=C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(recipe.pattern or recipe.output)
    icon=icon or 'Interface\\Icons\\INV_Scroll_06'
    local item=itemName(recipe.output,recipe.name)
    local pattern=recipe.pattern and itemName(recipe.pattern,(recipe.prefix or 'Pattern: ')..recipe.name) or item
    local learned=entry.known==true and 'Learned' or entry.known==false and 'Unlearned' or 'Recipe learning unverified'
    local craftedQuality=qualityNames[entry.quality] or 'Other quality'
    local patternQuality=qualityNames[entry.patternQuality] or (entry.patternQuality and 'Other quality' or 'Unavailable')
    local T=function(value)return FC.Localization and FC.Localization:Text(value) or value end
    document:Group('|T'..icon..':19|t '..pattern,
     item..' / '..T(craftedQuality)..(recipe.pattern and ('\n'..T('Recipe quality')..' / '..T(patternQuality)) or '')
     ..'\n'..T('Skill')..' '..recipe.skill..' / '..T(learned)
     ..'\n'..T(recipe.source)..(recipe.reputation and (' / '..T(recipe.reputation)) or '')
     ..(recipe.requirement and (' / '..T(recipe.requirement)) or '')
     ..'\n'..T(entry.qualifies and 'Qualifies for My Journey' or 'Does not qualify for My Journey'))
   end
  end
  if plan then
   auditedGroup(plan.status, plan.hint or (plan.recipe and plan.recipe.name) or
    (plan.status=='Trainer required' and 'Check the next rank trainer, book, or quest before using more materials.' or 'Your profession skill has reached 300.'),
    plan.hintKey,'Core/ProfessionProgress.lua: plan.hint (or status guidance)')
   if plan.recipe then
    auditedGroup(message('professions.progress.bracket',{first=plan.bracket[1],last=plan.bracket[2],recipe=plan.recipe.name}),
     plan.recipe.source,plan.recipe.sourceKey,'Core/ProfessionProgress.lua: plan.recipe.source')
    document:Line(plan.observed and (plan.live and 'Learned recipe confirmed in the open profession window.' or 'Learned recipe from a previous scan. Open the profession to refresh its difficulty.')
     or 'This recipe was not verified in the learned list. Open the profession and clear recipe filters to check.')
    if plan.substituted then
     document:Line('This guide alternative has a current skill-up color and its materials are in your bags.')
    end
    document:Line(message('professions.progress.estimate',{count=plan.recipe.estimate}),false,'muted')
    if plan.capacity then document:Line(message('professions.progress.capacity',{count=plan.capacity})) end
    for _,material in ipairs(plan.materials) do
     document:Line(message('professions.progress.material',{item=material.name,amount=material.amount,owned=material.have or '?'}))
    end
    if plan.shopping then
     document:Line(message('professions.progress.shopping',{count=plan.batch}),true)
     if #plan.shopping==0 then document:Line('No additional materials found for this batch.') end
     for _,material in ipairs(plan.shopping) do document:Line(('%s × %d'):format(material.name,material.amount)) end
     document:Line('The list uses known intermediate recipes. Craft intermediates first if needed.',false,'muted')
    end
    for i=2,#(plan.alternatives or {}) do
     local alternative=plan.alternatives[i]
     auditedGroup(message('professions.progress.alternative',{recipe=alternative.recipe.name}),
      alternative.recipe.source,alternative.recipe.sourceKey,'Core/ProfessionProgress.lua: alternative.recipe.source')
    end
    if not plan.alternatives then document:Line('No verified guide alternative for this bracket.',false,'muted') end
    if plan.upcoming then
     local nextRecipe=plan.upcoming[3]
     auditedGroup(message('professions.progress.next',{skill=plan.upcoming[1],recipe=nextRecipe.name}),
      nextRecipe.source,nextRecipe.sourceKey,'Core/ProfessionProgress.lua: plan.upcoming[3].source')
    end
    document:Line('Craft count is a material estimate. Yellow and green recipes can take several attempts per skill point.',false,'muted')
    document:Line('With the Working Overtime Legacy perk, check skill more often and buy materials in smaller batches.',false,'muted')
   end
  end
  local secondary=secondaryGuide[chosen.name]
  if secondary then auditedGroup('Leveling route',nil,secondary.body,'UI/ProfessionGuide.lua: secondaryGuide.'..chosen.name..'.body')
  else
   local class,build=FC.GuideBrowser:GetContext()
   local guide=provider:ForBuild(class,build,'leveling')
   for _,entry in ipairs(guide.rankings or {}) do
    if entry.value==chosen.name then
     for _,step in ipairs(entry.training or {}) do
      local first,last=step[1]:match('^(%d+)%D+(%d+)')
      if first and chosen.rank>=tonumber(first) and chosen.rank<tonumber(last) then
       document:Group('Suggested skill bracket · '..step[1],step[2]);break
      end
     end
     if plan and plan.status=='Trainer required' then
      for _,trainer in ipairs(entry.trainers or {}) do document:Group(trainer[1],trainer[2]) end
     end
     break
    end
   end
  end
  if chosen.name=='Tailoring' or chosen.name=='Enchanting' then
   document:Group('Tailoring and Enchanting','Disenchant suitable spare tailoring crafts to recover enchanting materials. A disenchant yield can vary, so it is excluded from shopping lists.')
  end
  local source=secondary and secondary.source or chosen.name:lower()
  document:Line('WoW-Professions Forever',true)
  links[1]:SetText('https://www.wow-professions.com/forever/'..source..'-leveling-guide')
  links[1]:Show();document:AddWidget(links[1],28)
 end

 local function draw()
  if locale then locale:BeginBodyAudit('Professions') end
  document:Reset()
  progressControls:Hide();bar:Hide()
  for _,box in ipairs(links) do box:ClearFocus();box:Hide() end
  if views.selected==4 then drawProgress();document:Finish();return end
  local class,build=FC.GuideBrowser:GetContext()
  local guide=provider:ForBuild(class,build,goal)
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
  selected=selected or guide.rankings[1]
  if isGuide then table.sort(options,function(a,b)return a.label<b.label end) end
  professionPicker:SetOptions(options,selected.value)
  document:Line(guide.spec..' / '..guide.role,true)
  if not isGuide then
   local goalLabel=goal
   for _,entry in ipairs(provider.goals) do if entry.value==goal then goalLabel=entry.label;break end end
   local top=guide.rankings[1].label
   local locale=FC.Localization
   document:Line(locale and locale:Message('professions.top_pick',{goal={message=goalLabel},profession=top})
    or 'Top pick for '..goalLabel..': '..top,true)
  end
  if isGuide then
   document:Group(selected.label,rankingBody(selected))
   document:Group(message('professions.guide.craft',{spec=guide.spec}),selected.buildCraft)
   document:Group('Profession specialization',selected.specialization)
   theme:SetPapyrusTitle(document:Line('Leveling route',true),25)
   document:Line('The ranges are skill brackets. Check recipe color before buying materials. Yellow and green recipes may take extra crafts.',false,'muted')
   document:Group('Working Overtime','If this Legacy perk is active, use smaller batches and check your skill between crafts. The shopping plan measures materials for a craft count.')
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
   local heading=FC.Localization and FC.Localization:Text('professions.recommended_pairs') or 'Recommended pairs'
   theme:SetPapyrusTitle(document:Line(heading,true),26)
   for i,pair in ipairs(guide.pairs) do
    local body=pair.ranking and (rankingBody(pair.ranking)..' '..locale:Text(pair.noteKey)) or locale:Text(pair.why)
    document:Group(i..'. '..pair.name,body)
   end
   theme:SetPapyrusTitle(document:Line('Primary professions, ranked for this goal',true),26)
   document:Line(guide.approach,false,'muted')
   for rank,entry in ipairs(guide.rankings) do
    document:Group(rank..'. '..entry.label,rankingBody(entry))
   end
  end
  document:Finish()
 end

 local syncSelectors,toolbar=self:BuildGuideSelectors(parent,draw,175)
 local function layoutToolbar()
  local isGuide=views.selected==2 or views.selected==4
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
  profession=value;if views.selected~=4 then views:Select(2) end;turnPapyrus()
 end)
 toolbar:Add(goalPicker);toolbar:Add(professionPicker);toolbar:Add(crafted)
 views=theme:Segmented(parent,{'Rankings','Profession guide','Preparation','My Progress'},turnPapyrus,true,{height=28,fontSize=13,padding=24})
 views:SetPoint('TOPLEFT',theme.METRICS.pagePadding,theme.METRICS.documentTop)
 local function destinationView()
  return destination and destination.professionView=='progress' and 4 or
   destination and destination.professionView=='preparation' and 3 or profession and 2 or 1
 end
 views:Select(destinationView())
 local watcher=CreateFrame('Frame',nil,parent)
 local events={'BAG_UPDATE_DELAYED','SKILL_LINES_CHANGED','PLAYER_LEVEL_UP','TRADE_SKILL_SHOW','TRADE_SKILL_UPDATE',
  'TRADE_SKILL_CLOSE','TRADE_SKILL_LIST_UPDATE','CRAFT_SHOW','CRAFT_UPDATE','CRAFT_CLOSE','NEW_RECIPE_LEARNED','GET_ITEM_INFO_RECEIVED'}
 local function register() for _,event in ipairs(events) do pcall(watcher.RegisterEvent,watcher,event) end end
 local pending
 watcher:SetScript('OnEvent',function()
  if views.selected~=4 or pending then return end
  if not (C_Timer and C_Timer.After) then draw();return end
  pending=true
  C_Timer.After(0,function()
   pending=false
   if parent:IsVisible() and views.selected==4 then draw() end
  end)
 end)
 parent:HookScript('OnShow',register)
 parent:HookScript('OnHide',function()
  for _,event in ipairs(events) do pcall(watcher.UnregisterEvent,watcher,event) end
 end)
 if parent:IsShown() then register() end
 layoutToolbar()
 document:OpenPapyrus(draw)
 parent.refreshLanguage=draw
 parent.reopen=function(to)
  destination=to;goal,profession=to and to.goal or 'leveling',to and to.profession
  goalPicker:SetOptions(provider.goals,goal);views:Select(destinationView())
  syncSelectors();layoutToolbar();draw()
 end
end
