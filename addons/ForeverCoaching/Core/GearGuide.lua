local FC=ForeverCoaching
local Guide={url='https://www.curseforge.com/wow/addons/simgearforever'};FC.GearGuide=Guide
Guide.simGearVersion="0.19.0-test1"
Guide.simGearChapters={
 {label="Compare an item", sections={
  {"1. Open SimGearForever", "Install and enable SimGearForever and your class data addon. Click its minimap icon or enter /sgf panel. In its spec selector, use Automatic to follow your talents or explicitly select the spec you are gearing for."},
  {"2. Read the item tooltip", "Hover the item in your bags, at a vendor, or as a reward. Find the SimGear verdict and the item you currently wear that it compares against. A positive percentage means a higher weighted score for that setup. Check any level, reputation, or weapon training requirement before equipping it."},
  {"3. Check what drives the score", "Hold Shift over the tooltip to inspect the breakdown. Check which stats gain or lose value and whether the swap breaks a set bonus, needs a second weapon, or relies on an unscored proc. If the verdict flags an effect, read the effect itself before deciding."},
  {"Look up an item you do not own", "Use Search or type /sgf search followed by the item name. Select the result to see its source and comparison. For a close DPS choice, select the slot and use Sim in MythicSim or /sgf sim help to walk through a Best Gear comparison."},
 }},
 {label="Current-level gear", sections={
  {"1. Set your actual level and spec", "Open SimGearForever and select Gear. If you have previewed another level, use Back to Lv to return to your character's level. Make sure your intended spec is selected."},
  {"2. Find an upgrade for each slot", "Select Upgrades and click a slot on the left. Start with Biggest upgrade now if you want to decide which slot to improve first. The list compares the candidates with your equipped gear. Use Sidegrades to compare alternatives when you want options for an already strong slot."},
  {"3. Filter to gear you can obtain", "Use Sources to limit the list to the activities you plan to do. Inspect the item and its source before pursuing it. Alt-click an item in the panel to track it. Use Dungeons when you want to see what drops inside a specific instance."},
 }},
 {label="Stat weights", sections={
  {"1. Open Weights", "Choose your intended spec and level inside SimGearForever, then click Weights or type /sgf weights. Read the active weight set and its source before comparing values. The Stat priorities view in this addon provides additional Forever class context."},
  {"2. Read weights and caps together", "A larger weight means the model values an extra point of that stat more highly for this setup. Check Hit against your target type and current gear. SimGearForever can use same-level enemies, dungeon bosses, or raid bosses for its hit comparison. Recheck the cap after gear swaps."},
  {"3. Look at the whole setup", "Leveling weights can be curated, and a healer placeholder can omit percentage comparisons. If you use custom weights, import a matching MythicSim profile only after checking spec, talents, and fight settings. Use outfit comparisons or a sim for close calls involving caps, set bonuses, or weapon changes."},
 }},
 {label="Best at 60", sections={
  {"1. Open the level-60 outfit", "Select Best at 60 inside the SimGearForever panel or type /sgf best. Check your spec and wait for the outfit comparison to finish. You can preview it while leveling, then revisit it at 60 when your live hit caps are reflected."},
  {"2. Compare the outfit and individual slots", "Read the outfit summary against what you wear. Select a slot to browse its level-60 candidates and sources. Check set bonuses and the capped-stat summary before deciding which pieces to pursue first."},
  {"3. Check the version's item pool", "In 0.19.0-test1, Best at 60 and the level-60 Gear view share their rankings. Dungeon loot is included, while raid loot, world bosses, and items that require a raid are excluded. Use a raid BiS reference or a character sim if you want to compare those items too."},
 }},
}
local function stat(name,why,key) return {name=name,why=why,nameMessage=key..'.priority',whyMessage=key..'.detail'} end
local function tiles(key,...)
 local rows={...};local out={}
 for i=1,#rows,2 do out[#out+1]=stat(rows[i],rows[i+1],key..(i==1 and '.primary' or '.secondary')) end
 return out
end

Guide.levels={
 {value=0,label='Current level',icon='Interface\\Icons\\INV_Misc_Book_09'},
 {value=1,label='Levels 1–19',message='gear.levels.1_19',icon='Interface\\Icons\\INV_Misc_Book_09'},
 {value=20,label='Levels 20–39',message='gear.levels.20_39',icon='Interface\\Icons\\INV_Misc_Book_09'},
 {value=40,label='Levels 40–59',message='gear.levels.40_59',icon='Interface\\Icons\\INV_Misc_Book_09'},
 {value=60,label='Level 60',message='gear.levels.60',icon='Interface\\Icons\\INV_Misc_Head_Dragon_01'},
}

