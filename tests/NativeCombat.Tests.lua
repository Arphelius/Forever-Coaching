local FC = ForeverCoaching
local engine, recorder = FC.NativeCombat, FC.FightRecorder
local now, inCombat, kind, timers = 0, false, "party", {}
local hidden = setmetatable({}, { __index = function() error("secret value indexed") end })
local rows = { { sessionID = 0 }, { sessionID = 10 } }
local uploaded = {}
local queried = {}
local function fire(event, ...)
    for _, frame in ipairs(TestFrames) do
        if frame.events[event] then frame:GetScript("OnEvent")(frame, event, ...) end
    end
end
issecretvalue = function(value) return rawequal(value, hidden) end
GetTime = function() return now end
InCombatLockdown = function() return inCombat end
UnitGUID = function(unit) if unit == "player" then return "Player-Test" end end
UnitClass = function() return "Shaman", "SHAMAN" end
GetInstanceInfo = function() return "Example", kind, 2, nil, nil, nil, nil, 100 end
C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end }
Enum = { DamageMeterType = { DamageDone = 0, HealingDone = 2, DamageTaken = 7, Interrupts = 5, Dispels = 6 } }
C_DamageMeter = {
    GetAvailableCombatSessions = function() return rows end,
    GetCombatSessionFromID = function(id, meterType)
        assert(not inCombat and id > 10, "matched a rollup, stale ID or protected session")
        queried[id] = true
        return uploaded[id] and uploaded[id][meterType]
    end,
    GetCombatSessionSourceFromID = function(_, meterType, guid)
        assert(guid == "Player-Test")
        if meterType == 0 then return { combatSpells = { { spellID = 8042, totalAmount = 800 }, hidden } } end
    end,
}
local oldImports = {}
ForeverCoachingDB = { playerLogs = oldImports }
local function begin()
    inCombat = true
    fire("PLAYER_REGEN_DISABLED")
end
local function finish()
    now = now + 8
    inCombat = false
    fire("PLAYER_REGEN_ENABLED")
    return assert(engine:GetLatest())
end
local function runTimers()
    local queued = timers
    timers = {}
    for _, fn in ipairs(queued) do fn() end
