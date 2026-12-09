local FC = ForeverCoaching
local Advisor = {}
FC.CharacterAdvisor = Advisor

local function read(api, ...)
    if type(api) ~= "function" then return end
    local ok, a, b, c, d, e = pcall(api, ...)
    if not ok then return end
    for _, value in pairs({a, b, c, d, e}) do
        if issecretvalue and issecretvalue(value) then return end
    end
    return a, b, c, d, e
end

local function action(title, detail, status, destination)
    return {title, detail, nil, status, destination=destination}
end

-- A zero in the permanent-enchant field is different from an unreadable link.
function Advisor:PermanentEnchant(link)
    if type(link) ~= "string" then return end
    local field = link:match("|Hitem:%d+:(%d*):")
    if field then return tonumber(field) or 0 end
end

local healingPotions = {118, 858, 929, 1710, 3928, 13446}
local requested = {}
local function countHealingPotions(level)
    local info = C_Item and C_Item.GetItemInfo or GetItemInfo
    local count = C_Item and C_Item.GetItemCount or GetItemCount
    local total = 0
    for _, id in ipairs(healingPotions) do
        local _, _, _, _, required = read(info, id)
        if type(required) ~= "number" then
            if not requested[id] then
                requested[id] = true
                read(C_Item and C_Item.RequestLoadItemDataByID, id)
            end
            return
        end
        if level >= required then
            local amount = read(count, id, false, false, false)
            if type(amount) ~= "number" then return end
            total = total + amount
        end
    end
    return total
end

function Advisor:TrainingActions(class)
    local rows = {}
    if not self.trainerOpen then return rows end
    local catalog = FC.ForeverSpellCatalog and FC.ForeverSpellCatalog.classes and FC.ForeverSpellCatalog.classes[class]
    local count = read(GetNumTrainerServices)
    if not catalog or type(count) ~= "number" or count < 1 then return rows end
    local classSpells = {}
    for name, spell in pairs(catalog.spells) do
        classSpells[name] = name
        for _, id in ipairs(spell.ids or {}) do
            local localized = read(C_Spell and C_Spell.GetSpellName or GetSpellInfo, id)
            if localized then classSpells[localized] = name end
        end
    end
    for index = 1, count do
        local name, state, _, _, rank = read(GetTrainerServiceInfo, index)
        if state == "available" and name and classSpells[name] then
            local spell = classSpells[name]
            local label = type(rank) == "string" and rank ~= "" and spell.." ("..rank..")" or spell
            rows[#rows + 1] = action("Train an ability or rank", label, "At this trainer", {tab="Learn", spell=spell})
        end
    end
    return rows
end

function Advisor:GetActions(level, context, learned)
    local rows = self:TrainingActions(context and context.class)
    if type(level) ~= "number" or level < 1 then return rows end

    local chest = read(GetInventoryItemLink, "player", 5)
    if level >= 10 and self:PermanentEnchant(chest) == 0 then
        rows[#rows + 1] = action("Enchant your chest",
            "This chest has no permanent enchant. Consider a Stamina chest enchant for survivability.",
            "Equipment", {tab="Gear"})
    end
    local potions = countHealingPotions(level)
    if potions ~= nil and potions < 3 then
        rows[#rows + 1] = action("Stock up on healing potions",
            ("%d / %d standard healing potions in your bags."):format(potions, 3),
            "Preparation", {tab="Professions", professionView="preparation"})
    end

    local dungeon = FC:GetDungeonsForLevel(level)[1]
    if dungeon then
        local range = FC.DungeonLevels[dungeon.key]
        rows[#rows + 1] = action("Find a dungeon for your level",
            ("%s / %d–%d"):format(dungeon.name, range[1], range[2]), "Dungeon",
            {tab="Rotation", dungeon=dungeon.key})
    end
    if context and context.class and context.tree and FC.ProfessionGuide then
        local profession
        for _, entry in ipairs(learned or {}) do
            if entry.rank < 300 then profession = entry; break end
        end
        if profession then
            rows[#rows + 1] = action("Continue your profession",
                ("%s / %d / 300"):format(profession.name, profession.rank),
                "Profession", {tab="Professions", profession=profession.name})
        elseif #(learned or {}) < 2 then
            local guide = FC.ProfessionGuide:ForBuild(context.class, context, level < 60 and "leveling" or "dungeons",
                {treeIndex=context.tree, spec=context.spec})
            local known = learned and learned[1] and learned[1].name
            for _, entry in ipairs(guide.rankings or {}) do
                if entry.value ~= known then
                    rows[#rows + 1] = action("Explore a profession for your spec",
                        entry.value.." / "..(guide.spec or context.class),
                        "Profession", {tab="Professions", profession=entry.value})
                    break
                end
            end
        end
    end
    rows[#rows + 1] = action("Compare your equipment",
        "Open Gear for stat priorities and the SimGearForever equipment comparison.",
        "Equipment", {tab="Gear", simGear="gear"})
    return rows
end

Advisor.events = {"SPELLS_CHANGED", "TRAINER_SHOW", "TRAINER_UPDATE", "TRAINER_CLOSED", "PLAYER_EQUIPMENT_CHANGED",
    "BAG_UPDATE_DELAYED", "GET_ITEM_INFO_RECEIVED", "SKILL_LINES_CHANGED", "PLAYER_TALENT_UPDATE"}
local trainer = CreateFrame("Frame")
for _, event in ipairs({"TRAINER_SHOW", "TRAINER_CLOSED"}) do pcall(trainer.RegisterEvent, trainer, event) end
trainer:SetScript("OnEvent", function(_, event) Advisor.trainerOpen = event == "TRAINER_SHOW" end)
