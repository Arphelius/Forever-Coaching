-- Rotation guides: opener, one target, two targets, pack, low health and cooldowns for every specialization.
-- Damage and tank orders follow rotations tested in simulation (wowsims/forever, MIT);
-- healer orders follow what the current spells do. Spell facts come from ForeverSpellCatalog. Steps are filtered by
-- learned spells and talents, so one list serves every level. See docs/research/rotation-guides-2026-12-25.md.
local FC=ForeverCoaching
local A=FC.ScenarioActions
if not A or not FC.ForeverSpellCatalog then return end
local P,V=A.profiles,A.variants

-- opts: a talent name, or { talent=, requires=, requiresAny=, action=, unless= (hidden once that is learned) }. kind keeps the reason from being replaced.
local function s(spell,when,why,opts)
 if type(opts)=='string' then opts={talent=opts} end;opts=opts or {}
 return {spell=spell,when=when,why=why,action=opts.action or 'Use '..spell..'.',actionKey=not opts.action and 'scenario.action.use' or nil,
  talent=opts.talent,requires=opts.requires,requiresAny=opts.requiresAny,unless=opts.unless,kind='Guide'}
end
-- icon: a file in Interface\\Icons, for steps that are not a spell.
local function tip(when,action,why,icon) return {when=when,action=action,why=why,kind='Guide',icon=icon or 'INV_Misc_Book_09'} end
local function gated(step,talent) step.talent=talent;return step end
local function noPet(step) step.unless='Lone Wolf';return step end
local function guide(prepare,steps,avoid) return A.recipe(prepare,steps,avoid) end
local TITLE={opener='Opener',execute='Low health'}
-- Replaces the chapters given; the others (movement, interrupts, recovery, PvP) keep their existing advice.
local function write(profile,chapters)
 for kind,recipe in pairs(chapters) do
  recipe.title=TITLE[kind];recipe.mode=kind=='opener' and 'Sequence' or nil
  profile[kind]=recipe
 end
end
local wand=tip('You are questing, and Mana is under 30% or the enemy is nearly dead.','Finish it with your wand.','Wanding lets Mana recover, so you drink less often.','INV_Wand_01')
local FEAR='Do not stand in damage to finish a cast. A dead player deals no damage.'

---------------------------------------------------------------- WARRIOR
local arms={
 rend=s('Rend','Rend is not on the target and it will live long enough to bleed.','Cheap damage over time. With Bloodthrill it can also open up Overpower.'),
 over=s('Overpower','It lights up after the target dodges. You must be in Battle Stance.','It cannot be dodged, blocked or parried and costs little Rage. The chance is short, so use it at once.'),
 mortal=s('Mortal Strike','Every time it is ready.','Your hardest regular hit. It also halves healing on the target.','Mortal Strike'),
 slam=s('Slam','Mortal Strike and Overpower are both unavailable.','Fills the gaps. With Improved Slam it no longer delays your weapon swing; without it, cast right after a swing.'),
 heroic=s('Heroic Strike','You have 40 Rage or more and one target.','It replaces your next swing, so it is only for Rage you would otherwise waste.'),
}
local shout=s('Battle Shout','The buff is missing or about to run out.','More attack power for you and your group. It lasts 3 minutes.')
local bloodrage=s('Bloodrage','You are low on Rage and your health is safe.','20 Rage over 10 seconds for a little health.')
local spear=s('Spearing Strike','The target is a Giant, a Dragonkin or mounted.','Twice the usual damage on these, and it gives 15 Rage.','Spearing Strike')
write(P.WARRIOR[1],{
 opener=guide('Battle Stance, Battle Shout up, and let the tank hit first.',{
  s('Charge','You are out of combat and the way is clear.','Gets you there with 15 Rage.'),
  shout,arms.rend,arms.mortal,
  s('Death Wish','The tank has the target and it will live 30 seconds.','20% more physical damage from the start, and it can be ready again later in a long fight.','Death Wish')},
  'Do not charge a boss before the tank has it.'),
 single=guide('Stay in Battle Stance behind the target. Rend and Overpower need it.',{shout,arms.rend,arms.over,arms.mortal,spear,arms.slam,arms.heroic,
  s('Hamstring','You have over 60 Rage and nothing else is ready.','A cheap extra hit. With Bloodthrill it can open up Overpower.'),bloodrage},
  'Do not press Heroic Strike below 40 Rage: it starves Mortal Strike.'),
 cleave=guide('Stand so both enemies are in front of you and close together.',{
  s('Sweeping Strikes','Both enemies are in reach.','Your next 5 attacks also hit the second enemy. Use it first so your big hits count twice.','Sweeping Strikes'),
  arms.over,arms.mortal,
  s('Whirlwind','You can switch to Berserker Stance without losing much Rage.','Hits both. You keep only part of your Rage when you change stance.'),
  s('Cleave','You have 40 Rage or more.','Takes the place of Heroic Strike with two targets.'),arms.rend},
  'Do not hit a target that is sheeped, trapped or sapped.'),
 group=guide('Let the tank gather the pack, then start Sweeping Strikes.',{
  s('Sweeping Strikes','The pack is on the tank.','Doubles your next 5 attacks.','Sweeping Strikes'),
  s('Whirlwind','Whenever it is ready. Needs Berserker Stance.','Hits up to 4 enemies within 8 yards.'),
  s('Cleave','You have Rage to spare.','Hits two enemies for one swing.'),
  s('Thunder Clap','No one else keeps it up. Needs Battle or Defensive Stance.','Slows the attacks of up to 4 enemies, which helps your healer.'),arms.mortal},
  'Watch your threat: ease off if the pack turns to you.'),
 execute=guide('Starts at 20% health.',{
  s('Execute','The target is at 20% health or less.','Every extra point of Rage adds damage. It beats your other attacks here.'),arms.over,arms.mortal},
  'Stop using Heroic Strike now: it eats the Rage Execute wants.'),
 burst=guide('Save these for when you can stay on the target for the whole window.',{
  s('Death Wish','The target will live for 30 seconds.','20% more physical damage, but you take 5% more.','Death Wish'),
  s('Reckless Swings','You are low on Rage and about to attack.','Your next 4 melee hits give 5 extra Rage each.','Reckless Swings'),
  s('Recklessness','The last 15 seconds of a boss, in Berserker Stance.','Every hit becomes a critical strike, which suits Execute. You take 20% more damage.'),bloodrage},
  'Do not use Recklessness while enemies are hitting you.')})
local fury={
 blood=s('Bloodthirst','Every time it is ready.','Your main attack. It scales with attack power, not your weapon.','Bloodthirst'),
 whirl=s('Whirlwind','Bloodthirst still has more than 1.5 seconds to go.','Uses the gap between Bloodthirsts, and hits with both weapons.'),
 heroic=s('Heroic Strike','You have 40 Rage or more and one target.','Spends Rage you would waste. Under 40, keep it for Bloodthirst and Whirlwind.'),
}
write(P.WARRIOR[2],{
 opener=guide('Battle Shout up. Start in Battle Stance to charge, then stay in Berserker Stance.',{
  s('Charge','You are out of combat and the way is clear.','Gives 15 Rage to start with.'),
  s('Berserker Stance','You have arrived.','3% more critical strike, and Whirlwind needs it. You take 10% more damage.'),
  bloodrage,
  s('Sunder Armor','You are one of the players putting up Sunder.','Five stacks help every physical attacker in the group.'),
  s('Death Wish','The tank has the target.','Used early, it can be ready again for the end of a long fight.','Death Wish'),fury.blood},
  'Do not charge a boss before the tank has it.'),
 single=guide('Berserker Stance, behind the target, both weapons swinging.',{
  shout,s('Sunder Armor','The target lacks Sunder and it is your job.','One use refreshes all stacks.'),fury.blood,fury.whirl,
  s('Overpower','Optional: the target dodged, Bloodthirst and Whirlwind are not ready, and you have 25 Rage or less.','Needs a trip to Battle Stance, which costs Rage. Most top players rarely do it, so learn the rest first.'),
  fury.heroic,s('Hamstring','You have over 80 Rage and nothing else is ready.','A cheap extra hit that can trigger weapon effects and Flurry.'),bloodrage},
  'Do not queue Heroic Strike when it would leave you short for Bloodthirst.'),
 cleave=guide('Stand where both enemies are within 8 yards.',{
  s('Whirlwind','Every time it is ready.','With two or more targets it goes before Bloodthirst.'),fury.blood,
  s('Cleave','You have 40 Rage or more.','Takes the place of Heroic Strike and hits both.'),shout},
  'Do not hit a target that is sheeped, trapped or sapped.'),
 group=guide('Wait for the tank to gather the pack, then stand in the middle of it.',{
  s('Whirlwind','Every time it is ready.','Up to 4 enemies, both weapons.'),
  s('Cleave','You have 40 Rage or more.','Your main use for extra Rage in a pack.'),fury.blood,
  s('Bloodrage','You run dry between Whirlwinds.','Rage is what limits you here.')},
  'You wear no shield: stop attacking if the pack turns to you.'),
 execute=guide('Starts at 20% health.',{
  s('Execute','The target is at 20% health or less.','Extra Rage becomes extra damage.'),
  fury.blood,s('Whirlwind','Neither is possible and there is Rage left.','Fills the gap.')},
  'Stop queuing Heroic Strike: it takes the Rage from Execute.'),
 burst=guide('Best in the last 30 seconds of a boss, together.',{
  s('Death Wish','The target will live 30 seconds, or it is the last 30 seconds.','20% more physical damage.','Death Wish'),
  s('Recklessness','The last 15 seconds, in Berserker Stance.','Every hit is a critical strike, just as Execute opens up.'),
  s('Berserker Rage','You need Rage or a fear is coming.','Protects from fear, and gives 10 Rage with Improved Berserker Rage.')},
  'Tell your healer: Recklessness makes you take 20% more damage.')})
local prot={
 slam=s('Shield Slam','Every time it is ready.','Very high threat, and it grows with your block value.','Shield Slam'),
 revenge=s('Revenge','It lights up after you block, dodge or parry.','Strong threat for very little Rage.'),
 block=s('Shield Block','You are being hit and have 10 Rage or more.','Blocks the next 2 attacks, and each block makes Revenge ready.'),
 sunder=s('Sunder Armor','Shield Slam and Revenge are not ready.','High threat, and the armor loss helps every physical attacker. Get 5 stacks, then keep them.'),
}
write(P.WARRIOR[3],{
 opener=guide('Defensive Stance and a shield. Shout just before the pull.',{
  s('Battle Shout','Right before the pull.','The buff is ready and nothing is wasted.'),
  s('Bloodrage','As you run in.','You need Rage for the first hits.'),prot.slam,prot.sunder,
  s('Thunder Clap','The target is on you.','Slows its attacks by 20%.'),
  s('Demoralizing Shout','No other warrior or druid is keeping this up.','Takes 204 attack power from everything near you.')},
  'Turn a boss away from your group before you settle in.'),
 single=guide('Defensive Stance. Face the target away from your group.',{prot.block,prot.revenge,prot.slam,
  s('Thunder Clap','The slow is missing.','20% slower attacks mean less damage on you.'),prot.sunder,
  s('Demoralizing Shout','It is missing and no one else keeps it.','Softer hits on you.'),
  s('Heroic Strike','You have 45 Rage or more.','Adds threat with Rage you would lose.')},
  'Never drop the shield abilities to press Heroic Strike.'),
 cleave=guide('Mark which enemy dies first. Hold both in front of you.',{
  s('Thunder Clap','Both enemies are close.','Threat on both and slower attacks.'),prot.block,prot.revenge,prot.slam,
  s('Sunder Armor','The second enemy is getting loose.','Swap targets now and then and Sunder the one your group is not hitting.'),
  s('Cleave','You have 45 Rage or more.','Threat on both for one swing.')},
  'You cannot block or dodge attacks from behind, so do not turn your back on either.'),
 group=guide('Pull the pack to you, around a corner if there are casters.',{
  s('Thunder Clap','The pack has arrived.','Threat on up to 4 enemies at once.'),
  s('Demoralizing Shout','Everything is close.','A little threat on all, and softer hits.'),prot.block,prot.revenge,
  s('Shield Slam','An enemy is close to pulling off you.','Use your best hit on whichever one your group attacks.','Shield Slam'),
  s('Cleave','You have 45 Rage or more.','Two enemies per swing.'),
  s('Sunder Armor','You switch between targets.','Give each enemy at least one.'),
  s('Challenging Shout','You are losing the whole pack.','Forces all nearby enemies onto you for 6 seconds. It is for emergencies.')},
  'Do not Thunder Clap near a sheeped or trapped enemy.'),
 burst=guide('Use a defensive before the big hit, not after it.',{
  s('Shield Wall','A very dangerous moment is coming. Needs a shield and Defensive Stance.','60% less damage for 12 seconds.'),
  s('Last Stand','You are low and a heal will not land in time.','30% more health for 20 seconds, but it goes away afterwards.','Last Stand'),
  s('Shield Block','Normal hits hurt.','Your everyday defence.'),
  s('Retaliation','Many melee enemies hit you from the front and you are healthy. Needs Battle Stance, so go back to Defensive Stance at once.','Not a defence: you hit back up to 30 times in 15 seconds, for damage and threat.')},
  'Do not use Shield Wall and Last Stand at the same time.')})
write(V.WARRIOR.furyprot,{opener=P.WARRIOR[3].opener,burst=P.WARRIOR[3].burst,cleave=P.WARRIOR[3].cleave,
 single=guide('Defensive Stance with a shield, or two weapons if the healer is comfortable.',{prot.block,fury.blood,prot.revenge,prot.sunder,
  s('Thunder Clap','The slow is missing.','20% slower attacks.'),s('Heroic Strike','You have 45 Rage or more.','Turns spare Rage into threat.')},
  'Without a shield you cannot Shield Block or Shield Wall. Swap it in before the dangerous part.'),
 group=guide('Pull the pack together before you spend Rage.',{s('Thunder Clap','The pack has arrived.','Threat on up to 4 enemies.'),
  s('Demoralizing Shout','Everything is close.','Softer hits on you.'),prot.block,prot.revenge,s('Cleave','You have 45 Rage or more.','Two enemies per swing.'),
  s('Bloodthirst','The kill target needs more threat.','Your strongest single hit.','Bloodthirst')},'Do not Thunder Clap near a sheeped or trapped enemy.')})

---------------------------------------------------------------- PALADIN
local command=s('Seal of Command','No seal is active.','Your damage seal. Judgement no longer uses it up, so renew it only when the 30 seconds run out.',{requires={'Seal of Command'}})
local righteous=s('Seal of Righteousness','No seal is active and you have not learned Seal of Command.','Extra Holy damage on every hit.',{unless='Seal of Command'})
local judge=s('Judgement','Every time it is ready, with a seal active.','Strong damage, and your seal stays up.')
local strike=s('Holy Strike','Every time it is ready.','An instant Holy hit on top of your swings.')
local wrath=s('Hammer of Wrath','The target is at 20% health or less.','Hard-hitting and ranged. It has a cast time, so begin right after a swing.')
local undead=s('Exorcism','The target is Undead or a Demon.','Strong instant Holy damage, only against these.')
local twist=s('Seal of Righteousness','You have Unsealed Wrath and three stacks from Seal of Command. Cast it just before your weapon swings.','That swing sets off the stored Command hits. Go back to Seal of Command right after. Best with a slow weapon; skip it until the basics are easy.',{talent='Unsealed Wrath',action='Swap seals for one swing: Righteousness, then Command again.'})
write(P.PALADIN[3],{
 opener=guide('Blessing, aura and seal on before the pull. Use a slow two-hander.',{
  s('Seal of the Crusader','You are questing and about to pull.','Judge it first: the target then takes more Holy damage from you.'),
  s('Judgement','You are in range.','Opens the fight while you walk in.'),command,righteous,strike},
  'On a boss, start with Seal of Command and wait for the tank.'),
 single=guide('Stay behind the target and never stop swinging. Keep one eye on your seal timer.',{command,righteous,judge,twist,wrath,strike,undead,
  s('Consecration','Every time it is ready, while your Mana lasts. When questing, only above 70% Mana.','Good steady damage on a boss. It costs a lot, so drop it first when Mana gets low.')},
  'Do not let your seal run out: without it, swings and Judgement lose their Holy damage.'),
 cleave=guide('Pull the second enemy onto the first.',{command,righteous,
  s('Consecration','Both enemies will stay in it.','Full damage on both, since it is strongest on the first 4 enemies.'),
  s('Holy Wrath','They are Undead or Demons.','Hits and stuns them for 2 seconds.'),judge,strike,wrath},
  'Keep Consecration away from sheeped or trapped enemies.'),
 group=guide('Let the tank have the pack for a few seconds first.',{
  s('Consecration','The pack is standing still.','Your main pack damage. The first 4 enemies to enter take the most.'),
  s('Holy Wrath','The pack is Undead or Demons.','Damage and a 2 second stun on all of them.'),command,righteous,strike,judge},
  'Do not follow a moving pack with Consecration. Wait until it stops.'),
 execute=guide('Starts at 20% health.',{wrath,command,righteous,judge,strike},'Do not start Hammer of Wrath if you must move in the next second.'),
 burst=guide('You have no real damage cooldown: your strength is steady hits. Your protections are under Staying alive.',{
  tip('A boss is pulled or nearly dead.','Use your trinkets and potions together with a fresh Judgement.','Vengeance builds up to 5 stacks from critical strikes, so short pauses cost you more than a late cooldown.','INV_Jewelry_Talisman_07'),
  twist,wrath,judge},
  'Do not use Divine Shield to keep hitting: you deal half damage in it.')})
