local FC = ForeverCoaching or {}
ForeverCoaching = FC
local Engine = { keep = 40, observationLimit = 400, breakdownLimit = 200 }
FC.NativeCombat = Engine

local function safe(value, kind)
    if issecretvalue and issecretvalue(value) then return nil, "restricted" end
    if value == nil then return nil, "absent" end
    if type(value) ~= kind then return nil, "invalid" end
    if kind == "number" and (value ~= value or math.abs(value) == math.huge) then return nil, "invalid" end
    return value, "readable"
end

local function call(api, ...)
    if not api then return nil end
    local ok, value = pcall(api, ...)
    if ok then return value end
end

local function probe(api, kind, ...)
    if not api then return nil, "API absent" end
    local ok, value = pcall(api, ...)
    if not ok then return nil, "call failed" end
    return safe(value, kind)
end

local function storage()
    ForeverCoachingDB = ForeverCoachingDB or {}
    ForeverCoachingDB.nativeCombat = ForeverCoachingDB.nativeCombat or { schema = 1, nextID = 0, records = {} }
    return ForeverCoachingDB.nativeCombat
end

local function instance()
    local ok, name, kind, difficulty, _, _, _, _, id = pcall(GetInstanceInfo)
    if not ok then return {} end
    return { name = safe(name, "string"), kind = safe(kind, "string"),
        difficulty = safe(difficulty, "number"), id = safe(id, "number") }
end

local function sessions(trace)
    local rows, state = probe(C_DamageMeter and C_DamageMeter.GetAvailableCombatSessions, "table")
    if not rows then return nil, state end
    local ids, complete, notes = {}, true, trace and {}
    for _, value in ipairs(rows) do
        local row, rowState = safe(value, "table")
        local id, idState
        local duration, durationState
        if row then
            id, idState = safe(row.sessionID, "number")
            duration, durationState = safe(row.durationSeconds, "number")
            if id and (id < 0 or id % 1 ~= 0) then id, idState = nil, "invalid" end
            if duration and duration < 0 then duration, durationState = nil, "invalid" end
        end
        if not id then
            complete = false
            if not trace then return nil, "unreadable ID" end
        elseif id > 0 then ids[id] = { duration = duration } end
        if notes then
            notes[#notes + 1] = {
                id = id, idState = idState or rowState, duration = duration, durationState = durationState,
            }
        end
    end
    return complete and ids or nil, complete and "readable" or "unreadable ID", notes
end

local function describe(value, state)
    return value ~= nil and tostring(value) or state
end

