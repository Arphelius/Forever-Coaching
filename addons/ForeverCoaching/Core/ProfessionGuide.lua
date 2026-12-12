local FC=ForeverCoaching
local G={};FC.ProfessionGuide=G
local root='https://www.wowhead.com/forever/guide/'
G.sources={overview=root..'professions/overview',alchemy=root..'professions/alchemy-overview-trainer-locations-recipes',engineering=root..'professions/engineering-overview-trainer-locations-recipes',firstAid=root..'professions/first-aid/overview'}
G.goals={
 {id='leveling',label='Leveling',icon='Interface\\Icons\\INV_Misc_Book_09'},
 {id='dungeons',label='Dungeons',icon='Interface\\Icons\\INV_Misc_Key_03'},
 {id='raids',label='Raids',icon='Interface\\Icons\\INV_Misc_Head_Dragon_01'},
 {id='pvp',label='PvP',icon='Interface\\Icons\\Ability_DualWield'},
 {id='gold',label='Gold',icon='Interface\\Icons\\INV_Misc_Coin_01'},
}
for _,entry in ipairs(G.goals)do entry.value=entry.id end
local primary={
 Alchemy={'Make role-appropriate elixirs and Mana potions. Finished consumables can also be bought, so the main benefit is control over supply.'},
 Blacksmithing={'Make metal weapons and armor. Value depends on whether a recipe upgrades a slot your build can use.'},
 Enchanting={'Disenchant spare items and apply equipment bonuses. Compare the material cost with buying the same enchant from another player.'},
 Engineering={'Make explosives and gadgets for extra control or area pressure. Check each item for a skill requirement and avoid breaking crowd control.'},
 Herbalism={'Gather herbs for Alchemy or sell them. Its value depends on your farming route and realm prices.'},
 Leatherworking={'Make leather and mail armor. Favor recipes that match your role and current armor access.'},
 Mining={'Gather ore and stone for Engineering or Blacksmithing, or sell them. Mining is a supply choice.'},
 Skinning={'Collect hides from beasts for Leatherworking or sell them. It is most efficient when your route already includes beasts.'},
 Tailoring={'Turn looted cloth into cloth gear and bags. Cloth upgrades matter most to cloth wearers, while bags are useful to any class.'},
}
local partners={Alchemy='Herbalism',Blacksmithing='Mining',Enchanting='Tailoring',Engineering='Mining',Leatherworking='Skinning',Tailoring='Enchanting'}
local pairingNotes={
 Alchemy='Herbalism supplies the herbs.',
 Blacksmithing='Mining supplies the ore and stone.',
 Enchanting='Tailoring makes extra cloth pieces to disenchant.',
 Engineering='Mining covers many of the metal and stone costs.',
 Leatherworking='Skinning supplies hides from beasts.',
 Tailoring='Enchanting lets you disenchant spare pieces and prepare your upgrades.',
}
local armor={WARRIOR='Blacksmithing',PALADIN='Blacksmithing',HUNTER='Leatherworking',ROGUE='Leatherworking',
 DRUID='Leatherworking',SHAMAN='Leatherworking',MAGE='Tailoring',PRIEST='Tailoring',WARLOCK='Tailoring'}
