local FC = ForeverCoaching
local Gear = {}
FC.JourneyGear = Gear

local function safe(value, kind)
    if issecretvalue and issecretvalue(value) then return nil end
    if type(value) == kind then return value end
end

function Gear:Evaluate()
    local api = _G.SimGearForeverAPI
    if type(api) ~= "table" or api.journeyGearVersion ~= 1 or type(api.GetJourneyGearEvaluation) ~= "function" then
        return {state="unavailable"}
    end
    local coach = FC.EncounterCoach
    local spec = coach and coach.GetCombatContext and coach:GetCombatContext()
    local guid = safe(UnitGUID("player"), "string")
    local level = safe(UnitLevel("player"), "number")
    if not guid or not level or not spec or spec.identitySource ~= "detected" or not GetInventoryItemLink then
        return {state="unavailable"}
    end

    -- Slot IDs 1–18, excluding shirt (4). Tabards are slot 19.
    -- The companion determines which weapons and slots apply to the outfit.
    local equipped = {}
    for slot = 1,18 do
        if slot ~= 4 then
            local link = GetInventoryItemLink("player", slot)
            if issecretvalue and issecretvalue(link) then return {state="unavailable"} end
            local id = GetInventoryItemID and GetInventoryItemID("player", slot)
            if issecretvalue and issecretvalue(id) then return {state="unavailable"} end
            if id and not link then return {state="pending"} end
            equipped[slot] = link or false
        end
    end
    local requestedItems = {}
    for slot, link in pairs(equipped) do requestedItems[slot] = link end
    local request = { guid=guid, level=level, class=spec.class, spec=spec.spec, role=spec.role, equipped=requestedItems }
    local ok, response = pcall(api.GetJourneyGearEvaluation, request)
    if not ok or not safe(response, "table") then return {state="unavailable"} end
    if response.state == "pending" then return {state="pending"} end
    local evaluated = response.context
    if response.state ~= "ready" or not evaluated or evaluated.guid ~= guid or evaluated.level ~= level
        or evaluated.class ~= spec.class or evaluated.spec ~= spec.spec or evaluated.role ~= spec.role
        or type(evaluated.equipped) ~= "table" then return {state="unavailable"} end
    for slot, link in pairs(equipped) do
        if evaluated.equipped[slot] ~= link then return {state="pending"} end
    end

    local current = type(response.current) == "table" and response.current
    local best = level == 60 and type(response.bestAt60) == "table" and response.bestAt60
    local model = {state="ready", level=level, currentState=current and current.state or "unavailable",
        bestState=best and best.state or "unavailable"}
    model.stats = model.currentState == "ready" and current.validOutfit == true and current.isBestKnownOutfit == true
    if model.bestState ~= "ready" then return model end
    model.absolute = best.validOutfit == true and best.isBestKnownOutfit == true
    if model.absolute then model.almost = true end
    local slots, seen = best.slots, {}
    if type(slots) ~= "table" or #slots == 0 then return model end
    local total, qualified, missing = 0, 0, {}
    for _, slot in ipairs(slots) do
        if type(slot) ~= "table" or equipped[slot.slotID] == nil or seen[slot.slotID]
            or type(slot.applicable) ~= "boolean" then return model end
        seen[slot.slotID] = true
        if slot.applicable then
            if type(slot.label) ~= "string" or type(slot.qualifies) ~= "boolean" then return model end
            total = total + 1
            if slot.qualifies and equipped[slot.slotID] and type(slot.rank) == "number"
                and slot.rank % 1 == 0 and slot.rank >= 1 and slot.rank <= 3 then
                qualified = qualified + 1
            else
                missing[#missing + 1] = slot.label
            end
        end
    end
    for slotID in pairs(equipped) do if not seen[slotID] then return model end end
    if total > 0 then
        model.progress = {qualified=qualified,total=total,missing=missing}
        model.almost = model.absolute or (best.validOutfit == true and qualified == total)
    end
    return model
end
