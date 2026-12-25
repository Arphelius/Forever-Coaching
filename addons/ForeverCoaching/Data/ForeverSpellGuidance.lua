-- Launch toolkit with live December 1–4 hotfix guidance.
local FC=ForeverCoaching
local catalog=FC.ForeverSpellCatalog
if not catalog then return end
local A=FC.ScenarioActions
-- Overrides client descriptions that can lag live tuning.
FC.LiveSpellGuidance={
 HUNTER={
  ['Arcane Shot']={effect='An instant Arcane shot. The December 4 hotfix reduced damage by about 30% at every rank.', why='Use it when an instant ranged hit fits the pull. Factor in the shared Summon Hawk cooldown if talented.'},
  ['Summon Hawk']={effect='Summons a hawk to attack your target. Hawk damage was reduced by about 25%.', why='Use it when a target will stay attackable and you have room for a hawk. It shares a cooldown with Arcane Shot.'},
  ["Hunter's Mark"]={effect='Increases ranged attack power against the marked enemy. The highest rank grants 90, with smaller bonuses at lower ranks.'},
  ['Trueshot Aura']={effect='Increases ranged attack power for the party. The highest rank grants 90, with smaller bonuses at lower ranks.'},
  ['Lone Wolf']={effect='Increases your damage by 15% while you have no active pet.'},
  ['Volley']={effect='Channels ranged area damage over the targeted pack. Volley has a 30-second cooldown.', when='At level 40 or higher, use it when the cooldown is ready and a stacked pack will stay in the area long enough to channel.', why='Save Volley for a large pack. Use Multi-Shot for smaller groups or between channels when it is safe to hit extra targets.'},
  ['Strider Kick']={effect='A melee strike that briefly increases movement speed and shares a cooldown with Aimed Shot and Multi-Shot.', when='Use it in safe melee range when its shared cooldown is ready and you can spare Aimed Shot or Multi-Shot.', why='Choose one attack for this cooldown. Save Multi-Shot for cleave or Aimed Shot when you need the ranged hit.'},
  ['Aimed Shot']={why='Aimed Shot shares its cooldown with Strider Kick. Keep it available for the priority target if you plan to attack from range.'},
  ['Multi-Shot']={why='Use it for cleave when the extra targets are safe to hit. It shares a cooldown with Strider Kick.'},
 },
 MAGE={
  Blizzard={why='Channel on a stacked pack. Fingers of Frost rolls once per wave of Blizzard, regardless of how many targets that wave hits.'},
  ['Frostfire Bolt']={why='Use it where your build calls for Frostfire damage. Arcane Blast stacks no longer grant Frostfire Bolt double benefit.'},
  Pyroblast={why='Use Heating Up to shorten the cast. A second Pyroblast no longer inherits stacks from the first.'},
  ['Frigid Power']={effect='Applies a Magic effect that enemies can dispel in PvP.'},
 },
 PRIEST={
  ['Mana Burn']={why='Use it when draining enemy Mana matters and you can finish the cast. Shadow Focus now improves its chance to land.'},
 },
 SHAMAN={
  ['Windfury Totem']={why='Use it when your group benefits from Windfury. The December 1 hotfix restored the attack power bonus on the triggered attack.',whyKey='learn.shaman.windfury_totem.why'},
 },
 ROGUE={
  ['Relentless Strikes']={effect='Your actual talent rank determines the effect. The December 3 hotfix corrected an issue that always treated it as rank 5.'},
  ['Preparation']={why='Use Preparation when resetting the relevant cooldowns helps the encounter. It now correctly resets Shank.'},
 },
 PALADIN={
  ['Eye for an Eye']={effect='Reflects damage to the attacker who triggered the effect. Critical healing ticks do not trigger it.'},
  ['Sanctified Judgement']={effect='Restores Mana through Judgements. The December 3 hotfix corrected excess Mana returned with Benediction.'},
 },
 WARLOCK={
  ['Bane of Havoc']={why='Use it when your build can benefit from damage on a second target. The hotfix corrected cases where moving the Bane or losing its old target stopped the effect.'},
  ['Demon Armor']={why='Keep the armor active when you need its defensive benefits. Demonic Aegis no longer causes it to fall off when zoning into or out of instances.'},
  ['Demon Skin']={why='Keep the armor active when you need its defensive benefits. Demonic Aegis no longer causes it to fall off when zoning into or out of instances.'},
 },
}
local notes={
 WARRIOR={
  ['Rend']='Bloodthrill can enable Overpower against your Rend target; watch the actual trigger.',
  ['Spearing Strike']='An Arms attack with a dismount and bonuses against Giants, Dragonkin and mounted enemies.',
  ['Slam']='Slam has a cooldown; Improved Slam changes its timing without delaying weapon swings.',
  ['Bloodthirst']='Bloodthirst supplies movement speed. Its old on-hit healing is not the current effect; Gore Drinker provides separate healing triggers.',
  ['Whirlwind']='Whirlwind attacks with both melee weapons and can hit four nearby enemies.',
  ['Shield Block']='Shield Block covers two attacks for up to seven seconds, not an unlimited number of hits.',
  ['Shield Wall']='Base Shield Wall reduces damage by 60% for 12 seconds; talents can change its cooldown.',
  ['Thunder Clap']='Thunder Clap works in Battle or Defensive Stance, with a four-target limit.',
  ['Victory Rush']='Use after a qualifying kill while its short eligibility window is active.',
 },
 HUNTER={
  ['Summon Hawk']='Summon Hawk shares its cooldown with Arcane Shot; no more than two hawks can be active.',
  ['Aimed Shot']='Aimed Shot is trained, not a talent unlock.',
  ['Sniper Shot']='Sniper Shot extends the range of your next three Shots.',
  ['Strider Kick']='A melee weapon attack that briefly improves movement speed.',
  ['Mongoose Bite']='Expose Prey can enable Mongoose Bite against a marked enemy; use the observed trigger.',
  ['Explosive Trap']='All fire and frost traps share a 30-second cooldown. Reserve it for required control; do not break crowd control with damage.',
  ['Volley']='Volley has a 30-second cooldown. Use Multi-Shot for smaller groups and keep crowd-controlled enemies outside the area.',
 },
 MAGE={
  ['Arcane Blast']='Stacks raise spell damage from Intellect and increase Arcane Blast cost. Budget the stack window.',
  ['Arcane Wrath']='Arcane Wrath gains spell damage from maximum Mana.',
  ['Arcane Missiles']='Missile Barrage provides a faster, free channel; verify that the proc is active.',
  ['Pyroblast']='Heating Up reduces cast time by 25% per stack, up to three stacks; this is not an automatic instant Hot Streak.',
  ['Ice Lance']='Frozen targets or Fingers of Frost enable its bonus.',
  ['Frostfire Bolt']='A trained Frostfire spell with a slow and periodic damage.',
 },
 ROGUE={
  ['Shank']='An off-hand strike that restores Energy. Venom is now a passive triggered by Shank, not a finisher.',
  ['Death Mark']='Stores damage for six seconds; Garrote and Rupture contribute at twice the rate. Spend combo points when the target will live through the mark.',
  ['Mutilate']='Attacks with both weapons and rewards attacking a poisoned target.',
  ['Hemorrhage']='Improves your Garrote and Rupture damage on the target by 40%.',
  ['Rupture']='Blood Splatter extends Rupture by six seconds; avoid clipping useful bleed ticks.',
  ['Ambush']='Ghostly Strike allows your next Ambush or Garrote within seven seconds without Stealth; weapon and positioning requirements still apply.',
 },
 PRIEST={
  ['Penance']='Penance can damage an enemy or heal an ally; select the intended recipient.',
  ['Prayer of Mending']='Can jump after damage or non-periodic healing; use on allies who can trigger useful recovery.',
  ['Devouring Plague']='Devouring Contagion can spread its remaining duration when the afflicted target dies.',
  ['Shadow Word: Death']='Early Demise benefits low-health targets; account for the spell\'s self-damage risk.',
  ['Smite']='Power in Light rewards Holy Fire or Shadow Word: Pain setup.',
 },
 WARLOCK={
  ['Wrack']='A channel. While it lasts, your Siphon Life, Corruption and Bane of Agony on the target tick twice as fast.',
  ['Bane of Agony']='Banes are separate from Curses; only one of your Banes can affect a target.',
  ['Bane of Havoc']='Transfers part of damage dealt to other targets; plan which enemy receives the Bane.',
  ['Soul Fire']='Decimation changes Soul Fire after qualifying Shadow Bolt or Searing Pain hits below 35% health.',
  ['Searing Pain']='Demonic Brand connects this cast to your demon\'s next attacks.',
  ['Conflagrate']='Consumes Immolate unless the applicable Shadow and Flame chance prevents consumption.',
 },
 PALADIN={
  ['Holy Strike']='Use the trained Holy weapon attack; this toolkit does not use Crusader Strike.',
  ['Consecration']='Consecration is trained. Place its area where permitted enemies will remain.',
  ['Holy Shock']='A talent ability usable for damage or healing; choose the correct target.',
  ["Light's Vigil"]='A healing ability for friendly targets only; it no longer has an offensive use.',
  ['Oath of Light']='Choose one ally for stronger Holy Light, Flash of Light and Holy Shock healing. Boundless Light instead benefits Holy Shock on other allies.',
  ["Templar's Bulwark"]='Its shield is a Magic effect and can be dispelled by enemies.',
 },
 DRUID={
  ['Wrath']='Eclipse lets Wrath shorten subsequent Starfire casts; it is not the alternating retail Eclipse cycle.',
  ['Primal Bite']='Bear threat attack; use the correct form and Rage budget.',
  ['Lacerate']='Stacks up to five times and contributes Bear threat and bleeding.',
  ['Shifting Power']='Trades Mana for Energy without requiring a Cat Form powershift.',
  ['Wild Growth']='A three-second base cast followed by group healing over time. Naturalist can shorten the cast; plan ahead of sustained damage.',
  ['Rejuvenation']='Bloom rewards natural expiration; refreshing early can lose that final heal.',
  ['Barkskin']='Usable in animal forms and Moonkin Form; a defensive does not require leaving those forms.',
 },
 SHAMAN={
  ['Lightning Bolt']='Maelstrom Weapon reduces Lightning Bolt cast time and cost; do not extend the talent to Chain Lightning.',
  ['Fire Nova']='Erupts from your active fire totem, not a separately summoned Fire Nova Totem.',
  ['Lightning Mastery']='Shortens Lightning Bolt casts and removes Chain Lightning cooldown during its 15-second window.',
  ['Totemic Call']='Moves your active totems to your own location, with a 30-second cooldown.',
  ['Riptide']='Healing over time only, with an 8-second cooldown. Chain Heal cast directly on this target benefits; use another heal for immediate recovery.',
 },
}
FC.ForeverSpellNotes=notes
-- Catalog text that the 1.60.1.71619 client data shows to be old. Numbers that differ by rank are left out.
local corrections={
 PALADIN={
  ['Righteous Fury']='You cause 80% more threat, and your Holy attacks cause 90% more on top. Lasts 30 minutes.',
  ['Seal of Fury']='Your melee attacks deal extra Holy damage for 30 seconds. With a shield, each hit also shields you for the Holy damage dealt. Judging it deals Holy damage and taunts the target. Only one Seal can be active.',
  ['Holy Shield']='Raises your chance to block by 30% for 10 seconds. Each block deals Holy damage to the attacker and uses one of 4 charges. This damage causes 20% more threat. 10 second cooldown. Needs a shield.',
 },
 ROGUE={
  ['Mutilate']='Attacks with both weapons for 100% weapon damage plus extra damage. Deals 50% more damage to poisoned targets. Gives 2 combo points.',
  ['Hemorrhage']='Strikes for 145% weapon damage, or 210% with a dagger. The target takes 40% more damage from your Rupture and Garrote for 15 seconds. Gives 1 combo point.',
 },
 PRIEST={
  ['Shadow Weaving']='Your Shadow damage spells can make the target take 3% more Shadow damage from you for 15 seconds. Stacks up to 5 times.',
  ['Vampiric Embrace']='Lasts 30 seconds on your target. Your party is healed for 10% of the Shadow spell damage you deal. You get twice that yourself. 30 second cooldown.',
 },
 SHAMAN={
  ['Riptide']='Heals a friendly target over 15 seconds. Your Chain Heal cast on that target heals 50% more. 8 second cooldown.',
  ['Stormstrike']='Strikes for 100% weapon damage. Your next Lightning Bolt, Chain Lightning or Earth Shock on that target deals 20% more damage. Lasts 12 seconds. 8 second cooldown.',
  ['Maelstrom Weapon']='Raises your spell hit chance. Your melee hits can make your next Lightning Bolt faster, cheaper and stronger. Stacks up to 5 times. Lasts 30 seconds.',
  ['Call of Thunder']='Lightning Bolt and Chain Lightning gain 5% critical strike chance and cost 50% less Mana.',
  ['Lightning Mastery']='For 15 seconds, Lightning Bolt casts 0.5 seconds faster and Chain Lightning has no cooldown. 2 minute cooldown.',
 },
 DRUID={
  ['Eclipse']='Wrath gains critical strike chance. Each Wrath shortens the cast of your next 2 Starfire spells. Stores up to 4 charges for 15 seconds.',
  ['Moonkin Form']='Arcane and Nature damage up 10%. Armor from items up 360%. Your party and raid nearby gain 3% critical strike chance. Omen of Clarity triggers twice as often. You cannot be turned into a sheep or cast healing spells. Shifting frees you from effects that stop movement.',
  ['Starlight Wrath']='Wrath and Starfire cast faster. Wrath costs less Mana.',
  ['Moon and Stars']='Moonfire deals more damage and crits more often. Damage you take may not slow your Starfire cast.',
  ['Improved Starfire']='Starfire can stun its target.',
  ['Dreamstate']='When you cast Innervate on someone else, you also get part of its effect.',
 },
 WARLOCK={
  ['Wrack']='A 6 second channel that deals Shadow damage every second. While it lasts, your Siphon Life, Corruption and Bane of Agony on the target tick twice as fast.',
 },
 HUNTER={['Lone Wolf']='You deal 15% more damage while you have no active pet.'},
 WARRIOR={
  ['Spearing Strike']='Gives 15 Rage and deals 75% weapon damage. Deals 75% more against Giants, Dragonkin, mounted targets and targets with a shield that absorbs physical damage. Knocks mounted targets off their mount. 15 second cooldown.',
 },
}
FC.SpellCorrections=corrections
-- Balance talents the game renamed or replaced after the catalog was made.
do
 local talents=catalog.classes.DRUID and catalog.classes.DRUID.talents or {}
 for old,new in pairs({['Improved Wrath']='Starlight Wrath',['Improved Moonfire']='Moon and Stars',['Moonfury']='Dreamstate'}) do
  if talents[old] and not talents[new] then talents[new],talents[old]=talents[old],nil end
  for _,talent in pairs(talents) do if talent.requires==old then talent.requires=new end end
 end
 local starfire=talents['Improved Starfire']
 if starfire then starfire.maxRank=2;for rank=3,5 do starfire.effects[tostring(rank)],starfire.ranks[tostring(rank)]=nil,nil end end
