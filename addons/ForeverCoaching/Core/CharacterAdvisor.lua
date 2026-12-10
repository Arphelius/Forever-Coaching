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

local actionStyles = {
    Learn={"Character", "INV_Misc_Book_11", "View ability", 1},
    Gear={"Gear", "INV_Chest_Chain_05", "Open Gear", 5},
    Rotation={"Progression", "INV_Misc_Map_01", "View dungeon", 6},
    Professions={"Progression", "Trade_Engineering", "View profession guide", 7},
}
local function action(title, detail, status, destination)
    local style = actionStyles[destination.tab]
    return {title, detail, nil, status, "Interface\\Icons\\"..style[2],
        destination=destination, group=style[1], button=style[3], priority=style[4]}
end

-- A zero in the permanent-enchant field is different from an unreadable link.
function Advisor:PermanentEnchant(link)
    if type(link) ~= "string" then return end
    local field = link:match("|Hitem:%d+:(%d*):")
    if field then return tonumber(field) or 0 end
end

local healingPotions = {118, 858, 929, 1710, 3928, 13446}
local manaPotions = {2455, 3385, 3827, 6149, 13443, 13444}
local requested = {}
local function countPotions(level, items)
    local info = C_Item and C_Item.GetItemInfo or GetItemInfo
    local count = C_Item and C_Item.GetItemCount or GetItemCount
    local total, eligible = 0, false
    for _, id in ipairs(items) do
        local _, _, _, _, required = read(info, id)
        if type(required) ~= "number" then
            if not requested[id] then
                requested[id] = true
                read(C_Item and C_Item.RequestLoadItemDataByID, id)
            end
            return
        end
        if level >= required then
            eligible = true
            local amount = read(count, id, false, false, false)
            if type(amount) ~= "number" then return end
            total = total + amount
        end
    end
    if eligible then return total end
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
        local recommendation = "Enchant Chest - Inferior Stamina is a budget option for leveling gear."
        if level >= 60 then
            recommendation = context and context.role == "tank" and "Consider Enchant Chest - Major Stamina for your tank set."
                or "Consider Enchant Chest - Greater Stats for a chest piece you plan to keep."
        end
        rows[#rows + 1] = action("Enchant your chest",
            recommendation,
            "Equipment", {tab="Gear"})
        rows[#rows].priority = 3
    end
    local potionChecks = {{"healing", healingPotions, "INV_Potion_54"}}
    if context and context.powerType == 0 then
        potionChecks[2] = {"mana", manaPotions, "INV_Potion_76"}
    end
    for _, check in ipairs(potionChecks) do
        local count = countPotions(level, check[2])
        if count and count < 3 then
            local row = action(check[1] == "mana" and "Stock up on mana potions" or "Stock up on healing potions",
                ("%d / 3 usable standard potions of this type in your bags."):format(count),
                "Preparation", {tab="Professions", professionView="preparation", goal=level < 60 and "leveling" or "dungeons"})
            row[5], row.group, row.button, row.priority = "Interface\\Icons\\"..check[3], "Character", "View preparation", 2
            rows[#rows+1] = row
        end
    end

    for index, dungeon in ipairs(FC:GetDungeonsForLevel(level)) do
        if index > 3 then break end
        local range = FC.DungeonLevels[dungeon.key]
        rows[#rows + 1] = action(index == 1 and "Find a dungeon for your level" or dungeon.name,
            ("%s / Level %d–%d"):format(dungeon.name, range[1], range[2]), "Dungeon",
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
            local row = rows[#rows]
            row.progress = profession.rank / 300
            if profession.icon then row[5] = "Interface\\Icons\\"..profession.icon end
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
    for index, row in ipairs(rows) do row.order = index end
    table.sort(rows, function(a, b)
        if a.priority == b.priority then return a.order < b.order end
        return a.priority < b.priority
    end)
    return rows
end

Advisor.events = {"SPELLS_CHANGED", "TRAINER_SHOW", "TRAINER_UPDATE", "TRAINER_CLOSED", "PLAYER_EQUIPMENT_CHANGED",
    "BAG_UPDATE_DELAYED", "GET_ITEM_INFO_RECEIVED", "SKILL_LINES_CHANGED", "PLAYER_TALENT_UPDATE"}
local trainer = CreateFrame("Frame")
for _, event in ipairs({"TRAINER_SHOW", "TRAINER_CLOSED"}) do pcall(trainer.RegisterEvent, trainer, event) end
trainer:SetScript("OnEvent", function(_, event) Advisor.trainerOpen = event == "TRAINER_SHOW" end)
