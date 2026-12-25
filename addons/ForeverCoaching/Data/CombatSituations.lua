local FC=ForeverCoaching
local A=FC.ScenarioActions
local step,recipe,basic=A.step,A.recipe,A.basic
local interrupts={
 SHAMAN={basic('Earth Shock','Your assigned enemy starts an interruptible cast; Earth Shock is ready, affordable and in range.','Stop the cast before it completes. Keep Earth Shock reserved until this assignment is over.')},
 MAGE={basic('Counterspell','Your assigned enemy starts an interruptible cast and Counterspell is ready and in range.','Stops that cast; do not overlap another player\'s assigned stop.')},
 ROGUE={basic('Kick','The assigned cast is interruptible, the caster is in melee, and you have Energy for Kick.','Reserve the Energy before the cast starts so the interrupt is available.')},
 WARRIOR={basic('Pummel','The assigned cast is interruptible and your stance, range and Rage permit Pummel.','Stop the cast before spending Rage on another attack.'),basic('Shield Bash','Pummel is not your usable interrupt, but your shield, stance, range and Rage permit Shield Bash.','Use the shield-based interrupt instead of attempting an unavailable Pummel.')},
 PRIEST={basic('Silence','Your assigned enemy can be silenced or interrupted by the current effect, and Silence is ready and in range.','Use the named stop; Dispel Magic is not an interrupt.','Silence')},
 DRUID={basic('Feral Charge','You are in the required Bear form, the enemy is casting an interruptible spell, range requirements are met, and the landing is safe.','Use the charge\'s cast-stop effect only when every form/range condition is met.','Feral Charge')},
 HUNTER={step('Scatter Shot','A nearby caster can be disoriented and incoming damage will not immediately break it.','Fire Scatter Shot at the caster.','The disorient can stop a cast on susceptible enemies. Assign a teammate a true interrupt for immune targets.','Scatter Shot')},
 WARLOCK={step('Spell Lock','Your active Felhunter has Spell Lock ready and can reach the assigned interruptible caster.','Command the Felhunter to use Spell Lock on that caster.','This is the pet\'s action; Shadow Bolt and Fear are not substitutes for a reliable assigned interrupt.')},
 PALADIN={step('Hammer of Justice','A dangerous cast is coming from an enemy that can be stunned.','Stun the caster with Hammer of Justice.','The stun can stop the cast on susceptible enemies. Assign a teammate an interrupt for stun-immune targets.')}
}
interrupts.WARLOCK[1].pet=true
local kite={
 SHAMAN=recipe('Choose a clear escape route; leave Earth Shock available if a caster must be interrupted.',{basic('Frost Shock','A melee enemy is pursuing you, can be slowed, and is in range.','Apply the slow before opening distance.'),basic('Earthbind Totem','Pursuing enemies are entering the totem\'s area and can be slowed.','Place the slow on the route they must cross.'),basic('Ghost Wolf','You need travel speed, can complete the form change safely, and no immediate cast takes priority.','Use the movement form to widen the gap.'),step(nil,'The pursuer is slowed and the safe route is clear.','Run toward safety. Resume casting only after the gap is secure.','Do not spend the distance gained by immediately standing still.')},'Do not try to kite a slow-immune enemy with Frost Shock alone.'),
 MAGE=recipe('Face a safe Blink destination and identify which enemy can be rooted.',{basic('Frost Nova','The melee pursuer is within its area and can be rooted.','Create the root window before escaping.'),basic('Blink','The destination is safe and you need immediate separation.','Open distance while the enemy cannot connect.'),basic('Frostbolt','You have a safe cast window and the pursuer can be slowed.','Refresh the ranged slow without letting the enemy reach melee.')},'Do not Blink into a wall or continue a hard cast after the pursuer reaches you.'),
 DRUID=recipe('Identify the pursuing enemy and a route where control will not pull another pack.',{basic('Entangling Roots','The pursuer can be rooted and you have time to finish the cast safely.','Stop its movement before repositioning.'),basic('Dash','You are in the required Cat form and the safe route is open.','Use speed to increase the separation.'),step(nil,'You are actively tanking enemies whose movement would endanger allies.','Do not kite through the group. Move the pack along the agreed route.','Tank positioning must preserve control of the pack.')},'Do not leave required Bear tanking just to cast a root while taking dangerous melee hits.'),
 HUNTER=recipe('Set the pet\'s target and choose a firing position beyond the pursuer\'s melee range.',{basic('Concussive Shot','The pursuer can be slowed and the shot is ready and in range.','Slow it before widening the gap.'),basic('Wing Clip','The pursuer has reached melee, can be slowed, and you can use Wing Clip safely.','Apply the close-range slow, then leave melee.'),basic('Arcane Shot','You are moving at valid ranged distance and the shot is ready.','Deal damage without stopping the kite.')},'Do not stop to cast Aimed Shot while the pursuer is about to reach you.'),
 ROGUE=recipe('Choose an escape route and preserve Energy for the control action.',{basic('Gouge','The pursuer is eligible, position requirements are met, and periodic damage will not immediately break it.','Use the short control window to leave melee.'),basic('Sprint','The safe route is clear and you need separation.','Run while the pursuer cannot reconnect.'),step(nil,'You have created separation but cannot safely re-enter melee.','Stay out until the danger passes; do not spend offensive cooldowns from out of range.','Kiting deliberately sacrifices melee damage to survive.')},'Do not break your own Gouge with an immediate attack before creating distance.'),
 WARRIOR=recipe('Choose a path that does not drag enemies across allies.',{basic('Hamstring','The melee pursuer is in range and can be slowed.','Apply the slow before moving away.'),basic('Piercing Howl','Several nearby pursuers can be affected and you have the resource to use it.','Slow the nearby group before opening distance.','Piercing Howl'),step(nil,'The slow has landed and you can move without exposing allies.','Move along the safe route. Use a defensive if the enemy reconnects.','The slow creates time; remaining in melee wastes it.')},'Do not kite a tanked pack into the healer\'s position.'),
 PALADIN=recipe('Choose a safe route and identify removable movement restrictions.',{basic('Hammer of Justice','The pursuer can be stunned and is in range.','Use the stun window to separate.'),basic('Blessing of Freedom','A removable movement restriction prevents your escape and the current effect can remove or prevent it.','Restore movement before trying to run.'),step(nil,'You are free to move and the pursuer is controlled.','Move to the safe position instead of starting another melee attack or Holy Light.','Spend the control window on separation.')},'Do not rely on Hammer of Justice against a stun-immune target.'),
 PRIEST=recipe('Choose a route toward friendly support and away from unpulled enemies.',{basic('Psychic Scream','Nearby pursuers can be feared and their escape paths will not create another pull.','Create separation rather than trying to heal through uninterrupted melee.'),basic('Power Word: Shield','You can receive the shield and need protection while moving.','Absorb incoming damage during the escape.'),step(nil,'The pursuer is controlled and the route is clear.','Run to safety or friendly help, then stop to heal only when a cast can finish safely.','Do not spend the fear window standing beside the enemy.')},'Do not fear enemies into another pack.'),
 WARLOCK=recipe('Check the enemy\'s fear eligibility and choose a route that does not pull another pack.',{basic('Death Coil','The pursuer can be affected and Death Coil is ready and in range.','Create a short escape/recovery window.'),basic('Fear','The pursuer can be feared, the path is safe, and you have time to complete the cast.','Control the enemy before opening distance.'),basic('Corruption','You are moving, Corruption is instant in your current setup, and the pursuer needs a fresh application.','Contribute damage without stopping the escape.')},'Do not start a Fear hard cast if the pursuer will kill you before it finishes.')
}
local heal={
 SHAMAN=recipe('Target the endangered ally and check whether a cast can finish before the next hit.',{basic('Nature\'s Swiftness','An immediate qualifying Nature heal is required and the cooldown is ready.','Prepare the instant response.','Nature\'s Swiftness'),basic('Healing Wave','Nature\'s Swiftness is active and the endangered ally is in range.','Spend the instant cast on the lifesaving target.'),basic('Lesser Healing Wave','The ally cannot wait for Healing Wave, but can survive the shorter cast.','Land the faster direct heal.'),basic('Healing Wave','No faster emergency response is needed and the ally can survive its cast.','Use the longer direct recovery when it has time to land.')},'Do not stop an assigned lethal enemy cast just to perform optional off-healing.'),
 DRUID=recipe('If you are tanking, arrange relief before leaving Bear Form to hard-cast a heal.',{basic('Nature\'s Swiftness','An immediate qualifying Nature heal is needed and you can safely perform the healing assignment.','Prepare the instant cast.','Nature\'s Swiftness'),basic('Healing Touch','The instant-heal effect is active, or the ally can survive the normal cast and you can safely cast it.','Land direct recovery on the endangered ally.'),basic('Rejuvenation','The ally needs continued recovery and can survive until useful ticks land.','Use periodic healing after urgent recovery is handled.')},'Do not use Rejuvenation alone when the ally will die before its healing can save them.'),
 PRIEST=recipe('Target the ally at risk and check shielding restrictions.',{basic('Power Word: Shield','The ally needs immediate protection and can receive your shield.','Protect before the next hit.'),basic('Flash Heal','The ally needs direct recovery and can survive until the short cast completes.','Land direct healing instead of another periodic refresh.'),basic('Renew','The immediate danger is controlled and the ally needs continued recovery.','Use periodic healing for sustained missing Health.')},'Do not replace an urgent direct response with Renew if the ally cannot survive until its ticks.'),
 PALADIN=recipe('Target the endangered ally. Check whether Flash of Light is sufficient and whether Holy Light has time to land.',{basic('Lay on Hands','An emergency heal is required, the cooldown is available, and the current effect\'s restrictions permit using it.','Use the emergency tool when ordinary casts cannot safely solve the danger.'),basic('Flash of Light','It will arrive in time and restore enough Health to survive the next hit.','Use the short direct heal when it solves the deficit.'),basic('Holy Light','More recovery is needed and the target can survive its cast.','Land the larger heal when its cast window exists.')},'Do not choose the smaller heal if it leaves the ally dead to the next hit.')
}
local selfRecovery=recipe('Create a safe recovery window before trying to heal yourself.',{step(nil,'You have a usable Healthstone or healing potion, need immediate Health, and its cooldown permits it.','Use the Healthstone or healing potion from your inventory.','Use an actual available recovery item; this does not assume the item is present.'),step(nil,'You have a bandage, can safely channel without incoming damage, and current bandage restrictions permit it.','Use the bandage during that safe window.','Damage can interrupt the channel; it is not an answer while an enemy is still hitting you.')},'Do not channel a bandage under continuous damage or assume your damage spec has a healing spell.')
local pvpControl={
 SHAMAN={basic('Purge','The enemy has a removable beneficial Magic effect that your team must remove, and you can afford the cast.','Strip the specific effect before continuing the kill sequence.'),basic('Frost Shock','A melee enemy must be peeled from your ally and can be slowed.','Use the slow to give the ally room to move.')},
 MAGE={basic('Polymorph','The assigned off-target is not already controlled, is eligible, is not taking periodic damage, and your team will not break the control.','Remove that opponent from the exchange before committing damage.'),basic('Counterspell','The assigned enemy healer or caster begins a dangerous interruptible cast.','Stop the cast instead of spending another damage global.')},
 DRUID={basic('Cyclone','The assigned control target can be affected and the current effect will not block your team\'s planned kill or healing.','Coordinate the control window; the target\'s interaction rules matter.','Cyclone'),basic('Entangling Roots','A melee opponent is pursuing your teammate and can be rooted.','Peel that opponent before resuming your own throughput.')},
 PRIEST={basic('Dispel Magic','The agreed friendly or hostile Magic effect can be removed and removal helps the current exchange.','Remove the specific effect rather than dispelling blindly.'),basic('Psychic Scream','Nearby opponents can be feared and your team has a safe plan for the resulting control.','Use the control to peel or create a coordinated kill window.')},
 PALADIN={basic('Hammer of Justice','The agreed control target can be stunned and the stun will not be wasted by immunity or overlapping control.','Create the coordinated control window.'),basic('Blessing of Freedom','Your teammate is hindered by a movement restriction the effect can address and needs to escape or connect.','Restore the teammate\'s ability to move.')},
 ROGUE={basic('Kick','The assigned enemy healer or caster begins an interruptible cast while in melee reach.','Stop the named cast before spending Energy on damage.'),basic('Kidney Shot','You have combo points, the target can be stunned, and the team has called the control window.','Spend the finisher on control instead of damage when the setup requires it.')},
 WARRIOR={basic('Pummel','The assigned healer or caster begins an interruptible cast and your current requirements are met.','Prevent the cast before continuing damage.'),basic('Hamstring','The enemy can be slowed and must be kept away from an ally or within melee reach.','Control distance instead of blindly chasing.')},
 HUNTER={basic('Freezing Trap','The assigned opponent is eligible and your team and pet will not break the control.','Create off-target control before focusing the kill target.'),basic('Concussive Shot','The enemy can be slowed and must be peeled or kept within your team\'s control.','Manage distance while preserving safe ranged positioning.')},
 WARLOCK={basic('Fear','The assigned opponent can be feared and the resulting movement will not ruin your team\'s setup.','Create coordinated off-target control.'),basic('Death Coil','An eligible opponent must be stopped briefly so you or an ally can survive or complete the setup.','Use the actual short control/recovery window instead of another hard cast.')}
}
local function copySteps(steps)local result={} for _,s in ipairs(steps or {}) do result[#result+1]=s end return result end
-- Situational applications drawn from the Forever class ability guides.
-- These supplement the spec priority, and still pass through its talent filters.
local contextual={
 DRUID={
  movement=step('Travel Form','You are outdoors, the route is clear, and shifting will not leave your group without its tank.','Shift into Travel Form for the relocation.','Cover ground quickly while moving between positions.'),
  heal=step('Swiftmend','An injured ally has an eligible heal over time and needs immediate recovery.','Swiftmend that ally.','Land an instant heal while moving or before a hard cast would finish.','Swiftmend'),
  resources=step('Innervate','You or an assigned healer have spent enough Mana to benefit and will need more before combat ends.','Innervate the agreed recipient.','Recover resources before the recipient runs dry.'),
 },
 HUNTER={
  utility=step('Feign Death','You have pulled threat and the tank is ready to retake the enemy.','Feign Death and check your pet separately.','This can clear your own threat. Your pet keeps its threat.'),
  pvp=step('Deterrence','A melee attacker has reached you and you need time to escape.','Use Deterrence and move out of melee.','Use the defensive window to reposition.','Deterrence'),
 },
 MAGE={
  kite=step('Cone of Cold','Several pursuers are in front of you and can be slowed.','Turn toward the pursuers, cast Cone of Cold, then keep moving.','The cone slows multiple enemies without requiring a stationary cast.'),
  utility=step('Remove Lesser Curse','An ally is affected by a dangerous removable curse.','Cast Remove Lesser Curse on that ally.','Remove the curse before its next damaging tick or mechanic.'),
 },
 PALADIN={
  heal=step('Holy Shock','An ally needs immediate healing and you lack time for Flash of Light.','Cast Holy Shock on the injured ally.','The instant heal buys time to reposition or follow up.','Holy Shock'),
  utility=step('Blessing of Protection','A healer or caster is being hit by physical attacks and your group has a plan to regain control.','Protect the endangered caster with Blessing of Protection.','It prevents physical damage and temporarily disables physical attacks. Coordinate before using it on a tank.'),
  pvp=step('Voice of Truth','A dangerous heal is coming up and an opposing interrupt or silence is likely.','Use Voice of Truth before starting the cast.','Create a window to cast through an interrupt or silence.','Voice of Truth'),
 },
 PRIEST={
  heal=step('Penance','The tank needs quick healing and you can safely channel.','Channel Penance on the injured tank.','The healing ticks stabilize the target and can shorten the wait to shield again.','Penance'),
  movement=step('Power Word: Shield','An ally can receive your shield and is taking damage while you reposition.','Shield the ally while moving.','Absorb damage until you can stop to cast a heal.'),
 },
 ROGUE={
  pvp=step('Blind','The off-target is vulnerable and your team can keep damage off them.','Blind that opponent before your team commits to the kill target.','Create a temporary numbers advantage or space to recover.'),
  kite=step('Gouge','A pursuer is in melee, facing you, and will stay free of damage that breaks the effect.','Gouge the pursuer and move away.','The disorient creates space to escape or reset.'),
  resources=step('Shank','You have an off-hand weapon and enough room below your Energy cap.','Use Shank to recover Energy.','Recover Energy before a finisher or an assigned Kick.'),
 },
 SHAMAN={
  utility=step('Tremor Totem','An upcoming fear, charm, or sleep threatens party members who can stay in range.','Place Tremor Totem near the affected party before the effect lands.','Its pulses help allies recover from those effects.'),
  resources=step('Mana Tide Totem','Several nearby Mana users can benefit and the group will stay in range.','Drop Mana Tide Totem, then restore your planned water totem when it expires.','Recover Mana early enough to use it during the fight.','Mana Tide Totem'),
 },
 WARLOCK={
  kite=step('Curse of Exhaustion','An enemy can be slowed and needs peeling from you or an ally.','Apply Curse of Exhaustion before moving out of reach.','Build separation without standing still for Fear.','Curse of Exhaustion'),
  heal=step('Death Coil','A susceptible enemy is in range and you need immediate self-recovery.','Use Death Coil on the enemy.','The instant hit heals you and briefly gives you room to recover.'),
 },
 WARRIOR={
  interrupt=step('Concussion Blow','The dangerous caster can be stunned, and your other stops are unavailable.','Stun the caster with Concussion Blow.','Use this for stun-vulnerable trash. Stun-immune enemies still need a true interrupt.','Concussion Blow'),
  pvp=step('Disarm','A weapon-dependent enemy is about to commit to a damage window.','Disarm that enemy.','Reduce their weapon pressure while you or your teammate recover.'),
 },
}
function A:Situations(class,index,role,base)
 local result={};for key,value in pairs(base) do result[key]=value end
 result.aoe=recipe((role=='healer' and 'Several allies are under group damage. ' or 'Three or more enemies may be damaged together. ')..base.group.prepare,base.group.steps,base.group.avoid)
 local interruptSteps=interrupts[class] or {}
 result.interrupt=recipe('Identify the exact cast you are assigned to stop. Reserve the named interrupt and its resource cost.',interruptSteps,'Do not count a slow, dispel or stun as a guaranteed interrupt against an immune target.')
 result.kite=kite[class]
 result.heal=heal[class] or selfRecovery
 local cleave=copySteps(base.single.steps)
 if role=='healer' then
  result.cleave=recipe('Keep both injured allies in range. Use group recovery only when its targets are close enough to benefit.',base.group.steps,'Do not switch to damage while the assigned allies need healing.')
 elseif role=='tank' then
  result.cleave=recipe('Hold both assigned enemies. Position them where your group can attack safely.',base.group.steps,'Keep controlled enemies outside your area attacks.')
 else
  local extra={
   SHAMAN=index==2 and basic('Fire Nova','Both enemies can be hit safely and are within range of your active fire totem.','Add cleave damage while keeping melee uptime.') or basic('Chain Lightning','Both intended enemies are in jump range and no controlled enemy will be hit.','Hit the second enemy without sacrificing your priority target.'),
   MAGE=basic('Living Bomb','The secondary enemy needs a fresh application, will survive useful ticks, and the explosion will not hit controlled targets.','Add sustained damage to the second target without blindly casting an area spell.','Living Bomb'),
   DRUID=index==2 and basic('Rake','Your primary-target combo points have been spent and the secondary enemy will survive useful bleed ticks.','Apply the secondary bleed without wasting accumulated primary-target combo points.') or basic('Moonfire','The secondary enemy will live for useful ticks and does not have your application.','Add a useful periodic effect before returning to the priority target.'),
   ROGUE=index==2 and basic('Blade Flurry','The second enemy is in cleave reach and both targets may be damaged.','Activate the named two-target cleave.','Blade Flurry') or nil,
   WARRIOR=basic('Cleave','Exactly two assigned enemies are in reach and the Rage cost will not prevent the next required interrupt or defensive.','Spend excess Rage on the extra target while preserving required actions.'),
   HUNTER=basic('Multi-Shot','The two intended enemies are in valid coverage and any additional possible hit is safe.','Use the extra shot without breaking a trap or pulling another enemy.'),
   WARLOCK=index==3 and basic('Bane of Havoc','There is a durable secondary enemy and you have learned Bane of Havoc.',
    'Mark that enemy so your damage to the priority target can also hit it. Keep your main rotation on the kill target.','Bane of Havoc')
    or basic('Corruption','The secondary enemy will survive useful ticks and needs your fresh application.','Maintain a second-target effect, then return to the kill target.'),
   PALADIN=basic('Divine Storm','Both assigned enemies are within its area and no controlled enemy will be hit.','Apply the named melee area attack to the two useful targets.','Divine Storm'),
   PRIEST=basic('Shadow Word: Pain','The secondary enemy will live for useful ticks and needs your periodic effect.','Add sustained damage without repeatedly changing targets for no gain.')
  }
  local affliction=class=='WARLOCK' and index==1 and A.afflictionCleave
  if affliction then
   for i=#affliction,1,-1 do table.insert(cleave,1,affliction[i]) end
  elseif extra[class] then table.insert(cleave,1,extra[class]) end
  result.cleave=recipe('Keep one primary kill target. Only add damage to the second enemy when that enemy may be hit.',cleave,'Do not abandon priority-target damage or break control just because two enemies are present.')
 end
 -- A written two-target guide replaces the one derived from the single-target list.
 if base.cleave then result.cleave=base.cleave end
 local pvp=copySteps(pvpControl[class])
 if role~='tank' then for _,s in ipairs(base.single.steps) do pvp[#pvp+1]=s end end
 result.pvp=recipe('Agree the kill target and off-target control with your team. Check range, line of sight and active control immunity before committing.',pvp,'Do not break your team\'s control, overlap a stop without a reason, or keep hard-casting while a melee opponent can connect.')
 for kind,action in pairs(contextual[class] or {}) do
  local existing=result[kind]
  local steps={}
  for _,original in ipairs(existing.steps) do
   if original.spell~=action.spell then steps[#steps+1]=original end
  end
  table.insert(steps,kind=='interrupt' and #steps+1 or 1,action)
  result[kind]=recipe(existing.prepare,steps,existing.avoid)
 end
 return result
end