write(V.PALADIN.shockadin,{opener=P.PALADIN[3].opener,
 burst=guide('Line these up while you can stay on the target.',{
  s('Divine Favor','Holy Shock is ready.','Makes that Holy Shock a critical strike.','Divine Favor'),
  s('Holy Shock','Divine Favor is active.','Your biggest burst.','Holy Shock'),judge,strike},'Do not empty your Mana on burst if your group may need a heal.'),
 single=guide('Wear spell power and stay in melee range.',{command,righteous,s('Holy Shock','Every time it is ready.','Your strongest instant spell.','Holy Shock'),judge,wrath,strike,undead},
  'Watch your Mana: Holy Shock is expensive.'),
 group=guide('Let the tank have the pack first.',{s('Consecration','The pack is standing still.','Your main pack damage.'),
  s('Holy Wrath','They are Undead or Demons.','Hits all of them.'),s('Holy Shock','The kill target is in range.','Focus damage on the one that should die first.','Holy Shock'),judge,strike},
  'Keep Consecration away from sheeped or trapped enemies.')})
local fury_=s('Righteous Fury','It must be on all the time. It lasts 30 minutes and is gone after a death.','80% more threat, and 90% more on top from Holy attacks. Without it you cannot hold anything.')
local furySeal=s('Seal of Fury','Always on while you tank. Renew it before its 30 seconds are over.','Extra Holy damage per swing, with a shield each hit also absorbs damage, and Judgement taunts the target for 3 seconds.')
local tankRight=s('Seal of Righteousness','No seal is active and you have not learned Seal of Fury.','Holy damage on each hit is threat.',{unless='Seal of Fury'})
local swiftJudge=s('Swift Judgement','Judgement is not ready and the target is safe on you, or it is running away.','A second Judgement with its own cooldown. With Seal of Fury it is a second taunt.','Swift Judgement')
local tankStrike=s('Holy Strike','Every time it is ready.','Strong Holy threat. With Iron Creed it also lowers the damage you take by 6% for 6 seconds.')
local tankCon=s('Consecration','Every time it is ready, while your Mana lasts.','Steady threat you do not have to aim.')
local holyShield=s('Holy Shield','Enemies are hitting you and it is not active.','30% more block for 4 blocks, and every block deals Holy damage.','Holy Shield')
write(P.PALADIN[2],{
 opener=guide('Righteous Fury on, shield in hand, full Mana.',{fury_,furySeal,tankRight,
  s('Holy Shield','A second before the pull.','The first blocks already build threat.','Holy Shield'),
  s('Judgement','You are in range.','Your fastest way to grab the first target.'),
  s('Consecration','The enemies have reached you.','Holds everything that stands in it.')},
  'Check Righteous Fury after every death.'),
 single=guide('Face the target and keep it turned away from your group.',{fury_,holyShield,furySeal,tankRight,judge,tankStrike,tankCon,swiftJudge,undead},
  'If another tank has the boss, switch to Seal of Righteousness: judging Seal of Fury would taunt it off them.'),
 cleave=guide('Keep both in front of you: you cannot block from behind.',{holyShield,
  s('Consecration','Both stand in it.','Threat on both.'),
  s('Hammer of the Righteous','Both are close. Needs a one-handed weapon.','Hits up to 4 enemies based on your weapon.',{requires={'Hammer of the Righteous'}}),furySeal,tankRight,judge,tankStrike,swiftJudge},
  'Use Judgement on the one your group is not hitting if it starts to turn.'),
 group=guide('You are the best at this. Pull big, but drink first.',{fury_,
  s('Consecration','The pack is on you.','Holds everything inside. Renew it as soon as it ends.'),holyShield,
  s('Hammer of the Righteous','Every time it is ready. Needs a one-handed weapon.','Hits 4 enemies at once.',{requires={'Hammer of the Righteous'}}),
  s('Holy Wrath','They are Undead or Demons.','Threat on all, plus a 2 second stun.'),furySeal,tankRight,judge,tankStrike,swiftJudge},
  'Casters stay outside Consecration. Pull them behind a corner or use Judgement on them.'),
 burst=guide("Templar's Bulwark is the one you can use and keep the enemies. Use it before the big hit.",{
  s("Templar's Bulwark",'A very dangerous hit is coming.','Absorbs damage equal to your full health for 8 seconds, and enemies stay on you.',"Templar's Bulwark"),
  holyShield,
  s('Lay on Hands','You are about to die and no heal will land in time.','A full heal, but it takes all your Mana. An empty tank is still better than a dead one.'),
  s('Divine Shield','You lose aggro. Only as a last resort or to clear stacking debuffs: cancel it at once, then Judgement with Seal of Fury.','Enemies leave you for your group while nothing can hurt you. It also halves your damage.'),
  s('Divine Protection','You lose aggro. Only when another tank can take over.','8 seconds in which nothing hurts you, but you cannot attack.')},
  "Templar's Bulwark, Divine Shield and Divine Protection share a one minute lockout (Forbearance): you get one of them.")})
for _,id in ipairs({'holyprot','retprot'}) do
 local shock=s('Holy Shock','The kill target is in range and it is ready.','A strong burst of Holy threat, and it works at range.','Holy Shock')
 write(V.PALADIN[id],{opener=P.PALADIN[2].opener,burst=P.PALADIN[2].burst,single=guide('Righteous Fury on and a shield in hand.',{fury_,furySeal,tankRight,shock,judge,tankStrike,tankCon},'You block less than a Protection paladin: keep your health topped up before big hits.'),
  group=guide('Pull smaller packs than a Protection paladin would.',{fury_,s('Consecration','The pack is on you.','Holds everything inside.'),furySeal,tankRight,shock,judge,tankStrike},
   'Do not keep Consecration going if it leaves you without Mana for the next pull.')})
end
local flash=s('Flash of Light','An ally has taken light or medium damage.','Fast and cheap. It is your normal heal.')
local holyLight=s('Holy Light','An ally is badly hurt and will survive the cast.','Your big heal. With Infusion of Light, a critical Flash of Light or Holy Shock makes the next one 1 second faster.')
local shockHeal=s('Holy Shock','Someone cannot wait for a cast, or you are moving.','Instant, but it costs a lot of Mana for what it heals.','Holy Shock')
local infusion=s('Holy Light','Infusion of Light is active and someone misses enough health to use it all.','Your big heal, 1 second faster. Do not waste it on a small wound.','Infusion of Light')
write(P.PALADIN[1],{
 opener=guide('Bless everyone, set your aura, and stay within 40 yards of the tank.',{
  s('Seal of Wisdom','Before the pull.','Judge it on the boss as your first action: everyone who hits it can get Mana back.'),
  s('Judgement','You can get within 10 yards of the boss safely.','Puts Seal of Wisdom on it for 40 seconds.'),
  s('Oath of Light','The tank does not have it.','Your heals on that ally get stronger. It lasts 5 minutes.','Oath of Light'),
  s("Light's Vigil",'Group damage is coming.','Mark a party member now and you can heal the whole party at once.',"Light's Vigil"),flash},
  'Do not wait for someone to be nearly dead before your first heal.'),
 single=guide('Watch the tank and start the next heal before the hit lands.',{shockHeal,infusion,flash,holyLight,
  s('Lay on Hands','The tank will die before any heal lands.','A full heal. It takes all your Mana.'),
  s('Cleanse','They have a harmful poison, disease or magic effect.','Removing it is often better than healing through it.')},
  'Do not use Holy Light on someone missing only a little health.'),
 cleave=guide('Decide who will die first and heal that one.',{shockHeal,
  s('Holy Light','The more endangered one is badly hurt.','One big heal, then look at the other.'),
  s('Flash of Light','Neither is in danger of dying.','Go back and forth between them.')},
  'Do not switch targets halfway through a cast that will save someone.'),
 group=guide('You have no classic group heal, so set up your party heal early.',{
  s("Light's Vigil",'The party is about to take damage and has no mark.','Your next Holy Shock on that ally heals the whole party.',"Light's Vigil"),
  s('Holy Shock','The marked ally\'s party is hurt.','Heals all of them and has no cooldown on the mark.',{talent='Holy Shock',requires={"Light's Vigil"}}),
  s('Holy Light','Someone is still in danger.','Save the lowest one first.'),flash},
  'Do not use the mark for one lightly hurt player.'),
 burst=guide('For the moment when several heals are needed at once.',{
  s('Divine Favor','The next heal has to be big.','Makes your next Flash of Light, Holy Light or Holy Shock a critical heal.','Divine Favor'),
  s('Holy Light','Divine Favor is active.','Gets the most out of it.'),
  s('Voice of Truth','You are about to be interrupted or silenced.','6 seconds in which nothing stops your casts.'),
  s('Blessing of Protection','An enemy is beating on a healer or caster.','10 seconds of safety from physical hits. Never on the tank.')},
  'Do not hold Divine Favor all fight. Use it on the first real scare.')})

---------------------------------------------------------------- HUNTER
local mark=s("Hunter's Mark",'The target will live more than a few seconds.','More ranged attack power against it for every hunter in the group.')
local sting=s('Serpent Sting','It is missing, the target will live 15 seconds and you have over 30% Mana.','Good damage for one button.')
local aimed=s('Aimed Shot','Every time it is ready. Begin right after an Auto Shot.','Your hardest shot. It shares its cooldown with Multi-Shot, so use it on a single target.')
local multi=s('Multi-Shot','Every time it is ready and three enemies are close together.','Hits 3 targets. Do not use Aimed Shot here: they share a cooldown.')
local arcane=s('Arcane Shot','Aimed Shot is at least 2 seconds away and you have over 30% Mana.','Instant, so it is also your shot on the move.')
local hawk=s('Summon Hawk','Every time it is ready and the target will live a while.','A hawk attacks for 18 seconds and two can be out at once. It shares its cooldown with Arcane Shot and is better on lasting targets.','Summon Hawk')
local volley=s('Volley','Four or more enemies are close together and will stay there.','Strong damage on everything in the circle for 6 seconds. It has a 30 second cooldown.')
local fireTrap=s('Explosive Trap','You can step in safely and no one needs a Freezing Trap.','Burns the whole pack for 20 seconds. Traps share a cooldown.')
local rapid=s('Rapid Fire','Aimed Shot is about to be ready and you can stand still.','40% faster attacks for 15 seconds.')
local hunterOpen='Aspect of the Hawk on, standing at long range.'
local pull=s('Aimed Shot','The tank has the target, or you are pulling for yourself.','The best start, because you are standing still anyway.')
local tooClose='If the enemy is on you, do not stand and shoot. Slow it, step back, or let the pet or tank take it.'
local tooCloseNoPet='If the enemy is on you, do not stand and shoot. Slow it, step back, or let the tank take it.'
write(P.HUNTER[1],{
 opener=guide(hunterOpen..' Pet out and happy. Send the pet first so it holds the target.',{mark,pull,sting,hawk,arcane},'Give your pet 2 or 3 seconds before you shoot when you are alone.'),
 single=guide('Keep Auto Shot going. Your pet is a big part of your damage, so keep it alive and on your target.',{mark,sting,aimed,hawk,arcane,
  s('Mend Pet','Your pet is under half health and still being hit.','A dead pet costs you more than the pause.')},tooClose),
 cleave=guide('Pet on the kill target. Make sure a third enemy is not sheeped.',{mark,multi,hawk,sting,
  s('Serpent Sting','The second enemy will also live 15 seconds.','Put one on each.')},'Multi-Shot can hit a sheeped or trapped enemy. Check before you press it.'),
 group=guide('Let the tank gather them. Stand where all of them are in range.',{fireTrap,volley,multi,hawk,arcane},'Stop shooting if the pack turns to you, and use Feign Death.'),
 burst=guide('Use these when the pet is on the target and can stay there.',{
  s('Bestial Wrath','Your pet has reached the target.','The pet deals 50% more damage for 18 seconds and cannot be controlled.','Bestial Wrath'),rapid,
  s('Intimidation','You need a stun or your pet needs threat.','A 3 second stun on the next bite.','Intimidation')},
  'Do not use Bestial Wrath while the pet is still running.')})
write(P.HUNTER[2],{
 opener=guide(hunterOpen..' Trueshot Aura active.',{mark,pull,sting,s('Rapid Fire','Aimed Shot is almost ready again.','Speeds up your strongest seconds.')},'On a boss, wait until the tank has it. Your first shot is your biggest threat.'),
 single=guide('Stand still and let Auto Shot run. Move only between shots.',{mark,aimed,sting,
  s('Sniper Shot','Aimed Shot is at least a second away and your Mana will last the fight.','A heavy extra shot. It is the first thing to drop when Mana is short.','Sniper Shot'),arcane},tooCloseNoPet),
 cleave=guide('Make sure nothing nearby is sheeped or trapped.',{mark,multi,sting,s('Serpent Sting','The second enemy will also live 15 seconds.','Put one on each. A stung enemy that dies also triggers Rapid Killing.'),arcane},'Multi-Shot can break crowd control.'),
 group=guide('Stand back so you see the whole pack.',{fireTrap,
  s('Volley','Three or more enemies are close together and will stay there.','Your best pack damage. It has a 30 second cooldown.'),multi,
  s('Arcane Shot','You are moving or finishing one off.','Instant.')},'Volley can draw the whole pack to you. Give the tank a few seconds.'),
 burst=guide('Stand still for the full 15 seconds.',{rapid,
  s('Aimed Shot','Rapid Fire is active.','Get as many Aimed Shots into the window as you can.'),
  tip('Rapid Killing is active.','Use your hardest shot next.','It makes the next shot 20% stronger, so do not spend it on Arcane Shot.','Ability_Hunter_RapidKilling')},
  'Do not start Rapid Fire just before you have to run.')})
local raptor=s('Raptor Strike','Every time it is ready.','It rides on your next swing. Keep it going all the time.')
local mongoose=s('Mongoose Bite','It lights up after you dodge, or from Expose Prey on a marked target.','Strong and free of your other timers. Use it at once.')
local kick=s('Strider Kick','Every time it is ready.','A full weapon hit, and you run faster for 3 seconds.','Strider Kick')
write(P.HUNTER[3],{
 opener=guide('Aspect of the Beast on for melee. Set a trap where the enemy will arrive.',{
  s('Immolation Trap','You are pulling for yourself.','The enemy walks into it on the way to you.'),mark,
  s('Serpent Sting','You are still at range.','Put it on before you run in.'),
  s('Aimed Shot','You have time for one shot.','A strong hit before melee.'),raptor},
  'Do not stay at medium range, where you can neither shoot nor hit.'),
 single=guide('Fight in melee with your best two-hander.',{mark,mongoose,raptor,kick,
  s('Counterattack','It lights up after you parry.','A strong extra hit that also holds the enemy in place.','Counterattack'),
  s('Summon Hawk','You have learned it and the target will live a while.','Damage that keeps going while you fight.','Summon Hawk'),
  s('Immolation Trap','No one needs a Freezing Trap.','Works in combat too: drop it at your feet.'),
  s('Serpent Sting','Strider Kick carried you out of melee and it is missing.','One quick Sting, then go back in.',{requires={'Strider Kick'}}),
  s('Wing Clip','Everything else is on cooldown.','A cheap extra hit, and a slow.')},
  'Do not leave melee just to shoot. You lose more swings than you gain.'),
 cleave=guide('Stand so both are in front of you.',{mark,s('Explosive Trap','Both will stay near it.','Burns both for 20 seconds.'),mongoose,raptor,kick,
  s('Multi-Shot','You are at range anyway.','Hits both before you go in.')},'Do not Multi-Shot next to a sheeped enemy.'),
 group=guide('Trap first, then fight on top of it.',{fireTrap,mongoose,kick,raptor,
  s('Volley','You cannot safely be in melee.','Step back and rain on them from range.')},'You wear mail, not a shield. Leave melee if the pack turns to you.'),
 burst=guide('Works in melee as well.',{s('Rapid Fire','You will be in melee for the next 15 seconds.','It speeds up melee attacks too.'),raptor,kick,
  s('Deterrence','The enemy is on you.','25% more dodge and parry, and each dodge opens Mongoose Bite.','Deterrence')},'Do not use it while running to the target.')})
-- A ranged Survival hunter has no Strider Kick: the profile's `ranged` list replaces the melee one (Core/SpecScenarios).
local ranged={};for key,value in pairs(P.HUNTER[3]) do ranged[key]=value end
write(ranged,{
 opener=guide(hunterOpen,{mark,pull,sting,arcane},'On a boss, wait until the tank has it.'),
 single=guide('Stand still and let Auto Shot run.',{mark,aimed,sting,arcane,
  s('Raptor Strike','You can step in between two shots and it is ready.','Top Survival hunters weave melee hits in. Learn it once the shots are easy.'),
  s('Mongoose Bite','You are in melee and it lights up, from a dodge or Expose Prey.','Strong and free of your other timers. It does not stack, so use it at once.')},tooCloseNoPet),
 cleave=guide('Make sure nothing nearby is sheeped or trapped.',{mark,multi,sting,s('Serpent Sting','The second enemy will also live 15 seconds.','Put one on each.'),arcane},'Multi-Shot can break crowd control.'),
 group=guide('Your traps hit harder than those of other hunters.',{fireTrap,s('Volley','Three or more enemies are close together.','Your best damage from range.'),multi,arcane},'Give the tank a few seconds before Volley.'),
 burst=guide('Stand still for the full 15 seconds.',{rapid,s('Aimed Shot','Rapid Fire is active.','Your hardest shot, more often.')},'Do not start it just before you have to run.')})
P.HUNTER[3].ranged=ranged

---------------------------------------------------------------- ROGUE
local slice=s('Slice and Dice','It is not running, or it ends in under 3 seconds.','30% faster attacks, more poison and more Energy effects. Even 1 combo point is worth it to get it going.')
local evis=s('Eviscerate','You have 4 or 5 combo points and Slice and Dice is safe.','Your damage finisher. More points hit much harder.')
local shank=s('Shank','You are at 75 Energy or less.','A weapon hit that gives 25 Energy back. It never misses. Above 75 you would waste some.',{unless='Flash of Steel'})
local shankFlash=s('Shank','You are at 60 Energy or less.','A weapon hit that gives 40 Energy back. It never misses. Above 60 you would waste some.','Flash of Steel')
local rogueRest='Poison on both weapons. Stay behind the target.'
local flurry=s('Blade Flurry','Two or more enemies are close.','20% faster, and every attack also hits a second enemy for 15 seconds.','Blade Flurry')
local noControl='Do not hit an enemy that is sapped, blinded or sheeped.'
local finish=guide('When the target has only a few seconds left.',{
 s('Eviscerate','The target dies soon and you have any combo points.','Points left on a dead target are lost.'),
 s('Slice and Dice','Another enemy is next and Slice and Dice is about to end.','Take the speed with you to the next one.')},
 'Do not start Rupture on something about to die.')
