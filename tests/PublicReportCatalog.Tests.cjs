const assert=require('assert/strict'),fs=require('fs'),os=require('os'),path=require('path');
const {collectPublicReports,writePublicCatalog,isolateCatalogRows}=require('../tools/Build-PublicReportCatalog.cjs');
const {toLua}=require('../tools/foreverlogs-review.cjs');
const catalogRow={code:'PublicReport0001',fightID:42,actorID:3,rotations:[{name:'A quote " and braces { }',steps:[{name:'Another cast'}]}]};
const rowSource='ForeverCoaching.PublicReportCatalog='+toLua({examples:[catalogRow,catalogRow],runs:[catalogRow]});
const isolated=isolateCatalogRows(rowSource);
require('node:assert/strict').equal((isolated.match(/\(function\(\) return /g)||[]).length,3);
require('node:assert/strict').equal(isolateCatalogRows(isolated),isolated,'Appends must not wrap existing report rows again');
const {writeDungeonUpdate}=require('../tools/automatic-public-reports.cjs');
const {extractReportCodes,readReportPages}=require('../tools/saved-report-pages.cjs');
assert.deepEqual(extractReportCodes(`<a href='/reports/PublicReport0001?fight=1'>one</a><a href="https://forever.warcraftlogs.com/reports/PublicReport0001">duplicate</a><a href="https://example.com/reports/PublicReport0002">foreign</a><script>/reports/PublicReport0003</script>`),['PublicReport0001'],'Only valid Forever report hyperlinks, deduplicated; never execute saved scripts');
const pageTemp=fs.mkdtempSync(path.join(os.tmpdir(),'saved-report-pages-'));try{fs.writeFileSync(path.join(pageTemp,'dungeon.html'),`<a href='/reports/PublicReport0001'>run</a>`);assert.deepEqual(readReportPages(pageTemp),{codes:['PublicReport0001'],pages:1});fs.writeFileSync(path.join(pageTemp,'next.html'),`<a href='/reports/PublicReport0002'>run</a>`);assert.equal(readReportPages(pageTemp).codes.length,2);}finally{fs.rmSync(pageTemp,{recursive:true,force:true});}
assert.throws(()=>writePublicCatalog({examples:[],scan:{reports:0,rankedCandidates:0},notes:['Fixture authentication failure']},'unused'),/Examined 0 reports; scored 0 candidates\.[\s\S]*Fixture authentication failure/,'Empty scans must explain the actual failure before preserving the catalog');
const {dungeons,resolveDungeon}=require('../tools/forever-dungeons.cjs');
const {lua,lauxlib,lualib,to_luastring,to_jsstring}=require('../tools/preview-runtime/node_modules/fengari');
const specs={Druid:['Balance','Feral','Restoration'],Hunter:['Beast Mastery','Marksmanship','Survival'],Mage:['Arcane','Fire','Frost'],Paladin:['Holy','Protection','Retribution'],Priest:['Discipline','Holy','Shadow'],Rogue:['Assassination','Combat','Subtlety'],Shaman:['Elemental','Enhancement','Restoration'],Warlock:['Affliction','Demonology','Destruction'],Warrior:['Arms','Fury','Protection']};
const actors=[];for(const [subType,values]of Object.entries(specs))for(const spec of values)actors.push({id:actors.length+1,name:'Fixture '+subType+' '+spec,type:'Player',subType,spec});
function report(code){return {code,startTime:1793900000000,zone:{id:3000},masterData:{gameVersion:7,actors,abilities:[{gameID:101,name:'Fixture spell'},{gameID:102,name:'Fixture buff'}]},
 fights:[1,2].map(id=>({id,name:id===1?'Ruins of Lordaeron':'Shadowfang Keep',encounterID:100+id,gameZone:{id:200+id,name:id===1?'Ruins of Lordaeron':'Shadowfang Keep'},difficulty:10,startTime:0,endTime:60000,kill:true,inProgress:false,friendlyPlayers:actors.map(a=>a.id),friendlySpecs:actors.map(a=>a.spec),dungeonPulls:[{id:1,encounterID:0,name:'Trash',startTime:0,endTime:20000,kill:true},{id:2,encounterID:900+id,name:'Fixture Boss '+id,startTime:21000,endTime:60000,kill:true}]}))};}
async function main(){
 assert.equal(dungeons.length,35);assert.equal(new Set(dungeons.map(d=>d.key)).size,35);
 for(const dungeon of dungeons)for(const name of [dungeon.name,...dungeon.aliases])assert.equal(resolveDungeon(name,'Fixture boss')?.key,dungeon.key);
 assert.equal(resolveDungeon('Scarlet Monastery','Library')?.key,'scarlet-monastery-library');
 assert.equal(resolveDungeon('Dire Maul','West')?.key,'dire-maul-west');
 assert.equal(resolveDungeon('Stratholme','Undead')?.key,'stratholme-undead');
 const balnazzar={encounterID:478,kill:true},rivendare={encounterID:484,kill:true};
 assert.equal(resolveDungeon('Stratholme','Stratholme',[balnazzar])?.key,'stratholme-living');
 assert.equal(resolveDungeon('Stratholme','Stratholme',[rivendare])?.key,'stratholme-undead');
 assert.equal(resolveDungeon('Stratholme','Stratholme',[balnazzar,rivendare]),null);
 assert.equal(resolveDungeon('Stratholme','Stratholme',[{...balnazzar,kill:false}]),null);
 assert.equal(resolveDungeon('Scarlet Monastery','Fixture boss'),null,'Never guess a wing from an ambiguous parent name');
 assert.equal(resolveDungeon('Molten Core','Fixture boss'),null,'Raids are outside the current supported scope');
 let streams=0;
 const client={report:async code=>report(code),events:async(code,fight)=>{streams++;return {complete:true,events:actors.flatMap(a=>[
  ...[1000,2000,3000,4000,22000,23000,24000,25000].flatMap((timestamp,i)=>[{timestamp,type:'cast',sourceID:a.id,abilityGameID:i%2?102:101},{timestamp:timestamp+10,type:'damage',sourceID:a.id,abilityGameID:i%2?102:101}]),
  {timestamp:4000,type:'applybuff',sourceID:a.id,targetID:a.id,abilityGameID:102},
  {timestamp:5000,type:'useitem',sourceID:a.id,itemID:900,itemName:'Fixture item'},
  {timestamp:8000,type:'heal',sourceID:a.id,targetID:a.id,abilityGameID:101,amount:code==='PublicReport0002'?400:200,overheal:99},
  {timestamp:30000,type:'heal',sourceID:a.id,targetID:a.id,abilityGameID:101,amount:code==='PublicReport0002'?800:400},
 ])};},observedPlayers:async(code,fight,metric)=>actors.map(a=>({id:a.id,role:['Holy','Restoration','Discipline'].includes(a.spec)?'healer':a.spec==='Protection'?'tank':'dps',level:fight.gameZone.name==='Shadowfang Keep'?25:20,total:(metric==='hps'?600:1200)*(code==='PublicReport0002'?2:1)}))};
 const catalog=await collectPublicReports({reports:['PublicReport0001','PublicReport0002'],client});
 assert.equal(catalog.examples.length,54,'Highest-output class/spec/role run in each supplied dungeon');
 assert.equal(streams,2,'Download winner streams once per segment, not every losing candidate');
 assert(catalog.examples.every(e=>e.code==='PublicReport0002'),'Rank by actual output, not report order or cast count');
 assert.equal(new Set(catalog.examples.map(e=>e.class+e.spec)).size,27);
 assert(catalog.examples.some(e=>e.role==='healer'&&e.metric==='hps')&&catalog.examples.some(e=>e.role==='tank'&&e.metric==='dps'));
 assert(catalog.examples.every(e=>e.scenario.items[0].itemID===900&&e.rotations.length===2));
 assert(catalog.examples.every(e=>e.kill&&e.complete&&e.spellCountsComplete&&e.rankingScope==='dungeon'));
 assert(catalog.examples.every(e=>['ruins-of-lordaeron','shadowfang-keep'].includes(e.dungeonKey)));
 const aliased=await collectPublicReports({reports:['PublicReport0001'],client:{...client,report:async code=>{
  const r=report(code);
  const [living,terrace]=r.fights;
  living.name='Stratholme';living.gameZone.name=living.name;
  living.dungeonPulls[1].encounterID=478;living.dungeonPulls[1].name='Balnazzar';
  terrace.name="The Shaper's Terrace";terrace.gameZone.name=terrace.name;
  return r;
 }}});
 assert.deepEqual([...new Set(aliased.examples.map(e=>e.instance))],['Stratholme: Living',"Shaper's Terrace"]);
 let unsupportedEvents=0;
 const raids=await collectPublicReports({reports:['PublicReport0001'],client:{...client,
  report:async code=>{const r=report(code);return {...r,fights:r.fights.map(f=>({...f,name:'Fixture raid boss',gameZone:{id:999,name:'Molten Core'}}))};},
  events:async()=>{unsupportedEvents++;throw Error('Must not retrieve raid events');},
 }});
 assert.equal(raids.examples.length,0);assert.equal(unsupportedEvents,0);assert(raids.notes.some(n=>n.includes('outside the current scope')));
 const missingRoles=await collectPublicReports({reports:['PublicReport0001'],client:{...client,observedPlayers:async()=>{throw Error('fixture output unavailable');}}});
 assert.equal(missingRoles.examples.length,0,'Unknown output cannot be labeled a top performer');
 assert(missingRoles.notes.some(n=>n.includes('output')));
 const L=lauxlib.luaL_newstate();lualib.luaL_openlibs(L);
 function run(s){if(lauxlib.luaL_dostring(L,to_luastring(s))!==lua.LUA_OK)throw Error(to_jsstring(lua.lua_tostring(L,-1)));}
 const updateDir=fs.mkdtempSync(path.join(os.tmpdir(),'fc-dungeon-update-'));
 try{
  const file=path.join(updateDir,'catalog.lua'),target='deadmines',other='gnomeregan';
  const stale={dungeonKey:target,actorID:1},untouched={dungeonKey:other,actorID:2},fresh={dungeonKey:target,actorID:3};
  writePublicCatalog({examples:[stale,untouched],additionalExamples:[stale,untouched],runs:[stale,untouched],scan:{incomplete:false}},file);
  writeDungeonUpdate({examples:[fresh],additionalExamples:[],runs:[fresh]},target,file);
  run(fs.readFileSync(file,'utf8'));
  run(`local c=ForeverCoaching.PublicReportCatalog
assert(#c.examples==2 and c.examples[1].actorID==2 and c.examples[2].actorID==3)
assert(#c.runs==2 and c.runs[1].actorID==2 and c.runs[2].actorID==3)
assert(#c.additionalExamples==1 and c.additionalExamples[1].actorID==2)
assert(c.scan.incomplete)`);
 }finally{fs.rmSync(updateDir,{recursive:true,force:true});}
 run('unpack=unpack or table.unpack');
 run(fs.readFileSync('tests/CombatReviewHarness.lua','utf8'));
 run(`
 local createFrame=CreateFrame
 CreateFrame=function(kind,...)
  local frame=createFrame(kind,...)
  if kind=='ScrollFrame' then
   function frame:SetScrollChild(child) self.scrollChild=child end
   function frame:GetVerticalScroll() return self.offset or 0 end
   function frame:SetVerticalScroll(offset) self.offset=offset end
   function frame:GetVerticalScrollRange() return math.max(0,self.scrollChild:GetHeight()-self:GetHeight()) end
  end
  return frame
 end`);
 for(const file of ['addons/ForeverCoaching/Data/SpecScenarios.lua','addons/ForeverCoaching/Data/SupportedDungeons.lua','addons/ForeverCoaching/Core/WarcraftLogs.lua','addons/ForeverCoaching/UI/GuideSelectors.lua','addons/ForeverCoaching/UI/ClassicTheme.lua','addons/ForeverCoaching/UI/WarcraftLogs.lua','addons/ForeverCoaching/UI/EncounterLearning.lua'])run(fs.readFileSync(file,'utf8'));
 for(const dungeonKey of ['stratholme-living','shapers-terrace']){
  const example=aliased.examples.find(e=>e.dungeonKey===dungeonKey);
  run(`assert(ForeverCoaching.WarcraftLogs:PreparePublicExample(${toLua(example)}))`);
 }
 const offRole={...catalog.runs.find(e=>e.class==='SHAMAN'&&e.spec==='Restoration'&&e.dungeonKey==='ruins-of-lordaeron'),actorID:77777,role:'dps',metric:'dps',performance:99999,totalDamage:5999940};
 run('TestCatalog='+toLua({...catalog,runs:[...catalog.runs,offRole]})+';ExpectedDungeons='+toLua(dungeons));
 const winner=structuredClone(catalog.examples.find(e=>e.class==='SHAMAN'&&e.spec==='Enhancement'&&e.dungeonKey==='ruins-of-lordaeron'));
 const lower=structuredClone(winner);winner.actorID=999;winner.scenario.sourceURL=winner.scenario.sourceURL.replace(/source=\d+$/,'source=999');winner.performance=200;winner.totalDamage=12000;winner.scenario.castCount=44;
 winner.rotations[0].steps=Array.from({length:40},(_,i)=>({spellID:i%2?102:101,name:i===39?'Tail combat action':'Full combat action '+i,at:i*.3,end:i*.3,count:1}));winner.rotations[0].combatCasts=40;winner.rotations[1].name='Winner boss';
 delete winner.rotations[0].reportEvents;
 delete winner.castTimeline;
 winner.scenario.casts=[{spellID:5019,name:'Shoot',at:2},{spellID:101,name:'Already represented cast',at:3},{spellID:4068,name:'Iron Grenade',at:4}];
 winner.rotations[0].damage=[{spellID:101,name:'Trash damage ability',amount:300},{spellID:4068,name:'Iron Grenade',amount:0}];
 winner.rotations[1].damage=[{spellID:101,name:'Boss damage ability',amount:15000},{spellID:6603,name:'Melee',amount:5000},...Array.from({length:7},(_,i)=>({spellID:200+i,name:i===0?'Blood Fury':i===1?'Solid Dynamite':i===2?'Shadow Bolt':'Fixture effect '+i,amount:0}))];
 winner.rotations[1].steps[0].name='Blood Fury';
 winner.rotations.push({...structuredClone(winner.rotations[0]),start:1,end:19,damage:[{spellID:101,name:'Trash damage ability',amount:200}]});
 const uncached={code:winner.code,fightID:winner.fightID,actorID:8888,class:winner.class,spec:winner.spec,dungeonKey:winner.dungeonKey,instance:'Ruins of Lordaeron',difficulty:winner.difficulty,gameVersion:winner.gameVersion,duration:60,performance:100,totalDamage:6000,role:'dps',metric:'dps',playerLevel:22,complete:true,kill:true,encounters:[{kind:'boss',name:'Uncached boss'}]};
 const overleveled={...uncached,actorID:8889,playerLevel:60,gearLevel:20,performance:500};
 const unknownLevel={...overleveled,actorID:8890,playerLevel:undefined};
 delete unknownLevel.gearLevel;
 const gearEstimated={...uncached,actorID:8891,playerLevel:undefined,gearLevel:19.8,performance:115};
 run('LongCatalog='+toLua({schema:1,source:'Warcraft Logs',examples:[lower,winner],runs:[uncached,overleveled,unknownLevel,gearEstimated]}));
 run(`
local w=ForeverCoaching.WarcraftLogs
assert(w:OptimizationLevelLabel(LongCatalog.runs[4],"ruins-of-lordaeron"):find("Estimated level 20",1,true))
assert(w:OptimizationLevelLabel(LongCatalog.runs[2],"ruins-of-lordaeron"):find("Recorded at level 60",1,true))
`);
 run(`
local fc=ForeverCoaching;local w=fc.WarcraftLogs
local function includesDungeon(level, dungeonKey)
 for _, dungeon in ipairs(fc:GetDungeonsForLevel(level)) do
  if dungeon.key==dungeonKey then return true end
 end
 return false
end
assert(not includesDungeon(19,'shadowfang-keep'))
assert(includesDungeon(20,'shadowfang-keep'))
assert(includesDungeon(30,'shadowfang-keep'))
assert(not includesDungeon(31,'shadowfang-keep'))
assert(#fc:GetDungeonsForLevel(nil)==0 and #fc:GetDungeonsForLevel(20.5)==0)
for _, dungeon in ipairs(fc.SupportedDungeons) do
 assert(fc.DungeonLevels[dungeon.key],'Missing dungeon level range for '..dungeon.key)
end
local fullTimeline={duration=20,rotations={{kind='trash',start=2,['end']=8,reportEvents={{kind='cast',at=2,name='Already in the whole run'}}},
 {kind='trash',start=5,['end']=10,reportEvents={}},{kind='boss',name='Timeline boss',start=14,['end']=19,reportEvents={}}},
 castTimeline={{at=1,name='Pre-pull buff'},{at=4,name='Trash cast'},{at=6,name='Overlapping trash cast'},
 {at=12,name='Between-pull cast'},{at=15,name='Boss cast'},{at=20,name='Closing cast'}}}
local allCasts=fc:BuildReportAnalysis(fullTimeline,'overall',true).events
local trashCasts=fc:BuildReportAnalysis(fullTimeline,'trash',true).events
local bossCasts=fc:BuildReportAnalysis(fullTimeline,'boss:timeline boss',true).events
assert(#allCasts==6 and allCasts[4].name=='Between-pull cast','Keep every recorded cast across the complete run')
assert(#trashCasts==2 and #bossCasts==1 and bossCasts[1].name=='Boss cast','Filter the full stream to the selected scope without duplicate casts')
assert(#fc.SupportedDungeons==35)
for i,dungeon in ipairs(ExpectedDungeons)do assert(fc.SupportedDungeons[i].key==dungeon.key and fc.SupportedDungeons[i].name==dungeon.name,'Shared JS/Lua roster parity');assert(w:ResolvePublicDungeon(dungeon.name,'Fixture boss').key==dungeon.key);for j,alias in ipairs(dungeon.aliases)do assert(fc.SupportedDungeons[i].aliases[j]==alias and w:ResolvePublicDungeon(alias,'Fixture boss').key==dungeon.key)end end
assert(w:ResolvePublicDungeon('Scarlet Monastery','Library').key=='scarlet-monastery-library')
assert(not w:ResolvePublicDungeon('Dire Maul','Fixture boss') and not w:ResolvePublicDungeon('Molten Core','Fixture boss'))
fc.EncounterCoach={GetCombatContext=function()return {class='SHAMAN',tree=2}end}
fc.PublicReportCatalog=TestCatalog
ForeverCoachingDB.warcraftLogs={reviews={{comparison={specKey='SHAMAN:enhancement',rows={{you='DO NOT DISPLAY PERSONAL DATA'}}}}}}
w.GetComparisonModel=function()error('Personal comparisons must not be queried by normal pages')end
assert(w:LoadCompanionReviews()==0,'Automatic personal comparisons are paused')
local model=w:GetPublicReportModel()
assert(model.referenceOnly and model.ready and #model.specs==27 and #model.encounters==35)
for _,option in ipairs(model.specs)do
 assert(option.class==option.value:match('^([A-Z]+):'),'Optimization spec options carry the class for the shared picker icon')
end
assert(model.supportedDungeonCount==35 and model.coveredDungeonCount==2,'Supported scope is separate from supplied report coverage')
assert(model.status=='This is not a verified ranking across every log on Warcraft Logs.','Ready view shows only the ranking disclaimer, without scan statistics or technical status')
assert(model.selectedSpec=='SHAMAN:enhancement')
assert(model.nextFight==nil and model.rows[1].you==nil)
assert(model.rows[1].action=='Damage by ability','One compact damage section replaces technical run descriptions')
local foundBoss=false;for _,section in ipairs(model.sections)do if section.label:find('Fixture Boss',1,true)then foundBoss=true end end;assert(foundBoss)
for _,option in ipairs(model.encounters)do assert(not option.label:find('Fixture ',1,true),'Dropdown contains dungeons, never players')end
local parent=CreateFrame('Frame');parent:SetSize(800,440);parent:Show()
fc.testPanel=fc:BuildWarcraftLogsPanel(parent,728)
fc.RefreshCombatReview=function(self)self.testPanel.refresh()end
local function visible(text)for _,f in ipairs(TestFrames)do if f:IsShown() and f.text==text then return true end end end
assert(visible('ENCOUNTER') and visible('OBSERVED ROTATION'))
for _,label in ipairs({'YOU','NEXT FIGHT','DO NOT DISPLAY PERSONAL DATA','No matching fight','100-PARSE PLAYERS'})do assert(not visible(label),'Comparison UI must be paused: '..label)end
assert(fc.testPanel.status.text:find(w.publicNotice,1,true))
assert(w:SetPublicEncounter('dungeon:shadowfang-keep'))
assert(w:GetPublicReportModel().rows[1].action=='Damage by ability')
assert(not w:GetPublicReportModel().status:find('Fixture Shaman',1,true),'Player names are not displayed')
assert(w:SetPublicSpec('MAGE:fire'))
assert(fc.testPanel.model.selectedSpec=='MAGE:fire')
assert(w:SetPublicEncounter('dungeon:shapers-terrace'),'Missing-data dungeons remain selectable')
local pending=w:GetPublicReportModel()
assert(not pending.ready and pending.metrics:find("Shaper's Terrace",1,true) and pending.status:find('is supported',1,true))
assert(#pending.rows==0 and pending.scenario==nil,'A supported dungeon must not invent report examples')
assert(w:SetPublicSpec('SHAMAN:enhancement'))
assert(w:GetPublicReportModel().selectedEncounter=='dungeon:shapers-terrace','Preserve dungeon selection across spec changes')
assert(w:SetPublicEncounter('dungeon:shadowfang-keep'))
assert(not w:SetPublicEncounter('invented') and not w:SetPublicSpec('MAGE:invented'))
assert(w:SetPublicSpec('SHAMAN:restoration') and w:SetPublicEncounter('dungeon:ruins-of-lordaeron'))
local healer=w:GetOptimizationModel();assert(healer.metrics:find('healing overview',1,true) and healer.rows[1].action=='Healing by ability' and healer.rows[1].totalHealing==1200 and healer.rows[1].totalHPS==20 and not healer.rows[1].totalDamage,'Whole-dungeon healer view uses effective healing/HPS')
local healerPage=fc:BuildOptimizationPage(parent)
healerPage.reportControls.metric='healing';healerPage.refresh()
local healingRow,castRow
for i,row in ipairs(healerPage.document.rows) do
 local label=row.widget.text or ''
 if label:find('Healing done / 1.2k',1,true) then healingRow=i end
 if label=='Cast sequence' then castRow=i end
end
assert(healerPage.analysis.healing==1200 and healingRow and not castRow,'Optimization opens only the selected report section')
assert(w:SetPublicSection('trash'));healer=w:GetOptimizationModel();assert(healer.rows[1].totalHealing==400 and healer.rows[1].totalHPS==20 and healer.rows[1].reference:find('HPS',1,true) and not healer.rows[1].reference:find('DPS',1,true),'Trash healing is independent of boss healing')
assert(w:SetPublicSpec('SHAMAN:enhancement'))
local sample=TestCatalog.examples[1];local original=sample.scenario.sourceURL
local originalInstance=sample.instanceId;sample.instanceId=0;assert(w:PreparePublicExample(sample),'An unknown numeric zone ID is allowed only when supported dungeon names identify it');sample.instanceId=originalInstance
sample.scenario.sourceURL='https://example.com/fake';assert(not w:PreparePublicExample(sample));sample.scenario.sourceURL=original
sample.scenario.items[1].itemID=nil;assert(not w:PreparePublicExample(sample));sample.scenario.items[1].itemID=900
sample.scenario.casts[1].at=-1;assert(not w:PreparePublicExample(sample));sample.scenario.casts[1].at=1
local savedSpell=sample.rotations[1].opener[1].spellID
sample.rotations[1].opener[1].spellID=6603;assert(not w:PreparePublicExample(sample),'Reject automatic attacks in supplied rotation summaries');sample.rotations[1].opener[1].spellID=savedSpell
local savedEnd=sample.rotations[1]['end'];sample.rotations[1]['end']=sample.duration+1;assert(not w:PreparePublicExample(sample),'Reject summaries outside the recorded run');sample.rotations[1]['end']=savedEnd
local lastStep=sample.rotations[1].steps[#sample.rotations[1].steps];local lastEnd=lastStep['end'];local span=sample.rotations[1]['end']-sample.rotations[1].start
lastStep['end']=span+0.000000001;local rounded=assert(w:PreparePublicExample(sample),'Floating-point subtraction must not hide a valid boundary cast');assert(rounded.rotations[1].steps[#rounded.rotations[1].steps]['end']<=span)
lastStep['end']=span+0.01;assert(not w:PreparePublicExample(sample),'Actual out-of-bounds cast times remain rejected');lastStep['end']=lastEnd
sample.player='Fixture |cffff0000 markup';local clean=assert(w:PreparePublicExample(sample));assert(clean.player:find('||c',1,true))
local partial={schema=1,source='Warcraft Logs',examples={}}
for _,e in ipairs(TestCatalog.examples)do if not (e.class=='SHAMAN' and e.spec=='Enhancement' and e.dungeonKey=='shadowfang-keep')then partial.examples[#partial.examples+1]=e end end
fc.PublicReportCatalog=partial;assert(w:SetPublicSpec('SHAMAN:enhancement'));assert(w:SetPublicEncounter('dungeon:shadowfang-keep'))
assert(w:GetPublicReportModel().status:find('other specs',1,true),'Distinguish other-spec reports from missing dungeon data')
local otherLabel=false;for _,option in ipairs(w:GetPublicReportModel().encounters)do if option.value=='dungeon:shadowfang-keep'then otherLabel=option.label:find('other specs available',1,true)end end;assert(otherLabel)
fc.ForeverSpellCatalog={classes={SHAMAN={spells={['Boss damage ability']={ids={101,102}}}},WARLOCK={spells={['Shadow Bolt']={}}}}}
fc.PublicReportCatalog=LongCatalog;assert(w:SetPublicSpec('SHAMAN:enhancement'));assert(w:SetPublicEncounter('dungeon:ruins-of-lordaeron'))
local full=w:GetPublicReportModel();assert(full.selectedRun:find(':999',1,true) and full.rows[1].totalDamage==12000 and full.rows[1].totalDPS==200,'Overall uses whole-dungeon output and elapsed time, with highest output selected first')
ForeverDungeonJournal_NS={
 DB={['Ruins of Lordaeron']={icon='Fallback',bosses={{name='Winner boss'},{name='Journal-only boss'},{name='Trash Drops',trash=true}}}},
 DUNGEON_HOME_ART={['Ruins of Lordaeron']='JournalArt'},
 DUNGEON_HOME_TEXCOORD={['Ruins of Lordaeron']={0,1,.1,.9}},
}
local page=fc:BuildOptimizationPage(parent)
page.catalogScroll:SetHeight(390)
page.refresh()
assert(page.catalogScrollbar:IsShown() and #page.catalogRows>6,'The catalog scrolls a single list of instance cards')
page.catalogScroll.scripts.OnMouseWheel(page.catalogScroll,-100)
assert(page.catalogScroll:GetVerticalScroll()==page.catalogScroll:GetVerticalScrollRange(),'Scrolling reaches the last card')
fc.RefreshCombatReview=function(self)self.testPanel.refresh();if self.optimizationView and self.optimizationView.parent:IsShown()then self.optimizationView.refresh()end end
assert(page.document and page.specPicker and page.sectionPicker and not page.dungeonPicker,'Select instances only from the catalog')
page.catalogSearch:SetText('lordaeron');page.catalogSearch.scripts.OnTextChanged()
assert(page.catalogScroll:GetVerticalScroll()==0 and not page.catalogScrollbar:IsShown(),'Search resets scrolling and hides an unnecessary scrollbar')
assert(page.catalogRows[1].entry.name=='Ruins of Lordaeron' and page.catalogRows[1].icon.texture=='JournalArt','Search uses artwork from the installed journal')
assert(page.catalogRows[1].icon.height>29 and math.abs(page.catalogRows[1].icon.width/page.catalogRows[1].icon.height-2.5)<.01,'Artwork remains proportional at catalog size')
page.catalogSearch:SetText('');page.catalogSearch.scripts.OnTextChanged()
page.raidMode=true;page.refresh()
for i,expected in ipairs({{"Onyxia's Lair",40,1},{"Hyjal Summit",20,13},{"Barrow Deeps",10,9}}) do
 local raid=page.catalogRows[i].entry
 assert(raid.name==expected[1] and raid.players==expected[2] and #raid.bosses==expected[3],
  'The Forever raid roster is available without Encounter Journal APIs')
end
do
 local locale,reports,original=fc.Localization,fc.PublicRaidReports,page.sectionPicker.SetOptions
 local options,tip
 fc.Localization={RefreshWidget=function()end,Message=function(_,id)return id end,
  Text=function(_,id) if id=='raid.barrow.umbrinoth' then tip=true end return id end}
 page.sectionPicker.SetOptions=function(self,rows,...) options=rows;return original(self,rows,...) end
 page.raid='raid:barrow-deeps'
 page.unrecorded='boss:umbrinoth'
 page.refresh()
 assert(#options==9 and options[9].label=='Umbrinoth' and not options[9].id and tip)
 local rows={{id=3490,name='Sonya Darkhollow'}}
 fc.PublicRaidReports={zones={{id=3003,encounters=rows}}}
 page.refresh()
 assert(#options==9 and options[8].label=='Sonya Darkhallow' and options[8].id==3490)
 local display
 SetPortraitTextureFromCreatureDisplayID=function(_,id)display=id end
 local texture={SetTexCoord=function()end,SetVertexColor=function()end}
 assert(options[8].portrait(texture) and display==142071)
 assert(options[9].portrait(texture) and display==144614)
 SetPortraitTextureFromCreatureDisplayID=nil
 rows[2]={name='Umbrinoth',id=3488}
 page.refresh()
 assert(#options==9 and options[9].id==3488)
 local pulls=fc:GetReviewEncounterOptions({raid={name='The Barrow Deeps',attempts={
  {id=3488,name='Umbrinoth',kill=false},{id=3488,name='Umbrinoth',kill=true}}}})
 assert(#pulls==3 and #pulls[3].attempts==2 and pulls[3].portrait)
 fc.Localization,fc.PublicRaidReports,page.sectionPicker.SetOptions=locale,reports,original
 page.raid=nil;page.unrecorded=nil
end
ForeverDungeonJournal_NS.RAIDS={{page='Hyjal Summit',art='HyjalJournalArt'}}
page.refresh()
assert(page.catalogRows[2].icon.texture=='HyjalJournalArt','Raid cards use DungeonJournal artwork when available')
page.raidMode=false;page.refresh()
page.sectionPicker.scripts.OnClick(page.sectionPicker)
local journalBoss
for _,widget in ipairs(TestFrames) do if widget:IsShown() and widget.text=='Journal-only boss' then journalBoss=widget end end
assert(journalBoss,'Journal bosses remain selectable with no recorded pull')
journalBoss.scripts.OnClick(journalBoss)
assert(not page.analysis,'The report pane does not substitute data for an unrecorded boss')
local fallback=w:GetPublicEncounterReference('SHAMAN:enhancement','ruins-of-lordaeron','boss:fixture boss 1','dps')
assert(fallback and fc:BuildReportAnalysis(fallback,'boss:fixture boss 1',true),'A boss absent from the winning dungeon run can use another same-spec example')
assert(not w:GetPublicEncounterReference('SHAMAN:restoration','ruins-of-lordaeron','boss:missing encounter','hps'),'Do not use another encounter or spec for an uncovered boss')
assert(#page.model.sections==3 and page.model.selectedSection=='overall' and not page.model.runs,'Only the highest-output log is displayed across Overall, trash and bosses')
for _,row in ipairs(page.model.rows)do assert(not row.action:find('Winner boss',1,true),'Trash view must not dump boss casts')end
assert(w:SetPublicSection('boss:winner boss'))
assert(page.model.sectionLabel=='Winner boss')
assert(#page.model.rows==1 and page.model.rows[1].reference:find('Shadow Bolt [Proc / other effect]',1,true),'Non-class damage is labeled without inventing a weapon source; timestamp cards are removed')
local bossAbility,meterCount=false,0;for _,row in ipairs(page.model.rows)do if row.meter then meterCount=meterCount+1;bossAbility=row.meter[1].amount==15000 and row.meter[1].share==75 and row.meter[1].value:find('15.0k dmg - 385 DPS',1,true);assert(#row.meter==9,'A ninth ability remains in the same meter');assert(row.reference:find('Blood Fury [Racial]',1,true) and row.reference:find('Solid Dynamite [Profession / item]',1,true),'Optional contributions have bracket labels')else assert(not row.reference:find('Blood Fury',1,true),'Racial casts are hidden from existing catalog timelines')end;assert(not row.reference:find('Trash damage ability',1,true),'Boss damage excludes trash')end;assert(bossAbility and meterCount==1,'One boss meter shows abbreviated damage, encounter DPS and percentages')
for _,row in ipairs(page.model.rows)do assert(not row.action:find('Trash mobs',1,true),'Boss view must not dump trash casts')end
assert(not w:SetPublicSection('boss:invented'),'Reject missing encounters')
assert(w:SetPublicSection('trash'))
assert(#page.model.rows==1 and page.model.rows[1].meter[1].amount==500 and page.model.rows[1].meter[1].dps==25,'One meter aggregates trash damage with DPS over the union of pull durations')
assert(page.analysis.damage==500 and page.analysis.duration==20,'Show trash totals across the union of pull durations')
local recovered=0
for _,event in ipairs(page.analysis.events) do
 if event.name=='Shoot' and event.at==2 then recovered=recovered+1 end
 assert(event.name~='Already represented cast','Keep grouped casts from being counted twice')
end
assert(recovered==1,'Recover timestamped casts removed by the older rotation filter once, even across overlapping pulls')
page.reportControls.metric='damage';page.refresh()
assert(page.document.groups[1].meterRows[1]:IsShown(),'Render damage as compact meter bars')
assert(not page.document.groups[1].meterRows[1].scripts.OnClick,'Damage rows are display-only')
local timeline=page.reportControls.timeline
local itemInMeter=false
for _,row in ipairs(page.document.groups[1].meterRows)do
 if row.name.text:find('Iron Grenade',1,true) then itemInMeter=true end
end
assert(itemInMeter,'Item damage stays in the meter')
assert(not timeline:IsShown(),'The cast timeline is collapsed while Damage is selected')
page.reportControls.sectionPicker.buttons[3].scripts.OnClick()
assert(page.reportControls.section=='cast' and timeline:IsShown(),'Cast Sequence opens directly from its button')
local tailIndex
local shown,combined={}
for i,event in ipairs(timeline.events) do
 assert(not shown[event.name],'Each spell appears only once')
 assert(event.name~='Iron Grenade','Item use stays out of the cast sequence')
 shown[event.name]=true
 if event.name=='Tail combat action' then tailIndex=i;combined=event.count end
end
assert(combined==2,'Repeat casts contribute to the count on the single icon')
local opening
for _,widget in ipairs(TestFrames) do
 if widget.parent==timeline and widget.event==timeline.events[1] then opening=widget end
 assert(widget.parent~=timeline or widget.frameType~='Slider','The cast strip has no scrollbar')
end
assert(tailIndex and timeline.first==1 and opening.phase.text=='Start of fight' and opening.count.text:match('^x[1-9]'))
assert(timeline.events[timeline.openerEnd].at<3 and timeline.events[timeline.openerEnd+1].at>=3,'The opening phase ends at three seconds')
local untimedDamage
for i=timeline.timedEnd+1,#timeline.events do
 local ability=timeline.events[i]
 if ability.name=='Trash damage ability' then untimedDamage=ability.untimed and not ability.at end
end
assert(untimedDamage,'Include damage abilities with no timing in the cast strip')
assert(not visible('Abilities with cast timing'),'Use the cast strip alone')
timeline:SetSize(610,timeline:GetHeight());timeline:Layout()
local visibleCasts=0
for _,widget in ipairs(TestFrames) do if widget.parent==timeline and widget.event and widget:IsShown() then visibleCasts=visibleCasts+1 end end
assert(visibleCasts==21,'Wrap the complete strip into three compact rows at report width')
local cursor,oldCursor=0,GetCursorPosition
GetCursorPosition=function()return cursor,0 end
timeline.scripts.OnMouseDown(timeline,'LeftButton')
cursor=-(tailIndex-1)*82
timeline.scripts.OnUpdate(timeline)
timeline.scripts.OnMouseUp(timeline,'LeftButton')
GetCursorPosition=oldCursor
local tailMarker=false
for _,widget in ipairs(TestFrames) do
 if widget.parent==timeline and widget.event and widget:IsShown() then
  assert(not widget.scripts.OnEnter,'Cast markers have no tooltip')
  if widget.event.name=='Tail combat action' then tailMarker=true end
 end
end
assert(timeline:IsShown() and timeline:GetHeight()==294 and timeline.first>1,'The cast strip can scroll through the recorded sequence')
assert(tailMarker,'The timeline can reach late casts from recorded pulls')
local picker=page.reportControls.sectionPicker
local function displayed(label)
 for _,row in ipairs(page.document.rows) do
  if row.widget.text==label then return true end
 end
end
picker.buttons[4].scripts.OnClick()
assert(displayed('Damage taken / Trash / 0') and not timeline:IsShown(),'Damage Taken opens directly with the selected scope')
picker.buttons[6].scripts.OnClick()
assert(displayed('Dispels / 0') and not displayed('Damage taken / Trash / 0'),'Opening Dispels closes the previous section')
picker.buttons[7].scripts.OnClick()
assert(displayed('Interrupts / 0') and not displayed('Dispels / 0'),'Interrupts are one click away without scrolling through other sections')
assert(w:SetPublicEncounter('dungeon:shapers-terrace'))
assert(#page.model.rows==0 and page.model.selectedSection==nil,'Dungeon changes clear stale encounter content')
assert(w:SetPublicSpec('SHAMAN:enhancement') and w:SetPublicEncounter('dungeon:ruins-of-lordaeron'))
local tail,boss=false,false
for _,row in ipairs(full.rows)do if row.reference:find('Tail combat action',1,true)then tail=true end;if row.action=='Winner boss'then boss=true end;assert(not row.action:find('Fixture Boss',1,true),'Do not fill another encounter using the lower-ranked player')end
assert(not tail and not boss and #full.rows==3,'Keep overall and damage meters; no timestamped cast cards')
local winnerKey=full.selectedRun
local uncachedKey=LongCatalog.runs[1].code..':'..LongCatalog.runs[1].fightID..':8888'
for _,s in pairs(ForeverCoachingDB.warcraftLogs.comparisonSelections)do s.publicRun=uncachedKey;s.publicRunContext='SHAMAN:enhancement@dungeon:ruins-of-lordaeron'end
assert(w:GetPublicReportModel().selectedRun==winnerKey,'Old manual log selections cannot override the measured winner')
assert(not w.SetPublicRun,'Remove manual run selection')
local count=LongCatalog.examples[2].rotations[1].steps[1].count;LongCatalog.examples[2].rotations[1].steps[1].count=2;assert(not w:PreparePublicExample(LongCatalog.examples[2]),'Reject truncated/mismatched full sequence accounting');LongCatalog.examples[2].rotations[1].steps[1].count=count
local audited=LongCatalog.runs[1]
audited.verifiedCount=7
fc.VerifiedDungeonRuns={audited};w.publicRunIndex=nil
local verified=w:GetPublicReportModel()
assert(verified.selectedRun==winnerKey and #verified.referenceRun.rotations>0,
 'A level-matched report with combat details wins over an audited totals-only report')
local previous=fc.PublicReportCatalog
fc.PublicReportCatalog={schema=1,source='Warcraft Logs',examples={}}
local summary=w:GetPublicReportModel()
assert(summary.selectedRun==uncachedKey and summary.referenceRun.verifiedCount==7 and not summary.referenceRun.rotations,
 'Keep the overall score available if the only report has no cached combat details')
fc.PublicReportCatalog=previous
audited.verifiedCount=nil;fc.VerifiedDungeonRuns=nil;w.publicRunIndex=nil
fc.PublicReportCatalog={schema=1,source='Warcraft Logs',examples={},runs={LongCatalog.runs[2],LongCatalog.runs[3]}}
local fallback=w:GetPublicReportModel()
assert(fallback.ready and fallback.selectedRun:find(':8889$',1) and not fallback.levelMatched,
 'Keep the earlier reference when every recorded example is out of range or has no level')
assert(fallback.verifiedOverall:find('Showing the previous reference',1,true))
fc.PublicReportCatalog={schema=1,source='Warcraft Logs',examples={}}
fc:RefreshCombatReview()
assert(not fc.testPanel.model.ready and #fc.testPanel.model.rows==0)
assert(fc.testPanel.status.text:find(w.publicNotice,1,true),'Disclaimer persists for empty data')
assert(not visible('ENCOUNTER'),'Clear stale rotations when catalog becomes empty')

-- A large catalog must leave the page responsive and prepare a single
-- selected run. Opening a picker or changing encounter within it is cheap.
local many={}
for i=1,2500 do
 local row={}
 for k,v in pairs(LongCatalog.runs[1])do row[k]=v end
 row.actorID=10000+i
 many[i]=row
end
fc.PublicReportCatalog={schema=1,source='Warcraft Logs',examples=LongCatalog.examples,runs=many}
ForeverCoachingDB.warcraftLogs.comparisonSelections={}
local callbacks={}
C_Timer={After=function(_,callback)callbacks[#callbacks+1]=callback end}
local prepared=0
local loadedExact=0
fc.PublicReportExactDetails={[winnerKey]=function()
 loadedExact=loadedExact+1
 for _,raw in ipairs(LongCatalog.examples) do
  if raw.code..':'..raw.fightID..':'..raw.actorID==winnerKey then return raw end
 end
end}
local prepare=w.PreparePublicExample
w.PreparePublicExample=function(self,raw)prepared=prepared+1;return prepare(self,raw)end
w.PublicExamples=function()error('Opening report views must not validate the entire catalog')end
local asyncPage=fc:BuildOptimizationPage(parent)
assert(not asyncPage.model and #callbacks==1 and prepared==0 and loadedExact==0,'Show the page before indexing or loading exact events')
table.remove(callbacks,1)()
assert(not asyncPage.model and #callbacks==1 and prepared==0,'Yield after one batch')
while #callbacks>0 do table.remove(callbacks,1)() end
assert(asyncPage.model.ready and asyncPage.model.selectedRun==winnerKey and prepared==1 and loadedExact==1,'Load exact events for the selected report only')
assert(w:SetPublicSection('trash') and prepared==1,'Changing encounter reuses the selected run')
assert(w:SetPublicEncounter('dungeon:shapers-terrace') and prepared==1,'An uncovered dungeon does not load a different sample')
`);
 lua.lua_close(L);
 const tmp=fs.mkdtempSync(path.join(os.tmpdir(),'fc-public-test-'));
 try{const file=path.join(tmp,'catalog.lua');writePublicCatalog(catalog,file);const contents=fs.readFileSync(file,'utf8');assert(contents.includes('PublicReportCatalog')&&!contents.includes('CompanionReviews')&&!contents.includes('access_token'));assert.throws(()=>writePublicCatalog({examples:[]},file));assert.equal(fs.readFileSync(file,'utf8'),contents);}finally{fs.rmSync(tmp,{recursive:true,force:true});}
 console.log('PASS: public examples for all 27 specs/nine classes and every supplied dungeon, independent player/run selection, recorded spells/items/timing, partial-run labels, no personal comparisons, persistent testing/discretion notice, source validation and safe catalog output. Synthetic coverage fixtures; bundled example is separately sourced from a retrieved public report.');
}
main().catch(e=>{console.error(e);process.exitCode=1;});
