local FC = ForeverCoaching
local wowhead = "https://www.wowhead.com/forever/"
FC.ProgressionCatalog = {
    schema = 1, gameVersion = "1.60.1", verified = "2026-12-14",
    zoneSource = wowhead .. "guide/the-wow-forever-completionists-guide-quests-zones-rares-lore-35389",
    -- Suggested leveling bands, not entry requirements.
    zones = {
        {1429, "Elwynn Forest", 1, 14, "Goldshire", "Alliance"},
        {1426, "Dun Morogh", 1, 14, "Kharanos", "Alliance"},
        {1438, "Teldrassil", 1, 14, "Dolanaar", "Alliance"},
        {1411, "Durotar", 1, 14, "Razor Hill", "Horde"},
        {1412, "Mulgore", 1, 14, "Bloodhoof Village", "Horde"},
        {1420, "Tirisfal Glades", 1, 14, "Brill", "Horde"},
        {1436, "Westfall", 8, 24, "Sentinel Hill", "Alliance", "deadmines"},
        {1439, "Darkshore", 8, 24, "Auberdine", "Alliance"},
        {1432, "Loch Modan", 8, 24, "Thelsamar", "Alliance"},
        {1413, "The Barrens", 8, 30, "The Crossroads", "Horde", "wailing-caverns"},
        {1421, "Silverpine Forest", 8, 24, "The Sepulcher", "Horde", "shadowfang-keep"},
        {1433, "Redridge Mountains", 13, 30, "Lakeshire", "Alliance"},
        {1440, "Ashenvale", 18, 34, "Astranaar", "Alliance"},
        {1440, "Ashenvale", 18, 34, "Splintertree Post", "Horde"},
        {1424, "Hillsbrad Foothills", 18, 34, "Southshore", "Alliance", "city-of-dalaran"},
        {1424, "Hillsbrad Foothills", 18, 34, "Tarren Mill", "Horde", "city-of-dalaran"},
        {1443, "Desolace", 28, 44, "Nijel’s Point", "Alliance"},
        {1443, "Desolace", 28, 44, "Shadowprey Village", "Horde"},
        {1434, "Stranglethorn Vale", 28, 50, "Booty Bay"},
        {1446, "Tanaris", 38, 54, "Gadgetzan"},
        {1444, "Feralas", 38, 54, "Feathermoon Stronghold", "Alliance"},
        {1444, "Feralas", 38, 54, "Camp Mojache", "Horde"},
        {1449, "Un’Goro Crater", 45, 60, "Marshal’s Refuge"},
        {1452, "Winterspring", 53, 60, "Everlook"},
        {1451, "Silithus", 53, 60, "Cenarion Hold"},
    },
    chains = {
        {key="drakkisath-trinket", faction="Alliance", classes={MAGE=true,WARLOCK=true},
            level=55, emptyTrinket=true, score=103, gain="Eye of the Beast", steps={
                {5089, "General Drakkisath’s Command", "Overlord Wyrmthalak in Lower Blackrock Spire", "Loot the command and deliver it to Marshal Maxwell in Burning Steppes."},
                {5102, "General Drakkisath’s Demise", "Marshal Maxwell in Burning Steppes", "Defeat General Drakkisath in Upper Blackrock Spire, then compare the reward options before choosing a trinket."},
            }},
        {key="warrior-stance", class="WARRIOR", level=30, spell=2458, score=112,
            gain="Berserker Stance", steps={
                {1718, "The Islander", "your Warrior trainer", "Travel to Fray Island off the Barrens coast and find Klannoc Macleod."},
                {1719, "The Affray", "Klannoc Macleod on Fray Island", "Enter the arena, defeat the challengers and Big Will, then return to Klannoc."},
            }},
        {key="dalaran-key", faction="Alliance", level=30, max=34, item=277507, score=102,
            gain="Dalaran Sewer Key", steps={
                {92432, "An Alarming Request", "Emissary Jacques in Southshore", "Take the request to the Image of Archmage Modera outside Dalaran."},
                {96984, "Heart of Disruption", "Image of Archmage Modera outside Dalaran", "Ask Modera for the key before entering. Bring back the Arcane Mote to finish the dungeon quest."},
            }},
        {key="dalaran-key", faction="Horde", level=30, max=34, item=277507, score=102,
            gain="Dalaran Sewer Key", steps={
                {544, "Prison Break In", "Magus Wordeen Voidglare in Tarren Mill", "Pick up Key to the City on the same visit and recover the traitors’ artifacts."},
                {93680, "Key to the City", "Magus Wordeen Voidglare in Tarren Mill", "Recover the Grimy Key while dealing with the traitors around Dalaran."},
                {545, "Dalaran Patrols", "Magus Wordeen Voidglare in Tarren Mill", "Defeat the patrol targets listed in your quest log."},
                {92434, "Blood in the Streets", "Magus Wordeen Voidglare in Tarren Mill", "Follow the route to the Image of Archmage Modera outside Dalaran."},
                {96984, "Heart of Disruption", "Image of Archmage Modera outside Dalaran", "Get the sewer key from Modera and enter to recover the Arcane Mote."},
            }},
    },
    dungeonItems = {
        -- Armor type and level are checked against the live client before display.
        deadmines = {{id=5193, slot=15, slotName="Back", equip="INVTYPE_CLOAK",
            name="Cape of the Brotherhood", source="Edwin VanCleef",
            specs={ROGUE=true,HUNTER=true}, stats={"ITEM_MOD_AGILITY_SHORT","ITEM_MOD_STAMINA_SHORT"}}},
    },
}
FC.ProgressionCatalog.systems = {
    legacy = "https://worldofwarcraft.blizzard.com/en-us/news/24307383",
    riding = {
        url=wowhead.."guide/unlocking-riding-skill-mounts",
        apprentice=33388, journeyman=33391,
        trainers={Human="Randal Hunter at Eastvale Logging Camp", Dwarf="Ultham Ironhorn at Gol’Bolar Quarry",
            NightElf="Jartsam in Darnassus", Gnome="Binjy Featherwhistle in Kharanos",
            Skyborne="Genn Fairweather on Zephras Isle", Orc="Kildar in Orgrimmar",
            Scourge="Velma Warnam in Brill", Tauren="Kar Stormsinger in Bloodhoof Village",
            Troll="Xar’Ti in Sen’jin Village"},
    },
    pvp = {
        url=wowhead.."guide/pvp-overview-ranking-rewards",
        honor=1792, faction=2800,
        vendors={Alliance="Master Sergeant Biggins at Champions’ Hall, Stormwind (75.2, 67.6)",
            Horde="Sergeant Ba’sha at Hall of Legends, Orgrimmar (41.6, 68.6)"},
        insignia={
            Alliance={id=274445,where="Master Sergeant Biggins at Champions’ Hall, Stormwind"},
            Horde={id=274444,where="Brave Stonehide in Orgrimmar"},
        },
        battlemasters={Alliance="the battlemasters in Stormwind Keep",Horde="the battlemasters in Orgrimmar"},
        warsong={
            Alliance={id=890,name="Silverwing Sentinels",reward="Silverwing Battle Tabard"},
            Horde={id=889,name="Warsong Outriders",reward="Warsong Battle Tabard"},
        },
        battlegrounds={{level=10,name="Warsong Gulch"},{level=20,name="Arathi Basin"},
            {level=30,name="Darkspear Islands"},{level=51,name="Alterac Valley"}},
        quests={
            {id=96912,week=1,honor=300,points=500,body="roadmap.pvp.duels"},
            {id=96913,week=2,honor=300,points=500,body="roadmap.pvp.wsg"},
            {id=96914,week=3,honor=300,points=500,body="roadmap.pvp.wsg_kills"},
            {id=96915,week=4,honor=300,points=750,body="roadmap.pvp.ab"},
            {id=96916,week=5,honor=300,points=750,body="roadmap.pvp.ab_kills"},
            {id=96917,week=6,honor=300,points=750,body="roadmap.pvp.islands"},
        },
    },
}