end
-- Written into the loaded catalog, so lessons, guides and talent tooltips all read the corrected text.
for class,texts in pairs(corrections) do
 local data=catalog.classes[class]
 for name,text in pairs(data and texts or {}) do
  local spell,talent=data.spells[name],data.talents[name]
  if spell then
   spell.description=text
   for _,rank in ipairs(spell.rankEffects or {}) do if rank then rank.text=text end end
   for _,effect in pairs(spell.effects or {}) do effect.text=text end
  end
  for rank in pairs(talent and talent.effects or {}) do talent.effects[rank]=text end
 end
end
-- Damage spells are listed by use case. The spellbook and selected talents
-- determine which of these actions the specialization can actually use.
FC.HarmfulSpellUses={
 DRUID={
  {'Moonfire|Insect Swarm','Apply the effect to a target that will survive several ticks.'},
  {'Wrath|Starfire','Use the cast that matches your current Eclipse or fits the time you have to stand still.'},
  {'Hurricane','Channel from range when enemies will remain grouped and are safe to hit.'},
  {'Entangling Roots','Use the damaging root to hold an eligible melee enemy away from your group.'},
  {'Claw|Shred','Build combo points in Cat Form. Use Claw when you cannot get behind the target for Shred.','cat'},
  {'Rake|Rip|Pounce','Use the bleed when the target will survive the ticks. Pounce requires a stealth opening.','cat'},
  {'Ravage','Open with it from stealth when you can get behind the target.','cat'},
  {'Ferocious Bite','Spend combo points on immediate damage when the target will die too soon for Rip.','cat'},
  {'Maul|Primal Bite|Lacerate','Build threat on the priority enemy while keeping enough Rage for defense.','bear'},
  {'Swipe','Hit nearby assigned enemies in Bear Form without breaking crowd control.','bear'},
 },
 HUNTER={
  {'Auto Shot','Keep firing while the priority enemy is in ranged reach.'},
  {'Arcane Shot|Aimed Shot|Sniper Shot','Use on the priority enemy. Fit the cast before movement and account for Summon Hawk when it shares your cooldown.'},
  {'Multi-Shot','Use for a small group when the extra shots will miss controlled enemies.'},
  {'Volley','Channel over a stacked pack once trained at level 40. Volley has a 30-second cooldown. Use Multi-Shot for smaller groups.'},
  {'Explosive Trap|Immolation Trap','Place a damage trap where the pack or priority enemy will stay, when the trap cooldown is free of control assignments.'},
  {'Serpent Sting','Use on an enemy that will survive enough ticks for the damage to matter.'},
  {'Raptor Strike|Mongoose Bite|Strider Kick|Counterattack','Use while safely in melee. Check whether a reaction or talent is required before committing.'},
  {'Wing Clip','Use in melee to slow an enemy before moving back into firing range.'},
  {'Summon Hawk','Use when you have room for a hawk and the target will remain attackable. Account for the shared Arcane Shot cooldown.'},
 },
 MAGE={
  {'Arcane Blast|Arcane Missiles|Arcane Wrath','Use on the priority target when your Mana budget, stacks, and available Arcane procs favor the cast.'},
  {'Fireball|Scorch|Frostbolt|Frostfire Bolt','Use the filler that matches your build and fits the available casting window.'},
  {'Fire Blast','Use for an instant hit while moving or to build Heating Up if talented.'},
  {'Pyroblast','Use a shortened cast from Heating Up when there is time for it to land.'},
  {'Ice Lance','Use the instant hit with a freeze or Fingers of Frost benefit, or while moving.'},
  {'Flamestrike|Blizzard','Cast at a group that will remain in the damage area.'},
  {'Arcane Explosion|Blast Wave|Cone of Cold|Frost Nova','Use when the pack is safely in range. Choose a snare or root if you need room to kite.'},
 },
 PALADIN={
  {'Holy Strike|Judgement','Use on a priority enemy. Check which Seal is active before judging.'},
  {'Holy Shock','Use on an enemy when instant Holy damage is useful and you can spare the cooldown from healing.'},
  {'Consecration','Place under a pack that will stay in its area.'},
  {'Exorcism|Holy Wrath','Use only against eligible Undead or Demons. Holy Wrath needs a safe cast and nearby targets.'},
  {'Hammer of Wrath','Use when an enemy is below the spell’s Health threshold and the cast can finish.'},
  {'Holy Shield','Use in a shield build to keep threat on enemies you are tanking and stay protected.'},
 },
 PRIEST={
  {'Holy Fire|Smite','Use during a safe damage window when no assigned heal or dispel is due.'},
  {'Penance','Channel on an enemy only when you can spare the cooldown from healing.'},
  {'Chastise','Dwarf priests only. Use on an eligible enemy when its short control creates a window to move or recover.'},
  {'Holy Nova','Use when several enemies are within the short radius and doing damage will not break control.'},
  {'Shadow Word: Pain|Devouring Plague','Use on an enemy that will live long enough for the periodic effect to matter.'},
  {'Starshards','If your race grants Starshards, use it on an enemy that will survive the damage ticks.'},
  {'Shadowguard|Touch of Weakness','If your race grants the spell, apply it before taking the hits that trigger its retaliation.'},
  {'Mind Blast|Mind Flay','Use once your priority target’s periodic effects are handled. Mind Flay needs a safe channel.'},
  {'Shadow Word: Death','Use for an instant hit when you can survive the backlash if the enemy lives.'},
  {'Mana Burn','Use against a Mana user when denying future casts is worth the cast time.'},
 },
 ROGUE={
  {'Ambush|Garrote','Open from stealth when the target meets the position and weapon requirements. Choose a bleed for a target that will live.'},
  {'Backstab|Mutilate|Sinister Strike|Hemorrhage|Ghostly Strike','Build combo points with the attack that fits your weapons, position, and talents.'},
  {'Shank','Use when the off-hand hit is available and the Energy gain will fit below your cap.'},
  {'Eviscerate','Spend combo points on immediate damage when a bleed will not have time to tick.'},
  {'Rupture','Spend combo points on a target that will survive enough bleed ticks.'},
  {'Death Mark','Use when your target will survive the damage window and you can keep your attacks on it.'},
  {'Riposte','Use after a qualifying parry when the resulting hit and disarm can help.'},
  {'Kick|Gouge','Use Kick to stop a cast. Use Gouge from the front to disrupt a susceptible enemy and create distance.'},
  {'Deadly Poison|Instant Poison','Use Deadly Poison for a target that will survive sustained damage or Instant Poison for immediate damage.'},
 },
 SHAMAN={
  {'Flame Shock','Apply when the priority target will survive enough of the burn.'},
  {'Earth Shock','Use for instant damage when you can spare it from your next assigned interrupt.'},
  {'Frost Shock','Choose the instant hit when slowing a pursuer or a fleeing enemy matters.'},
  {'Lightning Bolt','Cast when you can stay still or use a qualifying instant proc in melee.'},
  {'Chain Lightning','Use against enemies close enough for jumps and clear of crowd control.','caster'},
  {'Stormstrike','Use in melee to set up follow-up Nature damage on the priority target.'},
  {'Fire Nova','Cast when your fire totem is next to a group that is safe to hit.'},
  {'Magma Totem','Drop for sustained damage when enemies will stay grouped around the totem.'},
  {'Searing Totem','Drop for one priority enemy when its attacks will not break control.'},
  {'Lightning Shield','Use when its reactive damage will trigger from incoming hits and you do not need a different shield.'},
 },
 WARLOCK={
  {'Corruption|Siphon Life|Bane of Agony|Immolate','Apply to enemies that will live long enough for useful ticks. Save the time on short-lived trash.'},
  {'Bane of Doom','Use if the target will live long enough for the delayed hit. A Wrack build generally uses Bane of Agony.'},
  {'Bane of Havoc','Mark a durable secondary enemy while you deal damage to the priority target.'},
  {'Wrack','Channel on the target carrying your Shadow periodic effects when no refresh or movement is due.'},
  {'Shadow Bolt|Searing Pain|Incinerate','Use the filler that fits your build and the active effects on your target.'},
  {'Conflagrate','Use on a target carrying your Immolate when the follow-up fits your next casts.'},
  {'Shadowburn|Death Coil','Use when an instant hit matters. Check the Shard cost for Shadowburn and save Death Coil if its control or healing will be needed.'},
  {'Soul Fire','Use when a qualifying Decimation proc or a long safe cast window makes it worthwhile.'},
  {'Hellfire','Channel next to a stacked pack if the tank has control and you can sustain the self-damage.'},
  {'Rain of Fire','Channel on a stacked group when it is safer to stay at range.'},
  {'Drain Life','Channel when you need self-healing and can safely stay still.'},
  {'Drain Soul','Channel on an eligible enemy when you need Soul Shards. Starting before it dies gives you the chance to gain a shard during the channel or on its death.'},
 },
 WARRIOR={
  {'Heroic Strike|Cleave','Use excess Rage for the next swing. Choose Cleave when an additional enemy can safely be hit.'},
  {'Mortal Strike|Bloodthirst','Use the attack your specialization has learned when the priority target is in melee.'},
  {'Overpower|Revenge|Victory Rush','Use when the appropriate combat trigger is active and the required stance is available.'},
  {'Rend','Apply when the enemy will live long enough for useful bleed ticks.'},
  {'Slam','Fill a gap between higher-priority attacks when its cast fits your weapon swing.'},
  {'Execute','Use on a low-Health target when you can spare the Rage.'},
  {'Thunder Clap|Whirlwind','Use on an eligible pack in the correct stance. Keep controlled enemies outside the effect.'},
  {'Shield Slam|Shield Bash','Use the shield attack to build focused threat or stop an interruptible cast, respectively.'},
  {'Pummel|Concussion Blow','Use Pummel on an interruptible cast, or stun a susceptible enemy with Concussion Blow if talented.'},
  {'Hamstring','Slow an enemy you need to peel, kite, or keep in melee range.'},
  {'Intercept|Mocking Blow|Spearing Strike','Use for a safe gap close, an emergency forced attack, or an eligible creature-type hit, respectively.'},
 },
}
-- Reconcile every curated ID with the new spellbook and include newly trained spells.
for class,data in pairs(catalog.classes) do
 local existing,byID={},{}
 for _,lesson in ipairs(FC.AbilityLessons[class] or {}) do existing[lesson.name]=lesson;for _,id in ipairs(lesson.ids)do byID[id]=lesson end end
 local lessons={};local names={}
 for name in pairs(data.spells) do names[#names+1]=name end;table.sort(names)
 for _,name in ipairs(names) do
  local spell=data.spells[name];local old=existing[name]
  if not old then for _,id in ipairs(spell.ids)do if byID[id] then old=byID[id];break end end end
  local entry={ids=spell.ids,name=name,description=spell.description,kind=old and old.kind or 'spellbook',types=old and old.types,
   periodicOnly=class=='SHAMAN' and name=='Riptide',
   why=(notes[class] or {})[name] or (old and old.why) or 'Part of the current Forever toolkit. Read the current client effect before choosing a target.',
   when=old and old.when or 'The spell is learned, ready, affordable and appropriate for your assignment.',
   how=old and old.how or 'Check the live tooltip, target requirements and the encounter before using it.',
   sourceUrl=data.sourceUrl,sourceBuild=catalog.build,trainingLevel=spell.level,
   baseCast=spell.cast,baseCost=spell.cost,baseCooldown=spell.cooldown}
  lessons[#lessons+1]=entry
 end
 FC.AbilityLessons[class]=lessons
end
local conditions={
 ['Aimed Shot']='You can finish the ranged cast before the next mechanic forces you to move.',
 ['Sniper Shot']='You have a clear firing window on the priority enemy and no immediate movement is due.',
 ['Serpent Sting']='The target is missing your Sting and will survive several ticks.',
 ['Multi-Shot']='Two or more enemies will be hit and the extra shots will miss any trapped targets.',
 ['Frostbolt']='No higher-priority proc is due and you can finish a stationary cast.',
 Wrath='Your current Eclipse favors Nature damage and you have time to finish the cast.',
 Starfire='Your current Eclipse favors Arcane damage and you have time to finish the cast.',
 ['Shifting Power']='You are low enough on Energy to benefit from the gain and can spare the Mana.',
 Claw='You cannot get behind the target for Shred and have room for another combo point.',
 ['Prayer of Mending']='Group damage is imminent and the first recipient is likely to take a hit.',
 ['Prayer of Healing']='Several members of your party are injured and can wait for the cast to land.',
 ['Shadow Word: Pain']='An additional permitted target will live long enough for several ticks.',
 ['Mind Blast']='Your DoTs are handled and the priority enemy is in range for the cast.',
 ['Mind Flay']='Your DoTs are handled and Mind Blast is unavailable. Check that you can channel safely.',
 Corruption='A target worth keeping a DoT on is missing your Corruption.',
 ['Bane of Agony']='The target is missing your damage Bane and will live long enough for the later ticks.',
 ['Shadow Bolt']='Your DoTs are handled and you have time for a filler cast or an instant Shadow Trance proc.',
 ['Rain of Fire']='Several enemies will stay stacked, but moving in for Hellfire would be unsafe.',
 ['Searing Pain']='Apply or refresh Demonic Brand on the priority target if talented, or use it as Fire filler.',
 Immolate='The priority target is missing Immolate and will live long enough for the burn or a follow-up Conflagrate.',
 Incinerate='Immolate is active and you have time to cast between higher-priority spells.',
 Shadowburn='A Soul Shard is available and the instant hit fits before your next Fire cast.',
 ['Holy Strike']='The priority enemy is in melee range and you can use the weapon attack between Judgements.',
 Judgement='Your intended Seal is active and the priority target is in range.',
 Consecration='Several permitted enemies will stay in the area and you can spare the Mana.',
 ['Summon Hawk']='Fewer than two hawks are active, the assigned target is attackable, and the shared Arcane Shot cooldown is ready.',
 ['Arcane Shot']='The shot is ready; account for the shared Summon Hawk cooldown and your build before spending it.',
 ['Mongoose Bite']='A dodge or Expose Prey has actually enabled Mongoose Bite and you have safe melee access.',
 ['Strider Kick']='The learned melee attack is ready and the enemy is safely in weapon range.',
 ['Raptor Strike']='You can safely deliver the melee attack without losing an assigned control action.',
 ['Hammer of Wrath']='The enemy meets the live low-health requirement and the cast can complete safely.',
 ['Conflagrate']='Your Immolate is on this target and consuming it fits your next actions.',
 ['Soul Fire']='A qualifying Decimation proc is observed or a normal Soul Fire cast and shard cost are safe.',
 ['Ambush']='Stealth or the observed Ghostly Strike allowance permits Ambush, and its weapon and positioning requirements are met.',
 ['Premeditation']='Stealth and target requirements are met and the extra combo points will not be wasted.',
 ['Cold Snap']='A relevant Frost cooldown is unavailable and resetting it serves the planned encounter window.',
 ['Rupture']='You have combo points and enough target lifetime for the bleed; avoid overwriting useful ticks.',
 ['Eviscerate']='You have combo points and Energy, and a direct finisher fits the remaining target lifetime.',
 ['Wrack']='Your Shadow periodic effects are active on this target and you have a safe channel window.',
 ['Explosive Trap']='A safe placement can damage only the intended enemies without breaking control.',
 ['Volley']='You have learned Volley (level 40), its 30-second cooldown is ready, and a large pack is stacked.',
}
local function action(class,name,when,talent)
 return A.basic(name,when,(notes[class] or {})[name] or 'Use this learned action only when its target and resource requirements are satisfied.',talent)
end
local function set(class,index,kind,names)
 local p=A.profiles[class][index];local steps={}
 for _,name in ipairs(names) do steps[#steps+1]=action(class,name,conditions[name]) end
 p[kind]=A.recipe('Check your current Forever toolkit, resources, range and encounter assignment.',steps,'Do not continue through required movement, control or an assigned interrupt.')
end
set('HUNTER',1,'single',{'Summon Hawk','Arcane Shot','Aimed Shot'})
set('HUNTER',2,'single',{'Sniper Shot','Serpent Sting','Aimed Shot','Arcane Shot'})
set('HUNTER',3,'single',{'Strider Kick','Mongoose Bite','Raptor Strike'})
set('HUNTER',3,'group',{'Explosive Trap','Volley','Multi-Shot'})
set('MAGE',3,'burst',{'Cold Snap','Frostbolt'})
set('DRUID',1,'burst',{'Wrath','Starfire'})
set('DRUID',2,'burst',{'Shifting Power','Claw'})
set('PRIEST',2,'group',{'Prayer of Mending','Prayer of Healing'})
set('PRIEST',3,'group',{'Shadow Word: Pain','Mind Blast','Mind Flay'})
set('WARLOCK',1,'single',{'Corruption','Bane of Agony','Wrack','Shadow Bolt'})
set('WARLOCK',1,'group',{'Rain of Fire'})
set('WARLOCK',1,'burst',{'Wrack','Shadow Bolt'})
set('WARLOCK',2,'single',{'Searing Pain','Corruption','Shadow Bolt'})
set('WARLOCK',2,'burst',{'Searing Pain','Soul Fire'})
set('WARLOCK',3,'single',{'Immolate','Conflagrate','Incinerate'})
set('WARLOCK',3,'burst',{'Immolate','Conflagrate','Shadowburn'})
set('PALADIN',3,'single',{'Holy Strike','Judgement','Hammer of Wrath'})
set('PALADIN',3,'group',{'Consecration'})
set('PALADIN',3,'burst',{'Holy Strike','Judgement'})
set('ROGUE',3,'burst',{'Premeditation','Ambush'})
-- Explicit proc conditions replace imported expansion-era assumptions.
local function prepend(class,index,kind,step)table.insert(A.profiles[class][index][kind].steps,1,step)end
local function focusPack(class,index,steps)
 A.profiles[class][index].group=A.recipe('Focus the priority enemy and switch targets as each one dies.',steps,
  'This build has no dedicated pack attack. Keep crowd-controlled enemies untouched.')
end
focusPack('DRUID',2,{
 action('DRUID','Rake','The priority enemy will survive enough ticks and does not have your bleed.'),
 action('DRUID','Shred','You are behind the priority enemy and have room for combo points.'),
})
focusPack('ROGUE',1,{
 action('ROGUE','Rupture',conditions.Rupture),
 action('ROGUE','Eviscerate',conditions.Eviscerate),
})
focusPack('ROGUE',3,{
 action('ROGUE','Rupture',conditions.Rupture),
 action('ROGUE','Hemorrhage','You have Energy and will not waste a combo point on the priority enemy.','Hemorrhage'),
})
prepend('MAGE',1,'single',action('MAGE','Arcane Wrath','Missile Barrage is absent and a safe cast fits the Mana budget.','Arcane Wrath'))
A.profiles.MAGE[2].prepare='Watch Heating Up stacks and the actual Pyroblast cast time; reserve Counterspell.'
A.profiles.MAGE[2].single.steps[1]=action('MAGE','Pyroblast','Heating Up has reduced its cast time enough for the safe cast window.','Heating Up')
for _,s in ipairs(A.profiles.MAGE[2].burst.steps)do if s.spell=='Fireball' then s.when='Combustion is active and a Fireball cast fits before the next required action.' end end
prepend('ROGUE',1,'single',action('ROGUE','Shank','You have an off-hand weapon, Shank is ready, and its Energy restoration will not overflow.'))
prepend('ROGUE',2,'single',action('ROGUE','Shank','Shank is ready and its Energy restoration will not overflow. Flash of Steel improves the return.'))
prepend('ROGUE',3,'single',action('ROGUE','Shank','Shank is ready, Energy will not overflow, and Boot Knife combo points will not be wasted.'))
prepend('ROGUE',3,'single',action('ROGUE','Death Mark','You have enough combo points and the target will survive six seconds; keep your bleeds contributing.','Death Mark'))
prepend('PRIEST',1,'single',action('PRIEST','Penance','The assigned ally needs direct recovery and you can safely channel.','Penance'))
prepend('WARRIOR',1,'single',action('WARRIOR','Rend','Bloodthrill is learned, the enemy can bleed, and Rend needs applying.','Bloodthrill'))
prepend('WARRIOR',1,'single',action('WARRIOR','Spearing Strike','The attack is learned and a mounted, Giant or Dragonkin target is in range.','Spearing Strike'))
prepend('DRUID',3,'single',action('DRUID','Regrowth','The ally needs its direct heal and periodic recovery; check Bloom before refreshing.'))
if A.bear then
 A.bear.burst=A.recipe('Plan Rage generation and survival before a tanking window.',{
  action('DRUID','Enrage','Extra Rage is needed and the current defensive penalty is safe.'),
  action('DRUID','Primal Bite','The attack is learned and ready in Bear Form, and Rage remains for required defense.')},'Do not trade away survival for optional Rage generation.')
 table.insert(A.bear.single.steps,1,action('DRUID','Primal Bite','The attack is learned and ready in Bear Form, with sufficient Rage.','Primal Bite'))
end
for _,s in ipairs(A.profiles.DRUID[2].burst.steps)do if s.spell=='Shifting Power' then s.when='Energy is low enough to avoid wasting the gain and the Mana cost is affordable.' end end
for _,s in ipairs(A.profiles.WARRIOR[3].single.steps)do if s.spell=='Revenge' then s.when='A block, dodge or parry has enabled Revenge and Defensive Stance is active.' end end
FC.SpecScenarioProfiles.MAGE[2].burst='Combustion during safe Fire uptime; Heating Up shortens Pyroblast without guaranteeing an instant cast'
FC.SpecScenarioProfiles.HUNTER[3].identity='Melee attacks, trap placement and observed Mongoose Bite triggers define the Forever Survival toolkit.'
-- Maelstrom Weapon does not shorten Chain Lightning in Forever.
for _,s in ipairs(A.profiles.SHAMAN[2].group.steps) do if s.spell=='Chain Lightning' then s.when='At least two permitted enemies are in jump range and you can finish the normal cast safely.';s.why='Do not assume Maelstrom Weapon shortens Chain Lightning.';s.talent=nil end end
-- Retire unsupported entries everywhere, including dynamically assembled situations.
local aliases={WARLOCK={['Curse of Agony']='Bane of Agony',['Curse of Doom']='Bane of Doom'},DRUID={['Swipe (Bear)']='Swipe'}}
local function reconcile(class,value,seen)
 if type(value)~='table' then return end;seen=seen or {};if seen[value] then return end;seen[value]=true
 if value.steps then
  local steps={}
  for _,s in ipairs(value.steps) do
   if s.spell then
    s.spell=(aliases[class] or {})[s.spell] or s.spell
    if catalog.classes[class].spells[s.spell] then
     if not s.kind and (notes[class] or {})[s.spell] then s.why=notes[class][s.spell] end
     -- A trained spell must not be hidden behind an obsolete talent gate.
     if s.spell=='Aimed Shot' or s.spell=='Consecration' then s.talent=nil end
     steps[#steps+1]=s
    end
   else steps[#steps+1]=s end
  end
  value.steps=steps
 end
 for _,v in pairs(value) do if type(v)=='table' then reconcile(class,v,seen) end end
end
for class in pairs(catalog.classes) do
 reconcile(class,A.profiles[class]);reconcile(class,A.shared[class]);reconcile(class,A.variants and A.variants[class])
end
reconcile('DRUID',A.bear);reconcile('PRIEST',A.disciplineDamage)
local situations=A.Situations
function A:Situations(class,index,role,base)
 local result=situations(self,class,index,role,base);reconcile(class,result);return result
end
FC.ReconcileForeverScenario=reconcile