-- Forever stat references give encounter and build priorities, not weights per item point.
local endgame={
 WARRIOR={
  {'arms','dps','melee','Two-handed weapon DPS; useful Hit and Expertise; Crit and Strength','Use a strong two-hander. Compare Crit and Strength after checking how often your main attacks miss or are dodged.'},
  {'fury','dps','melee','Both weapon slots; useful Hit and Expertise; Crit, Strength and Haste','Compare both weapons. Hit can still improve dual-wield swings after your abilities are reliable. Use a Forever target model before spending on Weapon Skill.'},
  {'protection','tank','shield','Stamina, Defense and Armor for survival; Expertise and Hit for threat','Use a shield for shield abilities. On progression, compare survival sets first. For threat, compare Expertise, Hit, and your weapon separately.'},
 },
 PALADIN={
  {'holy','healer','healer','Healing Power, Intellect, Crit and regeneration','Favor healing throughput and a Mana pool that lasts. Crit helps direct healing and learned talent interactions. Compare regeneration on longer encounters.'},
  {'protection','tank','shield','Stamina, Defense and Armor for survival; Spell Power and Hit for threat','Keep a shield and survivable setup. Compare Spell Power for Consecration and Holy threat. Hit for melee and spell threat has different effective targets.'},
  {'retribution','dps','melee','Useful Hit and Expertise; Crit and Haste; weapon DPS, Strength and Spell Power','Compare a two-hander as a whole. Holy damage matters alongside swing damage. If you have Champion of the Light, include the spell damage from Intellect.'},
 },
 HUNTER={
  {'beast-mastery','dps','ranged','Ranged weapon DPS; useful Hit; Crit, Haste and Agility','Compare pet and player output together. Check the value of Intellect on longer fights and whether an upgrade actually helps your pet setup.'},
  {'marksmanship','dps','ranged','Ranged weapon DPS; useful Hit; Crit, Haste and Agility','Compare ranged damage and speed for your shot pattern. Intellect can help maintain that damage through long fights.'},
  {'survival','dps','survival','Melee weapon DPS; useful Hit; Crit, Haste and Agility','For a melee allocation, compare the weapon used by Raptor Strike and the stats that support melee uptime. Strength matters more here than in a ranged-only build.'},
 },
 ROGUE={
  {'assassination','dps','rogue','Dagger setup; useful Hit and Expertise; Agility, Crit and Haste','Check weapon requirements and poison damage. A melee ability Hit target is different from the poison Hit target.'},
  {'combat','dps','rogue','Weapon setup; useful Hit and Expertise; Agility, Crit and Haste','Compare main-hand damage, off-hand effects and the weapon type your talents support. Separate ability, poison and dual-wield swing reliability.'},
  {'subtlety','dps','rogue','Weapon setup; useful Hit and Expertise; Agility, Crit and Haste','Compare the weapon required by your chosen opener and attacks. Evaluate Ambush or other burst tools with the weapon you will actually use.'},
 },
 DRUID={
  {'balance','dps','caster','Useful spell Hit; Spell Power; Spell Piercing, Crit and Haste','Compare Nature and Arcane damage together. Factor in Mana sustain if it limits how many casts you can complete.'},
  {'feral','dps','cat','Crit; useful Hit and Expertise; Haste, weapon DPS, Agility and Strength','Use Cat-specific scoring that includes equipped weapon DPS under Forever rules. Compare Attack Power, Energy and any shifting Mana needs with your build.'},
  {'restoration','healer','healer','Healing Power, Crit and Haste; Spirit, Intellect and MP5','Balance throughput with Mana for your actual assignment. With Bloom, compare Spirit for expiration healing as well as regeneration.'},
 },
 SHAMAN={
  {'elemental','dps','caster','Haste, useful spell Hit and Crit; Spell Piercing and Spell Power','Compare cast speed for Lightning Bolt and spell output across the schools you use. Check Mana sustain on longer fights.'},
  {'enhancement','dps','hybrid','Weapon DPS; useful Hit and Expertise; Crit, Strength and Intellect','Compare melee damage and spell follow-ups together. Full Mental Dexterity converts 100% of Intellect into Attack Power after the November tuning. Strength and weapon upgrades deserve more attention than under the older conversion.'},
  {'restoration','healer','healer','Healing Power, Crit and Haste; Intellect, Spirit and MP5','Prioritize healing throughput and enough Mana for sustained Chain Heal or your assigned heals. Offensive stats can still help if you quest in your healing gear.'},
 },
 PRIEST={
  {'discipline','healer','healer','Healing Power, Intellect and Spirit; Crit for relevant heals','Balance cast sustain with actual healing and shield performance. Compare offensive stats separately for a Smite allocation.'},
  {'holy','healer','healer','Healing Power and Intellect; MP5, Spirit and Crit','Compare Mana per five seconds and Spirit against how much time you spend continuously casting. Keep enough health for encounters with group damage.'},
  {'shadow','dps','caster','Useful spell Hit, Crit and Spell Power; Intellect and Spirit','Shadow-only power can be a strong upgrade when Shadow spells dominate. Compare sustained damage and group Mana support across the full fight.'},
 },
 MAGE={
  {'arcane','dps','caster','Useful spell Hit, Spell Power and Crit; Spell Piercing and Haste','Finish the fight with enough Mana to sustain your Arcane burn. Compare Intellect more closely when Mana is the bottleneck.'},
  {'fire','dps','caster','Useful spell Hit, Spell Power or Fire Damage, and Crit; Spell Piercing and Haste','Crit has extra value when the build benefits from fire crit interactions. Compare Fire-only gear against general Spell Power if you mix schools.'},
  {'frost','dps','caster','Useful spell Hit after talents; Crit and Spell Power','Subtract the Hit your Frost allocation already supplies. Compare general, Frost and relevant Arcane bonuses against the casts you actually use.'},
 },
 WARLOCK={
  {'affliction','dps','caster','Spell Power or Shadow Damage; Crit and useful Hit; Haste and Spell Piercing','Compare sustained Shadow damage and subtract Hit from Suppression where it applies. Include enough Stamina to Life Tap safely.'},
  {'demonology','dps','caster','Spell Power, useful Hit and Crit; Haste and Spell Piercing','Match school bonuses to your Fire or Shadow build. General Spell Power can contribute to your demon as well as your casts.'},
  {'destruction','dps','caster','Spell Power or matching school damage; Crit and useful Hit; Haste','Fire-focused builds can use Fire-only bonuses, while Shadow builds need a different comparison. Check Suppression before selecting more Hit.'},
 },
}
local bear={'feral','tank','bear','Stamina, Defense and Armor for survival; Expertise, Hit and weapon DPS for threat',
 'Use Bear-specific scoring. Equipped weapon DPS contributes in Forever, while Bear attack speed follows the form. Compare a survival set separately from a threat set.'}
