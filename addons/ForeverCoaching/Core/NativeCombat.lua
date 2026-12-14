local FC = ForeverCoaching or {}
ForeverCoaching = FC
local recorderBuild = "1.2-dev-correlation.1"
local Engine = { keep = 40, observationLimit = 400, breakdownLimit = 200,
    pending = {}, claims = {}, archiveEvidence = {}, signals = {} }
FC.NativeCombat = Engine
local settlementSeconds, durationTolerance, pendingLimit = 20, 3, 16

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

local function sessions(trace, allowPartial)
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
            if not trace and not allowPartial then return nil, "unreadable ID" end
        elseif id > 0 then ids[id] = { duration = duration } end
        if notes then
            notes[#notes + 1] = {
                id = id, idState = idState or rowState, duration = duration, durationState = durationState,
            }
        end
    end
    return (complete or allowPartial) and ids or nil, complete and "readable" or "unreadable ID", notes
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

local function encounterBoundaries(record)
    local encounter = record.encounter
    if not encounter then return end
    if record.multipleEncounters then return "overlapping boss attempts" end
    if not encounter.finish then return "boss end unavailable" end
    if math.abs(record.start - encounter.start) > 3 or math.abs(record.finish - encounter.finish) > 3 then
        return "combat boundaries differ from boss boundaries"
    end
end

local function encounterWindow(record)
    if not record.encounter then return end
    local reason = encounterBoundaries(record)
    if reason then return reason end
    local duration = record.metrics.meterDuration and record.metrics.meterDuration.value
    if not duration or duration <= 0 then return "meter duration unavailable" end
    if math.abs(duration - (record.encounter.finish - record.encounter.start)) > durationTolerance then
        return "meter duration differs from boss duration"
    end
end

local function rejectEncounterMeter(record, reason)
    record.meterState = "encounter-window-unverified"
    record.meterReason = reason
    for key, sample in pairs(record.metrics) do
        if sample.source == "meter" and key ~= "meterDuration" then record.metrics[key] = field("unavailable") end
    end
    for key in pairs(record.breakdowns) do record.breakdowns[key] = field("unavailable") end
end

local function covers(record, key)
    local sample = record.metrics[key]
    return sample and sample.status == "recorded" and sample.value ~= nil
end

local function hasBreakdown(record)
    for _, sample in pairs(record.breakdowns) do
        if sample.value and #sample.value > 0 then return true end
    end
    return false
end

local function updateVisitRecord(record)
    local row = record.visitRow
    if not row then return end
    row.state = record.meterState
    row.damage = covers(record, "damage")
    row.healing = covers(record, "healing")
    row.abilities = hasBreakdown(record)
    if row.diagnostic then
        row.diagnostic.reason = record.meterReason
        row.diagnostic.meterID = record.meterID
        row.diagnostic.match = record.meterMatch
        row.diagnostic.meterDuration = record.metrics.meterDuration.value
    end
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
        local session, sessionState = probe(meterType and C_DamageMeter.GetCombatSessionFromID, "table", record.meterID, meterType)
        local sources, sourceState
        if session then
            sources, sourceState = safe(session.combatSources, "table")
            local duration, durationState = safe(session.durationSeconds, "number")
            if duration and (duration <= 0 or math.abs(duration - record.metrics.meterDuration.value) > 1) then
                sources, sourceState = nil, "from a different or unfinished meter window"
            elseif durationState == "restricted" then
                sources, sourceState = nil, "duration restricted"
            end
        end
        local readState = not session and ("session " .. sessionState)
            or not sources and ("sources " .. sourceState) or "local player row absent"
        for _, entry in ipairs(sources or {}) do
            local row, rowState = safe(entry, "table")
            if rowState == "restricted" then readState = "source row restricted" end
            local guid, guidState
            local localPlayer, localState
            if row then
                guid, guidState = safe(row.sourceGUID, "string")
                localPlayer, localState = safe(row.isLocalPlayer, "boolean")
                if guidState == "restricted" or localState == "restricted" then readState = "player identity restricted" end
            end
            local identified = localPlayer == true or (guid and guid == record.guid)
            if localPlayer == true and guid and record.guid and guid ~= record.guid then
                identified, readState = false, "local player identity conflicts with recorder"
            end
            if row and identified then
                merge(record.metrics, key, metric(row.totalAmount, "meter"))
                local total, totalState = safe(row.totalAmount, "number")
                readState = total and total < 0 and "total invalid" or ("total " .. totalState)
                local rate = key == "damage" and "dps" or key == "healing" and "hps"
                if rate then merge(record.metrics, rate, metric(row.amountPerSecond, "meter")) end
                if key ~= "deaths" then
                    merge(record.breakdowns, key, breakdown(record.meterID, meterType, guid or record.guid, self.breakdownLimit))
                end
                break
            end
        end
        if key == "damage" and record.visitRow and record.visitRow.diagnostic then
            local diagnostic = record.visitRow.diagnostic
            diagnostic.damageRead = covers(record, key) and "recorded" or readState
        end
    end
