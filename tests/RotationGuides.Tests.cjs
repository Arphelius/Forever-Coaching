const fs=require('fs');const {lua,lauxlib,lualib,to_luastring,to_jsstring}=require('../tools/preview-runtime/node_modules/fengari');const L=lauxlib.luaL_newstate();lualib.luaL_openlibs(L);function run(s){if(lauxlib.luaL_dostring(L,to_luastring(s))!==lua.LUA_OK)throw Error(to_jsstring(lua.lua_tostring(L,-1)));}
const root='addons/ForeverCoaching/';
for(const toc of ['ForeverCoaching','ForeverCoaching_Camelot','ForeverCoaching_Forever'])if(!fs.readFileSync(root+toc+'.toc','utf8').includes('Data\\RotationGuides.lua'))throw Error(toc+'.toc must load the rotation guides');
for(const file of ['Data/LevelingBuilds.lua','Data/Level60Builds.lua','Core/BuildPlanner.lua','Core/GuideSources.lua','Data/AbilityLessons.lua','Data/ForeverSpellCatalog.lua','Data/TalentLessonEffects.lua','Core/TalentLessons.lua','Data/SpecScenarios.lua','Data/ScenarioActions.lua','Data/CombatSituations.lua','Data/ForeverSpellGuidance.lua','Data/WowheadGuideNotes.lua'])run(fs.readFileSync(root+file,'utf8'));
// Catch a misspelled or removed spell before reconciliation silently drops its step.
run(`local fc=ForeverCoaching;UNKNOWN={};local keep=fc.ReconcileForeverScenario
fc.ReconcileForeverScenario=function(class,value)
 local function scan(v,seen) if type(v)~='table' or seen[v] then return end;seen[v]=true
  if v.kind=='Guide' and v.spell then
   local c=fc.ForeverSpellCatalog.classes[class]
   if not c.spells[v.spell] then UNKNOWN[#UNKNOWN+1]=class..': spell '..v.spell end
   if v.talent and not c.talents[v.talent] then UNKNOWN[#UNKNOWN+1]=class..': talent '..v.talent end
   for _,name in ipairs(v.requires or v.requiresAny or {}) do if not c.spells[name] then UNKNOWN[#UNKNOWN+1]=class..': requires '..name end end
  end
  for _,x in pairs(v) do scan(x,seen) end
 end
 scan(value,{});return keep(class,value)
end`);
run(fs.readFileSync(root+'Data/RotationGuides.lua','utf8'));run(fs.readFileSync(root+'Core/SpecScenarios.lua','utf8'));
run(`assert(#UNKNOWN==0,table.concat(UNKNOWN,'\\n'))
local fc=ForeverCoaching;local count,problems,shanks,wolves=0,{},{},{}
for _,class in ipairs(fc.BuildPlanner.classes) do for _,build in ipairs(fc.BuildPlanner:GetBuilds(class)) do
 local r=fc.SpecScenarios:ForPreview(class,build);local by={}
 local function bad(what) problems[#problems+1]=class..' '..tostring(build.title)..' ('..tostring(build.role)..'): '..what end
 for _,list in ipairs({r.rotationChapters,r.scenarios}) do for _,c in ipairs(list) do by[c.id]=c end end
 for _,id in ipairs({'setup','opener','single','cleave','aoe','burst','movement','heal','resources','utility','kite','pvp'}) do
  local c=by[id]
  if not c then bad('no '..id) else
   if #c.steps<2 then bad(id..' has '..#c.steps..' steps') end
   if #c.steps>12 then bad(id..' has '..#c.steps..' steps, too long to read') end
   for _,s in ipairs(c.steps) do
    if s.kind~='Guide' then bad(id..' is not from the rotation guide') break end
    if #s.when>170 then bad(id..' condition too long: '..s.when) end
   end
   if #(c.prepare or '')==0 or #(c.avoid or '')==0 then bad(id..' lacks a start or avoid line') end
  end
 end
 if by.interrupt.steps[1] and by.interrupt.steps[1].kind~='Guide' then bad('interrupts are not from the guide') end
 for _,c in pairs(by) do for _,s in ipairs(c.steps) do if (s.when..s.why..s.action..(s.spell or '')):find('Lava Burst') then bad('Lava Burst is not in Forever') end end end
 -- What the owner found missing in play, 2026-12-25: auras, Righteous Fury, the price of Divine Shield, icons.
 local function has(id,spell,text) for _,s in ipairs((by[id] or {}).steps or {}) do if s.spell==spell and (not text or (s.when..s.why):find(text)) then return true end end end
 if class=='PALADIN' then
  for _,aura in ipairs({'Devotion Aura','Retribution Aura','Concentration Aura','Fire Resistance Aura'}) do if not has('setup',aura) then bad('no '..aura) end end
  if not has('resources','Seal of Wisdom') then bad('no Seal of Wisdom for Mana') end
  if not has('pvp','Seal of Justice') then bad('no Seal of Justice in PvP') end
  if build.role=='tank' then
   if not has('setup','Righteous Fury','threat') or not has('single','Righteous Fury') then bad('no Righteous Fury') end
   if not has('burst','Divine Shield','lose aggro') then bad('Divine Shield without its aggro warning') end
   if not has('utility','Judgement','taunt') then bad('no taunt') end
  end
 end
 local ranks={};for _,t in pairs(build.talents or {}) do if (t.rank or 0)>0 then ranks[t.name]=true end end
 for id,c in pairs(by) do for _,s in ipairs(c.steps) do
  if s.spell and fc.ForeverSpellCatalog.classes[class].talents[s.spell] and not ranks[s.spell] and not (s.talent and ranks[s.talent]) then bad(id..' shows '..s.spell..' without the talent') end
  if not s.spell and not s.icon then bad(id..' has a step without spell or icon: '..s.action) end
 end end
 if class=='ROGUE' then
  -- Flash of Steel raises what Shank gives back, so its threshold drops.
  for _,id in ipairs({'single','cleave','group','aoe','resources'}) do for _,s in ipairs((by[id] or {}).steps or {}) do
   if s.spell=='Shank' and not s.when:find(ranks['Flash of Steel'] and '60 Energy' or '75 Energy',1,true) then bad(id..' Shank threshold: '..s.when) end
  end end
  if not has('resources','Shank') then bad('Shank missing from resources') end
  shanks[ranks['Flash of Steel'] and 'flash' or 'plain']=true
 end
 if class=='HUNTER' then
  local lone=ranks['Lone Wolf'];local pet=false
  for _,c in pairs(by) do
   local texts={c.prepare or '',c.avoid or ''}
   for _,s in ipairs(c.steps) do texts[#texts+1]=(s.spell or '')..' | '..s.when..' | '..s.action..' | '..s.why end
   for _,text in ipairs(texts) do
    if text:find('%f[%a][Pp]et%f[%A]') and not text:find('You have Lone Wolf',1,true) and not text:find('If you use a pet',1,true) then
     pet=true;if lone then bad(c.id..' tells a Lone Wolf hunter about a pet: '..text) end
    end
   end
  end
  if not lone and not pet then bad('pet advice missing') end
  if not has('heal','Feign Death') then bad('no Feign Death') end
  wolves[lone and 'lone' or 'pet']=true
 end
 count=count+1
end end
assert(wolves.lone and wolves.pet,'Cover hunters with and without Lone Wolf')
assert(shanks.flash and shanks.plain,'Cover both Shank thresholds')
assert(count>30,'Cover every supported build');assert(#problems==0,#problems..' problems\\n'..table.concat(problems,'\\n'))
print('PASS: rotation guides for '..count..' builds.')`);
// Numbers the 2026-12 client changed; none of the old ones may come back.
for(const [file,old] of [['Data/RotationGuides.lua','three times the usual damage'],['Data/RotationGuides.lua','33% more threat'],['Data/RotationGuides.lua','20% harder'],['Data/RotationGuides.lua','15% stronger'],['Data/RotationGuides.lua','20% of your Shadow damage'],['Data/RotationGuides.lua','150% weapon damage'],['Data/RotationGuides.lua','25% stronger'],['Data/RotationGuides.lua','by 10% while it ticks'],['Data/RotationGuides.lua','20% more damage while no pet'],['Data/ForeverSpellGuidance.lua','by 15%.'],['Data/ForeverSpellGuidance.lua','12-second cooldown'],['Core/TalentLessons.lua','now 12 seconds']])
 if(fs.readFileSync(root+file,'utf8').includes(old))throw Error(file+' still says: '+old);