local weaponNeeds={
 WARRIOR={'two-handed weapon upgrades','weapons suited to your Fury build','defensive armor and a suitable weapon'},
 PALADIN={'healing and Mana gear','shield-compatible defensive gear and Mana','a strong two-handed weapon'},
 HUNTER={'ranged and pet-support gear','ranged attack stats','gear for your melee-oriented attacks'},
 ROGUE={'poison and melee damage gear','sustained melee damage gear','burst damage gear'},
 DRUID={'spell damage and Mana gear','form-appropriate physical damage gear','healing and Mana gear'},
 SHAMAN={'spell damage and Mana mail','physical damage and Mana mail','healing and Mana mail'},
 MAGE={'Arcane damage and Mana gear','Fire damage gear','Frost damage gear'},
 PRIEST={'spell gear for your Discipline build','healing and Mana gear','Shadow damage gear'},
 WARLOCK={'damage-over-time spell gear','spell gear for your demon-supported build','burst spell damage gear'},
}
local allPrimary={'Alchemy','Blacksmithing','Enchanting','Engineering','Herbalism','Leatherworking','Mining','Skinning','Tailoring'}
-- Brackets are a suggested route. Skill gates and recipe sources are listed separately.
local training={
 Leatherworking={
  trainers={{'Kamari — The Drag, Orgrimmar','Darianna — Craftsmen’s Terrace, Darnassus'},
   {'Una — Thunder Bluff','Telonis — Darnassus'},{'Hahrana Ironhide — Camp Mojache, Feralas','Drakk Stonehand — Aerie Peak, Hinterlands'}},
  routes={
   {'1–75','Convert scraps to Light Leather. Use Light Armor Kits or Cured Light Hide, then Embossed Leather Gloves. Save cured hides for Embossed Leather Pants.'},
   {'75–150','Cure Medium Hides and make Fine Leather Belts. Turn both into Dark Leather Belts. If hides are scarce, use Dark Leather Pants and Hillman’s Leather Gloves. Cure Heavy Hides for the next bracket.'},
   {'150–225','Use Barbaric Shoulders and Guardian Gloves if you have Cured Heavy Hides. Follow with Barbaric Harness, Nightscape Headband and Nightscape Pants. Bring thread and Iron Buckles.'},
   {'225–300','Take Nightscape Pants to 235, Wicked Leather Gauntlets to 265, and Runic Leather Headbands to 300. The gauntlet pattern comes from Werg Thickblade in Tirisfal Glades or Leonard Porter in Western Plaguelands. Buy the headband pattern from Jase Farlane in Eastern Plaguelands. Both bind on pickup.'},
  },
  recipes='Armor kits fill empty enhancement slots while leveling. Save Fine Leather Belts and Cured Medium Hides for Dark Leather Belts. Budget 8 Rugged Leather, 1 Black Dye and 1 Rune Thread per Wicked Leather Gauntlets craft. Each Runic Leather Headband uses 14 Rugged Leather, 10 Runecloth and 1 Rune Thread. Compare high-end patterns against your gear before buying rare materials.',
 },
 Alchemy={
  trainers={{'Doctor Marsh — Undercity','Vosur Brakthel — Tinker Town, Ironforge'},
   {'Master Mycologist Shurome — Felwood','Master Mycologist Shurome — Felwood'},
   {'Rogvar — Stonard, Swamp of Sorrows','Kylanna Windwhisper — Feathermoon Stronghold, Feralas'}},
  routes={
   {'1–75','Begin with Silverleaf elixirs, then use Elixir of Minor Defense and Minor Mana Potion. Buy Empty Vials near the trainer.'},
   {'75–150','Use Elixir of Minor Fortitude or Rage Potion if its vendor recipe is available. Continue with Elixir of Wisdom, Lesser Mana Potion and Fire Oil. Keep Fire Oil for the next bracket.'},
   {'150–225','Use Elixir of Fire Power and Mana Potion. Buy Nature Protection Potion from Pestlezugg in Gadgetzan or Glyx Brewright in Booty Bay and use it from around 195. Pack Leaded Vials.'},
   {'225–300','Use Elixir of Greater Intellect and Stonescale Oil where cheap. From around 265, use Superior Mana Potion or Elixir of Greater Defense according to prices. Check Algernon in Undercity or Ulthir in Darnassus for Superior Mana Potion.'},
  },
  recipes='Buy Philosopher’s Stone and Transmute: Arcanite recipes from Alchemist Pestlezugg in Gadgetzan. Learn Arcanite at 275 and keep the stone in your bags. In Forever, standard healing potions come from First Aid.',
 },
 Engineering={
  trainers={{'Nogg — Orgrimmar','Sprite Jumpsprocket — Dwarven District, Stormwind'},
   {'Roxxik — Orgrimmar','Springspindle Fizzlegear — Ironforge'},
   {'Buzzek Bracketswing — Gadgetzan, Tanaris','Buzzek Bracketswing — Gadgetzan, Tanaris'}},
  routes={
   {'1–75','Make Rough Blasting Powder, Copper Bolts and an Arclight Spanner. Turn spare parts into Rough Copper Bombs.'},
   {'75–150','Use Coarse Blasting Powder and Coarse Dynamite, then Bronze Tubes and Standard Scopes. Keep Heavy Blasting Powder and Whirring Bronze Gizmos for Explosive Sheep.'},
   {'150–225','Make Bronze Framework for Explosive Sheep. Use Solid Blasting Powder, a Gyromatic Micro-Adjustor, Iron Grenades and Mithril Tubes. Save powder for Unstable Triggers and make Mithril Casings.'},
   {'225–300','Use your casings and triggers for Hi-Explosive Bombs, then make Dense Blasting Powder. Get Thorium Widget from Sovik in Orgrimmar or Gearcutter Cogspinner in Ironforge. Use widgets and Thorium Grenades, then finish with Thorium Tubes or Thorium Shells if you have the schematic.'},
  },
  recipes='Keep your Arclight Spanner and Gyromatic Micro-Adjustor. Iron Grenade requires Engineering 175 to use and Thorium Grenade requires 260. Scopes, ammunition and gadgets have their own equipment and usage rules.',
 },
 Blacksmithing={
  trainers={{'Saru Steelfury — Orgrimmar','Bengus Deepforge — Ironforge'},
   {'Saru Steelfury — Orgrimmar','Bengus Deepforge — Ironforge'},
   {'Brikk Keencraft — Booty Bay, Stranglethorn Vale','Brikk Keencraft — Booty Bay, Stranglethorn Vale'}},
  routes={
   {'1–75','Start with Rough Sharpening Stones and Rough Grinding Stones. Keep stone for later recipes.'},
   {'75–150','Make Coarse Grinding Stones, Rough Bronze Leggings and Patterned Bronze Bracers. Heavy Grinding Stones and a bronze armor or weapon recipe bridge the last points.'},
   {'150–225','Use Green Iron Bracers, then Solid Grinding and Sharpening Stones. Follow with Golden Scale Bracers and Mithril Plate Pants. Use Heavy Mithril Axe and Mithril Coif, or Mithril Spurs if you have the plans.'},
   {'225–300','Use Dense Sharpening Stone to about 235, then Heavy Mithril Boots or Mithril Spurs to bridge into thorium. At level 50, Derotain Mudsipper in Gadgetzan offers Imperial Plate plans after A Blue Light Bargain. Use bracers and then boots or leggings, or compare Radiant plans and their material prices.'},
  },
  recipes='Keep useful weapon upgrades and armor you can equip. Imperial Plate is a defensive stepping stone. Lionheart Helm is a high-skill physical damage option if you can obtain its plans. Sharpening stones and weapon chains have different uses.',
 },
 Tailoring={
  trainers={{'Snang — The Drag, Orgrimmar','Uthrar Threx — Great Forge, Ironforge'},
   {'Josef Gregorian — Undercity','Georgio Bolero — Stormwind'},
   {'Daryl Stack — Tarren Mill, Hillsbrad Foothills','Timothy Worthington — Theramore Isle, Dustwallow Marsh'}},
  routes={
   {'1–75','Make bolts from Linen Cloth, then Linen Belts and other inexpensive linen pieces. Use coarse thread from the supply vendor.'},
   {'75–150','Make Woolen Bolts, Woolen Capes and Double-stitched Woolen Shoulders. Make Silk Bolts, then use Azure Silk Hood and Small Silk Pack. Keep spare bolts for the next bracket.'},
   {'150–225','Make Mageweave Bolts and hold them. Use Crimson Silk Vest and Crimson Silk Pantaloons, then Black Mageweave Leggings and available mageweave pieces. Buy Rune Thread before traveling to Theramore.'},
   {'225–300','Make Runecloth Bolts, then Runecloth Belts and Gloves. Use a cuff or shoulder pattern to bridge into 280. Runecloth Shoulders or Wizardweave Turban can finish the route. Later Cenarion Circle patterns also require reputation and access to a Loom.'},
  },
  recipes='Runecloth bags are useful for every class. For cloth gear, look for the right spell school or healing stats. At high skill, class robes have class restrictions and may be bind on pickup. Check the pattern before buying materials.',
 },
 Enchanting={
  trainers={{'Kithas — Orgrimmar','Tilli Thistlefuzz — Ironforge'},
   {'Hgarth — Sun Rock Retreat, Stonetalon Mountains','Kitta Firewind — Tower of Azora, Elwynn Forest'},
   {'Annora — Uldaman, Badlands','Annora — Uldaman, Badlands'}},
  routes={
   {'1–75','Make a Runed Copper Rod with Mote of Magic from an enchanting vendor. Use Inferior Stamina enchants or Minor Deflect as dust and essence prices dictate.'},
   {'75–150','Use Minor Absorption and upgrade to the Runed Silver Rod. Greater Magic Wands or Lesser Intellect and low-cost stamina enchants carry you toward 150.'},
   {'150–225','Make the Runed Golden Rod and use Minor Mana Oil or Boots – Lesser Agility. Switch to Bracer – Strength and make the Runed Truesilver Rod when available. Use Lesser Wizard Oil or Cloak – Greater Defense toward 225. Bring materials into Uldaman for the higher-skill trainer recipes.'},
   {'225–300','Use Gloves – Agility, then Lesser Mana Oil or inexpensive bracer enchants. Kania in Silithus sells Lesser Mana Oil and Wizard Oil formulas. Finish with Wizard Oil or Shield – Greater Stamina and make the Runed Arcanite Rod. Lorelae Wintersong in Nighthaven sells its formula.'},
  },
  recipes='Disenchant from the Professions window to obtain materials. Obtain successively stronger Runed Rods. At endgame, Crusader serves many melee builds, Wizard Oil supports caster damage, and Lesser Mana Oil helps mana users.',
 },
 Mining={
  gather=true, trainers={{'Brek Stonehoof — Thunder Bluff','Gelman Stonehand — Stormwind'}},
  routes={
   {'1–65','Buy a Mining Pick and turn on Find Minerals. Mine Copper in your starter zone.'},
   {'65–175','Look for Tin in the Barrens or Loch Modan. From 125, mix in Iron in Thousand Needles, Arathi Highlands or other mid-level zones.'},
   {'175–245','Mine Mithril around Tanaris or the Badlands. Truesilver opens at 230. Train Artisan before hitting the 225 cap.'},
   {'245–300','Mine Small Thorium in Un’Goro or Winterspring, then add Rich Thorium at 275. Check caves and the edges of the zone.'},
  },
  recipes='Smelt ore at a forge when bars are more useful than raw ore. Send bars and stone to Engineering or Blacksmithing, or compare stack prices before selling.',
 },
 Herbalism={
  gather=true, trainers={{'Komin Winterhoof — Thunder Bluff','Tannysa — Stormwind'}},
  routes={
   {'1–75','Enable Find Herbs. Pick Peacebloom, Silverleaf and Earthroot near roads and hills in starter zones.'},
   {'75–150','Gather Mageroyal, Briarthorn, Bruiseweed and later Kingsblood around the Barrens, Silverpine or comparable leveling zones.'},
   {'150–225','Add Liferoot, Fadeleaf and Khadgar’s Whisker when eligible. Try river routes and woodland edges in the relevant leveling zones.'},
   {'225–300','Gather Sungrass and other eligible herbs in Tanaris or Searing Gorge. From 270, loop Felwood for Dreamfoil, Mountain Silversage and Plaguebloom as they become available.'},
  },
  recipes='Stock herbs for your chosen Alchemy recipes or sell them. Herbs needed for leveling are often different from those needed for the consumables your build uses.',
 },
 Skinning={
  gather=true, trainers={{'Thuwd — Orgrimmar','Maris Granger — Stormwind'}},
  routes={
   {'1–75','Buy and carry a Skinning Knife. Skin beasts in your starter zone after looting them.'},
   {'75–150','Follow beast-heavy quests through the Barrens, Loch Modan or a similar level range. Skin mobs you can kill quickly.'},
   {'150–225','Advance to higher-level beasts. Skinning 150 covers level-30 beasts. For beasts level 20 and above, aim for five Skinning points per mob level.'},
   {'225–300','Skin yetis at Feral Scar Vale in Feralas until about 280, then try the dinosaurs in western Un’Goro Crater.'},
  },
  recipes='Stock Light and Medium Leather early, then Thick and Rugged Leather. Save hides if your Leatherworking route uses cured hides. Skinning provides materials for crafted gear.',
 },
}

