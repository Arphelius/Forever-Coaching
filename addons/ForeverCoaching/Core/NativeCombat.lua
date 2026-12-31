local FC = ForeverCoaching or {}
ForeverCoaching = FC
local recorderBuild = "1.2-dev-coach.6"
local Engine = { keep = 40, observationLimit = 400, breakdownLimit = 200,
    sessionLimit = 80, encounterLimit = 160, archiveEvidence = {}, signals = {} }
FC.NativeCombat = Engine
local settlementSeconds, linkLimit, captureBatch = 20, 32, 6
local retryDelays = {1, 2, 5, 12}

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
    local db = ForeverCoachingDB.nativeCombat or { nextID = 0, records = {} }
    ForeverCoachingDB.nativeCombat = db
    if db.schema ~= 2 then
        db.sessions, db.encounters = db.sessions or {}, db.encounters or {}
        local known = {}
        local function retain(encounter, guid, visitID, location)
            if not encounter or not encounter.key or known[encounter.key] or #db.encounters >= Engine.encounterLimit then return end
            known[encounter.key] = true
            local copy = { guid=guid, visitID=visitID, instance=location, legacy=true }
            for key, value in pairs(encounter) do copy[key] = value end
            db.encounters[#db.encounters + 1] = copy
            db.nextEncounterID = math.max(db.nextEncounterID or 0, encounter.key)
        end
        for _, visit in ipairs(db.visits or {}) do
            for index = #visit.periods, 1, -1 do
                retain(visit.periods[index].encounter, visit.guid, visit.id, {id=visit.instanceID,name=visit.name,kind="party"})
            end
        end
        for _, record in ipairs(db.records) do retain(record.encounter, record.guid, nil, record.instance) end
        db.schema = 2
    end
    return db
end

local function health()
    local db=storage()
    db.health=db.health or {}
    return db.health
end

function Engine:Fault(stage,err)
    local h=health()
    h.failures=(h.failures or 0)+1
    h.lastFailure=stage
    h.failedAt=safe(call(GetServerTime or time),"number")
    h.detail=(safe(err,"string") or "unavailable"):sub(1,180)
    if self.lastWarning~=stage then
        self.lastWarning=stage
        print("ForeverCoaching recording warning: "..stage..". Check /fcnative health.")
    end
end

local function playerGUID()
    local guid=safe(call(UnitGUID,"player"),"string")
    if guid then Engine.playerGUID=guid end
    return guid or Engine.playerGUID
end

local function instance()
    local ok, name, kind, difficulty, _, _, _, _, id = pcall(GetInstanceInfo)
    if not ok then name,kind,difficulty,id=nil,nil,nil,nil end
    kind=safe(kind,"string")
    if not kind or kind=="none" then
        local read,inside,zone=pcall(IsInInstance)
        if read and safe(inside,"boolean") then kind=safe(zone,"string") or kind end
    end
    return { name = safe(name, "string"), kind = safe(kind, "string"),
        difficulty = safe(difficulty, "number"), id = safe(id, "number") }
end

local function sessions(trace, allowPartial)
    local rows, state = probe(C_DamageMeter and C_DamageMeter.GetAvailableCombatSessions, "table")
    if not rows then return nil, state end
    local ids, complete, notes, head = {}, true, trace and {}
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
        elseif id > 0 then
            ids[id] = { duration = duration }
            head = id
        end
        if notes then
            notes[#notes + 1] = {
                id = id, idState = idState or rowState, duration = duration, durationState = durationState,
            }
        end
    end
    return (complete or allowPartial) and ids or nil, complete and "readable" or "unreadable ID", notes, complete and head or nil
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

local function merge(fields, key, sample, duration, archive)
    local previous = fields[key]
    if sample.value ~= nil then sample.meterDuration = duration end
    -- A finalized clock can shrink. Accept a shorter readable sample only
    -- when the independent archive agrees. Never relabel an older amount.
    if previous.meterDuration then
        if not sample.meterDuration then return end
        if duration < previous.meterDuration and duration ~= archive then return end
        if previous.meterDuration == archive and duration ~= archive then return end
        sample.previousDuration = duration ~= previous.meterDuration and previous.meterDuration or previous.previousDuration
    end
    if sample.status == "recorded" or previous.status == "unavailable" then
        fields[key] = sample
    elseif sample.status == "partial" and previous.status == "partial" then
        fields[key] = sample
    end
end

function Engine:ReadMeter(record)
    local enums = Enum and Enum.DamageMeterType
    if not (C_DamageMeter and enums) then return end
    local duration = record.metrics.meterDuration.value
    record.readDiagnostics = record.readDiagnostics or {}
    for key, enumKey in pairs(meterTypes) do
        local meterType = enums[enumKey]
        local session, sessionState = probe(meterType and C_DamageMeter.GetCombatSessionFromID, "table", record.meterID, meterType)
        local sources, sourceState, sourceDuration
        local durationState
        if session then
            sources, sourceState = safe(session.combatSources, "table")
            sourceDuration, durationState = safe(session.durationSeconds, "number")
            if sourceDuration and sourceDuration <= 0 then
                sources, sourceState = nil, "duration not positive"
            elseif durationState == "restricted" then
                sources, sourceState = nil, "duration restricted"
            end
        end
        local readState = not session and ("session " .. sessionState)
            or not sources and ("sources " .. sourceState) or "local player row absent"
        local rows, identityRestricted = 0, false
        for _, entry in ipairs(sources or {}) do
            rows = rows + 1
            local row, rowState = safe(entry, "table")
            if rowState == "restricted" then identityRestricted = true end
            local guid, guidState
            local localPlayer, localState
            if row then
                guid, guidState = safe(row.sourceGUID, "string")
                localPlayer, localState = safe(row.isLocalPlayer, "boolean")
                if guidState == "restricted" or localState == "restricted" then identityRestricted = true end
            end
            local identified = localPlayer == true or (guid and guid == record.guid)
            if localPlayer == true and guid and record.guid and guid ~= record.guid then
                identified, readState = false, "local player identity conflicts with recorder"
            end
            if row and identified then
                local sampledDuration = sourceDuration -- Archive time is a different clock.
                merge(record.metrics, key, metric(row.totalAmount, "meter"), sampledDuration, duration)
                local total, totalState = safe(row.totalAmount, "number")
                readState = total and total < 0 and "total invalid" or ("total " .. totalState)
                local rate = key == "damage" and "dps" or key == "healing" and "hps"
                if rate then merge(record.metrics, rate, metric(row.amountPerSecond, "meter"), sampledDuration, duration) end
                if key ~= "deaths" then
                    merge(record.breakdowns, key, breakdown(record.meterID, meterType, guid or record.guid, self.breakdownLimit), sampledDuration, duration)
                end
                break
            end
        end
        if readState == "local player row absent" and identityRestricted then readState = "player identity restricted" end
        record.readDiagnostics[key] = {state=readState, rows=rows, archiveDuration=duration,
            sourceDuration=sourceDuration, durationState=durationState}
        if key == "damage" then record.damageRead = readState end
    end
end

local function boundedInsert(rows, record, limit)
    -- Meter data may arrive after the player favorites a visit.
    local visitID = record.visitID or record.meterContext and record.meterContext.visitID
    if visitID then
        local db = storage()
        for _, bucket in ipairs({db.visits or {}, db.raidVisits or {}}) do
            for _, visit in ipairs(bucket) do
                if visit.id == visitID and visit.guid == record.guid and visit.favorite then
                    record.favorite = true
                end
            end
        end
    end
    table.insert(rows, 1, record)
    if #rows <= limit then return end
    local count = 0
    for i, row in ipairs(rows) do
        if not row.favorite then
            count = count + 1
            if count > limit then return table.remove(rows, i) end
        end
    end
end

function Engine:VisitFor(location, guid)
    if not guid or (location.kind ~= "party" and location.kind ~= "raid") then return end
    if self.visit and self.visit.kind == location.kind and self.visit.instanceID == location.id
        and self.visit.guid == guid then
        -- Forever can report difficulty zero during the loading transition.
        if (self.visit.difficulty or 0)==0 then self.visit.difficulty=location.difficulty end
        if self.visit.difficulty==location.difficulty or (location.difficulty or 0)==0 then return self.visit end
    end
    local db = storage()
    db.nextVisitID = (db.nextVisitID or 0) + 1
    local bucket = location.kind == "raid" and "raidVisits" or "visits"
    db[bucket] = db[bucket] or {}
    self.visit = { id=db.nextVisitID, instanceID=location.id, name=location.name, kind=location.kind,
        difficulty=location.difficulty, guid=guid, periods={}, enteredAt=safe(call(GetServerTime or time),"number") }
    boundedInsert(db[bucket], self.visit, location.kind == "raid" and 12 or 5)
    if location.kind=="raid" then
        health().lastRaid=self.visit.id
        print("ForeverCoaching raid visit #"..self.visit.id.." started. /fcnative health for status. Log out normally or /reload after the raid to save.")
    end
    return self.visit
end

function Engine:StartMeterEpoch()
    local db = storage()
    db.nextMeterEpoch = (db.nextMeterEpoch or 0) + 1
    self.epoch = db.nextMeterEpoch
    db.meterEpochFloor = db.meterEpochFloor or self.epoch
    self.archiveEvidence, self.signals = {}, {}
    self.archiveBaseline, self.captureTimer, self.captureWindow, self.reloadIDs = nil, nil, nil, nil
    self.retiredMeterID = nil
end

-- Seed the archive on startup/reset. Existing rows have no reliable
-- provenance across an addon reload and must not be captured a second time.
function Engine:SeedArchive(current)
    if not self.epoch then self:StartMeterEpoch() end
    if not self.archiveBaseline and current then self.archiveBaseline = current end
end

local function sessionKey(epoch, id)
    return epoch .. ":" .. id
end

local function linkSession(session, period, events)
    -- Meter IDs restart on login/reset. Old records in the global ring
    -- cannot establish overlap (or contamination) in this epoch.
    if period.epoch ~= session.epoch then return end
    local event
    for _, sample in ipairs(events or {}) do
        if sample.id == session.meterID then event = sample; break end
    end
    if not event then return end
    local links = session.periodLinks
    if period.guid ~= session.guid
        or period.visitID ~= session.visitID or period.instanceID ~= session.instance.id then
        session.scope = "cross-context"
        return
    end
    if links[period.id] or session.linksTruncated then return end
    if session.periodCount >= linkLimit then session.linksTruncated = true; return end
    -- A repeated update verifies an ID was observed inside this period. Such
    -- events carry no authoritative start/end boundaries for statistical attribution.
    local state = event.count > 1 and event.last - event.first >= 1 and "verified-update" or "partial-update"
    links[period.id] = {state=state, first=event.first, last=event.last, count=event.count}
    session.periodCount = session.periodCount + 1
    if session.association ~= "verified-update" then session.association = state end
    if not period.encounterKeys or #period.encounterKeys == 0 then session.hasNonEncounterPeriod = true end
    for _, key in ipairs(period.encounterKeys or {}) do
        if not session.encounterLinks[key] and session.encounterCount < linkLimit then
            session.encounterLinks[key] = "period-overlap"
            session.encounterCount = session.encounterCount + 1
        end
    end
    if session.scope ~= "cross-context" then
        session.scope = session.encounterCount == 0 and "unclassified"
            or (session.hasNonEncounterPeriod or session.encounterCount > 1) and "mixed"
            or "boss-overlap-unverified"
    end
end

function Engine:LinkVisitPeriods(session, visit)
    for _, period in ipairs(visit and visit.periods or {}) do
        linkSession(session, period, period.diagnostic and period.diagnostic.events)
    end
end

-- Once a row leaves the shared ring its owning visit keeps it. Trash and
-- unclassified meters contribute to Overall even without an encounter.
local function retainRow(db, session, field, limit)
    if not session.visitID or session.scope=="cross-context" then return end
    for _, visits in ipairs({db.visits or {}, db.raidVisits or {}}) do
        for _, visit in ipairs(visits) do
            if visit.id==session.visitID and visit.guid==session.guid then
                visit[field]=visit[field] or {}
                local lost=boundedInsert(visit[field], session, limit)
                if lost then
                    visit.truncated=true
                    visit.incompleteBossMeters=visit.incompleteBossMeters or {}
                    for key in pairs(lost.encounterLinks or {}) do visit.incompleteBossMeters[key]=true end
                end
                return
            end
        end
    end
end

function Engine:CaptureSession(id, evidence, now)
    local signal = self.signals[id]
    local record = evidence.record
    if not record then
        local key = sessionKey(self.epoch, id)
        for _, saved in ipairs(storage().sessions) do
            if saved.key == key then record = saved; break end
        end
        evidence.record = record
    end
    if not record then
        local location = signal and signal.instance or evidence.instance
        local guid = signal and signal.guid or evidence.guid
        if not guid then return end
        local visit = signal and signal.visit or evidence.visit
        record = { key=sessionKey(self.epoch, id), epoch=self.epoch, meterID=id, guid=guid,
            instance=location, visitID=visit and visit.id, firstSeen=evidence.firstSeen,
            recordedAt=safe(call(GetServerTime or time), "number"), metrics={}, breakdowns={},
            periodLinks={}, encounterLinks={}, periodCount=0, encounterCount=0,
            association="unassociated", scope="unclassified", phase="evolving" }
        for key in pairs(meterTypes) do
            record.metrics[key] = field("unavailable")
            if key ~= "deaths" then record.breakdowns[key] = field("unavailable") end
        end
        record.metrics.dps, record.metrics.hps = field("unavailable"), field("unavailable")
        evidence.record = record
        local retired = boundedInsert(storage().sessions, record, self.sessionLimit)
        if retired then
            local field=next(retired.encounterLinks or {}) and "bossSessions" or "savedMeters"
            retainRow(storage(), retired, field, 64)
        end
        if retired and retired.epoch == self.epoch then
            self.retiredMeterID = math.max(self.retiredMeterID or 0, retired.meterID)
        end
        self:LinkVisitPeriods(record, visit)
        -- Detailed records also cover world/raid pulls and transitions between visits.
        for _, period in ipairs(storage().records) do
            if period.meterContext then linkSession(record, period.meterContext, period.meterEvents) end
        end
    end
    record.lastSeen = evidence.lastSeen
    record.firstUpdate = signal and signal.first or record.firstUpdate
    record.lastUpdate = signal and signal.last or record.lastUpdate
    if signal and (signal.crossContext or signal.guid~=record.guid
        or signal.instance.kind~=record.instance.kind or signal.instance.id~=record.instance.id
        or (signal.visit and signal.visit.id)~=record.visitID) then
        record.scope = "cross-context"
    end
    record.durationChangedAt = evidence.changed
    record.metrics.meterDuration = metric(evidence.duration, "meter")
    record.phase = evidence.supersededAt and now - math.max(evidence.supersededAt, evidence.changed or 0,
        record.lastUpdate or 0) >= 1 and "settled" or "evolving"
    if evidence.duration then self:ReadMeter(record)
    else record.damageRead = "positive archive duration unavailable" end
    evidence.lastRead = now
    local revision = math.max(evidence.changed or evidence.firstSeen, record.lastUpdate or 0)
    evidence.retryIndex = evidence.readRevision == revision and (evidence.retryIndex + 1) or 1
    evidence.readRevision = revision
    evidence.nextRetry = now + (retryDelays[evidence.retryIndex] or math.huge)
end

function Engine:Reconcile()
    local current, state, _, head = sessions(false, true)
    self.lastArchiveState = state
    if not self.epoch then self:StartMeterEpoch() end
    if not self.archiveBaseline then
        if state == "readable" then self:SeedArchive(current) end
        return
    end

    local now, due = GetTime(), {}
    local locked = self.active or safe(call(InCombatLockdown), "boolean") == true
    local observed, guid = instance(), playerGUID()
    for id, row in pairs(current or {}) do
        if not self.archiveBaseline[id] and not (self.reloadIDs and self.reloadIDs[id])
            and (self.archiveEvidence[id] or not self.retiredMeterID or id > self.retiredMeterID) then
            local evidence = self.archiveEvidence[id]
            if not evidence then
                evidence = {firstSeen=now, instance=observed, guid=guid, visit=self:VisitFor(observed, guid)}
                self.archiveEvidence[id] = evidence
            end
            evidence.lastSeen = now
            if row.duration and row.duration > 0 and row.duration ~= evidence.duration then
                evidence.duration, evidence.changed = row.duration, now
            end
            if head == id then evidence.supersededAt = nil
            elseif head then evidence.supersededAt = evidence.supersededAt or now end
        end
    end
    for id, evidence in pairs(self.archiveEvidence) do
        local signal = self.signals[id]
        if now - evidence.lastSeen > settlementSeconds then
            self.archiveEvidence[id], self.signals[id] = nil, nil
        elseif not locked and (not evidence.lastRead or now - evidence.lastRead >= 1) then
            local lastChange = math.max(evidence.changed or evidence.firstSeen, signal and signal.last or 0)
            local settle = evidence.record and evidence.record.phase ~= "settled" and evidence.supersededAt
                and now - math.max(evidence.supersededAt, lastChange) >= 1
            if not evidence.lastRead or lastChange > evidence.lastRead or settle
                or (now - lastChange <= settlementSeconds and now >= evidence.nextRetry) then
                due[#due + 1] = {id=id, evidence=evidence}
            end
        end
    end
    for id, signal in pairs(self.signals) do
        if not self.archiveEvidence[id] and now - signal.last > settlementSeconds then self.signals[id] = nil end
    end
    if locked then return end
    table.sort(due, function(a, b)
        -- Prefer unrecorded IDs before they roll out of the readable archive.
        if (a.evidence.lastRead == nil) ~= (b.evidence.lastRead == nil) then return a.evidence.lastRead == nil end
        return a.id > b.id
    end)
    for index = 1, math.min(captureBatch, #due) do
        local entry = due[index]
        self:CaptureSession(entry.id, entry.evidence, now)
    end
    return #due > captureBatch
end

function Engine:ScheduleCapture()
    if self.captureTimer or not (C_Timer and C_Timer.After) then return end
    local marker = {}
    self.captureTimer = marker
    C_Timer.After(1, function()
        if self.captureTimer ~= marker then return end
        self.captureTimer = nil
        local ok,more = pcall(self.Reconcile,self)
        if not ok then self:Fault("meter reconciliation",more); return end
        if self.active or safe(call(InCombatLockdown), "boolean") == true then return end
        if more or self.captureWindow and GetTime() < self.captureWindow then self:ScheduleCapture() end
    end)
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

-- Freeze learned actions and actual talent ranks. Browsing a build later
-- must never change the advice for this pull.
local controlTools={
    ['Concussion Blow']=true,['Hammer of Justice']=true,Repentance=true,['Scatter Shot']=true,
    Intimidation=true,['Freezing Trap']=true,['Kidney Shot']=true,Gouge=true,Blind=true,
    Silence=true,['Psychic Scream']=true,['Shackle Undead']=true,Polymorph=true,
    ['Death Coil']=true,Fear=true,Bash=true,Hibernate=true,
}
function Engine:ReviewProfile(fight)
    local b=fight.build
    if not b or b.identitySource~='detected' or not b.class then return end
    local profile={role=fight.specRole or b.role,actions={},conditions={}}
    local ranks={}
    for id,t in pairs(b.activeTalents or {}) do
        if type(t.rank)=='number' and t.rank>0 then
            ranks[#ranks+1]=tostring(t.spellID or t.name or id)..'='..t.rank
        end
    end
    table.sort(ranks)
    if #ranks>0 then profile.talents=table.concat(ranks,',') end
    if b.talentMatch=='Matches selected allocation' and profile.talents then profile.title=b.selectedTitle end
    local context={class=b.class,role=b.role,activeTalents=b.activeTalents,title=profile.title,talentMatch=b.talentMatch}
    local scenarios=FC.SpecScenarios
    local ok,spec=pcall(function() return scenarios:ForCurrent(context) end)
    if ok and spec and spec.available and spec.treeIndex==b.tree then
        for _,list in ipairs(spec.scenarios or {}) do
            if list.id=='single' or list.id=='burst' or list.id=='interrupt' then
                for _,step in ipairs(list.steps or {}) do
                    if step.spell and not step.item then
                        if list.id=='interrupt' then
                            if not profile.control and controlTools[step.spell] then
                                profile.control=step.spell
                                profile.controlWhen=step.when
                            end
                        elseif not profile.actions[step.spell] then
                            profile.actions[step.spell]=list.id
                            profile.conditions[step.spell]=step.when
                        end
                    end
                end
            end
        end
    end
    for _,lesson in ipairs(FC.EncounterCoach and FC.EncounterCoach.lessons or {}) do
        local name=lesson.canonicalName or lesson.name
        if name and lesson.name and profile.actions[name] then
            profile.actions[lesson.name]=profile.actions[name]
            profile.conditions[lesson.name]=profile.conditions[name]
        end
        if name and profile.control==name then profile.control=lesson.name or name end
        if name and lesson.name and (lesson.kind=='cc' or name=='Earthbind Totem') and name~='Sap' then
            if not profile.control then
                profile.control=lesson.name
                profile.controlWhen=name=='Earthbind Totem' and 'Slow adds for kiting. This does not interrupt a cast.' or lesson.when
            end
        end
    end
    return profile
end

function Engine:Begin(fight)
    local trace = self.meterTrace
    if trace and not trace.started then
        trace.started = GetTime()
        trace.begin = snapshot("Pull start", true)
    elseif trace and not trace.closed then
        trace.superseded = true
    end
    if not self.archiveBaseline then
        local baseline = sessions()
        self:SeedArchive(baseline)
    end
    local observed, guid = instance(), playerGUID()
    local visit = self:VisitFor(observed, guid)
    if not guid or not observed.kind then self:Fault("pull identity or instance unavailable") end
    health().lastBegin=safe(call(GetServerTime or time),"number")
    local class
    if UnitClass then
        local ok, _, token = pcall(UnitClass, "player")
        if ok then class = safe(token, "string") end
    end
    local encounters = {}
    for _,e in pairs(self.openEncounters or {}) do
        if visit and e.visitID==visit.id and e.guid==guid then encounters[#encounters+1]=e.key end
    end
    self.active = {fight=fight, instance=observed, guid=guid, visit=visit, epoch=self.epoch,
        encounters=encounters, class=fight.class or class}
    if visit then
        local ok,profile=pcall(self.ReviewProfile,self,fight)
        if ok then self.active.reviewProfile=profile end
    end
    local opening = self.earlyOpening
    self.earlyOpening = nil
    if opening and GetTime() - opening.at <= 1 then
        self.active.meterEvents, self.active.meterEventsTruncated = opening.meterEvents, opening.meterEventsTruncated
    end
    if trace and not trace.superseded and not trace.closed then
        trace.baselineState = self.archiveBaseline and "pending" or "baseline-unavailable"
    end
end

local function observations(fight, limit)
    local casts, resources, cooldowns = {}, {}, {}
    local buffs, visible, sightings = {}, {}, {}
    local deaths, truncated = 0, fight.truncated
    local movement, interrupted, died
    for _, event in ipairs(fight.events) do
        if event.unit == "player" and not event.recordedBeforeCombat then
            local list, entry
            if event.kind == "death" then
                deaths = deaths + 1
                died = true
            elseif event.kind == "movement_start" or event.kind == "movement_stop" then
                movement = true
            elseif event.kind == "cast_interrupted" then
                interrupted = true
            elseif event.kind == "cast_succeeded" and event.spellID then
                list, entry = casts, { time = event.time, spellID = event.spellID }
                if #casts > 0 and #casts < limit and (movement or interrupted or died) then
                    local markers = {}
                    if movement then markers[#markers+1] = "movement change" end
                    if interrupted then markers[#markers+1] = "interrupted cast" end
                    if died then markers[#markers+1] = "player death" end
                    entry.sincePrevious = table.concat(markers, ", ")
                end
                movement, interrupted, died = nil, nil, nil
            elseif event.helpful and event.spellID and event.spellID > 0 and
                (event.kind == "aura_present" or event.kind == "aura_no_longer_visible") then
                -- Count overlapping instances once. Only retain closed visibility windows.
                local id = event.spellID
                local state = visible[id]
                if event.kind == "aura_present" then
                    if #sightings<limit then sightings[#sightings+1]={spellID=id,time=event.time}
                    else truncated=true end
                    if not state then state = {count=0, start=event.time}; visible[id]=state end
                    state.count = state.count + 1
                elseif state then
                    state.count = state.count - 1
                    if state.count == 0 then
                        visible[id] = nil
                        if event.time > state.start then
                            list, entry = buffs, {spellID=id, time=state.start, finish=event.time}
                        end
                    end
                end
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
        buffs = observed(buffs), buffSightings=sightings, apiStatus=fight.apiStatus,
        truncated = truncated or nil,
    }, deaths
end

-- Compact counts survive eviction of the detailed timeline. A cooldown state is
-- never counted as a cast, and a shared meter session never belongs to a pull.
local function usage(samples)
    if not samples then return end
    local counts, cooldowns = {}, {}
    for _, cast in ipairs(samples.casts and samples.casts.value or {}) do
        if cast.spellID and cast.spellID > 0 then counts[cast.spellID]=(counts[cast.spellID] or 0)+1 end
    end
    for _, cd in ipairs(samples.cooldowns and samples.cooldowns.value or {}) do
        if counts[cd.spellID] and cd.duration and cd.duration>1.5 then cooldowns[cd.spellID]=true end
    end
    return {counts=counts, cooldowns=cooldowns, truncated=samples.truncated,
        buffs=samples.buffSightings and #samples.buffSightings>0 or samples.buffs and samples.buffs.value and true or nil,
        power=samples.resources and samples.resources.value and true or nil}
end

local function bucket(name)
    return {name=name, periods=0, detailed=0, casts=0, counts={}, cooldowns={}, buffs=0, power=0, limited=0}
end

local function include(group, data)
    group.periods=group.periods+1
    if not data then return end
    group.detailed=group.detailed+1
    if data.truncated then group.limited=group.limited+1 end
    if data.buffs then group.buffs=group.buffs+1 end
    if data.power then group.power=group.power+1 end
    for id,n in pairs(data.counts) do
        group.counts[id]=(group.counts[id] or 0)+n
        group.casts=group.casts+n
        if data.cooldowns[id] then group.cooldowns[id]=(group.cooldowns[id] or 0)+n end
    end
end

function Engine:GetDungeonAnalysis(guid, visitID)
    if not guid then return end
    local db, visit=storage()
    local candidates=db.visits or {}
    if visitID then
        for _,raid in ipairs(db.raidVisits or {}) do
            if raid.id==visitID and raid.guid==guid then candidates={raid};break end
        end
    end
    for _, candidate in ipairs(candidates) do
        if candidate.guid==guid and (not visitID or candidate.id==visitID) then visit=candidate; break end
    end
    if not visit then return end
    local report={visit=visit, overall=bucket("Overall"), trash=bucket("Combined trash"),
        bosses={}, periods={}, sessions={}, readable=0, evolving=0, excluded=0, differences=0,
        unknownClocks=0, shared=0, breakdowns=0, abilities={}, healingReads=0, takenReads=0, stale=0}
    local bosses, records, seen, byPeriod={}, {}, {}, {}
    report.trashSessions={}
    for _,record in ipairs(db.records) do
        if record.guid==guid and record.meterContext and record.meterContext.visitID==visit.id then
            records[record.id]=record
        end
    end
    local attempts={}
    for _,rows in ipairs({db.encounters,visit.savedEncounters or {}}) do
        for _,enc in ipairs(rows) do
            if enc.guid==guid and enc.visitID==visit.id then attempts[#attempts+1]=enc end
        end
    end
    for _,enc in ipairs(attempts) do
        if enc.guid==guid and enc.visitID==visit.id and enc.key then
            local b=bucket(enc.name or "Unknown boss")
            b.encounter=enc
            bosses[enc.key]=b
            report.bosses[#report.bosses+1]=b
        end
    end
    for _,row in ipairs(visit.periods) do
        local diag=row.diagnostic or {}
        local id=row.id or diag.recordID
        local record=records[id]
        local data=row.usage or usage(record and record.observations)
        local period=bucket("#"..tostring(id or "?"))
        period.record,period.diagnostic,period.row=record,diag,row
        if id then byPeriod[id]=period end
        report.periods[#report.periods+1]=period
        include(report.overall,data)
        include(period,data)
        local keys=row.encounterKeys
        if keys and #keys==0 and not row.encounter then
            include(report.trash,data)
            period.trash=true
            period.scope="No encounter link"
        elseif keys and #keys==1 and bosses[keys[1]] then
            local boss=bosses[keys[1]]
            include(boss,data)
            period.scope=boss.name
        else
            period.scope="Mixed or unknown"
        end
    end
    local sessions=db.sessions
    if visit.bossSessions or visit.savedMeters then
        sessions={}
        for _,row in ipairs(db.sessions) do sessions[#sessions+1]=row end
        for _,row in ipairs(visit.bossSessions or {}) do sessions[#sessions+1]=row end
        for _,row in ipairs(visit.savedMeters or {}) do sessions[#sessions+1]=row end
    end
    for _,session in ipairs(sessions) do
        if session.guid==guid and session.visitID==visit.id then
            local key=session.epoch and session.meterID and sessionKey(session.epoch,session.meterID) or session.key
            if not key or seen[key] or session.scope=="cross-context" then
                report.excluded=report.excluded+1
            else
                seen[key]=true
                report.sessions[#report.sessions+1]=session
                if (session.periodCount or 0)>1 then report.shared=report.shared+1 end
                local onlyTrash=session.scope=="unclassified" and not session.linksTruncated and next(session.periodLinks or {})
                for id in pairs(session.periodLinks or {}) do
                    local p=byPeriod[id]
                    if p then p.links=(p.links or 0)+1 end
                    if not p or not p.trash then onlyTrash=false end
                end
                for id in pairs(session.encounterLinks or {}) do
                    local b=bosses[id]
                    if b then b.links=(b.links or 0)+1 end
                end
                if onlyTrash then report.trashSessions[#report.trashSessions+1]=session end
                if session.phase~="settled" then report.evolving=report.evolving+1 end
                if covers(session,"healing") then
                    report.healingReads=report.healingReads+1
                    report.healing=(report.healing or 0)+session.metrics.healing.value
                end
                if covers(session,"damageTaken") then
                    report.takenReads=report.takenReads+1
                    report.taken=(report.taken or 0)+session.metrics.damageTaken.value
                end
                if covers(session,"damage") then
                    local damage=session.metrics.damage
                    local archive=session.metrics.meterDuration.value
                    report.readable=report.readable+1
                    local last=session.readDiagnostics and session.readDiagnostics.damage
                    if last and (last.state~="total readable" or last.sourceDuration~=damage.meterDuration) then
                        report.stale=report.stale+1
                    end
                    report.damage=(report.damage or 0)+damage.value
                    if onlyTrash then
                        report.trash.damage=(report.trash.damage or 0)+damage.value
                        report.trash.links=(report.trash.links or 0)+1
                    end
                    if not archive or not damage.meterDuration then report.unknownClocks=report.unknownClocks+1
                    elseif archive~=damage.meterDuration then report.differences=report.differences+1 end
                    local spells=session.breakdowns.damage
                    if spells and spells.value and #spells.value>0 then
                        report.breakdowns=report.breakdowns+1
                        for _,spell in ipairs(spells.value) do
                            report.abilities[spell.spellID]=(report.abilities[spell.spellID] or 0)+spell.amount
                        end
                    end
                end
            end
        end
    end
    return report
end

-- Keep a bounded, ordered strip even after the 40 detailed records rotate out.
-- A nil kind denotes a successful cast. Markers keep their own event times.
local function strip(fight)
    local events,lastHealth={}
    for _,e in ipairs(fight.events) do
        if e.unit=="player" and not e.recordedBeforeCombat and e.time and e.time>=0 then
            if e.kind=="health" and type(e.health)=="number" and e.health>0 then lastHealth=e end
            local cast=e.kind=="cast_succeeded" and e.spellID and e.spellID>0
            if cast or e.kind=="movement_start" or e.kind=="movement_stop" or e.kind=="death" or e.kind=="cast_interrupted" then
                if #events>=Engine.observationLimit then return events,true end
                if cast then events[#events+1]={e.time,e.spellID,nil,e.targetName}
                elseif e.kind=="death" then
                    local row={e.time,0,e.kind}
                    if lastHealth and lastHealth.time<=e.time and e.time-lastHealth.time<=10 then
                        row.health={value=lastHealth.health,maximum=lastHealth.maxHealth,ago=e.time-lastHealth.time}
                    end
                    events[#events+1]=row
                    lastHealth=nil
                else events[#events+1]={e.time,e.spellID or 0,e.kind} end
            end
        end
    end
    return events,fight.truncated or nil
end

function Engine:Finish(fight)
    local active = self.active
    if not active or active.fight ~= fight then
        self:Fault("combat ended without matching native start")
        return
    end
    self.active = nil
    local db = storage()
    db.nextID = db.nextID + 1
    local samples, deaths = observations(fight, self.observationLimit)
    local kind = active.instance.kind
    local boss = #active.encounters > 0
    local record = {
        id=db.nextID, character=fight.character, guid=active.guid, player=fight.player,
        class=active.class, specTree=fight.specTree, role=fight.specRole,
        spec=fight.build and fight.build.spec, specSource=fight.build and fight.build.identitySource,
        instance=active.instance, encounterKeys=active.encounters,
        scope=kind == "raid" and (boss and "raid-boss" or "raid-pull")
            or kind == "party" and (boss and "dungeon-boss" or "dungeon-pull")
            or kind == "none" and "world-pull" or "other-pull",
        start=fight.started, finish=fight.ended, recordedAt=safe(call(GetServerTime or time), "number"),
        observations=samples, metrics={duration=metric(fight.duration, "unit-events"),
            deaths=deaths > 0 and field("partial", deaths, "unit-events") or field("unavailable")},
        meterEvents=active.meterEvents,
    }
    local period = {id=record.id, guid=record.guid, epoch=active.epoch, instanceID=active.instance.id,
        visitID=active.visit and active.visit.id, encounterKeys=active.encounters}
    record.meterContext = period
    if active.visit then
        local row = {id=period.id, guid=period.guid, epoch=period.epoch, instanceID=period.instanceID,
            visitID=period.visitID, encounterKeys=period.encounterKeys,
            class=record.class, spec=record.spec, specSource=record.specSource, usage=usage(samples), diagnostic={
                recordID=record.id, recordedAt=record.recordedAt, start=record.start, finish=record.finish,
                archiveState=self.lastArchiveState, events=active.meterEvents, eventsTruncated=active.meterEventsTruncated,
            }}
        if boss then
            row.reviewProfile=active.reviewProfile
            row.stops=active.stops
        end
        row.timeline,row.timelineLimited=strip(fight)
        fight.nativePeriodID=record.id
        active.visit.periods[#active.visit.periods + 1] = row
        if #active.visit.periods > (kind=="raid" and 160 or 500) then
            table.remove(active.visit.periods, 1)
            active.visit.truncated = true
        end
        self.lastVisitPeriod = row
    end
    boundedInsert(db.records, record, self.keep)
    health().lastSaved=record.recordedAt
    health().lastPeriod=record.id
    for _, event in ipairs(active.meterEvents or {}) do
        local evidence = self.archiveEvidence[event.id]
        if evidence and evidence.record then linkSession(evidence.record, period, active.meterEvents) end
    end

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
    self.captureWindow = GetTime() + settlementSeconds
    self:Reconcile()
    if active.visit then self.lastVisitPeriod.diagnostic.archiveState = self.lastArchiveState end
    self:ScheduleCapture()
end

local function newEncounter(engine, id, name, difficulty, size, started)
    local db = storage()
    local observed, guid = instance(), playerGUID()
    local visit = engine:VisitFor(observed, guid)
    if not visit then engine:Fault("encounter without a visit") end
    health().lastEncounter=id
    db.nextEncounterID = (db.nextEncounterID or 0) + 1
    local encounter = {
        key=db.nextEncounterID, id=id, name=safe(name, "string"), guid=guid, instance=observed,
        difficulty=safe(difficulty, "number"), size=safe(size, "number"),
        instanceID=observed.id, visitID=visit and visit.id, start=started,
        recordedAt=safe(call(GetServerTime or time), "number"), outcome="unknown",
    }
    local retired=boundedInsert(db.encounters, encounter, engine.encounterLimit)
    if retired then retainRow(db, retired, "savedEncounters", 128) end
    return encounter
end

function Engine:EncounterStart(id, name, difficulty, size)
    id = safe(id, "number")
    if not id then return end
    self.openEncounters=self.openEncounters or {}
    local encounter=newEncounter(self, id, name, difficulty, size, GetTime())
    self.openEncounters[id]=encounter
    if self.active and self.active.instance.id == encounter.instanceID and #self.active.encounters < linkLimit then
        self.active.encounters[#self.active.encounters + 1] = encounter.key
    end
end

function Engine:EncounterEnd(id, name, difficulty, size, success)
    id = safe(id, "number")
    if not id then return end
    success = safe(success, "number")
    local outcome = success == 1 and "success" or success == 0 and "wipe" or "unknown"
    local encounter = self.openEncounters and self.openEncounters[id]
    if encounter and encounter.guid==playerGUID() and encounter.instanceID==instance().id then
        self.openEncounters[id] = nil
    else
        local latest = storage().encounters[1]
        if latest and latest.id == id and latest.finish and latest.outcome == outcome
            and latest.instanceID == instance().id and GetTime() - latest.finish <= 1 then return end
        -- An outcome remains useful when the addon did not observe the start.
        encounter = newEncounter(self, id, name, difficulty, size)
        encounter.boundary = "end-only"
    end
    encounter.outcome = outcome
    encounter.finish = GetTime()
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
    "ENCOUNTER_START", "ENCOUNTER_END", "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "PLAYER_LOGOUT", "DAMAGE_METER_RESET",
    "DAMAGE_METER_COMBAT_SESSION_UPDATED", "DAMAGE_METER_CURRENT_SESSION_UPDATED",
}) do
    local ok,result=pcall(events.RegisterEvent, events, event)
    registered[event] = ok and result~=false
end
local function handleEvent(_, event, ...)
    if event:sub(1, 13) == "DAMAGE_METER_" then markMeterEvent(Engine.meterTrace, event, ...) end
    if event=="PLAYER_LOGOUT" then
        health().logout=safe(call(GetServerTime or time),"number")
        health().reloadVisit=Engine.visit and Engine.visit.id
        health().reloadEncounters={}
        for id,e in pairs(Engine.openEncounters or {}) do health().reloadEncounters[id]=e.key end
        local recorder=FC.FightRecorder
        if recorder and recorder.active then
            recorder.active.truncated=true
            recorder:Finish()
        end
    elseif event == "ENCOUNTER_START" then
        Engine:EncounterStart(...)
    elseif event == "ENCOUNTER_END" then
        Engine:EncounterEnd(...)
        Engine:ScheduleCapture()
    elseif event == "PLAYER_LOGIN" or event == "DAMAGE_METER_RESET" then
        Engine:StartMeterEpoch()
        if event == "DAMAGE_METER_RESET" then storage().meterEpochFloor = Engine.epoch end
        Engine:SeedArchive(sessions())
    elseif event == "PLAYER_ENTERING_WORLD" then
        Engine.playerGUID=nil
        playerGUID()
        local h=health()
        h.world=safe(call(GetServerTime or time),"number")
        for key,ok in pairs(registered) do if not ok then Engine:Fault("registration "..key) end end
        if not FC.FightRecorder then Engine:Fault("FightRecorder missing") end
        local previous=Engine.visit
        Engine.openEncounters, Engine.visit, Engine.lastVisitPeriod, Engine.earlyOpening = nil, nil, nil, nil
        if not Engine.archiveBaseline then Engine:SeedArchive(sessions()) end
        local initialLogin, reloading = ...
        if previous and previous.kind=="party" and previous.difficulty==0 and previous.enteredAt and h.world
            and h.world>=previous.enteredAt and h.world-previous.enteredAt<=30 then
            local here=instance()
            if here.id==previous.instanceID and here.kind=="party" and previous.guid==playerGUID()
                and (here.difficulty or 0)>0 then
                previous.difficulty=here.difficulty
                Engine.visit=previous
            end
        end
        local db = storage()
        if safe(reloading, "boolean") == true then
            local guid = safe(call(UnitGUID, "player"), "string")
            local here=instance()
            for _,v in ipairs((here.kind=="raid" and db.raidVisits or db.visits) or {}) do
                if h.reloadVisit and v.id==h.reloadVisit and v.guid==guid and v.kind==here.kind
                    and v.instanceID==here.id and (v.difficulty==here.difficulty or here.difficulty==0) then
                    Engine.visit=v
                    for _,e in ipairs(db.encounters) do
                        if e.guid==guid and e.visitID==v.id and e.start and not e.finish and e.id
                            and (h.reloadEncounters or {})[e.id]==e.key then
                            Engine.openEncounters=Engine.openEncounters or {}
                            Engine.openEncounters[e.id]=Engine.openEncounters[e.id] or e
                        end
                    end
                end
            end
            Engine.reloadIDs = {}
            for _, session in ipairs(db.sessions) do
                if session.guid == guid and session.epoch >= db.meterEpochFloor and session.epoch < Engine.epoch then
                    Engine.reloadIDs[session.meterID] = true
                end
            end
        elseif safe(initialLogin, "boolean") == true then
            db.meterEpochFloor = Engine.epoch
        end
    elseif event == "DAMAGE_METER_COMBAT_SESSION_UPDATED" then
        local id = safe(select(2, ...), "number")
        if not id or id <= 0 or id % 1 ~= 0 then return end
        local now, active = GetTime(), Engine.active
        local signal = Engine.signals[id]
        if not signal then
            local location = active and active.instance or instance()
            local guid = active and active.guid or playerGUID()
            signal = { first=now, instance=location, guid=guid, visit=active and active.visit or Engine:VisitFor(location, guid) }
            Engine.signals[id] = signal
            Engine:ScheduleCapture()
        end
        signal.last = now
        if active and (active.guid ~= signal.guid or active.instance.id ~= signal.instance.id
            or active.instance.kind ~= signal.instance.kind or active.visit ~= signal.visit) then
            signal.crossContext = true
            local evidence = Engine.archiveEvidence[id]
            if evidence and evidence.record then evidence.record.scope = "cross-context" end
        end
        if Engine.lastVisitPeriod then
            local diag = Engine.lastVisitPeriod.diagnostic
            if now - diag.finish <= settlementSeconds then
                diag.afterCombat = diag.afterCombat or {}
                noteMeterEvent(diag.afterCombat, id, now - diag.finish)
            end
        end
        if active and active.epoch == Engine.epoch then
            noteMeterEvent(active, id, now - active.fight.started)
        elseif not active and safe(call(InCombatLockdown), "boolean") == true then
            local opening = Engine.earlyOpening
            if not opening or now - opening.at > 1 then opening = {at=now}; Engine.earlyOpening = opening end
            noteMeterEvent(opening, id, now - opening.at)
        end
        if not active then Engine:ScheduleCapture() end
    end
end
events:SetScript("OnEvent", function(_,event,...)
    local ok,err=pcall(handleEvent,_,event,...)
    if not ok then Engine:Fault(event,err) end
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
    print("FC meter | " .. (record and (record.scope .. " #" .. record.id .. " | " .. (record.meterState or "personal observations"))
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
        local evidence = Engine.archiveEvidence[id]
        if trace.begin and trace.begin.ids and trace.begin.ids[id] and not (evidence and evidence.record)
            and (not record or record.meterID ~= id) then
            existing[#existing + 1] = id
        else
            ids[#ids + 1] = id
        end
    end
    table.sort(ids)
    if #existing > 0 then
        table.sort(existing)
        print("Already listed at pull start: " .. table.concat(existing, ", "))
    end
    for _, id in ipairs(ids) do
        local reason
        local evidence = Engine.archiveEvidence[id]
        if evidence and evidence.record then
            reason = "captured independently: " .. evidence.record.phase .. " / " .. evidence.record.association
        elseif record and record.meterID == id then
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
    local visit, rows, title = nil, {}, "recent character history"
    if filter then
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
        rows, title = visit.periods, (visit.name or "Dungeon") .. " visit #" .. visit.id
    else
        for _, record in ipairs(db.records) do
            if record.guid == guid then rows[#rows + 1] = record end
        end
    end
    local periodIDs, encounterKeys, reasons = {}, {}, {}
    local encounterRefs, legacy = 0, 0
    local encounters, kills, wipes = 0, 0, 0
    for _, encounter in ipairs(db.encounters) do
        if encounter.guid == guid and (not visit or encounter.visitID == visit.id) then
            encounterKeys[encounter.key] = true
            encounters = encounters + 1
            if encounter.outcome == "success" then kills = kills + 1 end
            if encounter.outcome == "wipe" then wipes = wipes + 1 end
        end
    end
    for _, period in ipairs(rows) do
        local diagnostic = period.diagnostic
        local id = period.id or diagnostic and diagnostic.recordID
        if id then periodIDs[id] = true end
        for _, key in ipairs(period.encounterKeys or {}) do
            if encounterKeys[key] then encounterRefs = encounterRefs + 1 end
        end
        local reason = period.meterReason or diagnostic and diagnostic.reason
        if period.meterState or period.state then legacy = legacy + 1 end
        if reason then reasons[reason] = (reasons[reason] or 0) + 1 end
    end
    local captured, damage, healing, abilities, evolving, differentClock = 0, 0, 0, 0, 0, 0
    local verified, partial, bossOverlap, unassociated = 0, 0, 0, 0
    local linkedPeriods, linkedCount = {}, 0
    for _, session in ipairs(db.sessions) do
        if session.guid == guid and (not visit or session.visitID == visit.id) then
            captured = captured + 1
            if covers(session, "damage") then
                damage = damage + 1
                if session.metrics.damage.meterDuration and session.metrics.meterDuration.value
                    and session.metrics.damage.meterDuration ~= session.metrics.meterDuration.value then
                    differentClock = differentClock + 1
                end
            else
                local reason = "meter damage: " .. (session.damageRead or "unavailable")
                reasons[reason] = (reasons[reason] or 0) + 1
            end
            if covers(session, "healing") then healing = healing + 1 end
            if hasBreakdown(session) then abilities = abilities + 1 end
            if session.phase == "evolving" then evolving = evolving + 1 end
            if session.association == "unassociated" then unassociated = unassociated + 1 end
            for id, link in pairs(session.periodLinks) do
                if periodIDs[id] then
                    if not linkedPeriods[id] then linkedPeriods[id] = true; linkedCount = linkedCount + 1 end
                    if link.state == "verified-update" then verified = verified + 1
                    else partial = partial + 1 end
                end
            end
            for key in pairs(session.encounterLinks) do
                if encounterKeys[key] then bossOverlap = bossOverlap + 1 end
            end
        end
    end
    print("FC native summary [" .. recorderBuild .. "] | " .. title .. (visit and visit.truncated and " (latest 500 periods)" or ""))
    print(string.format("Meter sessions retained %d | with personal damage %d (%d duration differences) | healing %d | ability breakdowns %d",
        captured, damage, differentClock, healing, abilities))
    print(string.format("Personal combat periods %d | boss encounters %d (%d kills, %d wipes)", #rows, encounters, kills, wipes))
    print(string.format("Verified links: meter updates to periods %d | periods to encounters %d", verified, encounterRefs))
    print(string.format("Partial update links %d | boss overlaps (scope unverified) %d | unassociated sessions %d | evolving sessions %d",
        partial, bossOverlap, unassociated, evolving))
    print(string.format("Personal periods without a retained session link %d", #rows - linkedCount))
    if legacy > 0 then print("Legacy personal periods " .. legacy .. " | their totals are excluded from meter session counts.") end
    local labels = {}
    for reason in pairs(reasons) do labels[#labels + 1] = reason end
    table.sort(labels)
    for _, reason in ipairs(labels) do print(string.format("  %d | %s", reasons[reason], reason)) end
end

-- Group retained encounter events independently of meter session scope.
local function addBossAttempt(report, groups, attempt, outcome)
    local key = (attempt.id and "id:"..attempt.id or "name:"..(attempt.name or "?"))
        ..":"..tostring(attempt.difficulty or "?")
    local boss = groups[key]
    if not boss then
        boss = {id=attempt.id, name=attempt.name or "Unknown boss", difficulty=attempt.difficulty,
            pulls=0, kills=0, wipes=0, unknown=0}
        groups[key] = boss
        report.bosses[#report.bosses+1] = boss
    end
    boss.pulls = boss.pulls + 1
    boss[outcome] = boss[outcome] + 1
    if not attempt.start or not attempt.finish or attempt.finish <= attempt.start then return end
    local seconds = attempt.finish - attempt.start
    if outcome == "kills" then
        boss.fastestKill = math.min(boss.fastestKill or seconds, seconds)
    elseif outcome == "wipes" then
        boss.longestWipe = math.max(boss.longestWipe or seconds, seconds)
    end
end

function Engine:GetRaidSummary(guid, filter)
    if not guid then return end
    filter = filter or ""
    local db = storage()
    local function matches(name, id)
        return filter == "" or tostring(id) == filter or (name or ""):lower():find(filter,1,true)
    end
    local name, instanceID, selectedVisit
    for _, visit in ipairs(db.raidVisits or {}) do
        if visit.guid == guid and matches(visit.name,visit.id) then
            name, instanceID = visit.name,visit.instanceID
            if tostring(visit.id)==filter then selectedVisit=visit.id end
            break
        end
    end
    if not name then
        for _, encounter in ipairs(db.encounters) do
            local location = encounter.instance
            if encounter.guid==guid and location and location.kind=="raid" and matches(location.name,encounter.visitID) then
                name,instanceID=location.name,location.id
                break
            end
        end
    end
    if not name then return end
    local groups = {}
    local report = {name=name,visits={},attempts={},bosses={},sessions=0,readable=0,damage=0,healing=0,mixed=0,crossContext=0,
        unknownScope=0,unassociated=0,settled=0,evolving=0,clockDifferences=0,earlierReads=0,
        missingDamage={},kills=0,wipes=0,unknown=0,bossOnly=0,legacyVisits=false}
    local function sameRaid(location)
        return location and location.kind=="raid"
            and ((instanceID and location.id==instanceID) or (not instanceID and location.name==name))
    end
    for _, visit in ipairs(db.raidVisits or {}) do
        if visit.guid==guid and sameRaid({kind="raid",id=visit.instanceID,name=visit.name})
            and (not selectedVisit or selectedVisit==visit.id) then
            report.visits[#report.visits+1]={id=visit.id,enteredAt=visit.enteredAt,periods=#visit.periods,truncated=visit.truncated}
        end
    end
    for _, encounter in ipairs(db.encounters) do
        if encounter.guid==guid and sameRaid(encounter.instance) and (not selectedVisit or selectedVisit==encounter.visitID) then
            report.attempts[#report.attempts+1]=encounter
            report.legacyVisits=report.legacyVisits or not encounter.visitID
            local outcome = encounter.outcome=="success" and "kills" or encounter.outcome=="wipe" and "wipes" or "unknown"
            report[outcome]=report[outcome]+1
            addBossAttempt(report, groups, encounter, outcome)
        end
    end
    for _, session in ipairs(db.sessions) do
        if session.guid==guid and sameRaid(session.instance) and (not selectedVisit or selectedVisit==session.visitID) then
            report.sessions=report.sessions+1
            local hasPersonal = false
            for key in pairs(meterTypes) do if covers(session,key) then hasPersonal=true;break end end
            if hasPersonal then report.readable=report.readable+1 end
            if covers(session,"healing") then report.healing=report.healing+1 end
            if covers(session,"damage") then
                report.damage=report.damage+1
                local diagnostics=session.readDiagnostics and session.readDiagnostics.damage
                local archive=session.metrics.meterDuration and session.metrics.meterDuration.value
                local sample=session.metrics.damage.meterDuration
                if archive and sample and archive~=sample then report.clockDifferences=report.clockDifferences+1 end
                if diagnostics and diagnostics.state~="total readable" then report.earlierReads=report.earlierReads+1 end
            else
                local reason=session.damageRead or "unavailable"
                report.missingDamage[reason]=(report.missingDamage[reason] or 0)+1
            end
            if session.scope=="mixed" then report.mixed=report.mixed+1
            elseif session.scope=="cross-context" then report.crossContext=report.crossContext+1
            else report.unknownScope=report.unknownScope+1 end
            if session.association=="unassociated" then report.unassociated=report.unassociated+1 end
            local phase=session.phase=="settled" and "settled" or "evolving"
            report[phase]=report[phase]+1
        end
    end
    return report
end

local function printRaidSummary(filter)
    Engine:Reconcile()
    local report=Engine:GetRaidSummary(safe(call(UnitGUID,"player"),"string"),filter)
    if not report then print("FC native raid summary | No matching raid history."); return end
    print(("FC native raid summary [%s] | %s | visits retained %d"):format(recorderBuild,report.name,#report.visits))
    for _, visit in ipairs(report.visits) do
        print(("Visit #%d | %d personal periods retained%s"):format(visit.id,visit.periods,visit.truncated and " (truncated)" or ""))
    end
    if report.legacyVisits then print("Older attempts without visit IDs are listed under this raid instance.") end
    print(("Attempts %d | kills %d | wipes %d | unknown %d"):format(#report.attempts,report.kills,report.wipes,report.unknown))
    for _, boss in ipairs(report.bosses) do
        local kill = boss.fastestKill and (" | fastest kill %.1fs"):format(boss.fastestKill) or ""
        local wipe = boss.longestWipe and (" | longest wipe %.1fs"):format(boss.longestWipe) or ""
        print(("%s (difficulty %s) | pulls %d | kills %d | wipes %d | unknown %d%s%s")
            :format(boss.name, tostring(boss.difficulty or "?"), boss.pulls, boss.kills, boss.wipes, boss.unknown, kill, wipe))
    end
    for index=math.min(20,#report.attempts),1,-1 do
        local attempt=report.attempts[index]
        local seconds=attempt.start and attempt.finish and (" | %.3fs"):format(attempt.finish-attempt.start) or ""
        print(("  #%d %s | %s%s"):format(attempt.key,attempt.name or "Unknown boss",attempt.outcome or "unknown",seconds))
    end
    if #report.attempts>20 then print("Showing the latest 20 attempts.") end
    print(("Meter sessions %d | readable personal stats %d | damage %d | healing %d | verified boss-only %d")
        :format(report.sessions,report.readable,report.damage,report.healing,report.bossOnly))
    print(("Mixed %d | cross-context %d | scope unverified %d | unassociated %d")
        :format(report.mixed,report.crossContext,report.unknownScope,report.unassociated))
    print(("Settled %d | evolving %d | archive/snapshot duration differences %d | retained after unavailable reads %d")
        :format(report.settled,report.evolving,report.clockDifferences,report.earlierReads))
    for reason,count in pairs(report.missingDamage) do print(("  %d | damage %s"):format(count,reason)) end
end

local function printMeterSession(id)
    Engine:Reconcile()
    local guid = safe(call(UnitGUID, "player"), "string")
    for _, session in ipairs(storage().sessions) do
        if guid and session.guid == guid and (not id or session.meterID == id) then
            print(string.format("Meter session %s | %s | %s | %s | %s", session.key,
                session.instance.name or "unknown location", session.phase, session.association, session.scope))
            for _, key in ipairs({"meterDuration", "damage", "dps", "healing", "hps", "damageTaken", "interrupts", "dispels", "deaths"}) do
                local sample = session.metrics[key]
                local differs = sample.meterDuration and sample.meterDuration ~= session.metrics.meterDuration.value
                local rate=key=="dps" or key=="hps"
                local total=rate and session.metrics[key=="dps" and "damage" or "healing"]
                if rate and (differs or not sample.meterDuration or session.phase~="settled"
                    or total.meterDuration~=sample.meterDuration) then
                    print(key.." | withheld (clock or settlement unverified)")
                else
                    print(key .. " | " .. sample.status .. (sample.value ~= nil and (" | " .. tostring(sample.value)) or "")
                        .. (differs and (" | snapshot " .. sample.meterDuration .. "s; archive "
                            .. tostring(session.metrics.meterDuration.value) .. "s") or ""))
                end
            end
            print("Latest damage read: " .. (session.damageRead or "unavailable"))
            local diagnostics=session.readDiagnostics and session.readDiagnostics.damage
            if diagnostics then print(("Damage rows %d | source duration %s"):format(diagnostics.rows,
                describe(diagnostics.sourceDuration,diagnostics.durationState or "unknown"))) end
            if session.scope=="mixed" or session.scope=="cross-context" then
                print("Totals describe a mixed meter window. Do not use for an individual encounter or instance.")
            end
            for _, key in ipairs({"damage", "healing", "damageTaken", "interrupts", "dispels"}) do
                local sample = session.breakdowns[key]
                if sample.value then
                    print(key .. " abilities | " .. sample.status .. " | " .. #sample.value)
                end
            end
            return
        end
    end
    print("No corresponding native meter session retained.")
end

-- Only compare neighboring observed successes. No inference about GCDs or targets.
function Engine:GetCastReview(record)
    local samples = record and record.observations
    local casts = samples and samples.casts and samples.casts.value
    if type(casts) ~= "table" then return end
    local report = {count=0, spells={}, truncated=samples.truncated}
    local byID, previous = {}
    for _, cast in ipairs(casts) do
        local id = safe(cast.spellID, "number")
        local at = safe(cast.time, "number")
        if id and id > 0 and at and at >= 0 then
            local spell = byID[id]
            if not spell then
                spell = {id=id, count=0, first=at}
                byID[id] = spell
                report.spells[#report.spells+1] = spell
            end
            spell.count = spell.count + 1
            spell.last = at
            report.count = report.count + 1
            if previous and at > previous.time and (not report.gap or at-previous.time > report.gap.seconds) then
                report.gap = {first=previous, last=cast, seconds=at-previous.time}
            end
            previous = cast
        else
            previous = nil
        end
    end
    table.sort(report.spells, function(a,b)
        if a.count == b.count then return a.id < b.id end
        return a.count > b.count
    end)
    if report.count > 0 then return report end
end

local function castLabel(id)
    local name = safe(call(C_Spell and C_Spell.GetSpellName or GetSpellInfo, id), "string")
    return name or ("Spell #"..id)
end

local function printCoaching(record, review, print)
    local samples = record.observations or {}
    local spells, seen, windows, resources = {}, {}, {}, {}
    local untyped,missingMaximum=0,0
    for _, spell in ipairs(review and review.spells or {}) do spells[spell.id] = spell end
    local shown = 0
    for _, cd in ipairs(samples.cooldowns and samples.cooldowns.value or {}) do
        local id = cd.spellID
        local spell = spells[id]
        if spell and not seen[id] and cd.duration and cd.duration > 1.5 then
            seen[id] = true
            local timing = ("first %.1fs"):format(spell.first)
            if spell.count > 1 then timing = timing .. (", last %.1fs"):format(spell.last) end
            print(("Cooldown | %s x%d | sampled duration %.1fs | %s")
                :format(castLabel(id), spell.count, cd.duration, timing))
            shown = shown + 1
            if shown == 3 then break end
        end
    end
    if shown == 0 then print("No successful casts matched a readable cooldown over 1.5s.") end
    local longest
    for _, window in ipairs(samples.buffs and samples.buffs.value or {}) do
        local id = window.spellID
        windows[id] = (windows[id] or 0) + window.finish - window.time
        if not longest or windows[id] > windows[longest] then longest = id end
    end
    if longest then
        local overlap=0
        for _, cast in ipairs(samples.casts and samples.casts.value or {}) do
            for _, window in ipairs(samples.buffs.value) do
                if window.spellID==longest and cast.time>=window.time and cast.time<window.finish then
                    overlap=overlap+1; break
                end
            end
        end
        print(("Buff | %s | %.1fs across closed visibility intervals | "..overlap.." casts in those intervals")
            :format(castLabel(longest), windows[longest]))
    else
        local first=samples.buffSightings and samples.buffSightings[1]
        if first then print(("%d buff sightings | %s at %.1fs | no closed interval"):format(
            #samples.buffSightings,castLabel(first.spellID),first.time))
        else print("Buff uptime unavailable | no closed visibility intervals.") end
    end
    for _, sample in ipairs(samples.resources and samples.resources.value or {}) do
        local id, power, maximum = sample.powerType, sample.power, sample.maximum
        if type(id)~="number" then untyped=untyped+1
        elseif type(maximum)~="number" or maximum<=0 then missingMaximum=missingMaximum+1 end
        if type(id) == "number" and id >= 0 and type(maximum) == "number" and maximum > 0
            and type(power) == "number" and power >= 0 and power <= maximum then
            local pct = 100.0 * power / maximum
            local range = resources[id] or {low=pct, high=pct, count=0}
            resources[id] = range
            range.low, range.high = math.min(range.low,pct), math.max(range.high,pct)
            range.count = range.count + 1
            if power == maximum then range.full = sample.time end
        end
    end
    if not next(resources) then print("Resource samples unavailable for percentage analysis.") end
    if untyped+missingMaximum>0 then
        print(("Raw readings | unknown type %d | missing or invalid maximum %d"):format(untyped,missingMaximum))
    end
    for id, range in pairs(resources) do
        local label = ({[0]="Mana","Rage","Focus","Energy"})[id] or ("Power "..id)
        local prompt = range.full and (" Full at %.1fs."):format(range.full) or ""
        if range.full then
            for _,cast in ipairs(samples.casts and samples.casts.value or {}) do
                if cast.time>range.full then
                    prompt=prompt..(" Next observed cast: %s after %.1fs."):format(castLabel(cast.spellID),cast.time-range.full)
                    break
                end
            end
        end
        print(("%s | %d samples | %.1f%% to %.1f%%.%s"):format(label, range.count, range.low, range.high, prompt))
    end
    local api=samples.apiStatus
    if api then
        print(("API | type %s | power %s | max %s | helpful %s | buff ID %s%s"):format(
            api.powerType or "not sampled", api.power or "not sampled", api.maximum or "not sampled",
            api.HELPFUL or "not sampled",api.buffID or "not sampled",api.incomplete and " | incomplete scan" or ""))
    else print("API diagnostics not recorded.") end
    local gap=review and review.gap
    if gap and gap.last.sincePrevious then
        print(("%.1fs between %s and %s | %s"):format(gap.seconds,castLabel(gap.first.spellID),
            castLabel(gap.last.spellID),gap.last.sincePrevious))
    end
end

local function translated(label)
    return FC.Text and FC:Text(label) or label
end

local function ranking(values)
    local ids,labels={},{}
    for id in pairs(values) do ids[#ids+1]=id end
    table.sort(ids,function(a,b)
        if values[a]==values[b] then return a<b end
        return values[a]>values[b]
    end)
    for i=1,math.min(4,#ids) do
        local id=ids[i]
        labels[i]=castLabel(id).." "..values[id]
    end
    return #labels>0 and table.concat(labels,"   /   ") or translated("No samples")
end

function Engine:AnalysisLines(report,scope,index)
    local lines={}
    local function add(label,...)
        lines[#lines+1]=translated(label):format(...)
    end
    local group=report[scope]
    if scope=="sessions" then
        local session=group[index]
        if not session then return {translated("No retained sessions")} end
        local damage=session.metrics.damage
        add("Meter %s  |  %s  |  %s",session.key,session.phase,session.scope)
        add("Archive %ss  |  Damage snapshot %ss",tostring(session.metrics.meterDuration.value or "?"),
            tostring(damage.meterDuration or "?"))
        local last=session.readDiagnostics and session.readDiagnostics.damage
        add("Latest source %ss  |  Previous snapshot %ss",tostring(last and last.sourceDuration or "?"),
            tostring(damage.previousDuration or "?"))
        add("Personal damage %s  |  Linked periods %d",tostring(damage.value or "?"),session.periodCount or 0)
        local ids={}
        for id in pairs(session.periodLinks or {}) do ids[#ids+1]="#"..id end
        table.sort(ids)
        if #ids>0 then add("Update links only  |  %s",table.concat(ids,", ")) end
        local totals={}
        local breakdown=session.breakdowns.damage
        for _,spell in ipairs(breakdown and breakdown.value or {}) do
            totals[spell.spellID]=(totals[spell.spellID] or 0)+spell.amount
        end
        add("Ability damage (%s)  |  %s",breakdown and breakdown.status or "?",ranking(totals))
        add("Rates are omitted. Archive and snapshot clocks are independent.")
        return lines
    elseif scope=="overall" then
        add("Retained personal damage %s  |  %d/%d sessions readable",tostring(report.damage or "?"),report.readable,#report.sessions)
        add("%d evolving  |  %d shared  |  %d excluded  |  %d bosses",report.evolving,report.shared,report.excluded,#report.bosses)
        add("Healing %s (%d sessions)  |  Damage taken %s (%d sessions)",tostring(report.healing or "?"),
            report.healingReads,tostring(report.taken or "?"),report.takenReads)
        add("Clock differences %d  |  Unknown %d  |  Earlier reads %d  |  No combined DPS",
            report.differences,report.unknownClocks,report.stale)
        add("Ability damage (%d breakdowns)  |  %s",report.breakdowns,ranking(report.abilities))
    elseif scope=="trash" then
        add("Periods without encounter links. Unmarked bosses may be included.")
        add("Damage %s across %d linked non-boss meter candidates",tostring(group.damage or "?"),group.links or 0)
    else
        group=group[index]
        if not group then return {translated("No retained entries")} end
        local timing=group.encounter or group.diagnostic
        local seconds=timing.start and timing.finish and timing.finish>timing.start and ("%.1fs"):format(timing.finish-timing.start)
        add("%s  |  %s  |  %s",group.name,timing.outcome or group.scope or "?",seconds or "?")
        add("%d meter links. Damage is not assigned to this window.",group.links or 0)
        if group.encounter then add("Casts cover linked personal periods, including possible time outside the boss fight.") end
    end
    add("Periods %d  |  Usage retained %d  |  Recorder limits %d",group.periods,group.detailed,group.limited)
    add("Periods with buff evidence %d  |  Resource evidence %d",group.buffs,group.power)
    if group.detailed==0 then
        add("Cast and cooldown observations unavailable for this selection.")
        return lines
    end
    add("Observed casts (%d)  |  %s",group.casts,ranking(group.counts))
    add("Casts with cooldown samples  |  %s",ranking(group.cooldowns))
    if group.record then
        printCoaching(group.record,self:GetCastReview(group.record),function(line) lines[#lines+1]=line end)
    end
    return lines
end

function Engine:DungeonVisits()
    local guid=safe(call(UnitGUID,"player"),"string")
    local visits={}
    for _,v in ipairs(storage().visits or {}) do
        if guid and v.guid==guid then visits[#visits+1]=v end
    end
    return visits
end

local function printCastReview(id, coach)
    local guid = safe(call(UnitGUID, "player"), "string")
    for _, record in ipairs(storage().records) do
        if guid and record.guid == guid and (not id or record.id == id) then
            local review = Engine:GetCastReview(record)
            if coach then
                print(("FC | Personal period #%d%s"):format(record.id,
                    record.observations and record.observations.truncated and " (recorder limit reached)" or ""))
                printCoaching(record, review, print)
                return
            end
            if not review then print("FC | No readable successful casts for this period."); return end
            print(("FC | Personal period #%d | %d observed successes | partial%s")
                :format(record.id, review.count, review.truncated and " (recorder limit reached)" or ""))
            for i=1,math.min(5,#review.spells) do
                local spell = review.spells[i]
                print(("  %s x%d"):format(castLabel(spell.id),spell.count))
            end
            local gap = review.gap
            if gap then
                print(("Longest interval %.1fs | %.1fs %s to %.1fs %s"):format(gap.seconds,
                    gap.first.time,castLabel(gap.first.spellID),gap.last.time,castLabel(gap.last.spellID)))
                if gap.last.sincePrevious then print("Observed between casts: "..gap.last.sincePrevious) end
                -- The interval alone does not establish inactivity.
            end
            return
        end
    end
    print("FC | No matching personal combat period for this character.")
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
SLASH_FOREVERCOACHINGNATIVERAID1 = "/fcnativeraid"
SlashCmdList.FOREVERCOACHINGNATIVERAID = function(command) printRaidSummary(commandText(command)) end

SlashCmdList.FOREVERCOACHINGNATIVE = function(command)
    command = commandText(command)
    if command=="health" then
        local h,loc,r=health(),instance(),FC.FightRecorder
        print("FC "..recorderBuild.." | "..(loc.name or "?").." ("..(loc.kind or "?")..") | player "..(playerGUID() and "known" or "missing")
            .." | recorder "..(r and (r.active and "active" or "idle") or "missing").." | visit "..tostring(Engine.visit and Engine.visit.id))
        for _,list in ipairs({registered,r and r.registered or {}}) do
            for name,ok in pairs(list) do if not ok then print("Unregistered: "..name) end end
        end
        print("World "..tostring(h.world).." | begin "..tostring(h.lastBegin).." | last period "..tostring(h.lastPeriod).." at "..tostring(h.lastSaved).." | encounter "..tostring(h.lastEncounter))
        print("Last raid #"..tostring(h.lastRaid).." | last logout event "..tostring(h.logout).." | meter "..tostring(Engine.lastArchiveState))
        print("Failures "..(h.failures or 0).." | "..(h.lastFailure or "none").." at "..tostring(h.failedAt).." "..(h.detail or ""))
        print("In-memory status only. Use /reload out of combat or log out normally to persist recordings.")
        return
    end
    local coachID = command:match("^coach (%d+)$")
    if command == "coach" or coachID then printCastReview(tonumber(coachID), true); return end
    if command == "casts" then printCastReview(); return end
    local periodID = command:match("^casts (%d+)$")
    if periodID then printCastReview(tonumber(periodID)); return end
    if command == "summary" then printSummary(); return end
    if command == "summary dungeon" then printSummary(""); return end
    if command == "summary raid" then printRaidSummary(""); return end
    local raidFilter=command:match("^summary raid%s+(.+)$")
    if raidFilter then printRaidSummary(raidFilter); return end
    if command == "session" then printMeterSession(); return end
    local id = command:match("^session (%d+)$")
    if id then printMeterSession(tonumber(id)); return end
    local filter = command:match("^summary dungeon%s+(.+)$")
    if filter then printSummary(filter); return end
    if command ~= "" then
        print("FC native [" .. recorderBuild .. "] | Use /fcnative health, /fcnative coach [period ID], /fcnative casts [period ID], /fcnative summary, /fcnativedungeon, /fcnativeraid [name or visit ID], or /fcnative session [ID].")
        return
    end
    print("ForeverCoaching native combat [" .. recorderBuild .. "] | session event: " .. tostring(registered.DAMAGE_METER_COMBAT_SESSION_UPDATED)
        .. " | archive API: " .. tostring(C_DamageMeter and C_DamageMeter.GetAvailableCombatSessions ~= nil or false))
    local record = Engine:GetLatest()
    if not record then print("No native combat record for this character."); return end
    print(string.format("Personal combat period %d | %s | %s | %.1fs", record.id, record.scope,
        record.instance.name or "unknown location", record.finish - record.start))
    print("Cast breakdown: /fcnative casts " .. record.id)
    print("Personal coaching: /fcnative coach " .. record.id)
    for _, encounter in ipairs(storage().encounters) do
        for _, key in ipairs(record.encounterKeys or {}) do
            if key == encounter.key then
                print("Encounter: " .. (encounter.name or tostring(encounter.id)) .. " / " .. encounter.outcome)
            end
        end
    end
    if record.meterState then
        print("Legacy meter result: " .. record.meterState .. (record.meterReason and (" | " .. record.meterReason) or ""))
    else
        local links = 0
        for _, session in ipairs(storage().sessions) do
            if session.periodLinks[record.id] then links = links + 1 end
        end
        print("Meter IDs observed: " .. #(record.meterEvents or {}) .. " | retained session links: " .. links
            .. " | /fcnative session for saved statistics")
    end
    for _, key in ipairs({ "casts", "resources", "cooldowns" }) do
        local sample = record.observations and record.observations[key]
        if sample then print(key .. " | " .. sample.status .. (sample.value and (" | " .. #sample.value) or "")) end
    end
end