end

-- Keep readable archive metadata through rolling eviction. This does not read
-- player totals while combat is active.
function Engine:ObserveArchive(current, now, complete)
    self.archiveVersion = (self.archiveVersion or 0) + 1
    local earliest = self.active and self.active.fight.started or now
    for _, pending in ipairs(self.pending) do earliest = math.min(earliest, pending.record.start) end
    for id, row in pairs(current or {}) do
        local evidence = self.archiveEvidence[id]
        if not evidence then
            evidence = { first = now }
            self.archiveEvidence[id] = evidence
        end
        if row.duration ~= evidence.duration then
            evidence.duration, evidence.changed = row.duration, now
            evidence.changeVersion = self.archiveVersion
            evidence.completeSnapshot = complete
        end
        evidence.seen = now
    end
    for id, evidence in pairs(self.archiveEvidence) do
        if now - evidence.seen > settlementSeconds then self.archiveEvidence[id] = nil end
    end
    for id, signal in pairs(self.signals) do
        if signal.last < earliest - 1 and now - signal.last > settlementSeconds and not self.archiveEvidence[id] then
            self.signals[id] = nil
        end
    end
    for id, claimedAt in pairs(self.claims) do
        if now - claimedAt > settlementSeconds and not self.archiveEvidence[id] then self.claims[id] = nil end
    end
end

local function candidateFor(pending, id, evidence, signal)
    local record, duration = pending.record, evidence.duration
    local opening = pending.baseline[id]
    local eventRecent = signal and signal.first >= record.start - 1 and signal.first <= record.finish + settlementSeconds
    if signal and not eventRecent then return end
    local opened = eventRecent and pending.currentOpened and signal.first <= record.start + 2
    if opening and opening.duration and opening.duration > 0 then
        if not opened or duration == nil or duration <= opening.duration then return end
    elseif opening and not eventRecent then
        return
    elseif not opening and evidence.first < record.start - 1 then
        return
    end
    if not duration or duration <= 0 then return nil, "archive duration missing or zero" end
    if math.abs(duration - (record.finish - record.start)) > durationTolerance then
        return nil, "archive duration differs from combat duration"
    end
    if not evidence.changed or evidence.changed < record.finish - durationTolerance
        or evidence.changed > record.finish + settlementSeconds then return nil, "archive publication outside pull window" end
    if eventRecent then
        return opening and (opened and "opening-transition" or "active-archive-row") or "combat-session-event"
    end
    if pending.eventID or pending.rejectedOpeningEvent then
        return nil, "archive addition conflicts with recorded event ID"
    end
    if not evidence.completeSnapshot or pending.multipleMeterIDs
        or (pending.nextArchiveVersion and evidence.changeVersion >= pending.nextArchiveVersion) then
        return nil, "archive addition lacks independent event evidence", true
    end
    return "archive addition"
end

