-- Concise original practice summaries of the linked Wowhead Forever guides.
-- Reviewed 2026-11-04. Current Blizzard tuning and the verified spell catalog
-- take precedence over older guide text; see docs/research/wowhead-guides.md.
local FC=ForeverCoaching
local A=FC.ScenarioActions
if not A or not FC.ForeverSpellCatalog then return end
local root='https://www.wowhead.com/forever/guide/classes/'
local function step(class,name,when,why,url,talent)
 local value=A.basic(name,when,why,talent);value.guideUrl=root..url;return value
end
local rogue='rogue/combat/rotation-cooldowns-pve-dps'
A.profiles.ROGUE[2].single=A.recipe('Apply weapon poisons, arrange your Kick assignment and track Slice and Dice.',{
 A.step('Slice and Dice','You have Combo Points and the attack-speed buff needs applying or refreshing.','Cast Slice and Dice on yourself.','Maintains weapon-swing uptime before spending spare points on direct damage.'),
 step('ROGUE','Shank','Energy restoration will fit below your cap and the attack is ready.','Use the current launch resource tool without overcapping Energy.',rogue),
 step('ROGUE','Sinister Strike','You have space for Combo Points and enough Energy left for assigned utility.','Build toward the next useful finisher.',rogue),
 step('ROGUE','Eviscerate','Slice and Dice will stay active, and spare Combo Points can be spent on immediate damage.','Spend excess points after securing your attack-speed uptime.',rogue)},'Do not let Slice and Dice expire merely to spend another damage finisher.')