end
local function announce(id)
    rows[#rows + 1] = { sessionID = id, durationSeconds = 7 }
end
local function player(total, rate)
    return { combatSources = { { isLocalPlayer = true, sourceGUID = "Player-Test",
        totalAmount = total, amountPerSecond = rate } } }
end

begin()
recorder:Record("cast_succeeded", { unit = "player", spellID = 8042 })
recorder:Record("cast_succeeded", { unit = "party1", spellID = 9000 })
recorder:Record("death", { unit = "player" })
recorder:Record("death", { unit = "player" })
local trash = finish()
assert(trash.scope == "dungeon-pull" and trash.class == "SHAMAN")
assert(trash.metrics.duration.value == 8 and trash.metrics.deaths.value == 1)
assert(trash.metrics.deaths.status == "partial" and not trash.meterID)
assert(#trash.observations.casts.value == 1 and trash.observations.casts.value[1].spellID == 8042)
uploaded[11] = { [0] = player(800, 100), [2] = player(0, 0), [7] = player(hidden),
    [6] = { combatSources = { hidden, { isLocalPlayer = false, sourceGUID = "Other", totalAmount = 8 } } } }
announce(11)
fire("DAMAGE_METER_COMBAT_SESSION_UPDATED", 0, 0)
assert(not trash.meterID)
fire("DAMAGE_METER_COMBAT_SESSION_UPDATED", 0, 11)
assert(trash.meterID == 11 and queried[11] and trash.metrics.meterDuration.value == 7)
assert(trash.metrics.damage.value == 800 and trash.metrics.dps.value == 100)
assert(trash.metrics.healing.status == "recorded" and trash.metrics.hps.value == 0)
assert(trash.metrics.damageTaken.status == "unavailable" and trash.metrics.dispels.value == nil)
assert(trash.breakdowns.damage.status == "partial" and #trash.breakdowns.damage.value == 1)
runTimers()
assert(#ForeverCoachingDB.nativeCombat.records == 1 and ForeverCoachingDB.playerLogs == oldImports)

kind = "raid"
begin()
fire("ENCOUNTER_START", 42, "Boss", 3, 20)
announce(12)
local first = finish()
begin()
fire("ENCOUNTER_END", 42, "Boss", 3, 20, 0)
announce(13)
local second = finish()
assert(first.scope == "raid-boss" and second.scope == "raid-boss")
assert(first.encounter.key == second.encounter.key and first.encounter.outcome == "wipe")
assert(first.meterID == 12 and second.meterID == 13)
runTimers()

kind = "party"
engine:EncounterStart(43, "Dungeon Boss", 2, 5)
begin()
engine:EncounterEnd(43, "Dungeon Boss", 2, 5, 1)
announce(14)
local boss = finish()
assert(boss.scope == "dungeon-boss" and boss.encounter.outcome == "success")
runTimers()

begin()
announce(15)
announce(16)
local ambiguous = finish()
assert(ambiguous.meterState == "ambiguous" and not queried[15] and not queried[16])
begin()
local previous = finish()
begin()
announce(17)
local overlap = finish()
assert(previous.meterState == "ambiguous" and not overlap.meterID and not queried[17])
runTimers()
assert(overlap.meterState == "session-unavailable")

begin()
local stillPending = finish()
announce(18)
begin()
announce(19)
fire("DAMAGE_METER_COMBAT_SESSION_UPDATED", 0, 19)
local nextPull = finish()
assert(nextPull.meterID == 19 and not queried[18] and stillPending.meterState == "ambiguous")
runTimers()

rows[#rows + 1] = { sessionID = 20 }
table.remove(rows, 1)
begin()
fire("DAMAGE_METER_COMBAT_SESSION_UPDATED", 0, 20)
rows[#rows].durationSeconds = 8
local rolling = finish()
assert(rolling.meterID == 20 and rolling.meterMatch == "active-archive-row")
runTimers()

now = now + 9
kind = "none"
rows = hidden
begin()
local world = finish()
assert(world.scope == "world-pull" and world.meterState == "baseline-unavailable")
assert(world.metrics.damage.status == "unavailable" and world.metrics.damage.value == nil)

engine.keep = 2
engine.observationLimit = 1
local recordID = world.id
begin()
recorder:Record("cast_succeeded", { unit = "player", spellID = 8042 })
recorder:Record("cast_succeeded", { unit = "player", spellID = 8050 })
local capped = finish()
assert(capped.id > recordID and #ForeverCoachingDB.nativeCombat.records == 2)
assert(capped.observations.truncated and #capped.observations.casts.value == 1)
assert(ForeverCoachingDB.playerLogs == oldImports)

rows = {}
begin()
local waiting = finish()
runTimers()
assert(waiting.meterState == "session-unavailable" and not waiting.meterID)
begin()
fire("DAMAGE_METER_RESET")
local reset = finish()
assert(reset.meterState == "baseline-invalidated" and not reset.meterID)
assert(engine:GetLatest().id == reset.id)

-- A world pull can update the Current view without adding an archive row.
Enum.DamageMeterSessionType = { Overall = 0, Current = 1, Expired = 2 }
local currentDamage = 30
C_DamageMeter.GetCombatSessionFromType = function(sessionType)
    if sessionType == 1 then return inCombat and hidden or player(currentDamage, 20) end
    if sessionType == 0 then return player(99999, 500) end
end
C_DamageMeter.GetSessionDurationSeconds = function(sessionType)
    if sessionType == 1 then return inCombat and hidden or 6 end
end
C_DamageMeter.GetCombatSessionSourceFromType = function(sessionType, _, guid)
    assert(sessionType == 1 and not inCombat and guid == "Player-Test")
    return { combatSpells = { { spellID = 8042, totalAmount = currentDamage }, hidden } }
end
local output, originalPrint = {}, print
print = function(message) output[#output + 1] = message end
SlashCmdList.FOREVERCOACHINGMETERDEBUG("start")
begin()
fire("DAMAGE_METER_COMBAT_SESSION_UPDATED", 0, 0)
fire("DAMAGE_METER_COMBAT_SESSION_UPDATED", 0, 55)
fire("DAMAGE_METER_CURRENT_SESSION_UPDATED")
currentDamage = 120
local worldWithoutArchive = finish()
runTimers()
SlashCmdList.FOREVERCOACHINGMETERDEBUG("")
print = originalPrint
local report = table.concat(output, "\n")
assert(report:find("Before pull archive [readable]: empty", 1, true))
assert(report:find("Pull start | Current: restricted", 1, true))
assert(report:find("Before pull | Current: duration absent, clock 6, sources 1, player damage 30, DPS 20, spells 1/2", 1, true))
assert(report:find("1s after | Current: duration absent, clock 6, sources 1, player damage 120, DPS 20, spells 1/2", 1, true))
assert(report:find("during SESSION id=55", 1, true))
assert(report:find("55 rejected: no readable post-pull archive entry", 1, true))
assert(report:find("12s after", 1, true))
assert(worldWithoutArchive.meterState == "session-unavailable" and not worldWithoutArchive.metrics.damage.value)
assert(not report:find("99999", 1, true), "Do not include overall values in the shareable report")

output = {}
print = function(message) output[#output + 1] = message end
SlashCmdList.FOREVERCOACHINGMETERDEBUG("start")
announce(56)
begin()
local listedAtStart = finish()
runTimers()
SlashCmdList.FOREVERCOACHINGMETERDEBUG("")
print = originalPrint
report = table.concat(output, "\n")
assert(report:find("Pull start archive [readable]: 56/7.0s", 1, true))
assert(report:find("Rejected (already in pull-start list): 56", 1, true))
assert(listedAtStart.meterState == "session-unavailable" and not queried[56])

-- Live Forever can insert the active ID before PLAYER_REGEN_DISABLED.
C_DamageMeter.GetSessionDurationSeconds = function(sessionType)
    if sessionType == 1 then return inCombat and 0 or 11 end
end
output = {}
print = function(message) output[#output + 1] = message end
SlashCmdList.FOREVERCOACHINGMETERDEBUG("start")
announce(59)
uploaded[59] = { [0] = player(5031, 457.36) }
begin()
fire("DAMAGE_METER_COMBAT_SESSION_UPDATED", 0, 0)
fire("DAMAGE_METER_COMBAT_SESSION_UPDATED", 0, 59)
fire("DAMAGE_METER_CURRENT_SESSION_UPDATED")
fire("DAMAGE_METER_COMBAT_SESSION_UPDATED", 2, 59)
local opening = finish()
runTimers()
SlashCmdList.FOREVERCOACHINGMETERDEBUG("")
print = originalPrint
assert(opening.meterID == 59 and opening.metrics.damage.value == 5031 and opening.metrics.dps.value == 457.36)
assert(table.concat(output, "\n"):find("59 accepted: Current opened with this ID", 1, true))

begin()
fire("DAMAGE_METER_CURRENT_SESSION_UPDATED")
fire("DAMAGE_METER_COMBAT_SESSION_UPDATED", 0, 56)
fire("DAMAGE_METER_COMBAT_SESSION_UPDATED", 0, 59)
local multipleUpdated = finish()
runTimers()
assert(not multipleUpdated.meterID and not queried[56])

announce(60)
inCombat = true
fire("DAMAGE_METER_CURRENT_SESSION_UPDATED")
fire("DAMAGE_METER_COMBAT_SESSION_UPDATED", 0, 60)
begin()
local early = finish()
runTimers()
assert(early.meterID == 60 and early.meterMatch == "opening-transition")

-- Timing and meter values reproduced from the Dec 13 dungeon snapshot.
local contaminated = {
    id = 71, meterID = 128, meterState = "matched",
    start = 177225.002, finish = 177333.396,
    encounter = { id = 3499, start = 177244.353, finish = 177297.332, outcome = "success" },
    metrics = { meterDuration = { value = 89, source = "meter" },
        damage = { value = 48312, source = "meter" }, dps = { value = 542.8314606741573, source = "meter" } },
    breakdowns = { damage = { status = "recorded", value = {{ spellID = 6603, amount = 10933 }} } },
}
table.insert(ForeverCoachingDB.nativeCombat.records, contaminated)
fire("PLAYER_LOGIN")
assert(contaminated.meterState == "encounter-window-unverified" and contaminated.meterID == 128)
assert(contaminated.metrics.damage.value == nil and contaminated.breakdowns.damage.value == nil)
assert(contaminated.metrics.meterDuration.value == 89 and contaminated.encounter.outcome == "success")

kind = "party"
fire("ENCOUNTER_START", 3499, "Ravasaur Hunters", 1, 5)
begin()
announce(61)
rows[#rows].durationSeconds = 8
uploaded[61] = { [0] = player(800, 100) }
local aligned = finish()
fire("ENCOUNTER_END", 3499, "Ravasaur Hunters", 1, 5, 1)
runTimers()
assert(aligned.meterState == "matched" and aligned.metrics.damage.value == 800)

-- A rolling archive publishes pull A only after pull B is already in combat.
fire("PLAYER_ENTERING_WORLD")
begin()
fire("DAMAGE_METER_COMBAT_SESSION_UPDATED", 0, 62)
local delayed = finish()
assert(not delayed.meterID)
begin()
table.remove(rows, 1)
announce(62)
fire("DAMAGE_METER_COMBAT_SESSION_UPDATED", 0, 62)
announce(63)
fire("DAMAGE_METER_COMBAT_SESSION_UPDATED", 0, 63)
local consecutive = finish()
assert(delayed.meterID == 62 and consecutive.meterID == 63)
runTimers()
begin()
fire("DAMAGE_METER_CURRENT_SESSION_UPDATED")
fire("DAMAGE_METER_COMBAT_SESSION_UPDATED", 0, 62)
local duplicate = finish()
runTimers()
assert(duplicate.meterState == "session-unavailable" and not duplicate.meterID)
assert(#ForeverCoachingDB.nativeCombat.records == 2, "Fixture must evict a detailed record")
local periods = ForeverCoachingDB.nativeCombat.visits[1].periods
assert(periods[1].diagnostic.recordID == delayed.id and periods[1].diagnostic.meterID == 62)
assert(periods[1].diagnostic.eligibleEventID == 62 and periods[1].diagnostic.matchedAfter > 0)
assert(periods[1].diagnostic.afterCombat.meterEvents[1].id == 62)
assert(periods[2].diagnostic.events[1].owned and periods[2].diagnostic.events[1].id == 62)
assert(periods[2].diagnostic.eligibleEventID == 63 and periods[2].diagnostic.damageRead == "session absent")
assert(periods[3].diagnostic.reason == duplicate.meterReason)
output = {}
print = function(message) output[#output + 1] = message end
SlashCmdList.FOREVERCOACHINGNATIVE("summary dungeon example")
assert(table.concat(output, "\n"):find("Periods 3 | matched 2 (66.7%) | unavailable 1", 1, true))
for _, command in ipairs({ "summary dungeon", "  SUMMARY   Dungeon  ", "summary\194\160dungeon",
    "summary dungeon " .. ForeverCoachingDB.nativeCombat.visits[1].id }) do
    output = {}
    SlashCmdList.FOREVERCOACHINGNATIVE(command)
    assert(output[1]:find("FC native summary [1.2-dev-summary.3] | Example visit #", 1, true))
    assert(output[2]:find("Periods 3", 1, true))
end
output = {}
SlashCmdList.FOREVERCOACHINGNATIVEDUNGEON()
assert(output[2]:find("Periods 3", 1, true))
output = {}
SlashCmdList.FOREVERCOACHINGNATIVEBUILD()
assert(output[1] == "ForeverCoaching native recorder build 1.2-dev-summary.3")
output = {}
SlashCmdList.FOREVERCOACHINGNATIVE("summary dunegon")
assert(#output == 1 and output[1]:find("Use /fcnative summary", 1, true))
output = {}
SlashCmdList.FOREVERCOACHINGNATIVE("summary")
print = originalPrint
assert(table.concat(output, "\n"):find("Periods 2 | matched 1 (50.0%)", 1, true))
assert(ForeverCoachingDB.playerLogs == oldImports)