function Engine:Reconcile(updatedID)
    if #self.pending == 0 then return end
    local now = GetTime()
    local current, archiveState = sessions(false, true)
    self:ObserveArchive(current, now, archiveState == "readable")
    if self.active or safe(call(InCombatLockdown), "boolean") == true then return end

    local choices, owners, rejected = {}, {}, {}
    for _, pending in ipairs(self.pending) do
        local record = pending.record
        if not record.meterID then
            local candidates = {}
            choices[pending] = candidates
            local anchoredID = pending.eventID
            local anchor = anchoredID and self.archiveEvidence[anchoredID]
            local signal = anchoredID and self.signals[anchoredID]
            local anchored = anchor and signal and signal.first < record.finish
                and not self.claims[anchoredID] and not anchor.ambiguous
                and candidateFor(pending, anchoredID, anchor, signal)
            for id, evidence in pairs(self.archiveEvidence) do
                if not self.claims[id] and not evidence.ambiguous then
                    local event = self.signals[id]
                    local laterUpdate = anchored and id ~= anchoredID and pending.nextStart
                        and event and event.first >= pending.nextStart
                    local match, reason, possible
                    if self.retiredUntil and evidence.changed and evidence.changed <= self.retiredUntil then
                        reason = "archive publication overlaps a retired combat period"
                    elseif not laterUpdate then
                        match, reason, possible = candidateFor(pending, id, evidence, event)
                    end
                    if match or possible then owners[id] = (owners[id] or 0) + 1 end
                    if match or possible then
                        candidates[#candidates + 1] = { id = id, match = match, evidence = evidence }
                    end
                    if reason and (id == pending.eventID or not rejected[pending]) then
                        rejected[pending] = reason
                    end
                end
            end
        end
    end
    local remaining = {}
    for _, pending in ipairs(self.pending) do
        local record = pending.record
        local expired = pending.expired or now >= record.finish + settlementSeconds
        local diagnostic = record.visitRow and record.visitRow.diagnostic
        local boundary = encounterBoundaries(record)
        local candidates = choices[pending] or {}
        local candidate = candidates[1]
        local contested = #candidates > 1 or (candidate and owners[candidate.id] > 1)
        if contested then pending.sawCompetition = true end
        if expired and contested then
            for _, competing in ipairs(candidates) do competing.evidence.ambiguous = true end
        end
        if diagnostic then
            diagnostic.lastArchiveState = archiveState
            diagnostic.checks = (diagnostic.checks or 0) + 1
            local eventRow = pending.eventID and self.archiveEvidence[pending.eventID]
            diagnostic.eventArchiveDuration = eventRow and eventRow.duration
            diagnostic.eventListed = eventRow ~= nil and eventRow ~= false
            if diagnostic.eventListed and not diagnostic.eventFirstListedAfter then
                diagnostic.eventFirstListedAfter = eventRow.first - record.finish
            end
            diagnostic.candidateReject = rejected[pending]
            if contested then diagnostic.conflictingArchiveIDs = { candidate.id, candidates[2] and candidates[2].id } end
        end

        if boundary and (boundary ~= "boss end unavailable" or expired) then
            rejectEncounterMeter(record, boundary)
        elseif not boundary and candidate and candidate.match and not contested then
            record.meterID, record.meterMatch = candidate.id, candidate.match
            self.claims[candidate.id] = now
            record.metrics.meterDuration = metric(candidate.evidence.duration, "meter")
            if diagnostic then
                diagnostic.matchedAfter = now - record.finish
                diagnostic.archiveChangedAfter = candidate.evidence.changed - record.finish
            end
        elseif expired and not record.meterID then
            record.meterState = pending.sawCompetition and "ambiguous" or "session-unavailable"
            record.meterReason = pending.sawCompetition and "competing sessions or combat periods"
                or rejected[pending] or "no eligible archive session"
        end

        if record.meterID and not boundary then
            local evidence = self.archiveEvidence[record.meterID]
            local reason = encounterWindow(record)
            if reason then
                rejectEncounterMeter(record, reason)
                expired = true
            elseif evidence and evidence.duration ~= record.metrics.meterDuration.value then
                rejectEncounterMeter(record, "claimed archive duration changed")
                if not record.encounter then record.meterState = "session-unavailable" end
                expired = true
            elseif record.meterState ~= "encounter-window-unverified" then
                if expired or not pending.lastRead
                    or ((not updatedID or updatedID == record.meterID) and now - pending.lastRead >= 0.3) then
                    pending.lastRead = now
                    self:ReadMeter(record)
                end
                record.meterState, record.meterReason = "matched", nil
            end
        end
        updateVisitRecord(record)
        if not expired then
            remaining[#remaining + 1] = pending
        end
    end
    self.pending = remaining
end

local function noteMeterEvent(active, id, elapsed, owned)
    if not id or id <= 0 or id % 1 ~= 0 then return end
    local events = active.meterEvents or {}
    active.meterEvents = events
    for _, row in ipairs(events) do
        if row.id == id then
            row.last = elapsed
            row.count = row.count + 1
            row.owned = row.owned or owned or nil
            return
        end
    end
    if #events >= 6 then active.meterEventsTruncated = true; return end
    events[#events + 1] = { id = id, first = elapsed, last = elapsed, count = 1, owned = owned or nil }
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
    local baseline, baselineState
    if trace and not trace.started then
        trace.started = GetTime()
        trace.begin = snapshot("Pull start", true)
        baseline = trace.begin.ids
        baselineState = trace.begin.state
    else
        if trace and not trace.closed then trace.superseded = true end
        baseline, baselineState = sessions()
    end
    self:ObserveArchive(baseline, GetTime(), baselineState == "readable")
    local unresolved = false
    for _, pending in ipairs(self.pending) do
        if not pending.record.meterID then
            unresolved = true
            pending.nextStart = pending.nextStart or fight.started
            pending.nextArchiveVersion = pending.nextArchiveVersion or self.archiveVersion
            local diagnostic = pending.record.visitRow and pending.record.visitRow.diagnostic
            if diagnostic then diagnostic.nextPullAfter = pending.nextStart - pending.record.finish end
        end
    end
    local observed = instance()
    if observed.kind ~= "party" then self.visit = nil end
    if self.visit and self.visit.instanceID ~= observed.id then self.visit = nil end
    if self.encounter and self.encounter.instanceID and observed.id and self.encounter.instanceID ~= observed.id then
        self.encounter = nil
    end
    local class
    if UnitClass then
        local ok, _, token = pcall(UnitClass, "player")
        if ok then class = safe(token, "string") end
    end
    self.active = {
        fight = fight, baseline = baseline, baselineState = baselineState,
        priorPullUnresolved = unresolved,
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
        self.active.meterEvents = opening.meterEvents
        self.active.meterEventsTruncated = opening.meterEventsTruncated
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
    if kind == "party" then
        if not self.visit then
            db.nextVisitID = (db.nextVisitID or 0) + 1
            db.visits = db.visits or {}
            self.visit = { id = db.nextVisitID, instanceID = active.instance.id,
                name = active.instance.name, guid = active.guid, periods = {} }
            table.insert(db.visits, 1, self.visit)
            while #db.visits > 5 do table.remove(db.visits) end
        end
        local visit = self.visit
        record.visitRow = { encounter = record.encounter, diagnostic = {
            recordID = record.id, recordedAt = record.recordedAt, start = record.start, finish = record.finish,
            baseline = active.baselineState, events = active.meterEvents,
            eventsTruncated = active.meterEventsTruncated, currentOpened = active.currentOpened,
            priorPullUnresolved = active.priorPullUnresolved,
        } }
        visit.periods[#visit.periods + 1] = record.visitRow
        if #visit.periods > 500 then
            table.remove(visit.periods, 1)
            visit.truncated = true
        end
        updateVisitRecord(record)
    end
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
    if not active.baseline then
        record.meterReason = active.baselineInvalidation or ("pull-start archive " .. (active.baselineState or "unavailable"))
        updateVisitRecord(record)
        self:Reconcile()
        return
    end
    -- The meter can create the new ID before PLAYER_REGEN_DISABLED reaches us.
    -- A Current transition at the opening and one ID updated during the pull
    -- identify that session even when it already appeared in our baseline.
    local eventID = not active.multipleMeterIDs and active.updatedMeterID or nil
    record.meterEvent = active.multipleMeterIDs and "multiple IDs" or eventID
    local prior = eventID and active.baseline[eventID]
    if prior and prior.duration and prior.duration > 0 and (not active.currentOpened or active.foreignMeterUpdate) then
        eventID = nil
    end
    local pending = {
        record = record, baseline = active.baseline, eventID = eventID, currentOpened = active.currentOpened,
        multipleMeterIDs = active.multipleMeterIDs, rejectedOpeningEvent = record.meterEvent and not eventID
            and not active.multipleMeterIDs,
    }
    if record.visitRow then
        local diagnostic = record.visitRow.diagnostic
        diagnostic.eligibleEventID = eventID
        diagnostic.archiveDiffAllowed = not (pending.multipleMeterIDs or pending.eventID or pending.rejectedOpeningEvent)
        diagnostic.eventReject = active.multipleMeterIDs and "multiple distinct eligible IDs"
            or record.meterEvent and not eventID and "ID already finalized in opening archive" or nil
        diagnostic.openingEventDuration = prior and prior.duration
    end
    if #self.pending >= pendingLimit then
        local retired = table.remove(self.pending, 1).record
        if retired.meterState == "pending" then
            self.retiredUntil = math.max(self.retiredUntil or 0, retired.finish + settlementSeconds)
            retired.meterState, retired.meterReason = "session-unavailable", "pending combat queue limit reached"
            updateVisitRecord(retired)
        end
    end
    self.pending[#self.pending + 1] = pending
    self:Reconcile()
    if C_Timer and C_Timer.After then
        for _, delay in ipairs({ 0.3, 1, 3, 8, settlementSeconds }) do
            local final = delay == settlementSeconds
            C_Timer.After(delay, function()
                for _, queued in ipairs(self.pending) do
                    if queued == pending then
                        if final then queued.expired = true end
                        self:Reconcile()
                        break
                    end
                end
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
        local db = storage()
        for _, record in ipairs(db.records) do
            if record.meterState == "pending" then
                record.meterState = "session-unavailable"
                record.meterReason = "UI reloaded before the meter settled"
            end
            if record.meterID and record.encounter then
                local reason = encounterWindow(record)
                if reason then rejectEncounterMeter(record, reason) end
            end
        end
        for _, visit in ipairs(db.visits or {}) do
            for _, row in ipairs(visit.periods) do
                if row.state == "pending" then
                    row.state = "session-unavailable"
                    if row.diagnostic then row.diagnostic.reason = "UI reloaded before the meter settled" end
                end
            end
        end
    elseif event == "PLAYER_ENTERING_WORLD" or event == "DAMAGE_METER_RESET" then
        if event == "PLAYER_ENTERING_WORLD" then Engine.encounter = nil; Engine.visit = nil end
        if Engine.active then
            Engine.active.baseline = nil
            Engine.active.meterState = "baseline-invalidated"
            Engine.active.baselineInvalidation = event
        end
        for _, pending in ipairs(Engine.pending) do
            if not pending.record.meterID then
                pending.record.meterState = "baseline-invalidated"
                pending.record.meterReason = event
                updateVisitRecord(pending.record)
            end
        end
        Engine.pending = {}
        Engine.earlyOpening = nil
        Engine.archiveEvidence, Engine.signals = {}, {}
        Engine.retiredUntil, Engine.archiveCheckQueued = nil, nil
        if event == "DAMAGE_METER_RESET" then Engine.claims = {} end
    else
        local id = event == "DAMAGE_METER_COMBAT_SESSION_UPDATED" and safe(select(2, ...), "number")
        if id and (id < 0 or id % 1 ~= 0) then id = nil end
        local now = GetTime()
        if id and id > 0 then
            local signal = Engine.signals[id] or { first = now }
            signal.last = now
            Engine.signals[id] = signal
        end
        local active = Engine.active
        local alreadyOwned = id and Engine.claims[id]
        if id and not alreadyOwned then
            for _, pending in ipairs(Engine.pending) do
                if pending.eventID == id then alreadyOwned = true; break end
            end
        end
        if id and id > 0 then
            for _, pending in ipairs(Engine.pending) do
                local record = pending.record
                local diagnostic = record.visitRow and record.visitRow.diagnostic
                local ownerID = record.meterID or pending.eventID
                if diagnostic and (id == ownerID or not ownerID) then
                    diagnostic.afterCombat = diagnostic.afterCombat or {}
                    noteMeterEvent(diagnostic.afterCombat, id, GetTime() - record.finish, id ~= ownerID and alreadyOwned and true)
                end
            end
        end
        if active and active.baseline then
            noteMeterEvent(active, id, GetTime() - active.fight.started, alreadyOwned and true)
            if alreadyOwned then active.foreignMeterUpdate = true
            else trackOpening(active, event, id, GetTime() - active.fight.started) end
        elseif not active and not alreadyOwned and safe(call(InCombatLockdown), "boolean") == true then
            local opening = Engine.earlyOpening
            if not opening or now - opening.at > 1 then opening = { at = now }; Engine.earlyOpening = opening end
            noteMeterEvent(opening, id, now - opening.at, false)
            trackOpening(opening, event, id, now - opening.at)
        end
        if id ~= 0 and #Engine.pending > 0 then
            if not active and safe(call(InCombatLockdown), "boolean") ~= true then
                Engine:Reconcile(id)
            elseif id and not Engine.archiveCheckQueued and C_Timer and C_Timer.After then
                local marker = {}
                Engine.archiveCheckQueued = marker
                C_Timer.After(0.3, function()
                    if Engine.archiveCheckQueued ~= marker then return end
                    Engine.archiveCheckQueued = nil
                    Engine:Reconcile()
                end)
            end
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
local function printSummary(filter)
    Engine:Reconcile()
    local db = storage()
    local guid = safe(call(UnitGUID, "player"), "string")
    if not guid then print("FC native summary: character identity unavailable."); return end
    local rows, title, truncated = {}, "recent character history", false
    if filter then
        local visit
        for _, candidate in ipairs(db.visits or {}) do
            if candidate.guid == guid and (filter == "" or tostring(candidate.id) == filter
                or (candidate.name or ""):lower():find(filter, 1, true)) then
                visit = candidate
                break
            end
        end
        if not visit then
            print("FC native summary [" .. recorderBuild .. "] | No matching dungeon visit in saved history.")
            return
        end
        rows, truncated = visit.periods, visit.truncated
        title = (visit.name or "Dungeon") .. " visit #" .. visit.id
    else
        for _, record in ipairs(db.records) do
            if record.guid == guid then
                rows[#rows + 1] = { state = record.meterState, encounter = record.encounter,
                    damage = covers(record, "damage"), healing = covers(record, "healing"), abilities = hasBreakdown(record) }
            end
        end
    end
    local matched, unavailable, ambiguous, pending, excluded = 0, 0, 0, 0, 0
    local kills, wipes, damage, healing, abilities = 0, 0, 0, 0, 0
    local encounters, reasons = {}, {}
    for _, row in ipairs(rows) do
        if row.state == "matched" then matched = matched + 1
        elseif row.state == "ambiguous" then ambiguous = ambiguous + 1
        elseif row.state == "pending" then pending = pending + 1
        elseif row.state == "encounter-window-unverified" then excluded = excluded + 1
        else unavailable = unavailable + 1 end
        if row.damage then damage = damage + 1 end
        if row.healing then healing = healing + 1 end
        if row.abilities then abilities = abilities + 1 end
        if filter and (row.state ~= "matched" or not row.damage) then
            local diagnostic = row.diagnostic
            local reason = diagnostic and (diagnostic.reason
                or row.state == "matched" and ("damage: " .. (diagnostic.damageRead or "unavailable")))
                or (row.state .. ": no saved reason")
            reasons[reason] = (reasons[reason] or 0) + 1
        end
        local encounter = row.encounter
        if encounter and encounter.key and not encounters[encounter.key] then
            encounters[encounter.key] = true
            if encounter.outcome == "success" then kills = kills + 1
            elseif encounter.outcome == "wipe" then wipes = wipes + 1 end
        end
    end
    local total = #rows
    local rate = total > 0 and string.format("%.1f%%", matched / total * 100) or "n/a"
    print("FC native summary [" .. recorderBuild .. "] | " .. title .. (truncated and " (latest 500 periods)" or ""))
    print(string.format("Periods %d | matched %d (%s) | unavailable %d | ambiguous %d | pending %d",
        total, matched, rate, unavailable, ambiguous, pending))
    print(string.format("Boss kills %d | wipes %d | boss windows excluded %d", kills, wipes, excluded))
    print(string.format("Records with damage %d | healing %d | ability breakdowns %d", damage, healing, abilities))
    local labels = {}
    for reason in pairs(reasons) do labels[#labels + 1] = reason end
    table.sort(labels)
    for _, reason in ipairs(labels) do print(string.format("  %d | %s", reasons[reason], reason)) end
end

local function commandText(command)
    if type(command) ~= "string" then return "" end
    return command:gsub("\194\160", " "):gsub("\226\128\175", " "):gsub("%s+", " "):lower():match("^%s*(.-)%s*$")
end

SLASH_FOREVERCOACHINGNATIVEBUILD1 = "/fcnativebuild"
SlashCmdList.FOREVERCOACHINGNATIVEBUILD = function()
    print("ForeverCoaching native recorder build " .. recorderBuild)
end

SLASH_FOREVERCOACHINGNATIVEDUNGEON1 = "/fcnativedungeon"
SlashCmdList.FOREVERCOACHINGNATIVEDUNGEON = function(command)
    printSummary(commandText(command))
end

SlashCmdList.FOREVERCOACHINGNATIVE = function(command)
    command = commandText(command)
    if command == "summary" then printSummary(); return end
    if command == "summary dungeon" then printSummary(""); return end
    local filter = command:match("^summary dungeon%s+(.+)$")
    if filter then printSummary(filter); return end
    if command ~= "" then
        print("FC native [" .. recorderBuild .. "] | Use /fcnative summary or /fcnativedungeon [name or visit ID].")
        return
    end
    print("ForeverCoaching native combat [" .. recorderBuild .. "] | session event: " .. tostring(registered.DAMAGE_METER_COMBAT_SESSION_UPDATED)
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
