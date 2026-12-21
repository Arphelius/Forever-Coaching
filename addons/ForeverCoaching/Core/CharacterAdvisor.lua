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

local function curatedDungeonItem(dungeon, level, context, character)
    if not context or not FC.ProgressionCatalog then return end
    local info = C_Item and C_Item.GetItemInfo or GetItemInfo
    local stats = C_Item and C_Item.GetItemStats or GetItemStats
    for _, item in ipairs(FC.ProgressionCatalog.dungeonItems[dungeon.key] or {}) do
        if item.specs[context.class] and (not item.tree or item.tree==context.tree) then
            local equipment = item.slots and character and character.equipment[item.id]
            if not item.slots or equipment=="needed" then
                local name, link, _, _, required, _, _, _, equip = read(info, item.id)
                if not name and C_Item and C_Item.RequestLoadItemDataByID then
                    -- A follow-up item event will reevaluate this row.
                    Advisor.requestedProgressionItems = Advisor.requestedProgressionItems or {}
                    if not Advisor.requestedProgressionItems[item.id] then
                        Advisor.requestedProgressionItems[item.id] = true
                        read(C_Item.RequestLoadItemDataByID, item.id)
                    end
                elseif type(required) == "number" and required <= level and equip == item.equip then
                    if item.slots then return item end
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
end

