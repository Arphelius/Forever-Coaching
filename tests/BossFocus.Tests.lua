-- Replay the native adapter, live coach sample and My Logs renderer.
ForeverCoaching={}; SlashCmdList={}
local FC=ForeverCoaching
local function loadModule(p) dofile('addons/ForeverCoaching/'..p..'.lua') end
CreateFrame=function()return {RegisterEvent=function()end,SetScript=function()end} end
local names={'Stormstrike','Lightning Bolt','Earth Shock','Earthbind Totem','Attack'}
GetSpellInfo=function(id)return names[id] end
loadModule('Core/NativeCombat')
loadModule('Core/EncounterCoach')
loadModule('Core/MyLogs')
loadModule('UI/MyLogs')
local M,N,C=FC.MyLogs,FC.NativeCombat,FC.EncounterCoach
local function summary()
 for i=1,100 do
  local k,v=debug.getupvalue(FC.BuildMyLogsPage,i)
  if k=='bossSummary' then return v end
 end
end
local render=assert(summary())
local build={class='SHAMAN',tree=2,identitySource='detected',role='damage',
 activeTalents={{spellID=40,rank=2},{spellID=30,rank=1}},
 selectedTitle='Enhancement raid',talentMatch='Matches selected allocation'}
FC.SpecScenarios={ForCurrent=function(_,ctx)
 assert(ctx.title==build.selectedTitle)
 return {available=true,treeIndex=2,scenarios={{id='single',steps={{spell=names[1]},{spell=names[2]}}},
  {id='interrupt',steps={{spell=names[3]}}}}}
end}
C.lessons={{name=names[3],spellID=3,kind='interrupt'},{name=names[4],spellID=4,kind='totem'}}
local function profile()return N:ReviewProfile({build=build})end
assert(profile().talents=='30=1,40=2' and profile().control==names[4])
assert(not N:ReviewProfile({build={identitySource='manual fallback'}}))
local function fight(id,start,dps,events)
 local e={id=11,key=id,guid='me',visitID=id,difficulty=1,recordedAt=1000+start,
  start=start,finish=start+30,outcome='success',name='Test'}
 local row={id=id,class='SHAMAN',spec='Enhancement',specSource='detected',
  encounterKeys={id},timeline=events,reviewProfile=profile()}
 local m={phase='settled',scope='boss-overlap-unverified',encounterCount=1,periodCount=1,
  encounterLinks={[id]=true},periodLinks={[id]={state='verified-update'}},
  metrics={damage={status='recorded',value=dps*30,meterDuration=30},meterDuration={value=30}}}
 return {visit={id=id,guid='me'},periods={{row=row,diagnostic={start=start,finish=start+30}}},
  sessions={m},bosses={{encounter=e}}},row,e,m
end
local old,r,e,m=fight(1,10,1000,{{1,1},{4,2},{9,1},{10,2},{14,5},{17,1}})
local data,row,boss,meter=fight(2,100,750,{{1,1},{4,5}})
ForeverCoachingDB={nativeCombat={visits={old.visit},encounters={e}}}
N.GetDungeonAnalysis=function()return old end
local function review()
 local report=M:NativeAnalysis({data=data,quickParts={}},'nativeBoss:1')
 local lines={}
 render({Line=function(_,line)lines[#lines+1]=line end},report)
 return table.concat(M:BossFocus(report) or {},'\n')
end
local msg=review()
print(msg)
assert(msg:find('25.0%% lower') and msg:find('Stormstrike') and msg:find('Lightning Bolt') and msg:find('none recorded') and not msg:find('Attack'))
for _,case in ipairs({{r,'spec','Elemental'},{r,'timelineLimited',true},{row,'timelineLimited',true},
 {r.reviewProfile,'talents','other'},{r.reviewProfile,'role','healer'},{m,'phase','evolving'},
 {e,'outcome','wipe'},{e,'guid','other'},{e,'difficulty',2},{e,'id',12},{e,'recordedAt',2000},
 {boss,'finish',false},{meter.metrics.damage,'meterDuration',26},{meter.metrics.damage,'value',33000},
 {row.timeline[1],1,false},{r,'specSource','manual fallback'}}) do
 local obj,k,v=case[1],case[2],case[3]
 local orig=obj[k];obj[k]=v;assert(review()=='',k);obj[k]=orig
end
row.reviewProfile.actions['Stormstrike']=nil
assert(not review():find('Stormstrike'))
row.reviewProfile=profile()
-- Observe a ready in-range kick, not just a zero on the damage meter.
boss.outcome='wipe'
N.active={reviewProfile=row.reviewProfile}
C.build=build;C.movement={}
GetTime=function()return 105 end
UnitGUID=function(unit)if unit=='target' then return 'enemy' end end
UnitCanAttack=function()return true end
UnitAffectingCombat=function()return true end
UnitCastingInfo=function()return 'Fireball',nil,nil,104000,107000,nil,1,false,25 end
IsUsableSpell=function()return true end
GetSpellCooldown=function()return 0,0,1 end
IsSpellInRange=function()return 1 end
C:Sample();C:Sample()
row.stops=N.active.stops
assert(#row.stops==1)
local stop=review()
print(stop)
assert(stop:find('Fireball') and stop:find('Earth Shock') and stop:find('Earthbind Totem'))
row.timeline[3]={6,3};assert(review()=='');row.timeline[3]=nil
row.stops[1].at=99;assert(review()=='');row.stops[1].at=105
row.timelineLimited=true;assert(review()=='');row.timelineLimited=nil
row.stops=nil;assert(review()=='')
print('Boss comparison and control tests passed')
-- Simulate fully learned spellbooks against the shipped scenario recipes.
loadModule('Data/SpecScenarios')
loadModule('Data/ScenarioActions')
loadModule('Data/AbilityLessons')
loadModule('Data/ForeverSpellCatalog')
loadModule('Data/CombatSituations')
loadModule('Data/ForeverSpellGuidance')
loadModule('Data/RotationGuides')
loadModule('Core/SpecScenarios')
C.lessons={}
C_Spell={GetSpellInfo=function()return {spellID=1}end}
IsPlayerSpell=function()return true end
local classes,trees=0,0
for class,profiles in pairs(FC.SpecScenarioProfiles) do
 classes=classes+1
 for index,spec in ipairs(profiles) do
  GetPrimaryTalentTree=function()return index end
  local p=N:ReviewProfile({build={class=class,tree=index,identitySource='detected',role=spec.role}})
  assert(next(p.actions),class..' '..index)
  if class=='MAGE' then assert(p.control=='Polymorph') end
  if class=='ROGUE' then assert(p.control=='Kidney Shot') end
  trees=trees+1
 end
end
assert(classes==9 and trees==27)
print(classes,trees,'class and spec profiles passed')
GetPrimaryTalentTree=function()return 2 end
local learned=N:ReviewProfile({build={class='SHAMAN',tree=2,identitySource='detected',role='damage'}})
assert(learned.actions.Stormstrike and learned.conditions.Stormstrike)
IsPlayerSpell=function()return false end
local unlearned=N:ReviewProfile({build={class='SHAMAN',tree=2,identitySource='detected',role='damage'}})
assert(not unlearned.actions.Stormstrike and not unlearned.control)
print('Learned ability filtering passed')
