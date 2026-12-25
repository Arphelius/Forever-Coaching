local CreateFrame=ForeverCoaching and ForeverCoaching.CreateLocalizedFrame or CreateFrame
local FC=ForeverCoaching
local unpack=unpack or table.unpack
local positions={Talents=1}
local learnLabels={
 ['Choose one']='learn.ui.choose_one',['Situational']='learn.ui.situational',
 ['Single Target']='learn.ui.single_target',['Two Targets']='learn.ui.two_targets',
 ['Mana Recovery']='learn.ui.mana_recovery',['Group Healing']='learn.ui.group_healing',
}
local function learnMessageKey(text)
 return text and FC.LearnSourceMessages and FC.LearnSourceMessages[text]
end
-- The tooltip art can resolve to the first rank. Only ask the client for the
-- rank whose catalog text was selected for this lesson.
local function descriptionSpellID(spell,description)
 for _,rank in ipairs(spell and spell.rankEffects or {}) do
  if rank.text==description and rank.id then return rank.id end
 end
end
function FC:ResolveLearnEffect(original,spell,allowClient,observedID)
 local locale=self.Localization
 if locale and allowClient then
  local id
  if original and original~='' then id=descriptionSpellID(spell,original) else id=observedID end
  local native=locale:SpellDescription(id)
  if native then return native,nil,true end
 end
 if not original or original=='' then return end
 local key=learnMessageKey(original)
 return key or original,key,false
end
local enhancementPages={
 rotation={
  {'Windfury Weapon','Before the pull, when your weapon imbue is missing.','Apply Windfury Weapon to your weapon.','Keeps your melee swings contributing to burst damage and Maelstrom Weapon opportunities.'},
  {'Strength of Earth Totem','At the start of a pull when the melee group will fight within totem range.','Drop Strength of Earth Totem near the melee group.','Gives nearby allies Strength. Keep the existing totem if it still covers the group.'},
  {'Windfury Totem','At the start of a pull when the group can benefit from Windfury and stay in range.','Drop Windfury Totem near the melee group.','Provides the air-slot melee buff while the group fights around the totem.'},
  {'Magma Totem','Several enemies are grouped and area damage will not break crowd control.','Drop Magma Totem beside the pack.','Damages nearby enemies. This is the fire-slot choice for area damage.','aoe','Fire Totem'},
  {'Searing Totem','One enemy is the main target and it is safe for a damage totem to attack.','Drop Searing Totem in range of the target.','Provides single-target fire damage. Use it in place of Magma Totem for this pull.','single','Fire Totem'},
  {'Mana Spring Totem','Use this water totem when the group needs Mana more than steady healing.','Drop Mana Spring Totem within range of the group.','Restores Mana. It shares the water slot with Healing Stream Totem.','mana','Water Totem'},
  {'Healing Stream Totem','Use this water totem when allies will benefit more from steady healing than Mana recovery.','Drop Healing Stream Totem within range of the party.','Provides steady group healing. Use it in place of Mana Spring Totem.','healing','Water Totem'},
  {'Rage of the Farseer','It is ready and you can stay in melee on an attackable target long enough to benefit.','Activate Rage of the Farseer while you can keep swinging.','Use the attack-speed window on weapon swings. Save it if the pull will end immediately or force you out of melee.'},
  {'Stormstrike','You are in safe melee range of the priority target and Stormstrike is ready.','Press Stormstrike on the target that needs to die first.','Deals melee damage and sets up your eligible Lightning Bolt or Earth Shock follow-up.'},
  {'Fire Nova','Your fire totem is close enough to hit several enemies without breaking crowd control.','Press Fire Nova while the pack is beside your fire totem.','The area damage centers on the totem. Place the totem where you want the damage.','aoe'},
  {'Lightning Bolt','Maelstrom Weapon makes Lightning Bolt instant and your priority target is in range.','Spend the instant cast on Lightning Bolt.','Adds ranged damage without pausing for a hard cast. Skip this step if your build does not have the proc.'},
  {'Flame Shock','Your target will live long enough for the damage over time and Flame Shock is missing or has expired.','Press Flame Shock on the priority target.','Maintains damage between melee abilities. It shares a cooldown with Earth Shock.','dot','Shock'},
  {'Earth Shock','Flame Shock is already active or the enemy will die quickly. Keep Earth Shock ready if you have the next interrupt.','Press Earth Shock on the priority target.','Adds instant damage. Hold it if your party needs it to stop the next cast.','instant','Shock'},
 },
 utility={
  {'Healing Wave','You or an ally need a substantial heal and you can finish the cast safely.','Cast Healing Wave on the injured target.','Use it to cover a healing gap before returning to melee.'},
  {'Lesser Healing Wave','An ally needs a faster direct heal and there is no time for Healing Wave.','Cast Lesser Healing Wave on the injured target if you have it learned.','Trades Mana efficiency for a faster response.'},
  {'Cure Disease','An ally has a removable Disease and the mechanic allows cleansing.','Cast Cure Disease on the affected ally.','Removes the Disease so the party does not have to heal through its remaining effect.'},
  {'Cure Poison','An ally has a removable Poison and the mechanic allows cleansing.','Cast Cure Poison on the affected ally.','Removes the Poison before it continues to affect the ally.'},
  {'Purge','An enemy gains a beneficial Magic effect you can remove.','Cast Purge on the buffed enemy.','Removes an eligible enemy buff such as a shield or a damage boost.'},
  {'Poison Cleansing Totem','Party members keep taking removable Poison effects while fighting in the same area.','Drop Poison Cleansing Totem within range of the affected party members.','Use it to cover repeated poisoning. Use a direct cleanse when an ally cannot wait for a pulse.'},
  {'Grounding Totem','A dangerous enemy spell is about to land and the spell can be grounded.','Drop Grounding Totem near the party before the spell lands.','Cover the incoming spell, then restore Windfury Totem when the danger passes.'},
  {'Tremor Totem','An upcoming Fear or similar effect can be cleared by Tremor Totem.','Drop Tremor Totem where affected allies will stay in range.','Keeps the group fighting through the control effect. Restore Strength of Earth Totem afterward when appropriate.'},
  {'Earthbind Totem','Enemies need to be slowed so your group can kite or reposition.','Drop Earthbind Totem along the enemies’ path.','Slows enemies crossing its area. Use it when movement matters more than the regular earth-slot buff.'},
  {'Stoneskin Totem','Physical hits are putting sustained pressure on your party.','Drop Stoneskin Totem within range of the allies taking the hits.','Reduces physical damage taken. Return to Strength of Earth when the protection is no longer needed.'},
  {'Stoneclaw Totem','Loose enemies can be taunted by the totem and temporarily drawing them off the party would help.','Drop Stoneclaw Totem near the loose enemies and away from the next pack.','Buys a short window to reposition. Coordinate with your tank before moving enemies.'},
  {'Fire Resistance Totem','The pull has sustained Fire damage that the party can mitigate with resistance.','Drop Fire Resistance Totem near the group.','Use the resistance when it matters more than the fire-slot damage totem.'},
  {'Frost Resistance Totem','The pull has sustained Frost damage that the party can mitigate with resistance.','Drop Frost Resistance Totem near the group.','Use the resistance for that damage window, then restore the regular totem for its slot.'},
  {'Nature Resistance Totem','The group will take sustained Nature damage that can be mitigated with resistance.','Drop Nature Resistance Totem near the group.','Use it when Nature protection matters more than the normal totem buff.'},
  {'Grace of Air Totem','Your party wants the Agility buff and already has its Windfury needs covered.','Drop Grace of Air Totem within range of the allies using it.','Provides an air-slot group buff for that setup.'},
  {'Flametongue Totem','Your melee group benefits from the Flametongue buff more than another fire totem for this pull.','Drop Flametongue Totem within range of the melee group.','Adds fire damage to eligible melee hits while allies stay in range.'},
  {'Call of the Elements','You need to place the totem set you prepared for the next pull.','Press Call of the Elements after checking your Totem Bar.','Places the configured set together. Check the fire and water choices before you press it.'},
  {'Totemic Call','The party has moved away from your active totems and still needs them.','Press Totemic Call from the new position.','Moves active totems to you without choosing a new set.'},
  {'Totemic Recall','The pull is over and the group is leaving its current totem position.','Press Totemic Recall before moving on if the old totems are no longer needed.','Removes the old totems and returns some of their Mana cost.'},
  {'Water Walking','The group’s route crosses water and a party member needs to stay on the surface.','Cast Water Walking before that player enters the water.','Use it to help with the crossing, then resume normal pull preparation.'},
 },
}
local shamanLessons={}
for _,chapter in pairs(enhancementPages) do
 for _,lesson in ipairs(chapter) do shamanLessons[lesson[1]]=lesson end
