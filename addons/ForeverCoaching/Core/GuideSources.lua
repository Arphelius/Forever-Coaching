local FC=ForeverCoaching
local unpack=unpack or table.unpack
local Sources={provider='Wowhead',checked='2026-11-04'};FC.GuideSources=Sources
-- Overview URLs are published in Wowhead's Forever calculator guide index.
-- Keep allocation evidence separate: a reference link does not make a custom
-- or adapted build an author-published Wowhead allocation.
local specs={
 WARRIOR={{'arms','dps'},{'fury','dps'},{'protection','tank'}},
 PALADIN={{'holy','healer'},{'protection','tank'},{'retribution','dps'}},
 HUNTER={{'beast-mastery','dps'},{'marksmanship','dps'},{'survival','dps'}},
 ROGUE={{'assassination','dps'},{'combat','dps'},{'subtlety','dps'}},
 PRIEST={{'discipline','healer'},{'holy','healer'},{'shadow','dps'}},
 SHAMAN={{'elemental','dps'},{'enhancement','dps'},{'restoration','healer'}},
 MAGE={{'arcane','dps'},{'fire','dps'},{'frost','dps'}},
 WARLOCK={{'affliction','dps'},{'demonology','dps'},{'destruction','dps'}},
 DRUID={{'balance','dps'},{'feral','dps'},{'restoration','healer'}},
}
Sources.specs=specs
local mobGuideOverrides={
 ['priest/discipline']='discipline-priest-guide-progress',
 ['paladin/holy']='holy-paladin-guide-progress',
 ['druid/restoration']='restoration-druid-guide-progress',
 ['warrior/protection']='protection-warrior-guide-kalltorak',
 ['druid/feral/tank']='feral-druid-tank-guide',
}
local function guideIdentity(self,class,build)
 local reference=self:ForBuild(class,build)
 if not reference then return end
 class=reference.class
 local slug,role=unpack(specs[class][reference.tree])
 local bear=class=='DRUID' and slug=='feral' and build.role=='tank'
 if bear then role='tank' end
 local variant=(build.title or ''):lower():gsub('[^%w]','')
 if variant=='shockadin' then slug,role='retribution','dps'
 elseif variant=='holysmite' or variant=='smite' then slug,role='discipline','healer'
 elseif variant=='furyprot' then slug,role='protection','tank' end
 return class,slug,role,bear,variant
end
function Sources:RotationForBuild(class,build)
 local class,slug,role,bear,variant=guideIdentity(self,class,build)
 if not class then return end
 local key=class:lower()..'/'..slug
 local mob=mobGuideOverrides[bear and key..'/tank' or key] or slug..'-'..class:lower()..'-guide'
 local hybrid=variant=='elehance' or variant=='frostfire' or variant=='shockadin' or variant=='holysmite' or variant=='smite' or variant=='furyprot'
 local scope=hybrid and 'Related Forever specialization. Your hybrid priorities depend on the talents in this build.' or 'Rotation, cooldowns and conditional actions for this Forever specialization.'
 local healer=build.role=='healer'
 return {
  {title='Wowhead Forever',url='https://www.wowhead.com/forever/guide/classes/'..key..'/rotation-cooldowns-pve-'..role,scope=scope},
  {title='Mobalytics Forever',url='https://mobalytics.gg/wow-forever/classes/'..mob,scope=scope},
  {title='MythicSim Forever',url='https://mythicsim.com/wow-forever/'..(healer and 'rotation-guide' or 'tier-list'),
   scope=healer and 'Reference for conditional priorities. Healing decisions follow the injury, assignment and Mana guidance in the healer guides.' or
   'Compare DPS or threat presets and their conditions. Sim settings and available talents can change the priority.'},
 }
end
local icyMelee={WARRIOR=true,ROGUE=true,PALADIN=true,enhancement=true,survival=true}
local rotationScenarios={single=true,cleave=true,aoe=true,burst=true,opener=true,execute=true,preparation=true}
function Sources:ScenarioForBuild(class,build,scenario)
 local class,slug,role=guideIdentity(self,class,build)
 if not class then return end
 local rotation=not scenario or rotationScenarios[scenario]
 local wowhead={title='Wowhead Forever',
  url='https://www.wowhead.com/forever/guide/classes/'..class:lower()..'/'..slug..'/'..
   (rotation and 'rotation-cooldowns-pve-'..role or role..'-abilities'),
  scope=rotation and 'Forever patch 1.60.1. Rotation guide reviewed December 10, 2026.' or
   'Spell effects and conditions for this spec. Use the scenario pages for timing and target choice.'}
 local icyRole=role
 if class=='DRUID' and slug=='feral' then icyRole='melee-dps-and-tank'
 elseif role=='dps' then icyRole=(icyMelee[class] or icyMelee[slug]) and 'melee-dps' or 'ranged-dps' end
 local sources={wowhead,{
  title='Icy Veins Forever',
  url='https://www.icy-veins.com/wow-forever/'..slug..'-'..class:lower()..'-'..icyRole..'-pve-rotation-cooldowns-abilities',
  scope='Rotation, cooldowns and utility for the selected specialization. Check talents and role before using a conditional step.',
 }}
 if scenario=='pvp' then
  sources[#sources+1]={title='Icy Veins Forever PvP',
   url='https://www.icy-veins.com/wow-forever/pvp-tier-list-'..(build.role=='healer' and 'healer' or 'dps')..'-specs/',
   scope='Player-versus-player control, defensive tools and specialization context.'}
 end
 return sources
end
function Sources:ForSpec(class,tree,role)
 local entry=specs[class] and specs[class][tree];if not entry then return end
 local suffix=class=='DRUID' and tree==2 and role=='tank' and 'tank' or entry[2]
 local base='https://www.wowhead.com/forever/guide/classes/'..class:lower()..'/'..entry[1]..'/'
 return {provider='Wowhead',url=base..'overview-pve-'..suffix,class=class,tree=tree,role=role,checked=self.checked,
  scope='Primary specialization reference; compare hybrid and custom allocations with their actual talents.'}
end
function Sources:ForBuild(class,build)
 if not build then return end
 class=class or build.class
 if not class then
  for token,data in pairs(FC.Builds and FC.Builds.classes or {})do for _,candidate in ipairs(data.variants or {})do
   if candidate==build then class=token:upper();break end
  end;if class then break end end
 end
 if not class then return end
 if build.treeIndex then return self:ForSpec(class,build.treeIndex,build.role) end
 local totals={0,0,0};for _,talent in ipairs(build.talents or {})do if totals[talent.treeIndex]then totals[talent.treeIndex]=totals[talent.treeIndex]+(talent.rank or 0)end end
 local tree=1;for i=2,3 do if totals[i]>totals[tree]then tree=i end end
 return self:ForSpec(class,tree,build.role)
end
function Sources:SpellUrl(id)
 if type(id)=='number' and id>0 and id%1==0 then return 'https://www.wowhead.com/forever/spell='..id end
end
