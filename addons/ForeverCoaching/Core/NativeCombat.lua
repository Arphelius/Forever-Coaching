local FC = ForeverCoaching or {}
ForeverCoaching = FC
local Engine = { keep = 40, observationLimit = 400, breakdownLimit = 200 }
FC.NativeCombat = Engine

local function safe(value, kind)
    if issecretvalue and issecretvalue(value) then return nil end
    if type(value) ~= kind then return nil end
    if kind == "number" and (value ~= value or math.abs(value) == math.huge) then return nil end
    return value
end

local function call(api, ...)
    if not api then return nil end
    local ok, value = pcall(api, ...)
    if ok then return value end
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

local function sessions()
    local rows = safe(call(C_DamageMeter and C_DamageMeter.GetAvailableCombatSessions), "table")
    if not rows then return nil end
    local ids = {}
    for _, row in ipairs(rows) do
        row = safe(row, "table")
        local id = row and safe(row.sessionID, "number")
        if not id then return nil end
        if id > 0 then ids[id] = { duration = safe(row.durationSeconds, "number") } end
    end
    return ids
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
        local candidate
        local current = sessions() or {}
        for id in pairs(current) do
            if not pending.baseline[id] then
                if candidate then
                    record.meterState = "ambiguous"
                    self.pending = nil
                    return
                end
                candidate = id
            end
        end
        record.meterID = candidate
        if candidate then
            merge(record.metrics, "meterDuration", metric(current[candidate].duration, "meter"))
        end
    end
    if record.meterID then
        self:ReadMeter(record)
        record.meterState = "matched"
    elseif final then
        record.meterState = "session-unavailable"
    end
    if final then self.pending = nil end
end

function Engine:Begin(fight)
    if not self.active then self:Reconcile() end
    local baseline = sessions()
    local previous = self.pending and self.pending.record
    local unresolved = previous and not previous.meterID
    local ambiguous = unresolved or (self.quarantineUntil and GetTime() < self.quarantineUntil)
    if unresolved then previous.meterState = "ambiguous" end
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
        fight = fight, baseline = not ambiguous and baseline or nil,
        meterState = ambiguous and "ambiguous" or (baseline and "pending" or "baseline-unavailable"),
        instance = observed, guid = safe(call(UnitGUID, "player"), "string"),
        encounter = self.encounter, class = fight.class or class,
    }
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
    if active.meterState == "ambiguous" then self.quarantineUntil = fight.ended + 8 end
    if not active.baseline then return end
    local pending = { record = record, baseline = active.baseline }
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
    if self.active then self.active.encounter = self.encounter end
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
    "ENCOUNTER_START", "ENCOUNTER_END", "PLAYER_ENTERING_WORLD", "DAMAGE_METER_RESET",
    "DAMAGE_METER_COMBAT_SESSION_UPDATED", "DAMAGE_METER_CURRENT_SESSION_UPDATED",
}) do
    registered[event] = pcall(events.RegisterEvent, events, event)
end
events:SetScript("OnEvent", function(_, event, ...)
    if event == "ENCOUNTER_START" then
        Engine:EncounterStart(...)
    elseif event == "ENCOUNTER_END" then
        Engine:EncounterEnd(...)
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
        Engine.quarantineUntil = nil
    else
        local id = safe(select(2, ...), "number")
        local pending = Engine.pending
        local matchedID = pending and pending.record.meterID
        if pending and ((event == "DAMAGE_METER_COMBAT_SESSION_UPDATED" and id ~= 0 and (not matchedID or id == matchedID))
            or (event == "DAMAGE_METER_CURRENT_SESSION_UPDATED" and not matchedID)) then
            Engine:Reconcile()
        end
    end
end)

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