for _,value in ipairs(A.profiles.ROGUE[2].single.steps)do if value.spell~='Shank'then value.guideUrl=root..rogue else value.tuningUrl=FC.ForeverSpellCatalog.notesUrl end end
FC.ForeverSpellNotes.ROGUE['Slice and Dice']='Maintain this attack-speed buff before spending spare Combo Points on Eviscerate.'
local fury='warrior/fury/rotation-cooldowns-pve-dps'
table.insert(A.profiles.WARRIOR[2].single.steps,1,A.step('Battle Shout','Your assigned attack-power buff is missing or needs refreshing.','Keep Battle Shout active.','Supports your own and your group\'s physical attacks.'))
A.profiles.WARRIOR[2].single.steps[#A.profiles.WARRIOR[2].single.steps+1]=step('WARRIOR','Heroic Strike','Rage is above 65 and spending it will leave enough for core attacks and required utility.','Use excess Rage without starving higher-priority actions.',fury)
local fire='mage/fire/rotation-cooldowns-pve-dps'
table.insert(A.profiles.MAGE[2].single.steps,1,step('MAGE','Scorch','Improved Scorch is selected and its assigned debuff needs stacks or a refresh.','Build the Fire vulnerability before committing the damage window.',fire,'Improved Scorch'))
for _,value in ipairs(A.profiles.MAGE[2].single.steps)do if value.spell=='Pyroblast'then value.when='Three Heating Up stacks are observed and the remaining cast can finish safely.';value.guideUrl=root..fire end end
FC.WowheadGuideReview={reviewed='2026-11-04',primary='Wowhead Forever',
 accepted={root..rogue,root..fury,root..fire,root..'druid/feral/rotation-cooldowns-pve-dps',root..'warlock/destruction/rotation-cooldowns-pve-dps'},
 conflicts={
  {url=root..'shaman/elemental/rotation-cooldowns-pve-dps',excluded='Lava Burst',reason='Removed by the launch tuning.'},
  {url=root..'druid/feral/rotation-cooldowns-pve-dps',excluded='Berserk',reason='Removed by the launch tuning.'},
  {url=root..'paladin/retribution/rotation-cooldowns-pve-dps',excluded='Twist of Light',reason='Removed; old seal behavior is not imported.'},
 }}

-- Cross-checked with the corresponding Forever Mobalytics guides and the
-- applicable MythicSim presets. Keep the conditions in our own words.
local function promote(class,profile,kind,name,when,why,talent,lessonKey)
 if not FC.ForeverSpellCatalog.classes[class].spells[name] then return end
 local list=profile[kind].steps
 for i=#list,1,-1 do if list[i].spell==name then table.remove(list,i) end end
 local action=A.basic(name,when,why,talent)
 if lessonKey then action.whenKey=lessonKey..'.when';action.whyKey=lessonKey..'.why' end
 table.insert(list,1,action)
end
local revisions={
 WARRIOR={
  {1,'single','Mortal Strike','Mortal Strike is ready, you are in melee and have Rage. Reserve enough Rage for the next important attack or stop.','Keep your main attack available between Rend refreshes and conditional Overpower casts.','Mortal Strike'},
  {1,'single','Slam','Your main attacks are unavailable and Slam fits without costing an important weapon swing.','Use it to fill the gap between Mortal Strike and available Overpower casts.'},
  {1,'group','Whirlwind','You are in Berserker Stance and several permitted enemies are within melee range.','Hit the pack after setting up Sweeping Strikes when it is available.'},
  {1,'group','Sweeping Strikes','A second permitted enemy is in reach and you can follow with damaging melee attacks.','Use the cleave window while both enemies can be hit.','Sweeping Strikes'},
  {2,'single','Bloodthirst','Bloodthirst is ready, you have Rage, and no execute opportunity or mechanic takes priority.','It is a core Fury attack outside execute opportunities.','Bloodthirst'},
  {3,'group','Thunder Clap','The assigned pack is in range and every enemy in the area may be hit.','Establish area threat and keep the pack under control.'},
 },
 PALADIN={
  {1,'group','Holy Shock','An ally marked by Light\'s Vigil is in range and their party has taken damage.','Holy Shock consumes the mark to heal that party. Use a direct heal when damage is isolated.','Holy Shock'},
  {1,'group',"Light's Vigil",'You expect several members of the same party to take damage soon.','Mark a member of that party, then Holy Shock that ally after the damage lands.',"Light's Vigil"},
  {1,'single','Holy Shock','An ally needs immediate healing, or your setup calls for Holy Shock as follow-up to Light’s Vigil.','Use the instant heal when a hard cast is too slow.','Holy Shock'},
  {2,'single','Judgement','Your tank seal is active and the priority enemy is in range.','Apply the seal’s threat effect while maintaining a shield and preparing for blockable hits.'},
  {2,'single','Holy Strike','The assigned enemy is in melee range and you need focused threat.','Use the instant Holy hit while keeping the enemy positioned for the party.'},
  {2,'group','Consecration','The pack will stay in its area and controlled enemies are outside it.','Use it to establish sustained pack threat. Use Judgement to pick up a loose enemy or Holy Shield if several enemies are attacking you.'},
  {3,'single','Judgement','Your damage seal is active and the priority enemy is in range.','Use your seal’s effect on the target you intend to kill.'},
  {3,'single','Holy Strike','You are in melee range and the strike is ready.','Keep this weapon-based Holy hit working between Judgements.'},
  {3,'group','Holy Wrath','Several nearby Undead or Demons can safely be hit and you have time to cast.','Use this situational attack on eligible packs; use Consecration on ordinary packs.'},
 },
 HUNTER={
  {1,'group','Explosive Trap','You can safely place the trap under a pack that will stay in its damage area.','Use it when the trap cooldown is free of control assignments. Channel Volley from range afterward.'},
  {2,'group','Explosive Trap','The pack will stay in its damage area and stepping in to place it is safe.','Place it before returning to range for Volley. Skip it when positioning or a control assignment takes priority.'},
  {1,'single','Serpent Sting','Your Sting is missing and the target will survive the damage ticks.','Refresh when useful, then return to your hawk and shot priorities.'},
  {2,'single','Serpent Sting','Your Sting is missing and the target will live long enough to benefit.','Maintains damage and can support Mana return when Rapid Recuperation is learned.'},
  {3,'single','Immolation Trap','The target will trigger the trap safely and it will not break an assignment.','Adds damage while you use your melee attacks and respond to Mongoose Bite availability.'},
  {3,'group','Explosive Trap','Several permitted enemies will stay within the trap’s damage area.','Use area damage on the pack. Weave ranged shots only when movement will preserve melee uptime.'},
 },
 ROGUE={
  {1,'single','Slice and Dice','You have combo points and the attack speed buff is missing or about to expire.','Secure swing and poison uptime before committing spare points to damage.'},
  {2,'group','Blade Flurry','A second enemy may be damaged and both targets will remain reachable.','Use the cleave window on useful attacks. Keep Energy for your assigned Kick.','Blade Flurry'},
  {3,'single','Hemorrhage','You have Energy and room for combo points, and the target can be attacked safely.','Use it between useful Garrote or Rupture refreshes and keep Slice and Dice active.','Hemorrhage'},
  {3,'single','Slice and Dice','You have combo points and the buff is missing or about to expire.','Keep swings and poison applications flowing before spending points on Rupture or Death Mark.'},
 },
 DRUID={
  {1,'single','Insect Swarm','You have learned the spell and the target will survive useful periodic ticks.','Apply it on durable targets before returning to the appropriate Eclipse cast.','Insect Swarm'},
  {2,'single','Rake','Your bleed is missing and the enemy will last long enough for it to tick.','Maintain useful bleeds and spend Energy on Shred or an appropriate finisher between applications.'},
  {2,'single','Rip','You have five combo points and the target can survive most of the bleed.','Keep Rip ticking on long targets. Spend spare time building points for its next application.'},
  {3,'single','Swiftmend','An injured ally has an eligible heal over time and needs immediate recovery.','Use it before the incoming hit if it will land in time.','Swiftmend'},
  {3,'group','Tranquility','Several members of your own party are taking sustained damage, are nearby, and you can channel safely.','Save the channel for sustained party damage. Use Wild Growth on the party that needs it when you do not need the longer channel.'},
 },
 SHAMAN={
  {1,'group','Magma Totem','Several permitted enemies are grouped within reach of your fire totem.','Place it near the pack so its pulses and Fire Nova can reach the intended enemies.'},
  {2,'group','Magma Totem','Several permitted enemies will stay within range of your fire totem.','Use this fire slot for pack damage and position it so Fire Nova can hit safely.'},
  {1,'single','Chain Lightning','Clearcasting is active, Lightning Mastery is inactive, and a cast will hit only permitted enemies.','Use the discounted cast when safe. Lightning Bolt remains your regular filler.'},
  {2,'single','Flame Shock','The target will survive enough ticks and an assigned Earth Shock interrupt is not due.','Maintain the damage effect on durable enemies without losing a needed stop.',nil,'scenario.enhancement.flame_shock'},
  {3,'group','Chain Heal','Multiple injured allies are close enough for useful jumps.','Start on an injured ally with Riptide when the jumps can still reach the group. Switch to a direct heal when damage is isolated.'},
 },
 PRIEST={
  {1,'single','Penance','The tank needs a quick recovery and you can stay still for the channel.','Use the healing ticks to stabilize the tank and shorten Weakened Soul so you can shield them again sooner.','Penance'},
  {1,'single','Power Word: Shield','The ally can receive your shield and is about to take damage.','Absorb damage before it lands. Use Penance or a direct heal for missing Health.'},
  {2,'group','Prayer of Mending','A target will take another hit and the bounce can reach allies who benefit.','Set it up before predictable group damage instead of assuming it gives an immediate direct heal.'},
  {2,'group','Holy Nova','Several injured party members are already close and need immediate healing while you move.','Use it when the short radius covers your party. Use Prayer of Healing when you can cast and need larger party recovery.','Holy Nova'},
  {3,'single','Devouring Plague','It is learned, your target will survive the ticks and its current application needs replacing.','Keep your periodic effects working before filling with Mind Blast and Mind Flay.'},
 },
 MAGE={
  {1,'group','Flamestrike','The tank can hold the pack in one place and you have time to finish the cast.','Lay down area damage before moving in for Arcane Explosion if melee range is safe.'},
  {2,'group','Blast Wave','You have learned the talent, several permitted enemies are nearby, and stepping in is safe.','Use the instant area hit between Flamestrike casts. Keep controlled enemies outside the blast.','Blast Wave'},
  {2,'single','Fire Blast','You can hit safely and have room for another Heating Up stack.','Build toward a faster Pyroblast. At three stacks, look for a safe opening to spend them.','Heating Up'},
  {3,'group','Ice Lance','Your Blizzard has triggered Fingers of Frost and a priority enemy needs damage.','Spend a qualifying charge for a stronger instant hit between your pack casts.','Ice Lance'},
  {3,'group','Cone of Cold','Several permitted enemies are in front of you and you can safely get into range.','Hit and slow the pack. Use Blizzard when you need to stay at range or can safely sustain its channel.'},
  {1,'single','Arcane Missiles','Missile Barrage is active and you can complete the channel safely.','Spend the proc before adding more expensive Arcane Blast stacks.','Missile Barrage'},
  {2,'single','Pyroblast','Heating Up has reduced the cast time enough for the safe window.','Use the shortened Pyroblast before the proc is wasted.','Heating Up'},
  {3,'single','Ice Lance','The target meets your current Shatter or Ice Lance condition, or you need an instant attack while moving.','Use it when the bonus or movement warrants it. Otherwise return to Frostbolt.','Ice Lance'},
 },
 WARLOCK={
  {1,'group','Corruption','Secondary targets can safely be damaged and will survive several ticks.','Spread the DoT on durable targets; use a channel when the pack is stacked and the channel can deliver useful ticks.'},
  {1,'group','Hellfire','Three or more enemies are stacked near you, the tank has control, and you can handle the self-damage.','Channel as soon as a short-lived pack is in range. If it will last, apply useful DoTs during the approach first. Use Rain of Fire if you need to stay back.'},
  {2,'group','Rain of Fire','The pack will stay stacked but Hellfire range or self-damage would be unsafe.','Channel from range and keep controlled enemies outside the area.'},
  {2,'group','Hellfire','Three or more targets are close, the tank has control, and your Health can support the channel.','Deal damage across the pack from inside it. Use Rain of Fire from range when moving in is risky.'},
  {3,'group','Bane of Havoc','A second permitted enemy will live long enough to benefit from the damage transfer.','Mark the secondary target and focus the priority enemy. Use Hellfire when the pack is stacked and melee range is safe.','Bane of Havoc'},
  {3,'group','Hellfire','A large pack is close, its enemies can all be hit, and you can safely sustain the channel and its self-damage.','Channel in place while the tank holds the pack. Use Rain of Fire from range when stepping in is unsafe.'},
  {1,'single','Wrack','Corruption and Bane of Agony are active and you have a safe channel window. Add Siphon Life if learned and useful.','Wrack accelerates those periodic ticks while you channel. Keep the effects active before committing to the channel.','Wrack'},
  {2,'single','Immolate','The target will last for useful ticks and does not have your active effect.','Maintain the periodic effect and choose Searing Pain or Shadow Bolt for your build’s main damage school.'},
  {3,'single','Shadowburn','A Soul Shard is available and the target is safe to hit. Check the Fire damage follow-up if your build has Shadow and Flame.','Use the instantaneous hit and plan your Fire casts around the resulting bonus where applicable.','Shadowburn'},
 },
}
for class,entries in pairs(revisions) do
 for _,entry in ipairs(entries) do
  local index,kind,name,when,why,talent=(unpack or table.unpack)(entry)
  promote(class,A.profiles[class][index],kind,name,when,why,talent,entry[7])
 end
end
local warlockSpecs={'affliction','demonology','destruction'}
local affliction=A.profiles.WARLOCK[1]
local agony=A.basic('Bane of Agony','A target without your Bane will live long enough for the burn to ramp up.',
 'Pair it with Amplify Curse when available. Choose this Bane for Wrack or when Doom would expire after the fight.')
local corruption=A.basic('Corruption','The target will survive useful ticks and is missing your Corruption.',
 'Keep it on targets that will live long enough for the damage to add up.')
local siphon=A.basic('Siphon Life','The enemy will survive several ticks and your Siphon Life is missing.',
 'Adds steady damage and recovery. Skip it on enemies about to die.','Siphon Life')
local elements=A.basic('Curse of the Elements','You are assigned this curse and it needs applying.',
 'Keep your assigned raid debuff up. A group built around physical damage may assign Curse of Recklessness instead.')
local trance=A.basic('Shadow Bolt','Shadow Trance is active.',
 'Use the instant cast between DoT refreshes, then return to your main channel or cast.')
local tap=A.basic('Life Tap','You need Mana for upcoming casts and have enough Health to spare.',
 'Fit it between damage casts or while moving. Tap only for Mana you expect to spend.')
local doom=A.basic('Bane of Doom','The enemy is missing your Bane and will survive at least another minute.',
 'Doom needs time to deliver its delayed hit. Choose Bane of Agony when the fight will end sooner.')
local immolate=A.basic('Immolate','The priority enemy will survive the burn and is missing your Immolate.',
 'Keep the Fire effect active on durable enemies.')
local warlock=A.profiles.WARLOCK
warlock[2].single=A.recipe('Confirm which demon and filler belong to your Fire or Shadow build.',{
 A.basic('Searing Pain','Demonic Brand needs applying or refreshing. If you play Fire, also use Searing Pain to fill gaps.',
  'Brand the target for your demon. The Fire build continues using Searing Pain after its effects are in place.'),
 doom,agony,elements,immolate,
 A.basic('Soul Fire','You play the Fire build and Decimation has triggered. Take the cast before the proc expires.',
  'The proc makes Soul Fire a practical finishing cast.','Decimation'),
 corruption,tap,
 A.basic('Shadow Bolt','You play the Shadow build and the target has your useful effects.',
  'Fill gaps with Shadow Bolt and refresh the Brand with Searing Pain when needed.'),
},'On short-lived enemies, skip periodic effects that will barely tick.')
warlock[3].single=A.recipe('Confirm the raid curse and estimate how long the enemy will live.',{
 doom,agony,elements,immolate,corruption,
 A.basic('Conflagrate','Immolate is active and Conflagrate is ready.',
  'Use the instant Fire hit, and check whether your Shadow and Flame talents preserve Immolate.','Conflagrate'),
 A.basic('Shadowburn','Shadowburn is ready and you have a Soul Shard to spend.',
  'Use it before returning to Incinerate. Check whether Shadow and Flame improves your follow-up.','Shadowburn'),
 tap,A.basic('Incinerate','No damage effect is due for a refresh and your higher-priority attacks are unavailable.',
  'Fill the gap with Incinerate while your Fire effects keep working.'),
},'Save Soul Shards for casts that benefit the encounter.')
local wrack=A.basic('Wrack','Your periodic effects are active on the priority target and no refresh is due.',
 'Channel to accelerate your Corruption, Bane of Agony and Siphon Life on that target. Break the channel for a refresh or an assigned mechanic.','Wrack')
affliction.single=A.recipe('Start Shadow Bolt so it lands after the tank engages. Keep your periodic effects active on the priority target.',
 {agony,elements,corruption,siphon,trance,tap,wrack},'Keep Wrack on the priority target when fighting two enemies.')
affliction.withoutWrack={}
for key,value in pairs(affliction) do
 if key~='withoutWrack' then affliction.withoutWrack[key]=value end
end
affliction.withoutWrack.single=A.recipe('Time your opening Shadow Bolt to land after the tank engages and send your demon in with it.',{
 doom,
 agony,elements,corruption,siphon,
 A.basic('Immolate','The priority target will survive useful ticks and your burn needs applying.','Let an instant Shadow Trance bolt or a needed Improved Shadow Bolt refresh go first.'),
 tap,A.basic('Shadow Bolt','No DoT refresh is due, or Shadow Trance gives you an instant cast.','Fill gaps between refreshes with Shadow Bolt and use instant procs as they come up.'),
},'Use one damage Bane per enemy and keep your pet away from controlled targets.')
A.afflictionCleave={
 A.basic('Corruption','Both enemies will live long enough for Corruption to tick.','Keep it on the primary target and spread it to the second. Return to the priority target for your filler.'),
 A.basic('Bane of Agony','The secondary target will remain alive for roughly 30 seconds.','Use it on a durable second target while keeping your main-target rotation going.'),
 A.basic('Siphon Life','The secondary enemy can be damaged safely and is expected to last roughly 30 seconds.','Spread the damage and self-healing effect while keeping your focus on the kill target.','Siphon Life'),
}
local group=affliction.group.steps
table.insert(group,1,A.basic('Bane of Agony','The pack will last long enough for the Bane to ramp up, and the enemies are still approaching.',
 'Apply it to enemies likely to survive the longest before you start your area channel.'))
table.insert(group,1,A.basic('Siphon Life','A large pack will live through several ticks and you can apply it as the enemies approach.',
 'Layer it on durable targets alongside Corruption. Skip these applications on short packs.','Siphon Life'))
group[#group+1]=trance
for index,profile in ipairs(A.profiles.WARLOCK) do
 for _,action in ipairs(profile.group.steps) do
  if action.spell=='Hellfire' then
   action.learnEffect='Channels Fire damage around you, hitting nearby enemies and damaging you as well.'
   action.guideUrl=root..'warlock/'..warlockSpecs[index]..'/rotation-cooldowns-pve-dps'
  end
 end
end

-- Forever 1.60.1 guide audit. Lists here preserve decision order; conditions
-- come from the individual guide and the existing Forever spell model.
local function guideAction(name, kind, condition, reason, talent, requires)
 local action=A.basic(name,condition,reason,talent)
 action.kind=kind;action.requires=requires
 return action
end
local g=guideAction
local function replace(profile, field, steps)
 local original=profile[field]
 profile[field]=A.recipe(original.prepare,steps,original.avoid)
end
local function chapter(profile, field, title, mode, prepare, steps)
 profile[field]=A.recipe(prepare,steps,'Adjust to your assignment and the enemy’s remaining lifetime.')
 profile[field].title=title;profile[field].mode=mode
end
local function order(profile, field, ...)
 local old, byName, steps = profile[field].steps, {}, {}
 for _,action in ipairs(old) do if action.spell and not byName[action.spell] then byName[action.spell]=action end end
 for _,name in ipairs({...}) do if byName[name] then steps[#steps+1]=byName[name];byName[name]=nil end end
 for _,action in ipairs(old) do if not action.spell or byName[action.spell] then steps[#steps+1]=action; if action.spell then byName[action.spell]=nil end end end
 replace(profile,field,steps)
end
local P=A.profiles
local hunter=P.HUNTER
for i=1,2 do
 local ranged={
  g("Hunter's Mark",'Maintenance','The kill target needs your assigned mark.','Set it up before spending globals on damage.'),
  g('Serpent Sting','Maintenance','Your Sting is absent and will have time to tick.','Maintain it on durable targets.'),
 }
 if i==1 then
  ranged[#ranged+1]=g('Summon Hawk','Conditional','A long enough fight remains for the hawk to attack.','Give the summon time to contribute.')
 end
 ranged[#ranged+1]=g('Arcane Shot','Conditional',i==1 and 'Use it in place of the hawk on the guide’s third pass, or when the hawk is unavailable.' or 'The shot is ready and the target is in range.','Continue damage between maintenance actions.')
 ranged[#ranged+1]=g('Aimed Shot','Filler','The target is in range and the shot can finish safely.','Use the available shot after the higher priorities.')
 if i==2 then ranged[#ranged+1]=g('Sniper Shot','Conditional','You have the talent and can complete its shot.','Use the extra talented shot when it fits.','Sniper Shot') end
 replace(hunter[i],'single',ranged)
 replace(hunter[i],'group',{
  ranged[1],
  g('Multi-Shot','Conditional','Four or fewer enemies may be hit safely.','Use the shot on smaller groups without hitting control.'),
  g('Explosive Trap','Conditional','You can reach the pack safely, have Mana and do not need another trap.','Place it before returning to range.'),
  g('Volley','Filler','The pack will stay inside the area long enough to finish the channel.','Spend the channel on sustained pack damage.'),
 })
end
replace(hunter[3],'single',{
 g("Hunter's Mark",'Maintenance','Your assigned mark is missing.','Set up the kill target before melee damage.'),
 g('Raptor Strike','Maintenance','You are in melee and can queue the next strike.','Keep the melee attack queued while other abilities are available.'),
 g('Serpent Sting','Conditional','The effect is missing and Strider Kick has opened a safe ranged weave.','Apply the Sting from range and return to melee.',nil,{'Strider Kick'}),
 g('Mongoose Bite','Conditional','The melee attack is ready.','Use it while you remain in melee.'),
 g('Immolation Trap','Conditional','The enemy can trigger the trap safely.','Use the trap without displacing an assigned control effect.'),
 g('Strider Kick','Conditional','The kick is ready and you can maintain melee uptime.','Use its movement window to set up a later weave.'),
 g('Summon Hawk','Conditional','The summon is learned and has time to attack.','Use it on durable targets.'),
})
local balance=P.DRUID[1]
replace(balance,'single',{
 g('Insect Swarm','Maintenance','Its effect has expired and the enemy will live through several ticks.','Refresh between Eclipse cycles.','Insect Swarm'),
 g('Moonfire','Maintenance','Your Moonfire expired and the enemy will live long enough.','Maintain it when Mana permits; let it go when resources run low.'),
 g('Wrath','Setup','Your Eclipse charges are spent, or the previous Wrath missed.','A landed Wrath builds the charges Starfire spends.'),
 g('Starfire','Conditional','A landed Wrath has banked an Eclipse charge.','Spend up to two charges, then refresh effects or rebuild with Wrath.','Eclipse',{'Wrath'}),
})
replace(balance,'group',{
 g('Hurricane','Conditional','Five or more enemies are stacked, or a short-lived pack of at least four will die before DoTs pay off.','Use the channel when the pack will stay in its area.'),
 g('Insect Swarm','Maintenance','A durable enemy can safely receive another DoT.','Apply it before Moonfire on that enemy.','Insect Swarm'),
 g('Moonfire','Maintenance','A durable enemy lacks Moonfire and you can afford it.','Finish each target before moving on; drop side-target Moonfire first if Mana is tight.'),
 balance.single.steps[3],balance.single.steps[4],
})
chapter(balance,'opener','Boss opener','Sequence','Agree who applies Faerie Fire. This is the Eclipse opener when its tools are learned.',{
 g('Wrath','Setup','The tank is pulling and your cast can land safely.','Build your first Eclipse charges if the cast lands.'),
 balance.single.steps[1],balance.single.steps[2],balance.single.steps[4],balance.single.steps[4],
})
local feral=P.DRUID[2]
replace(feral,'single',{
 g('Rake','Maintenance','The bleed is missing and the target has time to bleed.','Keep it ticking on durable targets.'),
 g('Rip','Maintenance','Five Combo Points are ready and the bleed will have time to tick.','Spend points on sustained damage.'),
 g('Shred','Conditional','Clearcasting is active and you are behind the target.','Spend the free cast on a strong builder.'),
 g('Ferocious Bite','Execute','The enemy is about to die and you have more than three Combo Points.','Take immediate damage when Rip will not pay off.'),
 g('Shifting Power','Cooldown','It can restore Energy without overcapping you.','Pool or spend around the reset so none of the Energy is wasted.'),
 g('Shred','Filler','No bleed refresh is due, you can get behind the enemy and Energy allows it.','Build the points needed for your next Rip.'),
 g('Claw','Filler','You cannot get behind the target for Shred.','Build points from the front while reserving Energy for bleeds.'),
})
replace(A.bear,'single',{
 g('Primal Bite','Conditional','The tanked enemy is in reach and the attack is ready.','Use your main threat hit.'),
 g('Lacerate','Maintenance','The target can bleed and needs its stacks built or refreshed.','Keep five stacks; use additional casts for threat.'),
 g('Swipe','Filler','The target is bleed-immune.','Use a direct alternative when Lacerate cannot contribute.'),
 g('Maul','Conditional','Rage is above 35 and the next core action is funded.','Queue it with surplus Rage.'),
})
order(A.bear,'group','Lacerate','Primal Bite','Swipe','Maul')
replace(P.DRUID[3],'single',{
 g('Rejuvenation','Maintenance','Your ally is taking light damage or will be hit soon.','Start with efficient periodic recovery.'),
 g('Regrowth','Conditional','The target took a larger hit and can survive the cast.','Recover the spike and leave healing over time.'),
 g('Swiftmend','Emergency','A target with an eligible heal over time cannot wait for a cast.','Spend the instant recovery before the next hit.','Swiftmend'),
 g("Nature's Swiftness",'Cooldown','Swiftmend is unavailable or cannot save the ally in time.','Follow immediately with Healing Touch.',"Nature's Swiftness",{'Healing Touch'}),
 g('Healing Touch','Emergency','Nature’s Swiftness is active.','Land the instant emergency heal.',"Nature's Swiftness",{"Nature's Swiftness"}),
})
replace(P.DRUID[3],'group',{
 g('Wild Growth','Conditional','Three or more injured players are in the same party and you can finish the cast.','Direct group recovery to the party that will use it.','Wild Growth'),
 P.DRUID[3].single.steps[1],P.DRUID[3].single.steps[2],P.DRUID[3].single.steps[3],
})
order(P.ROGUE[1],'single','Slice and Dice','Mutilate','Eviscerate','Shank')
order(P.ROGUE[2],'single','Slice and Dice','Sinister Strike','Backstab','Eviscerate','Shank')
replace(P.ROGUE[3],'single',{
 g('Garrote','Maintenance','The bleed is due and Ghostly Strike or Vanish lets you apply it.','Refresh the bleed before the damage window.'),
 g('Death Mark','Cooldown','The Deep Subtlety talent is learned and you have at least four Combo Points.','Spend on the mark before Rupture when both are due.','Death Mark'),
 g('Rupture','Maintenance','Your bleed needs refreshing and you have at least four Combo Points.','Keep it ticking on durable targets.'),
 g('Hemorrhage','Filler','No higher priority is due and you have room for Combo Points.','Build points and maintain its debuff.','Hemorrhage'),
 g('Shank','Resource','You have room for Energy and any Combo Points granted by Boot Knife.','Recover Energy without overcapping.'),
})
order(P.WARRIOR[1],'single','Rend','Mortal Strike','Overpower','Slam','Sunder Armor','Heroic Strike')
replace(P.WARRIOR[2],'single',{
 g('Battle Shout','Maintenance','The assigned attack-power buff is absent.','Maintain physical throughput.'),
 g('Sunder Armor','Maintenance','Your group uses Sunder and you are assigned to build or refresh it.','Keep the raid’s armor debuff active.'),
 g('Execute','Execute','The target is in execute range and the Rage cost fits.','Take the execute opportunity before regular strikes.'),
 g('Whirlwind','Conditional','You have sufficient Rage and are in the correct stance and range.','Use it before Bloodthirst when both are ready.'),
 g('Bloodthirst','Conditional','Whirlwind and Execute are unavailable.','Spend Rage on the core Fury attack.','Bloodthirst'),
 g('Overpower','Conditional','The trigger is active and your Rage is below 40.','Avoid sacrificing a large Rage pool for the stance change.'),
 g('Heroic Strike','Resource','You have more than 65 Rage.','Spend excess Rage without delaying the core attacks.'),
})
order(P.WARRIOR[3],'single','Shield Block','Revenge','Shield Slam','Bloodthirst','Sunder Armor','Thunder Clap')
order(P.PALADIN[2],'single','Seal of Fury','Judgement','Consecration','Holy Shock','Holy Shield','Holy Strike')
order(P.PALADIN[3],'single','Judgement','Hammer of Wrath','Holy Strike','Exorcism','Consecration')
order(P.PALADIN[1],'group',"Light's Vigil",'Holy Shock','Holy Light','Flash of Light')
order(P.PRIEST[1],'single','Power Word: Shield','Penance','Renew','Heal','Greater Heal')
order(P.PRIEST[2],'single','Renew','Greater Heal','Heal','Flash Heal','Prayer of Mending','Power Word: Shield')
order(P.PRIEST[2],'group','Renew','Prayer of Mending','Prayer of Healing','Holy Nova')
order(P.PRIEST[3],'single','Shadow Word: Pain','Devouring Plague','Mind Blast','Shadow Word: Death','Vampiric Embrace','Mind Flay')
order(P.SHAMAN[1],'single','Strength of Earth Totem','Windfury Totem','Searing Totem','Flame Shock','Lightning Mastery','Chain Lightning','Lightning Bolt')
order(P.SHAMAN[2],'single','Magma Totem','Flame Shock','Stormstrike','Lightning Bolt','Earth Shock','Fire Nova')
order(P.SHAMAN[2],'group','Magma Totem','Fire Nova','Flame Shock','Stormstrike','Lightning Bolt','Earth Shock')
order(P.SHAMAN[3],'single','Strength of Earth Totem','Windfury Totem','Searing Totem','Riptide','Healing Wave')
order(P.SHAMAN[3],'group','Strength of Earth Totem','Windfury Totem','Riptide','Chain Heal','Magma Totem','Fire Nova')
order(P.MAGE[1],'single','Pyroblast','Fire Blast','Arcane Missiles','Arcane Blast','Arcane Wrath','Fireball')
order(P.MAGE[2],'single','Scorch','Pyroblast','Fire Blast','Arcane Missiles','Fireball')
local frost=P.MAGE[3]
replace(frost,'single',{
 g('Cold Snap','Cooldown','Cone of Cold has more than seven seconds left and its next cast will benefit from Winter\'s Chill.','Reset it when you can make immediate use of the reset.','Cold Snap',{'Cone of Cold'}),
 g('Cone of Cold','Conditional','You are in range and have five Winter\'s Chill stacks.','Spend the stacks on the strengthened Cone of Cold.'),
 g('Ice Lance','Proc','One Fingers of Frost stack remains. Queue Ice Lance as your Frostbolt cast finishes.','The two hits can benefit from the last charge.','Fingers of Frost',{'Frostbolt'}),
 g('Frostbolt','Filler','No higher priority is due or you are playing without the proc talents.','Continue building stacks and looking for your next proc.'),
})
frost.single.steps[2].talent="Winter's Chill"
replace(frost,'group',{
 g('Blizzard','Setup','A group will stay in the area and can safely be hit.','Use Blizzard to deal sustained damage and trigger Fingers of Frost when talented.'),
 g('Cone of Cold','Conditional','The pack is close enough to hit safely.','Use it between Blizzard channels to hit the group.'),
 g('Ice Lance','Proc','Fingers of Frost is active and you have a useful target.','Spend your proc before returning to the group priority.','Fingers of Frost'),
})
for _,kind in ipairs({'single','group'}) do
 for _,step in ipairs(P.WARLOCK[3][kind].steps) do
  if step.spell=='Conflagrate' then step.requires={'Immolate'} end
 end
end
wrack.requires={'Corruption','Bane of Agony'}
for index,profile in ipairs(P.SHAMAN) do
 for _,field in ipairs({'single','group'}) do
  for _,step in ipairs(profile[field].steps) do
   if step.spell=='Fire Nova' then step.requiresAny={'Magma Totem','Searing Totem'} end
  end
 end
end
chapter(P.PRIEST[3],'opener','Boss opener','Sequence','Start your opener so its first damage lands after the tank engages.',{
 g('Mind Blast','Opener','You can time your cast to the pull.','Land the first hit after the tank engages.'),
 g('Shadow Word: Pain','Maintenance','The enemy is engaged and will survive the ticks.','Apply the first periodic effect.'),
 g('Devouring Plague','Maintenance','Your second periodic effect is available.','Start both DoTs before filling.'),
 g('Shadow Word: Death','Conditional','You can survive any backlash.','Add the instant hit before the next cast.'),
 g('Vampiric Embrace','Maintenance','The effect will support your group.','Apply it before continuing sustained damage.'),
 g('Mind Blast','Conditional','Mind Blast is ready again.','Use it before committing a full Mind Flay.'),
 g('Mind Flay','Filler','No higher-priority cast is due.','Finish the channel if mechanics allow.'),
})
chapter(P.MAGE[2],'opener','Boss opener','Sequence','Confirm whether you maintain Improved Scorch and when the tank will pull.',{
 g('Pyroblast','Opener','The tank has called the pull and the cast can land after they engage.','Use the long cast during the countdown.','Pyroblast'),
 g('Scorch','Maintenance','You are assigned Improved Scorch and its stacks are missing.','Establish the vulnerability before the sustained priority.','Improved Scorch'),
})
chapter(A.bear,'opener','Tank opener','Sequence','Start in Bear Form. Reserve Rage for Primal Bite before queuing Maul.',{
 g('Enrage','Setup','It is safe to generate Rage before first contact.','Build a reserve for your opening threat actions.'),
 A.bear.single.steps[2],A.bear.single.steps[1],
})
chapter(P.WARRIOR[2],'execute','Execute phase','Priority','Recheck target health, Rage and your interrupt assignment.',{
 P.WARRIOR[2].single.steps[3],P.WARRIOR[2].single.steps[4],P.WARRIOR[2].single.steps[5],
})
chapter(feral,'execute','Finishing a short-lived target','Priority','Estimate remaining lifetime before spending Combo Points.',{feral.single.steps[4]})
promote('DRUID',A.bear,'group','Swipe','The assigned pack is in Bear Swipe range and no controlled enemy will be hit.','Establish threat across useful targets, then use Primal Bite on the priority enemy.')
FC.ForeverSpellNotes.WARLOCK.Wrack='While channeled, it accelerates ticks of Corruption, Siphon Life and Bane of Agony on the target.'
FC.WowheadGuideReview.reviewed='2026-11-30'
-- Reuse only current spell names. Live readiness is checked separately.
if FC.ReconcileForeverScenario then for class in pairs(FC.ForeverSpellCatalog.classes)do FC.ReconcileForeverScenario(class,A.profiles[class])end end