write(P.ROGUE[1],{
 opener=guide('Stealth, behind the target, poisons on.',{
  s('Ambush','You are stealthed behind it with a dagger.','Your biggest single hit.'),
  s('Garrote','You cannot Ambush.','A long bleed from stealth.'),
  s('Mutilate','You have opened.','2 combo points right away.','Mutilate'),slice},'On a boss, let the tank get a few hits in first.'),
 single=guide(rogueRest..' Mutilate hits 50% harder on a poisoned target.',{slice,
  s('Cold Blood','Slice and Dice is running and Eviscerate is next.','Makes that hit critical.','Cold Blood'),evis,shank,shankFlash,
  s('Mutilate','You have 3 combo points or fewer.','2 points per use, more with Seal Fate.','Mutilate'),
  s('Backstab','You have not learned Mutilate and stand behind the target with a dagger.','The stronger builder with a dagger.',{unless='Mutilate'}),
  s('Sinister Strike','None of the others is possible.','Works from any side with any weapon.')},
  'Never use Eviscerate if it means Slice and Dice runs out.'),
 cleave=guide('Kill one, then the other. You have no real two-target attack.',{slice,evis,shank,shankFlash,
  s('Mutilate','You need combo points.','Stay on the kill target.','Mutilate'),
  s('Rupture','The second enemy will live a while and your points would be wasted.','It keeps bleeding while you go back.')},noControl),
 group=guide('Focus the target the tank marks. Your job is to kill fast, not to hit all.',{slice,evis,s('Mutilate','You need combo points.','Poison also lands on it.','Mutilate'),
  s('Kidney Shot','A dangerous enemy must stop attacking.','Up to 6 seconds of stun is worth more than a finisher here.'),shank,shankFlash},noControl),
 execute=finish,
 burst=guide('Get Slice and Dice up first.',{slice,
  s('Cold Blood','You have 5 combo points.','A sure critical Eviscerate.','Cold Blood'),
  s('Vanish','You have threat, or the target will live 18 seconds and has no Garrote.','Drops you out of the fight and gives you another Garrote or Ambush.')},'Do not use cooldowns while you run to the target.')})
write(P.ROGUE[2],{
 opener=guide('Stealth, behind the target, poisons on.',{
  s('Cheap Shot','You are alone and it can be stunned.','4 seconds of peace and 2 combo points.'),
  s('Garrote','You are behind a boss.','A long bleed that does not need a dagger.'),
  s('Sinister Strike','You need the first point.','Get Slice and Dice going quickly.'),slice},'On a boss, let the tank get a few hits in first.'),
 single=guide(rogueRest..' A slow weapon in the main hand.',{slice,
  s('Eviscerate','You have 5 combo points and Slice and Dice is safe.','Your damage finisher.'),shank,shankFlash,
  s('Backstab','You use a dagger and stand behind the target.','Better than Sinister Strike with daggers.'),
  s('Sinister Strike','You need combo points.','Your builder with swords, maces, axes or fists.'),
  s('Riposte','It lights up after you parry.','A strong hit that also disarms.','Riposte')},
  'Never let Slice and Dice run out to get in an Eviscerate.'),
 cleave=guide('This is what you are best at.',{slice,flurry,
  s('Eviscerate','You have 5 combo points.','With Blade Flurry it hits both.'),shank,shankFlash,s('Sinister Strike','You need combo points.','Also hits both during Blade Flurry.')},noControl),
 group=guide('Slice and Dice first, then Blade Flurry.',{slice,flurry,
  s('Adrenaline Rush','Blade Flurry is running.','Twice the Energy while every hit counts twice.','Adrenaline Rush'),
  s('Eviscerate','You have 5 combo points.','Hits a second enemy too.'),shank,shankFlash,s('Sinister Strike','You need combo points.','Your builder.')},
  'You are not a tank. Use Evasion or Feint if the pack turns to you.'),
 execute=finish,
 burst=guide('Get Slice and Dice up, then use both together.',{slice,
  s('Adrenaline Rush','Your Energy is under 60.','Double Energy for 15 seconds. With a full bar you would waste it.','Adrenaline Rush'),
  s('Blade Flurry','Any target, but two is best.','20% faster attacks even against one enemy.','Blade Flurry'),
  s('Cold Blood','You have 5 combo points.','A sure critical Eviscerate.','Cold Blood'),
  s('Vanish','The target will live 18 seconds and has no Garrote.','Lets you use Garrote again in the middle of the fight.')},'Do not start them if you must leave melee soon.')})
local subSlice=s('Slice and Dice','Rupture is running, Death Mark is not ready, and you have points to spend.','30% faster attacks. Most top Subtlety rogues rarely use it: their points go to Rupture and Death Mark.')
local mark6=s('Death Mark','You have 5 combo points, your bleeds are on, and the target will live over 6 seconds.','Stores the damage you deal and releases it after 6 seconds. Garrote and Rupture count twice.','Death Mark')
local rupture=s('Rupture','It is not running, you have 3 or more combo points, and the target will live 8 seconds.','Your bleeds are a big part of your damage, and Hemorrhage makes them 40% stronger.')
write(P.ROGUE[3],{
 opener=guide('Stealth, behind the target, poisons on.',{
  s('Premeditation','You are stealthed and in range.','2 free combo points.','Premeditation'),
  s('Garrote','You are behind it, with any weapon.','A long bleed that Death Mark counts twice.'),
  s('Ambush','You use a dagger and want one big hit.','Best on short fights.'),
  s('Hemorrhage','You are visible now.','Makes your bleeds stronger.','Hemorrhage'),rupture,mark6},'On a boss, let the tank get a few hits in first.'),
 single=guide(rogueRest..' Keep Garrote, Rupture and Hemorrhage on the target, then spend points on Death Mark.',{rupture,mark6,
  s('Ghostly Strike','Hemorrhage is on the target and you have fewer than 5 points.','A strong hit, and for 7 seconds Ambush and Garrote work without stealth.','Ghostly Strike'),
  s('Garrote','Ghostly Strike or Vanish lets you use it and the old one has ended.','Keeps the second bleed going.'),shank,shankFlash,subSlice,evis,
  s('Hemorrhage','You need combo points.','Your builder.','Hemorrhage'),s('Sinister Strike','You have not learned Hemorrhage.','Your builder until then.',{unless='Hemorrhage'})},
  'Do not renew Rupture early: you throw away what is left of it.'),
 cleave=guide('Bleed both, then kill one.',{rupture,
  s('Rupture','The second enemy will live 8 seconds or more.','Leave it bleeding and go back.'),
  mark6,s('Hemorrhage','You need combo points.','Your builder.','Hemorrhage'),shank,shankFlash,evis},noControl),
 group=guide('Pick the most dangerous enemy and take it out.',{s('Kidney Shot','A dangerous enemy must stop.','Up to 6 seconds of stun.'),rupture,mark6,evis,
  s('Hemorrhage','You need combo points.','Your builder.','Hemorrhage'),shank,shankFlash},noControl),
 execute=finish,
 burst=guide('Bleeds on first, then Death Mark, then hit as hard as you can for 6 seconds.',{rupture,mark6,
  s('Vanish','You have 60 Energy and at most 1 combo point.','Lets you Ambush or Garrote again.'),
  s('Premeditation','You are stealthed after Vanish.','2 free points.','Premeditation'),
  s('Preparation','Vanish and your defences are used.','Resets them all.','Preparation')},'Do not Vanish with full combo points.')})

---------------------------------------------------------------- PRIEST
local shield=s('Power Word: Shield','The ally is about to take damage and can be shielded again.','Prevents damage instead of healing it, and hits cannot slow casts while it holds. One per target every 15 seconds.')
local penHeal=s('Penance','Someone needs healing quickly.','Heals at once and twice more over 2 seconds.','Penance')
local renew=s('Renew','An ally takes light but steady damage, or you are moving.','Instant and cheap over 15 seconds.')
local flashHeal=s('Flash Heal','Someone will die before a slow heal lands.','Fast but expensive.')
local great=s('Greater Heal','An ally is badly hurt and will survive the cast.','Your biggest heal for the Mana.')
local heal=s('Heal','An ally is moderately hurt and safe for now.','Cheap. Use it when there is time.')
local poh=s('Prayer of Healing','Three or more in the same party are hurt.','Heals the whole party. Stand still for the cast.')
local mend=s('Prayer of Mending','Every time it is ready, usually on the tank.','Heals when they are hit and jumps on, up to 5 times.','Prayer of Mending')
local priestOut='Do not heal someone who is nearly full. You will need that Mana later.'
local healOpen='Fortitude and Spirit on everyone, Inner Fire on yourself, full Mana.'
local innerFocus=s('Inner Focus','Your next heal is a big one.','That heal is free and more likely to be critical.','Inner Focus')
write(P.PRIEST[1],{
 opener=guide(healOpen,{mend,s('Power Word: Shield','The tank has taken the first hit.','A shield before it can cost a warrior or bear tank their first Rage.'),penHeal,
  s('Renew','The tank has the enemies.','Earlier, its healing can turn them to you.')},'Do not put Renew on before the pull.'),
 single=guide('Shield before the damage, Penance after it.',{shield,penHeal,flashHeal,great,mend,renew,heal},priestOut),
 cleave=guide('Shield the one who will be hit next. Heal the one who already was.',{shield,penHeal,flashHeal,s('Binding Heal','You and one ally are both hurt.','Heals both with one cast.'),renew},'Do not forget yourself.'),
 group=guide('Shield people before the group damage lands if you see it coming.',{poh,shield,mend,penHeal,
  s('Holy Nova','Everyone is close to you and you must move.','Instant, but it reaches only 10 yards.','Holy Nova'),renew},priestOut),
 burst=guide('Use these early in the dangerous part, not at its end.',{
  s('Power Infusion','A caster or healer is about to do their most.','20% more spell damage and healing for 15 seconds.','Power Infusion'),innerFocus,
  s('Desperate Prayer','You are about to die.','An instant heal on yourself.')},'Do not give Power Infusion to a warrior or rogue: it only helps spells.')})
write(P.PRIEST[2],{
 opener=guide(healOpen,{mend,s('Contingency Plan','The tank may drop low suddenly.','A safety net: it shields and heals at 35% health.'),
  s('Renew','The tank has the enemies.','Earlier, its healing can turn them to you.'),great},'Stand far enough back that enemies do not reach you.'),
 single=guide('Start a Greater Heal before the tank is low. Cancel it if the damage does not come.',{
  s('Divine Grace','The ally is below half health and in danger.','An instant big heal that also lets you shield them again.'),
  flashHeal,mend,great,renew,heal,shield},priestOut),
 cleave=guide('Renew on both, then big heals on the lower one.',{renew,mend,flashHeal,great,s('Binding Heal','You and one ally are both hurt.','Heals both with one cast.')},priestOut),
 group=guide('Know which party each person is in. Your prayers heal one party.',{poh,mend,
  s('Holy Nova','Everyone is close to you and you must move.','Instant, but it reaches only 10 yards.','Holy Nova'),renew,flashHeal},'Do not start Prayer of Healing if one person will die during it. Save that one first.'),
 burst=guide('For the hardest part of the fight.',{innerFocus,s('Prayer of Healing','Inner Focus is active and the party is hurt.','Your most expensive heal, for free.'),
  s('Lightwell','Before a long fight.','Others can click it to heal themselves.'),s('Desperate Prayer','You are about to die.','An instant heal on yourself.')},'Do not save Inner Focus for an emergency that never comes.')})
local swp=s('Shadow Word: Pain','It is missing and the target will live 10 seconds.','Cheap damage that keeps going while you cast. Let it run out before you renew it.')
local plague=s('Devouring Plague','It is missing and the target will live long enough.','Strong damage over 24 seconds, and it heals you.')
local blast=s('Mind Blast','Every time it is ready.','Your hardest direct hit. It draws a lot of threat.')
local death=s('Shadow Word: Death','Every time it is ready, if you can spare the health.','Instant damage. If the target survives, you lose 30% of your health.')
local flay=s('Mind Flay','Everything else is running or not ready.','Your filler, and it slows. Let it finish: with Improved Mind Flay each tick hits harder than the last.','Mind Flay')
local embrace=s('Vampiric Embrace','Your party is taking damage.','Heals your party for 10% of your Shadow damage for 30 seconds. You get twice as much.','Vampiric Embrace')
write(P.PRIEST[3],{
 opener=guide('Shadowform on. Start your cast so it lands just after the tank hits.',{
  s('Shadowform','You are not in it.','10% more Shadow damage and half the Mana cost.','Shadowform'),blast,swp,plague,embrace,flay},'Do not lead with Mind Blast before the tank has a few hits in. Its threat is high.'),
 single=guide('Shadowform on. Shadow Weaving builds to 5 stacks as you go, so stay on one target.',{swp,plague,blast,death,embrace,flay,
  s('Smite','You have not learned Mind Flay.','Your filler until then.',{unless='Mind Flay'}),wand},'Do not cut Mind Flay short to renew a spell that still has time left.'),
 cleave=guide('Keep Shadow Word: Pain on both. Do the rest on one.',{swp,s('Shadow Word: Pain','The second enemy will live 10 seconds or more.','Put it on both.'),blast,
  s('Devouring Plague','You have Devouring Contagion: put it on the enemy that dies first.','When that one dies it jumps to 2 others nearby.','Devouring Contagion'),plague,death,flay},'Do not switch your main target often: your stacks are on the old one.'),
 group=guide('You are a damage-over-time caster. Spread it, then focus.',{
  s('Shadow Word: Pain','Each enemy that will live 10 seconds or more.','Go through the pack one by one. This is most of your damage here.'),
  s('Mind Blast','The tank has had 5 seconds with the pack.','On the kill target.'),flay,embrace},'If the pack dies in a few seconds, skip the spreading and just use Mind Blast and Mind Flay.'),
 execute=guide('When the target has a few seconds left.',{
  s('Shadow Word: Death','It will kill the target.','No backlash if the target dies.'),blast,flay},'Do not renew damage over time on a dying target.'),
 burst=guide('You have few cooldowns: keep the spells rolling.',{innerFocus,plague,blast,s('Fade','The enemy looks at you.','Lowers your threat for 10 seconds so the tank can take over.')},FEAR)})
local holyFire=s('Holy Fire','It is missing or about to end.','Direct damage and a burn. It can also make your next Holy Nova free.')
local penHit=s('Penance','Every time it is ready.','Strong damage in 2 seconds. Keep it for healing if your group is in trouble.','Penance')
local smite=s('Smite','The others are running or not ready.','Your filler. Use a lower rank when Mana is under 20%.')
local smiter={
 opener=guide('Full Mana, long range.',{s('Holy Fire','The tank is about to pull. It takes a few seconds to cast.','Lands right after the pull.'),penHit,swp,smite},'Do not let the first hit land before the tank has touched the target.'),
 single=guide('Stand still as much as you can.',{holyFire,innerFocus,penHit,swp,smite,wand},'Do not cast damage while someone in your group is about to die: you can heal too.'),
 cleave=guide('Burns on both, Smite on one.',{holyFire,s('Shadow Word: Pain','Each of the two that will live 10 seconds.','Put it on both.'),penHit,smite},'Do not switch your main target often.'),
 group=guide('Decide whether it is safe to stand next to the pack.',{
  s('Holy Nova','Three or more enemies are within 10 yards and the tank holds them.','Hits all of them, heals your party and causes no threat.','Holy Nova'),
  s('Shadow Word: Pain','Enemies that will live 10 seconds or more.','Spread it if you stay at range.'),holyFire,
  s('Mind Blast','The tank has had 5 seconds with the pack.','On the kill target.'),smite},'Holy Nova drains Mana quickly. Stop before you cannot heal.'),
 burst=guide('Line these up while you can stand still.',{s('Power Infusion','You will stand still for 15 seconds.','20% more spell damage.','Power Infusion'),innerFocus,penHit,smite},FEAR)}
write(A.disciplineDamage,smiter);write(V.PRIEST.holysmite,smiter)

---------------------------------------------------------------- SHAMAN
local flame=s('Flame Shock','It is missing and the target will live 9 seconds.','Good damage at once and over time. All shocks share one cooldown.')
local bolt=s('Lightning Bolt','Nothing above is possible.','Your filler. Most of your casts will be this.')
local searing=s('Searing Totem','One target, and no fire totem is out.','Shoots by itself for 55 seconds.')
local magma=s('Magma Totem','Two or more enemies will stay within 8 yards of it.','Hurts all of them every 2 seconds.')
local nova=s('Fire Nova','Your fire totem is standing next to the enemies.','Instant damage around the totem, up to 10 yards.',{requiresAny={'Magma Totem','Searing Totem'}})
local soe=s('Strength of Earth Totem','There is no earth totem out and someone fights in melee.','Strength for the group. It lasts 5 minutes.')
local interruptNote='Keep Earth Shock free if you are the one who interrupts.'
write(P.SHAMAN[1],{
 opener=guide('Totems down where the fight will be. Water Shield or Lightning Shield on.',{searing,
  s('Lightning Bolt','The tank is about to pull.','Cast early so it lands right after the first hit.'),flame,
  s('Lightning Mastery','The tank has the target.','15 seconds of faster Lightning Bolts and no Chain Lightning cooldown.','Lightning Mastery'),bolt},'Do not put a Magma Totem next to enemies that are not yet in the fight.'),
 single=guide('Stand still, within reach of your totem\'s target (20 yards).',{searing,flame,
  s('Chain Lightning','Clearcasting is active, or your Mana will last the fight.','More damage than Lightning Bolt for much more Mana. Leave it out on a long fight.'),bolt,wand},interruptNote),
 cleave=guide('Drop the totem between them.',{magma,flame,s('Chain Lightning','Every time it is ready.','Hits both, the second for 30% less.'),nova,bolt},'Chain Lightning can jump to a sheeped enemy. Check first.'),
 group=guide('Walk in, drop the totem at the tank\'s feet, then walk out.',{magma,
  s('Chain Lightning','Every time it is ready.','Hits 3 enemies.'),nova,flame,bolt},'Your totem dies to a single hit: put it down again if it is gone.'),
 burst=guide('For when you can stand still for 15 seconds.',{
  s('Lightning Mastery','Use it early so it comes back.','Faster Lightning Bolt and no Chain Lightning cooldown.','Lightning Mastery'),
  s('Chain Lightning','Lightning Mastery is active and there are two or more targets.','Cast it back to back.'),
  s('Lightning Bolt','Lightning Mastery is active on one target.','Half a second faster.')},'Watch your Mana: Chain Lightning over and over empties you fast.')})
