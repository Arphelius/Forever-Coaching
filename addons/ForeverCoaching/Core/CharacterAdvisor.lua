local FC = ForeverCoaching
local Advisor = {}
FC.CharacterAdvisor = Advisor

local function read(api, ...)
    if type(api) ~= "function" then return end
    local ok, a, b, c, d, e, f, g, h, i, j = pcall(api, ...)
    if not ok then return end
    for _, value in pairs({a, b, c, d, e, f, g, h, i, j}) do
        if issecretvalue and issecretvalue(value) then return end
    end
    return a, b, c, d, e, f, g, h, i, j
end

local actionStyles = {
    Learn={"Character", "INV_Misc_Book_11", "View ability", 1},
    Gear={"Gear", "INV_Chest_Chain_05", "Open Gear", 5},
    DungeonJournal={"Progression", "INV_Misc_Map_01", "View Dungeon", 4},
    Professions={"Progression", "Trade_Engineering", "View profession guide", 7},
}
local function action(title, detail, status, destination)
    local style = actionStyles[destination.tab]
    return {title, detail, nil, status, "Interface\\Icons\\"..style[2],
        destination=destination, group=style[1], button=style[3], priority=style[4]}
end

function Advisor:OpenDungeon(destination)
    local journal = _G.ForeverDungeonJournal_NS
    local open = journal and (destination.quest and journal.OpenQuestPage or journal.OpenBossPage)
    if not open or not journal.DB or not journal.DB[destination.journalName]
        or read(journal.IsDungeonLocked, destination.journalName) == true then return end
    local window = _G.ForeverDungeonJournalFrame
    if not window then return end
    local wasShown = window:IsShown()
    window:Show()
    local ok = pcall(open, destination.journalName, destination.quest or 1)
    if ok and window:IsShown() and read(journal.GetSelectedDungeon) == destination.journalName then return window end
    if not wasShown then window:Hide() end
end