local function dungeonActions(level, rows, context, character)
    local journal = _G.ForeverDungeonJournal_NS
    local quests = C_QuestLog
    local candidates = {}
    for _, dungeon in ipairs(FC.SupportedDungeons or {}) do
        local entry, art, coords, name = FC:GetJournalDungeonEntry(dungeon)
        local range = FC.DungeonLevels[dungeon.key]
        if range and level >= range[1] and level <= range[2] and not (entry and (entry.previewOnly or read(journal.IsDungeonLocked, name) == true)) then
            local active, unlocked, seen, firstActive, firstUnlocked = {}, {}, {}, nil, nil
            local questNames, preparation = {}, {}
            for _, quest in ipairs(not (character and level==60) and quests and entry and entry.quests or {}) do
                local id = quest.id
                if type(id) == "number" and id > 0 and not seen[id] and type(quest.name) == "string"
                    and (not tonumber(quest.requires) or level >= tonumber(quest.requires))
                    and read(quests.IsQuestFlaggedCompleted, id) == false then
                    local index = read(quests.GetLogIndexForQuestID, id)
                    local inLog = type(index) == "number" and index > 0
                    local chainReady = not inLog and not quest.noPickUp
                        and read(journal.IsQuestUnavailable, quest) ~= true
                        and read(journal.QuestChainUnlocked, quest) == true
                    if (inLog or chainReady) and read(quests.IsComplete,id)~=true then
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
                        if not inLog and not quest.startsInDungeon and not quest.startItem
                            and read(journal.StartsInsideDungeon,quest.pickup)~=true then
                            preparation[#preparation+1]={quest=title,pickup=type(quest.pickup)=="string" and quest.pickup or nil}
                        end
                    end
                end
            end
            local faction = read(UnitFactionGroup,"player")
            local catalog = FC.ProgressionCatalog and FC.ProgressionCatalog.dungeonObjectives
            for _, quest in ipairs(catalog and catalog[dungeon.key] or {}) do
                local index = read(quests and quests.GetLogIndexForQuestID,quest.id)
                if not seen[quest.id] and type(index)=="number" and index>0 and level>=quest.level
                    and (not quest.class or context and quest.class==context.class)
                    and (not quest.faction or quest.faction==faction)
                    and read(quests.IsQuestFlaggedCompleted,quest.id)==false
                    and read(quests.IsComplete,quest.id)~=true then
                    seen[quest.id]=true
                    firstActive=firstActive or quest.id
                    questNames[quest.id]=quest.name
                    active[#active+1]=quest.name.." · "..quest.reward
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
                row.preparation = preparation
                row.questList = {}
                for _, title in ipairs(active) do row.questList[#row.questList+1]=title end
                for _, title in ipairs(unlocked) do row.questList[#row.questList+1]=title end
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
                    row.potentialItem = curatedDungeonItem(dungeon, level, context, character)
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
    {1, INVTYPE_HEAD or "Head", 50, {INVTYPE_HEAD=true}},
    {2, INVTYPE_NECK or "Neck", 40, {INVTYPE_NECK=true}},
    {5, INVTYPE_CHEST or "Chest", 10, {INVTYPE_CHEST=true, INVTYPE_ROBE=true}},
    {7, INVTYPE_LEGS or "Legs", 50, {INVTYPE_LEGS=true}},
    {8, INVTYPE_FEET or "Feet", 10, {INVTYPE_FEET=true}},
    {9, INVTYPE_WRIST or "Wrists", 10, {INVTYPE_WRIST=true}},
    {10, INVTYPE_HAND or "Hands", 10, {INVTYPE_HAND=true}},
    {15, INVTYPE_CLOAK or "Back", 10, {INVTYPE_CLOAK=true}},
    {16, INVTYPE_WEAPONMAINHAND or "Main Hand", 10, {INVTYPE_WEAPON=true, INVTYPE_WEAPONMAINHAND=true, INVTYPE_2HWEAPON=true}},
    {17, INVTYPE_WEAPONOFFHAND or "Off Hand", 10, {INVTYPE_WEAPON=true, INVTYPE_WEAPONOFFHAND=true, INVTYPE_SHIELD=true, INVTYPE_HOLDABLE=60}},
}
local function enhancement(context)
    return context and context.class=="SHAMAN"
        and (context.tree==2 or tostring(context.spec or ""):lower()=="enhancement")
end
local function enchantActions(level, rows, context)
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
                    local suggestions = FC.ProgressionCatalog and FC.ProgressionCatalog.enhancementEnchants
                    if level==60 and enhancement(context) and suggestions
                        and (slot[1]~=17 or equip=="INVTYPE_WEAPON" or equip=="INVTYPE_WEAPONOFFHAND") then
                        row.enchantSuggestion = suggestions[slot[1]]
                    end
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

function Advisor:GetActions(level, context, character)
    local rows = self:TrainingActions(context and context.class)
    if type(level) ~= "number" or level < 1 then return rows end
    enchantActions(level, rows, context)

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

    dungeonActions(level, rows, context, character)
    return sortActions(rows)
end

local raidOverview = "https://worldofwarcraft.blizzard.com/en-us/news/24303009/world-of-warcraft-forever-raid-overview-locations-raid-sizes-and-attunement"
local raidNames = {
    ["Barrow Deeps"]={key="barrow-deeps", players=10},
    ["Hyjal Summit"]={key="hyjal-summit", players=20},
    ["Onyxia's Lair"]={key="onyxias-lair", players=40},
}
raidNames["The Barrow Deeps"] = raidNames["Barrow Deeps"]

local function onyxiaAction(level, character, focus)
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
    if character and not completed then
        for _, step in ipairs(FC.ProgressionCatalog and FC.ProgressionCatalog.onyxiaSteps[faction] or {}) do
            local quest = character.quest(step[1])
            if quest.active and quest.state=="incomplete" then
                row[1] = step[2]
                row[2] = quest.ready and "roadmap.onyxia.step.turnin" or "roadmap.onyxia.step.active"
                row.detailValues = {where=step[3], objective=step[4]}
                row.roadmapScore = quest.ready and 121 or 107
                if not quest.ready then row.activityDungeon=step.dungeon end
                return row
            end
        end
        if focus~="pve" then return end
        row.optional = true
    end
    return row
end

local function raidActions(hasKey, rows, requireProgress)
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
        if not completed[data.key] and (not requireProgress or progressed[data.key])
            and (data.key ~= "onyxias-lair" or hasKey) then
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
function Advisor:RoadmapState(create)
    local guid = read(UnitGUID,"player")
    if not guid or not ForeverCoachingDB then return end
    local saved = ForeverCoachingDB.roadmap
    if create then
        saved = saved or {}
        ForeverCoachingDB.roadmap = saved
        saved[guid] = saved[guid] or {pins={},daily={}}
    end
    return saved and saved[guid]
end

function Advisor:ToggleRoadmapPin(id)
    local state = self:RoadmapState(true)
    if state then state.pins[id] = not state.pins[id] or nil end
end

local function dailyClock()
    local now = read(GetServerTime)
    local remaining = read(C_DateAndTime and C_DateAndTime.GetSecondsUntilDailyReset or GetQuestResetTime)
    if type(now)=="number" and type(remaining)=="number" and remaining>0 and remaining<=90000 then
        return now, now+remaining
    end
end

function Advisor:SecondsUntilRoadmapReset()
    local now, reset = dailyClock()
    local weekly = read(C_DateAndTime and C_DateAndTime.GetSecondsUntilWeeklyReset)
    if type(weekly)~="number" or weekly<=0 or weekly>604800 then weekly=nil end
    local daily = now and reset-now
    if daily and weekly then return math.min(daily,weekly) end
    return daily or weekly
end

function Advisor:ToggleDailyReward(id)
    local now, reset = dailyClock()
    local state = now and self:RoadmapState(true)
    if not state then return end
    local entry = state.daily[id]
    if entry and entry>now then state.daily[id] = nil
    else state.daily[id] = reset end
end

local function rememberGoal(advisor, id, eligible, completed, label)
    if not eligible and not completed then return end
    local state = advisor:RoadmapState(eligible)
    if not state then return end
    state.tracked = state.tracked or {}
    state.history = state.history or {}
    if completed and state.tracked[id] then
        local now, reset = dailyClock()
        if not now then return end
        state.tracked[id] = nil
        table.insert(state.history,1,{label=label,at=now,reset=reset})
        while #state.history>30 do table.remove(state.history) end
    elseif eligible then
        state.tracked[id] = true
    end
end

function Advisor:RoadmapHistory()
    local state = self:RoadmapState()
    local now = read(GetServerTime)
    local entries = {}
    if not state or type(now)~="number" then return entries end
    for _, entry in ipairs(state.history or {}) do
        entries[#entries+1] = {label=entry.label,today=entry.reset>now}
    end
    for _, dungeon in ipairs(FC.SupportedDungeons or {}) do
        local deadline=state.daily["daily-reals:"..dungeon.key]
        if deadline and deadline>now then entries[#entries+1]={label=dungeon.name,today=true,manual=true} end
    end
    return entries
end

function Advisor:RealsFocus(value)
    if value and value~="gear" and value~="crates" and value~="both" then return end
    local state = self:RoadmapState(value~=nil)
    if value and state then state.realsFocus=value end
    return state and state.realsFocus or "gear"
end

local function addEndgameObjectives(advisor, context, candidates, character)
    local data = FC.ProgressionCatalog and FC.ProgressionCatalog.reals
    if not data then return end
    local now = dailyClock()
    local state = advisor:RoadmapState()
    local hidden = advisor:HiddenRecommendations() or {}
    local weekly = data.weekly
    local weeklyQuest = character.quest(weekly.id)
    local weeklyActive = weeklyQuest.active and weeklyQuest.state=="incomplete"
    local weeklyReady = weeklyActive and weeklyQuest.ready
    local objectives = weeklyActive and not weeklyReady and weeklyQuest.objectives
    local mode = advisor:RealsFocus()
    local selected, targets = {}, {data.maelstromTarget,data.adaptiveTarget}
    if enhancement(context) then
        for i,item in ipairs(targets) do
            local id = i==1 and "gear:maelstrom" or "gear:adaptive-assistant"
            local equipment = character.equipment[item.id]
            local needed = equipment=="needed"
            rememberGoal(advisor,id,needed,equipment=="owned" or equipment=="equipped",item.name)
            if needed and mode~="crates" and not hidden[id] then selected[#selected+1]=item end
        end
    end
    local budget = FC.ProgressionState.CurrencyBudget(character,selected,data.currency)
    if mode~="crates" then
        budget.surplus = nil
        budget.coverage = "equipment plan unavailable; curated targets are partial"
        if mode=="both" then
            candidates[#candidates+1]=catalogAction("roadmap.reals.incomplete.title","roadmap.reals.incomplete.body",
                "equipment:reals-coverage","equipment",72,{balance=budget.balance or "?"},data.url)
        end
    end
    character.realsBudget,character.realsFocus = budget,mode
    local target,remaining
    for i,item in ipairs(targets) do
        local entry = budget.entries[item.id]
        if entry then
            local id = i==1 and "gear:maelstrom" or "gear:adaptive-assistant"
            local body = entry.state=="purchase" and "roadmap.reals.purchase"
                or entry.state=="earn" and "roadmap.reals.budget" or "roadmap.reals.vendor"
            if i==1 and #selected==1 then
                body=entry.state=="purchase" and "roadmap.goal.buy" or entry.state=="earn" and "roadmap.goal.save"
                    or "roadmap.reals.totem.body"
            end
            local row = catalogAction(i==1 and "roadmap.reals.totem" or item.name,body,id,"equipment",
                entry.state=="purchase" and 110-i or 95-i,
                {target=item.name,cost=item.cost,balance=budget.balance,total=budget.required,
                    remaining=i==1 and #selected==1 and entry.remaining or budget.remaining},
                "https://www.wowhead.com/forever/item="..item.id)
            if #selected==1 and budget.balance then row.progress=math.min(1,budget.balance/item.cost) end
            candidates[#candidates+1]=row
            if entry.state=="earn" and not target then target,remaining=item.name,budget.remaining end
        end
    end
    if mode~="gear" and not hidden["economy:undermine-crate"] and budget.surplus and not target then
        if budget.surplus>=data.crate.cost then
            candidates[#candidates+1]=catalogAction("roadmap.crate.title","roadmap.crate.purchase",
                "economy:undermine-crate","equipment",51,{available=budget.surplus,cost=data.crate.cost},data.crate.url)
        elseif budget.remaining==0 then
            target,remaining="Damaged Undermine Supply Crate",data.crate.cost-budget.surplus
        end
    end
    local byDungeon = {}
    for _, row in ipairs(candidates) do
        if row.destination and row.destination.dungeon and not hidden[row.id] then
            byDungeon[row.destination.dungeon]=row
        end
    end
    local sources = {}
    for _, key in ipairs(data.bossSources) do sources[key]=true end
    for _, dungeon in ipairs(FC.SupportedDungeons or {}) do
        local objective = type(objectives)=="table" and weekly.dungeons[dungeon.key]
        local stillNeeded = objective and read(function()
            local progress = objectives[objective[1]]
            if progress then return progress.finished==false end
        end)
        local old = byDungeon[dungeon.key]
        if stillNeeded and old then
            old.roadmapLane = "weekly"
            old.roadmapScore = math.max(old.roadmapScore or 0,104)
            old.hint = weekly.name .. " — " .. objective[2]
        end
        if target and sources[dungeon.key] and byDungeon[dungeon.key] then
            local id = "daily-reals:"..dungeon.key
            local claimed = now and state and state.daily[id] and state.daily[id]>now
            local row = catalogAction(dungeon.name, claimed and "roadmap.reals.checked"
                or #selected>1 and "roadmap.reals.combined.run" or "roadmap.goal.reals", id,"daily",57,
                {target=target,remaining=remaining},data.url)
            row.dailyReward, row.dailyChecked = now~=nil, claimed
            if old then
                row.art, row.artCoords = old.art, old.artCoords
                row.destination, row.button = old.destination, old.button
                if not claimed and not hidden[id] then
                    if stillNeeded or (old.questCount or 0)>0 or (old.gearCount or 0)>0 or old.potentialItem then
                        row.roadmapScore=math.max(row.roadmapScore,old.roadmapScore or 0)+8
                        row[2]=old[2]
                        row.hasActiveQuests,row.quest,row.gearStatus,row.gearCount,row.gearItems =
                            old.hasActiveQuests,old.quest,old.gearStatus,old.gearCount,old.gearItems
                        row.questList,row.potentialItem=old.questList,old.potentialItem
                        row.preparation,row.activityReasons=old.preparation,old.activityReasons
                        if old.potentialItem then row.gearItems={old.potentialItem.name.." — "..old.potentialItem.source} end
                        old.combined=true
                    end
                end
            end
            if stillNeeded and not claimed and not hidden[id] then
                row.roadmapBody=#selected>1 and "roadmap.reals.combined.weekly" or "roadmap.goal.reals.weekly"
                row.roadmapValues.boss=objective[2]
                row.roadmapScore=row.roadmapScore+25
            end
            candidates[#candidates+1] = row
        end
    end
    local weeklyID="weekly:"..weekly.id
    rememberGoal(advisor,weeklyID,weeklyActive,weeklyQuest.state=="complete",weekly.name)
    if weeklyActive then
        candidates[#candidates+1] = catalogAction(weekly.name,weeklyReady and "roadmap.reals.weekly.turnin"
            or "roadmap.reals.weekly.run",weeklyID,"weekly",weeklyReady and 119 or 105,{},
            "https://www.wowhead.com/forever/quest="..weekly.id)
    end
    if enhancement(context) and type(GetInventoryItemID)=="function" then
        local knownRing = character.owned(272071)
        local left, right = character.slot(11), character.slot(12)
        local empty = left and left.empty or right and right.empty
        if knownRing==0 and empty and character.faction=="Horde" then
            local rep = character.reputation(2798)
            local reaction, current, low, high
            if rep then reaction, current, low, high = rep.standing, rep.current, rep.low, rep.high end
            if type(reaction)=="number" and reaction>=1 and reaction<=8 then
                local remaining = reaction==5 and type(current)=="number" and type(high)=="number"
                    and high>=current and high-current or nil
                local row = catalogAction("roadmap.signet.title",reaction>=6 and "roadmap.signet.vendor"
                    or remaining and "roadmap.signet.progress" or "roadmap.signet.queue",
                    "reputation:darkspear-signet","reputation",83,{remaining=remaining,reaction=reaction},
                    "https://www.wowhead.com/forever/item=272071")
                if remaining and type(low)=="number" and high>low then
                    row.progress=math.max(0,math.min(1,(current-low)/(high-low)))
                end
                candidates[#candidates+1]=row
            end
        end
    end
    local faction = character.faction
    local reputationRuns = {}
    for _, item in ipairs(FC.ProgressionCatalog.reputationGear or {}) do
        if context and context.class==item.class and context.tree==item.tree and item.factions[faction] then
            local factionID, factionName, vendor = (unpack or table.unpack)(item.factions[faction])
            local equipment = character.equipment[item.id]
            local goalID = "reputation:item:"..item.id
            rememberGoal(advisor,goalID,equipment=="needed",equipment=="owned" or equipment=="equipped",item.name)
            local rep = equipment=="needed" and character.reputation(factionID)
            if rep then
                local reaction, current, limit = rep.standing, rep.current, rep.high
                if type(reaction)=="number" and reaction>=1 and reaction<=8 then
                    local remaining = reaction==item.standing-1 and type(current)=="number" and type(limit)=="number"
                        and math.max(0,limit-current) or nil
                    local gold = character.gold
                    local priced = reaction>=item.standing and gold and gold<item.cost
                    local shortfall = priced and string.format("%.2f",(item.cost-gold)/10000)
                    local row = catalogAction("roadmap.av.item",priced and "roadmap.av.save"
                        or reaction>=item.standing and "roadmap.av.buy" or remaining and "roadmap.av.progress" or "roadmap.av.earn",
                        goalID,"reputation",84,{item=item.name,faction=factionName,where=vendor,
                            remaining=remaining,cost=string.format("%.2f",item.cost/10000),shortfall=shortfall},
                        "https://www.wowhead.com/forever/item="..item.id)
                    if reaction>=item.standing and type(gold)=="number" then
                        row.progress=math.min(1,gold/item.cost)
                    end
                    if reaction<item.standing and not hidden[goalID] then
                        local key=factionID..":"..item.standing
                        local run=reputationRuns[key]
                        if run then
                            run.activityReasons=run.activityReasons or {}
                            run.activityReasons[#run.activityReasons+1]={key=row.roadmapBody,values=row.roadmapValues}
                            row.combined=true
                        else
                            reputationRuns[key]=row
                        end
                    end
                    candidates[#candidates+1]=row
                end
            end
        end
    end
end

local function equipmentGoals(character, context, debug)
    local catalog = FC.ProgressionCatalog
    local goals = {}
    if not catalog or not context then return goals end
    local function evaluate(item, source)
        local result = FC.ProgressionState.EquipmentTarget(character,item)
        goals[item.id] = result
        if result=="replacement comparison unavailable" then
            local equipped, names = {}, {}
            local itemInfo= C_Item and C_Item.GetItemInfo or GetItemInfo
            for _, slotID in ipairs(item.slots) do
                local slot = character.slot(slotID)
                if slot and slot.item then
                    equipped[#equipped+1]=slot.item
                    names[#names+1]=read(itemInfo,slot.item) or tostring(slot.item)
                end
            end
            local loaded = read(itemInfo,item.id)~=nil
            character.gearReviews[#character.gearReviews+1]={item=item,source=source,equipped=names}
            result=("curated guide found; client item cache %s; worn IDs %s; outfit comparison unavailable")
                :format(loaded and "ready" or "missing",table.concat(equipped,","))
        end
        if debug then debug(item,source,result) end
    end
    for dungeon, items in pairs(catalog.dungeonItems) do
        for _, item in ipairs(items) do
            if item.slots and item.specs[context.class] and (not item.tree or item.tree==context.tree) then
                evaluate(item,dungeon)
            end
        end
    end
    if character.level>=60 and enhancement(context) then
        evaluate(catalog.reals.maelstromTarget,"Pix Xizzix")
        local first,second=character.slot(13),character.slot(14)
        if first and second and (first.empty and second.empty or first.item==22321 or second.item==22321) then
            evaluate(catalog.reals.adaptiveTarget,"Pix Xizzix")
        elseif debug then
            debug(catalog.reals.adaptiveTarget,"Pix Xizzix","trinket alternative requires a separate available slot")
        end
    end
    for _, item in ipairs(catalog.reputationGear or {}) do
        local faction = item.factions[character.faction]
        if faction and item.class==context.class and item.tree==context.tree then evaluate(item,faction[3]) end
    end
    return goals
end

function Advisor:BuildRoadmap(level, context, progression)
    if type(level) ~= "number" or level < 1 then return stages.early.key, {} end
    local stage = level >= 60 and stages.endgame or level >= 50 and stages.preRaid
        or level >= 20 and stages.middle or stages.early
    progression = progression or {}
    local hidden = self:HiddenRecommendations() or {}
    local character = FC.ProgressionState.Capture(read,level,context)
    if progression.full then
        character.gearReviews = {}
        character.equipment = equipmentGoals(character,context,progression.debugEquipment)
    end
    local candidates = self:GetActions(level, context, progression.full and character or nil)
    local function add(row) if row then candidates[#candidates+1] = row end end
    local systems = FC.ProgressionSystems
    local focus = self:GetProgressionFocus()
    for _, review in ipairs(character.gearReviews or {}) do
        local item=review.item
        local row=catalogAction(item.name,"roadmap.gear.guide_candidate","gear:review:"..item.id,"equipment",76,
            {item=item.name,where=review.source,worn=table.concat(review.equipped,", ")},
            "https://www.wowhead.com/forever/item="..item.id)
        add(row)
    end
    local attunement=onyxiaAction(level, progression.full and character or nil, focus)
    if attunement and attunement.activityDungeon and not hidden[attunement.id] then
        for _, row in ipairs(candidates) do
            if row.destination and row.destination.dungeon==attunement.activityDungeon and not hidden[row.id] then
                row.activityReasons={{key=attunement[2], values=attunement.detailValues}}
                row.questCount=(row.questCount or 0)+1
                row.questName=row.questName or attunement[1]
                attunement.combined=true
                break
            end
        end
    end
    add(attunement)
    if not progression.full then add(reputationAction(level, context, progression.professions)) end
    add(progression.practice)
    addCatalogActions(level, context, candidates)
    if systems then
        systems.Collect(level, focus, read, function(title, body, id, lane, score, values, url, progress)
            local row=catalogAction(title, body, id, lane, score, values, url)
            row.progress=progress
            add(row)
        end, character, progression.full and self:RoadmapState(),hidden,progression.professions)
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
        if not progression.full or focus=="pve" then
            raidActions(type(keyCount) == "number" and keyCount > 0, candidates, progression.full)
        end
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
            if row.activityReasons then row.roadmapScore=math.max(row.roadmapScore,attunement.roadmapScore) end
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
            if row.enchantSuggestion then
                local arcanum=row.enchantSuggestion=="Arcanum of Rapidity"
                row.roadmapBody = arcanum and "roadmap.enchant.rapidity" or "roadmap.enchant.specific"
                row.roadmapValues = {enchant=row.enchantSuggestion,
                    start=character.faction=="Horde" and "Sage Korolusk, Camp Mojache" or "Scholar Runethorn, Feathermoon Stronghold"}
                if arcanum and character.quest(character.faction=="Horde" and 7481 or 7482).state=="complete" then
                    row.roadmapBody="roadmap.enchant.rapidity.ready"
                end
                row.destination = {tab="Resources",roadmapSource={row[1],row.roadmapBody,
                    arcanum and "https://www.wowhead.com/forever/quest=7483" or
                    "https://www.wowhead.com/forever/guide/classes/shaman/enhancement/enchants-consumables-pve-dps",row.roadmapValues}}
            end
        elseif category == "training" then
            row.roadmapLane, row.roadmapScore = "training", 120
            row.roadmapBody, row.roadmapValues = "roadmap.training.body", {ability=row[2]}
        end
    end
    if not progression.full and level >= 50 and not hasUpgrade and not progression.bestGear and not progression.almostGear then
        local row = action("roadmap.gear.title", "roadmap.gear.body", nil, {tab="Gear"})
        row.id, row.roadmapLane, row.roadmapScore = "equipment:preraid", "equipment", 75
        add(row)
    end
    if level>=60 and progression.full then
        addEndgameObjectives(self,context,candidates,character)
    end
    local state = progression.full and self:RoadmapState()
    if progression.debugState then progression.debugState(character) end
    table.sort(candidates, function(a, b)
        local function priority(row)
            if row.dailyChecked then return -1 end
            if progression.full and (row.id=="reputation:889" or row.id=="reputation:890") then return -3 end
            if row.optional and not (state and state.pins[row.id]) then return -2 end
            return (row.roadmapScore or 0) + (systems and systems.PriorityBonus(focus,row) or 0)
                + (state and state.pins[row.id] and 1000 or 0)
        end
        local first, second = priority(a), priority(b)
        if first ~= second then return first > second end
        return (a.id or a[1]) < (b.id or b[1])
    end)
    local actions, included = {}, {}
    for _, row in ipairs(candidates) do
        local lane = row.roadmapLane or row.id
        local cosmetic = progression.full and (row.id=="reputation:889" or row.id=="reputation:890")
        local dungeon = row.destination and row.destination.dungeon
        local cleared = dungeon and (progression.completedDungeons or {})[dungeon]
        local repeatWithoutOpportunity = lane=="dungeon" and cleared and (row.gearCount or 0) == 0 and not row.potentialItem
            and (row.questCount or 0) == 0
        local genericDungeon = progression.full and level==60 and lane=="dungeon" and (row.gearCount or 0)==0
            and (row.questCount or 0)==0 and not row.potentialItem
        if progression.full and (row.roadmapLane=="legacy" or level==60 and row.roadmapLane=="riding"
            or level==60 and row.roadmapLane=="preparation"
            or row.id=="pvp:honor-cap"
            or row.id:find("^raid:prepare:") or cosmetic) then
            row.optional=true
        end
        row.roadmapPrimaryEligible=not cosmetic and (not row.optional or state and state.pins[row.id])
        local rejection = row.combined and "merged" or genericDungeon and "no verified benefit"
            or repeatWithoutOpportunity and "already cleared without active benefit" or hidden[row.id] and "hidden"
            or progression.full and row.id=="pvp:queue" and "no specific target"
            or progression.full and row.id=="legacy:track" and "challenge state unavailable"
            or cosmetic and focus~="completionist"
                and not (state and state.pins[row.id]) and "collection goal not selected"
        if progression.debug then progression.debug(row, rejection) end
        if lane and not rejection
            and (not progression.full or row.id~="pvp:queue")
            and (progression.full or not included[lane]) then
            actions[#actions+1], included[lane] = row, true
            if not progression.full and #actions == 4 then break end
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
    "CURRENCY_DISPLAY_UPDATE", "PLAYER_MONEY", "MAJOR_FACTION_RENOWN_LEVEL_CHANGED", "PVP_MATCH_COMPLETE",
    "ADDON_LOADED", "TRADE_SKILL_SHOW", "TRADE_SKILL_UPDATE",
    "TRADE_SKILL_CLOSE", "CRAFT_SHOW", "CRAFT_UPDATE", "CRAFT_CLOSE", "NEW_RECIPE_LEARNED"}
local trainer = CreateFrame("Frame")
for _, event in ipairs({"TRAINER_SHOW", "TRAINER_CLOSED"}) do pcall(trainer.RegisterEvent, trainer, event) end
trainer:SetScript("OnEvent", function(_, event) Advisor.trainerOpen = event == "TRAINER_SHOW" end)
