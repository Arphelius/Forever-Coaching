const fs=require('fs'),path=require('path'),os=require('os');let f;
for(const manifest of fs.readdirSync('addons/ForeverCoaching').filter(file=>file.endsWith('.toc'))){
 const entries=fs.readFileSync(path.join('addons/ForeverCoaching',manifest),'utf8').split(/\r?\n/).map(line=>line.trim());
 const guide=entries.indexOf('UI\\ProfessionGuide.lua');
 if(guide<0||guide>=entries.indexOf('ForeverCoaching.lua'))throw Error(manifest+' must load the Professions page before the dashboard');
 const coachFiles=['Data\\ProgressionCatalog.lua','Core\\ProgressionSystems.lua','Core\\ProgressionState.lua','Core\\CharacterAdvisor.lua','UI\\NextSteps.lua','ForeverCoaching.lua'];
 let previous=-1;
 for(const file of coachFiles){
  const index=entries.indexOf(file);
  if(index<=previous)throw Error(manifest+' must load '+file+' in Next Steps dependency order');
  previous=index;
 }
}
for(const p of ['tools/preview-runtime/node_modules/fengari',path.join(os.tmpdir(),'fc-lua-test-runtime/node_modules/fengari')]){try{f=require(path.resolve(p));break;}catch{}}
const {lua,lauxlib,lualib,to_luastring,to_jsstring}=f,L=lauxlib.luaL_newstate();lualib.luaL_openlibs(L);
function run(s){if(lauxlib.luaL_dostring(L,to_luastring(s))!==lua.LUA_OK)throw Error(to_jsstring(lua.lua_tostring(L,-1)));}
run(fs.readFileSync('tests/CombatReviewHarness.lua','utf8'));
// Expose Blizzard-owned tables through the environment so even an assignment
// of the same table is observable. Normal command entries remain writable.
run(`local shared={SlashCmdList=SlashCmdList or {},UISpecialFrames=UISpecialFrames or {}}
rawset(_G,'SlashCmdList',nil);rawset(_G,'UISpecialFrames',nil)
setmetatable(_G,{__index=function(_,key)return shared[key] end,
 __newindex=function(target,key,value)
  assert(shared[key]==nil,'Addon reassigned Blizzard shared global: '..key)
  rawset(target,key,value)
 end})`);