function Guide:RecipeProfile(context)
 local rows=endgame[context.class]
 local profile=rows and rows[context.tree]
 if not profile then return end
 if context.role=='healer' then return 'healer' end
 if context.role=='tank' then return 'tank' end
 if context.role~='damage' and context.role~='dps' then return end
 local stage=profile[3]
 if stage=='caster' or context.class=='PRIEST' then return 'caster' end
 if stage~='healer' and stage~='shield' then return 'physical' end
end
local levelingNotes={
 SHAMAN={
  elemental={[1]='Compare weapon DPS if melee still finishes your pulls. Shift toward Spell Power and Intellect as your offensive casts take over.'},
  enhancement={[3]='When you learn Mental Dexterity, compare the Attack Power gained from the rank you actually trained. Keep Strength and weapon damage in the comparison.'},
 },
 PALADIN={
  protection={[2]='Early on, compare one-handed weapon damage for solo kills. As Consecration becomes a larger part of multi-target threat, compare Spell Power weapons too.'},
  retribution={[3]='Compare weapon DPS and Strength for swings alongside the Spell Power that supports your Holy attacks.'},
 },
 HUNTER={['beast-mastery']={[2]='Compare ranged upgrades with the pet you use. Include enough Intellect if long pulls or missed recovery time are draining your Mana.'}},
 PRIEST={shadow={[3]='Once you learn Shadowform and most of your damage is Shadow, school-specific bonuses become a stronger option.'}},
 MAGE={fire={[2]='Spell Power starts to matter more once Fire spells do most of the work. Compare Fire-only stats if you rarely swap schools.'}},
 WARLOCK={destruction={[3]='Consider Fire-specific bonuses for Fire dungeon builds. Retain general or Shadow spell damage if your solo build still casts mostly Shadow.'}},
 DRUID={restoration={[3]='When Bloom is learned, Spirit can also contribute to expiration healing. Recheck the tradeoff against healing power and Mana regeneration.'}},
}

