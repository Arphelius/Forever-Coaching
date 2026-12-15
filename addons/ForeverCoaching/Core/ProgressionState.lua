local FC = ForeverCoaching
local State = {}
FC.ProgressionState = State

local function number(value)
    if type(value) == "number" and value >= 0 and value < math.huge then return value end
end

-- A snapshot lasts for one roadmap evaluation. Missing API data is cached
-- separately from readable false or zero values.
local function cache(resolve)
    local entries, unknown = {}, {}
    return function(id)
        if id == nil then return end
        if entries[id] == nil then
            local value = resolve(id)
            if value == nil then entries[id] = unknown else entries[id] = value end
        end
        if entries[id] ~= unknown then return entries[id] end
    end
end

function State.Capture(read, level, context)
    local _, race = read(UnitRace, "player")
    local _, class = read(UnitClass, "player")
    local quests = C_QuestLog
    return {
        level = level, class = class or context and context.class,
        race = race, faction = read(UnitFactionGroup, "player"),
        specialization = context and context.tree, role = context and context.role,
        gold = number(read(GetMoney)),
        quest = cache(function(id)
            local completed = read(quests and quests.IsQuestFlaggedCompleted, id)
            local index = number(read(quests and quests.GetLogIndexForQuestID, id))
            local active = index ~= nil and index > 0
            return {
                state = completed == true and "complete" or completed == false and "incomplete" or "unknown",
                active = active,
                ready = active and read(quests.IsComplete, id) == true,
                objectives = active and read(quests.GetQuestObjectives, id) or nil,
            }
        end),
        currency = cache(function(id)
            local data = read(C_CurrencyInfo and C_CurrencyInfo.GetCurrencyInfo, id)
            if type(data) ~= "table" then return end
            local amount, cap = read(function() return data.quantity, data.maxQuantity end)
            amount, cap = number(amount), number(cap)
            if amount then return {amount = amount, cap = cap} end
        end),
        owned = cache(function(id)
            return number(read(C_Item and C_Item.GetItemCount or GetItemCount, id, true))
        end),
        slot = cache(function(id)
            if type(GetInventoryItemID) ~= "function" then return end
            return read(function()
                local item = GetInventoryItemID("player", id)
                if issecretvalue and issecretvalue(item) then return end
                if item == nil then return {empty = true} end
                if number(item) and item > 0 then return {item = item} end
            end)
        end),
        reputation = cache(function(id)
            local data = read(C_Reputation and C_Reputation.GetFactionDataByID, id)
            if type(data) ~= "table" then return end
            local standing, current, low, high = read(function()
                return data.reaction, data.currentStanding, data.currentReactionThreshold, data.nextReactionThreshold
            end)
            if number(standing) and standing >= 1 and standing <= 8 then
                return {standing = standing, current = current, low = low, high = high}
            end
        end),
        account = {legacy = "unknown"},
    }
end

function State.Funding(currency, cost, owned, eligible)
    if owned and owned > 0 then return "complete" end
    if eligible == false then return "not_applicable" end
    if owned ~= 0 or eligible ~= true or not currency or not number(cost) or cost == 0 then return "unknown" end
    if currency.amount >= cost then return "purchase", 0 end
    if currency.cap and currency.cap > 0 and currency.amount >= currency.cap then return "capped", cost - currency.amount end
    return "earn", cost - currency.amount
end

-- A curated empty-slot target cannot justify replacing an equipped item.
function State.EquipmentTarget(character, target)
    if target.level and character.level < target.level then return "level" end
    local owned = character.owned(target.id)
    if owned and owned > 0 then return "owned" end
    for _, slotID in ipairs(target.slots) do
        local slot = character.slot(slotID)
        if slot and slot.item == target.id then return "equipped" end
    end
    if owned == nil then return "ownership unavailable" end
    if target.conflicts then
        for _, slotID in ipairs(target.slots) do
            local slot = character.slot(slotID)
            if not slot then return "conflicting slot unavailable" end
            if slot.item and target.conflicts[slot.item] then return "unique-equipped conflict" end
        end
    end
    local readable = false
    for _, slotID in ipairs(target.slots) do
        local slot = character.slot(slotID)
        if slot and slot.empty then return "needed" end
        readable = readable or slot ~= nil
    end
    return readable and "replacement comparison unavailable" or "slot unavailable"
end

-- Targets must arrive in priority order. A target with alternative paths
-- reserves currency only once, and mutually exclusive targets share a group.
function State.CurrencyBudget(character, targets, currencyID)
    local currency = character.currency(currencyID)
    local budget = {balance = currency and currency.amount, required = 0, entries = {}}
    local seen, groups = {}, {}
    for _, target in ipairs(targets) do
        if target.currency == currencyID and number(target.cost) and target.cost > 0
            and not seen[target.id] and not (target.group and groups[target.group])
            and State.EquipmentTarget(character, target) == "needed" then
            seen[target.id] = true
            if target.group then groups[target.group] = true end
            local spendable = currency and math.max(0, currency.amount - budget.required)
            local state, remaining = State.Funding(
                spendable and {amount=spendable, cap=currency.cap}, target.cost, 0, true)
            budget.entries[target.id] = {state=state, remaining=remaining}
            budget.required = budget.required + target.cost
        end
    end
    if budget.balance then budget.remaining = math.max(0, budget.required - budget.balance) end
    budget.surplus = budget.balance and math.max(0,budget.balance-budget.required)
    return budget
end