end
-- Forever guides supply timing and purpose. The selected spec's ranked
-- Warcraft Logs examples determine which lessons the book can show.
local shamanRotation={
 elemental={
  {'Call of the Elements','Before engaging, when you have time to place the configured totems.','Press Call of the Elements to place your prepared set.','Use Mana Spring for caster sustain. Configure Strength of Earth and Windfury when the melee group needs their buffs.'},
  {'Mana Spring Totem','Your Mana-using allies can stay within range during the pull.','Drop Mana Spring Totem near the Mana users.','Helps sustain repeated spell casts over the pull.'},
  shamanLessons['Magma Totem'],shamanLessons['Searing Totem'],
  {'Flame Shock','Your priority target will live long enough for the damage over time to matter.','Press Flame Shock on the priority target.','Let the existing effect finish before replacing it.'},
  {'Lightning Mastery','The enemies are in range and you can stand still for the burst window.','Activate Lightning Mastery if your build has learned it.','Use the shorter lightning casts while you can finish them safely.'},
  {'Chain Lightning','Nearby enemies can all be hit safely. On one target use it selectively when Clearcasting and Mana allow.','Cast Chain Lightning on the priority target.','Spend Mana on jumps that matter and keep it away from controlled enemies.','aoe'},
  {'Fire Nova','Your active fire totem is beside a group you can damage safely.','Press Fire Nova when the pack is in range of the totem.','Deals area damage around the fire totem.','aoe'},
  {'Lightning Bolt','You have a safe cast window and no higher-priority spell is due.','Cast Lightning Bolt on the priority target.','Use it as your main filler while managing Mana.'},
 },
 restoration={
  {'Call of the Elements','Before the pull, while the party is safe and you can finish the setup cast.','Place your configured healing and support totem set.','Choose the water totem for the group’s needs and coordinate shared buffs with other Shamans.'},
  {'Stoneskin Totem','Repeated physical hits are pressuring the tank or party.','Place Stoneskin Totem in range of the allies taking damage.','Use the earth slot for mitigation when it has more value than a melee buff.','protection','Earth Totem'},
  {'Strength of Earth Totem','The melee group needs the Strength buff and physical damage is manageable.','Place Strength of Earth Totem in range of those allies.','Use the earth slot for group damage during a stable pull.','melee','Earth Totem'},
  {'Healing Stream Totem','The group will take steady damage while staying near your water totem.','Drop Healing Stream Totem in range of the group.','Provides passive recovery and shares a slot with Mana Spring Totem.','healing','Water Totem'},
  {'Mana Spring Totem','Mana users will benefit more from steady recovery than the group would from passive healing.','Drop Mana Spring Totem near the Mana users.','Use it in place of Healing Stream while the group needs Mana.','mana','Water Totem'},
  {'Mana Tide Totem','Your party has spent enough Mana to benefit and can stay in range.','Drop Mana Tide Totem if talented. Restore your usual water totem after it expires.','Use the recovery window before the group runs out of Mana.'},
  {'Riptide','An ally can benefit from healing over time or is a good starting target for an upcoming Chain Heal.','Apply Riptide to that ally when talented.','Prepares sustained recovery and supports a later Chain Heal.'},
  {'Chain Heal','Several injured allies are close enough for the heal to jump.','Start Chain Heal on an injured ally near the others.','Prefer a suitable Riptide target when the jumps will still reach the group.','healing'},
  {'Healing Wave','One ally needs substantial healing and your cast will land in time.','Cast Healing Wave on that ally.','Use direct healing for concentrated damage.','single'},
  {'Lesser Healing Wave','An ally needs direct healing before Healing Wave could finish.','Use Lesser Healing Wave if learned.','Trade efficiency for a quicker response.'},
  {'Searing Totem','The group is stable and you have Mana to spare for safe single-target damage.','Place Searing Totem where it can reach the target.','Adds passive damage while you stay focused on healing.','single'},
 },
 elehance={
  {'Strength of Earth Totem','Your melee-heavy group needs the Strength buff and can stay within range.','Place Strength of Earth Totem near the melee group.','Supports the melee group this hybrid is built around.'},
  {'Windfury Totem','Your melee group needs Windfury and another Shaman is not covering it.','Place Windfury Totem near the group.','Maintains melee support while you weave swings and casts.'},
  {'Flametongue Weapon','Before combat, when preparing the hybrid’s fire-imbued weapon.','Apply Flametongue Weapon if it is missing.','Keep the imbue active so melee swings contribute between spells.'},
  {'Mana Spring Totem','You and other Mana users will stay in range while you alternate melee with spells.','Drop Mana Spring Totem within reach of the group.','Supports repeated casts without changing your melee setup.'},
  shamanLessons['Magma Totem'],shamanLessons['Searing Totem'],
  {'Stormstrike','You can reach the priority target safely and Stormstrike is ready.','Use Stormstrike in melee, then look for a safe offensive spell follow-up.','Keeps the hybrid’s melee setup working alongside its Elemental spells.'},
  {'Fire Nova','The group is safely stacked around your active fire totem.','Use Fire Nova from the totem’s position.','Adds pack damage without committing to a hard cast.','aoe'},
  {'Flame Shock','Your priority target will live long enough for the damage over time to matter.','Apply Flame Shock and refresh when it falls off.','Maintains pressure between swings and other spells.'},
  {'Lightning Bolt','You have a safe cast window between melee swings.','Cast Lightning Bolt on your priority target when the cast fits.','Return to melee actions when the cast would cost you a swing.'},
  shamanLessons['Earth Shock'],
 },
}
local shamanUtilityNames={
 'Purge','Cure Disease','Cure Poison','Poison Cleansing Totem',
 'Grounding Totem','Tremor Totem','Earthbind Totem','Stoneskin Totem','Stoneclaw Totem',
 'Fire Resistance Totem','Frost Resistance Totem','Nature Resistance Totem','Grace of Air Totem',
 'Flametongue Totem','Totemic Call','Totemic Recall',
}
local waterShield={'Water Shield','Before a pull, check whether Water Shield is missing or its charges are spent.','Apply or refresh Water Shield during a safe moment.','Helps sustain Mana for healing. Handle urgent heals before refreshing it.'}
local interrupt={'Earth Shock','A dangerous enemy cast is interruptible and it is your turn to stop it.','Use Earth Shock on the caster before the cast finishes.','Hold the shock for that cast when the group needs the interrupt.'}
-- Supporting casts and pull setup for the selected Forever specialization.
local pullPriority={
 DRUID={
  balance={'Moonkin Form','Insect Swarm','Moonfire','Hurricane','Starfire','Wrath'},
  feral={'Cat Form','Rake','Shred','Rip','Ferocious Bite'},
  guardian={'Dire Bear Form','Faerie Fire','Demoralizing Roar','Primal Bite','Swipe (Bear)','Lacerate','Maul'},
  restoration={'Rejuvenation','Wild Growth','Swiftmend','Regrowth','Healing Touch'},
 },
 HUNTER={
  beastmastery={"Hunter's Mark",'Bestial Wrath','Multi-Shot','Aimed Shot','Arcane Shot','Serpent Sting'},
  marksmanship={"Hunter's Mark",'Multi-Shot','Sniper Shot','Aimed Shot','Serpent Sting','Arcane Shot'},
  survival={'Explosive Trap','Multi-Shot','Immolation Trap','Strider Kick','Mongoose Bite','Raptor Strike'},
 },
 MAGE={
  arcane={'Arcane Power','Arcane Explosion','Arcane Wrath','Arcane Blast'},
  fire={'Flamestrike','Scorch','Fire Blast','Pyroblast'},
  frost={'Blizzard','Frostbolt','Ice Lance'},
  frostfire={'Flamestrike','Frostfire Bolt','Fire Blast','Pyroblast'},
 },
 PALADIN={
  holy={'Seal of Wisdom',"Light's Vigil",'Holy Shock','Holy Light','Flash of Light'},
  protection={'Righteous Fury','Seal of Fury','Consecration','Judgment','Holy Shield','Holy Strike'},
  retribution={'Seal of Command','Judgment','Consecration','Holy Strike','Hammer of Wrath'},
 },
 PRIEST={
  discipline={'Power Word: Shield','Prayer of Healing','Penance','Flash Heal','Greater Heal'},
  holy={'Prayer of Mending','Prayer of Healing','Renew','Flash Heal','Greater Heal'},
  shadow={'Shadowform','Shadow Word: Pain','Mind Blast','Mind Flay','Shadow Word: Death'},
 },
 ROGUE={
  assassination={'Mutilate','Slice and Dice','Rupture','Eviscerate'},
  combat={'Adrenaline Rush','Blade Flurry','Sinister Strike','Slice and Dice','Eviscerate'},
  subtlety={'Ambush','Hemorrhage','Backstab','Rupture','Slice and Dice','Eviscerate'},
 },
 WARLOCK={
  affliction={'Corruption','Bane of Agony','Wrack','Rain of Fire','Shadow Bolt'},
  demonology={'Corruption','Hellfire','Searing Pain','Shadow Bolt'},
  destruction={'Rain of Fire','Immolate','Conflagrate','Incinerate','Shadowburn'},
 },
 WARRIOR={
  arms={'Battle Shout','Sweeping Strikes','Cleave','Rend','Mortal Strike','Overpower','Execute'},
  fury={'Battle Shout','Whirlwind','Cleave','Bloodthirst','Execute'},
  protection={'Thunder Clap','Demoralizing Shout','Shield Slam','Revenge','Sunder Armor','Shield Block','Cleave'},
 },
}
local pullTiming={
 ['Moonkin Form']='Before dealing ranged damage, when your build has learned Moonkin Form.',
 ['Cat Form']='Before the pull, while preparing to deal melee damage with Energy and combo points.',
 ['Dire Bear Form']='Before taking aggro, when you are assigned to tank and have Dire Bear Form.',
 ['Insect Swarm']='The target will survive long enough for its periodic damage to matter.',
 ['Faerie Fire']='Your tank target lacks the armor debuff and physical attacks can benefit.',
 ['Demoralizing Roar']='The enemies will be dealing physical damage and lack your attack-power reduction.',
 ['Primal Bite']='Your Bear-form attack is ready and the priority enemy is in melee.',
 ['Swipe (Bear)']='Several enemies assigned to you are in reach and can safely be hit.',
 ['Lacerate']='The Bear tank is fighting one priority target and can build or refresh the bleed.',
 ['Ferocious Bite']='You have combo points to spend and you can afford the bite without dropping a needed bleed.',
 ['Swiftmend']='An ally with an eligible heal-over-time effect needs quick recovery.',
 ["Hunter's Mark"]='Before attacking a priority enemy that will live long enough to benefit from the mark.',
 ['Bestial Wrath']='Your pet can stay on an attackable target for the damage window.',
 ['Immolation Trap']='The target will trigger the damaging trap and it will not disrupt crowd control.',
 ['Arcane Power']='You have enough Mana and can safely cast through a damage window.',
 ['Frostfire Bolt']='The priority enemy can be cast on safely and you have learned Frostfire Bolt.',
 ['Scorch']='Your main spell: cast it whenever nothing better is ready. It also keeps the Fire damage bonus on the target if you have Improved Scorch.',
 ['Seal of Wisdom']='Before healing, when the seal can support your Mana and healing plan.',
 ["Light's Vigil"]='The party will take group damage soon. Prepare it on the ally you plan to follow with Holy Shock.',
 ['Holy Shock']='Use it on an injured ally who needs immediate recovery.',
 ['Righteous Fury']='Always on while you tank. Turn it on again after a death.',
 ['Seal of Fury']='While assigned to tank, when you need the seal’s threat support.',
 ['Seal of Command']='Before engaging in melee when this is your selected damage seal.',
 Judgment='Your damage or tank seal is active and your assigned target is in range.',
 Consecration='The enemy pack will stay in the area and you can afford the Mana.',
 ['Holy Strike']='You can safely reach the priority enemy in melee and the attack is ready.',
 ['Holy Shield']='You have learned Holy Shield and are about to take blockable melee hits.',
 ['Greater Heal']='An ally needs a substantial heal and the cast will finish in time.',
 Shadowform='Before starting the damage pull, when no healing assignment requires you to stay out of Shadowform.',
 ['Shadow Word: Death']='Finish a low-health enemy when the backlash will be safe if the target survives.',
 ['Slice and Dice']='Spend combo points to establish or refresh the swing-speed buff before it drops.',
 ['Adrenaline Rush']='You have a safe melee window and can spend the extra Energy without capping.',
 ['Bane of Agony']='Your chosen damage curse is missing and the target will live long enough for it to ramp up.',
 Shadowburn='Use it for a safe instant hit when the target and Soul Shard cost make it worthwhile.',
 ['Battle Shout']='Before the pull or when your group’s attack-power shout is about to expire.',
 ['Sweeping Strikes']='Several attackable enemies are close enough for your melee hits to cleave.',
 ['Demoralizing Shout']='A group of enemies is dealing physical damage and its attack-power debuff needs refreshing.',
 ['Sunder Armor']='The assigned target can benefit from armor reduction and your group needs you to maintain it.',
 ['Shield Block']='Prepare for blockable incoming attacks while you are holding the target with a shield.',
 Bloodthirst='Your tank build has learned Bloodthirst, the priority target is in reach, and you can spare Rage for the attack.',
}
local pullPhase={
 Hurricane='aoe', ['Swipe (Bear)']='aoe', Lacerate='single', ['Multi-Shot']='cleave', ['Explosive Trap']='aoe', Volley='aoe',
 ['Arcane Explosion']='aoe', Flamestrike='aoe', Blizzard='aoe', ['Cone of Cold']='aoe', ['Blast Wave']='aoe',
 Consecration='aoe', ['Holy Wrath']='aoe', ['Bane of Havoc']='cleave',
 ['Prayer of Healing']='healing', ['Prayer of Mending']='healing', ['Wild Growth']='healing', Tranquility='healing',
 ["Light's Vigil"]='healing', ['Greater Heal']='single',
 ['Blade Flurry']='cleave', ['Rain of Fire']='aoe', Hellfire='aoe', Cleave='cleave', Whirlwind='aoe', ['Thunder Clap']='aoe',
}
local smitePreview={
 {'Holy Fire','The target will survive useful ticks and you have a safe casting window.'},
 {'Smite','Holy Fire is handled and there is time to cast on the priority enemy.'},
 {'Holy Nova','Several permitted targets are close enough to hit without breaking crowd control.','aoe'},
}
local shockadinPreview={
 {'Holy Shock','The priority enemy is in range and your damage window is open.'},
 {'Judgement','Your damage seal is active and the priority target is in range.'},
 {'Consecration','The enemy pack will stay in the area and you can afford the Mana.','aoe'},
}
-- Shared class tools still need a cast in the selected role’s ranked examples.
-- These triggers cover practical dungeon uses that aren't always in a pull profile.
local supportTiming={
 DRUID={
  {'Innervate','You or an assigned Mana user needs recovery and can benefit before the next pull or damage window.'},
  {'Barkskin','Predictable damage is about to land or you need protection while moving.'},
  {'Rebirth','An ally is down, the group wants a combat resurrection, and you have a safe cast window.'},
  {'Remove Curse','An ally is cursed and the fight lets you remove it.'},
  {'Abolish Poison','An ally is poisoned and the fight lets you cleanse it.'},
 },
 HUNTER={
  {'Freezing Trap','You are assigned to control an enemy that can be trapped. Keep damage away from it.'},
  {'Frost Trap','A pack needs to be slowed for kiting or to keep it away from the party.'},
  {'Feign Death','Your threat is dangerous and you can drop it without leaving the group exposed.'},
  {'Disengage','You need to open distance and your landing path is safe.'},
  {'Mend Pet','Your pet is taking damage and needs recovery to stay active.'},
  {'Concussive Shot','A vulnerable enemy needs slowing so the party can kite or reposition.'},
 },
 MAGE={
  {'Counterspell','An interruptible enemy cast has started and it is your turn to stop it.'},
  {'Polymorph','You are assigned to control a vulnerable enemy and allies can avoid breaking it.'},
  {'Remove Lesser Curse','An ally has a removable Curse that should be cleansed.'},
  {'Frost Nova','Vulnerable enemies are too close and rooting them will let the group make space.'},
  {'Evocation','You need Mana recovery and there is time to finish a safe channel.'},
 },
 PALADIN={
  {'Cleanse','A target has an effect that Cleanse can remove safely.'},
  {'Purify','An ally has a removable effect supported by Purify.'},
  {'Blessing of Freedom','A slow or root keeps an ally from reaching a safe or assigned position.'},
  {'Blessing of Sacrifice','An ally needs protection and you can safely take the transferred damage.'},
  {'Lay on Hands','An ally is in immediate danger and your usual heal will land too late.'},
  {'Blessing of Protection','An ally needs short protection from physical attacks and can safely give up their own physical attacks.'},
 },
 PRIEST={
  {'Dispel Magic','An eligible Magic effect should be removed and the encounter allows it.'},
  {'Abolish Disease','An ally has a removable Disease that needs clearing.'},
  {'Fear Ward','An assigned ally is about to face a Fear that can be prevented.'},
  {'Fade','Enemies are turning toward you and you need time for the tank to regain control.'},
  {'Shackle Undead','A vulnerable Undead enemy is assigned to you for crowd control.'},
 },
 ROGUE={
  {'Kick','A dangerous, interruptible cast is in melee range and it is your turn to stop it.'},
  {'Sap','Before the pull, you are assigned to control an eligible enemy while stealthed.'},
  {'Blind','An enemy needs temporary control and the party can stop damaging it.'},
  {'Feint','Your threat is climbing and you can afford to spend Energy to ease it.'},
  {'Evasion','Avoidable melee hits are threatening you while the tank regains control.'},
 },
 WARLOCK={
  {'Life Tap','You need Mana, have enough health to spend, and incoming damage is safe.'},
  {'Banish','A vulnerable Demon or Elemental needs to be kept out of the fight.'},
  {'Fear','An enemy needs control and its movement cannot pull an additional pack.'},
  {'Health Funnel','Your active demon needs healing and you can safely spend health to keep it alive.'},
  {'Shadow Ward','Predictable Shadow damage is about to hit and can be absorbed.'},
 },
 WARRIOR={
  {'Pummel','An assigned interruptible spell is underway and you meet the stance and Rage requirements.'},
  {'Shield Bash','An enemy begins a dangerous interruptible cast and you have the necessary shield equipped.'},
  {'Disarm','A vulnerable weapon user is threatening the party and taking the weapon away will help.'},
  {'Shield Wall','A dangerous damage window is imminent and your shield and stance are ready.'},
  {'Taunt','An enemy you are assigned to tank turns away and can be taunted.'},
 },
}
function FC:GetLearnSpellbookPages(class,build,category)
 local source=FC.RecordedAbilityEvidence
 local guide=FC.GuideSources and FC.GuideSources:ForBuild(class,build)
 local specs=FC.GuideSources and FC.GuideSources.specs and FC.GuideSources.specs[class]
 local entry=guide and specs and specs[guide.tree]
 if not entry then return {} end
 local function key(name)return (name or ''):lower():gsub('[^%w]','') end
 local spec=key(entry[1])
 local buildName=(build and build.title or ''):lower()
 if class=='SHAMAN' and buildName:find('elehance',1,true) then spec='elehance' end
 if class=='MAGE' and buildName:find('frostfire',1,true) then spec='frostfire' end
 if class=='DRUID' and spec=='feral' and build and build.role=='tank' then spec='guardian' end
 local rankRole=build and (build.role=='healer' and 'hps' or build.role=='tank' and 'tank') or 'dps'
 local samples=source and source.schema==4 and source.specs or {}
 local sample=samples[class..':'..spec..':'..rankRole]
 local note
 if spec=='frostfire' then sample=samples['MAGE:fire:dps'];note='Related Fire DPS examples' end
 if rankRole=='tank' and not sample and (class=='PALADIN' or class=='WARRIOR') then
  sample=samples[class..':protection:tank'];spec='protection';note='Related Protection tank examples'
 end
 local preview
 if class=='PRIEST' and buildName:find('smite',1,true) then preview=smitePreview
 elseif class=='PALADIN' and buildName:find('shockadin',1,true) then preview=shockadinPreview end
 if preview then
  if category=='rotation' then
   local pages={}
   for _,lesson in ipairs(preview) do
    pages[#pages+1]={item={name=lesson[1]},step={when=lesson[2],action='Press '..lesson[1]..'.'},phase=lesson[3]}
   end
   return pages,'MythicSim preview / no matched DPS sequence'
  end
  if class=='PRIEST' then sample=samples['PRIEST:holy:hps'];note='Related Holy healer examples' end
  if class=='PALADIN' then sample=samples['PALADIN:retribution:dps'];note='Related Retribution DPS examples' end
 end
 local reviewed=FC.GuideSources.RotationForBuild and FC.GuideSources:RotationForBuild(class,build)
 local catalog=reviewed and FC.ForeverSpellCatalog and FC.ForeverSpellCatalog.classes[class]
 local observed=sample and sample.abilities or {}
 if not sample and not catalog then return {} end
 local talents={}
 for _,talent in ipairs(build and build.talents or {}) do
  if (talent.rank or 0)>0 then talents[talent.name]=true end
 end
 local function findItem(name,allowGuide)
  local id=key(name)
  local canonical=name=='Judgment' and 'Judgement' or name=='Swipe (Bear)' and 'Swipe' or name
  if catalog and canonical~='Aimed Shot' and canonical~='Consecration' and catalog.talents[canonical] and not talents[canonical] then return end
  local item=observed[id] or observed[key(canonical)]
  local spell=allowGuide and catalog and catalog.spells[canonical]
  if item then return item end
  if spell then return {name=name, spellIDs=spell.ids and spell.ids[1] and {[spell.ids[1]]=true}} end
 end
 if class=='SHAMAN' and (spec=='enhancement' or shamanRotation[spec]) then
  local lessons=enhancementPages[category]
  if spec~='enhancement' then
   if category=='rotation' then lessons=shamanRotation[spec]
   else
    lessons={}
    if spec=='restoration' then lessons[#lessons+1]=waterShield
    else
     lessons[#lessons+1]=shamanLessons['Healing Wave']
     lessons[#lessons+1]=shamanLessons['Lesser Healing Wave']
    end
    if spec~='elehance' then lessons[#lessons+1]=interrupt end
    for _,name in ipairs(shamanUtilityNames) do
     if spec~='restoration' or name~='Stoneskin Totem' then lessons[#lessons+1]=shamanLessons[name] end
    end
   end
  end
  local pages,groups={},{}
  for _,lesson in ipairs(lessons) do
   local name,when,action,effect,phase,slot=unpack(lesson)
   local item=findItem(name,true)
   if item then
    local page={item=item,step={when=when,action=action,why=effect},phase=phase}
    local slotPage=slot and groups[slot]
    if slotPage then
     local first=pages[slotPage]
     pages[slotPage]={item=first.item,title=slot,choices={first,page}}
    else
     pages[#pages+1]=page
     if slot then groups[slot]=#pages end
    end
   end
  end
  return pages,spec=='elehance' and 'Forever hybrid priorities' or reviewed and 'Forever guide priorities' or nil
 end

 local items,added={},{}
 local priority=pullPriority[class] and pullPriority[class][spec]
 local function add(spell,step,phase,authored)
  if not spell then return end
  local id=key(spell)
  local item=findItem(spell,authored)
  if item and (authored or item.category==category) and not added[id] then
   added[id]=true
   items[#items+1]={item=item,step=step,phase=phase}
  end
 end
 local profile=build and FC.SpecScenarios and FC.SpecScenarios.ForPreview and FC.SpecScenarios:ForPreview(class,build)
 local phases=category=='rotation' and {'aoe','cleave','single','burst'} or {'interrupt','utility','heal','movement','resources'}
 if catalog and category=='rotation' then
  -- Read the core single-target priority first, then its distinct pack and
  -- burst actions. A guide-only step is still useful when public logs are sparse.
  local order={'single','aoe','cleave','burst'}
  for _,id in ipairs(order) do
   for _,scenario in ipairs(profile and profile.scenarios or {}) do
    if scenario.id==id then
     for _,step in ipairs(scenario.steps or {}) do
      add(step.spell,step,pullPhase[step.spell] or (id~='burst' and id or nil),true)
     end
    end
   end
  end
 end
 if category=='rotation' and priority then
  local instructions={}
  local allowedTankTalents={}
  for _,talent in ipairs(build and build.talents or {}) do if (talent.rank or 0)>0 then allowedTankTalents[talent.name]=true end end
  for _,id in ipairs(phases) do
   for _,scenario in ipairs(profile and profile.scenarios or {}) do
    if scenario.id==id then
     for _,step in ipairs(scenario.steps or {}) do
      local ability=key(step.spell)
      if step.spell and not instructions[ability] then instructions[ability]={step=step,phase=id} end
     end
    end
   end
  end
  if note and class=='WARRIOR' and allowedTankTalents.Bloodthirst then
   add('Bloodthirst',{when=pullTiming.Bloodthirst,action='Press Bloodthirst.'},nil,true)
  end
  for _,spell in ipairs(priority) do
   local instruction=instructions[key(spell)]
   local skip=note and spell=='Holy Shield' and not allowedTankTalents['Holy Shield']
   if not skip then
    if pullTiming[spell] then add(spell,{when=pullTiming[spell],action='Press '..spell..'.'},pullPhase[spell],true)
    elseif instruction then add(spell,instruction.step,pullPhase[spell] or instruction.phase,true) end
   end
  end
  if #items>0 then return items,note or (reviewed and 'Forever guide priorities') end
 end
 for _,id in ipairs(phases) do
  for _,scenario in ipairs(profile and profile.scenarios or {}) do
   if scenario.id==id then
    for _,step in ipairs(scenario.steps or {}) do
     add(step.spell,step,id,catalog and category=='utility' and (id=='interrupt' or id=='utility' or id=='heal'))
    end
   end
  end
 end
 if category=='utility' then
  local rotationNames={}
  for _,spell in ipairs(priority or {}) do rotationNames[key(spell)]=true end
  for _,lesson in ipairs(FC.AbilityLessons and FC.AbilityLessons[class] or {}) do
   if not rotationNames[key(lesson.name)] and not (lesson.when or ''):find('learned, ready, affordable',1,true) then add(lesson.name,lesson) end
  end
  for _,lesson in ipairs(supportTiming[class] or {}) do
   if (lesson[1]~='Taunt' or rankRole=='tank') and not (lesson[1]=='Mend Pet' and talents['Lone Wolf']) then
    add(lesson[1],{when=lesson[2],action='Use '..lesson[1]..'.'},nil,true)
   end
  end
  for index=#items,1,-1 do if rotationNames[key(items[index].item.name)] then table.remove(items,index) end end
 end
 return items,note or (reviewed and 'Forever guide priorities')
end

local rotationScenarios={single=true,cleave=true,aoe=true,burst=true}
local function canonicalSpellName(name)
 return name=='Judgment' and 'Judgement' or name=='Swipe (Bear)' and 'Swipe' or name
end
function FC:GetLearnReferencePages(class,build,category)
 local catalog=self.ForeverSpellCatalog and self.ForeverSpellCatalog.classes[class]
 local uses=self.HarmfulSpellUses and self.HarmfulSpellUses[class]
 if not catalog or not uses or not build then return self:GetLearnSpellbookPages(class,build,category) end
 local source=self.GuideSources:ForBuild(class,build)
 local tree=source and source.tree
 local talents={}
 for _,talent in ipairs(build.talents or {}) do
  if talent.rank>0 then talents[talent.name]=true end
 end
 local restrictions={
  cat=tree==2 and build.role~='tank',
  bear=tree==2 and build.role=='tank',
  caster=tree~=2 or (build.title or ''):lower():find('elehance',1,true)~=nil,
 }
 local pages,added,harmfulNames={},{},{}
 local rotation,situational={},{}
 local model=self.SpecScenarios and self.SpecScenarios:ForPreview(class,build)
 for _,scenario in ipairs(model and model.scenarios or {}) do
  local steps=rotationScenarios[scenario.id] and rotation or situational
  for _,step in ipairs(scenario.steps or {}) do
   if step.spell then
    local name=canonicalSpellName(step.spell)
    if not steps[name] then steps[name]=step end
   end
  end
 end
 -- Opener, execute and setup steps are part of the rotation too.
 local chapters={}
 for _,scenario in ipairs(model and model.rotationChapters or {}) do
  for _,step in ipairs(scenario.steps or {}) do
   if step.spell then
    local name=canonicalSpellName(step.spell)
    if not chapters[name] then chapters[name]=step end
   end
  end
 end
 for _,use in ipairs(uses) do
  if not use[3] or restrictions[use[3]] then
   for name in use[1]:gmatch('[^|]+') do
    local spell=catalog.spells[name]
    if spell and (not catalog.talents[name] or talents[name]) then
     harmfulNames[name]=true
     local main=rotation[name] or chapters[name]
     if (category=='rotation')==(main~=nil) then
      local step=main or situational[name] or {when=use[2],why='This spell is outside the standard rotation for this build.'}
      pages[#pages+1]={item={name=name},step=step,phase=pullPhase[name],
       situation=not main and 'Situational' or nil}
      added[name]=true
     end
    end
   end
  end
 end
 if category=='utility' then
  -- A healer's own heals belong here even when they are also in the rotation.
  if build.role=='healer' then
   for _,scenario in ipairs(model and model.scenarios or {}) do
    for _,step in ipairs(scenario.id=='heal' and scenario.steps or {}) do
     local name=step.spell and canonicalSpellName(step.spell)
     if name and catalog.spells[name] and not added[name] then
      pages[#pages+1]={item={name=name},step=step}
      added[name]=true
     end
    end
   end
  end
  for name,step in pairs(situational) do
   if not added[name] and not rotation[name] and not (chapters[name] and harmfulNames[name]) then
    pages[#pages+1]={item={name=name},step=step}
    added[name]=true
   end
  end
  for _,kind in ipairs({'utility','rotation'}) do
   for _,page in ipairs(self:GetLearnSpellbookPages(class,build,kind)) do
    local name=page.item.name
    local canonical=canonicalSpellName(name)
    if not added[canonical] and not ((rotation[canonical] or chapters[canonical]) and harmfulNames[canonical]) then
     pages[#pages+1]=page
     added[canonical]=true
    end
   end
  end
 end
 -- Pages follow the guide: a healer's heals first, then each chapter in turn, then the rest by name.
 local byID={}
 for _,list in ipairs({model and model.scenarios or {},model and model.rotationChapters or {}}) do
  for _,scenario in ipairs(list) do byID[scenario.id]=scenario end
 end
 local order={'single','cleave','aoe','burst','opener','execute','setup'}
 if category=='utility' and build.role=='healer' then table.insert(order,1,'heal') end
 local position,count={},0
 for _,id in ipairs(order) do
  for _,step in ipairs(byID[id] and byID[id].steps or {}) do
   local name=step.spell and canonicalSpellName(step.spell)
   if name and not position[name] then count=count+1;position[name]=count end
  end
 end
 local function place(page)
  local best=math.huge
  for _,choice in ipairs(page.choices or {page}) do best=math.min(best,position[canonicalSpellName(choice.item.name)] or best) end
  return best
 end
 table.sort(pages,function(left,right)
  local a,b=place(left),place(right)
  if a~=b then return a<b end
  return (left.title or left.item.name)<(right.title or right.item.name)
 end)
 return pages
end

local scenarioStyle={
 single={'Ability_Rogue_Eviscerate',r=1,g=.85,b=.62},
 cleave={'Ability_Warrior_Cleave',r=1,g=.79,b=.54},
 aoe={'Spell_Fire_Fireball',r=1,g=.74,b=.54},
 pvp={'Ability_DualWield',r=1,g=.70,b=.66},
 kite={'Ability_Rogue_Feint',r=.77,g=.90,b=.63},
 heal={'Spell_Holy_FlashHeal',r=.73,g=.95,b=.74},
 interrupt={'Spell_Frost_IceShock',r=.70,g=.88,b=1},
 burst={'Spell_Nature_BloodLust',r=1,g=.77,b=.67},
 movement={'Ability_Rogue_Sprint',r=.80,g=.92,b=.66},
 utility={'Spell_Holy_DispelMagic',r=.79,g=.83,b=1},
 resources={'INV_Potion_76',r=.75,g=.88,b=1},
 setup={'Spell_Holy_DevotionAura',r=.95,g=.90,b=.70},
}
function FC:GetScenarioBookPages(scenario,class)
 local pages={}
 if not scenario then return pages end
 local catalog=FC.ForeverSpellCatalog and FC.ForeverSpellCatalog.classes[class]
 -- One page per step, in order: the list is a priority, so repeats and tips stay.
 for _,step in ipairs(scenario.steps or {}) do
  local name=canonicalSpellName(step.spell)
  local spell=name and catalog and catalog.spells[name]
  local info=name and not spell and C_Spell and C_Spell.GetSpellInfo and C_Spell.GetSpellInfo(name)
  local spellIDs={}
  for _,id in ipairs(spell and spell.ids or info and {info.spellID} or {}) do spellIDs[id]=true end
  pages[#pages+1]={item={name=step.spell or 'Tip',spellIDs=spellIDs,icon=info and info.iconID
    or 'Interface\\Icons\\'..(spell and spell.icon or step.icon or 'INV_Misc_Book_09')},number=#pages+1,step=step,
   heading=not step.spell and 'What to do' or nil,
   situation=(scenario.mode or 'Priority')..(step.kind and ' / '..step.kind or '')}
 end
 return pages
end

local function scenarioAction(step)
 if FC.Localization and step.actionKey then
  return FC.Localization:Message(step.actionKey,{spell=step.spell})
 end
 return step.action
end

local function buildLessonBook(owner,parent,mode)
 local theme=FC.ClassicTheme
 local isScenario=mode=='Scenarios'
 local ink={.21,.105,.05}
 local book=CreateFrame('Frame',nil,parent)
 book:SetPoint('TOPLEFT',72,theme.METRICS.documentTop)
 book:SetPoint('BOTTOMRIGHT',-72,28)
 theme:DressLessonBook(book)
 local rule=book:CreateTexture(nil,'ARTWORK')
 rule:SetColorTexture(.41,.235,.105,.70);rule:SetPoint('TOPLEFT',47,-87);rule:SetPoint('TOPRIGHT',-39,-87);rule:SetHeight(2)
 local function label(size,width)
  local fs=book:CreateFontString(nil,'OVERLAY','GameFontNormal')
  fs:SetFont('Fonts\\FRIZQT__.TTF',size,'');fs:SetShadowColor(0,0,0,0)
  fs:SetWidth(width);fs:SetTextColor(ink[1],ink[2],ink[3]);fs:SetJustifyH('LEFT');fs:SetWordWrap(true)
  return fs
 end
 local chapter=label(13,500);chapter:SetPoint('TOPLEFT',47,-29)
 local function outlined(size,width)
  local fs=label(size,width)
  fs:SetFont('Fonts\\FRIZQT__.TTF',size,'OUTLINE');fs:SetTextColor(unpack(theme:Palette({1,.85,.56},{.83,.92,1})))
  return fs
 end
 local situation=outlined(18,222)
 situation:SetJustifyH('RIGHT');situation:SetPoint('TOPRIGHT',-39,-24)
 local icon=book:CreateTexture(nil,'ARTWORK')
 icon:SetSize(30,30);icon:SetPoint('TOPLEFT',47,-48);icon:SetTexCoord(.06,.94,.06,.94)
 local iconBorder=book:CreateTexture(nil,'BORDER')
 iconBorder:SetPoint('TOPLEFT',icon,'TOPLEFT',-2,2)
 iconBorder:SetPoint('BOTTOMRIGHT',icon,'BOTTOMRIGHT',2,-2)
 iconBorder:SetColorTexture(.49,.29,.12,1)
 local name=label(23,490);name:SetPoint('LEFT',icon,'RIGHT',10,0);name:SetMaxLines(1)
 local whenTitle=label(15,520);whenTitle:SetPoint('TOPLEFT',47,-104);whenTitle:SetText('When to use it')
 local when=label(14,520);when:SetPoint('TOPLEFT',whenTitle,'BOTTOMLEFT',0,-7);when:SetMaxLines(4)
 local actionTitle=label(15,520);actionTitle:SetPoint('TOPLEFT',when,'BOTTOMLEFT',0,-17);actionTitle:SetText('What to press')
 local action=label(14,520);action:SetPoint('TOPLEFT',actionTitle,'BOTTOMLEFT',0,-7);action:SetMaxLines(isScenario and 5 or 4)
 local actionRule=book:CreateTexture(nil,'ARTWORK')
 actionRule:SetPoint('BOTTOMLEFT',actionTitle,'TOPLEFT',0,7)
 actionRule:SetSize(520,1);actionRule:SetColorTexture(.47,.28,.13,.34)
 local effect=label(13,520);effect:SetPoint('TOPLEFT',action,'BOTTOMLEFT',0,-14);effect:SetMaxLines(isScenario and 8 or 4)
 if FC.Localization then
  for _,widget in ipairs({whenTitle,when,actionTitle,action,effect}) do
   FC.Localization:SetAuditContext(widget,mode..' / spell page')
  end
 end
 local alternatives={}
 for i=1,2 do
  local spellIcon=book:CreateTexture(nil,'ARTWORK')
  spellIcon:SetSize(25,25);spellIcon:SetTexCoord(.06,.94,.06,.94)
  spellIcon:SetPoint('TOPLEFT',47,-104-(i-1)*93)
  local title=outlined(19,485);title:SetPoint('LEFT',spellIcon,'RIGHT',10,0)
  local body=label(14,485);body:SetPoint('TOPLEFT',title,'BOTTOMLEFT',0,-8);body:SetMaxLines(4)
  alternatives[i]={icon=spellIcon,title=title,body=body}
 end
 local counter=label(12,112);counter:SetJustifyH('CENTER');counter:SetPoint('BOTTOM',book,'BOTTOM',0,22)
 local sourceLink=CreateFrame('EditBox',nil,book,'InputBoxTemplate')
 sourceLink:SetPoint('TOPLEFT',51,-166);sourceLink:SetSize(510,24);sourceLink:SetAutoFocus(false)
 sourceLink:SetScript('OnEscapePressed',function(self)self:ClearFocus()end)
 sourceLink:SetScript('OnEditFocusGained',function(self)self:HighlightText()end)
 sourceLink:Hide()
 local category,pages,index='rotation',{},1
 local sourcesOpen=false
 local activeClass,healing,sourceNote,scenarioPicker,scenarioNotice
 local destination=parent.journeyDestination
 local selectedScenario=destination and destination.scenario
 if selectedScenario=='preparation' then selectedScenario='single' end
 local turning=false
 -- Scenarios open on the whole rotation as one numbered list; a row opens that step.
 local listOpen,listPage,listCount,chosenScenario=isScenario,1,1,nil
 local list,back
 local function position()
  if list and list:IsShown() then return listPage,listCount end
  return index,#pages
 end
 local function edgeButton(direction)
  local button=CreateFrame('Button',nil,book)
  button.pageTurnDirection=direction
  local side=direction<0 and 'LEFT' or 'RIGHT'
  button:SetPoint('TOP'..side,0,-3);button:SetPoint('BOTTOM'..side,0,3);button:SetWidth(34)
  local arrow=CreateFrame('Frame',nil,button)
  arrow:SetSize(18,30);arrow:SetPoint('CENTER')
  for _,y in ipairs({-11,11}) do
   local stroke=arrow:CreateLine(nil,'ARTWORK')
   stroke:SetStartPoint('CENTER',arrow,-direction*5,y)
   stroke:SetEndPoint('CENTER',arrow,direction*6,0)
   stroke:SetThickness(4);stroke:SetColorTexture(1,.78,.20,1)
  end
  button.arrow=arrow
  arrow:SetAlpha(.85)
  button:SetScript('OnEnter',function(self)self.arrow:SetAlpha(1)end)
  button:SetScript('OnLeave',function(self)self.arrow:SetAlpha(.85)end)
  return button
 end
 local previous,nextPage=edgeButton(-1),edgeButton(1)
 local leafColor={.88,.66,.39}
 local shutter=CreateFrame('Frame',nil,book)
 shutter:SetAllPoints(book)
 shutter:SetFrameLevel(book:GetFrameLevel()+5)
 shutter:Hide()
 local shadow=shutter:CreateTexture(nil,'ARTWORK')
 shadow:SetColorTexture(.14,.085,.05,.3)
 local strips={}
 for i=1,14 do
  strips[i]=shutter:CreateTexture(nil,'OVERLAY')
 end
 local labels={rotation='Harmful spells',utility='Helpful & utility'}
 local timings={aoe='AoE',cleave='Two Targets',single='Single Target',mana='Mana Recovery',healing='Group Healing',
  protection='Physical Protection',melee='Melee Support',dot='Damage Over Time',instant='Instant Damage'}
 local spellTooltip=CreateFrame('Frame',nil,book)
 spellTooltip:SetAllPoints(icon)
 spellTooltip:EnableMouse(true)
 spellTooltip:Hide()
 spellTooltip:SetScript('OnEnter',function(self)
  if not GameTooltip or not GameTooltip.SetSpellByID then return end
  GameTooltip:SetOwner(self,'ANCHOR_RIGHT')
  GameTooltip:SetSpellByID(self.spellID)
  GameTooltip:Show()
 end)
 spellTooltip:SetScript('OnLeave',function(self)
  if GameTooltip and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
 end)
 local function setSpellIcon(texture,item,catalog)
  local spellName=canonicalSpellName(item.name)
  local spell=catalog and catalog.spells[spellName]
  local function spellTexture(id)
   return C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(id)
    or GetSpellTexture and GetSpellTexture(id)
  end
  local image,textureID
  for _,id in ipairs(spell and spell.ids or {}) do
   image=spellTexture(id)
   if image then textureID=id;break end
  end
  if not image then
   for id in pairs(item.spellIDs or {}) do
    id=tonumber(id)
    if id then image=spellTexture(id) end
    if image then textureID=id;break end
   end
  end
  texture:SetTexture(image or item.icon or 'Interface\\Icons\\INV_Misc_Book_09')
  return spell,textureID
 end
 local draw
 if isScenario then
  list=CreateFrame('Frame',nil,book);list:SetAllPoints(book);list:Hide()
  local function text(owner,size,width)
   local fs=owner:CreateFontString(nil,'OVERLAY','GameFontNormal')
   fs:SetFont('Fonts\\FRIZQT__.TTF',size,'');fs:SetShadowColor(0,0,0,0)
   fs:SetWidth(width);fs:SetTextColor(ink[1],ink[2],ink[3]);fs:SetJustifyH('LEFT');fs:SetWordWrap(true)
   return fs
  end
  local function rule(owner,alpha,height)
   local texture=owner:CreateTexture(nil,'ARTWORK')
   texture:SetColorTexture(.41,.235,.105,alpha);texture:SetSize(574,height)
   return texture
  end
  list.intro=text(list,13,574);list.intro:SetPoint('TOPLEFT',47,-18)
  rule(list,.7,2):SetPoint('TOPLEFT',47,-40)
  list.endRule=rule(list,.7,1)
  list.avoid=text(list,12,574)
  list.rows={}
  for i=1,12 do
   local row=CreateFrame('Button',nil,list)
   row:SetSize(583,31)
   local glow=row:CreateTexture(nil,'HIGHLIGHT');glow:SetAllPoints(row);glow:SetColorTexture(1,.94,.78,.38)
   row.number=text(row,15,22);row.number:SetPoint('LEFT',2,0);row.number:SetJustifyH('CENTER');row.number:SetTextColor(.49,.23,.07)
   local frame=row:CreateTexture(nil,'BORDER');frame:SetColorTexture(.49,.29,.12,1);frame:SetSize(24,24);frame:SetPoint('LEFT',28,0)
   row.icon=row:CreateTexture(nil,'ARTWORK');row.icon:SetSize(22,22);row.icon:SetPoint('LEFT',29,0);row.icon:SetTexCoord(.06,.94,.06,.94)
   row.name=text(row,15,150);row.name:SetPoint('LEFT',61,0)
   row.when=text(row,13,362);row.when:SetPoint('LEFT',217,0)
   row.line=rule(row,.28,1);row.line:SetPoint('BOTTOMLEFT',4,0)
   row:SetScript('OnClick',function(self)listOpen=false;index=self.step;draw()end)
   list.rows[i]=row
  end
  back=theme:NewButton(book,'Back to the list',126)
  back:SetPoint('BOTTOMLEFT',47,14);back:Hide()
  back:SetScript('OnClick',function()listOpen=true;draw()end)
 end
 local function drawList()
  local locale=FC.Localization
  local sources=FC.LearnSourceMessages or {}
  local function line(message)return locale and locale:Text(sources[message] or message) or message end
  for _,widget in ipairs({icon,iconBorder,whenTitle,when,actionTitle,action,effect,actionRule,sourceLink}) do widget:Hide() end
  for _,row in ipairs(alternatives) do row.icon:Hide();row.title:Hide();row.body:Hide() end
  local scenario=chosenScenario or {}
  local first={single=true,cleave=true,aoe=true,execute=true}
  list.intro:SetText(scenario.mode=='Sequence' and 'Do these in order.'
   or first[scenario.id] and 'Use the first one that fits, then start again from the top.' or 'Pick the one that fits.')
  local avoid=scenario.avoid~=nil and scenario.avoid~=''
  list.avoid:SetText(avoid and '|cff8a1c0c'..line('Watch out:')..'|r '..line(scenario.avoid) or '')
  local catalog=FC.ForeverSpellCatalog and FC.ForeverSpellCatalog.classes[activeClass]
  -- Measure each step first: the text decides how tall its row must be.
  local heights,need,probe={},0,list.rows[1]
  local function fill(row,entry)
   local step=entry.step
   row.number:SetText(tostring(entry.number))
   local _,spellID=setSpellIcon(row.icon,entry.item,catalog)
   local tip=step.spell==nil
   row.name:SetFont('Fonts\\FRIZQT__.TTF',tip and 13 or 15,'');row.name:SetWidth(tip and 518 or 150)
   if tip then row.name:SetText(line(scenarioAction(step) or step.when or ''))
   elseif spellID and locale and locale.GameName then row.name:SetText(locale:GameName('spell',spellID,entry.item.name))
   else row.name:SetText(entry.item.name) end
   row.when:SetShown(not tip)
   row.when:SetText(not tip and (step.whenKey or sources[step.when] or step.when) or '')
   for size=13,11,-1 do
    row.when:SetFont('Fonts\\FRIZQT__.TTF',size,'')
    if tip or row.when:GetStringHeight()<=size*2+4 then break end
   end
   return math.max(row.name:GetStringHeight(),tip and 0 or row.when:GetStringHeight())
  end
  for i,entry in ipairs(pages) do
   heights[i]=fill(probe,entry);need=need+math.max(26,heights[i]+6)
  end
  local height=book:GetHeight()
  if not height or height<100 then height=343 end
  local below=avoid and list.avoid:GetStringHeight()+12 or 0
  local free=height-47-below-14
  local starts,used={1},0
  if need>free or #pages>#list.rows then
   for i=1,#pages do
    local tall=math.max(31,heights[i]+10)
    if used>0 and (used+tall>free-24 or i-starts[#starts]>=#list.rows) then starts[#starts+1]=i;used=0 end
    used=used+tall
   end
  end
  listCount=#starts;listPage=math.max(1,math.min(listPage,listCount))
  local from=starts[listPage]
  local to=(starts[listPage+1] or #pages+1)-1
  local spare=listCount==1 and math.max(0,(free-need)/#pages) or 4
  local top=47
  for i,row in ipairs(list.rows) do
   local entry=i<=to-from+1 and pages[from+i-1]
   if entry then
    local textHeight=fill(row,entry)
    local tall=math.min(math.max(31,textHeight+10),math.max(26,textHeight+6)+spare)
    row.step=from+i-1
    row:ClearAllPoints();row:SetPoint('TOPLEFT',43,-top);row:SetHeight(tall)
    row.line:SetShown(i<=to-from)
    row:Show()
    top=top+tall
   else row:Hide() end
  end
  list.endRule:ClearAllPoints();list.endRule:SetPoint('TOPLEFT',47,-top-3);list.endRule:SetShown(avoid)
  list.avoid:ClearAllPoints();list.avoid:SetPoint('TOPLEFT',47,-top-9);list.avoid:SetShown(avoid)
  counter:SetShown(listCount>1)
  if FC.Localization and counter.SetMessage then
   counter:SetMessage('Page {current} / {total}',{current=listPage,total=listCount})
  else counter:SetText('Page '..listPage..' / '..listCount) end
  previous:SetShown(listPage>1);nextPage:SetShown(listPage<listCount)
 end
 draw=function()
  local audit=not isScenario and FC.Localization
  if audit then audit:BeginBodyAudit('Learn') end
  if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(spellTooltip) then GameTooltip:Hide() end
  spellTooltip:Hide()
  if list then
   local listing=listOpen and not sourcesOpen and #pages>0
   list:SetShown(listing);back:SetShown(not listing and not sourcesOpen and #pages>0)
   for _,widget in ipairs({chapter,situation,rule,name}) do widget:SetShown(not listing) end
   counter:Show()
   if listing then drawList();return end
  end
  local entry=pages[index]
  local rotationPage=entry and entry.rotationPage
  local page=rotationPage or entry
  local item=page and page.item
  local step=page and page.step
  local catalog=FC.ForeverSpellCatalog and FC.ForeverSpellCatalog.classes[activeClass]
  local paired=page~=nil and page.choices~=nil
  local prefix=entry and entry.number and (entry.number..'. ') or ''
  if isScenario then
   chapter:SetText(sourcesOpen and 'WoW: Forever references' or 'Scenarios'..(sourceNote and ' / '..sourceNote or ''))
  elseif sourcesOpen then chapter:SetText('learn.ui.references')
  else
   local subtitleKeys={
    ['Forever guide priorities']='learn.ui.guide_priorities',
    ['Forever hybrid priorities']='learn.ui.hybrid_priorities',
    ['MythicSim preview / no matched DPS sequence']='learn.ui.sim_preview',
   }
   local heading=FC.Text and FC:Text(labels[category]) or labels[category]
   local subtitle=sourceNote and (FC.Text and FC:Text(subtitleKeys[sourceNote] or sourceNote) or sourceNote)
   chapter:SetText(heading..(subtitle and ' / '..subtitle or ''))
  end
  local situationText=paired and 'Choose one' or page and (page.situation or timings[page.phase]) or ''
  situation:SetText(not isScenario and learnLabels[situationText] or situationText)
  if FC.Localization and counter.SetMessage then
   counter:SetMessage('Page {current} / {total}',{current=item and index or 0,total=#pages})
  else counter:SetText(item and ('Page '..index..' / '..#pages) or 'Page 0 / 0') end
  previous:SetShown(index>1);nextPage:SetShown(index<#pages)
  for _,widget in ipairs({icon,iconBorder,whenTitle,actionTitle,action,effect}) do widget:SetShown(item~=nil and not paired) end
  actionRule:SetShown(item~=nil and not paired and step~=nil and step.when~=nil and step.when~='' and not page.url)
  when:SetShown(not paired)
  if sourceLink then
   sourceLink:ClearFocus();sourceLink:SetShown(page and page.url~=nil or false)
   if page and page.url then sourceLink:SetText(page.url) end
  end
  for _,row in ipairs(alternatives) do row.icon:SetShown(paired);row.title:SetShown(paired);row.body:SetShown(paired) end
  name:ClearAllPoints()
  if paired then
   name:SetPoint('TOPLEFT',47,-49);name:SetText(prefix..page.title)
   for i,row in ipairs(alternatives) do
    local choice=page.choices[i]
    setSpellIcon(row.icon,choice.item,catalog)
    local timing=timings[choice.phase]
    if not isScenario and FC.Text then timing=FC:Text(learnLabels[timing] or timing) end
    row.title:SetText(timing..' / '..choice.item.name)
    if isScenario and FC.Localization then
     local locale=FC.Localization
     local whenKey=choice.step.whenKey or learnMessageKey(choice.step.when)
     local whyKey=choice.step.whyKey or learnMessageKey(choice.step.why)
     row.body:SetText((locale:Text(whenKey or choice.step.when) or '')..'\n'..
      (locale:Text(whyKey or choice.step.why) or ''))
    elseif not FC.Localization then
     row.body:SetText(choice.step.when..'\n'..(isScenario and choice.step.why or choice.step.action))
    else
     local locale=FC.Localization
     local conditionKey=choice.step.whenKey or learnMessageKey(choice.step.when)
     local condition=locale:Text(conditionKey or choice.step.when)
     local instruction=scenarioAction(choice.step) or ''
     row.body:SetText(condition..'\n'..instruction)
     audit:TraceBody('Learn','choice.step.when',choice.step.when,conditionKey,row.body,condition)
     audit:TraceBody('Learn','choice.step.action',choice.step.action,choice.step.actionKey,row.body,instruction)
    end
   end
   return
  end
  name:SetPoint('LEFT',icon,'RIGHT',10,0)
  name:SetText(item and (prefix..item.name) or (isScenario and 'No lesson available' or 'learn.ui.no_lesson'))
  if not item then
   when:SetText(isScenario and (scenarioNotice or 'Choose a specialization to see its rotations.') or category=='rotation' and
    'learn.ui.no_rotation' or 'learn.ui.choose_utility')
   return
  end
  local spell,spellID=setSpellIcon(icon,item,catalog)
  if spellID and FC.Localization and FC.Localization.GameName then
   name:SetText(prefix..FC.Localization:GameName('spell',spellID,item.name))
  end
  if spellID then
   spellTooltip.spellID=descriptionSpellID(spell,spell and spell.description) or spellID
   spellTooltip:Show()
  end
  local liveSpells=not isScenario and not page.url and FC.LiveSpellGuidance and FC.LiveSpellGuidance[activeClass]
  local live=liveSpells and liveSpells[item.name]
  local sources=FC.LearnSourceMessages or {}
  local reasonData=live and (live.whyKey or live.why) and live or step
  local reasonKey=reasonData and (reasonData.whyKey or sources[reasonData.why])
  local reason=reasonData and (reasonKey or reasonData.why)
  local function line(message)return FC.Localization and FC.Localization:Text(message) or message end
  local function talentRequirement(talent)
   local locale=FC.Localization
   return locale and locale:Message('scenario.talent_required',{talent=talent}) or 'Talent required: '..talent
  end
  local explanation=reason
  if isScenario and reason and reason~='' then
   local heading=FC.Localization and line('scenario.why_here') or 'Why here'
   explanation=heading..'\n'..line(reason)
  end
  if isScenario and step and step.talent then
   explanation=(explanation and explanation..'\n\n' or '')..talentRequirement(step.talent)
  end
  if page.url or isScenario and not rotationPage then
   whenTitle:SetShown(not page.url)
   when:SetText(live and live.when or step.whenKey or sources[step.when] or step.when or '')
   actionTitle:SetText(page.heading or 'What to press')
   local hasAction=step.action~=nil or step.actionKey~=nil
   actionTitle:SetShown(hasAction);action:SetShown(hasAction)
   action:SetText(scenarioAction(step) or '')
   effect:SetText(explanation or '')
   -- A long reason (German) gets a smaller font, so it ends above the Back button.
   if back then
    for size=13,11,-1 do
     effect:SetFont('Fonts\\FRIZQT__.TTF',size,'')
     local low,top=effect:GetBottom(),back:GetTop()
     if not (low and top) or low>=top then break end
    end
   end
   return
  end
  local override=not isScenario and (live and live.effect or step and step.learnEffect)
  local spellEffect=not isScenario and (override or spell and spell.description)
  local renderedEffect,effectKey,usedNative
  if not isScenario then renderedEffect,effectKey,usedNative=FC:ResolveLearnEffect(spellEffect,spell,not override,spellID) end
  actionTitle:SetText(renderedEffect and 'What it does' or 'What to press')
  local conditionData=live and (live.whenKey or live.when) and live or step
  local conditionKey=conditionData and (conditionData.whenKey or sources[conditionData.when])
  local condition=conditionData and (conditionKey or conditionData.when)
  whenTitle:SetShown(condition~=nil and condition~='')
  when:SetText(condition or '')
  local instruction=renderedEffect or step and (step.action or step.how)
  if not instruction and action.SetMessage then
   action:SetMessage(healing and 'learn.action.heal' or 'learn.action.attack',{spell=item.name})
  else
   action:SetText(instruction or 'Press '..item.name..(healing and ' when it can help the injured target or group.' or ' on your attackable target.'))
  end
  effect:SetText(explanation or isScenario and spell and spell.description or '')
  if audit then
   if conditionData then
    audit:TraceBody('Learn',conditionData==live and 'Data/ForeverSpellGuidance.lua: LiveSpellGuidance.when' or 'resolved ability lesson: step.when',
     conditionData.when,conditionKey,when)
   end
   if reasonData then
    audit:TraceBody('Learn',reasonData==live and 'Data/ForeverSpellGuidance.lua: LiveSpellGuidance.why' or 'resolved ability lesson: step.why',
     reasonData.why,reasonKey,effect)
   end
   if renderedEffect then
    local source=live and live.effect and 'Data/ForeverSpellGuidance.lua: LiveSpellGuidance.effect'
     or step and step.learnEffect and 'resolved ability lesson: step.learnEffect'
     or usedNative and 'Blizzard API: spell description' or 'Data/ForeverSpellCatalog.lua: spell.description'
    audit:TraceBody('Learn',source,spellEffect,effectKey,action,usedNative and renderedEffect or nil)
   elseif instruction then
    audit:TraceBody('Learn','resolved ability lesson: step.action or step.how',instruction,nil,action)
   else
    local key=healing and 'learn.action.heal' or 'learn.action.attack'
    audit:TraceBody('Learn','UI/EncounterLearning.lua: generated action',nil,key,action,audit:Message(key,{spell=item.name}))
   end
  end
 end
 local function cancelTurn()
  turning=false
  book:SetScript('OnUpdate',nil);shutter:Hide()
  previous.arrow:Show();nextPage.arrow:Show()
 end
 local function turn(target)
  local current,count=position()
  if turning or target<1 or target>count or target==current then return end
  local listing=list and list:IsShown()
  local function apply() if listing then listPage=target else index=target end;draw() end
  if ForeverCoachingDB and ForeverCoachingDB.instantPages then apply();return end
  turning=true
  previous.arrow:Hide();nextPage.arrow:Hide()
  local elapsed,changed=0,false
  local forward=target>current
  local function animate(progress)
   -- The visible back of the sheet spreads from the near edge, then rolls
   -- off the opposite edge. Taper and shade its curved leading edge.
   local width=math.max(1,book:GetWidth()-6)
   local half=progress<.5 and progress*2 or (1-progress)*2
   local covered=math.max(1,width*math.sin(half*math.pi/2))
   local leadingLeft=forward==(progress<.5)
   local start=leadingLeft and width-covered or 0
   local lift=math.sin(math.pi*half)*14
   local tip=start+(leadingLeft and 0 or covered)
   shadow:ClearAllPoints()
   shadow:SetPoint('TOPLEFT',shutter,'TOPLEFT',3+math.max(0,tip-8),-5)
   shadow:SetPoint('BOTTOMRIGHT',shutter,'BOTTOMLEFT',3+math.min(width,tip+8),5)
   for i,strip in ipairs(strips) do
    local u=(i-1)/#strips
    local v=i/#strips
    local curl=leadingLeft and 1-u or v
    local bend=lift*curl*curl
    local shade=.88+.13*math.sin(curl*math.pi)-.14*curl^5
    strip:ClearAllPoints()
    strip:SetPoint('TOPLEFT',shutter,'TOPLEFT',3+start+covered*u,-3-bend)
    strip:SetPoint('BOTTOMRIGHT',shutter,'BOTTOMLEFT',3+start+covered*v,3+bend*.4)
    strip:SetColorTexture(leafColor[1]*shade,leafColor[2]*shade,leafColor[3]*shade,1)
   end
  end
  animate(0);shutter:Show()
  book:SetScript('OnUpdate',function(_,delta)
   elapsed=elapsed+delta
   local fraction=math.min(1,elapsed/.52)
   animate(fraction)
   if fraction>=.5 and not changed then changed=true;apply() end
   if fraction>=1 then cancelTurn() end
  end)
 end
 book:HookScript('OnHide',cancelTurn)
 previous:SetScript('OnClick',function()turn((position())-1)end)
 nextPage:SetScript('OnClick',function()turn((position())+1)end)
 local sourceButton=theme:NewButton(parent,isScenario and 'Sources' or 'learn.ui.sources',76)
 local currentButton
 local useCurrent=false
 local function refresh(reset)
  cancelTurn()
  local class,build,live=FC.GuideBrowser:GetContext()
  local provider=FC.SpecScenarios
  local model
  if isScenario and provider then
   if useCurrent and live and live.class then
    model=provider:ForCurrent(live)
    class=live.class
    build=model.treeIndex and {role=model.role,treeIndex=model.treeIndex,talents=live.activeTalents} or nil
   else
    model=build and provider.ForPreview and provider:ForPreview(class,build) or live and provider:ForCurrent(live)
   end
  end
  activeClass=class
  healing=build and build.role=='healer'
  local selectedPages
  if isScenario then
   local options,selectedValue={},nil
   local function add(scenario,value)
    if not value then return end
    local entries=owner:GetScenarioBookPages(scenario,class)
    if #entries==0 then return end
    local style=scenarioStyle[scenario.id]
    options[#options+1]={value=value,label=scenario.title,icon=style and ('Interface\\Icons\\'..style[1]),color=style}
    if value==selectedScenario or not selectedValue then selectedPages=entries;selectedValue=value;chosenScenario=scenario end
   end
   for i,scenario in ipairs(model and model.scenarios or {}) do add(scenario,scenario.id or i) end
   for _,scenario in ipairs(model and model.rotationChapters or {}) do add(scenario,scenario.id) end
   selectedScenario=selectedValue
   scenarioNotice=model and model.notice
   scenarioPicker:SetOptions(options,selectedScenario,'Choose a scenario')
   sourceNote=model and model.spec
   if model and model.variant then sourceNote=(sourceNote or class)..' / Hybrid build preview' end
  end
  local sources=FC.GuideSources and FC.GuideSources.RotationForBuild and FC.GuideSources:RotationForBuild(class,build)
  if isScenario and FC.GuideSources and FC.GuideSources.ScenarioForBuild then
   sources=FC.GuideSources:ScenarioForBuild(class,build,selectedScenario)
  end
  sourceButton:SetShown(sources~=nil)
  theme:SetSelected(sourceButton,sourcesOpen)
  if sourcesOpen and sources then
   pages={}
   for _,source in ipairs(sources) do
    pages[#pages+1]={item={name=source.title},step={when=source.scope},url=source.url}
   end
  elseif isScenario then
   pages=selectedPages or {}
  else
   pages,sourceNote=FC:GetLearnReferencePages(class,build,category)
  end
  if reset then listOpen,listPage=isScenario,1 end
  index=reset and 1 or math.max(1,math.min(index,#pages))
  if destination and destination.latestSpell and not isScenario then
   destination=nil
   local history=ForeverCoachingDB and ForeverCoachingDB.journeyLearnedSpells
   local guid=UnitGUID and UnitGUID('player')
   local recent=history and guid and not (issecretvalue and issecretvalue(guid)) and history[guid]
   local classCatalog=FC.ForeverSpellCatalog and FC.ForeverSpellCatalog.classes[class]
   local pageBySpell={}
   local newestKnownLevel,newestKnownPage=-1,nil
   local function known(id)
    return (IsPlayerSpell and IsPlayerSpell(id)) or (IsSpellKnown and IsSpellKnown(id))
     or (C_SpellBook and C_SpellBook.IsSpellKnown and C_SpellBook.IsSpellKnown(id))
   end
   for pageIndex,entry in ipairs(pages) do
    local name=canonicalSpellName(entry.item.name)
    local spell=classCatalog and classCatalog.spells[name]
    for _,id in ipairs(spell and spell.ids or {}) do
     pageBySpell[id]=pageIndex
     if type(spell.level)=='number' and spell.level>newestKnownLevel and known(id)==true then
      newestKnownLevel,newestKnownPage=spell.level,pageIndex
     end
    end
    for id in pairs(entry.item.spellIDs or {}) do
     if tonumber(id) then pageBySpell[tonumber(id)]=pageIndex end
    end
   end
   index=newestKnownPage or index
   for _,id in ipairs(recent or {}) do
    if pageBySpell[id] then index=pageBySpell[id];break end
   end
  end
  draw()
  if isScenario and destination and destination.onScenarioOpened and selectedScenario==destination.scenario
   and not sourcesOpen and #pages>0 and parent:IsVisible() then
   local onOpened=destination.onScenarioOpened
   destination.onScenarioOpened=nil
   onOpened()
  end
 end
 local tabs
 local function healerBuild()
  local _,build=FC.GuideBrowser:GetContext()
  return build~=nil and build.role=='healer'
 end
 -- Healers start on the helpful spells.
 local function openChapter(healer)
  category=healer and 'utility' or 'rotation';tabs:Select(healer and 2 or 1)
 end
 local syncSelectors,toolbar=owner:BuildGuideSelectors(parent,function()
  if tabs then
   local healer=healerBuild()
   if healer~=(healing==true) then openChapter(healer) end
  end
  selectedScenario=nil
  useCurrent=false
  if currentButton then theme:SetSelected(currentButton,false) end
  refresh(true)
 end)
 if isScenario then
  local padding=theme.METRICS.pagePadding
  scenarioPicker=owner:GuidePicker(parent,padding,theme.METRICS.toolbarTop-32,250,
   function(value)sourcesOpen=false;selectedScenario=value;refresh(true)end,false,function()
    local width=parent:GetWidth()
    return (width and width>0 and width or theme.METRICS.width-2*theme.METRICS.gutter)-2*padding
   end)
  book:ClearAllPoints()
  book:SetPoint('TOPLEFT',scenarioPicker,'BOTTOMLEFT',72-padding,-6)
  book:SetPoint('BOTTOMRIGHT',parent,'BOTTOMRIGHT',-72,28)
  currentButton=theme:NewButton(parent,'Current character',136)
  currentButton:SetScript('OnClick',function()
   useCurrent=not useCurrent
   theme:SetSelected(currentButton,useCurrent)
   sourcesOpen=false
   refresh(true)
  end)
  toolbar:Add(currentButton,8)
 else
  tabs=theme:Segmented(parent,{labels.rotation,labels.utility},function(chapterIndex)
   sourcesOpen=false;category=chapterIndex==1 and 'rotation' or 'utility';refresh(true)
  end)
  toolbar:Add(tabs,10);openChapter(healerBuild())
 end
 sourceButton:SetScript('OnClick',function()sourcesOpen=not sourcesOpen;refresh(true)end)
 toolbar:Add(sourceButton,8)
 if not isScenario then
  local instant=theme:NewButton(book,'Instant pages',100)
  theme:SetSelected(instant,ForeverCoachingDB and ForeverCoachingDB.instantPages==true)
  instant:SetScript('OnClick',function()
   ForeverCoachingDB=ForeverCoachingDB or {}
   ForeverCoachingDB.instantPages=not ForeverCoachingDB.instantPages or nil
   theme:SetSelected(instant,ForeverCoachingDB.instantPages==true)
  end)
  instant:SetPoint('BOTTOMRIGHT',-42,16)
 end
 refresh(true)
 parent.refreshLanguage=function()refresh(false)end
 parent.reopen=function(to)
  destination=to
  selectedScenario=to and to.scenario
  if selectedScenario=='preparation' then selectedScenario='single' end
  sourcesOpen,useCurrent=false,false
  if currentButton then theme:SetSelected(currentButton,false) end
  syncSelectors()
  if tabs then openChapter(healerBuild()) end
  refresh(true)
 end
 local listener=CreateFrame('Frame',nil,parent)
 for _,event in ipairs({'PLAYER_LEVEL_UP','PLAYER_TALENT_UPDATE','TRAIT_CONFIG_UPDATED','ACTIVE_TALENT_GROUP_CHANGED','PLAYER_SPECIALIZATION_CHANGED','SPELLS_CHANGED'}) do pcall(listener.RegisterEvent,listener,event) end
 listener:SetScript('OnEvent',function()if parent:IsShown() then refresh(false) end end)
end

function FC:BuildEncounterLearningPage(parent,mode)
 local coach=self.EncounterCoach;if not coach then return end
 if mode=='Learn' or mode=='Scenarios' then return buildLessonBook(self,parent,mode) end
 local Theme=FC.ClassicTheme
 local document=Theme:Document(parent,Theme.METRICS.documentTop,'book')
 local guideLink=CreateFrame('EditBox',nil,document.content,'InputBoxTemplate');guideLink:SetSize(680,24);guideLink:SetAutoFocus(false)
 guideLink:SetScript('OnEditFocusGained',function(self)self:HighlightText()end);guideLink:SetScript('OnEscapePressed',function(self)self:ClearFocus()end)
 local previous,nextButton,counter,picker,draw
 draw=function()
  document:Reset()
  guideLink:Hide()
  local class,build=FC.GuideBrowser:GetContext()
  local items=build and build.talents or {}
  positions[mode]=math.max(1,math.min(positions[mode],math.max(1,#items)))
  local index=positions[mode];local item=items[index]
  local options={}
  for i,value in ipairs(items) do options[#options+1]={value=i,label=value.title or value.name} end
  picker:SetOptions(options,index,'Choose a lesson')
  counter:SetText((item and index or 0)..' / '..#items);previous:SetEnabled(index>1);nextButton:SetEnabled(index<#items)
  if not item then document:Line('No lessons available for this selection.')
  else
   local lesson=FC.TalentLessons and FC.TalentLessons:GetLesson(class,build,item)
   if lesson then
    local locale=FC.Localization
    local function section(label,body)
     return '|cffffcc66'..(locale and locale:Text(label) or label)..'|r\n'..
      (locale and locale:Text(learnMessageKey(body) or body) or body)
    end
    local title=locale and locale:Message('learn.talent.rank',{talent=item.name,rank=item.rank}) or item.name..' / rank '..item.rank
    local catalog=FC.ForeverSpellCatalog and FC.ForeverSpellCatalog.classes[class]
    local rankedTalent=catalog and catalog.talents[item.name]
    local verifiedRank=rankedTalent and rankedTalent.effects and rankedTalent.effects[tostring(lesson.rank)]==lesson.effect
    local effect=FC:ResolveLearnEffect(lesson.effect,catalog and catalog.spells[item.name],verifiedRank)
    document:Group(title,table.concat({
     section('What it does',effect or lesson.effect),
     section('Why it is used',lesson.why),
     section('Good for this build',lesson.buildBenefit or lesson.why),
    },'\n\n'))
   end
  end
  local reference=FC.GuideSources and FC.GuideSources:ForBuild(class,build)
  if reference then
   document:Line('Wowhead Forever guide',true);guideLink:SetText(reference.url);guideLink:Show();document:AddWidget(guideLink,32)
  end
  document:Finish()
 end
 local _,toolbar=self:BuildGuideSelectors(parent,function()positions[mode]=1;draw()end)
 -- One toolbar row: class, spec, then Previous / n of m / Next and the direct picker.
 local height=Theme.METRICS.buttonHeight
 -- Small step buttons around the counter; the tooltip names them for screen readers and translators.
 local function step(label,tip)
  local b=Theme:NewButton(parent,label,false);b:SetWidth(24)
  b:HookScript('OnEnter',function(self)if GameTooltip then GameTooltip:SetOwner(self,'ANCHOR_TOP');GameTooltip:SetText(FC.Text and FC:Text(tip) or tip);GameTooltip:Show()end end)
  b:HookScript('OnLeave',function()if GameTooltip then GameTooltip:Hide()end end)
  return b
 end
 previous=step('<','Previous')
 counter=parent:CreateFontString(nil,'OVERLAY','GameFontHighlightSmall');counter:SetSize(44,height);counter:SetJustifyH('CENTER');if counter.SetJustifyV then counter:SetJustifyV('MIDDLE') end
 nextButton=step('>','Next')
 picker=self:GuidePicker(parent,0,0,220,function(index)positions[mode]=index;draw()end)
 toolbar:Add(previous,12);toolbar:Add(counter,2);toolbar:Add(nextButton,2);toolbar:Add(picker,8);toolbar:SetFlexible(picker,110)
 previous:SetScript('OnClick',function()positions[mode]=math.max(1,positions[mode]-1);draw()end)
 nextButton:SetScript('OnClick',function()positions[mode]=positions[mode]+1;draw()end)
 draw()
 local listener=CreateFrame('Frame',nil,parent)
 for _,event in ipairs({'PLAYER_LEVEL_UP','PLAYER_TALENT_UPDATE','TRAIT_CONFIG_UPDATED','ACTIVE_TALENT_GROUP_CHANGED','PLAYER_SPECIALIZATION_CHANGED','SPELLS_CHANGED'}) do pcall(listener.RegisterEvent,listener,event) end
 listener:SetScript('OnEvent',function()if parent:IsShown() then draw()end end)
end