// Nothing on a Learn or Scenarios page may name a spell the class cannot get: only catalog spells and tips.
run(fs.readFileSync(root+'Data/RecordedAbilityEvidence.lua','utf8'));run(fs.readFileSync(root+'UI/EncounterLearning.lua','utf8'));
run(`local fc=ForeverCoaching;local seen,bad,pages={},{},0
assert(not fc.ForeverSpellCatalog.classes.PALADIN.spells['Hammer of the Righteous'] and not fc.ForeverSpellCatalog.classes.HUNTER.spells.Lacerate,'Spells players cannot get are removed')
for _,class in ipairs(fc.BuildPlanner.classes) do
 local spells=fc.ForeverSpellCatalog.classes[class].spells
 local function check(name,where)
  pages=pages+1
  name=name=='Judgment' and 'Judgement' or name=='Swipe (Bear)' and 'Swipe' or name
  local key=class..': '..name..' ('..where..')'
  if not spells[name] and not seen[key] then seen[key]=true;bad[#bad+1]=key end
 end
 for _,build in ipairs(fc.BuildPlanner:GetBuilds(class)) do
  for _,category in ipairs({'rotation','utility'}) do
   for _,p in ipairs(fc:GetLearnReferencePages(class,build,category)) do
    if p.choices then for _,c in ipairs(p.choices) do check(c.item.name,'Learn') end else check(p.item.name,'Learn') end
   end
  end
  local r=fc.SpecScenarios:ForPreview(class,build)
  for _,list in ipairs({r.rotationChapters,r.scenarios}) do
   for _,c in ipairs(list) do for _,step in ipairs(c.steps) do if step.spell then check(step.spell,'Scenarios') end end end
  end
 end
end
table.sort(bad)
assert(pages>1000,'Cover every class, build and page')
assert(#bad==0,#bad..' spells that are not in the class spellbook\\n'..table.concat(bad,'\\n'))
print('PASS: every shown spell is in its class spellbook.')`);
// Learn pages follow the guide order; opener and execute spells are part of the rotation.
run(`local fc=ForeverCoaching;local healers=0
local function names(class,build,category) local out={};for _,p in ipairs(fc:GetLearnReferencePages(class,build,category)) do out[#out+1]=p.title or p.item.name end return out end
for _,class in ipairs(fc.BuildPlanner.classes) do for _,build in ipairs(fc.BuildPlanner:GetBuilds(class)) do
 local m=fc.SpecScenarios:ForPreview(class,build);local by={}
 for _,list in ipairs({m.scenarios,m.rotationChapters}) do for _,c in ipairs(list) do by[c.id]=c end end
 for _,category in ipairs({'rotation','utility'}) do
  for _,p in ipairs(fc:GetLearnReferencePages(class,build,category)) do
   assert(not (p.step and p.step.why=='This spell is outside the standard rotation for this build.' and (function()
    for _,c in ipairs(m.rotationChapters) do for _,s in ipairs(c.steps) do if s.spell==p.item.name then return true end end end end)()),class..' '..p.item.name..' is in the opener or execute chapter')
  end
 end
 if build.role=='healer' then
  healers=healers+1;local got=names(class,build,'utility');local seen,want={},{}
  for _,s in ipairs(by.heal.steps) do if s.spell and not seen[s.spell] then seen[s.spell]=true;want[#want+1]=s.spell end end
  for i,spell in ipairs(want) do assert(got[i]==spell,class..' healer page '..i..' is '..tostring(got[i])..', the heal chapter says '..spell) end
 end
end end
assert(healers>0)
local arms;for _,b in ipairs(fc.BuildPlanner:GetBuilds('WARRIOR')) do if b.id=='arms-warrior' then arms=b end end
local got=names('WARRIOR',arms,'rotation');local at={};for i,n in ipairs(got) do at[n]=i end
assert(got[1]=='Rend' and at.Overpower==2 and at['Mortal Strike']==3 and at.Execute,'Guide order, not the alphabet: '..table.concat(got,', '))
print('PASS: Learn pages follow the guide order.')`);

// Text corrected from the client files reaches every reader, and no correction names a spell that is not there.
run(`local fc=ForeverCoaching;local count=0
for class,texts in pairs(fc.SpellCorrections)do
 local data=fc.ForeverSpellCatalog.classes[class]
 for name,text in pairs(texts)do
  count=count+1
  local spell,talent=data.spells[name],data.talents[name]
  local known=spell or talent
  for _,tree in ipairs(fc.TalentTrees and fc.TalentTrees[class] or {})do for _,node in ipairs(tree.nodes)do known=known or node.name==name end end
  assert(known,'Correction for an unknown name: '..class..' '..name)
  assert(not spell or spell.description==text,name)
  local lesson=fc.TalentLessons:GetLesson(class,{title='Test',role='damage',talents={}},{name=name,rank=1,treeIndex=1})
  assert(lesson.effect==text and not lesson.provenance:find('matches the reviewed',1,true),name..': lesson keeps the old text')
 end
end
assert(count==21,count)`);
console.log('PASS: 21 spell texts corrected from client data reach the catalog and the talent lessons.');