run(`ForeverCoaching={};local factory=CreateFrame
CreateFrame=function(...)
 local frame=factory(...)
 frame.GetFrameLevel=function()return 1 end
 frame.HookScript=function(self,event,callback)self.scripts[event]=callback end
 frame.SetStatusBarTexture=function()end frame.SetStatusBarColor=function()end frame.SetMinMaxValues=function()end frame.SetValue=function()end
 frame.SetSize=function(self,w,h)self.width=w;self.height=h end
 frame.SetWidth=function(self,w)self.width=w end
 frame.SetHeight=function(self,h)self.height=h end
 frame.SetFont=function(self,_,size)self.fontSize=size end
 frame.SetPoint=function(self,...)self.anchor={...}end
 frame.CreateLine=function(self)return CreateFrame('Line',nil,self)end
 frame.SetScrollChild=function(self,child)self.child=child end
 frame.SetVerticalScroll=function(self,value)self.scrollOffset=value end
 frame.GetVerticalScroll=function(self)return self.scrollOffset or 0 end
 frame.GetVerticalScrollRange=function(self)return math.max(0,(self.child and self.child.height or 0)-(self.height or 0)) end
 frame.SetWordWrap=function(self,value)self.wrap=value end
 if frame.frameType=='CheckButton' then
  frame.SetChecked=function(self,value)self.checked=value end
  frame.GetChecked=function(self)return self.checked end
  frame.SetEnabled=function(self,value)self.enabled=value end
 end
 frame.SetClipsChildren=function(self,value)self.clipped=value end
 frame.SetBackdropColor=function(self,...)self.color={...}end
 frame.SetVertexColor=function(self,...)self.vertex={...}end
 frame.GetStringHeight=function(self)return 16*math.ceil(math.max(1,#(self.text or ''))/math.max(1,math.floor((self.width or 100)/7)))end
 frame.GetUnboundedStringWidth=function(self)return #(self.text or '')*7 end
 return frame
end`);
for(const file of ['UI/ClassicTheme.lua','UI/GuideSelectors.lua','UI/EncounterLearning.lua','UI/GearGuide.lua','UI/ProfessionGuide.lua'])run(fs.readFileSync('addons/ForeverCoaching/'+file,'utf8'));
run(`local fc=ForeverCoaching;local parent=CreateFrame('Frame');parent:SetSize(730,580)
local doc=fc.ClassicTheme:Document(parent,-136);doc.scroll:SetSize(640,200)
doc:Line(string.rep('Long readable text ',80));doc:Line('Next section',true);doc:Finish()
assert(doc.panel.color[4]>=0.75 and doc.panel.color[4]<1 and doc.scroll.clipped,'Reading surface must stay readable, let the background show through and clip its viewport')
assert(doc.pool[1].width==640 and doc.pool[1].wrap,'Text must wrap at the viewport width')
assert(doc.pool[2].anchor[3]<-doc.pool[1]:GetStringHeight(),'Next section must follow measured wrapped height')
doc.scroll.scripts.OnMouseWheel(doc.scroll,-1000)
assert(doc.scroll:GetVerticalScroll()==doc.content:GetHeight()-200,'Mouse wheel must reach the end and clamp')
doc.scroll:SetWidth(320);doc.scroll.scripts.OnSizeChanged();assert(doc.pool[1].width==320,'Resizing must reflow text')
doc:Reset();doc:Line('Short');doc:Finish();assert(not doc.pool[2]:IsShown() and doc.scroll:GetVerticalScroll()==0,'Slide changes must hide old rows and reset scrolling')
doc:Reset();doc:Group('1. First action',string.rep('When: a safe opportunity. Why: useful damage. ',30));doc:Group('2. Second action','When: ready. Why: useful.');doc:Finish()
local first,second=doc.groups[1],doc.groups[2]
assert(first.heading.width==doc.scroll:GetWidth()-28 and first.body.width==doc.scroll:GetWidth()-28,'Grouped text must fit inside its panel padding')
assert(first:GetHeight()>=first.heading:GetStringHeight()+first.body:GetStringHeight()+40,'Panel height must include all wrapped text and spacing')
assert(-second.anchor[3]>=first:GetHeight()+12,'Actions must have a visible gap and never overlap')
local oldHeight=first:GetHeight();doc.scroll:SetWidth(200);doc.scroll.scripts.OnSizeChanged();assert(first:GetHeight()>oldHeight,'Narrower panels must grow for wrapping')
doc:Reset();doc:Line('Replacement');doc:Finish();assert(not first:IsShown() and not second:IsShown(),'Changing lessons must hide unused action panels')
fc.EncounterCoach={GetBuildContext=function()return {class='ROGUE',id='test',title='Test build',role='damage',talentMatch='Matches'}end,
 RefreshLessons=function()return {{name='Test spell',spellID=1,description=string.rep('Description ',60),when='When',how='How',why='Why',kind='damage'}}end}
fc.SpecScenarios={ForCurrent=function()return {available=true,spec='Test spec',role='damage',contribution='Contribution',basis='Observed',confidence='Confidence',scenarios={{title='Single',trigger='Enemy',prepare='Ready',react=string.rep('Action ',100),avoid='Avoid',steps={{action='Cast test spell',when='Ready',why='Damage'}}}}}end}
fc.BuildPlanner={classes={'ROGUE'},GetBuilds=function()return {{id='test',title='Test build'}}end,GetBuildEvidenceUrl=function()return 'https://example.com' end}
fc.GearGuide={simGearChapters={},ForBuild=function()return {title='Gear',importance='Important',available=true,plan='Plan',stats={{name='Stat',why=string.rep('Detail ',80)}},talentNotes={},url='https://example.com',limits='Limits'}end}
fc.AbilityLessons={ROGUE={{name='Unrecorded spell',ids={1},description='Test effect',when='Test timing',how='Test execution',why='Test purpose'},
 {name='Kick',ids={1766},when='An interruptible cast is in reach.',why='Stops the dangerous cast.'}}}
local oldGuideSources,oldDungeons=fc.GuideSources,fc.SupportedDungeons
fc.GuideSources={specs={ROGUE={{'combat'}}},ForBuild=function()return {tree=1,url='https://example.com'}end}
fc.SupportedDungeons={{key='fixture',name='Fixture Dungeon'}}
fc.RecordedAbilityEvidence={schema=4,specs={['ROGUE:combat:dps']={runs=4,abilities={testspell={
 name='Test spell',category='rotation',rotationRuns=2,runs=3,levels={['20']=3},effects={damage=2},instances={fixture={runs=3,levels={['20']=3},boss=1,trash=2}},
 changes={{dungeon='fixture',low=20,high=25,before=3,after=3,old='Test spell',new='New spell'}}
},secondspell={name='Second spell',category='rotation',rotationRuns=3},
 kick={name='Kick',category='utility',runs=1,levels={},effects={interrupt=1},spellIDs={['1766']=true},
 instances={fixture={runs=1,levels={},boss=1,trash=0,examples={['Fixture Boss']={code='PublicReport0001',fight=2,actor=1,casts=1}}}}}}}}}
fc.SpecScenarios.ForPreview=function()return {scenarios={{id='aoe',steps={
 {spell='Test spell',when='The pack is in reach.',action='Press Test spell on the pack.',why='Hits the grouped enemies.'},
 {spell='Second spell',when='A second attack is ready.',action='Press Second spell.',why='Hits the priority target.'}
}}}}end
fc:BuildEncounterLearningPage(parent,'Learn')
local function visible(text)
 for _,frame in ipairs(TestFrames)do if frame:IsShown() and frame.text==text then return frame end end
end
assert(visible('Test spell') and visible('The pack is in reach.') and visible('Press Test spell on the pack.'))
assert(not visible('Second spell') and not visible('Kick') and not visible('Fixture Dungeon'))
local function forwardEdge(parent)
 for _,frame in ipairs(TestFrames) do
  if frame.pageTurnDirection==1 and frame.parent.parent==parent then return frame end
 end
end
local forward=assert(forwardEdge(parent));local book=forward.parent;book:SetWidth(660)
forward.scripts.OnClick(forward);assert(book.scripts.OnUpdate,'Page turn animates')
book.scripts.OnUpdate(book,.12);assert(visible('Test spell'),'The outgoing lesson stays in place as the curl begins')
book.scripts.OnUpdate(book,.16);assert(visible('Second spell') and not visible('Test spell'),'The authored priority sets the page order')
book.scripts.OnUpdate(book,.25);assert(not book.scripts.OnUpdate)
local utility=assert(visible('Helpful & utility'));utility.scripts.OnClick(utility)
assert(visible('Kick') and visible('An interruptible cast is in reach.') and not visible('Second spell') and not visible('Unrecorded spell'))
assert(utility.parent.selected==2,'The utility chapter visibly becomes active')
local getContext=fc.GuideBrowser.GetContext
fc.GuideBrowser.GetContext=function()return 'SHAMAN',{id='enhance',role='damage'} end
fc.GuideSources={specs={SHAMAN={{'elemental'},{'enhancement'}}},ForBuild=function()return {tree=2}end}
local enhancementSpells={'Strength of Earth Totem','Windfury Totem','Magma Totem','Searing Totem','Mana Spring Totem','Healing Stream Totem','Rage of the Farseer','Stormstrike','Fire Nova','Lightning Bolt','Earth Shock'}
local evidence={abilities={chainlightning={name='Chain Lightning',category='rotation'}}}
fc.RecordedAbilityEvidence.specs['SHAMAN:enhancement:dps']=evidence
for _,spell in ipairs(enhancementSpells) do
 if spell~='Lightning Bolt' then evidence.abilities[spell:lower():gsub('[^%w]','')]={name=spell} end
end
for _,spell in ipairs({'Healing Wave','Lesser Healing Wave','Chain Heal','Healing Surge','Purge','Poison Cleansing Totem','Totemic Recall','Water Shield'}) do
 evidence.abilities[spell:lower():gsub('[^%w]','')]={name=spell}
end
local shamanBook=CreateFrame('Frame');shamanBook:SetSize(730,580)
fc:BuildEncounterLearningPage(shamanBook,'Learn')
local function findInSpellbook(text)
 for _,widget in ipairs(TestFrames) do
  local ancestor=widget.parent
  while ancestor and ancestor~=shamanBook do ancestor=ancestor.parent end
  if ancestor and widget:IsShown() and widget.text==text then return widget end
 end
end
local nextSpell=assert(forwardEdge(shamanBook));local pages=nextSpell.parent;pages:SetWidth(586)
local expected={'Strength of Earth Totem','Windfury Totem','Fire Totem','Water Totem','Rage of the Farseer','Stormstrike','Fire Nova','Earth Shock'}
for index,spell in ipairs(expected) do
 assert(findInSpellbook(spell),'Missing Enhancement rotation page: '..spell)
 if spell=='Fire Totem' then
  assert(findInSpellbook('AoE / Magma Totem') and findInSpellbook('Single Target / Searing Totem'))
 elseif spell=='Water Totem' then
  assert(findInSpellbook('Mana Recovery / Mana Spring Totem') and findInSpellbook('Group Healing / Healing Stream Totem'))
 elseif spell=='Fire Nova' then assert(findInSpellbook('AoE')) end
 if index<#expected then nextSpell.scripts.OnClick(nextSpell);pages.scripts.OnUpdate(pages,.52) end
end
assert(findInSpellbook('Page 8 / 8') and not pages.scripts.OnUpdate,'Enhancement groups alternatives, skips unrecorded spells and omits Chain Lightning')
local utilityTab=findInSpellbook('Helpful & utility');utilityTab.scripts.OnClick(utilityTab)
for index,spell in ipairs({'Healing Wave','Lesser Healing Wave','Purge','Poison Cleansing Totem','Totemic Recall'}) do
 assert(findInSpellbook(spell),'Missing recorded Enhancement utility page: '..spell)
 if index<5 then nextSpell.scripts.OnClick(nextSpell);pages.scripts.OnUpdate(pages,.52) end
end
assert(findInSpellbook('Page 5 / 5'),'Utility includes recorded support spells and keeps off-healing to two choices')
fc.GuideBrowser.GetContext=getContext
fc.SpecScenarios.ForPreview=nil
fc.GuideSources,fc.SupportedDungeons=oldGuideSources,oldDungeons
fc:BuildEncounterLearningPage(parent,'Scenarios');fc:BuildGearGuidePage(parent)
local scrolls=0
for _,frame in ipairs(TestFrames)do if frame.clipped then scrolls=scrolls+1;assert(frame.child and frame.child:GetHeight()>0);frame:SetSize(600,240);frame.scripts.OnSizeChanged();frame.scripts.OnMouseWheel(frame,-1000);assert(frame:GetVerticalScroll()>=0)end end
assert(scrolls==2,'Learn and Scenarios use fixed pages while Gear keeps scrolling')
print('PASS: readable translucent reading panels, viewport clipping, measured wrapping, resize reflow, wheel limits, slide reset and all three real page builders.')`);
run(`local fc=ForeverCoaching
ForeverCoachingDB={activeTalentBuilds={player='keep-active'}}
fc.BuildPlanner.classes={'ROGUE','MAGE'}
fc.BuildPlanner.GetBuilds=function(_,class)return {{id=class..'-guide',title=class..' specialization',talents={}}}end
local oldSpellAPI=C_Spell
C_Spell={GetSpellInfo=function(name)
 local ids={['Test spell']=123,['Other spell']=456}
 if ids[name] then return {spellID=ids[name]} end
end}
fc.SpecScenarios.ForPreview=function(_,class,build)return {available=true,scenarios={
 {id='single',title='First scenario',steps={{spell='Test spell',action='First action',when='Ready',why='Useful'}}},
 {id='resources',title='Generic advice only',steps={{action='Drink'},{spell='Auto Attack',action='Attack'}}},
 {id='aoe',title='Second scenario',mode='Sequence',trigger='Second condition',prepare='Prepare',steps={
  {action='Move away'},
  {spell='Test spell',action='Open with the test spell',when='First',why='Setup'},
  {spell='Test spell',action='Alternate action',when='Alternative condition',why='Alternate use'},
  {spell='Other spell',action='Second action',when='Second',why='Follow-up'}},avoid='Avoid second'}}}end
local page=CreateFrame('Frame');page:SetSize(730,580);fc:BuildEncounterLearningPage(page,'Scenarios')
local longCaption=string.rep('Long localized scenario name ',10)
local adaptive=fc:GuidePicker(page,0,0,250,function()end,false,function()return 320 end)
adaptive:SetOptions({{label=longCaption,value='long'}},'long')
assert(adaptive:GetWidth()==320 and adaptive.height>26 and adaptive:GetFontString().wrap,'Long captions fit available width and wrap')
adaptive.scripts.OnClick(adaptive)
local wrapped
for _,frame in ipairs(TestFrames)do
 if frame~=adaptive and frame.text==longCaption and frame.scripts.OnClick then
  wrapped=frame:GetFontString().wrap and frame.height>28
 end
end
assert(wrapped,'Long popup rows wrap and grow too')
adaptive:Hide()
local pickers={};for _,frame in ipairs(TestFrames)do if frame.parent==page and frame.guideMenu then pickers[#pickers+1]=frame end end
assert(#pickers==4,'Class, specialization and scenario menus are required')
table.remove(pickers)
for _,picker in ipairs(pickers) do
 assert(picker.height>=26 and picker:GetFontString().fontSize==13,'Guide selectors use the larger field and label')
end
pickers[1].scripts.OnClick(pickers[1]);local selected
for _,frame in ipairs(TestFrames)do
 if frame.parent==pickers[1].guideMenu and frame.scripts.OnValueChanged then
  assert(not frame:IsShown(),'Short picker lists must hide their scrollbar')
 end
end
for _,frame in ipairs(TestFrames)do if frame.text=='Mage' and frame.scripts.OnClick and frame:IsShown() then
 assert(frame.icon and frame.icon.pickerIcon and frame.icon.texture:find('UI%-CHARACTERCREATE%-CLASSES') and frame.height==28,'Class menu rows show the class icon beside the name')
 frame.scripts.OnClick(frame);selected=true;break end end
assert(selected and fc.GuideBrowser.class=='MAGE' and pickers[1].text=='Mage','Class menu must browse the requested class without a v suffix')
assert(pickers[2].text:find('MAGE specialization') and pickers[3].text:find('First scenario'),'Class changes must refresh spec and scenario selections')
pickers[3].scripts.OnClick(pickers[3]);selected=false
local adviceOnly=false
for _,frame in ipairs(TestFrames)do if frame.text=='Generic advice only' and frame:IsShown() then adviceOnly=true end end
assert(adviceOnly,'A scenario made of tips still has pages')
for _,frame in ipairs(TestFrames)do if frame.text=='Second scenario' and frame.scripts.OnClick and frame:IsShown() then
 assert(frame.icon:IsShown() and frame.icon.texture:find('Spell_Fire_Fireball',1,true) and frame.height==28,'Scenario rows share the icon picker style')
 frame.scripts.OnClick(frame);selected=true;break
end end
assert(selected and pickers[3].text:find('Second scenario'),'Scenario menu must jump directly to its selected scenario')
local turn,back
for _,widget in ipairs(TestFrames) do
 if widget.parent and widget.parent.parent==page then
  if widget.pageTurnDirection==1 then turn=widget elseif widget.pageTurnDirection==-1 then back=widget end
 end
end
local scenarioBook=assert(turn).parent;scenarioBook:SetWidth(586)
local function row(number)
 for _,widget in ipairs(TestFrames)do
  if widget.step==number and widget.parent.parent==scenarioBook and widget:IsShown() then return widget end
 end
end
local function openStep(number) assert(row(number),'The list has no row '..number).scripts.OnClick(row(number)) end
assert(row(1) and not turn:IsShown(),'Scenarios open on the list')
openStep(1)
assert(turn:IsShown() and not back:IsShown() and turn.arrow:IsShown(),'The first page shows the right arrow before hover')
turn.scripts.OnEnter(turn);assert(turn.arrow:IsShown())
turn.scripts.OnLeave(turn);assert(turn.arrow:IsShown(),'Leaving the edge keeps the arrow visible')
turn.scripts.OnClick(turn);assert(scenarioBook.scripts.OnUpdate,'Scenarios use Learn’s animated page turns')
scenarioBook.scripts.OnUpdate(scenarioBook,.18)
turn.scripts.OnClick(turn)
scenarioBook.scripts.OnUpdate(scenarioBook,.35)
assert(back:IsShown() and back.arrow:IsShown() and not scenarioBook.scripts.OnUpdate,'The animation finishes and shows the previous arrow')
local actionVisible=false
for _,widget in ipairs(TestFrames)do
 if widget.parent==scenarioBook and widget:IsShown() and widget.text=='Open with the test spell' then actionVisible=true;break end
end
assert(actionVisible,'A scenario steps through its actions one page at a time')
local originalLearn=fc.GetLearnSpellbookPages
fc.GetLearnSpellbookPages=function(_,class,build,category)
 assert(class=='MAGE' and category=='rotation')
 return {
  {item={name='Shared single'},phase='single',step={when='One enemy',action='Shared single action',why='Shared single effect'}},
  {item={name='Shared area'},phase='aoe',step={when='Grouped enemies',action='Shared area action',why='Shared area effect'}},
 }
end
local function clickScenario(label)
 pickers[3].scripts.OnClick(pickers[3])
 for _,widget in ipairs(TestFrames)do if widget~=pickers[3] and widget.text==label and widget.scripts.OnClick and widget:IsShown() then
  widget.scripts.OnClick(widget);return
 end end
 error('Missing scenario: '..label)
end
local function hasBookText(text)
 for _,widget in ipairs(TestFrames)do if widget.parent==scenarioBook and widget:IsShown() and widget.text==text then return true end end
end
clickScenario('Second scenario')
-- The list: every step in order under the line that fits an ordered chapter, the tip with its action text.
assert(row(1).name.text=='Move away' and not row(1).when:IsShown(),'A tip row shows its action text')
assert(row(2).name.text=='Test spell' and row(3).when.text=='Alternative condition' and row(4).name.text=='Other spell' and not row(5),'The list follows the guide order')
assert(row(1).parent.intro.text=='Do these in order.' and row(1).parent.avoid.text:find('Avoid second',1,true))
openStep(4)
assert(hasBookText('4. Other spell') and hasBookText('Second action') and not row(4),'A row opens its own step')
local backToList
for _,widget in ipairs(TestFrames)do if widget.text=='Back to the list' and widget.parent==scenarioBook and widget:IsShown() then backToList=widget end end
local before=#TestFrames
assert(backToList).scripts.OnClick(backToList)
assert(row(4) and not hasBookText('Second action') and not backToList:IsShown() and #TestFrames==before,'Back returns to the list without new frames')
openStep(1)
assert(hasBookText('1. Tip') and hasBookText('Sequence') and hasBookText('Move away') and hasBookText('What to do'),'Scenarios start on the authored first step, a tip included')
local function nextPage() turn.scripts.OnClick(turn);scenarioBook.scripts.OnUpdate(scenarioBook,.52) end
nextPage();assert(hasBookText('2. Test spell') and hasBookText('Open with the test spell') and hasBookText('What to press'))
nextPage();assert(hasBookText('3. Test spell') and hasBookText('Alternate action'),'A repeated spell keeps its own page')
nextPage();assert(hasBookText('4. Other spell') and hasBookText('Second action') and not hasBookText('Shared area action'),'Page numbers follow the priority')
pickers[3].scripts.OnClick(pickers[3])
for _,widget in ipairs(TestFrames)do
 assert(not ((widget.text=='Normal pull rotation' or widget.text=='Pre-combat preparation') and widget:IsShown()),
  'Scenarios omit the former standalone chapters')
end
pickers[3].scripts.OnClick(pickers[3])
clickScenario('First scenario')
openStep(1)
assert(hasBookText('First action') and hasBookText('Priority') and not hasBookText('Shared single action'),'Single target retains its authored priority independently of Learn')
local opened=0
for _,destination in ipairs({'aoe','missing','preparation'}) do
 local routedPage=CreateFrame('Frame')
 routedPage:SetSize(730,580)
 routedPage.IsVisible=routedPage.IsShown
 routedPage.journeyDestination={scenario=destination,onScenarioOpened=function() opened=opened+1 end}
 fc:BuildEncounterLearningPage(routedPage,'Scenarios')
 assert(opened==1,'A recommendation is acknowledged only when its requested scenario opens')
 if destination=='preparation' then
  local selected
  for _,widget in ipairs(TestFrames) do
   if widget.parent==routedPage and widget.guideMenu and widget.text=='First scenario' then selected=widget end
  end
  assert(selected,'An old preparation destination opens the single-target scenario')
 end
end
fc.GetLearnSpellbookPages=originalLearn
C_Spell=oldSpellAPI
assert(ForeverCoachingDB.activeTalentBuilds.player=='keep-active','Guide browsing must never change the active talent allocation')
print('PASS: interactive class/spec/scenario menus, direct scenario selection, refreshed content and isolated live build state.')`);
run(`unpack=unpack or table.unpack;ForeverCoaching.IsTalentVFXEnabled=function()return false end`);
run('function ForeverCoaching:GetDungeonsForLevel() return {} end');
for(const file of ['Data/LocaleMessages.lua','Core/Localization.lua','Data/LevelingBuilds.lua','Data/Level60Builds.lua','Data/WowheadTalentLayouts.lua','Core/BuildPlanner.lua','Core/GuideSources.lua','Data/AbilityLessons.lua','Data/ForeverSpellCatalog.lua','Data/TalentLessonEffects.lua','Core/TalentLessons.lua','Data/SpecScenarios.lua','Data/ScenarioActions.lua','Data/CombatSituations.lua','Data/CombatQuiz.lua','Data/ForeverSpellGuidance.lua','Data/WowheadGuideNotes.lua','Core/SpecScenarios.lua','Core/GearGuide.lua','Core/ProfessionGuide.lua','Core/ProfessionProgress.lua','Data/ProfessionItems.lua','Core/ProfessionItems.lua','UI/BuildsWindow.lua','Core/CombatReview.lua','Core/ProgressionState.lua','Core/CharacterAdvisor.lua','Core/JourneyGear.lua','UI/NextSteps.lua','ForeverCoaching.lua'])run(fs.readFileSync('addons/ForeverCoaching/'+file,'utf8'));
for(const file of ['Core/WarcraftLogs.lua','UI/WarcraftLogs.lua','Core/MyLogs.lua','UI/MyLogs.lua'])run(fs.readFileSync('addons/ForeverCoaching/'+file,'utf8'));
run(fs.readFileSync('addons/ForeverCoaching/Data/RecordedAbilityEvidence.lua','utf8'));
run(`local fc=ForeverCoaching;local specs,builds={},0
local packActions={
 DRUID={'Hurricane','Rake','Rejuvenation'},
 HUNTER={'Volley','Volley','Volley'},
 MAGE={'Arcane Explosion','Flamestrike','Cone of Cold'},
 PALADIN={'Holy Light','Consecration','Consecration'},
 PRIEST={'Prayer of Healing','Prayer of Healing','Shadow Word: Pain'},
 ROGUE={'Rupture','Sinister Strike','Rupture'},
 SHAMAN={'Chain Lightning','Fire Nova','Chain Heal'},
 WARLOCK={'Hellfire','Hellfire','Hellfire'},
 WARRIOR={'Whirlwind','Whirlwind','Thunder Clap'},
}
for _,class in ipairs(fc.BuildPlanner.classes) do
 for _,build in ipairs(fc.BuildPlanner:GetBuilds(class))do if build.maxLevel==60 then
  local rotation,note=fc:GetLearnSpellbookPages(class,build,'rotation')
  local utility=fc:GetLearnSpellbookPages(class,build,'utility')
  assert(#rotation>0 and #utility>0,class..' / '..build.title..' needs both chapters')
  local sources=fc.GuideSources:RotationForBuild(class,build)
  for _,talent in ipairs(build.talents) do
   if talent.name=='Lone Wolf' and talent.rank>0 then
    for _,page in ipairs(fc:GetLearnReferencePages(class,build,'utility')) do
     assert(page.item.name~='Mend Pet',build.title..' has Lone Wolf and must not learn Mend Pet')
    end
   end
  end
  local harmful=fc:GetLearnReferencePages(class,build,'rotation')
  assert(#harmful>0 or build.role=='healer',class..' / '..build.title..' needs a harmful spell reference')
  local catalog=fc.ForeverSpellCatalog.classes[class]
  local model,position,count=fc.SpecScenarios:ForPreview(class,build),{},0
  local chapters={}
  for _,list in ipairs({model.scenarios,model.rotationChapters}) do for _,c in ipairs(list) do chapters[c.id]=c end end
  for _,id in ipairs({'single','cleave','aoe','burst','opener','execute','setup'}) do
   for _,s in ipairs(chapters[id] and chapters[id].steps or {}) do
    local spell=s.spell=='Judgment' and 'Judgement' or s.spell=='Swipe (Bear)' and 'Swipe' or s.spell
    if spell and not position[spell] then count=count+1;position[spell]=count end
   end
  end
  local previousName,previousPlace='',0
  for _,page in ipairs(harmful) do
   local name=page.item.name
   local place=position[name] or math.huge
   assert(catalog.spells[name] and page.step.when and (place>previousPlace or place==previousPlace and name>previousName),'Harmful spell references follow the guide order and explain when to use each spell')
   assert(name~='Healing Wave' and name~='Flash Heal' and name~='Battle Shout','Healing and support buffs do not belong in Harmful spells')
   previousName,previousPlace=name,place
  end
  if class=='WARLOCK' then
   for _,page in ipairs(harmful) do assert(page.item.name~='Drain Soul','Drain Soul is outside the standard rotations') end
   local drainSoul
   for _,page in ipairs(fc:GetLearnReferencePages(class,build,'utility')) do
    if page.item.name=='Drain Soul' then drainSoul=page end
   end
   assert(drainSoul and drainSoul.step.when:find('Soul Shards',1,true),'Drain Soul belongs in utility with shard guidance')
  end
  assert(#sources==3 and sources[1].url:find('/forever/',1,true)
   and sources[2].url:find('/wow-forever/classes/',1,true)
   and sources[3].url:find('/wow-forever/',1,true),class..' / '..build.title..' needs three Forever references')
  local evidence=fc.RecordedAbilityEvidence
  fc.RecordedAbilityEvidence=nil
  local guideRotation=fc:GetLearnSpellbookPages(class,build,'rotation')
  local guideUtility=fc:GetLearnSpellbookPages(class,build,'utility')
  fc.RecordedAbilityEvidence=evidence
  assert(#guideRotation>0 and #guideUtility>0,class..' / '..build.title..' needs guidance without a combat report')
  local scenarios=fc.SpecScenarios:ForPreview(class,build)
  assert(scenarios.available and #scenarios.scenarios==11,class..' / '..build.title..' needs all scenario walkthroughs')
  for _,scenario in ipairs(scenarios.scenarios) do
   local pages=fc:GetScenarioBookPages(scenario,class)
   assert(#pages==#scenario.steps,class..' / '..build.title..' / '..scenario.id..' needs one page per step')
   for index,page in ipairs(pages) do
    assert(page.number==index and page.step==scenario.steps[index],'Scenario pages keep the step order and its numbers')
    if page.step.spell then assert(page.item.name==page.step.spell)
    else assert(page.item.name=='Tip' and page.heading=='What to do' and not next(page.item.spellIDs) and page.item.icon,'A tip gets its own page') end
   end
   for _,chapter in ipairs(scenarios.rotationChapters) do
    assert(#fc:GetScenarioBookPages(chapter,class)==#chapter.steps,class..' / '..build.title..' / '..chapter.id..' needs one page per step')
   end
   if class=='WARLOCK' and (scenario.id=='single' or scenario.id=='cleave' or scenario.id=='aoe' or scenario.id=='burst') then
    for _,step in ipairs(scenario.steps) do assert(step.spell~='Drain Soul','Drain Soul must stay out of combat priorities') end
   end
   local references=fc.GuideSources:ScenarioForBuild(class,build,scenario.id)
   assert(references[1].url:find('wowhead.com/forever/',1,true)
    and references[2].url:find('icy-veins.com/wow-forever/',1,true),
    class..' / '..build.title..' / '..scenario.id..' needs both Forever guide references')
   if scenario.id=='pvp' then assert(references[3].url:find('pvp-tier-list',1,true)) end
   if class=='PALADIN' and scenario.id=='interrupt' then
    local stop=scenario.steps[1]
    assert(stop.spell=='Hammer of Justice' and stop.why:find('stun-immune',1,true),
     'Paladin interrupt guidance uses a real control option and explains its limit')
   end
  end
  local expected=packActions[class][scenarios.treeIndex]
  if class=='PALADIN' and build.role=='healer' then
   for _,talent in ipairs(build.talents) do
    if talent.name=="Light's Vigil" and talent.rank>0 then expected=talent.name end
   end
  end
  if class=='DRUID' and build.role=='tank' then expected='Swipe' end
  if not scenarios.variant or class=='HUNTER' then
   local lesson,aoe
   local function matches(name)return name==expected or expected=='Swipe' and name=='Swipe (Bear)' end
   for _,page in ipairs(guideRotation) do if matches(page.item.name) then lesson=page end end
   for _,scenario in ipairs(scenarios.scenarios) do
    if scenario.id=='aoe' then
     for _,step in ipairs(scenario.steps) do if matches(step.spell) then aoe=step end end
    end
   end
   assert(lesson and aoe,build.title..' needs '..expected..' in Learn and AoE Scenarios')
   if class=='WARLOCK' then
    assert(lesson.step.learnEffect:find('damaging you',1,true) and aoe.why:find('Rain of Fire',1,true)
     and aoe.guideUrl:find('wowhead.com/forever/',1,true),
     build.title..' needs a Hellfire effect summary and a sourced, situational reason to use it')
   end
  end
  for _,goal in ipairs(fc.ProfessionGuide.goals) do
   local professions=fc.ProfessionGuide:ForBuild(class,build,goal.value)
   assert(#professions.rankings==9 and #professions.pairs==3,class..' / '..build.title..' needs full profession comparisons')
   local headings={leveling='While leveling',dungeons='Dungeon supplies',raids='Raid priority for '..professions.spec,
    pvp='PvP potion choice',gold='Low-cost farming supplies'}
   assert(#professions.preparation==3 and professions.preparation[1].title==headings[goal.value] and professions.preparationSource,
    class..' / '..build.title..' needs preparation for the selected goal')
   for _,card in ipairs(professions.preparation) do
    assert(goal.value=='leveling' or card.title~='While leveling','Leveling guidance stays in the Leveling view')
   end
   local seen={}
   for _,entry in ipairs(professions.rankings) do
    assert(not seen[entry.value] and entry.benefit and entry.wowhead and entry.leveling)
    assert(#entry.training==4 and #entry.trainers==4 and entry.specialization and entry.buildCraft and entry.recipes,
     entry.value..' needs a full in-addon guide')
    seen[entry.value]=true
   end
  end
  local function hasStep(slide,spell)
   for _,step in ipairs(scenarios.scenarios[slide].steps)do if step.spell==spell then return true end end
  end
  local guide=fc.GuideSources:ForBuild(class,build);specs[class..':'..guide.tree]=true
  local previous
  for index,level in ipairs({1,19,20,39,40,59,60}) do
   local gear=fc.GearGuide:ForBuild(class,build,level)
   local band=level==60 and 'Level 60' or level>=40 and 'Levels 40–59' or level>=20 and 'Levels 20–39' or 'Levels 1–19'
   assert(gear.available and gear.level==level and gear.band==band and gear.statReference and gear.levelingReference)
   assert(#gear.stats>0 and gear.stats[1].why and (not previous or index%2==0 or gear.stats[1].why~=previous),
    class..' / '..build.title..' needs distinct stat priorities as the level bracket changes')
   previous=gear.stats[1].why
  end
  builds=builds+1
  if class=='DRUID' and build.role=='tank' then
   local names={}
   for _,page in ipairs(rotation)do names[page.item.name]=true end
   assert(names['Swipe (Bear)'] and names.Lacerate and not names.Rake and not names.Shred,'Bear pages must exclude Cat attacks')
   assert(hasStep(2,'Swipe') and not hasStep(2,'Rake'),'Bear cleave uses tank actions')
  end
  if build.title=='Enhancement' then assert(not hasStep(2,'Chain Lightning'),'Enhancement cleave must never recommend Chain Lightning') end
  if build.title=='Shockadin' then
   local spell=fc.ForeverSpellCatalog.classes.PALADIN.spells[rotation[2].item.name]
   assert(spell and spell.ids[1]==20271 and hasStep(1,'Judgement'),'Shockadin resolves the client Judgement spell and icon')
  end
  if build.title=='Holy-Smite' then
   assert(note and note:find('preview',1,true) and rotation[2].item.name=='Smite')
   assert(scenarios.variant and hasStep(1,'Smite'),'Holy-Smite scenarios use their own offensive actions')
  end
  if build.title=='Frostfire' then
   local contains=false
   for _,page in ipairs(rotation)do if page.item.name=='Frostfire Bolt' then contains=true end end
   assert(contains and note,'Frostfire should distinguish its rotation and disclose related evidence')
   assert(scenarios.variant and hasStep(1,'Frostfire Bolt'),'Frostfire scenarios use the hybrid filler')
  end
 end end
end
local count=0;for _ in pairs(specs)do count=count+1 end
assert(count==27 and builds>=52)
print('PASS: both Learn chapters across '..builds..' level-60 builds and '..count..' primary specs.')`);
run(`ForeverCoaching:ToggleWindow()
local navigation={};for _,frame in ipairs(TestFrames)do if frame.navigationIndex then navigation[frame.navigationIndex]=frame end end
for index=1,9 do
 local button=navigation[index];assert(button and button.scripts.OnClick);button.scripts.OnClick(button)
 assert(ForeverCoachingFrame.width==820 and ForeverCoachingFrame.height==560,'Standard tabs must use the expanded dashboard size')
 assert(button.parent==navigation[1].parent and button.height==21,'Taller tabs stay in the header row')
 assert(button:GetFontString().fontSize==13,'English navigation uses the larger category text')
 -- Toolbar rows: shown widgets at the same top offset must not overlap.
 local rows={}
 for _,frame in ipairs(TestFrames)do
  local a=frame.anchor
  local inside=false;local up=frame.parent;while up do if up==ForeverCoachingFrame then inside=true end;up=up.parent end
  if inside and frame:IsShown() and a and a[1]=='TOPLEFT' and type(a[4])=='number' and type(a[5])=='number' and a[5]==-32 and frame.width then
   local row=rows[a[2]] or {};rows[a[2]]=row;row[#row+1]={x=a[4],w=frame.width}
  end
 end
 for _,row in pairs(rows)do
  table.sort(row,function(p,q)return p.x<q.x end)
  for k=2,#row do assert(row[k].x>=row[k-1].x+row[k-1].w,'Toolbar controls must not overlap') end
  assert(row[#row].x+row[#row].w<=804,'Toolbar must fit inside the content panel')
 end
 local menus,icons=0,0
 for _,frame in ipairs(TestFrames)do if frame:IsShown() then
  if frame.guideMenu then menus=menus+1 end
  if type(frame.texture)=='string' and frame.texture:find('UI%-CHARACTERCREATE%-CLASSES') and not frame.pickerIcon then
   icons=icons+1;assert(frame.vertex and frame.vertex[1]==1 and frame.vertex[2]==1 and frame.vertex[3]==1,'Class icons must keep original colors')
  end
 end end
 if button.text=='Talent Builds' then
  talentChecked=true
  assert(icons==9,'Talent Builds must retain nine original Blizzard class icons')
  -- Nothing on Talent Builds may start or end past the 804px content panel.
  for _,frame in ipairs(TestFrames)do
   local an=frame.anchor
   if frame:IsShown() and an and an[1]=='TOPLEFT' and frame.width then
    local x=type(an[2])=='number' and an[2] or (type(an[4])=='number' and an[4])
    if x then assert(x+frame.width<=804,'Talent Builds widget runs past the panel: x '..x..' + '..frame.width) end
   end
  end
  local choices={};for _,frame in ipairs(TestFrames)do if frame:IsShown() and frame.title and frame.detail and frame.badge and frame.scripts.OnClick then choices[#choices+1]=frame end end
  local squares={}
  for _,choice in ipairs(choices)do
   choice.scripts.OnClick(choice);squares={}
   for _,frame in ipairs(TestFrames)do if frame:IsShown() and frame.levelLabel and frame.icon then squares[#squares+1]=frame end end
   if #squares>0 then break end
  end
  assert(#squares==51,'A complete route must show one square for each of 51 points')
  local route=squares[1].parent.parent
  local detail=route.parent
  local metrics=ForeverCoaching.ClassicTheme.METRICS
  local buildHeight=metrics.height-2*metrics.gutter-metrics.headerHeight-6-32
  local scroll=detail.parent
  local viewport=buildHeight+scroll.anchor[3]-32
  assert(scroll.child==detail and scroll.clipped and -route.anchor[3]>=viewport,'Progression begins below the clipped build viewport')
  for _,tree in ipairs(TestFrames)do if tree.parent==detail and tree.nodes then
   assert(not tree.copperSurface,'Tree headings keep their plain header treatment')
   assert(-tree.anchor[3]+tree.height<=viewport,'Each entire talent tree fits above the fold')
   for _,node in ipairs(tree.nodes)do if node:IsShown() then
    assert(-node.anchor[3]+node.height<=tree.height-8,'The final talent and its rank fit inside the tree artwork')
   end end
  end end
  assert(choices[1].parent.parent==scroll.parent,'The specialization list has no scroll frame')
  local scrollbar
  for _,widget in ipairs(TestFrames)do if widget.parent==scroll.parent and widget.scripts.OnValueChanged then scrollbar=widget end end
  assert(scrollbar and scrollbar:IsShown(),'A visible scrollbar controls the talent route on the right')
  scrollbar.scripts.OnValueChanged(scrollbar,10);assert(scroll:GetVerticalScroll()==10)
  scroll:SetHeight(viewport)
  scrollbar.scripts.OnValueChanged(scrollbar,scroll:GetVerticalScrollRange())
  assert(scroll:GetVerticalScroll()==scroll:GetVerticalScrollRange() and scroll:GetVerticalScroll()>0,'The scrollbar reaches the end of the progression')
  assert(choices[1].icon and choices[1].icon.texture,'Build choices display a specialization icon')
  local occupied={}
  for _,square in ipairs(squares)do
   assert(square.width==26 and square.height==26 and not square.scripts.OnClick,'Progression tiles use larger non-clickable squares')
   assert(square.anchor[2]+square.width<=square.parent.width,'Squares must remain inside the progression panel')
   assert(tonumber(square.levelLabel.text) and #square.levelLabel.text<=2,'Only the level number belongs inside each square')
   local key=square.anchor[2]..':'..square.anchor[3];assert(not occupied[key],'Progression squares must not overlap');occupied[key]=true
  end
  local rowsUsed={};local rowCount=0;for _,square in ipairs(squares)do if not rowsUsed[square.anchor[3]] then rowsUsed[square.anchor[3]]=true;rowCount=rowCount+1 end end
  assert(rowCount<=3,'The 51-point progression stays compact below the trees')
  local tooltipLines={};GameTooltip={SetOwner=function()end,SetText=function(_,value)tooltipLines[#tooltipLines+1]=value end,AddLine=function(_,value)tooltipLines[#tooltipLines+1]=value end,Show=function()end,Hide=function()end}
  squares[1].scripts.OnEnter(squares[1]);assert(table.concat(tooltipLines,' '):find('Level 10'),'Hover must show the point level and talent rank')
 elseif button.text~='Tutorial' then assert(menus>=2,'Class-based dashboard sections need class/spec selection')end
end
assert(talentChecked,'The Talent Builds tab must be found by its label')
assert(navigation[1].text=='Talent Builds' and navigation[2].text=='Learn' and navigation[3].text=='Scenarios' and navigation[4].text=='Optimization' and navigation[5].text=='My Logs','Scenarios follows Learn and My Logs follows Optimization')
-- Tabs are as wide as their labels and laid out left to right without overlap.
local previousRight=0
for index=1,9 do
 local tab=navigation[index];assert(tab.width>=#(tab.text or '')*7+12,'Compact tabs retain label padding')
 assert(tab.color and (index==1 or tab.anchor[4]==2),'Each category has a filled tab with a gap between controls')
 previousRight=previousRight+tab.width+2
end
assert(previousRight<=820-130,'All nine tabs fit on one header row with room for Language')
assert(navigation[6].text=='Gear' and navigation[7].text=='Professions')
for _,locale in ipairs(ForeverCoaching.Localization.languages) do
 assert(ForeverCoaching.Localization:SetLanguage(locale.code))
 local right,firstRow=0,true
 for _,button in ipairs(navigation) do
  local anchor=button.anchor
  if anchor[1]=='TOPLEFT' then
   firstRow=anchor[5]==-48;right=anchor[4]
  else
   assert(anchor[4]==2);right=right+2
  end
  right=right+button.width
  assert(right<=(firstRow and 688 or 798),locale.code..' navigation exceeds its row')
  assert(button:GetFontString().fontSize>=11,locale.code..' navigation text is too small')
 end
end
assert(ForeverCoaching.Localization:SetLanguage('en'))
local milestoneEvents=ForeverCoachingJourneyMilestoneEvents
local oldMilestoneNotices=ForeverCoachingDB.journeyMilestoneNotices
ForeverCoachingDB.journeyMilestoneNotices=nil
ForeverCoachingFrame:Hide()
milestoneEvents.scripts.OnEvent(milestoneEvents,'PLAYER_LEVEL_UP',11)
assert(not ForeverCoachingJourneyMilestoneToast,'Ordinary levels do not create an achievement toast')
milestoneEvents.scripts.OnEvent(milestoneEvents,'PLAYER_LEVEL_UP',10)
local milestoneToast=ForeverCoachingJourneyMilestoneToast
assert(milestoneToast:IsShown() and milestoneToast.title.text:find('Reached level 10',1,true),'A milestone toast appears with the dashboard closed')
milestoneEvents.scripts.OnEvent(milestoneEvents,'PLAYER_LEVEL_UP',10)
milestoneEvents.scripts.OnEvent(milestoneEvents,'PLAYER_LEVEL_UP',25)
milestoneToast.scripts.OnUpdate(milestoneToast,5)
assert(milestoneToast.title.text:find('Reached level 25',1,true),'The next toast is queued after the first; duplicates are skipped')
milestoneToast.scripts.OnUpdate(milestoneToast,5)
assert(not milestoneToast:IsShown(),'The toast dismisses itself after the queue is empty')
local previewNotices=ForeverCoachingDB.journeyMilestoneNotices
SlashCmdList.FOREVERCOACHINGTOAST()
assert(milestoneToast:IsShown() and milestoneToast.title.text:find('Preview',1,true),'The preview command opens the real toast')
assert(ForeverCoachingDB.journeyMilestoneNotices==previewNotices and not previewNotices[UnitGUID('player')]['level:40'],'The preview never records a milestone')
milestoneToast.scripts.OnUpdate(milestoneToast,5)
ForeverCoachingDB.journeyMilestoneNotices=oldMilestoneNotices
ForeverCoachingFrame:Show()
local journeyButton
for _,widget in ipairs(TestFrames) do
 if widget.text=='My Journey' and widget.scripts.OnClick then journeyButton=widget end
end
local journeyFaction=rawget(_G,'UnitFactionGroup')
local function checkJourneyFaction(faction,icon)
 rawset(_G,'UnitFactionGroup',function()return faction end)
 assert(journeyButton).scripts.OnClick(journeyButton)
 assert(ForeverCoachingFrame.width>820 and ForeverCoachingFrame.height>560,'My Journey uses the larger dashboard')
 local crests=0
 for _,widget in ipairs(TestFrames) do
  if widget.parent==journeyButton.parent and type(widget.texture)=='string' and widget.texture:find(icon,1,true) then
   crests=crests+1
   local center=journeyButton.anchor[5]-journeyButton.height/2+widget.anchor[5]
   assert(center+widget.height/2<=0 and center-widget.height/2>navigation[1].anchor[5],
    'The endcap stays between the top edge and the navigation row')
  end
 end
 assert(crests==2,faction..' gets both faction crests')
end
checkJourneyFaction('Alliance','UI-MainMenuBar-EndCap-Dwarf')
checkJourneyFaction('Horde','UI-MainMenuBar-EndCap-Human')
rawset(_G,'UnitFactionGroup',journeyFaction)
local journeyPoints
for _,widget in ipairs(TestFrames) do
 if type(widget.text)=='string' and widget.text:match('^%d+ / %d+ points$') and widget:IsShown() then journeyPoints=widget end
end
local journeyPanel=assert(journeyPoints).parent
local rarityKey
for _,widget in ipairs(TestFrames) do
 if widget.text=='Milestone rarities' and widget:IsShown() then rarityKey=widget end
end
local keyLabels={}
for _,widget in ipairs(TestFrames) do
 if widget.parent==assert(rarityKey).parent and type(widget.text)=='string' then keyLabels[widget.text]=true end
end
for _,label in ipairs({'Common','Uncommon','Rare','Epic','Legendary','25 pts','40 pts','60 pts','100 pts','200 pts'}) do
 assert(keyLabels[label],'The shared rarity key includes '..label)
end
local journeyTotal=tonumber(journeyPoints.text:match('/ (%d+) points$'))
assert(journeyTotal==1850,'The finish line includes the 150-point Almost There award')
local roundLabels, firstCheckpoint={}
for _,widget in ipairs(TestFrames) do
 if widget.parent==journeyPanel and type(widget.text)=='string' and widget.text:match('^%d+$') and widget:IsShown() then
  roundLabels[tonumber(widget.text)]=true
  if widget.text=='100' then firstCheckpoint=widget end
 end
end
assert(roundLabels[100] and roundLabels[250] and roundLabels[500] and roundLabels[1000],'The Journey track shows the configured point checkpoints')
for value in pairs(roundLabels) do
 assert(value==100 or value==250 or value==500 or value==1000 or value==2000 or value==journeyTotal,'Unexpected point checkpoint '..value)
end
assert(roundLabels[journeyTotal],'The finish marker shows the actual required total')
local firstMark, firstDivider
for _,widget in ipairs(TestFrames) do
 local point=widget.anchor
 if widget.parent==firstCheckpoint.anchor[2] and point and point[1]=='CENTER'
  and point[3]=='LEFT' and point[4]==firstCheckpoint.anchor[4] and point[5]==0 then
  if widget.width==2 and widget.height==16 then firstDivider=widget else firstMark=widget end
 end
end
assert(firstMark,'The checkpoint diamond is centered inside the fill bar')
assert(firstDivider,'A vertical divider crosses the track at the checkpoint')
do
 local fc=ForeverCoaching
 local page=journeyPanel.parent
 local function descendant(widget, ancestor)
  local node=widget
  while node and node~=ancestor do node=node.parent end
  return node==ancestor
 end
 local function button(text,ancestor)
  for _,widget in ipairs(TestFrames) do
   if widget.text==text and widget:IsVisible() and widget.scripts.OnClick
     and (not ancestor or descendant(widget,ancestor)) then return widget end
  end
 end
 local function hasText(text,ancestor)
  for _,widget in ipairs(TestFrames) do
   if widget:IsVisible() and descendant(widget,ancestor) and (widget.text or ''):find(text,1,true) then return true end
  end
 end
 local iconCount,seen=0,{}
 local leveling=assert(button('Leveling',page))
 for _,widget in ipairs(TestFrames) do
  if widget.parent and widget.parent.parent==leveling.parent and widget.width==19 and widget.texture then
   assert(not seen[widget.texture]);seen[widget.texture]=true;iconCount=iconCount+1
  end
 end
 assert(iconCount==6,'Only the six milestone categories remain in the sidebar')
 assert(not button('Next steps',leveling.parent))
 local launch=assert(page.nextStepsButton)
 assert(launch.anchor[2]==journeyPanel,'The coach launcher sits underneath Journey Points')
 assert(launch.height==80 and launch:IsVisible(),'Next Steps is a visible 80-unit button')
 local talents=assert(button('Talents',leveling.parent))
 talents.scripts.OnClick(talents)
 assert(launch:IsVisible(),'Changing milestone categories keeps the launcher visible')
 leveling.scripts.OnClick(leveling)
 assert(hasText('Discover what to do next in your adventure.',launch))
 local oldActions=fc.CharacterAdvisor.GetActions
 local oldOpen=fc.CharacterAdvisor.OpenDungeon
 local oldProfessions=fc.CharacterAdvisor.GetProfessionActions
 local journal=CreateFrame('Frame')
 journal:Hide()
 fc.CharacterAdvisor.GetActions=function()return {{
  'Test wing','An active quest with rewards',id='dungeon:test-wing',hiddenGroup='Dungeons',
  group='Progression',priority=4,button='View Dungeon',hasActiveQuests=true,questCount=1,questName='Test quest',
  questList={'Test quest'},gearStatus='Gear worth checking out',gearCount=1,gearItems={'Test reward'},
  destination={tab='DungeonJournal',journalName='Test wing',dungeon='test-wing'},art='Journal art',artCoords={0,1,.1,.9},
 }}end
 fc.CharacterAdvisor.GetProfessionActions=function()return {{
  'Fishing','100 / 150',id='profession:Fishing',hiddenGroup='Professions',priority=7,progress=2/3,
  button='View Progress',destination={tab='Professions',profession='Fishing',professionView='progress'},
 }}end
 local canOpen=true
 fc.CharacterAdvisor.OpenDungeon=function(_,destination)
  assert(destination.journalName=='Test wing' and not ForeverCoachingFrame:IsShown())
  if canOpen then journal:Show();return journal end
 end
 launch.scripts.OnClick(launch)
 local coach=assert(fc.NextStepsWindow)
 assert(coach.parent==UIParent and coach:IsShown() and not ForeverCoachingFrame:IsShown())
 coach:Hide();ForeverCoachingFrame:Show()
 assert(launch:IsVisible() and SLASH_FOREVERCOACHINGNEXT1=='/fcnext')
 SlashCmdList.FOREVERCOACHINGNEXT()
 assert(coach:IsShown() and not ForeverCoachingFrame:IsShown(),'The slash command opens the same standalone coach')
 assert(SLASH_FOREVERCOACHINGNEXTDEBUG1=='/fcnextdebug')
 SlashCmdList.FOREVERCOACHINGNEXTDEBUG()
 launch.scripts.OnClick(launch)
 assert(hasText('Test wing',coach) and hasText('Test reward',coach) and hasText('Test quest',coach))
 local action=assert(button('View Dungeon',coach))
 local scroll=action.parent.parent.parent
 scroll:SetVerticalScroll(9)
 action.scripts.OnClick(action)
 assert(journal:IsShown() and not coach:IsShown())
 fc:ToggleWindow()
 assert(not journal:IsShown() and coach:IsShown())
 canOpen=false
 button('View Dungeon',coach).scripts.OnClick(action)
 assert(coach:IsShown() and not ForeverCoachingFrame:IsShown(),'A failed companion open restores the coach')
 local oldAddons,oldPanel,oldCommand=C_AddOns,SimGearForeverPanel,SlashCmdList.SIMGEARFOREVER
 C_AddOns={IsAddOnLoaded=function(name)return name=='SimGearForever'end}
 SimGearForeverPanel=CreateFrame('Frame')
 local dungeonTabOpened
 SimGearForeverPanel.viewTabs={dungeons={Click=function()dungeonTabOpened=true end}}
 SimGearForeverPanel:Hide()
 SlashCmdList.SIMGEARFOREVER=function(command) assert(command=='panel');SimGearForeverPanel:Show() end
 local compare=assert(button('Compare Gear',coach))
 compare.scripts.OnClick(compare)
 assert(dungeonTabOpened and SimGearForeverPanel:IsShown() and not coach:IsShown())
 fc:ToggleWindow()
 assert(not SimGearForeverPanel:IsShown() and coach:IsShown())
 local hide=assert(button('Hide',coach));hide.scripts.OnClick(hide)
 assert(not button('View Dungeon',coach))
 local hidden=assert(button('Hidden Items',coach));hidden.scripts.OnClick(hidden)
 local restore=assert(button('Restore',coach));restore.scripts.OnClick(restore)
 assert(not button('Restore',coach))
 local professions=assert(button('Professions',coach));professions.scripts.OnClick(professions)
 assert(button('View Progress',coach) and not button('View Dungeon',coach))
 local completed=assert(button('Completed',coach));completed.scripts.OnClick(completed)
 assert(hasText('Completed goals',coach))
 local overview=assert(button('Overview',coach));overview.scripts.OnClick(overview)
 assert(button('View Dungeon',coach))
 local realRoadmap=fc.GetNextStepsRoadmap
 fc.GetNextStepsRoadmap=function() return {},'roadmap.stage.endgame',true end
 coach.Refresh(false)
 assert(hasText('Journey Complete... for now!',coach))
 fc.GetNextStepsRoadmap=function() return {},'roadmap.stage.endgame' end
 coach.Refresh(false)
 assert(not hasText('Journey Complete... for now!',coach) and hasText('No verified next activity',coach))
 fc.GetNextStepsRoadmap=realRoadmap
 coach:Hide();fc:ToggleWindow()
 fc.CharacterAdvisor.GetActions,fc.CharacterAdvisor.OpenDungeon,fc.CharacterAdvisor.GetProfessionActions=oldActions,oldOpen,oldProfessions
 C_AddOns,SimGearForeverPanel,SlashCmdList.SIMGEARFOREVER=oldAddons,oldPanel,oldCommand
 assert(leveling).scripts.OnClick(leveling)
end
local levels={}
for _,widget in ipairs(TestFrames) do
 local n=type(widget.text)=='string' and tonumber(widget.text:match('^Reach level (%d+)$'))
 local parent=widget.parent
 while parent and parent~=journeyPanel.parent do parent=parent.parent end
 if n and parent and widget:IsShown() then levels[n]=true end
end
for _,n in ipairs({10,25,40,50,60}) do assert(levels[n],'Missing leveling checkpoint '..n) end
for n in pairs(levels) do assert(n==10 or n==25 or n==40 or n==50 or n==60,'Unexpected leveling checkpoint '..n) end
journeyPanel.scripts.OnEvent(journeyPanel,'PLAYER_LEVEL_UP',40)
local legendary, legendaryPoints, completeCard
for _,widget in ipairs(TestFrames) do
 if widget.text=='Legendary' and widget:IsShown() then legendary=widget end
 if widget.text=='200 pts' and widget:IsShown() then legendaryPoints=widget end
 if widget.text=='Reach level 40' and widget:IsShown() then completeCard=widget.parent end
end
assert(legendary and legendaryPoints and legendary.parent==legendaryPoints.parent and journeyPoints.text:match('^%d+ / %d+ points$'),'Rarity and points are separate labels')
assert(legendary.anchor[1]=='TOPRIGHT' and legendary.fontSize>legendaryPoints.fontSize,
 'Rarity is the larger label at the top of the milestone card')
local checked
for _,widget in ipairs(TestFrames) do
 if widget.parent==completeCard and widget:IsShown() and type(widget.texture)=='string' and widget.texture:find('UI-CheckBox-Check',1,true) then checked=widget end
end
assert(completeCard and checked,'The entire completed milestone has a visible checkmark')
assert(not completeCard.scripts.OnClick and not legendary.parent.scripts.OnClick,
 'Both completed and upcoming Leveling milestones are display-only')
assert(completeCard.color[1]==completeCard.color[2] and completeCard.color[2]==completeCard.color[3],
 'The completed card background is neutral gray across all channels')
local oldJourneyAwards=ForeverCoachingDB.journeyAwards
local journeyGuid=UnitGUID('player')
local finishAwards={capstone='Epic',spellQuiz='Rare',learnRotationPractice='Common',scenarioRotationPractice='Uncommon',professionRecipe='Legendary',
 improvedDungeonAllMetrics='Rare',beatDungeonReference='Legendary',['gear:stats']='Epic',['gear:equipped']='Legendary',
 ['profession:75']='Common',['profession:150']='Rare',['profession:225']='Rare',['profession:300']='Epic'}
ForeverCoachingDB.journeyAwards={[journeyGuid]=finishAwards}
local oldRankReader=ForeverCoaching.CraftedItems.GetProfessionRank
ForeverCoaching.CraftedItems.GetProfessionRank=function()end
journeyPanel.scripts.OnEvent(journeyPanel,'PLAYER_LEVEL_UP',60)
local earned,total=journeyPoints.text:match('^(%d+) / (%d+) points$')
assert(tonumber(total)-tonumber(earned)==25,'The Common first dungeon review is required to finish the points track')
local finishText, finishGlow
for _,widget in ipairs(TestFrames) do
 if widget.parent==journeyPanel and widget.text=='1850' and widget:IsShown() then finishText=widget end
end
for _,widget in ipairs(TestFrames) do
 if widget.parent==finishText.anchor[2] and widget.width==23 and widget.height==23
  and widget.anchor and widget.anchor[4]==finishText.anchor[4] then finishGlow=widget end
end
assert(finishGlow and not finishGlow:IsShown(),'An unreached checkpoint does not glow')
finishAwards.firstDungeon='Common'
journeyPanel.scripts.OnEvent(journeyPanel,'PLAYER_LEVEL_UP',60)
earned,total=journeyPoints.text:match('^(%d+) / (%d+) points$')
assert(earned==total,'The finish line is reached once every points milestone is complete')
assert(finishGlow:IsShown(),'The finish badge glows when progress reaches the checkpoint')
ForeverCoaching.CraftedItems.GetProfessionRank=oldRankReader
ForeverCoachingDB.journeyAwards=oldJourneyAwards
journeyPanel.scripts.OnEvent(journeyPanel,'PLAYER_LEVEL_UP',40)
local gearFilter
for _,widget in ipairs(TestFrames) do
 if widget.text=='Gear' and not widget.navigationIndex and widget.scripts.OnClick and widget:IsShown() then gearFilter=widget end
end
assert(gearFilter).scripts.OnClick(gearFilter)
local gearGoal
for _,widget in ipairs(TestFrames) do
 if widget.text=='Get BiS gear at level 60' and widget:IsShown() then gearGoal=widget end
end
assert(gearGoal,'The Gear filter shows gear milestones')
local oldAddOns,oldLevel,oldSimGear=C_AddOns,UnitLevel,SimGearForeverPanel
local oldGearAPI,oldAwards,oldGearReviews=SimGearForeverAPI,ForeverCoachingDB.journeyAwards,ForeverCoachingDB.journeyGearReviews
do
 C_AddOns={IsAddOnLoaded=function() return false end}
 SimGearForeverAPI={journeyGearVersion=1,GetJourneyGearEvaluation=function()error('Manual milestones must not query the companion')end}
 ForeverCoachingDB.journeyAwards={}
 ForeverCoachingDB.journeyGearReviews=nil
 local function setLevel(value)
  UnitLevel=function()return value end
  journeyPanel.scripts.OnEvent(journeyPanel,'PLAYER_LEVEL_UP',value)
 end
 local function points() return tonumber(journeyPoints.text:match('^(%d+)')) end
 local function checkbox(title)
  for _,widget in ipairs(TestFrames) do
   if widget.text==title and widget:IsShown() then
    for _,child in ipairs(TestFrames) do
     if child.frameType=='CheckButton' and child.parent==widget.parent and child:IsShown() then return child end
    end
   end
  end
 end
 local function click(button, value)
  button:SetChecked(value)
  button.scripts.OnClick(button)
 end
 setLevel(40)
 local stats=assert(checkbox('Get BiS stats at some point in your journey'))
 local almost=assert(checkbox('Almost There'))
 local best=assert(checkbox('Get BiS gear at level 60'))
 assert(stats.enabled and not almost.enabled and not best.enabled)
 local start=points()
 click(almost,true)
 click(best,true)
 assert(points()==start and not almost:GetChecked() and not best:GetChecked())
 click(stats,true)
 click(stats,true)
 assert(points()==start+100 and stats:GetChecked(),'Checking twice awards 100 points once')
 local saved=ForeverCoachingDB.journeyGearReviews[journeyGuid].manual['gear:stats']
 ForeverCoachingDB.journeyGearReviews={[journeyGuid]={manual={['gear:stats']=saved}}}
 gearFilter.scripts.OnClick(gearFilter)
 assert(stats:GetChecked() and points()==start+100,'Redraw reads restored SavedVariables')
 local originalGUID=UnitGUID
 UnitGUID=function() return 'gear-test-alt' end
 gearFilter.scripts.OnClick(gearFilter)
 assert(not stats:GetChecked(),'Another character does not inherit completion')
 UnitGUID=originalGUID
 gearFilter.scripts.OnClick(gearFilter)
 assert(stats:GetChecked())
 click(stats,false)
 assert(points()==start and not stats:GetChecked())
 setLevel(60)
 start=points()
 assert(almost.enabled and best.enabled)
 click(almost,true)
 assert(points()==start+150 and not best:GetChecked())
 click(best,true)
 assert(points()==start+350)
 click(almost,false)
 assert(points()==start+200 and best:GetChecked(),'Each level-60 checkbox reverses its own award')
 click(best,false)
 assert(points()==start)
 ForeverCoachingDB.journeyGearReviews[journeyGuid]={bisStatsLevel=40,bisGearAt60=true}
 gearFilter.scripts.OnClick(gearFilter)
 assert(points()==start+450 and stats:GetChecked() and almost:GetChecked() and best:GetChecked())
 assert(not stats.enabled and not almost.enabled and not best.enabled,'Previously earned milestones stay checked and locked')
 click(best,false)
 assert(points()==start+450 and best:GetChecked())
 local historyCalls, myLogs=0,ForeverCoaching.MyLogs
 ForeverCoaching.MyLogs={CheckJourneyRunHistory=function() historyCalls=historyCalls+1 end}
 local milestones=ForeverCoachingJourneyMilestoneEvents
 milestones.scripts.OnEvent(milestones,'PLAYER_LOGIN')
 assert(historyCalls==1,'Imported run milestone checks still run at login')
 ForeverCoaching.MyLogs=myLogs
end
SimGearForeverAPI=oldGearAPI
ForeverCoachingDB.journeyAwards=oldAwards
local oldTradeAPI,oldKnown=C_TradeSkillUI,IsSpellKnown
local oldCoach=ForeverCoaching.EncounterCoach
local previousRank=ForeverCoaching.CraftedItems.GetProfessionRank
local testContext={class='DRUID',tree=2,role='damage'}
ForeverCoaching.EncounterCoach={GetCombatContext=function()return testContext end}
ForeverCoaching.CraftedItems.GetProfessionRank=function(_,skill)
 if skill==165 or skill==197 then return 300,300 end
end
local knownRecipes={}
IsSpellKnown=function(id)return knownRecipes[id]==true end
C_TradeSkillUI=nil
SimGearForeverPanel=nil
C_AddOns={IsAddOnLoaded=function()return false end}
local awards=ForeverCoachingDB.journeyAwards[journeyGuid]
local progress=ForeverCoaching.ProfessionProgress
local recipeEvents=ForeverCoachingJourneyRecipeEvents
local function check(event)recipeEvents.scripts.OnEvent(recipeEvents,event)end
check('PLAYER_ENTERING_WORLD')
assert(not awards.professionRecipe,'Unlearned recipes earn nothing')
knownRecipes[19068]=true
testContext={class='DRUID',tree=1,role='damage'}
check('SPELLS_CHANGED')
assert(not awards.professionRecipe,'An unrelated armor pattern does not count')
testContext={class='DRUID',tree=2,role='damage'}
local recipes=progress:RareRecipes('Leatherworking',testContext)
assert(recipes[1].known and recipes[1].quality==3 and recipes[1].patternQuality==1 and recipes[1].recipe.reputation=='Friendly')
local legacy=progress:ReadRecipeBook({
 line=function()return 'Leatherworking',300 end,count=function()return 3 end,
 info=function(i)return 'Recipe',({'header','unavailable','trivial'})[i] end,
 output=function(i)return 'item:'..({15064,18510,252484})[i] end,
},false)
assert(legacy.learnedOutputs[252484] and not legacy.learnedOutputs[15064] and not legacy.learnedOutputs[18510],
 'Native learned status does not depend on reagent availability and excludes unavailable rows')
check('PLAYER_ENTERING_WORLD')
assert(awards.professionRecipe=='Legendary','A previously learned reputation recipe counts without SimGear')
knownRecipes[19068]=false
check('PLAYER_ENTERING_WORLD')
assert(awards.professionRecipe=='Legendary','Reload preserves the existing award')
awards.professionRecipe=nil
knownRecipes[1255014]=true
check('SPELLS_CHANGED')
assert(awards.professionRecipe=='Legendary','Learning a verified epic recipe earns Legendary')
check('SPELLS_CHANGED')
assert(awards.professionRecipe=='Legendary','Repeated scans share the same saved award')
IsSpellKnown,C_TradeSkillUI=oldKnown,oldTradeAPI
ForeverCoaching.EncounterCoach=oldCoach
ForeverCoaching.CraftedItems.GetProfessionRank=previousRank
SimGearForeverPanel=oldSimGear
local oldForCurrent=ForeverCoaching.SpecScenarios.ForCurrent
ForeverCoaching.SpecScenarios.ForCurrent=function()
 local scenarios={}
 for _,id in ipairs({'single','cleave','aoe','burst'}) do
  local steps=id=='burst' and {{spell='Immolate'},{spell='Shadow Bolt'}}
   or id=='aoe' and {{spell='Rain of Fire'},{spell='Shadow Bolt'}}
   or id=='cleave' and {{spell='Drain Soul'}}
   or {{spell='Corruption'},{spell='Shadow Bolt'},{spell='Corruption'},{spell='Auto Attack'}}
  scenarios[#scenarios+1]={id=id,steps=steps}
 end
 return {available=true,class='WARLOCK',treeIndex=1,role='damage',spec='Affliction',scenarios=scenarios}
end
local function practice(targets,first,second)
 ForeverCoaching:RecordJourneyRotationPractice({build={class='WARLOCK',tree=1,role='damage'},casts={
  {spellID=first,practiceTargets=targets},{spellID=second,practiceTargets=targets}}})
end
practice(1,686,172)
assert(ForeverCoachingDB.journeyAwards[journeyGuid].learnRotationPractice=='Common','Core abilities can earn Common in a different order')
practice(1,172,686)
assert(not ForeverCoachingDB.journeyAwards[journeyGuid].scenarioRotationPractice,'Burst still needs to be matched')
practice(1,348,348)
assert(not ForeverCoachingDB.journeyAwards[journeyGuid].scenarioRotationPractice,'AoE still needs its unique spell')
practice(1,5740,5740)
assert(ForeverCoachingDB.journeyAwards[journeyGuid].scenarioRotationPractice=='Uncommon','Single Target, AoE and Burst across fights earn Uncommon without Cleave')
local practiceKey='WARLOCK:1:damage:Affliction'
local savedPractice=ForeverCoachingDB.journeyRotationPractice[journeyGuid]
local originalContext=ForeverCoaching.EncounterCoach.GetCombatContext
ForeverCoaching.EncounterCoach.GetCombatContext=function() return {class='WARLOCK',tree=1,role='damage'} end
local journeyEvents=ForeverCoachingJourneyMilestoneEvents
local function reloadPractice()
 journeyEvents.scripts.OnEvent(journeyEvents,'PLAYER_ENTERING_WORLD')
 table.remove(TestTimers)()
end
awards.scenarioRotationPractice=nil
savedPractice[practiceKey]={single=true,aoe=true,burst=true}
reloadPractice()
assert(awards.scenarioRotationPractice=='Uncommon','Previously saved scenario flags award points at login without Cleave')
reloadPractice()
assert(awards.scenarioRotationPractice=='Uncommon','Reload preserves the same saved award')
ForeverCoaching.EncounterCoach.GetCombatContext=originalContext
ForeverCoaching.SpecScenarios.ForCurrent=oldForCurrent
C_AddOns,UnitLevel,SimGearForeverPanel=oldAddOns,oldLevel,oldSimGear
ForeverCoachingDB.journeyGearReviews=oldGearReviews
local function journeyFilter(label)
 for _,widget in ipairs(TestFrames) do
  if widget.text==label and not widget.navigationIndex and widget.scripts.OnClick and widget:IsShown() then
   widget.scripts.OnClick(widget);return
  end
 end
 error('Missing Journey filter '..label)
end
local journeyFC=ForeverCoaching
local originalProfessionRank=journeyFC.CraftedItems.GetProfessionRank
journeyFC.CraftedItems.GetProfessionRank=function(_,id)
 if id==333 then return 120 elseif id==197 then return 174 elseif id==393 then return 300 end
end
journeyFilter('Professions')
local tailoring,skinning,rankLabel,finishLabel
for _,widget in ipairs(TestFrames) do
 if widget.text=='Tailoring' and widget.underline and widget:IsShown() then tailoring=widget end
 if widget.text=='Skinning' and widget.underline and widget:IsShown() then skinning=widget end
 if widget.text=='Skill 120 / 300' and widget:IsShown() then rankLabel=widget end
 if widget.parent==journeyPanel and widget.text=='1850' and widget:IsShown() then finishLabel=widget end
end
assert(finishLabel and finishLabel.anchor[4]<finishLabel.anchor[2]:GetWidth(),'The finish marker leaves space for future checkpoints')
assert(tailoring and rankLabel and tailoring.parent==rankLabel.parent,'Learned professions and rank share the fixed selector header')
tailoring.scripts.OnClick(tailoring)
assert(rankLabel.text=='Skill 174 / 300' and tailoring.underline:IsShown(),'Selecting Tailoring switches the active profession and its rank')
assert(skinning).scripts.OnClick(skinning)
for _,widget in ipairs(TestFrames) do
 assert(widget.text~='Learn a rare recipe for your spec' or not widget:IsShown(),'Skinning has no recipe milestone')
end
journeyFC.CraftedItems.GetProfessionRank=originalProfessionRank
local originalContext=journeyFC.EncounterCoach.GetCombatContext
journeyFC.EncounterCoach.GetCombatContext=function()return {class='WARLOCK',tree=1,spec='Affliction',role='damage'}end
journeyFilter('Talents')
local capstone
for _,widget in ipairs(TestFrames) do
 if widget.text=='Unlock Wrack' and widget:IsShown() then capstone=widget end
end
assert(capstone,'The active specialization supplies its Wowhead Forever capstone')
local browser=journeyFC.GuideBrowser
local oldClass,oldBuild,oldActivity=browser.class,browser.buildID,browser.activity
capstone.parent.scripts.OnClick(capstone.parent)
journeyFC.EncounterCoach.GetCombatContext=originalContext
browser.class,browser.buildID,browser.activity=oldClass,oldBuild,oldActivity
local outlined
for _,widget in ipairs(TestFrames) do -- the kept Talent Builds page reuses its nodes
 if widget.pointer and widget:IsVisible() and widget.pointer:IsShown() then outlined=widget;break end
end
assert(outlined,'Clicking the Wrack milestone opens Talent Builds and outlines its node')
journeyFC.EncounterCoach.GetCombatContext=function()return {class='WARLOCK',tree=1,spec='Affliction',role='damage'}end
journeyButton.scripts.OnClick(journeyButton)
journeyFilter('Spell practice')
local trainerGoal
for _,widget in ipairs(TestFrames) do
 if widget.text=='Complete your core rotation' and widget:IsShown() then trainerGoal=widget end
end
assert(trainerGoal and not trainerGoal.parent.scripts.OnClick,'Core rotation milestone is passive')
journeyButton.scripts.OnClick(journeyButton)
journeyFilter('Spell practice')
local quizCard
for _,widget in ipairs(TestFrames) do
 if widget.text=='Test Your Combat Knowledge' and widget:IsShown() then quizCard=widget end
end
local oldQuizzes=ForeverCoachingDB.journeyQuizzes
ForeverCoachingDB.journeyQuizzes=nil
local realScenarios=journeyFC.SpecScenarios.ForCurrent
journeyFC.SpecScenarios.ForCurrent=function(self,context,...)
 if context.class~='WARLOCK' then return {scenarios={}} end
 return {scenarios={{id='aoe',title='Area damage',steps={{spell='Hellfire',when='A short-lived pack surrounds you.',action='Channel Hellfire.',why='The pack is close.'}}},
  {id='resources',title='Mana',steps={{spell='Fear'},{spell='Death Coil'},{spell='Life Tap',when='You are low on mana and safe.',action='Use Life Tap.',why='Recover mana safely.'}}}}}
end
local awardsBeforeQuiz = ForeverCoachingDB.journeyAwards
ForeverCoachingDB.journeyAwards = {}
TestLazyQuizCaptions = true
assert(quizCard).parent.scripts.OnClick(quizCard.parent)
TestLazyQuizCaptions = nil
local quiz=ForeverCoachingJourneyQuiz
assert(quiz:IsShown() and not ForeverCoachingFrame:IsShown(),'The quiz opens separately')
assert(#quiz.options == 4)
for _, button in ipairs(quiz.options) do
 local label = assert(button:GetFontString(), 'An initially blank answer button has its own caption')
 assert(label:GetText() == button:GetText() and label:GetText() ~= '', 'The attached caption displays the answer text')
 label.GetStringHeight = function() return 70 end
end
quiz:LayoutText()
for _, button in ipairs(quiz.options) do
 assert(button:GetHeight() == 84, 'The caption height determines the answer button height')
end
local firstPrompt=quiz.prompt.text
assert(firstPrompt:find('What should you do?',1,true))
for question=1,8 do
  local expected,labels=nil,{}
  for name,card in pairs(journeyFC.CombatQuizCards) do
   if quiz.prompt.text:find(card[2],1,true) or quiz.prompt.text:find(card[3],1,true) then expected=name end
  end
  for _,button in ipairs(quiz.options) do
   local label=button.text:sub(4)
   assert(journeyFC.CombatQuizCards[label] and not labels[label])
   assert(not quiz.prompt.text:find(label,1,true))
   labels[label]=true
  end
  local correct
  for _,button in ipairs(quiz.options) do if button.text:sub(4)==expected then correct=button end end
 correct.scripts.OnClick(correct)
 assert(quiz.feedback.text:find('Correct.',1,true))
 assert(quiz.feedback.text:find(journeyFC.CombatQuizCards[expected][4],1,true))
 if question==1 then
  local locale=journeyFC.Localization
  local originalPrompt,originalFeedback=quiz.prompt.text,quiz.feedback.text
  for _,language in ipairs({'es','ro','fr','de','pt','it','zhcn','ru','da','nb','sv','ja','ar'}) do
  assert(locale:SetLanguage(language))
  assert(quiz.prompt.text~=originalPrompt and quiz.feedback.text~=originalFeedback)
  assert(quiz.prompt.text:find(locale:Text('quiz.what_to_do'),1,true))
  assert(quiz.feedback.text:find(locale:Text('quiz.correct'),1,true))
  for _, button in ipairs(quiz.options) do
   assert(button:GetFontString():GetText() == button:GetText() and button:GetText() ~= '')
  end
  assert(quiz.advance:IsShown(),'Switching languages preserves the answered state')
  end
  assert(locale:SetLanguage('en'))
  assert(quiz.prompt.text==originalPrompt and quiz.feedback.text==originalFeedback)
 end
 quiz.advance.scripts.OnClick(quiz.advance)
end
assert(ForeverCoachingDB.journeyQuizzes[UnitGUID('player')]['WARLOCK:1:damage'])
assert(ForeverCoachingDB.journeyAwards[UnitGUID('player')].spellQuiz == 'Rare', 'Passing the quiz saves the Rare Journey award')
quiz.advance.scripts.OnClick(quiz.advance)
quizCard.parent.scripts.OnClick(quizCard.parent)
assert(quiz.prompt.text~=firstPrompt,'Retakes rotate the live scenario pool')
local asked=quiz.prompt.text
quiz.scripts.OnEvent(quiz,'SPELLS_CHANGED')
assert(quiz.prompt.text==asked,'New spell data for the same spec must not restart the quiz')
journeyFC.EncounterCoach.GetCombatContext=function()return {class='MAGE',tree=1,spec='Arcane',role='damage'}end
quiz.scripts.OnEvent(quiz,'PLAYER_SPECIALIZATION_CHANGED')
assert(quiz.prompt.text:find('No combat questions',1,true) and not quiz.options[1]:IsShown())
journeyFC.SpecScenarios.ForCurrent=realScenarios
quiz:Hide()
ForeverCoachingDB.journeyQuizzes=oldQuizzes
ForeverCoachingDB.journeyAwards=awardsBeforeQuiz
ForeverCoachingFrame:Show()
journeyFC.EncounterCoach.GetCombatContext=originalContext
browser.class,browser.buildID,browser.activity=oldClass,oldBuild,oldActivity
local originalMap=rawget(_G,'C_Map')
local x=.345
rawset(_G,'C_Map',{
 GetBestMapForUnit=function(unit) assert(unit=='player');return 1 end,
 GetPlayerMapPosition=function()return {GetXY=function()return x,.627 end} end,
})
navigation[8].scripts.OnClick(navigation[8])
local resourceEntry,coordinates
for _,widget in ipairs(TestFrames) do
 if widget.text=='34.5, 62.7' and widget:IsShown() then coordinates=widget end
 if widget.text=='Scout Warcraft Logs' and widget:IsShown() then resourceEntry=widget.parent end
end
local compass=assert(coordinates).parent
local lineCount=0
for _,widget in ipairs(TestFrames) do
 if widget.frameType=='Line' and widget.parent==compass and widget:IsShown() then lineCount=lineCount+1 end
end
assert(lineCount==5 and compass.anchor[1]=='TOPRIGHT',
 'Resources displays only a compass and player coordinates in the card corner')
x=.5;compass.scripts.OnUpdate(compass,.5)
assert(coordinates.text=='50.0, 62.7','Coordinates refresh as the player moves')
rawset(_G,'C_Map',originalMap)
local mapCard=compass.parent
resourceEntry.scripts.OnClick(resourceEntry)
local linkVisible=false
for _,widget in ipairs(TestFrames) do
 if widget.parent==mapCard and widget.text=='https://forever.warcraftlogs.com/' and widget:IsShown() then linkVisible=true end
end
assert(linkVisible,'Selecting a resource updates the copyable link on the card')
local companionEntry
for _,widget in ipairs(TestFrames) do
 if widget.label and widget.label.text=='Companion Addons' and widget:IsShown() then companionEntry=widget end
end
assert(companionEntry,'Companion Addons is in the Resource Journal')
companionEntry.scripts.OnClick(companionEntry)
local download,copy
for _,widget in ipairs(TestFrames) do
 if widget:IsShown() and widget.text=='https://www.curseforge.com/wow/addons/simgearforever' and widget.parent==mapCard then download=widget end
 if widget:IsShown() and widget.text=='Copy Download Link' then copy=widget end
end
assert(download and copy,'Companion Addons exposes its verified download link')
copy.scripts.OnClick(copy)
assert(download.highlighted,'Copy Download Link selects the URL')
-- The Language list belongs to the dashboard (it opened behind it as a separate window).
local languageRow
for _,frame in ipairs(TestFrames)do if frame.text=='Română' then languageRow=frame end end
local inside=false;local up=languageRow and languageRow.parent;while up do if up==ForeverCoachingFrame then inside=true end;up=up.parent end
assert(inside,'Language menu must be part of the dashboard')
assert(languageRow.parent.languageCaption==languageRow,'Română must use a dedicated caption independent of the button font state')
ForeverCoaching:OpenLanguageMenu()
local nativeRows=0
for _,row in ipairs(TestFrames) do
 if row.parent==languageRow.parent.parent and row.languageCaption and row:IsShown() then
  nativeRows=nativeRows+1
  assert(row.anchor[1]=='TOPRIGHT' and row.anchor[3]=='TOPRIGHT','Rows must align to the menu top edge at both ends')
 end
end
assert(nativeRows==14,'All fourteen native captions must have visible rows')
local languageButton=languageRow.parent.parent.parent
languageButton.scripts.OnClick(languageButton)
print('PASS: all nine dashboard tabs share compact navigation and non-overlapping toolbars; talent class icons retain their original colors.')`);

