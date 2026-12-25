const fs=require('fs'),path=require('path'),os=require('os');let f;
for(const p of ['tools/preview-runtime/node_modules/fengari',path.join(os.tmpdir(),'fc-lua-test-runtime/node_modules/fengari')]){try{f=require(path.resolve(p));break;}catch{}}
const {lua,lauxlib,lualib,to_luastring,to_jsstring}=f,L=lauxlib.luaL_newstate();lualib.luaL_openlibs(L);
function run(s){if(lauxlib.luaL_dostring(L,to_luastring(s))!==lua.LUA_OK)throw Error(to_jsstring(lua.lua_tostring(L,-1)));}
run(fs.readFileSync('tests/CombatReviewHarness.lua','utf8'));
run(`ForeverCoaching={};ForeverCoachingDB={liveRotation={burst=false}};TestNow=10
GetTime=function()return TestNow end
local guid={player='self',target='enemy',focus='enemy',nameplate1='enemy'}
TestGUID=guid;UnitGUID=function(u)return guid[u]end
UnitCanAttack=function(_,u)return guid[u]~=nil and u~='player' end
UnitCanAssist=function(_,u)return u=='player' end
UnitIsDeadOrGhost=function()return false end
UnitAffectingCombat=function(u)return TestIdle~=true end
UnitIsPlayer=function(u)return TestPvP==true and u=='target' end
GetUnitSpeed=function()return TestSpeed or 0 end
UnitPowerType=function()return 0 end
UnitPower=function()return TestMana or 100 end;UnitPowerMax=function()return 100 end
UnitHealth=function()return TestHealth or 100 end;UnitHealthMax=function()return 100 end
UnitCastingInfo=function(u)if TestCast and u=='target' then return 'Danger',nil,nil,10000,20000,nil,'cast',false,999 end end
UnitPosition=function(u)if not TestNoPosition then return u=='player' and 0 or TestDistance or 10,0,nil,1 end end
UnitIsUnit=function(u,v)return u=='targettarget' and v=='player' end
IsInInstance=function()return false,'none' end
ForeverCoaching.EncounterCoach={currentOffers={}}
`);
for(const file of ['Core/FightRecorder.lua','Core/ScenarioTracker.lua'])run(fs.readFileSync('addons/ForeverCoaching/'+file,'utf8'));
run(`local fc=ForeverCoaching;local s=fc.ScenarioTracker;local r=fc.FightRecorder
s:Begin();s:Sample();assert(s.flags.single and not s.flags.cleave,'GUID aliases must not count twice')
TestGUID.nameplate2='enemy2';s:Sample();assert(s.flags.cleave and not s.flags.single)
TestGUID.nameplate3='enemy3';TestPvP=true;TestSpeed=7;TestMana=10;TestHealth=20;TestCast=true
fc.EncounterCoach.currentOffers={{kind='dispel',status='observed',expires=20,reason='Poison'}}
ForeverCoachingDB.liveRotation.burst=true;TestNow=10.25;TestDistance=12;s:Sample()
for _,id in ipairs({'aoe','pvp','movement','resources','heal','interrupt','utility','burst','kite'})do assert(s.flags[id],'Missing '..id)end
assert(s.primary=='interrupt' and s:GetGuidance():find('Interrupts'))
s:Record('cast_succeeded',{unit='party1',spellName='Ally cast'})
s:Record('cast_succeeded',{unit='player',spellName='Response'})
s:Record('cast_failed',{unit='player',spellName='Failed'})
s:Record('client_error',{message='Out of range'})
s:Record('targeted_response',{unit='player',spellName='Response',message='Matched target; effect unknown.'})
assert(s.open.aoe.casts==1 and s.open.aoe.failures==1 and s.open.aoe.responses==1)
TestNoPosition=true;TestNow=10.5;s:Sample();assert(not s.flags.kite,'Missing position must not imply kiting')
TestIdle=true;TestPvP=false;TestSpeed=0;TestMana=100;TestHealth=100;TestCast=false;fc.EncounterCoach.currentOffers={};ForeverCoachingDB.liveRotation.burst=false
TestNow=11;s:Sample();assert(next(s.flags)==nil,'Idle nearby enemies are not engaged')
local result=s:Finish();assert(result and not s.active and not s:GetGuidance())
local g,w,n=s:Summarize(result);assert(g:find('AoE') and w:find('Out of range') and w:find('Failed') and n:find('Kiting'))
fc.ForeverSpellCatalog={classes={SHAMAN={spells={['Elemental Mastery']={ids={16166}}}}}}
C_UnitAuras={GetAuraDataByIndex=function(_,index)if index==1 then return {spellId=16166}end end}
s:Begin();s:Sample();assert(s.flags.burst,'Recognized active burst effect must detect without manual toggle');s:Finish();C_UnitAuras=nil
s:Begin();TestIdle=false;issecretvalue=function(v)return v=='enemy' end;s:Sample();assert(not s.flags.aoe,'Restricted GUID must not count')
UnitGUID=function()error('restricted')end;s:Sample();assert(not s.flags.single and not s.flags.aoe);s:Finish()
print('PASS: all 11 overlapping scenarios, GUID deduplication, engaged-only enemies, exact cast attribution, errors, transitions, unknown/secret signals, and summary.')`);
// A recorded fight keeps only the rows My Logs reads; nothing scans for scenarios or saves a timeline.
run(`local fc=ForeverCoaching;local r=fc.FightRecorder;local s=fc.ScenarioTracker
issecretvalue=nil;UnitGUID=function(u)if u=='player' then return 'self' end end
s.Sample=function()error('scenarios must not be scanned')end;s.windows=nil
r:Begin()
r:Record('cast_succeeded',{unit='party1',spellID=1});r:Record('opportunity',{message='x'});r:Record('cast_succeeded',{unit='player',spellID=403})
local fight=r:Finish()
assert(not s.active and not s.windows and not fight.scenarios)
assert(not (ForeverCoachingDB.fightTimelines and ForeverCoachingDB.fightTimelines[1]),'Timelines are not saved')
for _,e in ipairs(fight.events)do assert(e.unit=='player')end
assert(r.last==fight and fight.events[#fight.events].spellID==403)
for _,f in ipairs(TestFrames)do assert(not f.events.UI_ERROR_MESSAGE and not f.events.PLAYER_TARGET_CHANGED)end
print('PASS: recording keeps only player rows and runs no scenario scan.')`);