local function dungeonGear(dungeon, journalName)
    local loaded = read(C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded, "SimGearForever")
    if not loaded then
        local installed = read(C_AddOns and C_AddOns.GetAddOnInfo or GetAddOnInfo, "SimGearForever")
        return installed and "Gear evaluation unavailable — enable SimGearForever." or "Install SimGearForever"
    end
    local api = _G.SimGearForeverAPI
    if type(api) ~= "table" or api.dungeonEvaluationVersion ~= 1 or type(api.GetDungeonEvaluation) ~= "function" then
        return "Gear evaluation unavailable — this version of SimGearForever does not share dungeon results."
    end
    local result = read(api.GetDungeonEvaluation, {
        key=dungeon.key, name=dungeon.name, journalName=journalName, aliases=dungeon.aliases,
    })
    if type(result) == "table" then
        if result.state == "pending" then return "Evaluating equipment" end
        if result.state == "ready" and type(result.count) == "number"
            and result.count >= 0 and result.count % 1 == 0 then
            if result.count == 0 then return "No equipment upgrades found" end
            local items = {}
            for _, item in ipairs(type(result.items) == "table" and result.items or {}) do
                if type(item) == "table" and type(item.name) == "string" and item.name ~= "" then
                    items[#items+1] = item.name
                end
            end
            return "Gear worth checking out", result.count, items
        end
        if result.state == "unavailable" and type(result.reason) == "string" and result.reason ~= "" then
            return "Gear evaluation unavailable", nil, nil, result.reason
        end
    end
    return "Gear evaluation unavailable — SimGearForever returned no usable result for this dungeon."
end

local function dungeonActions(level, rows)
    local journal = _G.ForeverDungeonJournal_NS
    local quests = C_QuestLog
    local candidates = {}
    for _, dungeon in ipairs(FC.SupportedDungeons or {}) do
        local entry, art, coords, name = FC:GetJournalDungeonEntry(dungeon)
        local range = FC.DungeonLevels[dungeon.key]
        if range and level >= range[1] and level <= range[2] and not (entry and (entry.previewOnly or read(journal.IsDungeonLocked, name) == true)) then
            local active, unlocked, seen, firstActive, firstUnlocked = {}, {}, {}, nil, nil
            for _, quest in ipairs(quests and entry and entry.quests or {}) do
                local id = quest.id
                if type(id) == "number" and id > 0 and not seen[id] and type(quest.name) == "string"
                    and (not tonumber(quest.requires) or level >= tonumber(quest.requires))
                    and read(quests.IsQuestFlaggedCompleted, id) == false then
                    local index = read(quests.GetLogIndexForQuestID, id)
                    local inLog = type(index) == "number" and index > 0
                    local chainReady = not inLog and not quest.noPickUp
                        and read(journal.IsQuestUnavailable, quest) ~= true
                        and read(journal.QuestChainUnlocked, quest) == true
                    if inLog or chainReady then
                        seen[id] = true
                        local title = read(quests.GetTitleForQuestID, id)
                        title = type(title) == "string" and title ~= "" and title or quest.name
                        local rewards = {}
                        for _, reward in ipairs(quest.rewardItems or {}) do
                            if type(reward) == "table" and type(reward[2]) == "string" then rewards[#rewards+1] = reward[2] end
                        end
                        local list = inLog and active or unlocked
                        list[#list+1] = #rewards > 0 and (title .. " — " .. table.concat(rewards, ", ")) or title
                        if inLog then firstActive = firstActive or id else firstUnlocked = firstUnlocked or id end
                    end
                end
            end
            local questCount = #active + #unlocked
            do
                local L = FC.Localization
                local function localized(text) return L and L:Text(text) or text end
                local lines = {}
                if #active > 0 then
                    lines[#lines+1] = localized("Active quests") .. ": " .. table.concat(active, "; ")
                elseif entry and quests and type(quests.GetLogIndexForQuestID) == "function"
                    and type(quests.IsQuestFlaggedCompleted) == "function" then
                    lines[#lines+1] = localized("No active quests")
                else
                    lines[#lines+1] = localized("Dungeon quest information unavailable")
                end
                if #unlocked > 0 then
                    lines[#lines+1] = localized("Quest prerequisites met") .. ": " .. table.concat(unlocked, "; ")
                end
                local row = action(name or dungeon.name, table.concat(lines, "\n"), "Dungeon",
                    {tab="DungeonJournal", journalName=name, dungeon=dungeon.key})
                row.id, row.hiddenGroup = "dungeon:" .. dungeon.key, "Dungeons"
                row.quest = journal and journal.OpenQuestPage and (firstActive or firstUnlocked)
                row.questCount = questCount
                if #active > 0 then
                    row.hasActiveQuests = true
                elseif entry and quests and type(quests.GetLogIndexForQuestID) == "function"
                    and type(quests.IsQuestFlaggedCompleted) == "function" then
                    row.hasActiveQuests = false
                end
                row.levelRange = localized("Level") .. (" %d–%d"):format(range[1], range[2])
                row.art, row.artCoords = art, coords
                row.gearStatus, row.gearCount, row.gearItems, row.gearReason = dungeonGear(dungeon, name)
                candidates[#candidates+1] = row
            end
        end
    end
    table.sort(candidates, function(a, b)
        if a.questCount ~= b.questCount then return a.questCount > b.questCount end
        return a[1] < b[1]
    end)
    for _, row in ipairs(candidates) do rows[#rows+1] = row end
end

local enchantSlots = {
    {2, INVTYPE_NECK or "Neck", 40, {INVTYPE_NECK=true}},
    {5, INVTYPE_CHEST or "Chest", 10, {INVTYPE_CHEST=true, INVTYPE_ROBE=true}},
    {8, INVTYPE_FEET or "Feet", 10, {INVTYPE_FEET=true}},
    {9, INVTYPE_WRIST or "Wrists", 10, {INVTYPE_WRIST=true}},
    {10, INVTYPE_HAND or "Hands", 10, {INVTYPE_HAND=true}},
    {15, INVTYPE_CLOAK or "Back", 10, {INVTYPE_CLOAK=true}},
    {16, INVTYPE_WEAPONMAINHAND or "Main Hand", 10, {INVTYPE_WEAPON=true, INVTYPE_WEAPONMAINHAND=true, INVTYPE_2HWEAPON=true}},
    {17, INVTYPE_WEAPONOFFHAND or "Off Hand", 10, {INVTYPE_WEAPON=true, INVTYPE_WEAPONOFFHAND=true, INVTYPE_SHIELD=true, INVTYPE_HOLDABLE=60}},
}
local function enchantActions(level, rows)
    local itemInfo = C_Item and C_Item.GetItemInfo or GetItemInfo
    for _, slot in ipairs(enchantSlots) do
        if level >= slot[3] then
            local link = read(GetInventoryItemLink, "player", slot[1])
            local enchant = type(link) == "string" and link:match("|Hitem:%-?%d+:(%d*):")
            if enchant and (enchant == "" or tonumber(enchant) == 0) then
                local name, _, quality, _, required, _, _, _, equip, icon = read(itemInfo, link)
                local allowed = slot[4][equip]
                if allowed and level >= (tonumber(allowed) or slot[3]) and type(required) == "number"
                    and required <= level and type(quality) == "number" and quality > 0 and type(name) == "string" then
                    local text = "Missing permanent enchant"
                    if FC.Localization then text = FC.Localization:Text(text) end
                    local row = action(slot[2] .. " / " .. name, text, "Equipment", {tab="Gear", simGear="enchants"})
                    row.id = "enchant:" .. slot[1] .. ":" .. link:match("|Hitem:(%-?%d+):")
                    row[5], row.button, row.priority = icon or row[5], "View Enchants", 3
                    rows[#rows+1] = row
                end
            end
        end
    end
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
            local row = action("Train an ability or rank", label, "At this trainer", {tab="Learn", spell=spell})
            local rankNumber = type(rank) == "string" and rank:match("%d+")
            row.id = "training:" .. class .. ":" .. spell .. ":" .. (rankNumber or "base")
            row.hiddenTitle = label
            rows[#rows + 1] = row
        end
    end
    return rows
end

local function sortActions(rows)
    for index, row in ipairs(rows) do row.order = index end
    table.sort(rows, function(a, b)
        if a.priority == b.priority then return a.order < b.order end
        return a.priority < b.priority
    end)
    return rows
end

function Advisor:GetActions(level, context)
    local rows = self:TrainingActions(context and context.class)
    if type(level) ~= "number" or level < 1 then return rows end
    enchantActions(level, rows)

    local potionChecks = {{"healing", healingPotions, "INV_Potion_54"}}
    if context and context.powerType == 0 then
        potionChecks[2] = {"mana", manaPotions, "INV_Potion_76"}
    end
    for _, check in ipairs(potionChecks) do
        local count = countPotions(level, check[2])
        if count and count < 3 then
            local row = action(check[1] == "mana" and "Stock up on mana potions" or "Stock up on healing potions",
                "advisor.potion_stock",
                "Preparation", {tab="Professions", professionView="preparation", goal=level < 60 and "leveling" or "dungeons"})
            row.detailValues={count=count}
            row.id = "potion:" .. check[1]
            row[5], row.group, row.button, row.priority = "Interface\\Icons\\"..check[3], "Character", "View preparation", 2
            rows[#rows+1] = row
        end
    end

    dungeonActions(level, rows)
    return sortActions(rows)
end

function Advisor:GetProfessionActions(level, context, learned)
    local rows = {}
    local primaryCount, known = 0, {}
    for _, entry in ipairs(learned or {}) do
        if not entry.secondary then primaryCount = primaryCount + 1 end
        known[entry.name] = true
        local plan = FC.ProfessionProgress and FC.ProfessionProgress:ForProfession(entry)
        local detail = ("%d / %s"):format(entry.rank, tostring(entry.cap or "?"))
        if plan then
            local state = FC.Localization and FC.Localization:Text(plan.status) or plan.status
            detail = detail .. " · " .. state .. (plan.recipe and (" · " .. plan.recipe.name) or "")
            if plan.status == "Missing materials" then
                for _, missing in ipairs(plan.shopping or {}) do
                    detail = detail .. (" · %s × %d"):format(missing.name, missing.amount)
                end
            end
        end
        local row = action(entry.name, detail, "Profession",
            {tab="Professions", profession=entry.name, professionView="progress"})
        row.button = "View Progress"
        row.id, row.hiddenGroup = "profession:" .. entry.name, "Professions"
        row.progress = math.min(1, entry.rank / (entry.cap and entry.cap >= entry.rank and entry.cap or 300))
        if plan and plan.ready then row.priority = 2 end
        if plan then row.hint = plan.hintKey or plan.hint end
        if entry.icon then row[5] = "Interface\\Icons\\" .. entry.icon end
        rows[#rows+1] = row
    end
    if primaryCount < 2 and context and context.class and context.tree and FC.ProfessionGuide then
        local guide = FC.ProfessionGuide:ForBuild(context.class, context, level < 60 and "leveling" or "dungeons",
            {treeIndex=context.tree, spec=context.spec})
        for _, entry in ipairs(guide and guide.rankings or {}) do
            if not known[entry.value] then
                local row = action("Explore a profession for your spec", entry.value .. " / " .. (guide.spec or context.class),
                    "Profession", {tab="Professions", profession=entry.value})
                row.id, row.hiddenGroup, row.hiddenTitle = "profession:" .. entry.value, "Professions", entry.value
                local icon = FC.ProfessionIcons and FC.ProfessionIcons[entry.value]
                if icon then row[5] = "Interface\\Icons\\" .. icon end
                rows[#rows + 1] = row
                break
            end
        end
    end
    return sortActions(rows)
end

function Advisor:HiddenRecommendations(create)
    local guid = read(UnitGUID, "player")
    if not guid or not ForeverCoachingDB then return end
    if create then
        ForeverCoachingDB.hiddenRecommendations = ForeverCoachingDB.hiddenRecommendations or {}
        local characters = ForeverCoachingDB.hiddenRecommendations
        characters[guid] = characters[guid] or {}
    end
    local characters = ForeverCoachingDB.hiddenRecommendations
    return characters and characters[guid]
end

function Advisor:HideRecommendation(row)
    if not row.id then return end
    local hidden = self:HiddenRecommendations(true)
    if hidden then
        hidden[row.id] = {title=row[1], name=row.hiddenTitle, group=row.hiddenGroup or row.group,
            icon=row[5], art=row.art, artCoords=row.artCoords, dungeon=row.destination.tab=="DungeonJournal",
            scenario=row.practiceScenario}
    end
end

function Advisor:RestoreRecommendation(id)
    local hidden = self:HiddenRecommendations()
    if not hidden then return end
    if id then hidden[id] = nil
    else for key in pairs(hidden) do hidden[key] = nil end end
end

Advisor.events = {"SPELLS_CHANGED", "TRAINER_SHOW", "TRAINER_UPDATE", "TRAINER_CLOSED", "PLAYER_EQUIPMENT_CHANGED",
    "BAG_UPDATE_DELAYED", "GET_ITEM_INFO_RECEIVED", "SKILL_LINES_CHANGED", "PLAYER_TALENT_UPDATE",
    "ACTIVE_TALENT_GROUP_CHANGED", "PLAYER_SPECIALIZATION_CHANGED", "ITEM_DATA_LOAD_RESULT", "PLAYER_REGEN_ENABLED",
    "QUEST_LOG_UPDATE", "QUEST_TURNED_IN", "ADDON_LOADED", "TRADE_SKILL_SHOW", "TRADE_SKILL_UPDATE",
    "TRADE_SKILL_CLOSE", "CRAFT_SHOW", "CRAFT_UPDATE", "CRAFT_CLOSE", "NEW_RECIPE_LEARNED"}
local trainer = CreateFrame("Frame")
for _, event in ipairs({"TRAINER_SHOW", "TRAINER_CLOSED"}) do pcall(trainer.RegisterEvent, trainer, event) end
trainer:SetScript("OnEvent", function(_, event) Advisor.trainerOpen = event == "TRAINER_SHOW" end)
