local FC = ForeverCoaching
local engine, recorder = FC.NativeCombat, FC.FightRecorder
local now, inCombat, timers = 0, false, {}
local guid, location = "Player-Test", "Blackrock Spire"
local secret = setmetatable({}, {__index=function() error("secret value indexed") end})
local archive, sources, queried = {}, {}, {}
local function fire(event, ...)
    for _, frame in ipairs(TestFrames) do
        if frame.events[event] then frame:GetScript("OnEvent")(frame, event, ...) end
    end
end
issecretvalue = function(value) return rawequal(value, secret) end
GetTime = function() return now end
InCombatLockdown = function() return inCombat end
UnitGUID = function(unit) if unit == "player" then return guid end end
UnitClass = function() return "Shaman", "SHAMAN" end
GetInstanceInfo = function() return location, "party", 2, nil, nil, nil, nil, 229 end
C_Timer = {After=function(delay, fn) timers[#timers + 1] = {now + delay, fn} end}
Enum = {DamageMeterType={DamageDone=0, HealingDone=2, DamageTaken=7},
    DamageMeterSessionType={Overall=0, Current=1, Expired=2}}
C_DamageMeter = {
    GetAvailableCombatSessions=function() return archive end,
    GetCombatSessionFromID=function(id, meterType)
        assert(not inCombat and id > 0, "Do not query totals in combat or use Overall")
        queried[id] = (queried[id] or 0) + 1
        return sources[id] and sources[id][meterType]
    end,
    GetCombatSessionSourceFromID=function(_, metric, id)
        assert(not inCombat and id == "Player-Test")
        if metric == 0 then return {combatSpells={{spellID=8042,totalAmount=460},secret}} end
    end,
    GetCombatSessionFromType=function() error("Current/Overall cannot supply recorded totals") end,
}
local function advance(seconds)
    local target = now + seconds
    while true do
        local index, time
        for i, timer in ipairs(timers) do
            if timer[1] <= target and (not time or timer[1] < time) then index, time = i, timer[1] end
        end
        if not index then break end
        now = time
        table.remove(timers, index)[2]()
    end
    now = target
end
local function start()
    inCombat = true
    fire("PLAYER_REGEN_DISABLED")
end
local function finish(seconds)
    advance(seconds)
    inCombat = false
    fire("PLAYER_REGEN_ENABLED")
    return assert(engine:GetLatest())
end
local function update(id)
    fire("DAMAGE_METER_COMBAT_SESSION_UPDATED", 0, id)
end
local function player(duration, total, rowGUID)
    return {durationSeconds=duration, combatSources={{isLocalPlayer=true,
        sourceGUID=rowGUID or guid,totalAmount=total,amountPerSecond=type(total)=="number" and total/duration or secret}}}
end
local function publish(id, duration, damage)
    local row = {sessionID=id,durationSeconds=duration}
    local index = #archive + 1
    for i, existing in ipairs(archive) do
        if existing.sessionID == id then index = i; break end
    end
    archive[index] = row
    if damage ~= nil then sources[id] = {[0]=player(duration,damage)} end
end
local function session(id)
    for _, record in ipairs(ForeverCoachingDB.nativeCombat.sessions) do
        if record.meterID == id then return record end
    end
end

local imported, oldReason = {}, "archive duration differs from combat duration"
local legacyEncounter = {key=9,id=100,name="Legacy",outcome="wipe",start=1,finish=2}
local legacy = {id=321,guid=guid,scope="dungeon-pull",instance={name=location},start=1,finish=2,
    meterState="session-unavailable",meterReason=oldReason,encounter=legacyEncounter,
    metrics={damage={status="recorded",value=9999}},observations={}}
ForeverCoachingDB = {playerLogs=imported,nativeCombat={schema=1,nextID=321,records={legacy},nextVisitID=1,
    visits={{id=1,instanceID=229,guid=guid,name=location,periods={{state=legacy.meterState,
        encounter=legacyEncounter,diagnostic={recordID=321,reason=oldReason}}}}}}}
publish(128, 9, 300)
fire("PLAYER_LOGIN")
fire("PLAYER_ENTERING_WORLD")
local db = ForeverCoachingDB.nativeCombat
assert(db.schema==2 and #db.sessions==0 and db.records[1]==legacy and #db.encounters==1)
assert(db.encounters[1].key==9 and db.encounters[1].visitID==1 and db.encounters[1].outcome=="wipe")
assert(legacy.metrics.damage.value==9999 and db.visits[1].periods[1].diagnostic.reason==oldReason)
assert(ForeverCoachingDB.playerLogs==imported and not queried[128])

-- #327: ID 133 grew from 17s to 22s and updated across adjacent periods.
-- An earlier login used the same numeric meter ID in another instance.
legacy.meterContext={epoch=engine.epoch-1,instanceID=109,visitID=1,guid=guid,id=321}
legacy.meterEvents={{id=133,count=2,first=0,last=2}}
start()
publish(133,0)
update(133)
recorder:Record("cast_succeeded",{unit="player",spellID=8042})
advance(2)
update(133)
publish(133,17,1700)
local first = finish(14.18)
assert(first.id==322 and #first.observations.casts.value==1 and not first.metrics.damage)
local s133 = assert(session(133))
assert(s133.scope=="unclassified","a retired epoch cannot poison the current meter")
local trashOnly=engine:GetDungeonAnalysis(guid,s133.visitID)
assert(#trashOnly.bosses==0 and #trashOnly.trashSessions==1 and trashOnly.damage==1700)
legacy.meterContext,legacy.meterEvents=nil,nil
assert(s133.phase=="evolving" and s133.metrics.damage.value==1700)
assert(s133.periodLinks[first.id].state=="verified-update")
start()
update(133)
advance(1.2)
update(133)
publish(133,22,2200)
local second = finish(3.26)
assert(session(133)==s133 and s133.metrics.meterDuration.value==22 and s133.metrics.damage.value==2200)
assert(s133.periodLinks[second.id] and s133.periodCount==2 and not second.metrics.damage)

-- #329: 16s -> 17s. An unreadable newer row leaves the prior snapshot intact.
start()
publish(134,16,1600)
update(134)
advance(2)
update(134)
local growth = finish(14.98)
local s134 = assert(session(134))
assert(s134.periodLinks[growth.id] and s134.metrics.damage.value==1600)
publish(134,17)
sources[134] = {[0]=player(17,secret,secret)}
update(134)
advance(1)
assert(s134.metrics.meterDuration.value==17 and s134.metrics.damage.value==1600)
assert(s134.metrics.damage.meterDuration==16)
sources[134][0]=player(17,1700,secret)
update(134)
advance(1)
assert(s134.metrics.damage.value==1700 and s134.metrics.damage.meterDuration==17)
assert(s134.breakdowns.damage.status=="partial" and #s134.breakdowns.damage.value==1)
sources[134][2]=player(17,0)
advance(2)
assert(s134.metrics.healing.status=="recorded" and s134.metrics.healing.value==0)

-- A shorter, archive-aligned read supersedes a transient long sample.
sources[134][0]=player(15,1590)
engine:ReadMeter(s134)
assert(s134.metrics.damage.value==1700,"A shorter unrelated clock cannot replace the aligned sample")
s134.metrics.meterDuration.value=15
engine:ReadMeter(s134)
assert(s134.metrics.damage.value==1590 and s134.metrics.damage.previousDuration==17)
assert(s134.metrics.dps.meterDuration==15 and s134.breakdowns.damage.meterDuration==15)
sources[134][0]=player(15,secret)
engine:ReadMeter(s134)
assert(s134.metrics.damage.value==1590)
s134.metrics.meterDuration.value=17
sources[134][0]=player(17,1700,secret)
engine:ReadMeter(s134)

-- #330: the period observed 134. A delayed transient 2s ID 135 is
-- a separate session, and waiting for its personal row cannot relabel it.
start()
update(134)
local unrelated = finish(4.06)
advance(14.5)
publish(135,2)
sources[135] = {[0]={durationSeconds=2,combatSources={{sourceGUID="Party-Other",totalAmount=900}}}}
update(135)
advance(1)
local s135 = assert(session(135))
assert(not s135.periodLinks[unrelated.id] and s135.association=="unassociated" and not s135.metrics.damage.value)
assert(s135.damageRead=="local player row absent")
start()
update(135)
advance(3)
update(135)
publish(135,7,700)
local follow = finish(3.45)
assert(s135.periodLinks[follow.id] and not s135.periodLinks[unrelated.id] and s135.metrics.damage.value==700)
assert(not unrelated.metrics.damage and not follow.metrics.damage)

-- #225: ID 39 was updated, but unrelated 17s ID 40 appeared.
fire("PLAYER_ENTERING_WORLD")
location="Scholomance"
start()
update(39)
advance(20)
update(39)
publish(40,17,1000)
local long = finish(55.652)
local s40 = assert(session(40))
assert(math.abs(long.finish-long.start-75.652)<0.001)
assert(not session(39) and not s40.periodLinks[long.id] and s40.metrics.damage.value==1000)

-- Drakkisath's 135.48s kill spanned two personal periods with updates to 160.
fire("PLAYER_ENTERING_WORLD")
location="Blackrock Spire"
fire("ENCOUNTER_START",3069,"General Drakkisath",1,5)
local attempt = db.encounters[1]
advance(4.082)
start()
update(160)
advance(3)
update(160)
publish(160,84,8400)
local bossA = finish(63.965)
advance(12.963)
start()
update(160)
advance(3)
update(160)
advance(48.47)
fire("ENCOUNTER_END",3069,"General Drakkisath",1,5,1)
publish(160,135,13500)
local bossB = finish(.375)
local s160 = assert(session(160))
assert(math.abs(attempt.finish-attempt.start-135.48)<0.001 and attempt.outcome=="success")
assert(bossA.encounterKeys[1]==attempt.key and bossB.encounterKeys[1]==attempt.key and not bossB.encounter)
assert(s160.periodCount==2 and s160.encounterLinks[attempt.key]=="period-overlap")
assert(s160.scope=="boss-overlap-unverified" and s160.metrics.damage.value==13500)
start()
update(160)
advance(2)
update(160)
finish(3)
assert(s160.scope=="mixed" and s160.periodCount==3)
fire("ENCOUNTER_START",3069,"General Drakkisath",1,5)
advance(4)
fire("ENCOUNTER_END",3069,"General Drakkisath",1,5,0)
assert(db.encounters[1].outcome=="wipe" and db.encounters[1].finish-db.encounters[1].start==4)
fire("ENCOUNTER_END",3070,"End-only Boss",1,5,0)
assert(db.encounters[1].outcome=="wipe" and db.encounters[1].boundary=="end-only" and not db.encounters[1].start)
local encountersBeforeRepeat = #db.encounters
fire("ENCOUNTER_END",3070,"End-only Boss",1,5,0)
assert(#db.encounters==encountersBeforeRepeat)

-- Eviction does not remove previously readable snapshots.
publish(161,9,900)
update(161)
advance(3)
assert(s160.phase=="settled")
archive, sources[160] = {}, nil
advance(25)
assert(session(160)==s160 and s160.metrics.damage.value==13500)
assert(ForeverCoachingDB.playerLogs==imported)

-- Reexecute the recorder with the same SavedVariables. Even when the startup
-- archive is initially empty, a previous ID arriving later isn't recaptured.
local count = #db.sessions
for _, frame in ipairs(TestFrames) do
    if frame.events.DAMAGE_METER_COMBAT_SESSION_UPDATED then frame.events={} end
end
assert(load(NativeCombatTestSource))()
engine=FC.NativeCombat
fire("PLAYER_LOGIN")
fire("PLAYER_ENTERING_WORLD",false,true)
publish(161,9,900)
update(161)
advance(2)
assert(#db.sessions==count and session(160)==s160)
publish(162,8,800)
update(162)
advance(2)
assert(#db.sessions==count+1 and session(162).epoch~=s160.epoch)

-- One personal period can observe multiple IDs. Zero-duration rows have an
-- identity and may mature later, but never contribute invented statistics.
start()
publish(163,0)
update(163)
advance(2)
update(163)
publish(164,4,400)
update(164)
advance(2)
update(164)
local mixedPeriod=finish(2)
local s163, s164=assert(session(163)), assert(session(164))
assert(s163.periodLinks[mixedPeriod.id] and s164.periodLinks[mixedPeriod.id])
assert(not s163.metrics.meterDuration.value and not s163.metrics.damage.value and not mixedPeriod.metrics.damage)
publish(163,5,500)
update(163)
advance(2)
assert(session(163)==s163 and s163.metrics.damage.value==500)

local output, originalPrint = {}, print
print = function(message) output[#output+1] = message end
SlashCmdList.FOREVERCOACHINGNATIVE("summary dungeon")
assert(output[1]:find("1.2-dev-coach.6",1,true))
assert(output[2]:find("Meter sessions retained",1,true))
assert(output[3]:find("Personal combat periods",1,true))
assert(output[4]:find("Verified links",1,true))
assert(not table.concat(output,"\n"):find("match rate",1,true))
output={}
SlashCmdList.FOREVERCOACHINGNATIVE("session 160")
assert(output[1]:find("160",1,true) and output[1]:find("mixed",1,true))
print = originalPrint

local previous164 = assert(session(164))
engine.sessionLimit = #db.sessions
archive = {}
fire("DAMAGE_METER_RESET")
publish(164,11,1100)
update(164)
advance(2)
local reset164 = assert(session(164))
assert(reset164.key ~= previous164.key and reset164.metrics.damage.value==1100)
assert(previous164.metrics.damage.value==400 and #db.sessions==engine.sessionLimit)

-- Reduced fixture from the Barrow Deeps capture. The raw effective damage
-- reconciliation is offline evidence and must not promote the live association.
engine.sessionLimit=80
local kind, map="raid",3052
location="The Barrow Deeps"
GetInstanceInfo=function() return location,kind,243,nil,nil,nil,nil,map end
fire("PLAYER_ENTERING_WORLD",false,false)
start()
fire("ENCOUNTER_START",3491,"Chillhowl",243,10)
local chillhowl=db.encounters[1]
update(165)
advance(259.725)
fire("ENCOUNTER_END",3491,"Chillhowl",243,10,1)
publish(165,259,108719)
sources[165][0].durationSeconds=261
sources[165][0].combatSources[1].amountPerSecond=108719/261
update(165)
finish(.1)
local raidSample=assert(session(165))
assert(raidSample.metrics.damage.value==108719 and raidSample.metrics.damage.meterDuration==261)
assert(raidSample.metrics.meterDuration.value==259 and raidSample.readDiagnostics.damage.sourceDuration==261)
assert(raidSample.scope=="boss-overlap-unverified" and chillhowl.visitID)
assert(math.abs(chillhowl.finish-chillhowl.start-259.725)<.001)
local oldVisit=chillhowl.visitID
fire("PLAYER_ENTERING_WORLD",false,false)
start()
fire("ENCOUNTER_START",3491,"Chillhowl",243,10)
local nextAttempt=db.encounters[1]
fire("ENCOUNTER_END",3491,"Chillhowl",243,10,0)
finish(1)
assert(nextAttempt.visitID~=oldVisit)
assert(engine:GetRaidSummary(guid,"barrow").kills==1 and engine:GetRaidSummary(guid,"barrow").wipes==1)
assert(#engine:GetRaidSummary(guid,"barrow").visits==2)

-- An ID observed in a raid and then in active PvP stays cross-context.
start()
publish(166,2305,103352)
update(166)
finish(2)
local cross=assert(session(166))
kind,map,location="pvp",30,"Alterac Valley"
fire("PLAYER_ENTERING_WORLD",false,false)
start()
update(166)
finish(2)
assert(cross.scope=="cross-context" and cross.metrics.damage.value==103352)
assert(engine:GetRaidSummary(guid,"barrow").crossContext>=1)
local raidHistory=engine:GetRaidSummary(guid,"barrow")
for _=1,engine.keep+1 do start();finish(1) end
assert(engine:GetRaidSummary(guid,"barrow").kills==raidHistory.kills)
assert(engine:GetRaidSummary(guid,"barrow").bossOnly==0)
output={}
print=function(message) output[#output+1]=message end
SlashCmdList.FOREVERCOACHINGNATIVE("summary raid barrow")
assert(table.concat(output,"\n"):find("verified boss-only 0",1,true))
print=originalPrint

do
    local boss=raidHistory.bosses[1]
    assert(#raidHistory.bosses==1 and boss.pulls==2 and boss.kills==1 and boss.wipes==1)
    assert(math.abs(boss.fastestKill-259.725)<.001 and not boss.longestWipe)
    assert(table.concat(output,"\n"):find("fastest kill 259.7s",1,true))
    local firstVisit=engine:GetRaidSummary(guid,tostring(oldVisit))
    assert(firstVisit.bosses[1].pulls==1 and firstVisit.bosses[1].wipes==0)
    local saved=db.encounters
    db.encounters={}
    local function add(id,difficulty,outcome,seconds)
        table.insert(db.encounters,{guid=guid,instance=chillhowl.instance,id=id,difficulty=difficulty,
            name="Boss",outcome=outcome,start=0,finish=seconds})
    end
    add(1,243,"success",60)
    add(1,243,"success",45)
    add(1,243,"wipe",15)
    add(1,243,"wipe",38)
    add(1,243,"unknown",120)
    add(1,244,"success",10)
    add(2,243,"wipe",nil)
    local bosses=engine:GetRaidSummary(guid,"barrow").bosses
    assert(#bosses==3 and bosses[1].fastestKill==45 and bosses[1].longestWipe==38)
    assert(bosses[1].pulls==5 and bosses[1].unknown==1 and bosses[2].fastestKill==10)
    assert(bosses[3].wipes==1 and not bosses[3].longestWipe)
    db.encounters=saved
end

-- Cast review is per personal period. Never merge pre-pull or party observations.
do
    assert(not engine:GetCastReview({}))
    assert(not engine:GetCastReview(first).gap)
    kind,map,location="party",230,"Blackrock Depths"
    fire("PLAYER_ENTERING_WORLD",false,false)
    start()
    recorder:Record("cast_succeeded",{unit="player",spellID=999,recordedBeforeCombat=true})
    recorder:Record("cast_succeeded",{unit="player",spellID=8042})
    advance(1)
    recorder:Record("movement_start",{unit="player"})
    recorder:Record("cast_succeeded",{unit="party1",spellID=999})
    recorder:Record("cast_interrupted",{unit="player"})
    advance(6)
    recorder:Record("cast_succeeded",{unit="player",spellID=403})
    advance(2)
    recorder:Record("cast_succeeded",{unit="player",spellID=8042})
    local pull=finish(1)
    local review=engine:GetCastReview(pull)
    local strip=engine.lastVisitPeriod.timeline
    assert(#strip==5 and strip[1][2]==8042 and strip[2][3]=="movement_start")
    assert(strip[3][3]=="cast_interrupted" and strip[3][1]==1 and strip[4][1]==7)
    assert(review.count==3 and #review.spells==2 and review.spells[1].id==8042 and review.spells[1].count==2)
    assert(review.gap.seconds==7 and review.gap.last.sincePrevious=="movement change, interrupted cast")
    assert(not pull.observations.casts.value[3].sincePrevious)
    output={}
    print=function(message) output[#output+1]=message end
    SlashCmdList.FOREVERCOACHINGNATIVE("casts")
    assert(table.concat(output,"\n"):find("Longest interval 7.0s",1,true))
    pull.observations.truncated=true
    SlashCmdList.FOREVERCOACHINGNATIVE("casts "..pull.id)
    assert(table.concat(output,"\n"):find("recorder limit reached",1,true))
    local actual=guid
    guid="Another character"
    SlashCmdList.FOREVERCOACHINGNATIVE("casts "..pull.id)
    assert(output[#output]:find("No matching personal combat period",1,true))
    guid=actual
    print=originalPrint
end

do
    local savedAPI = C_UnitAuras
    local visible = 2
    C_UnitAuras = {GetAuraDataByIndex=function(unit,index,filter)
        if unit=="player" and filter=="HELPFUL" and index<=visible then
            return {spellId=123,name="Test",auraInstanceID=index}
        end
    end}
    start()
    recorder:Auras("player")
    recorder:Record("cast_succeeded",{unit="player",spellID=403})
    recorder:Record("ability_state",{unit="player",spellID=403,cooldownDuration=12})
    recorder:Record("resource",{unit="player",powerType=3,power=20,maxPower=100})
    advance(2)
    visible=1
    recorder:Auras("player")
    recorder:Record("resource",{unit="player",powerType=3,power=100,maxPower=100})
    advance(3)
    visible=0
    recorder:Auras("player")
    visible=1
    recorder:Auras("player")
    local pull=finish(1)
    C_UnitAuras=savedAPI
    assert(#pull.observations.buffs.value==1)
    local function coach()
        local lines={}
        print=function(s) lines[#lines+1]=s end
        SlashCmdList.FOREVERCOACHINGNATIVE("coach "..pull.id)
        print=originalPrint
        return table.concat(lines,"\n")
    end
    local report=coach()
    assert(report:find("x1 | sampled duration 12.0s | first 0.0s",1,true),report)
    assert(report:find("5.0s across closed",1,true),report)
    assert(report:find("20.0% to 100.0%. Full at 2.0s",1,true),report)
    local actual=guid
    guid="Someone else"
    assert(coach():find("No matching personal",1,true))
    guid=actual
    pull.observations={truncated=true,resources={value={{power=0,maximum=0,powerType=0}}}}
    report=coach()
    assert(report:find("recorder limit reached") and report:find("Buff uptime unavailable")
        and report:find("Resource samples unavailable") and not report:find("sampled duration"))
end

do
    local prevType,prevPower,prevMax,prevAuras=UnitPowerType,UnitPower,UnitPowerMax,C_UnitAuras
    UnitPowerType=function() return 3,secret end
    UnitPower=function() return secret end
    UnitPowerMax=function() return 100 end
    C_UnitAuras={GetAuraDataByIndex=function(_,index,filter)
        if filter=="HARMFUL" then return secret end
        if index==1 then return {spellId=123,name=secret} end
    end}
    start()
    local a=finish(1).observations
    assert(a.apiStatus.power=="restricted" and not a.resources.value)
    assert(#a.buffSightings==1 and not a.buffs.value and a.apiStatus.HARMFUL=="restricted")
    UnitPower=function() return 0 end
    C_UnitAuras=nil
    start()
    local b=finish(1).observations
    assert(b.apiStatus.HELPFUL=="unavailable" and b.resources.value[1].power==0)
    UnitPower=function() return nil end
    start()
    assert(finish(1).observations.apiStatus.power=="missing")
    UnitPowerType=nil
    UnitPower=function(_,powerType) assert(powerType==nil);return 71 end
    start()
    local raw=finish(1).observations
    assert(raw.apiStatus.powerType=="unavailable" and not raw.resources.value[1].powerType)
    assert(raw.resources.value[1].power==71)
    UnitPowerType,UnitPower,UnitPowerMax,C_UnitAuras=prevType,prevPower,prevMax,prevAuras
end
do
    start()
    recorder:Record("health",{unit="player",health=171,maxHealth=2200})
    advance(1)
    recorder:Record("health",{unit="player",health=0,maxHealth=2200})
    recorder:Record("death",{unit="player"})
    finish(1)
    local death=engine.lastVisitPeriod.timeline[1]
    assert(death[3]=="death" and death.health.value==171 and death.health.ago==1)
    start()
    recorder:Record("health",{unit="player",health=500})
    advance(11)
    recorder:Record("death",{unit="player"})
    finish(1)
    assert(not engine.lastVisitPeriod.timeline[1].health)
end

-- A raid can load during combat. Recover both missed edges without turning a
-- restricted combat state into a false ending or a sampling error into a lost pull.
do
    local tick
    for _,frame in ipairs(TestFrames) do
        if frame.events.PLAYER_REGEN_DISABLED then tick=frame:GetScript("OnUpdate") end
    end
    GetInstanceInfo=function() return "Test raid",nil,242,nil,nil,nil,nil,2981 end
    IsInInstance=function() return true,"raid" end
    local owner=guid
    UnitGUID=function() return owner end
    fire("PLAYER_ENTERING_WORLD",false,false)
    UnitGUID=function() return secret end
    UnitAffectingCombat=function() return true end
    tick(nil,1)
    assert(engine.active.visit.kind=="raid" and engine.active.guid==owner)
    fire("ENCOUNTER_START",3343,"Final",242,20)
    UnitAffectingCombat=function() return secret end
    tick(nil,1);tick(nil,1)
    assert(recorder.active)
    fire("ENCOUNTER_END",3343,"Final",242,20,1)
    inCombat=false
    UnitAffectingCombat=function() return false end
    local sample=recorder.Sample
    recorder.Sample=function() error("sample fixture") end
    now=now+5
    tick(nil,1);tick(nil,1)
    recorder.Sample=sample
    local n=ForeverCoachingDB.nativeCombat
    assert(not recorder.active and n.health.lastPeriod==n.records[1].id)
    assert(n.records[1].scope=="raid-boss" and n.raidVisits[1].periods[1].timelineLimited)
    assert(n.health.lastFailure=="sampling" and n.health.failures>=3)
    local lines={}
    print=function(line) lines[#lines+1]=line end
    SlashCmdList.FOREVERCOACHINGNATIVE("health")
    print=originalPrint
    assert(table.concat(lines):find("sample fixture",1,true))
    UnitGUID=function() return owner end
    fire("PLAYER_REGEN_DISABLED")
    local previous=n.nextID
    now=now+2
    fire("PLAYER_LOGOUT")
    assert(n.nextID==previous+1 and not recorder.active and n.raidVisits[1].periods[2].timelineLimited)
    recorder.registered.PLAYER_REGEN_DISABLED=false
    fire("PLAYER_ENTERING_WORLD",false,false)
    assert(n.health.lastFailure=="registration PLAYER_REGEN_DISABLED")
    recorder.registered.PLAYER_REGEN_DISABLED=true
end

do
    local function visit(id)
        return engine:VisitFor({kind="party",id=id,name="Test",difficulty=1},guid)
    end
    local pinned=visit(90001)
    pinned.favorite=true
    for id=90002,90009 do visit(id) end
    local rows=ForeverCoachingDB.nativeCombat.visits
    assert(#rows==6 and rows[6]==pinned and rows[1].instanceID==90009)
end

-- Forever instance 109: difficulty stabilizes after entry and the two
-- dragons can be alive together. A reload must preserve both open keys.
do
    local difficulty=0
    GetInstanceInfo=function() return "Sunken Temple","party",difficulty,nil,nil,nil,nil,109 end
    UnitGUID=function() return guid end
    fire("PLAYER_LOGIN")
    fire("PLAYER_ENTERING_WORLD",true,false)
    local v=engine:VisitFor({id=109,name="Sunken Temple",kind="party",difficulty=0},guid)
    difficulty=1
    fire("ENCOUNTER_START",3588,"Dreamscythe",1,5)
    fire("ENCOUNTER_START",3587,"Weaver",1,5)
    assert(engine.visit==v and v.difficulty==1)
    fire("PLAYER_LOGOUT")
    fire("PLAYER_LOGIN")
    fire("PLAYER_ENTERING_WORLD",false,true)
    assert(engine.visit==v and engine.openEncounters[3588] and engine.openEncounters[3587])
    now=now+12
    fire("ENCOUNTER_END",3588,"Dreamscythe",1,5,0)
    fire("ENCOUNTER_END",3587,"Weaver",1,5,1)
    local data=engine:GetDungeonAnalysis(guid,v.id)
    assert(#data.bosses==2 and data.bosses[2].encounter.outcome=="wipe")
    assert(data.bosses[1].encounter.outcome=="success" and data.bosses[1].encounter.start)
    assert(not engine:GetDungeonAnalysis("another-character",v.id))
    fire("PLAYER_LOGOUT")
    fire("PLAYER_LOGIN")
    fire("PLAYER_ENTERING_WORLD",true,false)
    assert(not engine.visit and #engine:GetDungeonAnalysis(guid,v.id).bosses==2)
end