local storm=s('Stormstrike','Every time it is ready.','100% weapon damage, and your next Lightning Bolt, Chain Lightning or Earth Shock on that target deals 20% more.','Stormstrike')
local earth=s('Earth Shock','Flame Shock is already running.','Best right after Stormstrike, for the 20% bonus. It draws a lot of threat.')
local maelstrom=s('Lightning Bolt','You have 5 stacks of Maelstrom Weapon.','At 5 stacks it is instant and free. With fewer it costs you weapon swings.','Maelstrom Weapon')
local lshield=s('Lightning Shield','It is missing and you are being hit.','Hurts attackers. Lasts 10 minutes or 3 hits.')
local enhStart='Windfury on your weapons. Totems down where you will fight.'
write(P.SHAMAN[2],{
 opener=guide(enhStart,{soe,s('Grace of Air Totem','Your group fights in melee and has no better air totem.','Agility for the group.'),
  s('Magma Totem','The target will stay in one place.','Also lets you use Fire Nova.'),lshield,
  s('Flame Shock','You run in.','Instant, so it costs you nothing on the way.'),storm},'Do not use Earth Shock in the first seconds: its threat is high.'),
 single=guide('Stay behind the target and never stop swinging.',{soe,storm,maelstrom,flame,earth,
  s('Fire Nova','Every time it is ready and your fire totem is beside the target, while your Mana lasts.','Top players press it as often as Stormstrike. Drop it first when Mana runs low.',{requiresAny={'Magma Totem','Searing Totem'}}),
  s('Magma Totem','You have no fire totem and the target will live 20 seconds.','It hits a single target as well.'),
  s('Searing Totem','The target moves around, or you have not learned Magma Totem.','Shoots by itself up to 20 yards.'),lshield},interruptNote),
 cleave=guide('Bring both next to your fire totem.',{magma,storm,flame,nova,earth,maelstrom},'Do not cast Chain Lightning by hand: it costs you weapon swings.'),
 group=guide('Totem first, in the middle of the pack.',{magma,
  s('Fire Nova','Every time it is ready with 3 or more enemies.','Your main pack damage.',{requiresAny={'Magma Totem','Searing Totem'}}),storm,flame,maelstrom,earth},'Do not run ahead of the tank to place a totem.'),
 burst=guide('Use it once you are in melee.',{
  s('Rage of the Farseer','You can stay in melee for 25 seconds.','30% faster attacks, so more Windfury and Maelstrom too.','Rage of the Farseer'),storm,maelstrom,earth},'Do not start it while running to the target.')})
write(V.SHAMAN.elehance,{opener=P.SHAMAN[2].opener,burst=P.SHAMAN[2].burst,
 cleave=guide('Bring both next to your fire totem.',{magma,storm,flame,nova,s('Chain Lightning','You are out of melee reach.','Hits both, the second for 30% less.'),earth},'Chain Lightning can jump to a sheeped enemy. Check first.'),
 single=guide(enhStart,{soe,storm,flame,earth,
  s('Lightning Bolt','You have just swung and have time before the next swing.','Weave it between hits.'),
  s('Magma Totem','You have no fire totem out.','Also lets you use Fire Nova.'),nova},interruptNote),
 group=guide('Totem first, in the middle of the pack.',{magma,nova,s('Chain Lightning','You cannot be in melee.','Hits 3 enemies from range.'),storm,flame},'Do not run ahead of the tank to place a totem.')})
local riptide=s('Riptide','The ally does not have it and will take more damage.','Heals over 15 seconds, and makes your Chain Heal on that ally 50% stronger.','Riptide')
local chain=s('Chain Heal','Two or more hurt allies stand close together.','Heals 3 people. Aim it at someone with Riptide.')
local lesser=s('Lesser Healing Wave','Someone will die before Healing Wave lands.','Fast but costs more Mana.')
local wave=s('Healing Wave','An ally is badly hurt and will survive the cast.','Your biggest single heal.')
local swift=s("Nature's Swiftness",'Someone is about to die.','Makes your next heal instant. Follow it with Healing Wave.',"Nature's Swiftness")
write(P.SHAMAN[3],{
 opener=guide('Water Shield on, totems down, full Mana.',{
  s('Water Shield','It is missing.','Gives you Mana when it is used up.'),soe,
  s('Mana Spring Totem','Your party has Mana users.','Steady Mana for the party. Or Healing Stream if nobody needs it.'),riptide,wave},'Put totems where the group will stay, not where you stand now.'),
 single=guide('Riptide first, then the heal that fits the time you have.',{riptide,lesser,wave,
  s('Chain Heal','Others near the tank are hurt too.','Heals the tank and the ones around it.')},'Do not use Lesser Healing Wave as your normal heal: you will run dry.'),
 cleave=guide('See if they stand close enough for Chain Heal to jump.',{riptide,chain,lesser,wave},'Chain Heal on a party member only jumps within that party.'),
 group=guide('Chain Heal is what you are best at.',{
  s('Riptide','The ally you will aim Chain Heal at.','Makes it 50% stronger.','Riptide'),chain,lesser,
  s('Healing Stream Totem','The damage is light but steady.','A little healing for the whole party with no casting.')},'Do not chase one low ally with Chain Heal: use a single heal on that one.'),
 burst=guide('For the moment it goes wrong.',{swift,s('Healing Wave',"Nature's Swiftness is active.",'A big instant heal.'),
  s('Mana Tide Totem','You and other Mana users are under about 70% Mana.','290 Mana every 3 seconds for 12 seconds. Use it early enough to need it.','Mana Tide Totem'),
  s('Earth Shock','An enemy is casting something dangerous.','Stopping the cast is cheaper than healing it.')},"Do not hold Nature's Swiftness all evening.")})

---------------------------------------------------------------- MAGE
local evo=s('Evocation','Mana is under 15 to 20% and the fight lasts at least 20 seconds more.','Gives back a lot of Mana in 8 seconds. Do it when you do not have to move.')
local missiles=s('Arcane Missiles','Missile Barrage is active.','Half the channel time for the same damage. Use it before it runs out.','Missile Barrage')
local pyro3=s('Pyroblast','Heating Up has 3 stacks.','75% faster cast. This is what your critical strikes are for.','Heating Up')
local mageGroup='Stand at range until the tank has the pack.'
local sheep='Do not hit a sheeped enemy with area spells.'
local explosion=s('Arcane Explosion','Three or more enemies are within 10 yards and the tank holds them.','Instant, so you can cast while moving. Your armor is cloth: be ready to leave.')
local blizzard=s('Blizzard','You must stay at range from the pack.','Damage over 8 seconds in one place. Moving stops it.')
local fstrike=s('Flamestrike','The pack will stay there for 8 seconds and none is burning.','A hit and a burn. Only one can be active, so do not cast it again early.')
write(P.MAGE[1],{
 opener=guide('Arcane Intellect and Mage Armor on, full Mana.',{
  s('Arcane Blast','The tank is about to pull.','Starts your stacks.'),
  s('Arcane Power','You have 2 or more stacks.','30% more damage for 15 seconds, at 30% more Mana.','Arcane Power'),missiles},'Do not open with everything before the tank has threat.'),
 single=guide('Arcane Blast gets stronger and dearer with each stack, up to 4. Arcane Missiles is where you let go.',{pyro3,
  s('Arcane Wrath','Every time it is ready.','Grows with your maximum Mana.','Arcane Wrath'),missiles,
  s('Arcane Missiles','You have 4 stacks, or 3 stacks and less than 70% Mana.','Lets the stacks run out so the next Arcane Blast is cheap again.'),
  s('Fire Blast','It is ready and you are moving, or you want the extra hit.','Instant.'),evo,
  s('Arcane Blast','None of the above.','Builds stacks. Each one adds spell damage, and the cost of one more cast.'),
  s('Frostbolt','You have not learned Arcane Blast, or Mana is short.','A cheaper filler.'),wand},
  'Do not sit at 4 stacks and keep casting Arcane Blast: you will be empty in under a minute.'),
 cleave=guide('Two targets are not enough for area spells. Burn one down.',{pyro3,s('Arcane Wrath','Every time it is ready.','Strong single hit.','Arcane Wrath'),missiles,
  s('Fire Blast','It is ready.','Instant.'),s('Arcane Blast','None of the above.','Same as on one target.'),
  s('Cone of Cold','Both are in front of you and close.','Hits both and slows them.')},sheep),
 group=guide(mageGroup,{s('Flamestrike','The pack will stay there for 8 seconds.','Cast it once as the pack settles.'),
  s('Cone of Cold','You are close and it is ready.','A strong instant hit in front of you.'),explosion,blizzard,evo},sheep),
 burst=guide('Build stacks first, then use everything.',{
  s('Arcane Power','You have 2 or more Arcane Blast stacks and Mana over half.','30% more damage for 15 seconds.','Arcane Power'),
  s('Presence of Mind','Arcane Power is active, or you must move.','An instant Pyroblast or Arcane Blast.','Presence of Mind'),
  s('Arcane Blast','Arcane Power is active.','High stacks and 30% more damage together.')},'Do not use Arcane Power when you are nearly out of Mana.')})
local scorch=s('Scorch','You have Improved Scorch and the target has fewer than 5 stacks, or they end in 5 seconds.','15% more Fire damage from you. Five casts at the start, then one now and then.','Improved Scorch')
local fblast=s('Fire Blast','Every time it is ready.','Instant, and its critical strikes build Heating Up.')
local fball=s('Fireball','You have not learned Improved Scorch.','Your filler until then.',{unless='Improved Scorch'})
local scorchFill=s('Scorch','None of the above.','Your filler: short casts mean more critical strikes, and those build Heating Up. Most top Fire mages fill with it, not with Fireball.','Improved Scorch')
local oneBlast=s('Arcane Blast','Heating Up is at 3 and you have no Arcane Blast stack.','One stack adds 12% of your Intellect as spell damage for the Pyroblast that follows.')
write(P.MAGE[2],{
 opener=guide('Arcane Intellect on, full Mana, long range.',{
  s('Pyroblast','You are pulling for yourself, or the tank gives a countdown.','A long cast costs nothing before the fight.','Pyroblast'),scorch,
  s('Combustion','The target has 5 stacks.','More critical strikes, and each one builds Heating Up.','Combustion'),fblast,scorchFill,fball},'On a boss, let the tank get a few hits in first.'),
 single=guide('Critical strikes build Heating Up. Three of them make Pyroblast very fast.',{oneBlast,pyro3,scorch,fblast,missiles,evo,scorchFill,fball,wand},
  'Do not cast a slow Pyroblast with fewer than 3 stacks, unless they are about to run out.'),
 cleave=guide('Burn one down and let the area spells catch the other.',{pyro3,scorch,
  s('Blast Wave','Both are close to you.','Instant, hits both and slows them.','Blast Wave'),fblast,
  s('Flamestrike','Both will stay in place for 8 seconds.','Only just worth the cast with two.'),scorchFill,fball},sheep),
 group=guide(mageGroup,{fstrike,s('Blast Wave','You can step next to the pack safely.','Instant, and slows them all.','Blast Wave'),
  s('Cone of Cold','You are close already.','Another instant hit.'),explosion,pyro3,fblast},'Flamestrike, step in, Blast Wave, step out. Do not stay among them.'),
 execute=guide('When the target has a few seconds left.',{s('Pyroblast','You have 2 or more Heating Up stacks.','Use them now. They are lost when the target dies.','Heating Up'),fblast,
  s('Scorch','There is no time for a Fireball.','A short cast.')},'Do not start a Fireball that will land on a dead target.'),
 burst=guide('Five Scorch stacks first.',{scorch,
  s('Combustion','The target has 5 stacks of Fire Vulnerability.','10% more critical strike with every hit until you have had 3.','Combustion'),pyro3,fblast,scorchFill,fball},FEAR)})
write(V.MAGE.frostfire,{
 opener=guide('Arcane Intellect on, full Mana, long range.',{s('Pyroblast','You are pulling for yourself, or the tank gives a countdown.','A long cast costs nothing before the fight.','Pyroblast'),
  s('Frostfire Bolt','The tank is about to pull.','Lands right after the first hit.'),fblast},'On a boss, let the tank get a few hits in first.'),
 burst=guide('Save it for when you can stand still.',{s('Combustion','You are about to cast several spells in a row.','10% more critical strike with every Fire hit until you have had 3.','Combustion'),
  s('Cold Snap','Cone of Cold has a long cooldown left and you can use it at once.','Resets your other Frost spells.','Cold Snap'),pyro3,fblast,s('Frostfire Bolt','None of the above.','Your filler.')},FEAR),
 single=guide('Frostfire Bolt works with your Fire and your Frost talents.',{pyro3,scorch,missiles,
  s('Ice Lance','You have Fingers of Frost and are moving.','Instant, and the target counts as frozen.','Fingers of Frost'),fblast,s('Frostfire Bolt','None of the above.','Your filler, and it slows. Fingers of Frost makes it count as hitting a frozen target.'),evo,wand},'Do not mix in Fireball or Frostbolt.'),
 group=guide(mageGroup,{fstrike,s('Blast Wave','You can step next to the pack safely.','Instant, and slows them all.','Blast Wave'),s('Cone of Cold','You are close already.','An instant hit that slows.'),explosion,blizzard},sheep)})
local barrier=s('Ice Barrier','It is missing or about to end.','More than a shield: your Frost damage goes up 15%, and 5% more while it holds.','Ice Barrier')
local lance=s('Ice Lance','You have Fingers of Frost. With one charge left, cast it just as your Frostbolt leaves your hand.','Counts as hitting a frozen target, so it deals 300% more. That way both spells use the last charge.')
local fbolt=s('Frostbolt','None of the above.','Your filler. It slows, and can give you Fingers of Frost.')
local cold5=s('Cone of Cold',"The target has 5 stacks of Winter's Chill and you can get close.",'Each stack makes this hit much stronger.',"Winter's Chill")
write(P.MAGE[3],{
 opener=guide('Ice Barrier on just before the pull, full Mana.',{barrier,s('Frostbolt','The tank is about to pull.','Lands right after the first hit.'),fbolt},'On a boss, let the tank get a few hits in first.'),
 single=guide('Keep the enemy at range. Watch for Fingers of Frost.',{barrier,lance,cold5,missiles,
  s('Frost Nova','You are questing and the enemy has reached you.','Freeze it, step back, then Ice Lance or Frostbolt hits a frozen target.'),evo,fbolt,wand},
  'Do not Frost Nova a boss or while your tank is moving the enemies.'),
 cleave=guide('Frostbolt one, Cone of Cold both.',{barrier,lance,s('Cone of Cold','Both are in front of you.','Hits and slows both.'),fbolt},sheep),
 group=guide(mageGroup,{blizzard,s('Cone of Cold','You are close enough and it is ready.','Strong instant hit in front of you.'),
  s('Ice Lance','Blizzard gave you Fingers of Frost.','Use it on the kill target.','Fingers of Frost'),explosion,
  s('Frost Nova','The pack breaks away toward you.','Freezes them so the tank can come back.')},'Do not freeze the pack away from the tank: enemies stuck out of reach hit whoever is close.'),
 burst=guide('Works best on a target that can be frozen.',{
  s('Cold Snap','Cone of Cold or Ice Barrier has a long cooldown left and you can use it at once.','Resets all your other Frost spells.','Cold Snap'),cold5,lance,
  s('Ice Block','You are about to die.','10 seconds of safety. Nothing can hurt you, but you cannot act.')},FEAR)})

