local FC=ForeverCoaching
local guid=UnitGUID("player")
local usage={counts={[42]=3},cooldowns={[42]=true}}
local visit={id=51,guid=guid,name="Test dungeon",periods={
    {id=1,encounterKeys={},usage=usage},{id=2,encounterKeys={77},usage=usage},
    {id=3,encounterKeys={77,78}},{id=4,encounterKeys={}}}}
local session={guid=guid,visitID=51,epoch=9,meterID=1,key="9:1",phase="settled",scope="mixed",
    periodCount=2,periodLinks={[1]={},[2]={}},encounterLinks={[77]=true},
    metrics={meterDuration={value=20},damage={status="recorded",value=450,meterDuration=23}},
    breakdowns={damage={status="partial",meterDuration=23,value={{spellID=42,amount=200}}}}}
ForeverCoachingDB.nativeCombat={schema=2,visits={visit},records={},sessions={session,session,
    {guid=guid,visitID=51,key="other",scope="cross-context"},{guid="elsewhere",visitID=51}},
    encounters={{guid=guid,key=77,visitID=51,name="Test boss",outcome="success",start=1,finish=19}}}
local engine=FC.NativeCombat
assert(not engine:GetDungeonAnalysis("other",51))
local report=engine:GetDungeonAnalysis(guid,51)
assert(report.damage==450 and report.shared==1 and report.excluded==2 and report.differences==1)
assert(report.abilities[42]==200 and report.overall.cooldowns[42]==6)
assert(report.trash.periods==2 and not report.trash.damage and report.trash.casts==3)
assert(report.bosses[1].casts==3 and report.bosses[1].links==1 and not report.bosses[1].damage)
assert(report.periods[3].scope=="Mixed or unknown" and report.overall.detailed==2)
SlashCmdList.FOREVERCOACHINGANALYSIS()
local function click(label)
    for _,widget in ipairs(TestFrames) do
        if widget.text==label and widget:IsShown() and widget.scripts.OnClick then
            widget.scripts.OnClick(widget)
            return
        end
    end
    error("Missing analysis control "..label)
end
click("Combined trash")
click("Bosses")
click("Combat periods")
click("Next")
click("Previous")
click("Meter sessions")
click("Overall")
FC.WarcraftLogs={GetLogging=function() return false end}
visit.enteredAt=100
visit.periods[2].diagnostic={start=0,finish=20}
visit.periods[2].timeline={{0,42},{1,42},{2,0,"movement_start"},{3,42,"cast_interrupted"},{4,42},{5,0,"death"},{19,42}}
local db=ForeverCoachingDB.nativeCombat
db.raidVisits={{id=52,guid=guid,kind="raid",name="Raid",enteredAt=80,periods={{id=9,encounterKeys={},usage=usage}}}}
db.visits[2]={id=53,guid="other",periods={{id=10}}}
ForeverCoachingDB.myLogs={[guid]={quickRuns={{guid=guid,id="duplicate",segments={{nativePeriodID=2}}}}}}
FC.PersonalCombatLog={schema=1,runs={{id="run-1",started=1,kind="run",guid=guid,kill=true,
    dungeonKey="import",difficulty=1,duration=15,damage={},casts={}}}}
