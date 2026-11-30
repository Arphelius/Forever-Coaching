local FC=ForeverCoaching
local G={};FC.ProfessionGuide=G
local root='https://www.wowhead.com/forever/guide/'
G.sources={overview=root..'professions/overview',alchemy=root..'professions/alchemy-overview-trainer-locations-recipes',engineering=root..'professions/engineering-overview-trainer-locations-recipes',firstAid=root..'professions/first-aid/overview'}
G.goals={{id='leveling',label='Leveling'},{id='dungeons',label='Dungeons'},{id='raids',label='Raids'},{id='pvp',label='PvP'},{id='gold',label='Gold'}}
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
  if name==craft then benefit=benefit..' For '..out.spec..', look for '..need..'.'
  elseif name=='Alchemy' then
   benefit=benefit..' '..(out.role=='healer' and 'Prioritize healing throughput and Mana for long pulls.' or
    out.role=='tank' and 'Prioritize survival and threat consumables for the encounter.' or
    'Choose consumables that support the damage sources in your build.')
  elseif name=='Engineering' and out.role=='healer' then
   benefit=benefit..' Use gadgets in safe gaps between healing and dispel assignments.'
  end
  local slug=name:lower()
  local gather=name=='Herbalism' or name=='Mining' or name=='Skinning'
  out.rankings[#out.rankings+1]={value=name,label=name,benefit=benefit,
   wowhead=gather and root..'professions/'..slug..'/overview-leveling' or 'https://www.wowhead.com/forever/profession-leveling-guides/'..slug,
   leveling='https://www.wow-professions.com/forever/'..slug..'-leveling-guide'}
 end
 for _,name in ipairs(order) do add(name) end
 for _,name in ipairs(allPrimary) do add(name) end
 local pairSeen={}
 local function pair(first,second,why)
  local key=first<second and first..second or second..first
  if pairSeen[key] then return end
  pairSeen[key]=true;out.pairs[#out.pairs+1]={name=first..' + '..second,why=why}
 end
 if out.goal=='gold' then
  pair('Herbalism','Mining','Collect two kinds of crafting materials and compare their prices on your realm.')
  pair('Skinning','Herbalism','Gather hides while killing beasts and pick herbs along the way.')
 end
 for _,entry in ipairs(out.rankings) do
  local partner=partners[entry.value]
  if partner then pair(entry.value,partner,entry.benefit..' '..pairingNotes[entry.value]) end
  if #out.pairs==3 then break end
 end
 out.pair,out.why=out.pairs[1].name,out.pairs[1].why
end
function G:ForBuild(class,build,goal)
 if not armor[class] then return {available=false,notice='Choose a class and specialization.'}end
 local spec=build and FC.SpecScenarios and FC.SpecScenarios.ForPreview and FC.SpecScenarios:ForPreview(class,build)
 local tree=spec and spec.treeIndex or 1;local role=build and build.role or 'damage';goal=goal or 'leveling'
 local out={available=true,class=class,spec=spec and spec.spec or build and build.title or class,role=role,goal=goal,sources={G.sources.overview},
  approach='Ranked for the selected goal by useful crafts, material supply and build fit. Recipe access, gear already owned and realm prices can change the order.',
  secondary='Learn First Aid, Cooking and Fishing alongside your two primary professions. In Forever, First Aid crafts standard healing potions. Food and bandages support recovery between fights.'}
 rankProfessions(out,tree)
 if role=='healer' then
  out.use='Carry Mana potions for low Mana and healing potions for your own emergency. Mender\'s Potions support a planned healing window; keep direct heals and assigned dispels ahead of optional items.'
 elseif class=='WARRIOR' then
  out.use='Healing potions cover emergencies. Rage potions help when Rage is low. Frenzy Potions support melee burst; grenades can add permitted area pressure without replacing threat or defensive duties.'
 elseif class=='ROGUE' then
  out.use='Thistle Tea restores Energy, so leave room for its return. Frenzy Potions support attack-power windows. Use grenades without breaking Sap, Gouge or other assigned control.'
 elseif class=='HUNTER' then
  out.use=tree==3 and 'Survival uses its melee attack plan: Frenzy Potions support attack power, Mana potions preserve utility, and grenades add permitted area damage.' or 'Engineering can supply guns, ammunition and scopes as equipment. Frenzy Potions support ranged attack power; Mana potions preserve shot and utility uptime.'
 elseif class=='DRUID' and tree==2 then
  out.use=role=='tank' and 'Bear can use healing potions for survival and suitable Rage potions for low Rage. Keep the correct form and required defenses ahead of optional damage items.' or 'Cat can use Thistle Tea when Energy is low and Frenzy Potions during burst. Choose form-specific equipment; ordinary weapon DPS is not the whole comparison.'
 elseif class=='PALADIN' and tree==2 then
  out.use='Mana potions sustain threat tools. Spellblasting Potions support Holy damage during a planned window. Crafted shields and armor are equipment upgrades, rather than buttons in the combat sequence.'
 elseif (class=='PALADIN' and tree==3) or (class=='SHAMAN' and tree==2) then
  out.use='Frenzy Potions support your physical attack window; Mana potions preserve spells and utility. Compare the whole hybrid setup before replacing gear with purely physical or caster items.'
 else out.use='Spellblasting Potions support a planned spell-damage window. Mana potions preserve casting and utility. Apply oils, long-duration elixirs, food and equipment upgrades before combat.' end
 out.preparation='Crafted armor, weapons, enchants, oils and food belong in preparation. Combat suggestions cover verified usable consumables in your bags; owning a recipe or having an item in the bank is insufficient.'
 out.items='Automatic crafted items: healing below 30% Health; Mana below 20%; Thistle Tea at low Energy; Rage potions at low Rage. Damage/healing buffs require your burst window, and grenades require area damage allowed.'
 out.sources[#out.sources+1]=G.sources.firstAid;out.sources[#out.sources+1]=G.sources.alchemy;out.sources[#out.sources+1]=G.sources.engineering
 return out
end
