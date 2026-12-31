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
local oldDate=date
date=function(format,seconds)
 if seconds==100 then return format=='%d %b' and '22 Dec' or '2026-12-22 21:23:02' end
 return '21 Dec'
end
visit.periods[2].diagnostic={start=0,finish=20}
visit.periods[2].timeline={{0,42},{1,42},{2,0,"movement_start"},{3,42,"cast_interrupted"},{4,42},{5,0,"death"},{19,42}}
local db=ForeverCoachingDB.nativeCombat
db.raidVisits={{id=52,guid=guid,kind="raid",name="Raid",enteredAt=80,periods={{id=9,encounterKeys={},usage=usage}}}}
db.visits[2]={id=53,guid="other",periods={{id=10}}}
ForeverCoachingDB.myLogs={[guid]={quickRuns={{guid=guid,id="duplicate",segments={{nativePeriodID=2}}}}}}
FC.PersonalCombatLog={schema=1,runs={{id="run-1",started=1,kind="run",guid=guid,kill=true,
    dungeonKey="import",difficulty=1,duration=15,damage={},casts={}}}}
FC.PersonalCombatLog.runs[2]=FC.PersonalCombatLog.runs[1]
local previousJournal=ForeverDungeonJournal_NS
local portraits=0
ForeverDungeonJournal_NS={RUNLOG_ENCOUNTERS={[267]={"Lower Blackrock Spire","Highlord Omokk"}},
 DB={["Lower Blackrock Spire"]={bosses={{name="Highlord Omokk"}}}},
 SetBossPortrait=function(texture,page,boss)
  assert(page=="Lower Blackrock Spire" and boss.name=="Highlord Omokk")
  portraits=portraits+1
  return true
 end}