local function buildTraining(entry,out,tree)
 local info=training[entry.value]
 local trainers=info.trainers
 local function locations(rank)
  local pair=trainers[rank] or trainers[1]
  return pair[1]==pair[2] and pair[1] or 'Horde: '..pair[1]..'\nAlliance: '..pair[2]
 end
 local function rank(skill,level,cap,title,index)
  local requirement=info.gather and 'Skill '..skill or 'Skill '..skill..', character level '..level
  return {title..' / cap '..cap,requirement..'\n'..locations(index)}
 end
 entry.training=info.routes
 entry.trainers={
  {'Apprentice / cap 75','No prior skill needed.\n'..locations(1)},
  rank(50,10,150,'Journeyman',1),
  rank(125,20,225,'Expert',2),
  rank(200,35,300,'Artisan',3),
 }
 entry.recipes=info.recipes
 local name=entry.value
 if name=='Leatherworking' then
  local mail=out.class=='SHAMAN' or out.class=='HUNTER'
  local physicalMail=mail and (out.class=='HUNTER' or tree==2) and out.role~='healer'
  entry.specialization=(physicalMail and 'Compare Dragonscale first for physical mail upgrades.' or mail and
   'Compare Dragonscale only if its mail patterns have the spell or healing stats you need. General recipes and caster leather can also fill these slots.' or
   out.role=='healer' and 'Compare Tribal first for leather caster and healer patterns.' or
   'Compare Tribal for Devilsaur physical damage pieces and Elemental for agility or resistance pieces. Pick the branch with a real upgrade you plan to craft.')..
   '\n\nRequires character level 40 and Leatherworking 225. Dragonscale: Thorkaf Dragoneye (Badlands, Horde) or Peter Galen (Azshara, Alliance). Elemental: Brumn Winterhoof (Arathi Highlands, Horde) or Sarah Tanner (Searing Gorge, Alliance). Tribal: complete Wild Leather in Feralas, then visit Se’Jib (Stranglethorn Vale, Horde) or Caryssia Moonhunter (Thalanaar, Alliance).'
 elseif name=='Blacksmithing' then
  entry.specialization=(out.role=='tank' or out.role=='healer') and 'Compare Armorsmith if an armor recipe fits your role. Choose Weaponsmith only if the specific weapon is your upgrade.' or
   'Compare Weaponsmith first if a weapon is your biggest upgrade. Pick axe, sword or hammer based on weapon proficiencies and the exact plan. Consider Armorsmith for a specific armor upgrade.'
  entry.specialization=entry.specialization..'\n\nRequires character level 40 and Blacksmithing 200. Start the quest conversation with Krathok Moltenfist in Orgrimmar or Myolor Sunderfury in Ironforge.'
 elseif name=='Engineering' then
  entry.specialization=out.role=='tank' and 'Compare Goblin first if you plan to craft Sapper Charges for area pressure. Sappers also damage you. Both branches can use them if you meet the item requirements.' or
   out.goal=='pvp' and 'Compare Gnomish first for control gadgets such as the Net-o-Matic. Choose Goblin if you value crafting explosives more.' or
   'Compare Gnomish for utility gadgets and Goblin for explosive recipes. Both branches can learn baseline recipes such as Iron Grenade.'
  entry.specialization=entry.specialization..'\n\nRequires character level 30 and Engineering 200. Goblin: Nixx Sprocketspring in Gadgetzan. Gnomish: Tinkmaster Overspark in Ironforge (Alliance) or Oglethorpe Obnoticus in Booty Bay (Horde). Check the skill and branch required to use each gadget.'
 else
  entry.specialization='There is no separate specialization choice for this profession in this leveling route.'
 end
 if name=='Leatherworking' then
  entry.buildCraft=out.role=='healer' and 'Look for healing and Mana. Corehound Belt is a leather healing pattern to compare once available.' or
   out.role=='tank' and 'Compare armor, Stamina and mitigation first. Use armor kits or defensive leather to cover weak slots.' or
   (out.class=='HUNTER' or out.class=='SHAMAN' and tree==2) and 'Compare Black Dragonscale pieces for physical damage and Nightscape leather before your mail upgrades.' or
   (out.class=='SHAMAN' or out.class=='DRUID' and tree==1) and 'Look for spell damage and Mana. Compare available caster-stat leather or mail against your current set before buying a specialist pattern.' or
   'For physical DPS, compare Devilsaur or agility leather. For caster DPS, compare spell damage and Mana pieces instead.'
 elseif name=='Blacksmithing' then
  entry.buildCraft=out.role=='tank' and 'Compare Imperial Plate armor for weak defensive slots and keep a compatible shield and threat weapon.' or
   out.role=='healer' and 'Compare healing and Mana on any crafted item. Reserve weapon or armor crafts for pieces that actually improve your healing set.' or
   'Compare weapon DPS and relevant stats first, then look at Lionheart Helm if physical damage and its stats fit your build.'
 elseif name=='Tailoring' then
  local robes={MAGE='Robe of the Archmage',PRIEST=out.role=='healer' and 'Truefaith Vestments' or 'spell-damage cloth',WARLOCK='Robe of the Void'}
  entry.buildCraft=robes[out.class] and 'Compare '..robes[out.class]..' for your chest slot. Match the stats to your current build and check the pattern’s requirements.' or 'Craft bags or cloth for trade. Compare any caster cloth piece against the armor and survival your build needs.'
 elseif name=='Enchanting' then
  entry.buildCraft=out.role=='tank' and 'Choose a defensive enchant such as Greater Stamina on a shield when your build uses one.' or
   out.role=='healer' and 'Prioritize healing or Mana sustain. Use a suitable Mana oil and check weapon enhancement compatibility.' or
   'Use a damage enchant for your main damage source. Compare Crusader on melee weapons, Agility on gloves for relevant physical builds, and Wizard Oil for spell damage.'
 elseif name=='Alchemy' then
  entry.buildCraft=out.role=='tank' and 'Prepare defensive elixirs and any appropriate Mana or Rage potion for your tank build.' or
   out.role=='healer' and 'Prepare Mana and healing throughput potions for long pulls and planned healing windows.' or
   'Prepare Frenzy Potions for attack-power windows or Spellblasting Potions for spell-damage windows. Bring Mana potions if Mana limits your throughput.'
 elseif name=='Engineering' then
  entry.buildCraft=out.class=='HUNTER' and 'Compare scopes, ammunition and guns for ranged builds. Melee Survival gains less from a ranged upgrade. Grenades are situational in either build.' or
   'Carry Iron or Thorium Grenades when extra control or area damage is useful. Compare goggles only when their stats improve your gear.'
 else
  entry.buildCraft='Gather the materials for your crafting partner or sell them to fund gear and consumables for '..out.spec..'.'
 end