local function inspectMeter(api, identifier, view)
    local enums = Enum and Enum.DamageMeterType
    if identifier == nil or not enums or enums.DamageDone == nil then return "unavailable" end
    local meter = C_DamageMeter
    local timer, timerState
    if view then
        timer, timerState = probe(meter and meter.GetSessionDurationSeconds, "number", identifier)
    end
    local clockText = view and (", clock " .. describe(timer, timerState)) or ""
    local session, state = probe(api, "table", identifier, enums.DamageDone)
    if not session then return state .. clockText end
    local duration, durationState = safe(session.durationSeconds, "number")
    local sources, sourceState = safe(session.combatSources, "table")
    local player = "absent"
    local guid = safe(call(UnitGUID, "player"), "string")
    for _, entry in ipairs(sources or {}) do
        local row, rowState = safe(entry, "table")
        if row then
            local localPlayer, localState = safe(row.isLocalPlayer, "boolean")
            local sourceGUID, guidState = safe(row.sourceGUID, "string")
            if localPlayer == true or (sourceGUID and sourceGUID == guid) then
                local total, totalState = safe(row.totalAmount, "number")
                local rate, rateState = safe(row.amountPerSecond, "number")
                local personalView = view == "current" or view == "expired"
                player = personalView and ("damage " .. describe(total, totalState) .. ", DPS " .. describe(rate, rateState))
                    or ("total " .. totalState .. ", rate " .. rateState)
                if personalView and safe(call(InCombatLockdown), "boolean") == false then
                    local identity = sourceGUID or guid
                    if identity then
                        local source, breakdownState = probe(meter and meter.GetCombatSessionSourceFromType,
                            "table", identifier, enums.DamageDone, identity)
                        local spells
                        if source then spells, breakdownState = safe(source.combatSpells, "table") end
                        local readableSpells = 0
                        for _, entry in ipairs(spells or {}) do
                            local spell = safe(entry, "table")
                            if spell and safe(spell.spellID, "number") and safe(spell.totalAmount, "number") then
                                readableSpells = readableSpells + 1
                            end
                        end
                        player = player .. ", spells " .. (spells and (readableSpells .. "/" .. #spells) or breakdownState)
                    end
                end
                break
            elseif localState == "restricted" or guidState == "restricted" then
                player = "identity restricted"
            end
        elseif rowState == "restricted" then
            player = "row restricted"
        end
    end
    return "duration " .. describe(duration, durationState) .. clockText .. ", sources " .. describe(sources and #sources, sourceState)
        .. ", player " .. player
end

local function snapshot(label, includeTyped)
    local ids, state, rows = sessions(true)
    local sample = { label = label, ids = ids, state = state, rows = rows }
    if includeTyped then
        local types = Enum and Enum.DamageMeterSessionType or {}
        local api = C_DamageMeter and C_DamageMeter.GetCombatSessionFromType
        sample.current = inspectMeter(api, types.Current, "current")
        sample.expired = inspectMeter(api, types.Expired, "expired")
        sample.overall = inspectMeter(api, types.Overall, "overall")
    end
    return sample
end

local function markMeterEvent(trace, event, metricType, sessionID)
    if not trace or trace.superseded or trace.closed then return end
    local elapsed = GetTime() - (trace.started or trace.armed)
    local phase = not trace.started and "before" or (trace.finished and "after" or "during")
    local metric, metricState = safe(metricType, "number")
    local id, idState = safe(sessionID, "number")
    local name = event == "DAMAGE_METER_COMBAT_SESSION_UPDATED" and "SESSION"
        or event == "DAMAGE_METER_CURRENT_SESSION_UPDATED" and "CURRENT" or "RESET"
    local key = phase .. " " .. name .. " id=" .. describe(id, idState)
    local row = trace.eventIndex[key]
    if not row then
        if #trace.events >= 15 then trace.omitted = trace.omitted + 1; return end
        row = { label = key, id = id, phase = phase, first = elapsed, count = 0, metric = describe(metric, metricState) }
        trace.events[#trace.events + 1] = row
        trace.eventIndex[key] = row
    elseif row.metric ~= describe(metric, metricState) then
        row.metric = "multiple"
    end
    row.last = elapsed
    row.count = row.count + 1
    if phase == "during" and not trace.during and (id and id > 0 or name == "CURRENT") then
        trace.during = snapshot(string.format("During combat (+%.1fs)", elapsed), true)
    end
end

local function field(status, value, source)
    return { status = status, value = value, source = source }
end

local function amount(value)
    value = safe(value, "number")
    if value and value >= 0 then return value end
end

local function metric(value, source)
    value = amount(value)
    return field(value ~= nil and "recorded" or "unavailable", value, source)
end

local meterTypes = {
    damage = "DamageDone", healing = "HealingDone", damageTaken = "DamageTaken",
    interrupts = "Interrupts", dispels = "Dispels", deaths = "Deaths",
}

local function encounterWindow(record)
    local encounter = record.encounter
    if not encounter then return end
    if record.multipleEncounters then return "overlapping boss attempts" end
    if not encounter.finish then return "boss end unavailable" end
    if math.abs(record.start - encounter.start) > 3 or math.abs(record.finish - encounter.finish) > 3 then
        return "combat boundaries differ from boss boundaries"
    end
    local duration = record.metrics.meterDuration.value
    if not duration then return "meter duration unavailable" end
    if math.abs(duration - (encounter.finish - encounter.start)) > 3 then return "meter duration differs from boss duration" end
end

local function rejectEncounterMeter(record, reason)
    record.meterState = "encounter-window-unverified"
    record.meterReason = reason
    for key, sample in pairs(record.metrics) do
        if sample.source == "meter" and key ~= "meterDuration" then record.metrics[key] = field("unavailable") end
    end
    for key in pairs(record.breakdowns) do record.breakdowns[key] = field("unavailable") end
end

local function breakdown(id, meterType, guid, limit)
    if not guid then return field("unavailable") end
    local source = safe(call(C_DamageMeter.GetCombatSessionSourceFromID, id, meterType, guid), "table")
    local spells = source and safe(source.combatSpells, "table")
    if not spells then return field("unavailable") end
    local entries, incomplete = {}, false
    for index, spell in ipairs(spells) do
        if index > limit then incomplete = true; break end
        spell = safe(spell, "table")
        local spellID = spell and safe(spell.spellID, "number")
        local total = spell and amount(spell.totalAmount)
        if spellID and total ~= nil then
            entries[#entries + 1] = { spellID = spellID, amount = total }
        else
            incomplete = true
        end
    end
    return field(incomplete and "partial" or "recorded", entries, "meter")
end

local function merge(fields, key, sample)
    local previous = fields[key]
    if sample.status == "recorded" or previous.status == "unavailable" then
        fields[key] = sample
    elseif sample.status == "partial" and previous.status == "partial" and #sample.value > #previous.value then
        fields[key] = sample
    end
end

function Engine:ReadMeter(record)
    local enums = Enum and Enum.DamageMeterType
    if not (C_DamageMeter and enums) then return end
    for key, enumKey in pairs(meterTypes) do
        local meterType = enums[enumKey]
        local session = meterType and safe(call(C_DamageMeter.GetCombatSessionFromID, record.meterID, meterType), "table")
        local sources = session and safe(session.combatSources, "table")
        for _, row in ipairs(sources or {}) do
            row = safe(row, "table")
            local guid = row and safe(row.sourceGUID, "string")
            if row and (safe(row.isLocalPlayer, "boolean") == true or (guid and guid == record.guid)) then
                merge(record.metrics, key, metric(row.totalAmount, "meter"))
                merge(record.metrics, "meterDuration", metric(session.durationSeconds, "meter"))
                local rate = key == "damage" and "dps" or key == "healing" and "hps"
                if rate then merge(record.metrics, rate, metric(row.amountPerSecond, "meter")) end
                if key ~= "deaths" then
                    merge(record.breakdowns, key, breakdown(record.meterID, meterType, guid, self.breakdownLimit))
                end
                break
            end
        end
    end
end

function Engine:Reconcile(final)
    local pending = self.pending
    if not pending or self.active or safe(call(InCombatLockdown), "boolean") == true then return end
    local record = pending.record
    if not record.meterID then
        local current = sessions() or {}
        local eventID = pending.eventID
        local eventRow = eventID and current[eventID]
        local candidate = eventID ~= self.lastMeterID and eventRow and (not pending.baseline[eventID] or pending.currentOpened
            or (eventRow.duration and eventRow.duration > 0)) and eventID
        if not candidate and not pending.eventID and pending.allowArchiveDiff then
            for id in pairs(current) do
                if id ~= self.lastMeterID and not pending.baseline[id] then
                    if candidate then
                        record.meterState = "ambiguous"
                        record.meterReason = "multiple additions to the archive"
                        self.pending = nil
                        return
                    end
                    candidate = id
                end
            end
        end
        record.meterID = candidate
        if candidate then
            self.lastMeterID = candidate
            if pending.baseline[candidate] then
                record.meterMatch = pending.currentOpened and "opening-transition" or "active-archive-row"
            elseif candidate == eventID then record.meterMatch = "combat-session-event" end
            merge(record.metrics, "meterDuration", metric(current[candidate].duration, "meter"))
        end
    end
    if record.meterID then
        local observedDeaths = record.metrics.deaths
        self:ReadMeter(record)
        local reason = encounterWindow(record)
        if reason then
            rejectEncounterMeter(record, reason)
            if observedDeaths.source == "unit-events" then record.metrics.deaths = observedDeaths end
        else
            record.meterState = "matched"
            record.meterReason = nil
        end
    elseif final then
        record.meterState = "session-unavailable"
        record.meterReason = pending.eventID and "updated ID absent from archive"
            or pending.allowArchiveDiff and "no eligible archive addition"
            or "archive difference alone unsafe after consecutive or mixed updates"
    end
    if final then self.pending = nil end
end

local function trackOpening(active, event, id, elapsed)
    if event == "DAMAGE_METER_CURRENT_SESSION_UPDATED" and elapsed <= 2 then
        local types = Enum and Enum.DamageMeterSessionType
        local duration = types and types.Current and safe(call(
            C_DamageMeter and C_DamageMeter.GetSessionDurationSeconds, types.Current), "number")
        if duration and duration >= 0 and duration <= 2 then active.currentOpened = true end
    elseif event == "DAMAGE_METER_COMBAT_SESSION_UPDATED" and id and id > 0 and id % 1 == 0 then
        if active.updatedMeterID and active.updatedMeterID ~= id then active.multipleMeterIDs = true end
        active.updatedMeterID = id
    end
end

function Engine:Begin(fight)
    if not self.active then self:Reconcile() end
    local trace = self.meterTrace
    local baseline
    if trace and not trace.started then
        trace.started = GetTime()
        trace.begin = snapshot("Pull start", true)
        baseline = trace.begin.ids
    else
        if trace and not trace.closed then trace.superseded = true end
        baseline = sessions()
    end
    local previous = self.pending and self.pending.record
    local unresolved = previous and not previous.meterID
    if unresolved then
        previous.meterState = "ambiguous"
        previous.meterReason = "next pull started before the meter settled"
    end
    self.pending = nil
    local observed = instance()
    if self.encounter and self.encounter.instanceID and observed.id and self.encounter.instanceID ~= observed.id then
        self.encounter = nil
    end
    local class
    if UnitClass then
        local ok, _, token = pcall(UnitClass, "player")
        if ok then class = safe(token, "string") end
    end
    self.active = {
        fight = fight, baseline = baseline,
        allowArchiveDiff = not unresolved,
        meterState = baseline and "pending" or "baseline-unavailable",
        instance = observed, guid = safe(call(UnitGUID, "player"), "string"),
        encounter = self.encounter, class = fight.class or class,
    }
    local opening = self.earlyOpening
    self.earlyOpening = nil
    if opening and GetTime() - opening.at <= 1 then
        self.active.currentOpened = opening.currentOpened
        self.active.updatedMeterID = opening.updatedMeterID
        self.active.multipleMeterIDs = opening.multipleMeterIDs
    end
    if trace and not trace.superseded and not trace.closed then trace.baselineState = self.active.meterState end
end

local function observations(fight, limit)
    local casts, resources, cooldowns = {}, {}, {}
    local deaths, truncated = 0, fight.truncated
    for _, event in ipairs(fight.events) do
        if event.unit == "player" and not event.recordedBeforeCombat then
            local list, entry
            if event.kind == "death" then
                deaths = deaths + 1
            elseif event.kind == "cast_succeeded" and event.spellID then
                list, entry = casts, { time = event.time, spellID = event.spellID }
            elseif event.kind == "resource" and event.power then
                list, entry = resources, { time = event.time, power = event.power, maximum = event.maxPower, powerType = event.powerType }
            elseif event.kind == "ability_state" and event.spellID and event.cooldownDuration then
                list, entry = cooldowns, { time = event.time, spellID = event.spellID, start = event.cooldownStart, duration = event.cooldownDuration }
            end
            if list then
                if #list < limit then list[#list + 1] = entry else truncated = true end
            end
        end
    end
    local function observed(rows)
        if #rows == 0 then return field("unavailable") end
        return field("partial", rows, "unit-events")
    end
    return {
        casts = observed(casts), resources = observed(resources), cooldowns = observed(cooldowns),
        truncated = truncated or nil,
    }, deaths
end

function Engine:Finish(fight)
    local active = self.active
    if not active or active.fight ~= fight then return end
    self.active = nil
    local db = storage()
    db.nextID = db.nextID + 1
    local samples, deaths = observations(fight, self.observationLimit)
    local kind = active.instance.kind
    local record = {
        id = db.nextID, character = fight.character, guid = active.guid, player = fight.player,
        class = active.class, specTree = fight.specTree, role = fight.specRole,
        spec = fight.build and fight.build.spec, specSource = fight.build and fight.build.identitySource,
        instance = active.instance, encounter = active.encounter, meterState = active.meterState,
        multipleEncounters = active.multipleEncounters,
        scope = kind == "raid" and (active.encounter and "raid-boss" or "raid-pull")
            or kind == "party" and (active.encounter and "dungeon-boss" or "dungeon-pull")
            or kind == "none" and "world-pull" or "other-pull",
        start = fight.started, finish = fight.ended, recordedAt = safe(call(GetServerTime or time), "number"),
        observations = samples, metrics = {}, breakdowns = {},
    }
    for key in pairs(meterTypes) do
        record.metrics[key] = field("unavailable")
        if key ~= "deaths" then record.breakdowns[key] = field("unavailable") end
    end
    for _, key in ipairs({ "dps", "hps", "meterDuration" }) do record.metrics[key] = field("unavailable") end
    record.metrics.duration = metric(fight.duration, "unit-events")
    if deaths > 0 then record.metrics.deaths = field("partial", deaths, "unit-events") end
    table.insert(db.records, 1, record)
    while #db.records > self.keep do table.remove(db.records) end
    local trace = self.meterTrace
    if trace and trace.started and not trace.finished and not trace.superseded then
        trace.finished = GetTime()
        trace.record = record
        trace.after = snapshot("Combat end", true)
        if C_Timer and C_Timer.After then
            C_Timer.After(1, function()
                if self.meterTrace ~= trace or trace.superseded then return end
                trace.transition = snapshot("1s after", true)
            end)
            C_Timer.After(12, function()
                if self.meterTrace ~= trace or trace.superseded then return end
                trace.late = snapshot("12s after", true)
                trace.closed = true
            end)
        end
    end
    if not active.baseline then return end
    -- The meter can create the new ID before PLAYER_REGEN_DISABLED reaches us.
    -- A Current transition at the opening and one ID updated during the pull
    -- identify that session even when it already appeared in our baseline.
    local eventID = not active.multipleMeterIDs and active.updatedMeterID or nil
    record.meterEvent = active.multipleMeterIDs and "multiple IDs" or eventID
    local prior = eventID and active.baseline[eventID]
    if prior and not active.currentOpened and prior.duration and prior.duration > 0 then eventID = nil end
    local pending = {
        record = record, baseline = active.baseline, eventID = eventID, currentOpened = active.currentOpened,
        allowArchiveDiff = active.allowArchiveDiff and not active.multipleMeterIDs,
    }
    self.pending = pending
    self:Reconcile()
    if C_Timer and C_Timer.After then
        for _, delay in ipairs({ 0.3, 1, 3, 8 }) do
            local final = delay == 8
            C_Timer.After(delay, function()
                if self.pending == pending then self:Reconcile(final) end
            end)
        end
    end
end

function Engine:EncounterStart(id, name, difficulty, size)
    id = safe(id, "number")
    if not id then return end
    local db = storage()
    db.nextEncounterID = (db.nextEncounterID or 0) + 1
    self.encounter = {
        key = db.nextEncounterID, id = id, name = safe(name, "string"),
        difficulty = safe(difficulty, "number"), size = safe(size, "number"),
        instanceID = instance().id, start = GetTime(), outcome = "unknown",
    }
    if self.active then
        if self.active.encounter then self.active.multipleEncounters = true end
        self.active.encounter = self.active.encounter or self.encounter
    end
end

function Engine:EncounterEnd(id, _, _, _, success)
    local encounter = self.encounter
    if not encounter or encounter.id ~= safe(id, "number") then return end
    success = safe(success, "number")
    encounter.outcome = success == 1 and "success" or success == 0 and "wipe" or "unknown"
    encounter.finish = GetTime()
    self.encounter = nil
end

function Engine:GetLatest()
    local guid = safe(call(UnitGUID, "player"), "string")
    if not guid then return nil end
    for _, record in ipairs(storage().records) do
        if record.guid == guid then return record end
    end
end

local events, registered = CreateFrame("Frame"), {}
for _, event in ipairs({
    "ENCOUNTER_START", "ENCOUNTER_END", "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "DAMAGE_METER_RESET",
    "DAMAGE_METER_COMBAT_SESSION_UPDATED", "DAMAGE_METER_CURRENT_SESSION_UPDATED",
}) do
    registered[event] = pcall(events.RegisterEvent, events, event)
end
events:SetScript("OnEvent", function(_, event, ...)
    if event:sub(1, 13) == "DAMAGE_METER_" then markMeterEvent(Engine.meterTrace, event, ...) end
    if event == "ENCOUNTER_START" then
        Engine:EncounterStart(...)
    elseif event == "ENCOUNTER_END" then
        Engine:EncounterEnd(...)
        Engine:Reconcile()
    elseif event == "PLAYER_LOGIN" then
        for _, record in ipairs(storage().records) do
            if record.meterID and record.encounter then
                local reason = encounterWindow(record)
                if reason then rejectEncounterMeter(record, reason) end
            end
        end
    elseif event == "PLAYER_ENTERING_WORLD" or event == "DAMAGE_METER_RESET" then
        if event == "PLAYER_ENTERING_WORLD" then Engine.encounter = nil end
        if Engine.active then
            Engine.active.baseline = nil
            Engine.active.meterState = "baseline-invalidated"
        end
        if Engine.pending and not Engine.pending.record.meterID then
            Engine.pending.record.meterState = "baseline-invalidated"
        end
        Engine.pending = nil
        Engine.earlyOpening = nil
        if event == "DAMAGE_METER_RESET" then Engine.lastMeterID = nil end
    else
        local id = safe(select(2, ...), "number")
        local active = Engine.active
        if active and active.baseline then
            trackOpening(active, event, id, GetTime() - active.fight.started)
        elseif not active and safe(call(InCombatLockdown), "boolean") == true then
            local now = GetTime()
            local opening = Engine.earlyOpening
            if not opening or now - opening.at > 1 then opening = { at = now }; Engine.earlyOpening = opening end
            trackOpening(opening, event, id, now - opening.at)
        end
        local pending = Engine.pending
        local matchedID = pending and pending.record.meterID
        if pending and ((event == "DAMAGE_METER_COMBAT_SESSION_UPDATED" and id ~= 0 and (not matchedID or id == matchedID))
            or (event == "DAMAGE_METER_CURRENT_SESSION_UPDATED" and not matchedID)) then
            Engine:Reconcile()
        end
    end
end)

local function formatArchive(sample)
    local summary = {}
    for index, row in ipairs(sample.rows or {}) do
        if index > 16 then summary[#summary + 1] = "+" .. (#sample.rows - 16) .. " rows"; break end
        summary[#summary + 1] = describe(row.id, row.idState)
            .. "/" .. (row.duration ~= nil and string.format("%.1fs", row.duration) or (row.durationState or "unknown"))
    end
    return sample.label .. " archive [" .. sample.state .. "]: "
        .. (#summary > 0 and table.concat(summary, ", ") or (sample.rows and "empty" or "no rows"))
end

SLASH_FOREVERCOACHINGMETERDEBUG1 = "/fcmeterdebug"
SlashCmdList.FOREVERCOACHINGMETERDEBUG = function(command)
    command = (command or ""):lower():match("^%s*(.-)%s*$")
    if command == "start" then
        if Engine.active or safe(call(InCombatLockdown), "boolean") == true then
            print("FC meter: Start the trace out of combat.")
            return
        end
        Engine.meterTrace = { armed = GetTime(), before = snapshot("Before pull", true), events = {}, eventIndex = {}, omitted = 0 }
        print("FC meter: Trace armed for one pull. Fight one mob, wait 12 seconds, then run /fcmeterdebug.")
        return
    end
    local trace = Engine.meterTrace
    if not trace then print("FC meter: Run /fcmeterdebug start before the test pull."); return end
    local record = trace.record
    local latest = trace.late or (not trace.superseded and trace.finished and snapshot("Now", true)) or trace.after
    print("FC meter | " .. (record and (record.scope .. " #" .. record.id .. " | " .. record.meterState)
        or "waiting for combat end") .. (trace.superseded and " | next pull started" or ""))
    for _, sample in ipairs({ trace.before, trace.begin, trace.after }) do print(formatArchive(sample)) end
    if latest and latest ~= trace.after then print(formatArchive(latest)) end
    local lastTyped
    for _, key in ipairs({ "before", "begin", "during", "after", "transition", "late" }) do
        local sample = trace[key]
        if sample then
            print(sample.label .. " | Current: " .. sample.current .. " | Expired: " .. sample.expired)
            lastTyped = sample
        end
    end
    local reference = latest or lastTyped
    if reference and reference ~= lastTyped then
        print(reference.label .. " | Current: " .. reference.current .. " | Expired: " .. reference.expired)
    end
    if reference then print("Overall status only | " .. reference.overall) end
    local candidates = {}
    for _, entry in ipairs(trace.events) do
        print(string.format("%s type=%s x%d [%.1f..%.1fs]", entry.label, entry.metric, entry.count, entry.first, entry.last))
        if entry.id and entry.id > 0 and entry.phase ~= "before" then candidates[entry.id] = true end
    end
    if #trace.events == 0 then print("FC meter events: none observed.") end
    if trace.omitted > 0 then print("FC meter events omitted: " .. trace.omitted) end
    for _, sample in ipairs({ trace.after, latest }) do
        for _, row in ipairs(sample.rows or {}) do if row.id and row.id > 0 then candidates[row.id] = true end end
    end
    local ids, existing = {}, {}
    for id in pairs(candidates) do
        if trace.begin and trace.begin.ids and trace.begin.ids[id] and (not record or record.meterID ~= id) then
            existing[#existing + 1] = id
        else
            ids[#ids + 1] = id
        end
    end
    table.sort(ids)
    if #existing > 0 then
        table.sort(existing)
        print("Rejected (already in pull-start list): " .. table.concat(existing, ", "))
    end
    for _, id in ipairs(ids) do
        local reason
        if record and record.meterID == id then
            reason = record.meterReason or (record.meterMatch == "opening-transition"
                and "accepted: Current opened with this ID" or "accepted: " .. (record.meterMatch or "archive addition"))
        elseif trace.baselineState ~= "pending" then reason = "rejected: " .. (trace.baselineState or "no pull-start baseline")
        elseif record and record.meterState == "ambiguous" then reason = "rejected: ambiguous"
        elseif latest and latest.ids and latest.ids[id] then reason = "listed after pull; unmatched"
        else reason = "rejected: no readable post-pull archive entry" end
        local api = C_DamageMeter and C_DamageMeter.GetCombatSessionFromID
        print("ID " .. id .. " " .. reason .. " | archived: " .. inspectMeter(api, id))
    end
    if latest and #ids == 0 and #existing == 0 then print("FC meter candidates: no positive session IDs observed. ID 0 is overall.") end
end

SLASH_FOREVERCOACHINGNATIVE1 = "/fcnative"
SlashCmdList.FOREVERCOACHINGNATIVE = function()
    print("ForeverCoaching native combat | session event: " .. tostring(registered.DAMAGE_METER_COMBAT_SESSION_UPDATED)
        .. " | archive API: " .. tostring(C_DamageMeter and C_DamageMeter.GetAvailableCombatSessions ~= nil or false))
    local record = Engine:GetLatest()
    if not record then print("No native combat record for this character."); return end
    print(string.format("Record %d | %s | %s | encounter: %s | meter: %s (%s)",
        record.id, record.scope, record.instance.name or "unknown location",
        record.encounter and ((record.encounter.name or tostring(record.encounter.id)) .. " / " .. record.encounter.outcome) or "none",
        record.meterState, tostring(record.meterID or "none")))
    if record.meterReason then print("Meter correlation: " .. record.meterReason) end
    if record.meterEvent then print("Meter event evidence: " .. record.meterEvent) end
    if record.encounter and record.encounter.finish then
        print(string.format("Boss window %.1fs | combat started %.1fs and ended %.1fs relative to boss boundaries",
            record.encounter.finish - record.encounter.start, record.start - record.encounter.start,
            record.finish - record.encounter.finish))
    end
    for _, key in ipairs({ "duration", "meterDuration", "damage", "dps", "healing", "hps", "damageTaken", "interrupts", "dispels", "deaths" }) do
        local sample = record.metrics[key]
        print(key .. " | " .. sample.status .. (sample.value ~= nil and (" | " .. tostring(sample.value)) or ""))
    end
    for _, key in ipairs({ "casts", "resources", "cooldowns" }) do
        local sample = record.observations[key]
        print(key .. " | " .. sample.status .. (sample.value and (" | " .. #sample.value) or ""))
    end
    for _, key in ipairs({ "damage", "healing", "damageTaken", "interrupts", "dispels" }) do
        local sample = record.breakdowns[key]
        print(key .. " abilities | " .. sample.status .. (sample.value and (" | " .. #sample.value) or ""))
    end
end
