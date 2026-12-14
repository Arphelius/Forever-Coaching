local FC = ForeverCoaching
local Advisor = {}
FC.CharacterAdvisor = Advisor

local function read(api, ...)
    if type(api) ~= "function" then return end
    local ok, a, b, c, d, e, f, g, h, i, j, k, l = pcall(api, ...)
    if not ok then return end
    for _, value in pairs({a, b, c, d, e, f, g, h, i, j, k, l}) do
        if issecretvalue and issecretvalue(value) then return end
    end
    return a, b, c, d, e, f, g, h, i, j, k, l
end

local actionStyles = {
    Learn={"Character", "INV_Misc_Book_11", "View ability", 1},
    Gear={"Gear", "INV_Chest_Chain_05", "Open Gear", 5},
    DungeonJournal={"Progression", "INV_Misc_Map_01", "View Dungeon", 4},
    Professions={"Progression", "Trade_Engineering", "View profession guide", 7},
    Talents={"Character", "Ability_Marksmanship", "Talent Builds", 2},
    Resources={"Progression", "INV_Misc_Book_09", "Resources", 5},
    Rotation={"Progression", "INV_Misc_Head_Dragon_01", "Study Fights", 5},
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

local function curatedDungeonItem(dungeon, level, context)
    if not context or not FC.ProgressionCatalog then return end
    local info = C_Item and C_Item.GetItemInfo or GetItemInfo
    local stats = C_Item and C_Item.GetItemStats or GetItemStats
    for _, item in ipairs(FC.ProgressionCatalog.dungeonItems[dungeon.key] or {}) do
        if item.specs[context.class] then
            local name, link, _, _, required, _, _, _, equip = read(info, item.id)
            if not name and C_Item and C_Item.RequestLoadItemDataByID then
                -- A follow-up item event will reevaluate this row.
                Advisor.requestedProgressionItems = Advisor.requestedProgressionItems or {}
                if not Advisor.requestedProgressionItems[item.id] then
                    Advisor.requestedProgressionItems[item.id] = true
                    read(C_Item.RequestLoadItemDataByID, item.id)
                end
            elseif type(required) == "number" and required <= level and equip == item.equip then
                local equipped = read(GetInventoryItemLink, "player", item.slot)
                local candidate, current = read(stats, link), equipped and read(stats, equipped)
                if type(candidate) == "table" and type(current) == "table"
                    and read(GetInventoryItemID, "player", item.slot) ~= item.id then
                    local gain, loss = false, false
                    for _, stat in ipairs(item.stats) do
                        gain = gain or (candidate[stat] or 0) > (current[stat] or 0)
                    end
                    for stat, amount in pairs(current) do
                        if type(amount) == "number" and amount > (candidate[stat] or 0) then loss = true end
                    end
                    if gain and not loss then return item end
                end
            end
        end
    end
end

local function dungeonActions(level, rows, context)
    local journal = _G.ForeverDungeonJournal_NS
    local quests = C_QuestLog
    local candidates = {}
    for _, dungeon in ipairs(FC.SupportedDungeons or {}) do
        local entry, art, coords, name = FC:GetJournalDungeonEntry(dungeon)
        local range = FC.DungeonLevels[dungeon.key]
        if range and level >= range[1] and level <= range[2] and not (entry and (entry.previewOnly or read(journal.IsDungeonLocked, name) == true)) then
            local active, unlocked, seen, firstActive, firstUnlocked = {}, {}, {}, nil, nil
            local questNames = {}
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
                        questNames[id] = title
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
                row.questName = questNames[firstActive or firstUnlocked]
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
                if row.gearStatus ~= "No equipment upgrades found" and not row.gearCount then
                    row.potentialItem = curatedDungeonItem(dungeon, level, context)
                end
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

local function catalogAction(title, body, id, lane, score, values, url)
    local row = action(title, body, nil, {tab="Resources", roadmapSource={title, body, url, values}})
    row.titleValues, row.roadmapValues = values, values
    row.id, row.roadmapLane, row.roadmapScore, row.roadmapBody = id, lane, score, body
    return row
end

local function addCatalogActions(level, context, candidates)
    local catalog = FC.ProgressionCatalog
    if not catalog then return end
    local faction = read(UnitFactionGroup, "player")
    local map = read(C_Map and C_Map.GetBestMapForUnit, "player")
    local complete = C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted
    local firstTrinket = GetInventorySlotInfo and read(GetInventorySlotInfo, "Trinket0Slot")
    local secondTrinket = GetInventorySlotInfo and read(GetInventorySlotInfo, "Trinket1Slot")
    local emptyTrinket = firstTrinket and secondTrinket and type(GetInventoryItemID) == "function"
        and (not GetInventoryItemID("player", firstTrinket) or not GetInventoryItemID("player", secondTrinket))
    for _, chain in ipairs(catalog.chains) do
        local known = chain.spell and read(IsPlayerSpell, chain.spell)
        local carried = chain.item and read(C_Item and C_Item.GetItemCount or GetItemCount, chain.item)
        local last = chain.steps[#chain.steps][1]
        if level >= chain.level and level <= (chain.max or 60)
            and (not chain.faction or faction == chain.faction)
            and (not chain.class or context and context.class == chain.class)
            and (not chain.classes or context and chain.classes[context.class])
            and (not chain.emptyTrinket or emptyTrinket)
            and known ~= true and not (type(carried) == "number" and carried > 0)
            and read(complete, last) == false then
            for _, step in ipairs(chain.steps) do
                local done = read(complete, step[1])
                if done == nil then break end
                if done == false then
                    candidates[#candidates+1] = catalogAction("roadmap.chain.title", "roadmap.chain.body",
                        "chain:" .. chain.key, "questline", chain.score,
                        {quest=step[2], where=step[3], how=step[4], gain=chain.gain},
                        "https://www.wowhead.com/forever/quest=" .. step[1])
                    break
                end
            end
        end
    end
    if level >= 60 or not faction then return end
    for _, zone in ipairs(catalog.zones) do
        local id, name, minimum, maximum, hub, side, dungeon = (unpack or table.unpack)(zone, 1, 7)
        if level >= minimum and level <= maximum and (not side or faction == side) then
            local score = 67 - math.abs(level - (minimum + maximum) / 2)
            local dungeonRange = dungeon and FC.DungeonLevels and FC.DungeonLevels[dungeon]
            local localQuest
            for _, quest in ipairs(read(C_QuestLog and C_QuestLog.GetQuestsOnMap, id) or {}) do
                local questID = quest.questID
                local index = read(C_QuestLog.GetLogIndexForQuestID, questID)
                if type(index) == "number" and index > 0 and read(complete, questID) == false then
                    localQuest = read(C_QuestLog.GetTitleForQuestID, questID)
                    if localQuest then break end
                end
            end
            score = score + (id == map and 8 or 0) + (localQuest and 12 or 0)
            if dungeonRange and level >= dungeonRange[1] and level <= dungeonRange[2] then score = score + 3 end
            candidates[#candidates+1] = catalogAction("roadmap.zone.title",
                localQuest and "roadmap.zone.quest" or "roadmap.zone.body",
                "zone:" .. id, "outdoor", score,
                {zone=name, hub=hub, minimum=minimum, maximum=maximum, quest=localQuest}, catalog.zoneSource)
        end
    end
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

    dungeonActions(level, rows, context)
    return sortActions(rows)
end

local raidOverview = "https://worldofwarcraft.blizzard.com/en-us/news/24303009/world-of-warcraft-forever-raid-overview-locations-raid-sizes-and-attunement"
local raidNames = {
    ["Barrow Deeps"]={key="barrow-deeps", players=10},
    ["Hyjal Summit"]={key="hyjal-summit", players=20},
    ["Onyxia's Lair"]={key="onyxias-lair", players=40},
}
raidNames["The Barrow Deeps"] = raidNames["Barrow Deeps"]

local function onyxiaAction(level)
    local faction = read(UnitFactionGroup, "player")
    local minimum, final
    if faction == "Alliance" then minimum, final = 48, 6502
    elseif faction == "Horde" then minimum, final = 55, 6602 end
    if not minimum or level < minimum then return end
    local count = C_Item and C_Item.GetItemCount or GetItemCount
    if read(count, 16309, false, false, false) ~= 0 then return end
    local completed = read(C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted or IsQuestFlaggedCompleted, final)
    if completed == nil then return end
    local title = completed and "roadmap.onyxia.retrieve" or "roadmap.onyxia.attune"
    local row = action(title, completed and "roadmap.onyxia.key" or "roadmap.onyxia.chain", nil, {
        tab="Resources", onyxia=not completed,
        roadmapSource={title, "roadmap.source.onyxia", "https://www.icy-veins.com/wow-forever/onyxia-attunement"},
    })
    row.id, row.hiddenGroup, row.button = "raid:onyxia-attunement", "Progression", "roadmap.open.guide"
    row.detailValues = not completed and {level=minimum}
    row.roadmapScore, row.roadmapLane = level == 60 and 107 or 88, "access"
    row[5] = "Interface\\Icons\\INV_Misc_Head_Dragon_01"
    return row
end

local function raidActions(hasKey, rows)
    local count = read(GetNumSavedInstances)
    if type(count) ~= "number" then return end
    local progressed, completed = {}, {}
    for i = 1, count do
        local name, _, _, _, locked, extended, _, raid, _, _, total, defeated = read(GetSavedInstanceInfo, i)
        local data = raidNames[name]
        if raid and data and (locked or extended) and type(defeated) == "number" and type(total) == "number" and total > 0 then
            if defeated >= total then
                completed[data.key] = true
            elseif data.key ~= "onyxias-lair" or hasKey then
                if not progressed[data.key] or defeated > progressed[data.key].defeated then
                    progressed[data.key] = {defeated=defeated, total=total}
                end
            end
        end
    end
    for order, name in ipairs({"Barrow Deeps", "Hyjal Summit", "Onyxia's Lair"}) do
        local data = raidNames[name]
        if not completed[data.key] and (data.key ~= "onyxias-lair" or hasKey) then
            local lockout = progressed[data.key]
            local title = lockout and "roadmap.raid.continue" or "roadmap.raid.plan"
            local row = action(title, lockout and "roadmap.raid.saved" or "roadmap.raid.prepare", nil,
                {tab="Rotation", raid="raid:" .. data.key})
            row.id, row.hiddenGroup = "raid:prepare:" .. data.key, "Progression"
            row.titleValues = {raid=name}
            row.detailValues = lockout or {players=data.players}
            row.roadmapScore, row.roadmapLane = lockout and 104 + math.min(lockout.defeated, 8) or 60 - order, "raid"
            row.source = {title="roadmap.source.raids", url=raidOverview}
            rows[#rows+1] = row
        end
    end
end

local function reputationAction(level, context, learned)
    if level < 50 or not FC.ProfessionProgress then return end
    for _, profession in ipairs(learned or {}) do
        if profession.name == "Leatherworking" and profession.rank >= 250 then
            for _, entry in ipairs(FC.ProfessionProgress:RareRecipes(profession.name, context)) do
                if entry.recipe.pattern == 20253 and entry.known == false then
                    local modern = read(C_Reputation and C_Reputation.GetFactionDataByID, 576)
                    local _, _, classic = read(GetFactionInfoByID, 576)
                    local standing = type(modern) == "table" and read(function() return modern.reaction end) or classic
                    if type(standing) == "number" and standing >= 1 and standing < 5 then
                        local row = action("roadmap.rep.timbermaw", "roadmap.rep.warbear", nil,
                            {tab="Professions", profession=profession.name, professionView="progress"})
                        row.id, row.hiddenGroup, row.button = "reputation:576:20253", "Professions", "View Progress"
                        row.roadmapScore, row.roadmapLane = 61, "reputation"
                        return row
                    end
                end
            end
        end
    end
end

local stages = {
    early={key="roadmap.stage.early", dungeon=62, quest=82, gear=54, preparation=79, enchant=30},
    middle={key="roadmap.stage.middle", dungeon=62, quest=91, gear=83, preparation=68, enchant=36},
    preRaid={key="roadmap.stage.pre_raid", dungeon=59, quest=85, gear=94, preparation=77, enchant=62},
    endgame={key="roadmap.stage.endgame", dungeon=50, quest=83, gear=99, preparation=86, enchant=80},
}

-- UI callers and future opt-in coach notifications consume the same ranked
-- actions. Scores order advice, never characterize item quality or readiness.
function Advisor:BuildRoadmap(level, context, progression)
    if type(level) ~= "number" or level < 1 then return stages.early.key, {} end
    local stage = level >= 60 and stages.endgame or level >= 50 and stages.preRaid
        or level >= 20 and stages.middle or stages.early
    progression = progression or {}
    local hidden = self:HiddenRecommendations() or {}
    local candidates = self:GetActions(level, context)
    local function add(row) if row then candidates[#candidates+1] = row end end
    local systems = FC.ProgressionSystems
    local focus = self:GetProgressionFocus()
    add(onyxiaAction(level))
    add(reputationAction(level, context, progression.professions))
    add(progression.practice)
    addCatalogActions(level, context, candidates)
    if systems then
        systems.Collect(level, focus, read, function(title, body, id, lane, score, values, url)
            add(catalogAction(title, body, id, lane, score, values, url))
        end)
        if focus=="professions" then
            for _, row in ipairs(self:GetProfessionActions(level, context, progression.professions)) do
                if not hidden[row.id] then
                    row.roadmapLane, row.roadmapScore = "profession", 64
                    add(row)
                    break
                end
            end
        end
    end
    if level >= 60 then
        local count = C_Item and C_Item.GetItemCount or GetItemCount
        local keyCount = read(count, 16309, false, false, false)
        raidActions(type(keyCount) == "number" and keyCount > 0, candidates)
    end
    if stage == stages.early and progression.needsBuild then
        local row = action("roadmap.build.title", "roadmap.build.body", nil, {tab="Talents"})
        row.id, row.roadmapLane, row.roadmapScore = "talent:leveling-route", "talent", 85
        add(row)
    elseif level >= 40 and progression.capstone and context and context.class and context.tree then
        local talent = progression.capstone
        local row = action("roadmap.talent.title", "roadmap.talent.route", nil,
            {tab="Talents", talent=talent, tree=context.tree})
        row.id, row.roadmapLane, row.roadmapScore = "talent:route:" .. context.class .. ":" .. talent, "talent", 71
        row.titleValues = {talent=talent}
        add(row)
    end
    local hasUpgrade = false
    for _, row in ipairs(candidates) do
        local category = row.id and row.id:match("^[^:]+")
        if category == "dungeon" then
            local count, quest = row.gearCount or 0, row.questCount or 0
            row.roadmapLane = "dungeon"
            row.roadmapScore = math.max(stage.dungeon, quest > 0 and stage.quest or 0, count > 0 and stage.gear or 0)
                + math.min(quest, 5) + math.min(count, 5)
            if row.potentialItem and row.levelRange then
                local item = row.potentialItem
                row.roadmapScore = math.max(row.roadmapScore, stage.gear - 6) + math.min(quest, 5)
                row.roadmapBody = row.questName and "roadmap.dungeon.potential.quest" or "roadmap.dungeon.potential"
                row.roadmapValues = {item=item.name, slot=item.slotName, boss=item.source, quest=row.questName}
            elseif count > 0 and row.gearItems and row.gearItems[1] then
                row.roadmapBody = row.questName and "roadmap.dungeon.item.quest" or "roadmap.dungeon.item"
                row.roadmapValues = {count=count, item=row.gearItems[1], quest=row.questName}
            elseif row.questName and row.quest and row.levelRange then
                row.roadmapBody, row.roadmapValues = "roadmap.dungeon.quest", {quest=row.questName, range=row.levelRange}
            elseif count > 0 and row.levelRange then
                row.roadmapBody, row.roadmapValues = "roadmap.dungeon.upgrade", {count=count, range=row.levelRange}
            elseif row.levelRange then
                row.roadmapBody, row.roadmapValues = "roadmap.dungeon.level", {range=row.levelRange}
            end
            hasUpgrade = hasUpgrade or count > 0 and not hidden[row.id]
        elseif category == "potion" then
            row.roadmapLane, row.roadmapScore = "preparation", stage.preparation
            row.roadmapBody, row.roadmapValues = "roadmap.potion.body", row.detailValues
        elseif category == "enchant" then
            row.roadmapLane, row.roadmapScore, row.roadmapBody = "equipment", stage.enchant, "roadmap.enchant.body"
        elseif category == "training" then
            row.roadmapLane, row.roadmapScore = "training", 120
            row.roadmapBody, row.roadmapValues = "roadmap.training.body", {ability=row[2]}
        end
    end
    if level >= 50 and not hasUpgrade and not progression.bestGear and not progression.almostGear then
        local row = action("roadmap.gear.title", "roadmap.gear.body", nil, {tab="Gear"})
        row.id, row.roadmapLane, row.roadmapScore = "equipment:preraid", "equipment", 75
        add(row)
    end
    table.sort(candidates, function(a, b)
        local first = (a.roadmapScore or 0) + (systems and systems.PriorityBonus(focus,a) or 0)
        local second = (b.roadmapScore or 0) + (systems and systems.PriorityBonus(focus,b) or 0)
        if first ~= second then return first > second end
        return (a.id or a[1]) < (b.id or b[1])
    end)
    local actions, included = {}, {}
    for _, row in ipairs(candidates) do
        local lane = row.roadmapLane or row.id
        local dungeon = row.destination and row.destination.dungeon
        local cleared = dungeon and (progression.completedDungeons or {})[dungeon]
        local repeatWithoutOpportunity = cleared and (row.gearCount or 0) == 0 and not row.potentialItem
            and (row.questCount or 0) == 0
        if lane and not repeatWithoutOpportunity and not hidden[row.id] and not included[lane] then
            actions[#actions+1], included[lane] = row, true
            if #actions == 4 then break end
        end
    end
    return stage.key, actions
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

function Advisor:GetProgressionFocus()
    local guid = read(UnitGUID,"player")
    local saved = guid and ForeverCoachingDB and ForeverCoachingDB.progressionFocus
    local focus = saved and saved[guid]
    return FC.ProgressionSystems and FC.ProgressionSystems.IsFocus(focus) and focus or "balanced"
end

function Advisor:SetProgressionFocus(focus)
    local guid = read(UnitGUID,"player")
    if not guid or not ForeverCoachingDB or not FC.ProgressionSystems
        or not FC.ProgressionSystems.IsFocus(focus) then return end
    ForeverCoachingDB.progressionFocus = ForeverCoachingDB.progressionFocus or {}
    ForeverCoachingDB.progressionFocus[guid] = focus
end

function Advisor:HideRecommendation(row)
    if not row.id then return end
    local hidden = self:HiddenRecommendations(true)
    if hidden then
        hidden[row.id] = {title=row[1], name=row.hiddenTitle, group=row.hiddenGroup or row.group,
            icon=row[5], art=row.art, artCoords=row.artCoords, dungeon=row.destination.tab=="DungeonJournal",
            scenario=row.practiceScenario, titleValues=row.titleValues}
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
    "QUEST_LOG_UPDATE", "QUEST_TURNED_IN", "ZONE_CHANGED_NEW_AREA", "UPDATE_FACTION", "UPDATE_INSTANCE_INFO",
    "CURRENCY_DISPLAY_UPDATE", "MAJOR_FACTION_RENOWN_LEVEL_CHANGED", "PVP_MATCH_COMPLETE",
    "ADDON_LOADED", "TRADE_SKILL_SHOW", "TRADE_SKILL_UPDATE",
    "TRADE_SKILL_CLOSE", "CRAFT_SHOW", "CRAFT_UPDATE", "CRAFT_CLOSE", "NEW_RECIPE_LEARNED"}
local trainer = CreateFrame("Frame")
for _, event in ipairs({"TRAINER_SHOW", "TRAINER_CLOSED"}) do pcall(trainer.RegisterEvent, trainer, event) end
trainer:SetScript("OnEvent", function(_, event) Advisor.trainerOpen = event == "TRAINER_SHOW" end)