run(`local fc=ForeverCoaching
local parent=CreateFrame('Frame');parent:SetSize(730,580)
local factionProvider=rawget(_G,'UnitFactionGroup')
rawset(_G,'UnitFactionGroup',function(unit) assert(unit=='player');return 'Alliance' end)
local alliance=fc.ClassicTheme:Dropdown(parent,140)
assert(alliance.copperSurface.texture:find('AlliancePatina.tga',1,true))
assert(alliance.color[3]>alliance.color[1],'Alliance control chrome uses the cool palette')
local allianceReport=fc.ClassicTheme:ReadingStyle('report')
assert(allianceReport.border[3]>allianceReport.border[1] and allianceReport.accent[3]>allianceReport.accent[1],'Alliance report outlines stay blue')
assert(not fc.ClassicTheme:Dropdown(parent,112,false).copperSurface,'The header selector has a plain fill')
for _,kind in ipairs({'book','legacy','faction'}) do
 local document=fc.ClassicTheme:Document(parent,-60,kind)
 local group=document:Group('Heading','Body')
 local heading=fc.ClassicTheme:ReadingStyle(kind).title
 assert(heading[3]>heading[1],'Alliance documents use blue headings')
 if kind~='faction' then
  assert(document.panel.color[3]>document.panel.color[1] and document.panel.copperSurface,'Alliance book and report panels use textured blue surfaces')
 else
  assert(document.panel.color[4]==0 and group.copperSurface,'Alliance gear keeps the background visible behind its textured cards')
 end
end
for _,name in ipairs({'Resources','Professions','Tutorial'}) do
 local page
 for _,widget in ipairs(TestFrames) do
  if widget.navigationIndex and widget.text==name then widget.scripts.OnClick(widget);break end
 end
 for _,widget in ipairs(TestFrames) do
  if widget.sharedFactionStyle and widget:IsShown() then page=widget end
 end
 assert(page and not fc.ClassicTheme:ForFrame(page):IsAlliance(),name..' uses the shared style for Alliance')
 local dropdown
 for _,widget in ipairs(TestFrames) do
  if widget.parent==page and widget.guideMenu then dropdown=widget;break end
 end
 if name=='Resources' then
  assert(not dropdown,'Resources has no class or spec picker')
 elseif name=='Professions' then
  assert(dropdown and dropdown.copperSurface.texture:find('CopperPatina.tga',1,true),name..' uses the shared picker artwork')
 end
end
fc:OpenSetupTutorial()
assert(ForeverCoachingSetupTutorial.color[1]>ForeverCoachingSetupTutorial.color[3],'The standalone tutorial uses the shared warm backdrop')
local tutorial=ForeverCoachingSetupTutorial
local movable=true
local setMovable=ForeverCoachingFrame.SetMovable
ForeverCoachingFrame.SetMovable=function(self,value) movable=value;setMovable(self,value) end
assert(tutorial:GetParent()==UIParent and tutorial.overlay:GetParent()==ForeverCoachingFrame,'The tutorial has an independent anchor and dims only the dashboard')
local oldRevision=ForeverCoachingDB.setupTutorialRevision
for _,name in ipairs(UISpecialFrames) do assert(name~='ForeverCoachingSetupTutorial','Escape must not dismiss setup') end
tutorial:Hide()
assert(ForeverCoachingDB.setupTutorialRevision==oldRevision,'Hiding setup must not mark it complete')
fc:OpenSetupTutorial()
local function nextTutorialStep()
 for _,widget in ipairs(TestFrames) do
  if widget.parent==tutorial and (widget.text=='Next' or widget.text=='Done') then widget.scripts.OnClick(widget);return end
 end
 error('Missing tutorial navigation')
end
for _,label in ipairs({'My Journey','Talent Builds','Learn','Scenarios','Optimization','My Logs','My Logs','My Logs','Gear','Professions','Resources','Tutorial'}) do
 nextTutorialStep()
 local selected
 for _,widget in ipairs(TestFrames) do
  if (widget.navigationIndex or widget.text=='My Journey') and widget.underline and widget.underline:IsShown() then selected=widget.text;break end
 end
 assert(selected==label and tutorial.overlay:IsShown(),'Tour opens and highlights '..label)
 assert(not movable,'The dashboard stays fixed while the tour points at a tab')
 assert(ForeverCoachingDB.setupTutorialRevision==oldRevision,'Every step precedes completion')
end
nextTutorialStep()
assert(not tutorial:IsShown() and not tutorial.overlay:IsShown() and ForeverCoachingDB.setupTutorialRevision==2,'Done records completion and clears the dimmer')
assert(movable,'Finishing the tour restores dashboard dragging')
ForeverCoachingDB.setupTutorialRevision=oldRevision
fc:OpenSetupTutorial()
local skip
for _,widget in ipairs(TestFrames) do
 if widget.parent==tutorial and widget.text=='Skip tutorial' then skip=widget;break end
end
assert(skip and skip:IsShown(),'Skip is available on the first step')
skip.scripts.OnClick(skip)
assert(not tutorial:IsShown() and not tutorial.overlay:IsShown() and ForeverCoachingDB.setupTutorialRevision==2,'Skip dismisses the tutorial and prevents the same startup tour from replaying')
ForeverCoachingDB.setupTutorialRevision=oldRevision
fc:OpenSetupTutorial()
assert(tutorial.closeButton:IsShown(),'The standalone tutorial has a close button on startup')
tutorial.closeButton.scripts.OnClick(tutorial.closeButton)
assert(not tutorial:IsShown() and not tutorial.overlay:IsShown() and ForeverCoachingDB.setupTutorialRevision==2,'Close dismisses the same startup tour just like Skip')
ForeverCoachingFrame.SetMovable=setMovable
rawset(_G,'UnitFactionGroup',function() return 'Horde' end)
local hordeReport=fc.ClassicTheme:ReadingStyle('report')
assert(hordeReport.border[1]>hordeReport.border[3] and hordeReport.accent[1]>hordeReport.accent[3],'Horde report outlines are bronze')
local horde=fc.ClassicTheme:Dropdown(parent,140)
assert(horde.copperSurface.texture:find('CopperPatina.tga',1,true))
rawset(_G,'UnitFactionGroup',factionProvider)
local book=fc.ClassicTheme:Document(parent,-60,'book')
book:Group('Ability','|cffffcc66Why:|r Recorded use')
book:Finish()
assert(book.style=='book' and book.panel.color[1]>.7 and book.groups[1].body.text:find('|cff694124',1,true),'Book pages use parchment and readable ink')
local legacy=fc.ClassicTheme:Document(parent,-60,'legacy')
legacy:Group('Dungeon totals','Recorded output')
legacy:Finish()
assert(legacy.panel.classicArtwork and legacy.panel.color[4]<1,'Legacy pages show background artwork beneath the report')
assert(not legacy.groups[1].copperSurface,'My Logs and Optimization retain the regular legacy text bars')
assert(legacy.scroll.scripts.OnScrollRangeChanged and legacy.scroll.scripts.OnVerticalScroll,'My Logs and Optimization synchronize with their right scrollbar')
local collection=fc.ClassicTheme:Document(parent,-60,'faction')
assert(collection.scroll.scripts.OnScrollRangeChanged and collection.scroll.scripts.OnVerticalScroll,'Gear synchronizes with its right scrollbar')
collection.scroll:SetWidth(660)
collection:Tiles({{name='First',why='One'},{name='Second',why='Two'},{name='Third',why='Three'}})
collection:Finish()
local tiles=collection.tileGrid.tiles
assert(tiles[2].anchor[2]>tiles[1].anchor[2] and tiles[3].anchor[3]==tiles[1].anchor[3],'Gear stats share a tile row on wide screens')
collection.scroll:SetWidth(350);collection:Layout()
assert(tiles[2].anchor[2]==tiles[1].anchor[2] and tiles[2].anchor[3]<tiles[1].anchor[3],'Narrow collections reflow into one column')
collection:Reset();collection:Group('Alternate mode','Separate guide');collection:Finish()
assert(not collection.tileGrid:IsShown(),'Switching Gear modes hides old tiles')
`);
run(`local browser=ForeverCoaching.GuideBrowser;local planner=ForeverCoaching.BuildPlanner
browser.activity='raids'
for _,class in ipairs(planner.classes)do
 local expected={}
 for _,choice in ipairs(planner:GetVisibleSpecBuilds(class,'raids',60))do if choice.build then expected[planner:GetBuildDisplayName(class,choice.build)]=true end end
 local seen={};local count=0
 for _,option in ipairs(browser:BuildOptions(class))do
  assert(option.icon,class..' / '..option.label..' has a specialization icon')
  assert(expected[option.label] and not seen[option.label],'Spec menu must match main Talent Builds choices with no duplicate labels')
  seen[option.label]=true;count=count+1
 end
 local expectedCount=0;for _ in pairs(expected)do expectedCount=expectedCount+1 end
 assert(count==expectedCount,'No main specialization may be lost')
 browser.class=class;browser.buildID='obsolete-build';local _,build=browser:GetContext()
 if count>0 then local present=false;for _,option in ipairs(browser:BuildOptions(class))do if option.value==build.id then present=true end end;assert(present,'Old selections must resolve to a visible main spec')end
end
print('PASS: all nine classes use only unique main Talent Builds choices, preserve hybrid specs and resolve old selections.')`);
run(`local fc=ForeverCoaching;local browser=fc.GuideBrowser
local coach,current=fc.EncounterCoach,fc.SpecScenarios.ForCurrent
local live,detected
fc.EncounterCoach={GetBuildContext=function()return live end}
fc.SpecScenarios.ForCurrent=function(_,_,identityOnly)assert(identityOnly,'Only identity is needed');return detected end
local function opened()local _,build=browser:GetContext();return build end
local function label()return fc.BuildPlanner:GetBuildDisplayName('PALADIN',opened())end
browser.class=nil;browser.buildID=nil;live={class='PALADIN'}
detected={treeIndex=3,role='damage'};assert(label()=='Retribution','Pages open on your own specialization, not '..label())
detected={treeIndex=2,role='tank'};assert(label()=='Protection',label())
detected={available=false};assert(opened().id==browser:BuildOptions('PALADIN')[1].value,'Unknown specialization keeps the first')
local holy=browser:BuildOptions('PALADIN')[1].value
detected={treeIndex=3,role='damage'}
live.id=holy;assert(opened().id==holy,'A selected build wins');live.id=nil
browser.buildID=holy;assert(opened().id==holy,'A browsed build wins')
browser.buildID=nil;browser.class='MAGE';assert(opened().id==browser:BuildOptions('MAGE')[1].value,'Another class opens on its first specialization')
browser.class=nil;fc.EncounterCoach=coach;fc.SpecScenarios.ForCurrent=current
print('PASS: reading pages open on the detected specialization unless a build was picked.')`);
run(`local fc=ForeverCoaching;local browser=fc.GuideBrowser;local get=browser.GetContext
local role='healer';browser.GetContext=function()return 'PALADIN',{id='x',role=role,talents={},title='Holy'},{class='PALADIN'}end
local learn=CreateFrame('Frame');learn:SetSize(730,580);fc:BuildEncounterLearningPage(learn,'Learn')
local tab,picker
for _,f in ipairs(TestFrames)do
 local a=f.parent;while a and a~=learn do a=a.parent end
 if a and f.text=='Helpful & utility' and f.scripts.OnClick then tab=f end
 if a and f.guideMenu and not picker then picker=f end
end
assert(tab and picker,'Learn has chapter tabs and a class picker')
local group=tab.parent
assert(group.selected==2,'A healer build opens on Helpful & utility')
local function changeClass()
 picker.scripts.OnClick(picker)
 for _,f in ipairs(TestFrames)do
  local a=f.parent;while a and a~=picker.guideMenu do a=a.parent end
  if a and f.text=='Mage' and f.scripts.OnClick then f.scripts.OnClick(f);return end
 end
 error('No class row')
end
role='damage';changeClass();assert(group.selected==1,'Leaving a healer returns to the first tab')
tab.scripts.OnClick(tab);changeClass();assert(group.selected==2,'Between damage builds the chosen tab stays')
group.buttons[1].scripts.OnClick(group.buttons[1]);role='healer';changeClass();assert(group.selected==2,'Changing to a healer opens Helpful & utility')
browser.GetContext=get;browser.class=nil;browser.buildID=nil
print('PASS: Learn opens healers on Helpful & utility.')`);
run(`local fc=ForeverCoaching;local browser=fc.GuideBrowser;browser.class='MAGE';browser.buildID=nil
local saved=ForeverCoachingDB;ForeverCoachingDB=nil
local learn=CreateFrame('Frame');learn:SetSize(730,580);fc:BuildEncounterLearningPage(learn,'Learn')
local toggle,book,turn,back
for _,f in ipairs(TestFrames)do
 local a=f.parent;while a and a~=learn do a=a.parent end
 if a and f.text=='Instant pages' and f.scripts.OnClick then toggle=f end
 if a and f.pageTurnDirection==1 then turn=f;book=f.parent end
 if a and f.pageTurnDirection==-1 then back=f end
end
assert(toggle and turn and back,'Learn has the Instant pages button')
turn.scripts.OnClick(turn);assert(book.scripts.OnUpdate,'Pages turn with the animation at first')
book.scripts.OnUpdate(book,.52);assert(not book.scripts.OnUpdate and back:IsShown())
toggle.scripts.OnClick(toggle);assert(ForeverCoachingDB.instantPages and toggle.themeSelected,'The choice is saved, also on a new install')
back.scripts.OnClick(back);assert(not book.scripts.OnUpdate and not back:IsShown(),'The page changes at once')
toggle.scripts.OnClick(toggle);assert(ForeverCoachingDB.instantPages==nil and not toggle.themeSelected)
turn.scripts.OnClick(turn);assert(book.scripts.OnUpdate,'The animation is back')
book.scripts.OnUpdate(book,.52)
ForeverCoachingDB=saved;browser.class=nil
print('PASS: Instant pages skips the page animation and is saved.')`);
run(`local fc=ForeverCoaching
local sources,evidence,preview=fc.GuideSources,fc.RecordedAbilityEvidence,fc.SpecScenarios.ForPreview
local function lessons(class,spec,role,names)
 local steps={};for i,name in ipairs(names)do steps[i]={spell=name,when='Ready',action='Press '..name..'.'}end
 fc.SpecScenarios.ForPreview=function()return {scenarios={{id='single',steps=steps}}}end
 fc.GuideSources={specs={[class]={{spec}}},ForBuild=function()return {tree=1}end}
 local abilities={};for _,name in ipairs(names)do abilities[name:lower():gsub('[^%w]','')]={name=name}end
 fc.RecordedAbilityEvidence={schema=4,specs={[class..':'..spec:lower()..':'..(role=='tank' and 'tank' or 'dps')]={abilities=abilities}}}
 local order,when={},{}
 for i,page in ipairs(fc:GetLearnSpellbookPages(class,{role=role},'rotation'))do order[i]=page.item.name;when[page.item.name]=page.step.when end
 return table.concat(order,', '),when
end
local order,when=lessons('MAGE','Fire','damage',{'Fireball','Scorch','Pyroblast','Fire Blast','Flamestrike'})
assert(order=='Flamestrike, Scorch, Fire Blast, Pyroblast',order)
assert(when.Scorch:find('Your main spell',1,true))
order=lessons('ROGUE','Subtlety','damage',{'Eviscerate','Slice and Dice','Rupture'})
assert(order=='Rupture, Slice and Dice, Eviscerate',order)
order,when=lessons('PALADIN','Protection','tank',{'Righteous Fury'})
assert(when['Righteous Fury']=='Always on while you tank. Turn it on again after a death.')
fc.GuideSources,fc.RecordedAbilityEvidence,fc.SpecScenarios.ForPreview=sources,evidence,preview
print('PASS: older dungeon lessons agree with the rotation guide.')`);
run(`local fc=ForeverCoaching;local browser=fc.GuideBrowser
local fingerprints={}
for _,label in ipairs({'Arcane','Fire','Frost'})do
 browser.class='MAGE';browser.buildID=nil
 for _,option in ipairs(browser:BuildOptions('MAGE'))do if option.label==label then browser.buildID=option.value end end
 assert(browser.buildID,'Missing expected Mage spec: '..label)
 local class,build=browser:GetContext();local guide=fc.SpecScenarios:ForPreview(class,build)
 local lessons=browser:LessonsFor(class,build);assert(#lessons>0,'Selected spec needs its own ability lessons')
 local signature={};for _,lesson in ipairs(lessons)do assert(type(lesson.description)=='string' and lesson.description~='','Ability lessons need a real effect');signature[#signature+1]=lesson.name..':'..lesson.when..':'..lesson.description end
 signature=table.concat(signature,'|');assert(not fingerprints[signature],'Mage specs must not all use the same ability list');fingerprints[signature]=true
 assert(guide.spec==label,'Scenario guide must belong to the selected spec')
 local gear=fc.GearGuide:ForBuild(class,build,60);assert(gear.buildId==build.id and gear.spec==label,'Gear must retain the selected allocation and specialization')
 local selectedTalents={};for _,talent in ipairs(build.talents)do selectedTalents[talent.name]=true end
 for _,note in ipairs(gear.talentNotes)do assert(selectedTalents[note.name],'Gear interactions must come from the selected talents')end
end
for _,class in ipairs(fc.BuildPlanner.classes)do for _,option in ipairs(browser:BuildOptions(class))do
 browser.class=class;browser.buildID=option.value;local _,build=browser:GetContext()
 local guide=fc.SpecScenarios:ForPreview(class,build)
 if guide.available then assert(#browser:LessonsFor(class,build)>0,class..' / '..option.label..': missing spec lessons')end
end end
print('PASS: real Arcane/Fire/Frost content differs; scenario and gear identity, allocation-specific interactions and all nine class lesson sets remain tied to selection.')`);
run(`local fc=ForeverCoaching
local dictionary=fc.LocaleMessages.ro
local function hasTranslation(key,english)
 assert(fc.LocaleDefaults[key]==english, 'Stale or missing Gear source for '..tostring(key))
 assert(dictionary[key] and dictionary[key]~=english, 'Missing Romanian Gear message '..key)
end
for _,class in ipairs(fc.BuildPlanner.classes) do
 for _,build in ipairs(fc.BuildPlanner:GetBuilds(class)) do
  for _,level in ipairs({1,19,20,39,40,59,60}) do
   local guide=fc.GearGuide:ForBuild(class,build,level)
   assert(guide.available)
   for _,row in ipairs(guide.stats) do
    hasTranslation(row.nameMessage,row.name)
    hasTranslation(row.whyMessage,row.why)
   end
   if level<60 then hasTranslation(guide.planMessage,guide.plan) end
  end
 end
end
print('PASS: every bundled Gear build and bracket boundary resolves Romanian priorities, descriptions and leveling plans.')`);
run(`local fc=ForeverCoaching
local browser=fc.GuideBrowser
browser.class='WARLOCK'
for _,option in ipairs(browser:BuildOptions('WARLOCK')) do
 if option.label=='Affliction' then browser.buildID=option.value;break end
end
local parent=CreateFrame('Frame',nil,UIParent)
local reference=fc:GuidePicker(parent,0,0,200,function()end,true)
reference:SetOptions({{value='WARRIOR:fury',label='Warrior / Fury'},{value='WARRIOR:protection',label='Warrior / Protection'}},'WARRIOR:fury')
local axe=fc.ClassicTheme:SpecIcon('WARRIOR',2,'Fury')
local selectedIcon
for _,widget in ipairs(TestFrames) do
 if widget.parent==reference and widget.pickerIcon and widget:IsShown() then selectedIcon=widget.texture end
end
assert(selectedIcon==axe,'The selected reference spec uses the same Fury icon as Talent Builds')
reference.scripts.OnClick(reference)
local rowIcon
for _,widget in ipairs(TestFrames) do
 if widget.text=='Warrior / Fury' and widget.icon and widget:IsShown() then rowIcon=widget.icon.texture end
end
assert(rowIcon==axe,'The reference spec menu uses the same icon as its selected field')
reference:Hide()
local previousSpellAPI=C_Spell
C_Spell={GetSpellTexture=function(id) return 'FixtureSpellIcon'..id end}
fc:BuildEncounterLearningPage(parent,'Scenarios')
local nextPage
for _,widget in ipairs(TestFrames) do
 if widget.pageTurnDirection==1 and widget.parent.parent==parent then nextPage=widget;break end
end
local book=assert(nextPage).parent
for _,widget in ipairs(TestFrames)do
 if widget.step==1 and widget.parent.parent==book and widget:IsShown() then widget.scripts.OnClick(widget);break end
end
local function displayedSpellIcon(panel)
 for _,widget in ipairs(TestFrames) do
  if widget.parent==panel and widget.width==30 and widget.height==30 and widget.texture and widget:IsShown()
   and widget.texture:find('FixtureSpellIcon',1,true)==1 then return widget.texture end
 end
end
local firstIcon=assert(displayedSpellIcon(book),'Scenarios resolves the first spell icon through the class catalog')
local paperGrain
for _,widget in ipairs(TestFrames) do
 if widget.parent==book and widget.texture then
  assert(not widget.texture:find('ProfessionsPapyrus.tga',1,true),'The spellbook uses its own paper treatment')
  if widget.texture:find('CopperPatina.tga',1,true) then paperGrain=widget end
 end
end
assert(paperGrain and paperGrain.alpha==.13,'The spellbook uses a subtle grain over its bound paper')
local function shows(text)
 for _,widget in ipairs(TestFrames) do
  if widget.parent==book and widget.text==text and widget:IsShown() then return true end
 end
end
local class,build=browser:GetContext()
local steps=fc.SpecScenarios:ForPreview(class,build).scenarios[1].steps
assert(shows('1. '..steps[1].spell) and not shows('2. '..steps[2].spell),'Scenarios open on the first spell lesson')
nextPage.scripts.OnClick(nextPage)
assert(book.scripts.OnUpdate,'The edge arrow animates to the next spell')
book.scripts.OnUpdate(book,.53)
assert(shows('2. '..steps[2].spell) and not shows('1. '..steps[1].spell),'Each spell has its own numbered page')
assert(displayedSpellIcon(book) and displayedSpellIcon(book)~=firstIcon,'Turning the page updates the scenario spell icon')
local learn=CreateFrame('Frame')
fc:BuildEncounterLearningPage(learn,'Learn')
local learnIcon
for _,widget in ipairs(TestFrames) do
 if widget.pageTurnDirection==1 and widget.parent.parent==learn then learnIcon=displayedSpellIcon(widget.parent);break end
end
assert(learnIcon,'Learn resolves its spell icon through the same class catalog')
C_Spell=previousSpellAPI
print('PASS: scenario priorities open directly as numbered spell pages.')`);
const assert=require('assert'),coaching=require('../tools/talent-preview/encounter-coaching.js');
function el(tag,text){return {tag,text,children:[],append(...items){this.children.push(...items)},replaceChildren(){this.children=[]},setAttribute(){}};}
const panel=el('main'),state={build:{id:'guide',title:'Elemental',role:'damage'},level:60,specScenarios:{available:true,spec:'Elemental',contribution:'REMOVE CONTRIBUTION',basis:'REMOVE BASIS',scenarios:[{title:'Single target',trigger:'One target',prepare:'Ready',steps:[{action:'Cast spell',when:'Safe',why:'Damage'}],avoid:'Unsafe casts'}]}};
coaching.render(panel,state,'scenarios',el);
function texts(node){return [node.text,...node.children.flatMap(texts)].filter(Boolean);}
assert(!texts(panel).includes('REMOVE CONTRIBUTION')&&!texts(panel).includes('REMOVE BASIS'));
assert(texts(panel).includes('Single target')&&texts(panel).includes('Why: Damage'));
console.log('PASS: browser scenario picker and action explanations remain, while the two unwanted introductory paragraphs are removed.');
// Exercise the live context provider too; earlier page fixtures replace it.
for(const file of ['Core/TalentSnapshot.lua','Core/EncounterCoach.lua'])run(fs.readFileSync('addons/ForeverCoaching/'+file,'utf8'));
run(`ForeverCoaching.GuideBrowser.class=nil;ForeverCoaching.GuideBrowser.buildID=nil
for _,frame in ipairs(TestFrames)do if frame.navigationIndex and frame.navigationIndex>1 then frame.scripts.OnClick(frame) end end
print('PASS: all reading tabs construct with the real live context provider on a level 2 Shaman.')`);
run('OriginalTheme=ForeverCoaching.ClassicTheme;OriginalGuidePicker=ForeverCoaching.GuidePicker;OriginalGuideSelectors=ForeverCoaching.BuildGuideSelectors');
for(const file of ['UI/ClassicTheme.lua','UI/GuideSelectors.lua','UI/GearGuide.lua'])run(fs.readFileSync('addons/ForeverCoaching/'+file,'utf8'));
run(`local fc=ForeverCoaching;fc.GuideBrowser.class='MAGE';fc.GuideBrowser.buildID=nil
for _,f in ipairs(TestFrames)do f.reopen=nil end -- the UI files were just reloaded: kept pages hold the old code
local gear;for _,f in ipairs(TestFrames)do if f.text=='Gear' and f.navigationIndex then gear=f end end;assert(gear);gear.scripts.OnClick(gear)
local function find(label)for _,f in ipairs(TestFrames)do if f:IsShown() and f.text==label then return f end end end
local levelPicker
for _,widget in ipairs(TestFrames) do
 if widget.guideMenu and widget.text=='Current level' and widget:IsShown() then levelPicker=widget end
end
assert(levelPicker,'Gear needs a visible level selector')
local function chooseBracket(index)
 levelPicker.scripts.OnClick(levelPicker)
 local rows={}
 for _,widget in ipairs(TestFrames) do
  if widget.scripts.OnClick and widget:IsShown() and widget.parent and widget.parent.parent and
   widget.parent.parent.parent==levelPicker.guideMenu then rows[#rows+1]=widget end
 end
 local row=assert(rows[index],'Gear level menu is missing a bracket');row.scripts.OnClick(row)
end
chooseBracket(5)
assert(find('Level 60 stat priorities') and find('Wowhead Forever stat reference'),'Gear previews endgame for a leveling character')
chooseBracket(2)
assert(find('Intellect and Stamina') and not find('Level 60 stat priorities'),'Gear previews the selected leveling bracket')
assert(not find('Crafted items: On'),'Gear no longer contains the profession controls')
local simGearButton
for i=#TestFrames,1,-1 do
 local widget=TestFrames[i]
 if widget.text=='SimGearForever' and widget.scripts.OnClick and widget:IsShown() then simGearButton=widget;break end
end
assert(simGearButton)
assert(simGearButton.scripts.OnClick and not find('Compare an item'),'Gear has one SimGearForever guide button')
assert(simGearButton.width==240 and simGearButton.height==44 and simGearButton:GetFontString().fontSize==18,
 'The centered SimGearForever button stays compact with a larger label')
simGearButton.scripts.OnClick(simGearButton)
assert(find('https://www.curseforge.com/wow/addons/simgearforever'),'The consolidated guide opens with the download link')
for _,section in ipairs({'2. Read the item tooltip','2. Find an upgrade for each slot','2. Read weights and caps together',"3. Check the item pool"}) do
 assert(find(section),'The consolidated guide includes '..section)
end
simGearButton.scripts.OnClick(simGearButton)
assert(find('Intellect and Stamina') and not find('Compare an item'),'The same button returns to the selected Gear stats')
assert(fc.Localization:SetLanguage('ro'))
assert(find('Echipament și optimizare'),'Romanian Gear paints its localized heading')
assert(find('Nivelurile 1–19'),'Romanian Gear paints the selected bracket')
assert(find('Intelect și rezistență'),'Romanian Gear paints caster priorities')
chooseBracket(5)
assert(find('Nivelul 60') and find('Prioritatea atributelor la nivelul 60'),
 'Romanian Gear paints the maximum-level option and stat heading')
assert(fc.Localization:SetLanguage('fr'))
assert(find('Équipement et optimisation') and find('Niveau 60') and find('Priorités de caractéristiques au niveau 60'),
 'French Gear paints the localized header and level-60 guidance')
assert(find(fc.LocaleMessages.fr['gear.limits.general']),'French Gear displays the translated explanatory footer')
chooseBracket(2)
assert(find('Intelligence et Endurance') and find(fc.LocaleMessages.fr['gear.leveling.caster.band1.primary.detail']),
 'French Gear displays both the leveling priority and full equipment explanation')
simGearButton.scripts.OnClick(simGearButton)
assert(find(fc.LocaleMessages.fr['gear.simgear.link']),'French Gear displays the localized companion instructions')
simGearButton.scripts.OnClick(simGearButton)
assert(fc.Localization:SetLanguage('en'))
fc.ClassicTheme=OriginalTheme;fc.GuidePicker=OriginalGuidePicker;fc.BuildGuideSelectors=OriginalGuideSelectors
local tab=assert(find('Professions'));assert(tab.navigationIndex);tab.scripts.OnClick(tab)
local function papyrus()
 local scrollParents={}
 for _,f in ipairs(TestFrames) do
  if f.frameType=='ScrollFrame' and f.parent then scrollParents[f.parent]=true end
 end
 for _,f in ipairs(TestFrames) do
  if scrollParents[f.parent] and (f.texture or ''):find('ProfessionsPapyrus.tga',1,true) and f.parent:IsShown() then return f.parent end
 end
end
local function finishTurn()
 local panel=assert(papyrus())
 assert(panel.scripts.OnUpdate,'A Professions selection starts a roll transition')
 panel.scripts.OnUpdate(panel,.23)
 assert(panel.scripts.OnUpdate,'The new view starts unrolling after the sheet closes')
 panel.scripts.OnUpdate(panel,.39)
 assert(not panel.scripts.OnUpdate)
end
local paper=assert(papyrus())
local scroller
for _,f in ipairs(TestFrames) do if f.parent==paper and f.frameType=='ScrollFrame' then scroller=f end end
assert(not scroller:IsShown(),'The scroll starts fully rolled and covers the document')
paper.scripts.OnUpdate(paper,.39)
assert(scroller:IsShown() and find('1. Tailoring + Enchanting'),'The first view unrolls automatically')
assert(not find('Wowhead Forever'),'Rankings keep the individual profession links in the guide view')
local rolledBottom=paper.anchor[3]
scroller.scripts.OnMouseWheel(scroller,-1);paper.scripts.OnUpdate(paper,.17)
assert(paper.anchor[3]<rolledBottom and paper.anchor[3]>14 and scroller:GetVerticalScroll()>0,
 'Downward scrolling moves the content and progressively unrolls the sheet')
scroller.scripts.OnMouseWheel(scroller,1);paper.scripts.OnUpdate(paper,.17)
assert(math.abs(paper.anchor[3]-rolledBottom)<.01 and scroller:GetVerticalScroll()==0,
 'Upward scrolling returns the sheet to its original open position at the top')
local profession
for _,widget in ipairs(TestFrames) do
 if widget.guideMenu and widget.text=='1. Tailoring' then profession=widget end
end
assert(profession and not profession:IsShown(),'Rankings hides the individual profession picker')
local guideTab=assert(find('Profession guide'));guideTab.scripts.OnClick(guideTab)
finishTurn()
assert(profession:IsShown() and profession.text=='Tailoring','The guide restores the profession picker')
profession.scripts.OnClick(profession)
local leatherworking
for _,f in ipairs(TestFrames) do
 if f:IsShown() and f.text=='Leatherworking' and f.scripts.OnClick then leatherworking=f;break end
end
assert(leatherworking and leatherworking.icon:IsShown() and leatherworking.icon.texture:find('Trade_LeatherWorking',1,true))
leatherworking.scripts.OnClick(leatherworking)
finishTurn()
local fieldIcon=false
for _,f in ipairs(TestFrames) do
 if f.parent==profession and f.pickerIcon and f:IsShown() and f.texture==leatherworking.icon.texture then fieldIcon=true end
end
assert(fieldIcon,'The closed profession picker uses the selected profession icon')
assert(find('Leatherworking') and not find('Recommended pairs'),'Selecting a profession opens its own guide view')
assert(not find('Leveling') and not find('Top pick for Leveling: Tailoring'),'The guide hides goal-dependent controls and recommendations')
assert(find('What to craft for Arcane') and find('Profession specialization') and find('Leveling route') and
 find('225–300') and find('Trainers and skill requirements') and find('Artisan / cap 300') and find('Useful recipes and materials'),
 'The selected profession includes practical guidance inside the addon')
assert(find('https://www.wowhead.com/forever/profession-leveling-guides/leatherworking'),'Wowhead link matches the chosen profession')
assert(find('https://www.wow-professions.com/forever/leatherworking-leveling-guide'),'Profession selection opens the exact Forever leveling guide')
local rankings=assert(find('Rankings'))
assert(rankings.height==28 and rankings:GetFontString().fontSize==13,'Profession views use larger tabs')
rankings.scripts.OnClick(rankings)
finishTurn()
assert(find('Recommended pairs') and not find('Wowhead Forever'),'Rankings restores the comparison and hides the guide links')
assert(not profession:IsShown(),'Returning to Rankings hides the picker again')
local goal=assert(find('Leveling'))
assert(goal.width==145,'The selected goal has room for its icon, text and arrow')
goal.scripts.OnClick(goal)
assert(find('Dungeons'),'The goal menu contains the full Dungeons label')
local gold=assert(find('Gold'));gold.scripts.OnClick(gold)
finishTurn()
assert(find('1. Herbalism + Mining'),'Goal selector must change the recommendation')
assert(find('Top pick for Gold: Herbalism') and profession.text:find('Leatherworking',1,true),
 'Changing goals updates the top recommendation while keeping the viewed profession')
local preparation=assert(find('Preparation'));preparation.scripts.OnClick(preparation)
finishTurn()
assert(profession:IsShown(),'Preparation keeps the profession picker available')
assert(find('Low-cost farming supplies') and not find('While leveling'))
assert(find('Leatherworking preparation') and not find('Professions for this route'),'Gold preparation follows the viewed profession instead of the top pair')
local goldGuide=fc.ProfessionGuide:ForBuild('MAGE',select(2,fc.GuideBrowser:GetContext()),'gold')
for _,entry in ipairs(goldGuide.rankings) do
 if entry.value=='Enchanting' then
  local cards=fc.ProfessionGuide:PreparationForProfession(goldGuide,entry)
  assert(cards[1].title=='Enchanting preparation' and cards[1].body:find('disenchant',1,true))
 end
end
local previous='Gold'
for _,choice in ipairs({{'Leveling','While leveling'},{'Dungeons','Dungeon supplies'},
 {'Raids','Raid priority for Arcane'},{'PvP','PvP potion choice'}}) do
 local picker=assert(find(previous));picker.scripts.OnClick(picker)
 local option=assert(find(choice[1]))
 assert(option.icon and option.icon:IsShown() and option.icon.texture,'Each goal menu row displays its icon')
 option.scripts.OnClick(option)
 finishTurn()
 local selectedIcon=false
 for _,f in ipairs(TestFrames) do
  if f.parent==picker and f.pickerIcon and f:IsShown() and f.texture==option.icon.texture then selectedIcon=true end
 end
 assert(selectedIcon,'The closed goal picker shows the selected goal icon')
 assert(find(choice[2]) and find('Leatherworking preparation') and (choice[1]=='Leveling' or not find('While leveling')))
 previous=choice[1]
end
assert(not find('Recommended pairs') and not find('Automatic crafted items'),'Preparation shows consumable recommendations')
assert(not find('Crafted items: On'),'Professions has no button that does nothing')
local oldProfessions,oldProfessionInfo=GetProfessions,GetProfessionInfo
GetProfessions=function()return 1,2 end
GetProfessionInfo=function(index)if index==1 then return 'Skinning',nil,300,nil,nil,nil,393 end;return 'Mining',nil,175,nil,nil,nil,186 end
gear.scripts.OnClick(gear);tab.scripts.OnClick(tab)
local learned
for _,widget in ipairs(TestFrames) do
 if widget.guideMenu and (widget.text or ''):find('Skinning',1,true) then learned=widget end
end
assert(learned and not learned:IsShown(),'Rankings remembers the learned profession without showing its picker')
local leveling=assert(find('Leveling'));leveling.scripts.OnClick(leveling);local raids=assert(find('Raids'));raids.scripts.OnClick(raids)
finishTurn()
assert(learned.text:find('Skinning',1,true) and find('Top pick for Raids: Alchemy'),'An automatic learned selection also survives goal changes')
GetProfessions=function()return 1,2,3 end
GetProfessionInfo=function(index)
 if index==1 then return 'Skinning',nil,300,300,nil,nil,393 end
 if index==2 then return 'Mining',nil,175,225,nil,nil,186 end
 return 'Cooking',nil,120,150,nil,nil,185
end
local live=assert(find('My Progress'))
live.scripts.OnClick(live)
finishTurn()
assert(find('Skill 300 / 300'),'The progression view reads the actual cap for the selected profession')
local secondary
for _,widget in ipairs(TestFrames) do
 if widget.guideMenu and widget:IsShown() and widget.text=='Skinning' then secondary=widget end
end
assert(secondary,'The progression view has a profession selector')
secondary.scripts.OnClick(secondary)
local cook
for _,widget in ipairs(TestFrames) do
 if widget:IsShown() and widget.text=='Cooking' and widget.scripts.OnClick then cook=widget end
end
assert(cook,'Secondary professions appear in My Progress')
cook.scripts.OnClick(cook)
finishTurn()
assert(find('Skill 120 / 150'),'Selecting Cooking uses its own live rank and cap')
local oldTraining=SlashCmdList.WHATSTRAINING
local oldTrainingFrame=WhatsTrainingFloatingFrame
local training=CreateFrame('Frame')
training:Hide()
local requested
training.professionsPage={recipeList={searchBox={SetText=function(_,value)requested=value end}}}
training.SetProfessionView=function(_,show)assert(show)end
WhatsTrainingFloatingFrame=training
SlashCmdList.WHATSTRAINING=function()training:Show()end
fc:OpenProfessionTraining('Linen Belt')
assert(training:IsShown() and requested=='Linen Belt' and not ForeverCoachingFrame:IsShown())
fc:ToggleWindow()
assert(not training:IsShown() and ForeverCoachingFrame:IsShown())
SlashCmdList.WHATSTRAINING=nil
fc:OpenProfessionTraining('Linen Belt')
assert(ForeverCoachingFrame:IsShown())
SlashCmdList.WHATSTRAINING,WhatsTrainingFloatingFrame=oldTraining,oldTrainingFrame
GetProfessions,GetProfessionInfo=oldProfessions,oldProfessionInfo
print('PASS: dedicated Professions tab, ranked recommendations, both guide sources and saved item toggle.')`);
run(`local reviewButton;for _,f in ipairs(TestFrames)do if f.navigationIndex and f.text=='Optimization' then reviewButton=f end end
assert(reviewButton);reviewButton.scripts.OnClick(reviewButton)
local selector,status
for _,f in ipairs(TestFrames)do if f:IsShown() then
 if f==ForeverCoaching.optimizationView.sectionPicker then selector=f end
 if type(f.text)=='string' and (f.text:find(ForeverCoaching.WarcraftLogs.REPORTS_MISSING,1,true) or f.text:find(ForeverCoaching.WarcraftLogs.REPORTS_LOADING,1,true)) then status=f end
 assert(not (f.title and f.title.text=='WHAT YOU DID WELL'),'Normal review no longer uses generic finding cards')
end end
assert(selector and status,'Comparison selectors and honest missing-data status must exist')
assert(ForeverCoaching.optimizationView.document and ForeverCoaching.optimizationView.sectionPicker,'Optimization uses the same reading document as Learn and Scenarios with an encounter picker')
local ancestor=selector.parent;while ancestor and ancestor~=ForeverCoachingFrame do ancestor=ancestor.parent end
assert(ancestor==ForeverCoachingFrame,'Comparison controls belong to the main dashboard')
assert(not ForeverCoachingWarcraftLogs and not ForeverCoaching.OpenWarcraftLogs,'No standalone Warcraft Logs window remains')
assert(ForeverCoachingFrame.scripts.OnDragStart and ForeverCoachingFrame.scripts.OnDragStop,'Main dashboard remains draggable')
local scenario;for _,f in ipairs(TestFrames)do if f.text=='Scenarios' and f.navigationIndex then scenario=f end end
assert(scenario);scenario.scripts.OnClick(scenario)
local guideMenu;for _,f in ipairs(TestFrames)do if f:IsShown() and f.guidePicker then guideMenu=true end end
assert(not ForeverCoaching.parserScenarioView,'Scenarios is restored to class/spec guides, independent of Optimization')
print('PASS: dungeon rotation controls, missing-data status, restored guide Scenarios, one dashboard and retained dragging.')`);
run(`local fc=ForeverCoaching
fc.CraftedItems.GetProfessionRank=function(_,skill)if skill==165 then return 300,300 end end
fc.EncounterCoach.GetCombatContext=function()return {class='DRUID',tree=2,role='damage'} end
local function click(label,condition)
 for i=#TestFrames,1,-1 do
  local widget=TestFrames[i]
  if widget.text==label and widget:IsShown() and widget.scripts.OnClick and (not condition or condition(widget)) then
   widget.scripts.OnClick(widget)
   return
  end
 end
 error('Could not click '..label)
end
click('My Journey')
click('Professions',function(widget)return not widget.navigationIndex end)
local milestone
for _,widget in ipairs(TestFrames) do
 if widget.text=='Learn a rare recipe for your spec' and widget:IsShown() then milestone=widget end
end
assert(milestone and milestone.parent.scripts.OnClick,'Recipe milestone is clickable')
milestone.parent.scripts.OnClick(milestone.parent)
for _,widget in ipairs(TestFrames) do
 if widget.parent and widget.parent:IsShown() and (widget.texture or ''):find('ProfessionsPapyrus.tga',1,true) then
  local panel=widget.parent
  if panel.scripts.OnUpdate then panel.scripts.OnUpdate(panel,.39) end
 end
end
local found
for _,widget in ipairs(TestFrames) do
 if widget.text=='Rare & Epic Recipes' and widget:IsShown() then found=true end
end
assert(found,'Recipe milestone opens Leatherworking My Progress')
print('PASS: rare recipe milestone opens the relevant My Progress section.')`);
run(fs.readFileSync('addons/ForeverCoaching/UI/EncounterLearning.lua','utf8'));
run(`local fc=ForeverCoaching;local locale=fc.Localization
GetLocale=function()return 'enUS'end
local build
for _,candidate in ipairs(fc.BuildPlanner:GetBuilds('SHAMAN')) do
 if candidate.title=='Enhancement' then build=candidate;break end
end
assert(build,'Enhancement test build missing')
fc.GuideBrowser.GetContext=function()return 'SHAMAN',build end
local parent=CreateFrame('Frame')
assert(locale:SetLanguage('en'))
locale.bodyAudit={}
fc:BuildEncounterLearningPage(parent,'Learn')
local advance
for _,widget in ipairs(TestFrames) do
 if widget.pageTurnDirection==1 and widget.parent.parent==parent then advance=widget;break end
end
assert(advance,'Learn page turn control missing')
local function lookup(key)
 for _,row in ipairs(locale.bodyAudit.Learn or {}) do if row.key==key then return row end end
end
local effect='learn.shaman.flame_shock.effect'
for _=1,#fc:GetLearnReferencePages('SHAMAN',build,'rotation') do
 if lookup(effect) then break end
 advance.scripts.OnClick(advance)
 if not advance.parent.scripts.OnUpdate then break end
 advance.parent.scripts.OnUpdate(advance.parent,.53)
end
local keys={'scenario.enhancement.flame_shock.when','scenario.enhancement.flame_shock.why',effect}
for _,key in ipairs(keys) do
 local row=assert(lookup(key),key..' missing from the actual Learn page')
 assert(row.final==row.original,'English source mismatch for '..key)
end
for _,language in ipairs(locale.languages) do
 local code=language.code
 if code~='en' then
  assert(locale:SetLanguage(code))
  parent.refreshLanguage()
  for _,key in ipairs(keys) do
   local row=assert(lookup(key),key..' missing after switching to '..code)
   assert(row.hasTranslation and row.translated==fc.LocaleMessages[code][key],
    code..' did not resolve the Learn translation: '..key)
   if code=='ar' then
    assert(row.final and row.final~='' and row.final~=row.original,'Arabic text did not reach the Learn FontString')
   else
    assert(row.final==row.translated,code..' body did not reach the Learn FontString: '..key)
   end
  end
 end
end
print('PASS: Enhancement Flame Shock condition, explanation and catalog tooltip update the Learn FontStrings in all 14 languages.')
assert(locale:SetLanguage('ro'))
parent=CreateFrame('Frame')
fc:BuildEncounterLearningPage(parent,'Learn')
for _,widget in ipairs(TestFrames) do
 if widget.pageTurnDirection==1 and widget.parent.parent==parent then advance=widget;break end
end
local fireNova='learn.shaman.fire_nova.rank5.effect'
for _=1,#fc:GetLearnReferencePages('SHAMAN',build,'rotation') do
 if lookup(fireNova) then break end
 advance.scripts.OnClick(advance)
 if not advance.parent.scripts.OnUpdate then break end
 advance.parent.scripts.OnUpdate(advance.parent,.53)
end
local tooltip=assert(lookup(fireNova),'Fire Nova catalog tooltip did not appear')
local condition=assert(lookup('learn.shaman.fire_nova.cleave.when'),'Fire Nova cleave condition did not appear')
for _,row in ipairs({tooltip,condition}) do
 assert(row.hasTranslation and row.final==row.translated and row.final~=row.original)
end
local spell=fc.ForeverSpellCatalog.classes.SHAMAN.spells['Fire Nova']
local function numbers(text)
 local values={};for value in text:gmatch('%d+') do values[#values+1]=value end
 table.sort(values)
 return table.concat(values,',')
end
for _,language in ipairs(locale.languages) do
 local code=language.code
 assert(locale:SetLanguage(code))
 parent.refreshLanguage()
 if code~='en' then
  for _,key in ipairs({fireNova,'learn.shaman.fire_nova.cleave.when','learn.shaman.fire_nova.active_totem.why'}) do
   local available={}
   for _,entry in ipairs(locale.bodyAudit.Learn or {}) do available[#available+1]=entry.key or entry.original end
   local row=assert(lookup(key),code..' missing '..key..' on page with '..table.concat(available,' / '))
   assert(row.hasTranslation and row.final and row.final~='' and row.final~=row.original)
   if code~='ar' then assert(row.final==row.translated) end
  end
 end
 for rank,entry in ipairs(spell.rankEffects) do
  local key=assert(fc.LearnSourceMessages[entry.text])
  assert(key=='learn.shaman.fire_nova.rank'..rank..'.effect')
  assert(numbers(entry.text)==numbers(locale:Text(key)),'Fire Nova rank data changed for '..code)
 end
end
print('PASS: Enhancement Fire Nova reaches the Learn FontStrings in all 14 languages and each rank preserves its own numbers.')
assert(locale:SetLanguage('fr'))
local scenarioPanel=CreateFrame('Frame')
fc:BuildEncounterLearningPage(scenarioPanel,'Scenarios')
local scenarioNext
for _,widget in ipairs(TestFrames) do
 if widget.pageTurnDirection==1 and widget.parent.parent==scenarioPanel then scenarioNext=widget;break end
end
assert(scenarioNext,'Scenarios needs a page-turn control')
for _,widget in ipairs(TestFrames)do
 if widget.step==1 and widget.parent.parent==scenarioNext.parent and widget:IsShown() then widget.scripts.OnClick(widget);break end
end
local function displayedTalent()
 for _,widget in ipairs(TestFrames) do
  if widget.parent==scenarioNext.parent and widget:IsShown() and
    type(widget.text)=='string' and widget.text:find('Talent requis : Stormstrike',1,true) then return true end
 end
end
for _=1,20 do
 if displayedTalent() then break end
 scenarioNext.scripts.OnClick(scenarioNext)
 if not scenarioNext.parent.scripts.OnUpdate then break end
 scenarioNext.parent.scripts.OnUpdate(scenarioNext.parent,.53)
end
assert(displayedTalent(),'The actual Scenario spell page displays the localized requirement and canonical talent name')
print('PASS: Scenarios displays the full French talent requirement.')
local earth=fc.ForeverSpellCatalog.classes.SHAMAN.spells['Earth Shock']
local nativeRank
C_Spell={GetSpellDescription=function(id)nativeRank=id;return 'English client tooltip' end}
assert(locale:SetLanguage('en'))
local native,key,isNative=fc:ResolveLearnEffect(earth.description,earth,true)
assert(native=='English client tooltip' and not key and isNative and nativeRank==10414,
 'Native lookup must use the rank shown in Learn, not the icon rank')
assert(locale:SetLanguage('fr'))
nativeRank=nil
local bundled=fc:ResolveLearnEffect(earth.description,earth,true)
assert(not nativeRank and locale:Text(bundled):find('517 et 545',1,true),
 'An English client must use the French rank-matched bundled effect')
parent=CreateFrame('Frame')
fc:BuildEncounterLearningPage(parent,'Learn')
for _,widget in ipairs(TestFrames) do
 if widget.pageTurnDirection==1 and widget.parent.parent==parent then advance=widget;break end
end
local earthEffect='learn.shaman.earth_shock.effect'
for _=1,#fc:GetLearnReferencePages('SHAMAN',build,'rotation') do
 if lookup(earthEffect) then break end
 advance.scripts.OnClick(advance)
 if not advance.parent.scripts.OnUpdate then break end
 advance.parent.scripts.OnUpdate(advance.parent,.53)
end
local earthRow=assert(lookup(earthEffect),'Earth Shock tooltip did not appear in the Learn book')
assert(earthRow.final==locale:Text(earthEffect,'fr') and earthRow.final:find('517 et 545',1,true))
assert(not nativeRank,'Rendering French Learn text must never use the English API')
GetLocale=function()return 'frFR'end
assert(fc:ResolveLearnEffect(earth.rankEffects[1].text,earth,true)=='English client tooltip' and nativeRank==8042,
 'A matching client should use the first rank only for a first-rank lesson')
C_Spell={GetSpellDescription=function()error('fixture API failure') end}
local legacy=GetSpellDescription
GetSpellDescription=function(id)assert(id==8042);return 'Description française de secours' end
assert(fc:ResolveLearnEffect(earth.rankEffects[1].text,earth,true)=='Description française de secours',
 'Use the legacy API when the matching client has no usable modern description')
GetSpellDescription=function()return ' ' end
local fallback=fc:ResolveLearnEffect(earth.rankEffects[1].text,earth,true)
assert(locale:Text(fallback):find('19 et 22',1,true),'Blank client descriptions must fall back to the same bundled rank')
GetSpellDescription=legacy
C_Spell=nil
GetLocale=function()return 'enUS'end
local label=fc.CreateLocalizedFrame('Frame'):CreateFontString()
for _,language in ipairs(locale.languages) do
 local code=language.code
 assert(locale:SetLanguage(code))
 local totals={spell={0,0},talent={0,0}}
 local function renderEffect(kind,english,spell)
  if type(english)~='string' or english=='' then return end
  local message=fc:ResolveLearnEffect(english,spell,true)
  label:SetText(message)
  assert(label:GetText() and label:GetText()~='',code..' produced an empty '..kind..' rank effect')
  assert(numbers(label:GetText())==numbers(english),code..' changed numbers in '..english)
  local count=totals[kind]
  count[1]=count[1]+1
  if code=='en' or locale:Text(message,code)~=english then count[2]=count[2]+1 end
 end
 for _,catalog in pairs(fc.ForeverSpellCatalog.classes) do
  for _,spell in pairs(catalog.spells) do
   local hasRanks=false
   for _,rank in ipairs(spell.rankEffects or {}) do
    if rank.text and rank.text~='' then hasRanks=true;renderEffect('spell',rank.text,spell) end
   end
   if not hasRanks then renderEffect('spell',spell.description,spell) end
  end
  for _,talent in pairs(catalog.talents) do
   for _,effect in pairs(talent.effects or {}) do renderEffect('talent',effect) end
  end
 end
 print(('Effect coverage %s | spell ranks %d/%d | talent ranks %d/%d'):format(code,
  totals.spell[2],totals.spell[1],totals.talent[2],totals.talent[1]))
end
locale.bodyAudit=nil
`);
if(process.argv.includes('--audit-learn')||process.argv.includes('--strict-learn')){
 const inventory=[];
 const interfaceKeys=fs.readFileSync('localization/learn-interface.tsv','utf8').trimEnd().split(/\r?\n/).slice(1)
  .map(row=>row.split('\t',1)[0]);
 lua.lua_pushjsfunction(L,state=>{
  const [language,kind,field,key,original,translated,final]=Array.from({length:7},(_,i)=>to_jsstring(lua.lua_tostring(state,i+1)));
  inventory.push({language,kind,field,key,original,translated,final});
  return 0;
 });
 lua.lua_setglobal(L,to_luastring('RecordLearnAudit'));
 run(`local fc=ForeverCoaching;local locale=fc.Localization
 GetLocale=function()return 'enUS'end
 C_Spell=nil
 local sourceKeys=fc.LearnSourceMessages or {}
 local entries={};local seen={}
 local function add(kind,field,english,key,spell)
  if type(english)~='string' or english=='' then return end
  local id=kind..'\t'..field..'\t'..(key or '')..'\t'..english
  if not seen[id] then
   seen[id]=true
   entries[#entries+1]={kind=kind,field=field,english=english,key=key,spell=spell}
  end
 end
 for class,catalog in pairs(fc.ForeverSpellCatalog.classes) do
  for name,spell in pairs(catalog.spells) do
   local field=class..' / '..name
   add('effect',field..' / bundled description',spell.description,nil,spell)
   for index,rank in ipairs(spell.rankEffects or {}) do
    add('effect',field..' / rank '..index,rank.text,nil,spell)
   end
  end
  for name,talent in pairs(catalog.talents) do
   for rank,effect in pairs(talent.effects or {}) do
    add('effect',class..' / '..name..' / talent rank '..rank,effect)
   end
  end
  for name,override in pairs(fc.LiveSpellGuidance and fc.LiveSpellGuidance[class] or {}) do
   local field=class..' / '..name..' / hotfix'
   add('effect',field,override.effect,override.effectKey)
   for _,part in ipairs({'when','why'}) do add('guidance',field..' / '..part,override[part],override[part..'Key']) end
  end
 end
 local function pageFields(class,page)
  local field=class..' / '..page.item.name
  local step=page.step or {}
  add('effect',field..' / custom lesson effect',step.learnEffect,step.learnEffectKey)
  for _,part in ipairs({'when','why','action','how'}) do
   -- Action keys take a spell argument and are handled by their separate template tests.
   if part~='action' or not step.actionKey then add('guidance',field..' / '..part,step[part],step[part..'Key']) end
  end
 end
 for _,class in ipairs(fc.BuildPlanner.classes) do
  for _,build in ipairs(fc.BuildPlanner:GetBuilds(class)) do
   for _,category in ipairs({'rotation','utility'}) do
    for _,page in ipairs(fc:GetLearnReferencePages(class,build,category)) do
     if page.choices then for _,choice in ipairs(page.choices) do pageFields(class,choice) end
     else pageFields(class,page) end
    end
   end
   for _,talent in ipairs(build.talents or {}) do
    local lesson=fc.TalentLessons:GetLesson(class,build,talent)
    if lesson then
     local field=class..' / '..talent.name..' / build lesson'
     add('effect',field,lesson.effect)
     add('guidance',field..' / why',lesson.why)
     add('guidance',field..' / build benefit',lesson.buildBenefit)
    end
   end
  end
 end
 local interfaceKeys={${interfaceKeys.map(JSON.stringify).join(',')},'learn.intro.body','Level','Harmful spells','Helpful & utility',
  'When to use it','What it does','What to press'}
 for _,key in ipairs(interfaceKeys) do add('interface',key,fc.LocaleDefaults[key] or key,key) end
 local label=fc.CreateLocalizedFrame('Frame'):CreateFontString()
 for _,language in ipairs(locale.languages) do
  local code=language.code
  assert(locale:SetLanguage(code))
  for _,entry in ipairs(entries) do
   local key=entry.key or sourceKeys[entry.english] or entry.english
   if entry.kind=='effect' and not entry.key then key=fc:ResolveLearnEffect(entry.english,entry.spell,true) end
   local translated=locale:Text(key)
   label:SetText(key)
   RecordLearnAudit(code,entry.kind,entry.field,key,entry.english,translated,label:GetText() or '')
  end
 end`);
 const totals=new Map(),gaps=new Map();
 let renderErrors=0;
 for(const row of inventory){
  const bucket=totals.get(row.language)??{};
  totals.set(row.language,bucket);
  const counter=bucket[row.kind]??{total:0,translated:0};
  bucket[row.kind]=counter;
  counter.total++;
  const rendered=Boolean(row.final)&&(row.language==='ar'||row.final===row.translated);
  if(!rendered)renderErrors++;
  if(rendered&&(row.language==='en'||row.translated!==row.original)){counter.translated++;continue;}
  const id=JSON.stringify([row.kind,row.field,row.key,row.original]);
  const gap=gaps.get(id)??{kind:row.kind,field:row.field,key:row.key,english:row.original,languages:[]};
  gap.languages.push({code:row.language,reason:rendered?'English or identical':'FontString mismatch'});
  gaps.set(id,gap);
 }
 fs.mkdirSync('.local',{recursive:true});
 fs.writeFileSync('.local/learn-universal-audit.json',JSON.stringify({coverage:Object.fromEntries(totals),gaps:[...gaps.values()]},null,2)+'\n');
 const labels={effect:'Spell and talent effects',guidance:'Educational guidance',interface:'Interface text'};
 const report=['# Learn localization audit','',
  'Run `node tests/ReadingPages.Tests.cjs --strict-learn` to refresh this report and fail if coverage is incomplete. The per-entry inventory is written to `.local/learn-universal-audit.json`.','',
  'The automated model and FontString audit uses an English-client fixture. It counts every indexed source entry separately, excludes English fallbacks and identical wording from non-English coverage, and reports the explicitly inventoried interface labels. Live client tooltip paths and full page navigation are exercised by the reading-page regression tests. This report does not verify in-game glyphs or claim an exhaustive live interface inventory.',''];
 for(const [kind,title] of Object.entries(labels)){
  report.push('## '+title,'','| Locale | Translated | Inventoried |','| --- | ---: | ---: |');
  for(const [code,bucket] of totals){
   const {total,translated}=bucket[kind];
   report.push(`| ${code} | ${translated} | ${total} |`);
  }
  report.push('');
 }
 fs.writeFileSync('docs/learn-universal-coverage.md',report.join('\n'));
 console.log(`Learn audit checked ${inventory.length} rendered strings. ${renderErrors} FontString mismatches. ${gaps.size} source entries have gaps. See .local/learn-universal-audit.json.`);
 if(renderErrors||(process.argv.includes('--strict-learn')&&gaps.size))process.exitCode=1;
}
