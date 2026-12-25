// The example runs ship in ForeverCoaching_Reports and load on first need.
const assert=require('assert/strict'),fs=require('fs'),path=require('path');
const {lua,lauxlib,lualib,to_luastring,to_jsstring}=require('../tools/preview-runtime/node_modules/fengari');
const toc=file=>fs.readFileSync(file,'utf8').split(/\r?\n/).map(l=>l.trim()).filter(Boolean);
const files=lines=>lines.filter(l=>!l.startsWith('#')).map(l=>l.replace(/\\/g,'/'));
const reportData=['Data/PublicReportCatalog.lua','Data/PublicRaidReports.lua','Data/VerifiedDungeonRuns.lua'];
for(const name of ['ForeverCoaching.toc','ForeverCoaching_Forever.toc','ForeverCoaching_Camelot.toc']){
 const listed=files(toc('addons/ForeverCoaching/'+name));
 for(const file of reportData)assert(!listed.includes(file),name+' must not load '+file+' at login');
}
const dir='addons/ForeverCoaching_Reports',main=fs.readFileSync(dir+'/ForeverCoaching_Reports.toc','utf8');
for(const name of ['ForeverCoaching_Reports_Forever.toc','ForeverCoaching_Reports_Camelot.toc'])assert.equal(fs.readFileSync(dir+'/'+name,'utf8'),main);
for(const line of ['## Interface: 16001','## LoadOnDemand: 1','## Dependencies: ForeverCoaching'])assert(toc(dir+'/ForeverCoaching_Reports.toc').includes(line),line);
assert.deepEqual(files(toc(dir+'/ForeverCoaching_Reports.toc')),reportData);