---------------------------------------------------------------- WARLOCK
local corr=s('Corruption','It is missing and the target will live long enough.','The first thing on every target that will live. Let it run out before you renew it.')
local agony=s('Bane of Agony','The target will live 20 seconds or more, but not a minute.','Starts slow and grows, so it is weak on short fights. Only one Bane per target.')
local agonyAff=s('Bane of Agony','It is missing and the target will live 20 seconds or more.','Starts slow and grows. For Affliction it beats Bane of Doom, because Wrack makes it stronger.')
local doom=s('Bane of Doom','The target will live a full minute.','One big hit after 60 seconds. If the target dies earlier you get nothing.')
local elements=s('Curse of the Elements','No other warlock has it on the target.','10% more magic damage for the whole group. Ask who does it.')
local siphon=s('Siphon Life','It is missing and the target will live 20 seconds or more.','Damage and healing over 30 seconds.','Siphon Life')
local tap=s('Life Tap','You are under 30% Mana and have over half your health. Not in the last minute if your Mana will last.','Turns health into Mana. Best while you move, since you lose no cast.')
local immo=s('Immolate','It is missing and the target will live long enough.','A burn, and other Fire spells build on it.')
local sbolt=s('Shadow Bolt','Everything above is running.','Your filler. Its critical strikes raise your Shadow damage with Improved Shadow Bolt.')
local trance=s('Shadow Bolt','Shadow Trance is active.','Instant. Use it before it runs out.','Nightfall')
local hell=s('Hellfire','Three or more enemies are around you, the tank holds them, and you are healthy.','Your strongest area damage. It hurts you as much as it hurts each of them.')
local rain=s('Rain of Fire','Four or more enemies stand together and you should stay at range.','Damage from range over 8 seconds.')
local lockOpen='Demon out, armor on, a Healthstone in your bag, and Soul Shards ready.'
local lockCare='Tell your healer before you use Hellfire or Life Tap a lot.'
-- One list covers Affliction with and without Wrack.
P.WARLOCK[1].withoutWrack=nil
write(P.WARLOCK[1],{
 opener=guide(lockOpen,{s('Shadow Bolt','The tank is about to pull.','Lands right after the first hit.'),elements,
  s('Amplify Curse','Right before Bane of Agony.','Makes it 50% stronger.','Amplify Curse'),agonyAff,corr,siphon},'Give the tank a few seconds before you put everything on.'),
 single=guide('Get everything ticking, then fill. Look at your timers more than your cast bar.',{elements,
  s('Amplify Curse','Bane of Agony is about to end.','Makes the next one 50% stronger.','Amplify Curse'),agonyAff,corr,siphon,trance,tap,
  s('Wrack','Corruption and Bane of Agony are running.','Your filler: your other damage over time ticks twice as fast while you channel it.',{talent='Wrack',requires={'Corruption','Bane of Agony'}}),
  s('Shadow Bolt','You have not learned Wrack.','Your filler until then.',{unless='Wrack'}),wand},'Do not renew anything early: you throw away what is left of it.'),
 cleave=guide('You are at your best here. Put everything on both.',{corr,s('Corruption','The second enemy will live long enough.','Same on the other one.'),agonyAff,
  s('Bane of Agony','The second enemy will live 20 seconds or more.','One Bane on each is allowed.'),siphon,trance,s('Wrack','Both have their spells.','On the kill target.','Wrack'),
  s('Shadow Bolt','You have not learned Wrack.','On the kill target.',{unless='Wrack'})},'Do not touch a sheeped enemy: damage over time wakes it again and again.'),
 group=guide('Ask yourself how long the pack will live.',{hell,rain,
  s('Corruption','Enemies that will live 10 seconds or more.','Go through them one by one.'),
  s('Bane of Agony','Enemies that will live 20 seconds or more.','On the toughest ones.'),
  s('Siphon Life','The biggest enemy.','On the one that will die last.','Siphon Life'),trance},'If the pack dies in under 10 seconds, skip the spreading and use Hellfire or Rain of Fire.'),
 execute=guide('When the target has a few seconds left.',{s('Drain Soul','You need Soul Shards.','A kill with this gives you one.'),
  s('Searing Pain','It has 3 or 4 seconds left.','Your fastest cast.'),trance},'Do not renew damage over time on a dying target.'),
 burst=guide('Your damage builds up slowly, so start early.',{s('Amplify Curse','Bane of Agony is due.','50% stronger.','Amplify Curse'),agonyAff,corr,siphon,
  s('Wrack','Everything is running.','The more is ticking, the more it is worth.','Wrack')},FEAR)})
local brand=s('Searing Pain','You have Demonic Brand and the brand is missing.','Your demon\'s next 6 attacks on the target do extra damage. It lasts 10 seconds.','Demonic Brand')
write(P.WARLOCK[2],{
 opener=guide(lockOpen..' Send the demon in when the tank has the target.',{elements,doom,agony,corr,immo,brand},'Set your demon to follow, not to attack anything it likes.'),
 single=guide('Your demon is a big part of your damage. Keep it alive and on your target.',{elements,brand,doom,agony,corr,immo,
  s('Soul Fire','Decimation is active: the target is under 35% health and you just hit it.','A very fast Soul Fire. Use every one.','Decimation'),tap,
  s('Searing Pain','You play with an Imp, or gave up a Succubus for Fire damage.','Your Fire filler, and it keeps the brand up. Most top Demonology warlocks use it.'),
  s('Shadow Bolt','You play with a Succubus, or gave up an Imp for Shadow damage.','Your Shadow filler.'),wand},'Do not let the demon stand in fire: move it with you.'),
 cleave=guide('Demon on the kill target.',{corr,s('Corruption','The second enemy will live long enough.','On both.'),agony,immo,brand,sbolt},'Do not touch a sheeped enemy with damage over time.'),
 group=guide(mageGroup,{hell,rain,s('Corruption','Enemies that will live 10 seconds or more.','Spread it if you cannot use Hellfire.'),sbolt},lockCare),
 execute=guide('Starts at 35% health with Decimation.',{s('Soul Fire','Decimation is active.','Your best spell in this part.','Decimation'),
  s('Searing Pain','Decimation is not active.','A quick hit that triggers it.'),s('Drain Soul','You need Soul Shards and it is almost dead.','A kill with this gives you one.')},'Do not cast a full-length Soul Fire without Decimation.'),
 burst=guide('Your demon does the bursting.',{brand,s('Soul Fire','Decimation is active.','Fast and strong.','Decimation'),
  s('Fel Domination','Your demon died.','A quick new one. Damage without a demon is much lower.','Fel Domination')},FEAR)})
local conf=s('Conflagrate','Immolate is on the target.','Instant damage. With Shadow and Flame it leaves Immolate in place and raises your Shadow damage by 20%.',{talent='Conflagrate',requires={'Immolate'}})
local burn=s('Shadowburn','Every time it is ready and you have a Soul Shard.','Instant. With Shadow and Flame it raises your Fire damage by 20% for 20 seconds.','Shadowburn')
local incin=s('Incinerate','Immolate is on the target.','Your filler. It deals 25% more while Immolate burns.',{requires={'Incinerate'}})
write(P.WARLOCK[3],{
 opener=guide(lockOpen,{s('Incinerate','The tank is about to pull.','Lands right after the first hit.',{requires={'Incinerate'}}),elements,immo,doom,conf,burn},'You can pull threat easily. Give the tank a few seconds.'),
 single=guide('Immolate is the base for everything else. Never let it drop.',{elements,immo,doom,agony,conf,burn,
  s('Corruption','It is missing, the target will live long and your Mana lasts.','A small gain. Most top players leave it out.'),tap,incin,
  s('Shadow Bolt','You have not learned Incinerate.','Your filler until then.',{unless='Incinerate'}),wand},'Do not cast Conflagrate just before Immolate ends if it uses Immolate up.'),
 cleave=guide('Bane of Havoc makes you strong on two targets.',{
  s('Bane of Havoc','The second enemy will live a while.','15% of all damage you do to others also hits it. Put it on the one you are not attacking.','Bane of Havoc'),
  immo,conf,burn,s('Immolate','You do not have Bane of Havoc and the second enemy will live.','On both.'),incin,sbolt},'Do not put Bane of Havoc on your main target: it does nothing there.'),
 group=guide(mageGroup,{hell,rain,s('Bane of Havoc','One enemy is much tougher than the rest.','It takes a share of all your area damage.','Bane of Havoc'),
  s('Conflagrate','The kill target is burning.','An instant hit.',{talent='Conflagrate',requires={'Immolate'}}),immo},lockCare),
 execute=guide('When the target has a few seconds left.',{s('Shadowburn','It will die within 8 seconds.','You get your Soul Shard back if it does.','Shadowburn'),conf,
  s('Searing Pain','It has 3 or 4 seconds left.','A quick last hit.')},'Do not start Immolate on a dying target.'),
 burst=guide('Get the bonus up, then fire away.',{immo,burn,conf,s('Soul Fire','You can stand still and have a Soul Shard.','Your hardest single hit.'),incin},FEAR)})

---------------------------------------------------------------- DRUID
local moonfire=s('Moonfire','It is missing, the target will live long enough and you have over half your Mana.','Damage at once and over time, and it is instant.')
local swarm=s('Insect Swarm','It is missing and the target will live long enough.','Cheap damage, and the target misses a bit more.','Insect Swarm')
local setup=s('Wrath','You have no Eclipse charges.','Each Wrath makes your next 2 Starfires half a second faster. Eclipse also gives Wrath 20% more critical strikes.','Eclipse')
local starfire=s('Starfire','You have Eclipse charges, or nothing else is needed.','Your hardest spell.')
local wrathFill=s('Wrath','You have not learned Eclipse, or Mana is short.','Quick and cheap.')
local hurricane=s('Hurricane','Three or more enemies will stay in place for 10 seconds.','Your pack damage. It also slows their attacks by 20%.')
write(P.DRUID[1],{
 opener=guide('Moonkin Form if you have it, Mark of the Wild on everyone.',{
  s('Wrath','The tank is about to pull.','Lands right after the first hit and starts Eclipse.'),
  s('Faerie Fire','No one else puts it up.','505 less armor helps every physical attacker.'),moonfire,swarm,starfire},'Do not open with Starfire on a boss before the tank has threat.'),
 single=guide('Moonkin Form gives you 10% more Arcane and Nature damage, and your group 3% critical strike. Watch for Clearcasting: the next spell is free.',{moonfire,swarm,setup,starfire,wrathFill,
  s('Innervate','Your Mana is under 30%.','Use it on yourself unless a healer needs it more.')},'Do not cast Starfire with no charges if two Wraths would make it faster.'),
 cleave=guide('Put your damage over time on both.',{moonfire,swarm,s('Moonfire','The second enemy will live 10 seconds.','On both.'),
  s('Insect Swarm','The second enemy will live 10 seconds.','On both.','Insect Swarm'),setup,starfire},'Keep it off sheeped or rooted enemies.'),
 group=guide(mageGroup,{hurricane,s('Moonfire','Hurricane is not ready and enemies will live 10 seconds.','Go through them one by one.'),
  s('Insect Swarm','After Moonfire on the same enemies.','Cheaper than Moonfire.','Insect Swarm'),starfire,
  s('Barkskin','Enemies hit you during Hurricane.','Hits no longer slow your casts.')},'Hurricane draws the whole pack. Give the tank a few seconds first.'),
 burst=guide('You have few cooldowns: keep casting.',{
  s("Nature's Swiftness",'You must move, or someone needs an instant heal.','One instant Nature spell.',"Nature's Swiftness"),moonfire,swarm,setup,starfire},FEAR)})
local rake=s('Rake','It is missing, you have fewer than 5 combo points and the target will live 6 seconds.','A bleed that also gives a combo point.')
local rip=s('Rip','You have 5 combo points (4 rather than leaving a gap), it is missing and the target will live 12 seconds.','Your best finisher on lasting targets.')
local bite=s('Ferocious Bite','You have 5 combo points and Rip has more than 3 seconds left.','Turns spare points into damage. It eats extra Energy, so use it when Energy is low.')
local shred=s('Shred','You are behind the target. Always when Clearcasting is active.','Your best builder, and free with Clearcasting.')
local claw=s('Claw','You cannot get behind the target.','Your builder from the front.')
local ff=s('Faerie Fire','It is missing and no one else keeps it.','505 less armor for 40 seconds.')
local shift=s('Shifting Power','You have 55 Energy or less. In a long fight wait until 10 or less, so your Mana lasts.','40 Energy for some Mana. Above 60 you would waste some of it.')
write(P.DRUID[2],{
 opener=guide('Cat Form and Prowl, behind the target.',{ff,s('Ravage','You are prowling behind it.','A huge first hit.'),
  s('Pounce','You are alone and want a stun.','2 seconds of stun and a bleed.'),rake,shred},'On a boss, let the tank get a few hits in first.'),
 single=guide('Stay behind the target. Keep Rake and Rip running and spend the rest on Shred.',{rip,rake,bite,shred,claw,shift,ff,
  s('Cat Form','You are out of Energy and have plenty of Mana.','With Furor, leaving and coming back gives Energy.','Furor')},'Do not renew Rip while it still runs, and do not sit at full Energy.'),
 cleave=guide('Kill one and let the other bleed.',{rip,rake,s('Rake','The second enemy will live 9 seconds and your points are spent.','Combo points stay on the old target, so spend them before you switch.'),bite,shred,claw},'Do not hit a sheeped or rooted enemy.'),
 group=guide('Cats have no area attack. Kill the marked one quickly.',{rake,bite,shred,claw,shift,
  s('Swipe','There are many enemies and someone needs help holding them. Go to Bear Form.','Hits 3 enemies. Tell your tank first.')},'Do not spread Rake over enemies that die in a few seconds.'),
 execute=guide('When the target will not live 12 more seconds.',{s('Ferocious Bite','You have 3 or more combo points.','Rip would not have time to finish.'),shred,claw},'Do not start a fresh Rip now.'),
 burst=guide('You are steady rather than bursty.',{s('Shifting Power','You are out of Energy.','40 Energy at once.'),rip,shred,bite,
  s('Dash','You must get back to the target.','60% faster in Cat Form.')},'Do not shift so often that you have no Mana to heal or resurrect.')})
local primal=s('Primal Bite','Every time it is ready.','Your strongest threat.','Primal Bite')
local lac=s('Lacerate','It has fewer than 5 stacks, or it ends in under 5 seconds.','A stacking bleed with high threat. Get to 5 quickly.')
local lacFill=s('Lacerate','You are at 5 stacks and nothing else is ready.','Still good threat.')
local swipe=s('Swipe','Three or more enemies are in front of you.','Hits 3 enemies.')
local maul=s('Maul','You have 35 Rage or more.','Replaces your next swing with a harder one.')
local roar=s('Demoralizing Roar','It is missing.','Takes 204 attack power from everything near you.')
write(A.bear,{
 opener=guide('Bear Form, full health, enemies turned away from the group.',{
  s('Enrage','A few seconds before the pull.','30 Rage in all. It lowers your armor for 10 seconds, so not during the first big hits.'),ff,primal,lac,roar},'Do not Enrage when the first hits are dangerous.'),
 single=guide('You cannot block or parry: health, armor and dodge keep you alive.',{ff,roar,primal,lac,maul,lacFill,
  s('Swipe','The target cannot bleed.','Use it in place of Lacerate.')},'Do not Maul when it leaves you short for Primal Bite.'),
 cleave=guide('Hold both in front of you.',{roar,primal,s('Lacerate','Both enemies in turn.','A few stacks on each.'),
  s('Swipe','The second one is getting loose.','Hits both.'),maul},'Use Growl on one that runs to a healer.'),
 group=guide('Swipe hits only 3, so watch the rest.',{roar,swipe,s('Primal Bite','On the enemy your group attacks.','That one needs the most threat.','Primal Bite'),
  s('Lacerate','You switch between targets.','One on each that you are not reaching with Swipe.'),maul,
  s('Challenging Roar','You are losing the whole pack.','Forces all nearby enemies onto you for 6 seconds. It is for emergencies.')},'Do not Swipe next to a sheeped enemy.'),
 burst=guide('Use a defensive before the big hit.',{
  s('Barkskin','A dangerous moment is coming.','20% less physical damage for 15 seconds.'),
  s('Frenzied Regeneration','You are low and have Rage.','Turns up to 10 Rage per second into health for 10 seconds.')},'Keep some Rage for Frenzied Regeneration when things look bad.')})
local rejuv=s('Rejuvenation','An ally is taking damage and does not have it.','Instant and cheap. It also makes Swiftmend possible.')
local regrow=s('Regrowth','An ally took a bigger hit.','A quick heal now and more over 21 seconds. It also makes Swiftmend possible.')
local mendNow=s('Swiftmend','Someone with Rejuvenation or Regrowth needs healing now.','Instant. It uses up that spell, so put it back after.','Swiftmend')
local touch=s('Healing Touch','An ally is badly hurt but safe for the length of the cast.','Your biggest heal, and slow.')
local growth=s('Wild Growth','Three or more in the same party are hurt. Best when Clearcasting makes it free.','Heals the whole party, most of it early.','Wild Growth')
write(P.DRUID[3],{
 opener=guide('Mark of the Wild on everyone, Thorns on the tank, full Mana.',{
  s('Rejuvenation','On the tank just before or after the first hit.','It is ticking when the damage starts.'),regrow,mendNow},'Too early a Rejuvenation can turn enemies to you. Wait for the first hit if the tank is new.'),
 single=guide('Heal ahead of the damage: your best heals work over time.',{mendNow,rejuv,regrow,
  s("Nature's Swiftness",'Someone is about to die and Swiftmend is not possible.','Then Healing Touch at once.',"Nature's Swiftness"),touch,
  s('Remove Curse','The ally has a harmful curse.','Often better than healing through it. Cure Poison works the same way.')},'Do not stack every heal on someone who is nearly full.'),
 cleave=guide('Rejuvenation on both, then look who is lower.',{rejuv,mendNow,regrow,touch},'Do not wait with Rejuvenation until both are low.'),
 group=guide('Know which party each person is in. Wild Growth heals one party.',{growth,rejuv,mendNow,
  s('Tranquility','Your own party is taking heavy damage and you can stand still for 10 seconds.','Your strongest party heal. Barkskin first, so hits do not cut it short.'),regrow},'Do not start Tranquility if you will have to move.'),
 burst=guide('For the moment it goes wrong.',{
  s("Nature's Swiftness",'Someone is about to die.','Makes the next Nature spell instant.',"Nature's Swiftness"),
  s('Healing Touch',"Nature's Swiftness is active.",'Your biggest heal, at once.'),mendNow,
  s('Innervate','You or another healer are under about 40% Mana.','Use it early: 20 seconds of fast Mana is wasted at the end.'),
  s('Rebirth','A tank or healer died in the fight.','You are the only one who can bring someone back during combat.')},'Do not keep Innervate for an emergency: low Mana is the emergency.')})

---------------------------------------------------------------- The other situations, per class
-- role / tree on a step: only for that role or talent tree. PvP lists control first; the kill itself is the one-target list.
local function only(step,limits)
 local copy={};for key,value in pairs(step) do copy[key]=value end
 copy.role,copy.tree,copy.notRole,copy.notTree=limits.role,limits.tree,limits.notRole,limits.notTree;return copy