local leveling={
 melee={
  {'Weapon DPS','Replace weak weapons first. Use the weapon type your learned attacks require.' ,'Strength / Agility','Take useful physical stats and enough Stamina for back-to-back pulls.'},
  {'Weapon DPS and Strength','Compare your weapon with the attacks your new talents support. Use appropriate armor rather than ignoring survival.', 'Crit and useful Hit','Compare Crit once your build gets crit-based effects. Take Hit where misses are costing attacks.'},
  {'Weapon DPS, physical stats and Crit','Replace slow-to-kill setups with stronger weapons and stats that support your talents.', 'Hit and Expertise','Look at attack reliability and target level before trading a large damage upgrade for Hit.'},
 },
 rogue={
  {'Weapon DPS','Fit a weapon to the attacks you have learned. Keep the main hand updated.', 'Agility and Stamina','Favor useful Agility and enough health to finish pulls.'},
  {'Main hand, off hand and Agility','Compare both weapons as dual wield and poisons enter your setup. Keep the weapon type required by your preferred attack.', 'Crit and useful Hit','Use reliable attacks and poison application when comparing gear.'},
  {'Weapon setup and Agility','Compare weapons for attacks and poison procs, then Agility and Crit.', 'Hit and Expertise','Distinguish misses on abilities, poisons and white swings. Their requirements are different.'},
 },
 ranged={
  {'Ranged weapon DPS','Upgrade your ranged weapon for the shots you use.', 'Agility and Stamina','Build damage and enough health to survive when enemies reach you.'},
  {'Ranged weapon, Agility and Intellect','Check damage and sustain as more shots become available. For pet builds, keep pet contribution in the comparison.', 'Crit and useful Hit','Reliable shots matter more against enemies above your level.'},
  {'Ranged weapon, Crit and Agility','Compare ranged upgrades and keep enough Intellect for your shot rotation. Compare mail options as they become usable.', 'Hit and Haste','Evaluate consistently missed shots and the time you spend able to attack.'},
 },
 survival={
  {'Weapon DPS','Upgrade your ranged weapon while relying on early shots. Keep a usable melee weapon when enemies close.', 'Agility and Stamina','Pick stats that help your current attacks and survive close-range fights.'},
  {'Melee weapon and Agility','Upgrade melee weapon damage once melee abilities carry your pulls. Keep your ranged kit if you still weave shots.', 'Crit and useful Hit','Compare the attacks you actually use rather than copying a ranged setup.'},
  {'Melee weapon DPS, Agility and Strength','Compare mail and physical stats for the completed melee toolkit. Keep the ranged weapon relevant only to the shots you use.', 'Hit, Crit and Haste','Recheck attack reliability as you move to higher-level targets.'},
 },
 caster={
  {'Intellect and Stamina','Start with enough Mana and health to finish pulls. For wand users, keep wand damage current if it finishes your kills.', 'General Spell Power','Take useful spell damage when available. Keep a stat stick if its swap would reduce output or Mana uptime.'},
  {'Spell Power and Intellect','Compare the school used by your main casts. Keep enough Mana to complete pulls.', 'Crit or sustain','Take Crit when your chosen talents reward it. Prefer Intellect or Spirit when downtime is the problem.'},
  {'Spell Power and useful Hit','Compare damage and Hit against the enemies you fight. Take school-specific gear only when enough of your spells benefit.', 'Crit, Haste and Mana sustain','Compare these with your late talents and the number of casts you can complete per pull.'},
 },
 healer={
  {'Intellect and Stamina','A usable Mana pool and enough health come first on early drops.', 'Healing or spell power','Keep a healing set for groups and use useful spell damage for solo kills.'},
  {'Healing Power and Intellect','Start keeping dedicated healing pieces for dungeons. Keep enough initial Mana to handle a difficult pull.', 'Regeneration','Compare Spirit or MP5 based on how you heal and how often you can drink.'},
  {'Healing Power and Mana sustain','Compare healing output on your actual spells, then sustain. Keep a separate questing set if healing pieces slow your kills.', 'Crit and Haste','Compare their benefit for the heals and talents you use rather than sacrificing too much mana.'},
 },
 shield={
  {'Armor, Stamina and shield','Get a shield if your learned threat or defenses use it. Compare survivability first.', 'Appropriate weapon','Use a weapon that helps hold enemies without losing your shield setup.'},
  {'Armor, Stamina and Defense','Prioritize a survivable dungeon setup. Learn your new shield tools and keep the required equipment.', 'Threat and resource stats','Compare weapon damage for physical threat or Spell Power for Holy threat.'},
  {'Stamina, Armor, Defense and block','Compare heavier armor as it becomes usable. Keep shield stats that help your build.', 'Threat and reliability','Use Hit or Expertise for physical threats when useful. Compare Spell Power for spell-based threat.'},
 },
 cat={
  {'Intellect and Stamina until Cat','Use casting stats before Cat Form is available. Keep a physical set ready for the switch.', 'Agility and Strength in Cat','Once using Cat, compare form damage and equipped weapon DPS.'},
  {'Weapon DPS, Agility and Strength','Compare Cat-form damage with the talents you have learned.', 'Crit and resources','Crit supports Cat damage. Keep enough Mana if shifting often for your chosen build.'},
  {'Cat weapon DPS, Crit and physical stats','Compare form output rather than weapon speed alone.', 'Hit and Expertise','Compare attack reliability as endgame targets get closer.'},
 },
 bear={
  {'Armor and Stamina','Use your current leveling toolkit until Bear Form. Add armor and health for tank pulls in form.', 'Weapon DPS','Compare Bear threat with the weapon equipped.'},
  {'Armor, Stamina and Agility','Protect against physical damage while building enough health for dangerous pulls.', 'Weapon DPS and reliable threat','Upgrade your weapon for threat. Compare physical stats once survival is covered.'},
  {'Stamina, Armor and Defense','Use Bear-specific defensive gear as harder dungeons open. Compare upgrades in form.', 'Weapon DPS, Hit and Expertise','Build a threat option for fights where your survival is already comfortable.'},
 },
 hybrid={
  {'Weapon DPS and Intellect','Upgrade your weapon if you spend most of the pull swinging. Keep Mana for shocks and utility.', 'Strength and Stamina','Compare physical damage without losing the health needed for melee uptime.'},
  {'Weapon DPS, Strength and Crit','Use the weapon that best supports your learned melee attacks. Keep enough Intellect for shocks and totems.', 'Spell Power and Agility','Compare them by how often you cast and how much time you spend attacking.'},
  {'Weapon DPS, Strength and Crit','As melee talents come online, compare damage from swings and strikes alongside spells. Check armor you can actually equip.', 'Intellect and useful Hit','Value Mana and learned stat conversions. Check melee and spell reliability with your current gear.'},
 },
}