db.encounters[1].id=267
db.encounters[1].difficulty=2
db.encounters[1].recordedAt=80
db.encounters[2]={guid=guid,key=76,visitID=51,id=267,name="Test boss",outcome="wipe"}
click("My Logs")
local view=FC.myLogsView
assert(view.model.ready and view.model.fight.native and #view.model.fights==3)
assert(view.fightPicker:GetText()=="Test dungeon — 22 Dec")
assert(view.fightPicker.pickerTooltip[2]=="Native recording #51")
assert(view.fightPicker.pickerTooltip[3]=="2026-12-22 21:23:02")
view.fightPicker:GetScript("OnClick")()
local foundRow=false
for _,widget in ipairs(TestFrames) do
 if widget~=view.fightPicker and widget.pickerTooltip and widget.pickerTooltip[2]=="Native recording #51" then foundRow=true end
end
assert(foundRow)
view.fightPicker:GetScript("OnClick")()
date=oldDate
assert(view.analysis.damage==450 and view.analysis.duration==nil and #view.options==3)
assert(view.options[2].label=="Trash" and view.options[3].label=="Test boss")
assert(not view.attemptPicker:IsShown())
view.sectionPicker:GetScript("OnClick")()
assert(portraits>0)
local before=portraits
click("Test boss")
assert(portraits>before and view.lastScope=="nativeBoss:1" and view.attemptPicker:IsShown())
assert(view.parseButton:IsShown())
view.exportButton:GetScript('OnClick')()
assert(view.transferField:GetText():find('"attempt":2',1,true))
local shared=view.shareField:GetText()
assert(shared:match('^FCF1:') and #shared<=250 and FC.MyLogs:ReadFightLink(shared)[1]:find('Attempt 2'))
assert(not FC.MyLogs:ReadFightLink(shared..':more'))
assert(not FC.MyLogs:ReadFightLink((shared:gsub('FCF1:', 'FCF1:7c'))))
local _,message,sender=TestChatFilters.CHAT_MSG_PARTY(nil,'CHAT_MSG_PARTY',shared,'Friend')
local _,label=FC.MyLogs:ReadFightLink(shared,true)
assert(sender=='Friend' and message:find(label,1,true))
TestClickChatLink(message:match('|H([^|]+)|h'))
assert(view.shared and view.sharedBack:IsShown())
view.sharedBack:GetScript('OnClick')()
SlashCmdList.FOREVERCOACHINGFIGHT(shared)
assert(view.shared and view.sharedBack:IsShown())
view.sharedBack:GetScript('OnClick')()
assert(not view.shared and view.lastScope=='nativeBoss:1')
view.attemptPicker:GetScript("OnClick")()
click("Attempt 1")
assert(view.lastScope=="nativeBoss:2" and not view.transfer and not view.parseButton:IsShown())
view.sectionPicker:GetScript("OnClick")()
click("Trash")
assert(view.lastScope=="trash" and not view.attemptPicker:IsShown())
view.sectionPicker:GetScript("OnClick")()
click("Overall")
assert(view.lastScope=="overall" and #view.model.fight.data.periods==4)
ForeverDungeonJournal_NS=previousJournal
assert(view.analysis.spells.damage[1].amount==200)
view.exportButton:GetScript('OnClick')()
assert(view.transferField:GetText():find('"damage":{"total":450',1,true))
assert(view.transferField:GetText():find('"healing":{"total":null',1,true))
view.exportButton:GetScript('OnClick')()
local sample={guid=guid,native=true,visit={id=11},data={bosses={{encounter={
 key=3,id=444,difficulty=2,start=30,finish=40,recordedAt=80,outcome='success'}}}}}
local token='FCWCL1:1234567890ABCDEF:1:444:2:80:10:Fixture:TestRealm:dps:94.2'
local logs=FC.MyLogs
assert(not logs:AttachParse(sample,'overall',token))
for _,change in ipairs({{'Fixture','Someone'},{'TestRealm','Other'},{':80:',':91:'},{':444:',':445:'},{':2:',':3:'},{':10:',':20:'},{'94.2','101'}}) do
 assert(not logs:AttachParse(sample,'nativeBoss:1',(token:gsub(change[1],change[2]))))
end
assert(logs:AttachParse(sample,'nativeBoss:1',token))
assert(logs:LinkedParse(sample,'nativeBoss:1').percentile==94.2)
for _,kind in ipairs({'playerspeed','bossdps','hps'}) do
 assert(logs:AttachParse(sample,'nativeBoss:1',(token:gsub(':dps:',':'..kind..':'))))
end
local linked=logs:LinkedParse(sample,'nativeBoss:1')
assert(linked.scores.dps and linked.scores.hps and linked.scores.playerspeed and linked.scores.bossdps)
assert(not logs:AttachParse(sample,'nativeBoss:1',(token:gsub(':dps:',':unknown:'))))
local catalog=FC.PublicRaidReports
local e=sample.data.bosses[1].encounter
for _,row in ipairs({{1084,9,251084,3001},{3337,242,3337,3002},{3484,243,3484,3003}}) do
 e.id,e.difficulty=row[1],row[2]
 FC.PublicRaidReports={zones={{id=row[4],encounters={{id=row[3]}},difficulties={{id=3}}}}}
 local translated=token:gsub(':444:2:',':'..row[3]..':3:')
 assert(logs:AttachParse(sample,'nativeBoss:1',translated))
 assert(not logs:AttachParse(sample,'nativeBoss:1',(translated:gsub(':3:80:',':4:80:'))))
end
FC.PublicRaidReports=catalog
local run=view.model.fight
for _,field in ipairs({"healing","damageTaken","interrupts","dispels","deaths"}) do
 session.metrics[field]={status="recorded",value=2,meterDuration=23}
 if field~="deaths" then session.breakdowns[field]={meterDuration=23,value={{spellID=55,amount=1}}} end
end
local full=FC:BuildReportAnalysis(run,"overall")
assert(full.healing==2 and full.damageTaken==2 and full.deaths==1 and full.meterDeaths==2 and full.deathConflict and full.dispels==2 and full.interrupts==2)
assert(full.spells.healing[1].amount==1 and full.spells.interrupts[1].spellID==55)
assert(not FC:BuildReportAnalysis(run,"trash").healing,"A mixed session must not leak into trash")
local boss=FC:BuildReportAnalysis(run,"nativeBoss:1")
assert(boss.contextMeter.damage==450 and not boss.boss.dps)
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
assert(#timeline.events==4 and timeline.events[2].spellID==42 and timeline.events[3].at==4)
for _,e in ipairs(timeline.events) do assert(e.kind=="cast") end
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
assert(#timeline.events==4)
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
db.encounters[2].outcome='success'
view.sectionPicker:GetScript('OnClick')()
click('Unknown boss')
assert(view.parseButton:IsShown())
view.parseButton:GetScript('OnClick')()
view.transferField:SetText(token)
view.transferField:GetScript('OnEnterPressed')(view.transferField)
assert(not view.transfer and logs:LinkedParse(view.model.fight,'nativeBoss:1').percentile==94.2)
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

-- Blackrock Spire #24. Synthetic reproduction of the observed timestamps,
-- removed effects, incoming variants and a zero meter death total.
local function metric(n,seconds) return {status="recorded",value=n,meterDuration=seconds or 10} end
local spireSession={phase="settled",metrics={meterDuration={value=10},deaths=metric(0),dispels=metric(7),
 damage=metric(300),healing=metric(150),damageTaken=metric(100)},breakdowns={
 dispels=metric({{spellID=6742,amount=5},{spellID=13585,amount=1},{spellID=15981,amount=1}}),
 damageTaken=metric({{spellID=13748,amount=31},{spellID=15979,amount=20},{spellID=15496,amount=23},
 {spellID=15754,amount=15},{spellID=999,amount=11}})}}
local spire={data={visit={instanceID=229},bosses={},sessions={spireSession},periods={
 {diagnostic={start=0,finish=2100},row={id=11,timeline={{0,42},{1,0,"movement_start"},{2,0,"movement_start"},
 {3,0,"movement_stop"},{6,42},{2094,0,"death"},{2094,0,"death"}}}},
 {diagnostic={start=2600,finish=2640},row={id=12,timeline={{0,42},{32,0,"death"}}}}
}},quickParts={}}
local oldSpell=GetSpellInfo
GetSpellInfo=function(id) return ({[13748]="Arcane Bolt",[15979]="Arcane Bolt",[999]="Arcane Bolt",
 [15496]="Cleave",[15754]="Cleave",[6742]="Bloodlust",[13585]="Lightning Shield",[15981]="Rejuvenation"})[id] end
local function read() return FC.MyLogs:NativeAnalysis(spire,"overall") end
local function draw(a,section)
 view.document:Reset()
 controls:Hide()
 controls.section=section
 controls.metric=section
 controls:Draw(a,"Overall")
 view.document:Finish()
end
local function shown(text)
 for _,widget in ipairs(TestFrames) do
  if widget:IsShown() and type(widget.text)=="string" and widget.text:find(text,1,true) then return true end
 end
end
local a=read()
assert(a.deaths==2 and a.meterDeaths==0 and a.deathConflict)
draw(a,"deaths")
assert(shown("Recorded deaths / 2") and shown("Meter total: 0") and shown("34:54") and shown("43:52"))
spireSession.metrics.deaths=metric(2)
assert(not read().deathConflict and read().deaths==2)
spireSession.metrics.deaths=nil
assert(not read().deathConflict and read().deaths==2)
draw(a,"dispels")
assert(shown("Effects removed") and a.spells.dispels[1].amount==5 and #a.spells.dispels==3)
assert(not shown("Purge"))
draw(a,"damageTaken")
local hits=a.spells.damageTaken
assert(#hits==3 and hits[1].amount==51 and hits[2].amount==38 and hits[3].amount==11)
local bar=view.document.groups[1].meterRows[1]
tooltip={}
bar:GetScript("OnEnter")(bar)
assert(tooltip[2]=="Spell IDs: 13748, 15979")
spire.data.visit.instanceID=230
assert(#read().spells.damageTaken==5)
draw(a,"cast")
assert(#timeline.events==3 and #controls.castMode.buttons==2 and timeline.events[3].pull.gap==500)
assert(a.events[2].kind=="movement_start" and a.events[4].kind=="movement_stop")
tooltip={}
controls.info:GetScript("OnEnter")(controls.info)
assert(tooltip[3]:find("2 of 2 pulls") and not shown("2 of 2 pulls"))
assert(a.rates.damage.low==30 and a.rates.healing.low==15)
draw(a,"damage")
assert(shown("30.0 DPS (session)"))
spireSession.metrics.healing.meterDuration=nil
spireSession.metrics.damage.meterDuration=12
assert(not read().rates.healing and not read().rates.damage)
spireSession.metrics.damage.meterDuration=10
spireSession.phase="evolving"
assert(not read().rates.damage)
spireSession.phase="settled"
spire.data.sessions[2]={phase="settled",metrics={meterDuration={value=10},damage=metric(500)},breakdowns={}}
local multiple=read()
draw(multiple,"damage")
assert(multiple.rates.damage.high==50 and multiple.rates.damage.low==30 and not shown("DPS (session)"))
GetSpellInfo=oldSpell
local _,class=UnitClass("player")
FC.AbilityLessons={[class]={{kind="defensive",ids={42}}}}
visit.periods[2].timeline[6].health={value=152,maximum=1100,ago=0.5}
local health=FC:BuildReportAnalysis(run,"period:2")
draw(health,"deaths")
assert(shown("Last health sample  152 / 1100") and shown("Defensive casts") and shown("does not identify a killing blow"))
imported.segments[1].events[3]={at=5,name="Death",kind="death",killingBlow=true,
 incoming={{ago=1,name="Arcane Bolt",source="Mage"},{ago=0,name="Cleave",source="Guard"}}}
draw(FC:BuildReportAnalysis(imported,"overall",false),"deaths")
assert(shown("Cleave from Guard") and shown("Killing blow") and shown("Arcane Bolt from Mage"))
draw(a,"interrupts")
assert(shown("does not include a total for interrupts"))
a.interrupts=0;a.coverage.interrupts=1
draw(a,"interrupts")
assert(shown("No interrupts recorded in the available portion"))
a.events={}
draw(a,"cast")
assert(shown("No casts were recorded in the available portion"))
a.hasTimeline=nil
draw(a,"cast")
assert(shown("Cast details are missing"))

-- A settled meter is shown as linked, never as target-only damage.
local oldDB=ForeverCoachingDB.nativeCombat
local pool={schema=2,records={},visits={},sessions={},encounters={}}
ForeverCoachingDB.nativeCombat=pool
for i=1,5 do
 local length=9+i
 pool.visits[i]={guid=guid,id=i,periods={{id=i,diagnostic={start=1,finish=1+length},encounterKeys={i},
  class='SHAMAN',specSource='detected',spec=i==5 and 'Restoration' or 'Enhancement'}}}
 pool.encounters[i]={guid=guid,visitID=i,key=i,id=90,name="Antu'sul",difficulty=2,recordedAt=100*i,
  outcome='success',start=1,finish=1+length}
 pool.sessions[i]={guid=guid,key='x'..i,visitID=i,phase='settled',scope='boss-overlap-unverified',
  periodCount=1,periodLinks={[i]={state='verified-update'}},encounterCount=1,encounterLinks={[i]=true},
  metrics={meterDuration={value=length},damage={status='recorded',value=100*length*i,meterDuration=length},
   healing={status='recorded',value=5*length,meterDuration=length}},
  breakdowns={damage={meterDuration=length,value={{spellID=55,amount=33}}}}}
end
local selected={native=true,quickParts={},guid=guid,visit=pool.visits[1],data=engine:GetDungeonAnalysis(guid,1)}
local r=logs:NativeAnalysis(selected,'nativeBoss:1')
assert(r.linkedMeter and r.damage==1000 and r.spells.damage[1].amount==33 and r.boss.hps==5)
local first=pool.sessions[1]
first.phase='evolving'
first.breakdowns.healing={meterDuration=10,value={{spellID=99,amount=50}}}
local snapshot=logs:NativeAnalysis(selected,'nativeBoss:1')
assert(snapshot.contextMeter.spells.damage[1].amount==33 and snapshot.contextMeter.spells.healing[1].amount==50)
assert(not snapshot.damage and not snapshot.healing and not snapshot.boss.dps and not snapshot.linkedMeter)
assert(logs:ExportReview(selected,snapshot,'Boss'):find('"damage":{"total":null',1,true))
first.phase='settled'
first.periodLinks[1].first=11
assert(not logs:NativeAnalysis(selected,'nativeBoss:1').linkedMeter)
first.periodLinks[1].first=nil
pool.visits[1].periods[1].diagnostic.start=4
assert(not logs:NativeAnalysis(selected,'nativeBoss:1').boss.dps)
pool.visits[1].periods[1].diagnostic.start=1
local comparison=logs:CompareBoss(r.boss)
assert(comparison.dps.n==3 and comparison.dps.percentile==0 and comparison.hps.percentile==50 and comparison.seconds.percentile==100)
pool.sessions[1].linksTruncated=true
assert(not logs:NativeAnalysis(selected,'nativeBoss:1').damage)
pool.sessions[1].linksTruncated=nil
pool.sessions[1].metrics.damage.meterDuration=35
assert(not logs:NativeAnalysis(selected,'nativeBoss:1').boss.dps)
pool.visits[2].periods[1].specSource='manual fallback'
assert(not logs:CompareBoss(r.boss).seconds.percentile)
pool.visits[2].periods[1].specSource='detected'
pool.encounters[2].outcome='wipe'
assert(not logs:CompareBoss(r.boss).seconds.percentile)
-- Use a full buffer to displace the only session for a retained boss.
local limit,oldEpoch=engine.sessionLimit,engine.epoch
engine.epoch=42
engine.sessionLimit=#pool.sessions
local displaced=pool.sessions[#pool.sessions]
engine:CaptureSession(90210,{guid=guid,instance={id=0},firstSeen=1,lastSeen=2},2)
engine.sessionLimit,engine.epoch=limit,oldEpoch
assert(pool.visits[5].bossSessions[1]==displaced)
assert(#engine:GetDungeonAnalysis(guid,5).sessions==1)
table.insert(pool.sessions,displaced)
assert(#engine:GetDungeonAnalysis(guid,5).sessions==1,'Never count the same archived meter twice')
-- Trash-only visits survive global session eviction without turning a
-- missing field into zero or depending on any retained encounter.
local empty={id=6,guid=guid,periods={{id=6,encounterKeys={},diagnostic={}}}}
table.insert(pool.visits,empty)
local trash={key="trash6",guid=guid,visitID=6,scope="unclassified",periodLinks={[6]={}},
 encounterLinks={},phase="settled",metrics={damage={status="recorded",value=45},
 healing={status="recorded",value=0},meterDuration={value=4}},breakdowns={}}
table.insert(pool.sessions,trash)
engine.sessionLimit=#pool.sessions
engine.epoch=42
engine:CaptureSession(90211,{guid=guid,instance={id=0},firstSeen=1,lastSeen=2},2)
engine.sessionLimit,engine.epoch=limit,oldEpoch
local only={native=true,quickParts={},guid=guid,visit=empty}
assert(#logs:NativeOptions(only)==2 and empty.savedMeters[1]==trash)
local totals=logs:NativeAnalysis(only,'overall')
assert(totals.damage==45 and totals.healing==0 and totals.dispels==nil)
assert(logs:NativeAnalysis(only,'trash').damage==45)
-- Recovered windows: a shared interval belongs to each overlapping boss,
-- but is counted only once in the visit.
empty.instanceID,empty.enteredAt,empty.difficulty=109,10,1
local function segment(kind,at,keys,total)
 return {kind=kind,started=at,duration=1,attempts=keys,damage={{name='Hit',spellID=55,amount=total}},
  healing=0,damageTaken=5,dispels=0,interrupts=0,deaths=0,events={{kind='cast',name='Hit',spellID=55,at=0}}}
end
empty.recoveredLog={visitID=6,instanceID=109,difficulty=1,enteredAt=10,guid=guid,started=1000,['end']=4000,
 attempts={{name='First',id=1,start=2000,['end']=4000,kill=false},{name='Second',id=2,start=3000,['end']=4000,kill=true}},
 segments={segment('trash',1000,{},5),segment('boss',2000,{2000},15),segment('boss',3000,{2000,3000},20)}}
local choices=logs:NativeOptions(only)
assert(#choices==4 and logs:NativeAnalysis(only,choices[3].value).damage==35)
assert(logs:NativeAnalysis(only,choices[4].value).damage==20)
local recovered=logs:NativeAnalysis(only,'overall')
assert(recovered.damage==40 and recovered.damageTaken==15 and #recovered.events==3)
assert(logs:NativeAnalysis(only,'trash').damage==5)
for _,section in ipairs({'damage','healing','cast','damageTaken','deaths','dispels','interrupts'}) do draw(recovered,section) end
empty.recoveredLog.guid='another'
assert(#logs:NativeOptions(only)==2 and logs:NativeAnalysis(only,'overall').damage==45)
ForeverCoachingDB.nativeCombat=oldDB