end
local function rankProfessions(out,tree)
 local craft=armor[out.class]
 local need=out.role=='healer' and 'healing and Mana gear' or out.class=='DRUID' and out.role=='tank' and 'Bear survival and threat gear' or weaponNeeds[out.class][tree]
 local sustain=out.role=='healer' or out.role=='tank' or craft=='Tailoring' or
  ((out.class=='DRUID' or out.class=='SHAMAN') and tree==1)
 local order
 if out.goal=='gold' then order={'Herbalism','Mining','Skinning',craft,'Alchemy','Enchanting','Engineering'}
 elseif out.goal=='pvp' then order={'Engineering','Alchemy',craft,'Enchanting','Mining','Herbalism'}
 elseif out.goal=='leveling' then order={craft,partners[craft],'Alchemy','Engineering','Enchanting','Herbalism','Mining'}
 else
  order={sustain and 'Alchemy' or 'Engineering',craft,sustain and 'Engineering' or 'Alchemy','Enchanting',partners[craft],'Mining','Herbalism'}
 end
 local seen={};out.rankings={};out.pairs={}
 local function add(name)
  if seen[name] then return end
  seen[name]=true
  local benefit=primary[name][1]
  local detail
  if name==craft then detail='For '..out.spec..', look for '..need..'.'
  elseif name=='Alchemy' then
   detail=out.role=='healer' and 'Prioritize healing throughput and Mana for long pulls.' or
    out.role=='tank' and 'Prioritize survival and threat consumables for the encounter.' or
    'Choose consumables that support the damage sources in your build.'
  elseif name=='Engineering' and out.role=='healer' then
   detail='Use gadgets in safe gaps between healing and dispel assignments.'
  end
  local slug=name:lower()
  local gather=name=='Herbalism' or name=='Mining' or name=='Skinning'
  local entry={value=name,label=name,benefit=detail and benefit..' '..detail or benefit,
   benefitKey='professions.ranking.'..slug,benefitDetail=detail,
   wowhead=gather and root..'professions/'..slug..'/overview-leveling' or 'https://www.wowhead.com/forever/profession-leveling-guides/'..slug,
   leveling='https://www.wow-professions.com/forever/'..slug..'-leveling-guide'}
  buildTraining(entry,out,tree)
  out.rankings[#out.rankings+1]=entry
 end
 for _,name in ipairs(order) do add(name) end
 for _,name in ipairs(allPrimary) do add(name) end
 local pairSeen={}
 local function pair(first,second,why,ranking)
  local key=first<second and first..second or second..first
  if pairSeen[key] then return end
  pairSeen[key]=true;out.pairs[#out.pairs+1]={name=first..' + '..second,why=why,
   ranking=ranking,noteKey=ranking and 'professions.pair.'..first:lower()}
 end
 if out.goal=='gold' then
  pair('Herbalism','Mining','Collect two kinds of crafting materials and compare their prices on your realm.')
  pair('Skinning','Herbalism','Gather hides while killing beasts and pick herbs along the way.')
 end
 for _,entry in ipairs(out.rankings) do
  local partner=partners[entry.value]
  if partner then pair(entry.value,partner,entry.benefit..' '..pairingNotes[entry.value],entry) end
  if #out.pairs==3 then break end
 end
 out.pair,out.why=out.pairs[1].name,out.pairs[1].why
end
local consumables={
 caster={
  'Flask of Supreme Power for important bosses, Greater Arcane Elixir, Baked Salmon or Lobster Stew, and Wizard Oil.',
  'Major Spellblasting Potion for a planned damage window. Choose Major Mana Potion when running dry would cost more casts than the damage potion adds.',
  'Briny Seafood Stew and a level-appropriate Wizard Oil are useful mid-level picks. Buy Mana and healing potions before spending on burst potions.',
 },
 healer={
  'Flask of Distilled Wisdom for long fights, Greater Mageblood Elixir, Lesser Mana Oil and Sagefish Delight for Mana sustain.',
  'Major Mana Potion for long pulls. Use it once you have enough missing Mana to benefit. Choose Major Mender’s Potion for planned healing pressure when Mana is comfortable.',
  'Use an eligible Mana potion, a First Aid healing potion and Smoked Sagefish. Upgrade to Lesser Mana Oil when available.',
 },
 melee={
  'Elixir of the Mongoose and Grilled Squid for Agility. Add Juju Power for Strength or Juju Might for Attack Power where it fills a gap in your buffs.',
  'Major Frenzy Potion during sustained melee uptime. Bring Major Healing Potion for emergencies.',
  'Use the highest healing potion you can drink. Pick Agility or Strength food and reserve Frenzy Potions for difficult pulls.',
 },
 hunter={
  'Swiftstrike Steak, Elixir of the Mongoose and Elixir of Ferocity. Use Brilliant Mana Oil for sustain if you have room for a temporary weapon buff.',
  'Major Frenzy Potion for an attack window. Use Major Mana Potion when running dry would stop your attacks or prevent required utility.',
  'Bring an eligible Mana potion, Agility food and enough ammunition and pet food for your build.',
 },
 tank={
  'Flask of the Titans for a health buffer, Elixir of the Phalanx for armor and health, and Plated Armorfish for a physical fight.',
  'Greater Stoneshield Potion before sustained physical damage. Use Major Healing Potion for emergencies or the matching Greater Protection Potion for a dangerous magic mechanic.',
  'Keep an eligible healing potion and Stamina food such as Monster Omelet. Save armor consumables for dangerous physical pulls.',
 },
}
local preparationSpecs={
 WARRIOR={
  {'arms','melee','Choose Mighty Rage Potion when you need Rage immediately, or Frenzy when Rage is already covered and you can stay on target.'},
  {'fury','melee','Use Frenzy when your attack cooldowns overlap and you can stay in melee. Use Mighty Rage Potion instead if immediate Rage is the limiting factor.'},
  {'protection','tank','Use Mighty Rage Potion when opening threat is the main problem. If the boss hits hard early, reserve the potion cooldown for Stoneshield.'},
 },
 ROGUE={
  {'assassination','melee','Keep an eligible poison applied. Instant Poison is a proven leveling choice. Use Thistle Tea at low Energy with room for the refill.'},
  {'combat','melee','Use Frenzy with Blade Flurry when both enemies may be hit. Use Thistle Tea at low Energy while both targets will remain in range.'},
  {'subtlety','melee','Use Frenzy for the opener or a coordinated kill window when you can stay in melee. Keep Thistle Tea for a low-Energy follow-up.'},
 },
 HUNTER={
  {'beast-mastery','hunter','Bring pet food and ammunition. Time Frenzy for Bestial Wrath with your pet already attacking the priority target.'},
  {'marksmanship','hunter','Use Frenzy when you can fire uninterrupted. Choose Mana instead when it will keep your shot rotation going on a long boss.'},
  {'survival','hunter','Use Frenzy during safe melee uptime on a melee build. Keep Mana Potion available for fights where traps and utility drain you.'},
 },
 DRUID={
  {'balance','caster','Choose Mana over Spellblasting when it buys more Starfire or Wrath casts. Use Spellblasting for a short fight with uninterrupted casting.'},
  {'feral','melee','Use Frenzy during Cat melee uptime and Thistle Tea at low Energy. Use Grilled Squid when you want Agility.'},
  {'restoration','healer','Add Greater Cleric’s Elixir for healing. Prefer Lesser Mana Oil for sustained healing, and time Mender’s before predictable group damage if Mana is covered.'},
 },
 SHAMAN={
  {'elemental','caster','Use Major Mana Potion first when Lightning Bolt and Chain Lightning are draining Mana. Pick Spellblasting for short fights where you can sustain casting.'},
  {'enhancement','melee','Use Grilled Squid and Elixir of Greater Agility for physical attacks. Add Greater Arcane Elixir for spell damage. Prioritize Mana Potion if you would lose shocks, Lightning Bolt casts or totems. Use Shadow Oil only where it will not replace your chosen imbue.'},
  {'restoration','healer','Use Mana Potion if sustained Chain Heal or assigned healing will drain Mana. Use Mender’s before predictable group damage if Mana is secure.'},
 },
 PALADIN={
  {'holy','healer','Use Mana Potion to sustain assigned healing through a long boss. Save Mender’s for a heavy direct-healing window when Mana is covered.'},
  {'protection','tank','For threat, use Baked Salmon, Greater Arcane Elixir and Brilliant Wizard Oil. Pick Major Mana Potion for repeated Consecration or Spellblasting for an opening threat window. Use mitigation when incoming damage is the bigger issue.'},
  {'retribution','caster','Add Elixir of Holy Power and pick Spellblasting for damage. Use Shadow Oil for single target or Wizard Oil for AoE. Keep Mana Potion for long fights where you need to maintain seals and utility.'},
 },
 PRIEST={
  {'discipline','healer','Use Mana Potion for sustained shields and assigned support. Pick Mender’s when direct healing is your priority and Mana is comfortable.'},
  {'holy','healer','Use Mender’s before predictable group damage when you have Mana to spare. Use Mana Potion on fights that demand sustained casting.'},
  {'shadow','caster','Add Elixir of Shadow Power. Time Spellblasting for a Shadow damage window. Keep Mana Potion for fights where you would otherwise lose casts.'},
 },
 MAGE={
  {'arcane','caster','Use Mana Potion to extend an Arcane burn. Use Spellblasting instead when your current Mana and Mana Gem already cover the burn.'},
  {'fire','caster','Add Elixir of Fire Power. Time Spellblasting with a planned Fire burst window when you can cast freely.'},
  {'frost','caster','Use Spellblasting when you can cast through a full Frost cooldown window. Choose Mana when it buys more casting time in a long fight.'},
 },
 WARLOCK={
  {'affliction','caster','Add Elixir of Shadow Power and use a Spellstone. Align Spellblasting with a window where you can keep your damage-over-time spells active.'},
  {'demonology','caster','Match Elixir of Shadow Power or Fire Power and your Spellstone or Firestone to the damage school your build actually uses.'},
  {'destruction','caster','Use Elixir of Fire Power and a Firestone for Fire. Pick Elixir of Shadow Power if Shadow is your primary damage. Time Spellblasting for uninterrupted casts.'},
 },
}

local dungeonKits={
 caster={'Baked Salmon or Lobster Stew and Wizard Oil. Use Greater Arcane Elixir on longer runs.','Use Spellblasting on a boss or packed pull you can cast through. Use a Mana Potion when you need the Mana to finish the pull or chain into the next one.'},
 healer={'Sagefish Delight, Lesser Mana Oil and water for between pulls. Bring Greater Mageblood Elixir for fast runs with little time to drink.','Use a Mana Potion early enough to keep healing through the next pack. Pick a Mender’s Potion for a known damage spike if you have Mana to spare.'},
 melee={'Grilled Squid and Elixir of the Mongoose are practical for a full run. Bring a healing potion for mistakes or unavoidable damage.','Use Frenzy on a boss or a dangerous pack with safe melee uptime. Keep the cooldown for healing when you are likely to take heavy damage.'},
 hunter={'Bring Swiftstrike Steak, sufficient ammo and pet food. Brilliant Mana Oil can help when the group chain-pulls.','Use Frenzy for a boss with safe attack uptime. Choose a Mana Potion if you need it to keep shots, traps or other utility available.'},
 tank={'Bring Stamina food and Elixir of the Phalanx for hard-hitting packs. Choose damage food instead only if survival is comfortable and threat is the limiting factor.','Bring Stoneshield for sustained physical damage and a healing potion for emergencies. Hold the potion cooldown for the pull that needs it.'},
}
local pvpKits={
 caster='Keep a Mana Potion for long fights or Spellblasting for a coordinated kill when you can cast freely.',
 healer='Carry Mana Potion for long fights and a healing potion for when enemies switch to you. Save your potion cooldown for the more likely threat.',
 melee='Save Frenzy for a coordinated kill with reliable melee uptime. Keep a healing potion for survival when you are the target.',
 hunter='Choose Frenzy for a clear damage window or Mana Potion if traps, kiting and shots are draining you.',
 tank='If you are carrying an objective, prioritize survival. Bring a healing potion and save movement or control protection for the enemy’s next stop.',
}
local farmingKits={
 caster='Test whether cheap Mana potions or Spell Power food buy an extra kill per route. Use vendor drinks between packs if they cost less.',
 healer='Buy inexpensive Mana recovery for group farming. If you farm solo, track Mana spent per pack and favor low-cost food and drinks.',
 melee='Bring inexpensive healing potions and food if they cut recovery time between pulls. Check whether a low-rank Frenzy potion saves enough time to pay for itself.',
 hunter='Count ammo and pet food in your route cost. Bring a cheap Mana potion only when it reduces downtime enough to beat drinking.',
 tank='Use inexpensive healing potions and Stamina food where they let you clear larger pulls safely. Compare the result with smaller pulls and no buff cost.',
}

local function buildPreparation(out,tree)
 local spec=preparationSpecs[out.class][tree]
 local slug,profile,priority=spec[1],spec[2],spec[3]
 local sourceRole=profile=='healer' and 'healer' or profile=='tank' and 'tank' or 'dps'
 if out.class=='DRUID' and out.role=='tank' then
  slug,profile,sourceRole='feral','tank','tank'
  priority='Use Stoneshield for sustained physical damage in Bear. Use Mighty Rage Potion for opening threat when mitigation is already covered.'
 elseif out.class=='PRIEST' and out.role=='damage' and tree==1 then
  profile='caster'
  priority='For a Smite build, use Spellblasting when you can cast freely. Prefer Mana if damage casts compete with shields, dispels or emergency healing.'
 elseif out.class=='PALADIN' and out.role=='damage' and tree~=3 then
  profile='caster'
  priority='For a Holy damage build, add Elixir of Holy Power and use Spellblasting for planned burst. Keep Mana Potion for longer pulls.'
 elseif out.class=='SHAMAN' and out.spec:lower():find('elehance',1,true) then
  profile='caster'
  priority='Use Greater Arcane Elixir for spell-heavy pulls and Agility food when melee uptime is strong. Prioritize Major Mana Potion when shocks and totems would otherwise run you dry.'
 end
 local picks=consumables[profile]
 out.preparationSource=root..'classes/'..out.class:lower()..'/'..slug..'/enchants-consumables-pve-'..sourceRole
 if out.goal=='dungeons' then
  local kit=dungeonKits[profile]
  out.preparation={
   {title='Dungeon supplies',body=kit[1]},
   {title='Potions for packs and bosses',body=kit[2]},
   {title='Dungeon priority for '..out.spec,body=priority},
  }
 elseif out.goal=='raids' then
  out.preparation={
   {title='Raid priority for '..out.spec,body=priority},
   {title='Raid buffs',body=picks[1]},
   {title='Raid potion plan',body=picks[2]..' Potions share a cooldown. Reserve it for assigned protection or a key damage or healing phase.'},
  }
 elseif out.goal=='pvp' then
  out.preparation={
   {title='PvP potion choice',body=pvpKits[profile]},
   {title='Control and mobility',body='Where consumables are allowed, use Free Action Potion before expected stuns or slows, or Living Action Potion to break an existing effect. Swiftness Potion is an alternative when reaching or escaping a target is the priority.'},
   {title='Check the match rules',body='Check item restrictions for the activity and keep the potion cooldown available for the most important threat or kill window.'},
  }
  out.preparationSource='https://www.wowhead.com/forever/items/consumables/potions'
 elseif out.goal=='gold' then
  out.preparation={
   {title='Low-cost farming supplies',body=farmingKits[profile]},
   {title='Track farming costs',body='Keep a short record of materials gathered, consumables used, and time spent so you can compare routes.'},
   {title='Check your profit',body='Compare material sale prices with finished crafts after auction fees. Subtract consumables, travel, and repair costs before judging gold per hour.'},
  }
  out.preparationSource=G.sources.overview
 else
  out.preparation={
   {title='While leveling',body=picks[3]},
   {title='Spend on difficult pulls',body='Pick the highest affordable rank you can use. Save combat potions for elites, quest bosses or a pull that might kill you.'},
   {title='Stock up before leaving town',body='Refill affordable food and recovery consumables. Cooking supplies food buffs and First Aid supplies bandages and standard healing potions.'},
  }
 end
end

local goldByProfession={
 Alchemy='Compare the sale price of Mana potions, elixirs and transmutes with the cost of herbs, vials and any cooldown. Test demand with small batches.',
 Blacksmithing='Offer useful weapon and armor crafts with customer materials, or compare the cost of bars and plans before listing finished items.',
 Enchanting='Check the sale price of a green item against the expected value of its disenchant materials. Sell dust and essences, or offer popular enchants for a tip with customer-supplied materials.',
 Engineering='Check demand for tradeable ammunition, scopes and components. Verify the recipe output can be traded and check its skill restrictions before making stock.',
 Herbalism='Compare the price and sale speed of herbs in your current zone. Run a short loop, then compare the value per minute with another route.',
 Leatherworking='Compare the price of raw hides and leather against the margin on armor kits or tradeable gear. Offer rare crafts with customer-supplied materials.',
 Mining='Compare ore and bar prices before smelting. Sell in quantities that suit common Blacksmithing and Engineering recipes.',
 Skinning='Skin beasts you already kill, then compare the value of leather, scraps and hides. Check whether combining scraps improves the sale price.',
 Tailoring='Compare the margin on bags and tradeable cloth gear against selling the cloth itself. Make a small batch before committing to more.',
}

function G:PreparationForProfession(guide,profession)
 local goal=guide.goal
 local detail=profession.buildCraft
 if goal=='gold' then
  detail=goldByProfession[profession.value]
 elseif goal=='leveling' then
  detail='Open Profession guide for the recipe or gathering route at your current skill and the next trainer. Compare material costs before crafting. '..detail
 elseif goal=='pvp' then
  detail=detail..' For PvP, prioritize upgrades or consumables you can use in the selected activity. Check item restrictions before crafting.'
 end
 local cards={{title=profession.label..' preparation',body=detail}}
 for _,card in ipairs(guide.preparation) do cards[#cards+1]=card end
 return cards
end

function G:ForBuild(class,build,goal,identity)
 if not armor[class] then return {available=false,notice='Choose a class and specialization.'}end
 local spec=identity or (build and FC.SpecScenarios and FC.SpecScenarios.ForPreview and FC.SpecScenarios:ForPreview(class,build))
 local tree=spec and spec.treeIndex or 1;local role=build and build.role or 'damage';goal=goal or 'leveling'
 local out={available=true,class=class,spec=spec and spec.spec or build and build.title or class,role=role,goal=goal,sources={G.sources.overview},
  approach='Ranked for the selected goal by useful crafts, material supply and build fit. Recipe access, gear already owned and realm prices can change the order.'}
 rankProfessions(out,tree)
 buildPreparation(out,tree)
 out.sources[#out.sources+1]=G.sources.firstAid;out.sources[#out.sources+1]=G.sources.alchemy;out.sources[#out.sources+1]=G.sources.engineering
 return out
end