local function primaryTree(build)
 local totals={0,0,0}
 for _,talent in ipairs(build.talents or {}) do
  local tree=talent.treeIndex
  if totals[tree] then totals[tree]=totals[tree]+(talent.rank or 0) end
 end
 local best=1
 for i=2,3 do if totals[i]>totals[best] then best=i end end
 return best
end

function Guide:ForBuild(class,build,level)
 level=math.max(1,math.min(60,math.floor(tonumber(level) or 1)))
 local out={url=self.url,level=level,
  limits='Stamina above 20 grants 15 health per point in WoW: Forever. These are comparison priorities, with provisional orders where the source is based on beta or simulation. Level-60 Hit and Expertise targets depend on your enemy, talents, and attack type. They do not apply throughout leveling.'}
 if not build or not endgame[class] then out.available=false;out.notice='Choose a class and specialization to see gear guidance.';return out end
 out.available=true;out.title=build.title;out.role=build.role;out.buildId=build.id;out.source=build.source
 out.guideReference=FC.GuideSources and FC.GuideSources:ForBuild(class,build)
 local context=FC.SpecScenarios and FC.SpecScenarios.ForPreview and FC.SpecScenarios:ForPreview(class,build)
 local tree=context and context.treeIndex or out.guideReference and out.guideReference.tree or primaryTree(build)
 out.spec=context and context.spec or build.specialization or build.title or class
 local named=(out.spec..' '..(build.title or '')):lower()
 local profile=endgame[class][tree]
 if class=='DRUID' and build.role=='tank' then
  profile=bear
 elseif class=='SHAMAN' then
  for _,talent in ipairs(build.talents or {}) do
   if talent.name=='Stormstrike' and (talent.rank or 0)>0 then profile=endgame.SHAMAN[2];break end
  end
 end
 local slug,role,stage,priorities,note=profile[1],profile[2],profile[3],profile[4],profile[5]
 local slugKey=slug:gsub('-','_')
 local key='gear.endgame.'..class:lower()..'.'..(profile==bear and 'bear' or slugKey)
 if class=='PRIEST' and build.role=='damage' and tree==1 then
  key='gear.override.smite'
  stage,priorities,note='caster','Useful spell Hit, Spell Power and Mana sustain','For Smite, compare general Spell Power and Holy damage. Keep enough Mana for offensive casts and any assigned shields or dispels.'
 elseif class=='PALADIN' and named:find('shockadin',1,true) then
  key='gear.override.shockadin'
  stage,priorities,note='caster','Spell Power, useful spell Hit, Crit and Intellect','Prioritize Holy burst. A spell-focused weapon can beat a physical-only upgrade when Holy Shock and Judgment dominate your damage.'
 elseif class=='MAGE' and named:find('frostfire',1,true) then
  key='gear.override.frostfire'
  priorities,note='Useful spell Hit, general Spell Power and Crit','Compare damage across the schools the build actually casts. General Spell Power supports a mixed spellbook more reliably than a single-school bonus.'
 elseif class=='SHAMAN' and named:find('elehance',1,true) then
  key='gear.override.elehance'
  stage,priorities,note='hybrid','Weapon DPS, useful Hit, Intellect and Spell Power','Compare the melee and spell portions together. Value spell stats more when your actual build casts more often.'
 elseif build.role=='healer' and role~='healer' then
  key='gear.override.healer'
  stage,priorities,note='healer','Healing Power, Intellect and regeneration','Use your healing allocation and assignment to judge throughput and how long your Mana lasts.'
 elseif build.role=='tank' and role~='tank' then
  key='gear.override.tank'
  stage,priorities,note='shield','Armor, Stamina and reliable threat','Compare survival first and choose threat stats for the attacks or spells that actually hold enemies.'
 end
 if build.role=='healer' then out.limits=out.limits..' Check whether any healer item weights are curated placeholders.' end
 local sourceBase='https://www.wowhead.com/forever/guide/classes/'..class:lower()..'/'..slug..'/'
 out.statReference=sourceBase..'stat-priority-pve-'..role
 out.levelingReference=sourceBase..role..'-leveling-tips'
 out.checked='2026-11-30'
 local band=level>=60 and 4 or level>=40 and 3 or level>=20 and 2 or 1
 out.band=Guide.levels[band+1].label
 out.bandMessage=Guide.levels[band+1].message
 if band==4 then
  out.stats={stat(priorities,note,key)}
  out.plan=stage=='hybrid' and 'Compare Enhancement weapon and spell damage together.' or note
  if stage=='hybrid' then out.stats[2]=stat('Spell power','Check the output of your lightning, shocks and other spell follow-ups before trading a hybrid set for physical-only gear.','gear.hybrid.spell_power') end
 else
  out.stats=tiles('gear.leveling.'..stage..'.band'..band,(unpack or table.unpack)(leveling[stage][band]))
  local notes=levelingNotes[class] and levelingNotes[class][slug]
  out.plan=notes and notes[band] or 'Compare gear for the abilities you have at this level. Recheck your priorities when you learn a major talent or change weapons.'
  out.planMessage=notes and notes[band] and ('gear.plan.'..class:lower()..'.'..slugKey..'.band'..band) or 'gear.plan.general'
 end
 out.talentNotes={}
 if band==4 and FC.TalentLessons then
  for _,talent in ipairs(build.talents or {}) do
   if (talent.rank or 0)>0 then
    local lesson=FC.TalentLessons:GetLesson(class,build,talent)
    local effect=lesson and lesson.effect
    if talent.name=='Mental Dexterity' and class=='SHAMAN' then
     effect='Converts Intellect to Attack Power at 33%, 66% or 100%, depending on rank.'
    end
    if effect then
     local description=effect:lower()
     if description:find('critical',1,true) or description:find('attack power',1,true) or description:find('intellect',1,true)
      or description:find('agility',1,true) or description:find('strength',1,true) then
      out.talentNotes[#out.talentNotes+1]={name=talent.name,effect=effect}
      if #out.talentNotes==4 then break end
     end
    end
   end
  end
 end
 return out
end