const L=lauxlib.luaL_newstate();lualib.luaL_openlibs(L);
function run(code,name){const tb=to_luastring('return debug.traceback((...))');lauxlib.luaL_loadstring(L,tb);const h=lua.lua_gettop(L);if(lauxlib.luaL_loadbuffer(L,to_luastring(code),null,to_luastring(name||'test'))!==lua.LUA_OK||lua.lua_pcall(L,0,0,h)!==lua.LUA_OK)throw Error(to_jsstring(lauxlib.luaL_tolstring(L,-1)));lua.lua_settop(L,h-1);}
run(fs.readFileSync('tests/CombatReviewHarness.lua','utf8')+'\nfunction methods:GetVerticalScroll()return self.scroll or 0 end\nfunction methods:SetVerticalScroll(v)self.scroll=v end');
run('unpack=unpack or table.unpack;ForeverCoaching={}');
run(`
InCombat=false;UnitAffectingCombat=function()return InCombat end;InCombatLockdown=function()return InCombat end
UnitName=function()return 'Tester'end;UnitClass=function()return 'Shaman','SHAMAN'end;UnitGUID=function()return 'Player-test'end
GetRealmName=function()return 'Realm'end
Timers={};C_Timer={After=function(_,fn)Timers[#Timers+1]=fn end}
function RunTimers()local n=0;while #Timers>0 do n=n+1;assert(n<10000);table.remove(Timers,1)()end end
Loads=0;Installed=true
C_AddOns={LoadAddOn=function(name)
 assert(name=='ForeverCoaching_Reports');Loads=Loads+1
 if not Installed then return false,'MISSING' end
 for _,file in ipairs(ReportFiles)do assert(loadstring or load)(file)()end
 return true
end}
function Texts(parent)
 local out={}
 for _,f in ipairs(TestFrames)do
  local p=f;while p and p~=parent do p=p.parent end
  if p==parent and f.text and f:IsShown()then out[#out+1]=tostring(f.text)end
 end
 return table.concat(out,'\\n')
end
`);
run('ReportFiles={}');
for(const file of reportData){lua.lua_getglobal(L,to_luastring('ReportFiles'));lua.lua_pushstring(L,to_luastring(fs.readFileSync(dir+'/'+file,'utf8')));lua.lua_rawseti(L,-2,reportData.indexOf(file)+1);lua.lua_pop(L,1);}
for(const file of ['Data/SupportedDungeons.lua','Core/WarcraftLogs.lua','Core/MyLogs.lua','UI/GuideSelectors.lua','UI/ClassicTheme.lua','UI/WarcraftLogs.lua','UI/MyLogs.lua'])run(fs.readFileSync(path.join('addons/ForeverCoaching',file),'utf8'),file);
run(`
local fc=ForeverCoaching;local W=fc.WarcraftLogs
local function open()
 local parent=CreateFrame('Frame');parent:SetSize(900,600);parent:Show()
 return fc:BuildOptimizationPage(parent),parent
end
assert(fc.PublicReportCatalog==nil and Loads==0,'Nothing loads at login')

-- Combat: wait, then load when it ends.
InCombat=true
local view,parent=open()
assert(Texts(parent):find(W.REPORTS_AFTER_COMBAT,1,true),Texts(parent))
assert(W:SetPublicEncounter('dungeon:deadmines'),'A pick made before the load is kept')
RunTimers();assert(Loads==0,'Never load in combat')
InCombat=false
for _,f in ipairs(TestFrames)do if f.events and f.events.PLAYER_REGEN_ENABLED then f.scripts.OnEvent(f,'PLAYER_REGEN_ENABLED')end end
RunTimers()
assert(Loads==1 and fc.PublicReportCatalog and #W:PublicRuns()>100,'Runs load once after combat')
assert(view.model and view.model.selectedEncounter=='dungeon:deadmines','The page shows the picked dungeon')
open();RunTimers();assert(Loads==1,'Loaded once')

-- First open out of combat: the loading line, then the runs on the next frame.
local function forget()
 fc.PublicReportCatalog=nil;fc.PublicRaidReports=nil;fc.VerifiedDungeonRuns=nil
 W.publicRunIndex=nil;W.publicSource=nil;W.reportsMissing=nil;Loads=0
end
forget();view,parent=open()
assert(Texts(parent):find(W.REPORTS_LOADING,1,true) and Loads==0,'The loading line is drawn before the load')
RunTimers()
assert(Loads==1 and view.model and view.model.ready~=nil and #view.model.specs>10,'The open page lists the specs from the runs')
for _,spec in ipairs(view.model.specs)do W:SetPublicSpec(spec.value);view.refresh();if view.model.referenceRun then break end end
assert(view.model.referenceRun,'The open page shows a run')

-- A page closed during combat loads nothing.
forget();InCombat=true;view,parent=open();parent:Hide();InCombat=false;W:LoadWaitingReports();RunTimers();assert(Loads==0)

-- Missing or disabled: one message, the rest of the page works.
forget();Installed=false;view,parent=open();RunTimers()
assert(Loads==1 and W.reportsMissing and Texts(parent):find(W.REPORTS_MISSING,1,true),Texts(parent))
assert(view.model and #view.model.encounters>20,'The instance list still works')
open();RunTimers();assert(Loads==1,'Do not retry until a reload')

-- My Logs: an imported run asks for the runs; without them it still shows.
forget();Installed=true
ForeverCoachingDB={myLogs={reviewOpen=true}}
local run={id='PublicReport0001:1:2',dungeonKey='deadmines',duration=60,casts={},damage={},started=1,guid='Player-test',character='Tester'}
fc.MyLogs.GetModel=(function(original)return function(self,cb)
 if W:ReportsNeeded()then return {needsReports=true,loading=true,ready=false,fights={},specs={},fight=run,message=''}end
 return original(self,cb)
end end)(fc.MyLogs.GetModel)
fc.MyLogs.OpenNativeReview=function(self)self.reviewOpen=true end
local page=CreateFrame('Frame');page:SetSize(900,600);page:Show()
fc:BuildMyLogsPage(page)
assert(Texts(page):find(W.REPORTS_LOADING,1,true),Texts(page))
RunTimers();assert(Loads==1 and not Texts(page):find(W.REPORTS_LOADING,1,true),'My Logs refreshes after the load')
`);
console.log('PASS: no report data at login; loads once on first need, after combat when fighting; a missing addon shows the message.');