FC.PersonalCombatLog.runs[2]=FC.PersonalCombatLog.runs[1]
click("My Logs")
local view=FC.myLogsView
assert(view.model.ready and view.model.fight.native and #view.model.fights==3)
assert(view.analysis.damage==450 and view.analysis.duration==nil and #view.options==7)
assert(view.analysis.spells.damage[1].amount==200)
local run=view.model.fight
for _,field in ipairs({"healing","damageTaken","interrupts","dispels","deaths"}) do
 session.metrics[field]={status="recorded",value=2,meterDuration=23}
 if field~="deaths" then session.breakdowns[field]={meterDuration=23,value={{spellID=55,amount=1}}} end
end
local full=FC:BuildReportAnalysis(run,"overall")
assert(full.healing==2 and full.damageTaken==2 and full.deaths==2 and full.dispels==2 and full.interrupts==2)
assert(full.spells.healing[1].amount==1 and full.spells.interrupts[1].spellID==55)
assert(not FC:BuildReportAnalysis(run,"trash").healing,"A mixed session must not leak into trash")
local boss=FC:BuildReportAnalysis(run,"nativeBoss:1")
assert(not boss.damage and #boss.events==5 and boss.events[1].at==0 and boss.events[5].kind=="death")
local period=FC:BuildReportAnalysis(run,"period:2")
assert(#period.events==7 and period.events[4].kind=="cast_interrupted" and not period.interrupts)
local controls=view.reportControls
local function press(group,index)
 local b=group.buttons[index]
 b:GetScript("OnClick")(b)
end
for i=1,7 do press(controls.sectionPicker,i) end
press(controls.sectionPicker,3)
local timeline=controls.timeline
assert(#timeline.events==7 and timeline.events[2].spellID==42 and timeline.events[3].marker)
local tooltip={}
GameTooltip={SetOwner=function() end,SetText=function(_,t) tooltip[1]=t end,
 AddLine=function(_,line) tooltip[#tooltip+1]=line end,Show=function()end,Hide=function()end}
local hovered=false
for _,widget in ipairs(TestFrames) do
 if widget.parent==timeline and widget.event==timeline.events[1] then
  widget:GetScript("OnEnter")(widget)
  assert(tooltip[2]=="Spell #42" and tooltip[3]=="Time: 0.000s")
  widget:GetScript("OnLeave")(widget)
  hovered=true
 end
end
assert(hovered)
press(controls.castMode,2)
assert(#timeline.events==1 and timeline.events[1].count==7 and timeline.events[1].untimed)
press(controls.castMode,1)
assert(#timeline.events==7)
FC.MyLogs:SetFight("native:52")
assert(view.model.fight.visit.kind=="raid" and #timeline.events==1 and timeline.events[1].untimed)
assert(timeline.events[1].count==3)
press(view.categories,1)
assert(not view.model and view.loadLatestButton:IsShown())
press(view.categories,2)
assert(view.model.fight.visit==visit)

-- A matching legacy raid segment contributes its own casts once, not damage.
local raid=db.raidVisits[1]
raid.periods[1].diagnostic={start=31,finish=36}
raid.periods[1].encounterKeys={81}
db.encounters[2]={visitID=52,key=81,id=444,guid=guid,difficulty=2,start=30,finish=40,recordedAt=80}
local old={id="quick-old",guid=guid,raid={encounterID=444,difficulty=2},started=80000,duration=10,
 segments={{started=81000,duration=5,events={{at=1,kind="cast",spellID=55}}}}}
table.insert(ForeverCoachingDB.myLogs[guid].quickRuns,old)
FC.MyLogs:SetFight(old.id)
assert(#view.model.fights==3 and view.model.fight.visit==raid)
local legacy=FC:BuildReportAnalysis(view.model.fight,"nativeBoss:1")
assert(#legacy.events==1 and legacy.events[1].at==2 and not legacy.damage)
old.segments[1].duration=4
assert(#FC.MyLogs:GetModel().fights==4,"Different pull boundaries must stay separate")
local imported={duration=20,started=0,segments={{duration=20,started=0,
 events={{kind="cast",spellID=99,name="Bolt",at=4},{kind="cast",spellID=99,name="Bolt",at=2}},
 damage={{spellID=100,name="Passive",amount=123}}}}}
local report=FC:BuildReportAnalysis(imported,"overall",false)
view.document:Reset()
controls:Draw(report,"Overall")
assert(#timeline.events==2 and timeline.events[1].at==2 and timeline.events[2].at==4)
assert(report.damage==123,"A passive contribution must not create another cast")
