-- Generated from data/forever-dungeons.json. Names are the supported scope, not invented Warcraft Logs IDs.
ForeverCoaching=ForeverCoaching or {}
ForeverCoaching.SupportedDungeons={{["key"]="hall-of-thanes",["name"]="Hall of Thanes",["aliases"]={"Halls of Thanes"}},{["key"]="ragefire-chasm",["name"]="Ragefire Chasm",["aliases"]={}},{["key"]="ruins-of-lordaeron",["name"]="Ruins of Lordaeron",["aliases"]={}},{["key"]="deadmines",["name"]="Deadmines",["aliases"]={"The Deadmines"}},{["key"]="wailing-caverns",["name"]="Wailing Caverns",["aliases"]={"Wailing Cavers"}},{["key"]="shadowfang-keep",["name"]="Shadowfang Keep",["aliases"]={}},{["key"]="blackfathom-deeps",["name"]="Blackfathom Deeps",["aliases"]={}},{["key"]="excavation-site-wetlands",["name"]="Excavation Site: Wetlands",["aliases"]={}},{["key"]="the-stockade",["name"]="The Stockade",["aliases"]={"The Stockades","Stockades"}},{["key"]="city-of-dalaran",["name"]="City of Dalaran",["aliases"]={"Dalaran"},["finalEncounterID"]=3303},{["key"]="gnomeregan",["name"]="Gnomeregan",["aliases"]={"Gnomergan"}},{["key"]="razorfen-kraul",["name"]="Razorfen Kraul",["aliases"]={}},{["key"]="scarlet-monastery-graveyard",["name"]="Scarlet Monastery: Graveyard",["aliases"]={}},{["key"]="scarlet-monastery-library",["name"]="Scarlet Monastery: Library",["aliases"]={}},{["key"]="the-drowned-city",["name"]="The Drowned City",["aliases"]={}},{["key"]="scarlet-monastery-armory",["name"]="Scarlet Monastery: Armory",["aliases"]={"Scarlet Monastery: Armoury"}},{["key"]="scarlet-monastery-cathedral",["name"]="Scarlet Monastery: Cathedral",["aliases"]={"Scarlet Monatery: Cathedral"}},{["key"]="razorfen-downs",["name"]="Razorfen Downs",["aliases"]={}},{["key"]="uldaman",["name"]="Uldaman",["aliases"]={}},{["key"]="kroldok-stronghold",["name"]="Krol'dok Stronghold",["aliases"]={}},{["key"]="zul-farrak",["name"]="Zul'Farrak",["aliases"]={"Zul'Farrack"}},{["key"]="maraudon",["name"]="Maraudon",["aliases"]={}},{["key"]="alcaz-prison",["name"]="Alcaz Prison",["aliases"]={}},{["key"]="sunken-temple",["name"]="Sunken Temple",["aliases"]={"The Temple of Atal'Hakkar","Temple of Atal'Hakkar"}},{["key"]="blackrock-depths",["name"]="Blackrock Depths",["aliases"]={}},{["key"]="lower-blackrock-spire",["name"]="Lower Blackrock Spire",["aliases"]={}},{["key"]="upper-blackrock-spire",["name"]="Upper Blackrock Spire",["aliases"]={}},{["key"]="dire-maul-east",["name"]="Dire Maul: East",["aliases"]={}},{["key"]="dire-maul-west",["name"]="Dire Maul: West",["aliases"]={}},{["key"]="dire-maul-north",["name"]="Dire Maul: North",["aliases"]={}},{["key"]="blackmaw-hold",["name"]="Blackmaw Hold",["aliases"]={}},{["key"]="stratholme-living",["name"]="Stratholme: Living",["aliases"]={}},{["key"]="stratholme-undead",["name"]="Stratholme: Undead",["aliases"]={"Stratholme: UD"}},{["key"]="scholomance",["name"]="Scholomance",["aliases"]={}},{["key"]="shapers-terrace",["name"]="Shaper's Terrace",["aliases"]={"The Shaper's Terrace"}}}
-- Recommended character levels from https://foreverjournal.pro/.
ForeverCoaching.DungeonLevels={
 ['hall-of-thanes']={13,20},['ragefire-chasm']={13,18},['ruins-of-lordaeron']={15,22},
 deadmines={17,26},['wailing-caverns']={15,24},['shadowfang-keep']={20,30},
 ['blackfathom-deeps']={24,32},['excavation-site-wetlands']={26,33},['the-stockade']={24,32},
 ['city-of-dalaran']={28,35},gnomeregan={29,38},['razorfen-kraul']={29,38},
 ['scarlet-monastery-graveyard']={30,38},['scarlet-monastery-library']={33,41},
 ['the-drowned-city']={35,42},['scarlet-monastery-armory']={36,44},['scarlet-monastery-cathedral']={38,46},
 ['razorfen-downs']={37,46},uldaman={41,51},['kroldok-stronghold']={40,47},
 ['zul-farrak']={44,54},maraudon={46,55},['alcaz-prison']={48,55},['sunken-temple']={50,60},
 ['blackrock-depths']={52,60},['lower-blackrock-spire']={55,60},['upper-blackrock-spire']={59,60},
 ['dire-maul-east']={54,60},['dire-maul-west']={56,60},['dire-maul-north']={56,60},
 ['blackmaw-hold']={55,60},['stratholme-living']={58,60},['stratholme-undead']={58,60},
 scholomance={58,60},['shapers-terrace']={58,60},
}

-- Returns matching entries in the same order as the instance catalog.
function ForeverCoaching:GetDungeonsForLevel(level)
    local matches = {}
    if type(level) ~= "number" or level % 1 ~= 0 or level < 1 or level > 60 then
        return matches
    end

    for _, dungeon in ipairs(self.SupportedDungeons) do
        local range = self.DungeonLevels[dungeon.key]
        if range and level >= range[1] and level <= range[2] then
            matches[#matches + 1] = dungeon
        end
    end
    return matches
end