end
-- Poisons are items made with a skill, so a live character never "knows" them as spells.
local function poison(name,when,why) local step=s(name,when,why,{action='Put '..name..' on the weapon.'});step.item=true;return step end
local kill=tip('The kill target cannot act or escape.','Play your one-target list with your big cooldowns first.','Everything above is there to give you this window.','Ability_DualWield')
local bandage=tip('The enemy is dead, stunned or busy with your group.','Use a bandage, or eat between pulls.','It saves your potions and your healer\'s Mana.','INV_Misc_Bandage_12')
local potion=tip('You are under a third of your health and nothing else is ready.','Drink a healing potion or use a Healthstone.','Take it early enough to matter. Potions share a cooldown.','INV_Potion_54')
local PULL='Move early and in short steps. Do your instant spells while you walk.'
local STOP='Find out which cast must be stopped, and who does it.'
local STOPNOT='Do not use it on the first cast you see. Bosses usually cannot be stunned.'
local LIVE='Press your defence when you see the damage coming, not at the last moment.'
local LIVENOT='Do not die with your defences unused.'
local RUN='Slow first, then run. Turn the camera so you see where you go.'
local RUNNOT='Do not run through other enemies.'
local PVP='Agree on the kill target. Slow it, stop its heals, then kill it.'
local PVPNOT='Do not break your team\'s crowd control. Repeated stuns and fears on one player get shorter.'
local situations={
 WARRIOR={
  setup=guide('Your stance decides what you can press and how much threat you make.',{
   s('Battle Shout','Always. Renew it every 3 minutes.','More attack power for everyone within 20 yards.'),
   only(s('Defensive Stance','Always while you tank.','80% more threat and 10% less damage taken. Leave it only for a moment.'),{role='tank'}),
   only(tip('You tank.','Wear a shield.','Shield Block, Shield Slam and Shield Wall need one, and Defiance gives 20% more threat with it.','INV_Shield_05'),{role='tank'}),
   only(s('Battle Stance','Your normal stance as Arms.','Rend, Overpower and Sweeping Strikes need it.'),{tree=1,notRole='tank'}),
   only(s('Berserker Stance','Your normal stance as Fury.','3% more critical strikes, and Whirlwind needs it. You take 10% more damage.'),{tree=2,notRole='tank'}),
   only(s('Berserker Stance','For Whirlwind, then go back.','You take 10% more damage in it.'),{tree=1,notRole='tank'}),
   s('Sunder Armor','You tank, or were asked to keep it up.','Five stacks, then one use before they run out.'),
   s('Demoralizing Shout','You tank, or were asked to keep it up.','Enemies near you hit softer for 45 seconds.'),
   s('Thunder Clap','You tank, or were asked to keep it up.','20% slower attacks for 30 seconds.')},'Do not change stance with a full Rage bar: you lose most of it.'),
  movement=guide(PULL,{
   s('Charge','You are out of combat and in Battle Stance.','Gets you there with Rage.'),
   s('Intercept','You are in combat, in Berserker Stance, with 10 Rage.','Closes the gap and stuns for 3 seconds.'),
   s('Hamstring','The target is about to run.','Slowed targets stay in your reach. Not for bosses.'),
   s('Battle Shout','You must stay out of reach for a moment.','Use the time to renew it.')},'Do not spend all your Rage before you have to run: you need some to come back.'),
  interrupt=guide(STOP,{
   s('Shield Bash','You carry a shield. Battle or Defensive Stance.','Blocks that magic school for 6 seconds.'),
   s('Pummel','You are in Berserker Stance.','Blocks that magic school for 4 seconds.'),
   s('Concussion Blow','The others are not ready and the enemy can be stunned.','A 5 second stun.','Concussion Blow'),
   s('Intercept','The caster is out of reach.','The stun stops the cast too.')},'Keep 10 Rage free when it is your job. '..STOPNOT),
  heal=guide(LIVE,{
   only(s('Shield Block','Hits hurt and you have a shield.','Blocks the next 2 attacks.'),{role='tank'}),
   s('Shield Wall','You will not survive the next seconds otherwise. Shield and Defensive Stance.','60% less damage for 12 seconds. Worth swapping to a shield for.'),
   s('Last Stand','You are low and a heal is on its way.','30% more health for 20 seconds.','Last Stand'),
   s('Victory Rush','You killed something in the last 20 seconds.','Heals you for 10% of your health. Use it after every kill when questing.'),
   s('Intimidating Shout','Several enemies are on you and no other packs are near.','Up to 5 of them run for 8 seconds. In a dungeon they may bring friends.'),bandage,potion},LIVENOT),
  resources=guide('Rage comes from hitting and from being hit.',{
   s('Bloodrage','You need Rage and your health is safe.','20 Rage over 10 seconds. Good just before a pull.'),
   s('Berserker Rage','You are being hit, or have Improved Berserker Rage.','More Rage from damage taken.'),
   s('Heroic Strike','You are about to reach 100 Rage.','Rage over 100 is lost.'),
   tip('You want to change stance.','Spend your Rage down first.','You keep only a small part of it, more with Tactical Mastery.','Ability_Warrior_OffensiveStance')},'Do not sit at full Rage, and do not run dry just before Execute.'),
  utility=guide('Small things that make your group safer.',{
   only(s('Taunt','An enemy leaves you for someone else.','Brings it back. Hit it hard straight after, or it will leave again.'),{role='tank'}),
   s('Battle Shout','It is missing on the melee players.','Everyone within 20 yards gets it.'),
   s('Sunder Armor','A warrior tank is alone with it.','All physical damage gains.'),
   s('Demoralizing Shout','The tank is taking heavy hits and it is missing.','204 less attack power on enemies.'),
   s('Hamstring','A wounded enemy runs away.','It would come back with friends.'),
   only(s('Mocking Blow','A healer is being hit and the tank cannot help.','Holds the enemy on you for 6 seconds. Battle Stance.'),{notRole='tank'})},'If you are not the tank, do not taunt for fun.'),
  kite=guide(RUN,{
   s('Hamstring','The enemy is in reach.','50% slower for 15 seconds.'),
   s('Piercing Howl','Several enemies chase you.','Slows all within 10 yards.','Piercing Howl'),
   s('Intimidating Shout','You need 8 seconds of peace.','Enemies flee.'),
   s('Intercept','You want to get out and another enemy is far away.','Use it to leap to that one.')},RUNNOT),
  pvp=guide(PVP,{
   s('Charge','You see them first.','Start on top of them.'),
   s('Hamstring','Always, first thing.','They cannot run or kite you.'),
   s('Mortal Strike','The target can be healed.','Halves healing on it.','Mortal Strike'),
   s('Pummel','They cast a heal or a long spell.','Stops it.'),
   s('Intercept','They got away.','Back in reach, with a stun.'),
   s('Disarm','A melee player uses their cooldowns.','10 seconds without a weapon. Defensive Stance.'),
   s('Berserker Rage','A fear is coming.','You are immune for 10 seconds.'),
   s('Intimidating Shout','A healer or second enemy must be out of the fight.','8 seconds of fear.'),kill},PVPNOT)},
 PALADIN={
  setup=guide('One aura, one seal and one blessing per player. With several paladins, each takes a different aura and blessing.',{
   only(fury_,{role='tank'}),
   only(furySeal,{role='tank'}),
   only(s('Seal of Righteousness','Another tank has the boss.','Judging Seal of Fury would taunt the boss off them.'),{role='tank'}),
   only(s('Righteous Fury','Turn it off if you are not the tank.','It would turn enemies to you.',{action='Turn Righteous Fury off.'}),{notRole='tank'}),
   only(command,{role='damage'}),
   only(s('Seal of Wisdom','Always, and judge it once on the boss.','Mana for you, and for everyone who hits the boss.'),{role='healer'}),
   s('Devotion Aura','More armor for your party. Use it in the tank\'s party, or when you are not sure.','735 armor at level 60. The safe choice.'),
   s('Retribution Aura','Every enemy that hits your party takes Holy damage. Use it when tanking packs or questing.','20 damage per hit at level 60. The more enemies hit you, the better.'),
   s('Concentration Aura','Hits interrupt your party\'s casts less often. Use it for healers and casters, and in PvP.','35% chance to ignore each interruption.'),
   s('Fire Resistance Aura','60 Fire resistance for the whole raid. Use it against Fire bosses, and the Frost or Shadow one against theirs.','One paladin is enough for these. The other auras reach only your party.'),
   s('Blessing of Kings','On everyone, if you are the only paladin.','10% more of every stat. One blessing per paladin on each player.'),
   s('Blessing of Might','On melee players, if Kings is taken.','More melee attack power.'),
   s('Blessing of Wisdom','On healers and casters, if Kings is taken.','40 Mana every 5 seconds.')},'Do not run the same aura as another paladin in your party.'),
  movement=guide(PULL,{
   only(s('Holy Shock','Someone needs a heal, or the target is in range.','Instant.','Holy Shock'),{tree=1}),
   s('Judgement','You are within 10 yards.','Instant and works on the run.'),
   s('Blessing of Freedom','You or a friend are slowed or rooted.','10 seconds in which nothing can slow you.'),
   s('Cleanse','You have a moment out of reach.','Instant, and always useful.'),
   tip('Your seal is about to run out.','Renew it while you walk.','You lose no swing for it.','Spell_Holy_HolySmite')},'You have no charge. Start walking before the others.'),
  interrupt=guide(STOP..' You have a stun but no real interrupt.',{
   s('Hammer of Justice','The caster can be stunned.','6 seconds.'),
   s('Repentance','It is a humanoid and no one will hit it.','Up to 6 seconds.','Repentance')},'Tell your group early that you cannot stop a boss\'s cast.'),
  heal=guide(LIVE,{
   only(s('Holy Shield','Enemies hit you.','30% more block.','Holy Shield'),{role='tank'}),
   s("Templar's Bulwark",'A dangerous hit is coming.','Absorbs damage equal to your full health for 8 seconds. Enemies stay on you.',"Templar's Bulwark"),
   only(s('Divine Shield','You are about to die.','12 seconds of safety. Heal yourself in it. Enemies will go for someone else.'),{notRole='tank'}),
   only(s('Divine Shield','You lose aggro. Only when nothing else is left.','Enemies go for your group. Cancel it and use Judgement with Seal of Fury to get them back.'),{role='tank'}),
   s('Lay on Hands','You or the tank are about to die.','A full heal for all your Mana.'),
   s('Hammer of Justice','One enemy is beating you.','6 seconds is enough for two heals.'),
   s('Holy Light','You have two safe seconds.','Your big heal.'),
   s('Flash of Light','You have a short moment.','Quick and cheap.'),potion},'After one of the protections you cannot use another for a minute.'),
  resources=guide('You have a small Mana pool. Spend it on what matters for your job.',{
   s('Seal of Wisdom','Mana is getting low, or nobody has it on the boss yet.','Your swings can bring back 90 Mana each. Switch back to your normal seal when you are safe.'),
   s('Judgement','Seal of Wisdom is on you and the target does not have it.','For 40 seconds everyone who hits the target can get Mana back. Your swings keep it going.'),
   s('Blessing of Wisdom','No other blessing helps you more.','40 Mana every 5 seconds.'),
   only(s('Flash of Light','The damage is light.','Your cheapest healing for the Mana.'),{role='healer'}),
   tip('Mana gets low.','Drop Consecration first.','It is your most expensive habit.','Spell_Holy_InnerFire'),
   tip('The fight is over.','Drink before the next pull.','Do not wait until you are empty.','INV_Drink_07')},'Do not enter a boss fight with half your Mana.'),
  utility=guide('Few classes can save a friend as well as you.',{
   only(s('Judgement','An enemy leaves you. Seal of Fury must be on.','This is your taunt: 3 seconds on you. Hit it hard straight after.'),{role='tank'}),
   only(s('Swift Judgement','It leaves you and Judgement is not ready.','A second taunt with Seal of Fury on.','Swift Judgement'),{role='tank'}),
   s('Blessing of Protection','A healer or caster is being hit.','No physical damage for 10 seconds, and most enemies leave. Never on the tank.'),
   s('Cleanse','A friend has poison, disease or a harmful magic effect.','Removes one of each.'),
   s('Purify','You have not learned Cleanse.','Poison and disease.',{unless='Cleanse'}),
   s('Blessing of Freedom','The tank or a melee player is slowed.','They can move again.'),
   s('Blessing of Sacrifice','One friend takes steady hits.','You take a part of each hit for them.'),
   s('Hammer of Justice','An enemy runs for the healer.','Holds it for 6 seconds.'),
   s('Lay on Hands','The tank is about to die.','It does not matter who the healer is.')},'A new blessing replaces your old one on that friend. Put the long one back afterwards.'),
  kite=guide(RUN,{
   s('Hammer of Justice','The enemy is close.','6 seconds of head start.'),
   s('Blessing of Freedom','You are slowed.','Nothing can hold you for 10 seconds.'),
   s('Turn Undead','It is Undead.','It runs away from you instead.'),
   s('Divine Shield','You will not make it.','12 seconds to get away or to heal.')},RUNNOT),
  pvp=guide(PVP,{
   s('Blessing of Freedom','They slow or root you.','Use it when they do, not before.'),
   s('Seal of Justice','You are on the target and want to hold it there.','Each swing can stun for 2 seconds. Judge it and they cannot run for 10 seconds.'),
   s('Hammer of Justice','The target is about to heal, or is low.','6 seconds without an answer.'),
   s('Repentance','A second enemy must stay out.','Up to 6 seconds.','Repentance'),
   s('Voice of Truth','They want to stop your heal.','6 seconds in which they cannot.'),
   s('Blessing of Protection','A warrior or rogue is on your healer.','10 seconds of peace.'),
   s('Cleanse','A friend is slowed or feared by magic.','Frees them.'),kill},PVPNOT)},
 HUNTER={
  setup=guide('One aspect at a time. Change it when what you do changes.',{
   s('Aspect of the Hawk','You shoot. This is your normal one.','More ranged attack power.'),
   s('Aspect of the Beast','You fight in melee.','More melee attack power.'),
   s('Aspect of the Monkey','Enemies hit you and you cannot get away.','8% more dodge, but less damage.'),
   s('Aspect of the Pack','You travel with a group and nothing attacks.','30% faster for all, but any hit dazes. Turn it off before the pull.'),
   s('Aspect of the Wild','The boss deals a lot of Nature damage.','60 Nature resistance for the whole raid. One hunter is enough.'),
   s('Trueshot Aura','Always.','More ranged attack power for the raid. It lasts 30 minutes.'),
   s("Hunter's Mark",'On the boss or kill target, one hunter is enough.','More ranged attack power against it for all.'),
   s('Track Beasts','You have Improved Tracking: track the kind of creature you fight, not only beasts.','5% more damage to that kind, only while you track it.',{talent='Improved Tracking',action='Track the kind of creature you fight.'}),
   noPet(s('Feed Pet','Your pet is not happy.','A happy pet deals more damage. Feed it between pulls.')),
   gated(tip('You have Lone Wolf.','Fight without a pet.','15% more damage while no pet is out.','Ability_Hunter_BeastCall'),'Lone Wolf')},'Never fight in Aspect of the Cheetah or the Pack.'),
  movement=guide('Move between shots: Auto Shot needs you to stand still for a moment.',{
   s('Arcane Shot','You are in range.','Instant.'),
   s('Serpent Sting','It is missing.','Instant.'),
   s('Summon Hawk','It is ready.','Instant, and the hawk keeps attacking.','Summon Hawk'),
   s('Aspect of the Cheetah','You have a long way to go and nothing is hitting you.','30% faster. A hit will daze you, so switch back in time.'),
   tip('You only need a few steps.','Fire Auto Shot, step, stop, fire again.','You lose no shot when you step right after one.','Ability_Hunter_RunningShot')},'Do not cancel an Aimed Shot for a step you could take after it.'),
  interrupt=guide(STOP..' You have no real interrupt.',{
   s('Scatter Shot','The caster is close and can be disoriented.','4 seconds.','Scatter Shot'),
   noPet(s('Intimidation','Your pet is on the caster.','A 3 second stun.','Intimidation')),
   s('Freezing Trap','You know which enemy is coming.','Takes it out before it casts.')},STOPNOT),
  heal=guide(LIVE,{
   noPet(s('Feign Death','Enemies are on you and a tank or pet can take them.','They forget you. Wait a second before you get up.')),
   s('Feign Death','Enemies are on you and a tank can take them.','They forget you. Wait a second before you get up.','Lone Wolf'),
   s('Deterrence','You are in melee and cannot leave.','25% more dodge and parry.','Deterrence'),
   s('Aspect of the Monkey','You will be hit for a while.','8% more dodge.'),
   s('Freezing Trap','One enemy is on you.','Drop it at your feet and walk away.'),
   noPet(s('Mend Pet','Your pet holds the enemy and is getting low.','While it lives, you are safe.')),bandage,potion},LIVENOT),
  resources=guide('Shots cost Mana, Auto Shot does not. It is most of your damage.',{
   tip('Mana is under 30%.','Drop Arcane Shot first, then Serpent Sting. Keep Aimed Shot.','You lose the least damage in that order.','INV_Potion_76'),
   s('Feign Death','You are out of Mana in a long fight.','You may leave combat and can drink a few seconds.'),
   noPet(tip('You are questing.','Use Serpent Sting and Auto Shot, and little more.','Your pet and bow do the rest, and you never have to drink.','INV_Weapon_Bow_07')),
   gated(tip('You are questing.','Use Serpent Sting and Auto Shot, and little more.','Your bow does the rest, and you never have to drink.','INV_Weapon_Bow_07'),'Lone Wolf')},'Do not start a boss with little ammunition. If you use a pet, feed it first.'),
  utility=guide('Your traps and shots solve problems for the group.',{
   s('Freezing Trap','The group wants one enemy out of the fight.','Up to 20 seconds. Place it before the pull and lead the enemy in.'),
   s('Tranquilizing Shot','A boss goes into a frenzy.','Removes it. Agree on an order with other hunters.'),
   s('Distracting Shot','An enemy runs for the healer.','Pull it to you, then into a trap or to the tank.'),
   s('Flare','Hidden enemies are near.','Shows them for 30 seconds.'),
   s('Trueshot Aura','It is not active.','More attack power for the whole group.','Trueshot Aura'),
   s('Feign Death','Your threat is close to the tank\'s.','Resets it. Use it before you need it.')},'If you use a pet, set it to passive before jumps and near other packs, and turn off its taunt in a group.'),
  kite=guide('This is what you do best. Keep the enemy between 10 and 30 yards.',{
   s('Concussive Shot','It is coming at you.','50% slower for 4 seconds.'),
   s('Wing Clip','It has reached you.','60% slower for 10 seconds. Then walk away.'),
   noPet(s('Scatter Shot','You need 4 seconds.','It stands still until hit. Stop your pet.','Scatter Shot')),
   s('Scatter Shot','You need 4 seconds.','It stands still until hit.',{talent='Lone Wolf',requires={'Scatter Shot'}}),
   s('Frost Trap','Several enemies follow you.','A slowing patch for 30 seconds.'),
   s('Arcane Shot','You have a second of distance.','Turn, shoot, run on.'),
   s('Scare Beast','It is a beast.','It runs for up to 20 seconds.')},RUNNOT),
  pvp=guide(PVP,{
   s("Hunter's Mark",'The target can hide.','You always see it.'),
   s('Concussive Shot','They run at you.','Keeps them away.'),
   s('Freezing Trap','A second enemy is close.','Takes it out. Do not hit it.'),
   s('Scatter Shot','They reach you, or you want to trap them.','4 seconds, enough to get into range.','Scatter Shot'),
   s('Wing Clip','They are on you.','Then step out of reach.'),
   s('Viper Sting','The target is a healer.','Drains its Mana. It replaces Serpent Sting.'),
   noPet(s('Intimidation','They start a heal.','A 3 second stun.','Intimidation')),
   s('Flare','A rogue or druid is around.','Put it at your feet.'),kill},PVPNOT)},
 ROGUE={
  setup=guide('Both weapons need poison before every dungeon and boss. It lasts 30 minutes.',{
   poison('Instant Poison','On one weapon, from level 20.','Extra damage on many of your hits.'),
   poison('Deadly Poison','On the other weapon, from level 30.','Stacks up to 5 times on enemies that live longer.'),
   only(s('Slice and Dice','Always in a fight.','30% faster attacks, so more poison and more Energy effects.'),{tree=1}),
   only(s('Slice and Dice','Always in a fight.','30% faster attacks, so more poison and more Energy effects.'),{tree=2}),
   only(s('Rupture','Always on a boss.','Your bleeds are your damage. Hemorrhage makes them 40% stronger.'),{tree=3}),
   poison('Crippling Poison','PvP, or enemies that run away.','Slows them by half or more.'),
   poison('Wound Poison','PvP against a healer.','Heals on the target do less.'),
   poison('Mind-numbing Poison','PvP against a caster.','Their casts take longer.')},'Check your poisons after a wipe or a long run: charges run out.'),
  movement=guide(PULL,{
   s('Sprint','You have a long way to go, or must get back quickly.','70% faster for 15 seconds.'),
   s('Slice and Dice','You have points and must leave soon.','Do not let your points rot.'),
   tip('You will be away for a few seconds.','Let your Energy fill, but leave melee with little of it.','At full Energy you lose what comes in.','Spell_Shadow_ShadowWordDominate')},'Do not Sprint into the enemy before the tank.'),
  interrupt=guide(STOP..' You are the best at this.',{
   s('Kick','Your cast is coming. Keep 25 Energy.','Blocks that magic school for 5 seconds.'),
   s('Kidney Shot','Kick is not ready and the enemy can be stunned.','2 to 6 seconds.'),
   s('Gouge','You stand in front of it.','4 seconds, until someone hits it.'),
   s('Blind','The caster is not the kill target.','Up to 10 seconds.')},STOPNOT),
  heal=guide(LIVE,{
   s('Evasion','Something is hitting you in melee.','50% more dodge for 15 seconds. Face it.'),
   s('Feint','Your threat is getting high.','Use it before the enemy turns to you.'),
   s('Vanish','You have the enemy and no one can take it.','You are gone from the fight for a moment.'),
   s('Gouge','You are alone and need a moment.','4 seconds.'),
   s('Blind','You are alone and need longer.','Up to 10 seconds: enough for a bandage.'),bandage,potion},'You are not a tank. Two hits from a boss can kill you.'),
  resources=guide('Energy comes back by itself. Your job is never to be full.',{
   s('Shank','You have 75 Energy or less.','25 Energy back, and it hits.',{unless='Flash of Steel'}),
   s('Shank','You have 60 Energy or less.','40 Energy back, and it hits.','Flash of Steel'),
   s('Adrenaline Rush','You are low on Energy.','Double Energy for 15 seconds.','Adrenaline Rush'),
   tip('Slice and Dice is safe and no Kick is coming.','Wait until you have 60 Energy or more before you spend.','You react faster with something in the bar.','Spell_Shadow_ShadowWordDominate'),
   tip('You have 5 combo points.','Use a finisher.','Further points are lost.','Ability_Rogue_Eviscerate')},'Do not press buttons as soon as they light up if Slice and Dice is about to end.'),
  utility=guide('Much of your value happens before the pull.',{
   s('Sap','It is a humanoid that is not fighting yet.','Up to 45 seconds out of the fight.'),
   s('Expose Armor','No warrior keeps Sunder up and the group is mostly physical.','Up to 2250 less armor with 5 points. It does not add to Sunder.'),
   s('Distract','You want to sneak past, or sap a patrol.','They look away for 10 seconds.'),
   s('Kidney Shot','An enemy runs for the healer.','Holds it.'),
   s('Pick Lock','There is a locked door or chest.','Only you can open it without a key.')},'Tell the tank which enemy you sap, and mark it.'),
  kite=guide(RUN,{
   s('Crippling Poison','You expect to need it.','Put it on your off-hand: 50% slower.'),
   s('Gouge','It faces you.','4 seconds of head start.'),
   s('Sprint','You want distance.','70% faster.'),
   s('Blind','It still follows.','Up to 10 seconds.'),
   s('Vanish','Nothing else helps.','You are out.')},RUNNOT),
  pvp=guide(PVP..' Start from stealth.',{
   s('Sap','There is a second enemy who is not in combat.','Now it is one against one.'),
   s('Cheap Shot','You are stealthed and behind them.','4 seconds of stun and 2 points.'),
   s('Kidney Shot','Cheap Shot has ended and you have points.','Up to 6 seconds more.'),
   s('Kick','They cast.','Save 25 Energy for it.'),
   s('Riposte','You parried.','They lose their weapon for 6 seconds.','Riposte'),
   s('Evasion','A warrior or rogue fights back.','50% more dodge.'),
   s('Blind','You want to start over, or stop a healer.','Up to 10 seconds.'),
   s('Vanish','You are losing, or want another opener.','Starts the whole list again.'),kill},PVPNOT)},
 PRIEST={
  setup=guide('Buff before the pull, not during it. Drink after buffing.',{
   s('Power Word: Fortitude','Everyone, always.','More Stamina for an hour.'),
   s('Divine Spirit','Everyone who uses Mana.','More Spirit, so more Mana back.'),
   s('Inner Fire','Yourself, always. It ends after 20 hits.','Much more armor.'),
   s('Shadowform','You are Shadow. Leave it only to heal in an emergency.','More Shadow damage for half the Mana, and 15% less physical damage taken.'),
   s('Shadow Protection','The enemies deal Shadow damage.','60 Shadow resistance.'),
   s('Fear Ward','A boss will fear. Put it on the tank before the pull.','The next fear fails. It lasts 3 minutes.')},'Do not buff in the middle of a fight unless someone was just brought back.'),
  movement=guide(PULL,{
   only(s('Prayer of Mending','It is not on anyone.','Instant.','Prayer of Mending'),{role='healer'}),
   s('Power Word: Shield','You or a friend will be hit.','Instant.'),
   only(s('Renew','Someone is a little hurt.','Instant.'),{role='healer'}),
   only(s('Shadow Word: Pain','It is missing.','Instant.'),{role='damage'}),
   only(s('Devouring Plague','It is missing.','Instant.'),{tree=3}),
   only(s('Shadow Word: Death','You have plenty of health.','Instant.'),{tree=3}),
   s('Holy Nova','Friends or enemies are close.','Instant.','Holy Nova')},'Do not break off a heal for a small step if someone needs it.'),
  interrupt=guide(STOP,{
   s('Silence','You are Shadow and have learned it.','Stops the cast and silences for 5 seconds.','Silence'),
   s('Psychic Scream','The caster is close, can be feared, and no other pack is near.','8 seconds of fear.'),
   s('Shackle Undead','It is Undead and not the kill target.','Up to 50 seconds.')},'Most priests have no real interrupt. Tell your group.'),
  heal=guide(LIVE,{
   s('Fade','Enemies look at you.','They go back to the tank for 10 seconds. Use it right away.'),
   s('Power Word: Shield','You are being hit.','Absorbs damage, and your casts are not slowed.'),
   s('Desperate Prayer','You are low and not in Shadowform.','An instant big heal on yourself.'),
   s('Psychic Scream','Several enemies are on you and no other pack is near.','8 seconds.'),
   s('Flash Heal','The shield is up.','Quick. In Shadowform you must leave the form first.'),potion},'Run toward the tank, not away from it.'),
  resources=guide('Five seconds after your last spell, Spirit brings your Mana back faster.',{
   s('Inner Focus','Your next spell is an expensive one.','That one is free. Use it whenever it is ready.','Inner Focus'),
   only(tip('Nobody is in danger.','Stop casting for a few seconds. Cancel a heal nobody needs.','You get more Mana from a pause than you save with small heals.','INV_Drink_07'),{role='healer'}),
   only(s('Heal','There is time.','More healing for your Mana than Flash Heal.'),{role='healer'}),
   only(s('Greater Heal','The wound is smaller than the heal.','Use a lower rank from your spellbook: it costs much less Mana.'),{role='healer'}),
   s('Shadowform','You are not in it.','Shadow spells cost half.','Shadowform'),
   tip('You are questing.','Kill with your wand when the enemy is low.','You hardly ever need to drink.','INV_Wand_01')},'Do not drink your Mana potion last: use it as soon as you miss that much Mana.'),
  utility=guide('Look at your group\'s debuffs, not only at health bars.',{
   s('Dispel Magic','A friend has a harmful magic effect, or an enemy a good one.','Removes 2.'),
   s('Abolish Disease','A friend is diseased.','Keeps curing for 20 seconds.'),
   s('Cure Disease','You have not learned Abolish Disease.','Removes one.',{unless='Abolish Disease'}),
   s('Shackle Undead','The group wants an Undead out of the fight.','Up to 50 seconds.'),
   s('Fear Ward','A fear is coming and you have it.','Put it on the tank.'),
   s('Mind Soothe','You want to pass a humanoid pack.','They notice you later.'),
   only(s('Vampiric Embrace','The group takes light damage.','Heals the party while you deal damage.','Vampiric Embrace'),{tree=3})},'A dispel costs Mana. Leave harmless effects alone.'),
  kite=guide(RUN,{
   s('Power Word: Shield','Before you run.','You cannot be slowed by hits while casting.'),
   s('Psychic Scream','They are on you.','8 seconds.'),
   s('Mind Flay','One enemy is at range.','50% slower while you channel.','Mind Flay'),
   s('Renew','You are running and not in Shadowform.','Heals you as you go.')},RUNNOT),
  pvp=guide(PVP,{
   s('Power Word: Shield','Before they reach you.','Your casts are not slowed.'),
   s('Psychic Scream','Two of them are close.','8 seconds.'),
   s('Silence','They start a heal.','5 seconds.','Silence'),
   s('Dispel Magic','A friend is feared or slowed, or an enemy has a shield.','Often worth more than a heal.'),
   s('Mana Burn','A healer stands still and nobody is on you.','Without Mana it cannot heal.'),
   s('Mind Control','They stand near an edge.','Up to a minute.'),
   only(s('Penance','You or a friend are low.','Fast healing.','Penance'),{role='healer'}),kill},PVPNOT)},
 SHAMAN={
  setup=guide('One totem of each element, one shield on you, one imbue per weapon.',{
   only(s('Windfury Weapon','On your weapons, always. It lasts an hour.','20% chance for 2 extra attacks.'),{tree=2}),
   only(s('Rockbiter Weapon','You have not learned Windfury Weapon.','More attack power, but also more threat.',{unless='Windfury Weapon'}),{tree=2}),
   only(lshield,{tree=2}),
   s('Water Shield','Always. It has 3 charges.','Mana when you are hit and from your critical spells.'),
   only(s('Lightning Shield','You have not learned Water Shield.','Hurts attackers.',{unless='Water Shield'}),{tree=1}),
   s('Strength of Earth Totem','Earth, normally, if someone fights in melee.','Strength for everyone near it.'),
   s('Tremor Totem','Earth, when a fear, charm or sleep is coming.','Frees your party again and again.'),
   s('Windfury Totem','Air, if other players in your group fight in melee.','Extra attacks for them. It does nothing for you with Windfury on your weapon.'),
   s('Grace of Air Totem','Air, if there are rogues, hunters or cats, or you are the only melee.','More Agility.'),
   s('Mana Spring Totem','Water, normally.','Mana for your party.'),
   only(s('Searing Totem','Fire, on one target.','Shoots by itself. Use Magma Totem for more enemies.'),{notRole='healer'})},'Totems do not follow you. Put them down again when the fight moves.'),
  movement=guide(PULL,{
   s('Flame Shock','It is missing.','Instant.'),
   s('Earth Shock','You do not need it for an interrupt.','Instant.'),
   only(s('Riptide','Someone is hurt.','Instant.','Riptide'),{tree=3}),
   s('Lightning Bolt','You have 5 stacks of Maelstrom Weapon.','Instant then.','Maelstrom Weapon'),
   s('Ghost Wolf','You are outdoors and have a long way.','40% faster.'),
   tip('The group moves on.','Put your totems down again at the new place.','They reach only about 20 to 30 yards.','Spell_Nature_StoneSkinTotem')},'Do not leave your totems behind and forget them.'),
  interrupt=guide(STOP..' You can do it from range.',{
   s('Earth Shock','It is your cast. Do not use other shocks shortly before.','Blocks that magic school for 2 seconds. All shocks share a cooldown.'),
   s('Grounding Totem','A single-target spell is coming at your party.','The totem takes it instead.')},'The block lasts only 2 seconds, so be ready for the next cast.'),
  heal=guide(LIVE,{
   s("Nature's Swiftness",'You or the tank are about to die.','Then Healing Wave at once.',"Nature's Swiftness"),
   s('Stoneclaw Totem','Enemies are on you and no tank can help.','They attack the totem.'),
   s('Lesser Healing Wave','You have a short moment.','Quick.'),
   s('Healing Wave','You are safe for a cast.','The big one.'),
   s('Stoneskin Totem','Many weak hits land on your party.','30 less damage from each.'),
   s('Reincarnation','You died.','Wait until it is safe before you get up.'),potion},'With a shield in hand you take much less. Enhancement can swap in an emergency.'),
  resources=guide('Totems are cheap for what they do. Shocks are not.',{
   s('Water Shield','It is missing.','Mana when you are hit and from your critical spells.'),
   s('Mana Spring Totem','Your party has Mana users.','Mana for everyone.'),
   s('Mana Tide Totem','You are under about 70% Mana.','A lot in 12 seconds. Then put Mana Spring back.','Mana Tide Totem'),
   only(s('Stormstrike','Every time it is ready.','With Improved Stormstrike, half your Mana regeneration goes on while casting.','Stormstrike'),{tree=2}),
   only(tip('Mana is low.','Leave out Fire Nova and Chain Lightning first.','They give the least damage for their Mana.','INV_Potion_76'),{notRole='healer'})},'Do not renew totems that still have minutes to go.'),
  utility=guide('Pick totems for the people around you.',{
   s('Windfury Totem','Your party has warriors or other melee.','Extra attacks for them.'),
   s('Strength of Earth Totem','Your party fights in melee.','Strength.'),
   s('Tremor Totem','Fears, charms or sleep are coming.','Frees the party again and again. Place it before.'),
   s('Grounding Totem','A dangerous single-target spell is coming.','Takes it.'),
   s('Poison Cleansing Totem','Many poisons.','One each 5 seconds.'),
   s('Purge','An enemy has a shield or a buff.','Removes 2.'),
   s('Cure Poison','One friend is poisoned.','Removes one.'),
   s('Cure Disease','One friend is diseased.','Removes one.')},'One totem per element. Tremor takes the place of Strength of Earth.'),
  kite=guide(RUN,{
   s('Earthbind Totem','Before you run, at your feet.','Slows everyone within 10 yards.'),
   s('Frost Shock','One enemy follows.','50% slower for 8 seconds.'),
   s('Stoneclaw Totem','Several follow.','They stop to attack it.'),
   s('Ghost Wolf','You have distance and are outdoors.','40% faster.')},RUNNOT),
  pvp=guide(PVP,{
   s('Grounding Totem','A caster aims at you.','The next spell hits the totem.'),
   s('Frost Shock','They run, or run at you.','50% slower.'),
   s('Earthbind Totem','Melee players are close.','They cannot keep up.'),
   s('Purge','They have shields or buffs.','Take 2 away. Do it often.'),
   s('Earth Shock','They start a heal.','Stops it.'),
   s('Tremor Totem','They can fear.','Place it before.'),
   s("Nature's Swiftness",'You are about to die.','An instant Healing Wave.',"Nature's Swiftness"),kill},PVPNOT)},
 MAGE={
  setup=guide('One armor at a time. Everything here is done before the pull.',{
   s('Arcane Intellect','Everyone who uses Mana, always.','More Mana and spell critical strikes.'),
   s('Mage Armor','Your normal armor in groups.','Half your Mana regeneration goes on while you cast.'),
   s('Ice Armor','Enemies hit you: questing or PvP.','More armor, and attackers are slowed.'),
   s('Frost Armor','You have not learned Ice Armor.','More armor, and attackers are slowed.',{unless='Ice Armor'}),
   s('Ice Barrier','Just before the pull, then whenever it is missing.','Your Frost damage goes up 15% with it.'),
   tip('Before a dungeon, and after each use.','Conjure your best mana gem.','Extra Mana you can use at once in a fight.','INV_Misc_Gem_Ruby_01'),
   s('Conjure Water','Before the dungeon.','Enough for you and the healer.')},'Do not go into a boss fight in Ice Armor if Mana is your problem.'),
  movement=guide(PULL,{
   s('Fire Blast','It is ready.','Instant.'),
   s('Ice Lance','You have Fingers of Frost.','Instant.','Fingers of Frost'),
   s('Presence of Mind','You must move for a while.','Makes one big spell instant.','Presence of Mind'),
   s('Cone of Cold','The enemies are close in front of you.','Instant.'),
   s('Arcane Explosion','You are among the pack anyway.','Instant.'),
   s('Blink','You must cross 20 yards at once.','It goes where you face, so turn first. It frees you from stuns and roots.')},'Do not Blink into another pack.'),
  interrupt=guide(STOP..' You can do it from range.',{
   s('Counterspell','It is your cast.','Blocks that magic school for 10 seconds, the longest there is. It draws a lot of threat.'),
   s('Polymorph','A beast or humanoid caster is not the kill target.','It is out of the fight.')},'Stop your own cast first if you must: a late Counterspell is a wasted one.'),
  heal=guide(LIVE,{
   s('Ice Block','You are about to die.','10 seconds of safety. Wait for a heal in it.','Ice Block'),
   s('Ice Barrier','It is missing.','Absorbs damage.','Ice Barrier'),
   s('Frost Nova','Enemies are on you.','Freeze them and step away, toward the tank.'),
   s('Blink','You are stunned or cornered.','Gets you out.'),
   s('Mana Shield','You will take physical hits and have Mana to spare.','Costs 2 Mana for each point.'),
   s('Fire Ward','Fire damage is coming.','Absorbs 913.'),
   s('Frost Ward','Frost damage is coming.','Absorbs 1004.'),bandage,potion},'Stop casting when an enemy turns to you. Your threat keeps it there.'),
  resources=guide('Mana is your fight length. Plan Evocation and your gem.',{
   tip('You miss as much Mana as your gem gives.','Use your mana gem.','Early, so it can be ready again in a long fight. Conjure a new one after.','INV_Misc_Gem_Ruby_01'),
   s('Evocation','You are under 20% Mana and can stand still for 8 seconds.','Most of your Mana back.'),
   s('Mage Armor','You run out of Mana in fights.','Half your regeneration goes on while casting.'),
   only(s('Arcane Missiles','You have Arcane Blast stacks and Mana is short.','Lets the stacks run out.'),{tree=1}),
   s('Conjure Water','Before the dungeon.','Make enough for the healer too.')},'Do not start Evocation when you will have to move.'),
  utility=guide('Sheep, water and curses.',{
   s('Polymorph','The group wants a beast or humanoid out of the fight.','Up to 50 seconds. It heals up while it is a sheep.'),
   s('Remove Lesser Curse','A friend is cursed.','You and druids are the only ones who can.'),
   s('Arcane Intellect','It is missing on a Mana user.','Lasts an hour.'),
   s('Dampen Magic','The party takes magic damage and few heals.','Less spell damage, but also weaker heals. Ask the healer.'),
   s('Counterspell','A healer among the enemies casts.','10 seconds without heals.')},'Renew the sheep before it ends, and keep area spells away from it.'),
  kite=guide('Slow, step back, cast, repeat.',{
   s('Frost Nova','They reach you.','Freezes them for up to 8 seconds. Then walk 10 steps.'),
   s('Frostbolt','You have distance.','Damage and slow.'),
   s('Cone of Cold','They come close again.','Slows all in front of you.'),
   s('Blast Wave','Several are around you.','Slows them for 6 seconds.','Blast Wave'),
   s('Blink','Frost Nova is not ready.','20 yards.'),
   s('Slow Fall','There is a cliff.','They have to go around.')},RUNNOT),
  pvp=guide(PVP,{
   s('Polymorph','There is a second enemy.','Now it is one against one.'),
   s('Frost Nova','They reach you.','Then step out and cast.'),
   s('Counterspell','They heal, or a caster starts a big spell.','10 seconds.'),
   s('Blink','They stun or root you.','Gets you out.'),
   s('Ice Barrier','It is missing.','Casts are not slowed.','Ice Barrier'),
   s('Ice Lance','They are frozen.','300% more damage.'),
   s('Presence of Mind','They are low.','An instant finish.','Presence of Mind'),
   s('Ice Block','All of them are on you.','10 seconds.','Ice Block'),kill},PVPNOT)},
 WARLOCK={
  setup=guide('Choose your demon before the pull. A new one takes a long cast and a Soul Shard.',{
   s('Demon Armor','Always.','More armor, Shadow resistance and health back.'),
   s('Demon Skin','You have not learned Demon Armor.','More armor and health back.',{unless='Demon Armor'}),
   only(s('Demonic Sacrifice','You have Demonic Pact: sacrifice one demon, then summon another and keep both bonuses.','A sacrificed Succubus gives 15% more Fire damage, an Imp 15% more Shadow damage.',{talent='Demonic Pact'}),{tree=2}),
   only(s('Demonic Sacrifice','Before the fight: sacrifice a Succubus.','15% more Fire damage for 2 hours. Summoning a new demon ends it.'),{tree=3}),
   s('Summon Succubus','Dungeons and raids, for damage. She can also seduce a humanoid.','Watch where she stands: she goes into melee.'),
   s('Summon Imp','You play Fire Demonology, or want a demon that stays at range.','He shoots from where you are and dies less.'),
   s('Summon Felhunter','Casters must be stopped, or PvP.','Spell Lock is your only interrupt.'),
   s('Summon Voidwalker','You are questing.','He holds the enemy while you cast.'),
   s('Soul Link','Always, after summoning.','Your demon takes 30% of your damage, and both of you deal 3% more.'),
   only(s('Create Spellstone','On your weapon, as Affliction.','2% faster casts and more Shadow damage.'),{tree=1}),
   only(s('Create Firestone','On your weapon, if your filler is a Fire spell.','2% more critical strikes and more Fire damage.'),{notTree=1}),
   s('Curse of the Elements','On the boss, if no other warlock has it.','10% more magic damage for the whole raid.')},'Do not pull before your demon, your stones and the curse plan are ready.'),
  movement=guide(PULL..' You are good at this: most of your spells are instant.',{
   s('Corruption','It is missing.','Instant with Improved Corruption.'),
   s('Bane of Agony','It is missing and you use it.','Instant.'),
   s('Siphon Life','It is missing.','Instant.','Siphon Life'),
   s('Life Tap','You are not full on Mana and healthy.','The best time for it.'),
   s('Shadowburn','It is ready.','Instant.','Shadowburn'),
   s('Conflagrate','Immolate is on the target.','Instant.',{talent='Conflagrate',requires={'Immolate'}}),
   s('Death Coil','Nothing else is ready.','Instant damage and healing.')},'Do not Life Tap when you are about to be hit.'),
  interrupt=guide(STOP..' Only your Felhunter can do it.',{
   s('Spell Lock','Your Felhunter is out.','Blocks that magic school for 8 seconds.'),
   s('Death Coil','The caster can be feared.','3 seconds.'),
   s('Curse of Tongues','No one can stop the casts.','Casts take 60% longer.'),
   s('Fear','The caster can be feared and no other pack is near.','It cannot cast while it runs.')},'In a dungeon, a fear may bring the next pack.'),
  heal=guide(LIVE,{
   tip('You are under half your health.','Use your Healthstone.','It shares no cooldown with your spells. Make a new one after.','INV_Stone_04'),
   s('Sacrifice','Your Voidwalker is out and you are in trouble.','Absorbs up to 1931 damage.'),
   s('Death Coil','An enemy is on you.','Sends it away for 3 seconds and heals you.'),
   s('Drain Life','You have 5 quiet seconds.','Steady healing while you deal damage.'),
   s('Shadow Ward','Shadow damage is coming.','Absorbs 920.'),
   s('Soul Link','It is not active.','Your demon takes 30% of your damage.','Soul Link'),
   s('Howl of Terror','Several are on you and no other pack is near.','They run for up to 15 seconds.'),bandage},'Stop using Life Tap when the group takes heavy damage.'),
  resources=guide('Your health is your second Mana bar. Your healer pays for it.',{
   s('Life Tap','You have over half your health and miss that much Mana.','Tap a little and often, not five times at the end.'),
   s('Drain Life','You are questing.','Gives back the health you tapped.'),
   s('Drain Soul','You have few Soul Shards and the enemy is nearly dead.','A kill gives one. Keep 5 to 10.'),
   s('Siphon Life','The target will live.','Pays for a part of your taps.','Siphon Life'),
   s('Health Funnel','Your demon is low between pulls.','Cheaper than a new one.')},'Do not Life Tap yourself low just before a pull.'),
  utility=guide('Stones before the fight, curses in it.',{
   s('Create Soulstone','Before a boss.','Put it on a healer, so they can get up and raise the rest.'),
   s('Create Healthstone','Before the dungeon.','One for each player.'),
   s('Ritual of Summoning','Someone is far away.','Needs you and two others.'),
   s('Banish','A demon or elemental should stay out.','Up to 30 seconds.'),
   s('Seduction','A humanoid should stay out and your Succubus is out.','Up to 15 seconds.'),
   s('Curse of the Elements','The group has casters.','10% more magic damage on the target.'),
   s('Curse of Weakness','The tank takes many physical hits.','37 less damage per hit.')},'Only one curse per warlock on a target. Agree who takes which.'),
  kite=guide(RUN,{
   s('Curse of Exhaustion','It follows you.','30% slower for 12 seconds.','Curse of Exhaustion'),
   s('Death Coil','It reaches you.','3 seconds of head start.'),
   s('Fear','You have time for a short cast and no other pack is near.','It runs for up to 20 seconds.'),
   s('Corruption','You are running.','They die while you run. This is how you win.'),
   s('Howl of Terror','Several are close.','All of them run.')},RUNNOT),
  pvp=guide(PVP..' Time is on your side.',{
   s('Fear','One of them must stay out.','Damage over time can break it early.'),
   s('Spell Lock','They start a heal. Felhunter out.','8 seconds.'),
   s('Curse of Tongues','They are a caster.','60% longer casts.'),
   s('Curse of Exhaustion','They fight in melee.','30% slower.','Curse of Exhaustion'),
   s('Corruption','Every enemy.','Healers cannot keep up with all of it.'),
   s('Death Coil','They reach you, or are low.','Breaks their attack and heals you.'),
   s('Howl of Terror','Two or more are on you.','They all run.'),
   s('Drain Mana','A healer has been left alone.','It runs dry.'),kill},PVPNOT)},
 DRUID={
  setup=guide('Your form is your stance, armor and weapon. Buff before you shift.',{
   s('Mark of the Wild','Everyone, always.','More armor, stats and resistances for an hour.'),
   s('Thorns','The tank, always. It lasts 10 minutes.','Hurts every attacker, which also helps the tank\'s threat.'),
   only(s('Moonkin Form','Always in a fight.','10% more Arcane and Nature damage, 3% critical strikes for the raid and a lot of armor.'),{tree=1}),
   only(s('Cat Form','Always in a fight, behind the target.','Your damage form.'),{tree=2,role='damage'}),
   only(s('Dire Bear Form','Always while you tank.','Health and armor. You hold nothing outside it.'),{role='tank'}),
   only(s('Bear Form','You have not learned Dire Bear Form.','Health and armor. You hold nothing outside it.',{unless='Dire Bear Form'}),{role='tank'}),
   s('Faerie Fire','On the boss, if no one else has it up.','505 less armor for 40 seconds.'),
   only(s('Demoralizing Roar','On every enemy you tank.','They hit softer.'),{role='tank'})},'Leaving your form as a tank means you die or lose the enemies. Do it only when you hold nothing.'),
  movement=guide(PULL,{
   only(s('Moonfire','It is missing.','Instant.'),{tree=1}),
   only(s('Insect Swarm','It is missing.','Instant.','Insect Swarm'),{tree=1}),
   s('Rejuvenation','Someone is hurt and you can cast.','Instant.'),
   only(s('Swiftmend','Someone is low.','Instant.','Swiftmend'),{tree=3}),
   only(s('Dash','You must catch up in Cat Form.','60% faster.'),{tree=2}),
   only(s('Feral Charge','You are in Bear or Cat Form.','Brings you to the enemy.','Feral Charge'),{tree=2}),
   s('Travel Form','You are outdoors with a long way to go.','40% faster.')},'Every change of form costs Mana.'),
  interrupt=guide(STOP,{
   s('Feral Charge','Bear Form, and you are not right next to the caster.','Stops the cast and blocks that magic school for 4 seconds.','Feral Charge'),
   s('Bash','Bear Form, and the enemy can be stunned.','4 seconds.'),
   s('Hibernate','It is a beast or dragonkin and not the kill target.','Up to 40 seconds.')},'Outside Bear Form you have no interrupt. Tell your group.'),
  heal=guide(LIVE,{
   s('Barkskin','You are being hit.','20% less physical damage, and your casts are not slowed.'),
   s('Dire Bear Form','You are not the tank but an enemy is on you.','Armor and health until help comes.'),
   s('Bear Form','You have not learned Dire Bear Form.','Armor and health until help comes.',{unless='Dire Bear Form'}),
   s('Frenzied Regeneration','You are in Bear Form with Rage.','Health for Rage.'),
   s("Nature's Swiftness",'You or the tank are about to die.','Then Healing Touch at once.',"Nature's Swiftness"),
   s('Regrowth','You have two seconds.','A heal now and more after.'),
   s('Rejuvenation','You must keep moving.','Instant.'),potion},'You must leave your form to heal. Do it while the enemy is stunned or rooted.'),
  resources=guide('In Bear and Cat Form your Mana comes back while you fight.',{
   s('Innervate','You or a healer are under about 40% Mana.','Use it early, so it can be ready again.'),
   only(s('Shifting Power','You are in Cat Form with little Energy.','Energy for Mana.'),{tree=2}),
   only(s('Enrage','You are about to pull as a bear.','30 Rage, but less armor for 10 seconds.'),{role='tank'}),
   tip('Clearcasting is active.','Use your most expensive spell or attack: Regrowth or Wild Growth, Starfire, Shred.','It is free.','Spell_Shadow_ManaBurn'),
   only(s('Wrath','Nobody needs healing. Use rank 1.','Almost free, and each cast can bring Clearcasting for your next big heal.'),{role='healer'}),
   only(tip('Nobody is in danger.','Let your heals over time work and stop casting.','Your Mana comes back faster after 5 seconds.','INV_Drink_07'),{role='healer'})},'Do not change forms so often that no Mana is left.'),
  utility=guide('You can do a little of everything. Do it before it is urgent.',{
   only(s('Growl','An enemy leaves you.','Brings it back. Hit it straight after.'),{role='tank'}),
   s('Rebirth','A tank or healer died in the fight.','Only you can do this in combat.'),
   s('Remove Curse','A friend is cursed.','You and mages are the only ones who can.'),
   s('Abolish Poison','A friend is poisoned.','Keeps curing for 8 seconds.'),
   s('Cure Poison','You have not learned Abolish Poison.','Removes one.',{unless='Abolish Poison'}),
   s('Entangling Roots','A melee enemy should stay out.','Up to 27 seconds. It can still cast.'),
   s('Hibernate','A beast or dragonkin should stay out.','Up to 40 seconds.'),
   s('Soothe Animal','You want to pass a beast.','It notices you later.')},'Tell the group before you use Rebirth, so nobody uses two.'),
  kite=guide(RUN,{
   s("Nature's Grasp",'They are about to hit you.','The first one to hit you is rooted.'),
   s('Entangling Roots','One is still at range.','It stays there.'),
   s('Travel Form','You are slowed or outdoors.','Changing form frees you, and you are 40% faster.'),
   s('Bash','It has you. Bear Form.','4 seconds of head start.'),
   s('Dash','You are in Cat Form.','60% faster for 15 seconds.')},RUNNOT),
  pvp=guide(PVP,{
   only(s('Pounce','You are prowling behind them.','2 seconds of stun and a bleed.'),{tree=2}),
   s('Faerie Fire','They can hide.','They cannot, for 40 seconds.'),
   s('Entangling Roots','A melee player is at range.','Keeps them there.'),
   s('Travel Form','They slow or sheep you.','Changing form frees you, and in a form you cannot be sheeped.'),
   s('Bash','They heal or are low.','4 seconds. Bear Form.'),
   s('Feral Charge','They cast.','Stops it.','Feral Charge'),
   s('Barkskin','You need to heal under attack.','Your casts are not slowed.'),
   s('Hibernate','A hunter\'s pet or a druid in animal form is on you.','Up to 40 seconds.'),kill},PVPNOT)},
}
local previous=A.Situations
function A:Situations(class,index,role,base)
 local result=previous(self,class,index,role,base)
 for kind,recipe in pairs(situations[class] or {}) do
  local steps={}
  for _,step in ipairs(recipe.steps) do
   if (not step.role or step.role==role) and (not step.tree or step.tree==index) and step.notRole~=role and step.notTree~=index then steps[#steps+1]=step end
  end
  result[kind]=A.recipe(recipe.prepare,steps,recipe.avoid)
 end
 return result
end

-- A spell that comes from a talent is only shown with that talent, also where the list does not say so.
local function gate(class,value,seen)
 if type(value)~='table' or seen[value] then return end;seen[value]=true
 if value.kind=='Guide' and value.spell and not value.talent and FC.ForeverSpellCatalog.classes[class].talents[value.spell] then value.talent=value.spell end
 for _,child in pairs(value) do gate(class,child,seen) end
end
gate('DRUID',A.bear,{});gate('PRIEST',A.disciplineDamage,{})
for class in pairs(FC.ForeverSpellCatalog.classes) do
 for _,lists in ipairs({situations[class] or {},P[class] or {},V[class] or {}}) do gate(class,lists,{}) end
 FC.ReconcileForeverScenario(class,situations[class]);FC.ReconcileForeverScenario(class,P[class]);FC.ReconcileForeverScenario(class,V[class])
end
FC.ReconcileForeverScenario('DRUID',A.bear);FC.ReconcileForeverScenario('PRIEST',A.disciplineDamage)
