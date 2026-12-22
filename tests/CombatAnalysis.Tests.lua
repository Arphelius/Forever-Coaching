local FC=ForeverCoaching
local guid=UnitGUID("player")
local usage={counts={[42]=3},cooldowns={[42]=true}}
local visit={id=51,guid=guid,name="Test dungeon",periods={
    {id=1,encounterKeys={},usage=usage},{id=2,encounterKeys={77},usage=usage},
    {id=3,encounterKeys={77,78}},{id=4,encounterKeys={}}}}
local session={guid=guid,visitID=51,epoch=9,meterID=1,key="9:1",phase="settled",scope="mixed",
    periodCount=2,periodLinks={[1]={},[2]={}},encounterLinks={[77]=true},
    metrics={meterDuration={value=20},damage={status="recorded",value=450,meterDuration=23}},
    breakdowns={damage={status="partial",value={{spellID=42,amount=200}}}}}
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
click("My Logs")
