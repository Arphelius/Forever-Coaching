local FC = ForeverCoaching
local systems = {}
FC.ProgressionSystems = systems

local focusNames = {"balanced", "leveling", "pve", "pvp", "professions", "completionist"}
systems.focusNames = focusNames
local weights = {
    leveling={outdoor=30,training=14,talent=14,riding=18,questline=12},
    pve={dungeon=24,raid=20,equipment=18,preparation=12},
    pvp={pvp=42},
    professions={profession=48,reputation=20},
    completionist={legacy=46,riding=18,reputation=20,questline=15},
}
local function number(value)
    if not (issecretvalue and issecretvalue(value)) and type(value)=="number"
        and value>=0 and value<math.huge then return value end
end
local function field(data,key)
    if type(data)=="table" then return number(data[key]) end
end

function systems.IsFocus(value)
    for _, name in ipairs(focusNames) do if name==value then return true end end
    return false
end

function systems.PriorityBonus(focus,row)
    local preferences = weights[focus]
    return preferences and preferences[row.roadmapLane] or 0
end

function systems.Collect(level, focus, read, add)
    local data = FC.ProgressionCatalog and FC.ProgressionCatalog.systems
    if not data then return end
    local faction = read(UnitFactionGroup,"player")
    local _, race = read(UnitRace,"player")
    local _, class = read(UnitClass,"player")
    local trainer = data.riding.trainers[race]
    local spell = level>=60 and data.riding.journeyman or data.riding.apprentice
    local learned = read(IsPlayerSpell,spell)
    if level>=40 and learned==false and (trainer or class=="WARLOCK" or class=="PALADIN") then
        local classMount = class=="WARLOCK" or class=="PALADIN"
        local gold = not classMount and number(read(GetMoney))
        local cost = level>=60 and data.riding.swiftGold or data.riding.basicGold
        local content = classMount and "roadmap.riding.class" or gold and "roadmap.riding.savings" or "roadmap.riding.body"
        add("roadmap.riding.title",content,"riding:"..spell,"riding",86,
            {where=trainer,level=level>=60 and 60 or 40,speed=level>=60 and 100 or 60,
                gold=gold and math.floor(gold/10000),cost=cost},data.riding.url,
            gold and math.min(1,gold/(cost*10000)))
    end
    if focus=="completionist" and level>=25 then
        add("roadmap.legacy.title","roadmap.legacy.body","legacy:track","legacy",47,{},data.legacy)
    end
    if level<10 then return end
    local pvp = data.pvp
    local honorInfo = read(C_CurrencyInfo and C_CurrencyInfo.GetCurrencyInfo,pvp.honor)
    local rankInfo = read(C_MajorFactions and C_MajorFactions.GetMajorFactionData,pvp.faction)
    local honor = field(honorInfo,"quantity")
    local honorCap = field(honorInfo,"maxQuantity")
    local rank = field(rankInfo,"renownLevel")
    local earned = field(rankInfo,"renownReputationEarned")
    local threshold = field(rankInfo,"renownLevelThreshold")
    local vendor = pvp.vendors[faction]
    local questAPI = C_QuestLog
    if level>=60 and questAPI then
        for _, quest in ipairs(pvp.quests) do
            local index = number(read(questAPI.GetLogIndexForQuestID,quest.id))
            if index and index>0 and read(questAPI.IsQuestFlaggedCompleted,quest.id)==false then
                local turnIn = read(questAPI.IsComplete,quest.id)==true
                add("roadmap.pvp.quest.title",turnIn and "roadmap.pvp.quest.turnin" or quest.body,
                    "pvp:quest:"..quest.id,"pvp",turnIn and 115 or 74,
                    {week=quest.week,honor=quest.honor,points=quest.points},
                    "https://www.wowhead.com/forever/quest="..quest.id)
            end
        end
    end
    local warsong = pvp.warsong[faction]
    if warsong and (focus=="pvp" or focus=="completionist") then
        local reputation = read(C_Reputation and C_Reputation.GetFactionDataByID,warsong.id)
        local reaction = field(reputation,"reaction")
        if reaction and reaction>=1 and reaction<8 then
            add("roadmap.pvp.reputation.title","roadmap.pvp.reputation.body",
                "reputation:"..warsong.id,"reputation",62,
                {faction=warsong.name,reward=warsong.reward,where=pvp.battlemasters[faction]},
                "https://www.wowhead.com/forever/guide/pvp/warsong-gulch-overview-guide")
        end
    end
    if not vendor or (focus~="pvp" and not (honor and honorCap and honorCap>0 and honor>=honorCap*.9)) then return end
    local insignia = pvp.insignia[faction]
    if insignia and rank and rank>=2 and honor and honor>=5250
        and (number(read(GetMoney)) or 0)>=15000 and GetInventoryItemID then
        local count = number(read(C_Item and C_Item.GetItemCount or GetItemCount,insignia.id,true))
        local hasEmptySlot = read(function()
            return GetInventoryItemID("player",13)==nil or GetInventoryItemID("player",14)==nil
        end)
        if count==0 and hasEmptySlot then
            add("roadmap.pvp.insignia.title","roadmap.pvp.insignia.body","pvp:insignia",
                "pvp",92,{where=insignia.where},"https://www.wowhead.com/forever/item="..insignia.id)
        end
    end
    if honor and honorCap and honorCap>0 and honor>=honorCap*.9 then
        add("roadmap.pvp.vendor.title","roadmap.pvp.vendor.body","pvp:honor-cap","pvp",86,
            {honor=honor,cap=honorCap,where=vendor},pvp.url)
    end
    local maps = {}
    for _, map in ipairs(pvp.battlegrounds) do
        if level>=map.level then maps[#maps+1]=map.name end
    end
    local body = rank and rank<=14 and earned and threshold and threshold>0 and earned<=threshold
        and "roadmap.pvp.queue.rank" or "roadmap.pvp.queue.body"
    add("roadmap.pvp.queue.title",body,"pvp:queue","pvp",60,
        {maps=table.concat(maps,", "),where=pvp.battlemasters[faction],rank=rank,
            earned=earned,threshold=threshold},pvp.url)
end
