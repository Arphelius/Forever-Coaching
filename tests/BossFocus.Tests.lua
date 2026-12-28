-- Run from the repository root. Simulate two attempts on the same boss.
ForeverCoaching={}
GetSpellInfo=function(id) return ({'Flame Shock','Stormstrike','Lightning Bolt'})[id] end
dofile('addons/ForeverCoaching/Core/MyLogs.lua')
local M=ForeverCoaching.MyLogs
local function period(key,start,events)
 return {row={id=key,encounterKeys={key},timeline=events},diagnostic={start=start,finish=start+30}}
end
local function boss(key,start,outcome)
 return {encounter={name='Test',key=key,start=start,finish=start+20,outcome=outcome}}
end
local p=period(1,98,{{1,3},{3,1},{5,0,'movement_start'},{10,2},{22,0,'death'}})
local q=period(2,150,{{1,3},{4,0,'death'},{4,0,'death'}})
local data={visit={},sessions={},periods={p,q},bosses={boss(2,150,'wipe'),boss(1,100,'success')}}
local run={data=data,quickParts={}}
local function focus(i)
 return M:BossFocus(M:NativeAnalysis(run,'nativeBoss:'..i))
end
local kill=focus(2)
assert(kill:find('7.0s',1,true) and kill:find('Movement started') and kill:find('Flame Shock (1.0s)',1,true))
local wipe=focus(1)
assert(wipe:find('Death at 4.0s',1,true) and wipe:find('Lightning Bolt'))
assert(focus(2)==kill)
p.row.timelineLimited=true
assert(not focus(2))
p.row.timeline={{1,1},{3,2,'cast_interrupted'},{5,1}}
assert(focus(2):find('Stormstrike interrupted'))
p.row.timelineLimited=nil
p.row.timeline={{3,1},{5,2}}
assert(focus(2):find('Scenarios'))
p.row.timeline={{3,1},{10,2}}
assert(focus(2):find('unavailable target'))
p.row.timeline={{3,1},{nil,2}}
assert(not focus(2))
local extra=period(1,110,{{1,2}})
data.periods[3]=extra
assert(not focus(2))
data.bosses[1].encounter.finish=nil
assert(not focus(1))
assert(not M:BossFocus({events={},native=true}))
assert(not M:BossFocus({boss={seconds=10},events=q.row.timeline}))
print('Boss focus passed')
data.periods[3]=nil
p.row.timeline={{3,1},{nil,2},{10,3}}
assert(not focus(2))
p.row.timeline={{3,1},{6,2,'cast_interrupted'},{8,0,'death'},{14,3}}
assert(focus(2):find('Death at 6.0s',1,true))
-- Exercise the production summary without building a WoW frame tree.
dofile('addons/ForeverCoaching/UI/MyLogs.lua')
local function find(fn,name)
 for i=1,100 do
  local k,v=debug.getupvalue(fn,i)
  if not k then return end
  if k==name then return v end
 end
end
local summary=assert(find(ForeverCoaching.BuildMyLogsPage,'bossSummary'))
local lines={}
local doc={Line=function(_,line) lines[#lines+1]=line end}
summary(doc,M:NativeAnalysis(run,'nativeBoss:2'))
assert(table.concat(lines):find('Next pull  /  Death at 6.0s',1,true))
lines={}
p.row.timeline={}
summary(doc,M:NativeAnalysis(run,'nativeBoss:2'))
assert(not table.concat(lines):find('Next pull'))
print('Boss summary passed')
