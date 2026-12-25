const fs=require('node:fs'),path=require('node:path');
const {createClient,profile,specFor}=require('./warcraftlogs-client.cjs');
const {combatCasts,isClassSpell}=require('./combat-rotations.cjs');
const {resolveDungeon}=require('./forever-dungeons.cjs');
const {toLua,quoteKeys}=require('./lua-data.cjs');
const {writeCatalogText}=require('./Build-PublicReportCatalog.cjs');
const normalize=s=>s.toLowerCase().replace(/[^a-z0-9]/g,'');
const exampleHeader=/\["code"\]="([A-Za-z0-9]{16})",\["fightID"\]=(\d+),\["actorID"\]=(\d+),(?:\["player"\]="(?:[^"\\]|\\.)*",)?\["class"\]="([A-Z]+)",\["spec"\]="([^"]+)",\["dungeonKey"\]="([a-z0-9-]+)"/g;
const situational=/^(kick|pummel|shield bash|counterspell|spell lock|purge|dispel magic|abolish .*|cleanse|purify|remove .*|taunt|growl|challenging .*|mocking blow|ghost wolf|sprint|dash|blink|vanish|feign death|evocation|innervate|gouge|kidney shot|cheap shot|sap|blind|disarm|concussive shot|scatter shot|wing clip|hamstring|fear|psychic scream|intimidating shout|shackle undead|banish|polymorph.*)$/i;
const offensiveSetup=/^(sunder armor|expose armor|curse of (agony|doom|elements|shadow|recklessness)|faerie fire(?: \(feral\))?|hunter's mark|shadow word: pain)$/i;
function recordCast(abilities,name,id,count,pull,effects){
 const key=normalize(name);
 const row=abilities.get(key)??{name,boss:false,trash:false,effects:new Set(),spellIDs:new Set(),trashCasts:0,encounters:new Map()};
 abilities.set(key,row);
 row.spellIDs.add(id);
 if(pull){
  const kind=pull.encounterID===0?'trash':'boss';
  row[kind]=true;
  if(kind==='trash')row.trashCasts+=count;
  const encounter=kind==='trash'?'Trash pulls':pull.name;
  if(encounter)row.encounters.set(encounter,(row.encounters.get(encounter)||0)+count);
 }
 for(const type of effects||[])row.effects.add(type);
}
function catalogFights(text){
 const byDungeon=new Map();
 function add(chunk,scope){
  for(const [,code,fight,actor,,,dungeon] of chunk.matchAll(exampleHeader)){
   if(scope&&scope!==dungeon)continue;
   if(!byDungeon.has(dungeon))byDungeon.set(dungeon,new Map());
   byDungeon.get(dungeon).set(code+':'+fight+':'+actor,[code,Number(fight),Number(actor)]);
  }
 }
 let offset=0;
 for(const update of text.matchAll(/\n-- Dungeon update ([a-z0-9-]+)\n/g)){
  const dungeon=update[1],start=update.index+update[0].length;
  const marker='\n-- End dungeon update '+dungeon+'\n';
  const end=text.indexOf(marker,start);
  if(end<0)throw Error('Catalog has an unfinished dungeon update.');
  add(text.slice(offset,update.index));
  byDungeon.delete(dungeon);
  add(text.slice(start,end),dungeon);
  offset=end+marker.length;
 }
 add(text.slice(offset));
 const reports=new Map();
 for(const rows of byDungeon.values())for(const [code,fight,actor] of rows.values()){
  if(!reports.has(code))reports.set(code,new Map());
  const fights=reports.get(code);
  if(!fights.has(fight))fights.set(fight,new Set());
  fights.get(fight).add(actor);
 }
 return reports;
}
const levelKnown=level=>Number.isInteger(level)&&level>=1&&level<=60;
function countLevel(map,level){if(levelKnown(level))map[level]=(map[level]||0)+1;}
function sampleSet(specs,key,dungeon,level,abilities,reference,metric){
 const spec=specs[key]??={runs:0,levels:{},abilities:{},samples:{}};
 spec.runs++;countLevel(spec.levels,level);
 if(levelKnown(level)){
  const instance=spec.samples[dungeon]??={};
  const sample=instance[level]??={runs:0,uses:{}};
  sample.runs++;
  for(const key of abilities.keys())sample.uses[key]=(sample.uses[key]||0)+1;
 }
 for(const [key,observed] of abilities){
  const row=spec.abilities[key]??={name:observed.name,runs:0,levels:{},instances:{},effects:{},spellIDs:{}};
  row.runs++;countLevel(row.levels,level);
  const instance=row.instances[dungeon]??={runs:0,levels:{},boss:0,trash:0};
  instance.runs++;countLevel(instance.levels,level);
  if(observed.boss)instance.boss++;
  if(observed.trash)instance.trash++;
  for(const type of observed.effects)row.effects[type]=(row.effects[type]||0)+1;
  for(const id of observed.spellIDs)row.spellIDs[id]=true;
  const harmful=observed.effects.has('damage')||offensiveSetup.test(observed.name);
  if(harmful)row.harmful=true;
  if(situational.test(observed.name)||!harmful&&(observed.effects.has('interrupt')||observed.effects.has('dispel')))row.utility=true;
  const rotationEffect=metric==='hps'?observed.effects.has('heal'):harmful;
  if(rotationEffect&&!situational.test(observed.name)&&observed.trashCasts>=2)row.rotationRuns=(row.rotationRuns||0)+1;
  if(reference&&observed.encounters){
   instance.examples??={};
   for(const [encounter,count] of observed.encounters){
    const previous=instance.examples[encounter];
    if(!previous&&Object.keys(instance.examples).length>=6)continue;
    if(!previous||count>previous.casts)instance.examples[encounter]={...reference,casts:count};
   }
  }
 }
}
function rankedRuns(text,candidates){
 const groups=new Map();
 for(const header of text.matchAll(exampleHeader)){
  const [,code,fight,actor,className,spec,dungeon]=header;
  if(!candidates.get(code)?.get(Number(fight))?.has(Number(actor)))continue;
  // Output fields precede the first nested event table in generated report rows.
  const summary=text.slice(header.index+header[0].length,header.index+header[0].length+960).split(/,\["\w+"\]=\{|\}/,1)[0];
  const metric=summary.match(/\["metric"\]="(dps|hps)"/)?.[1];
  const score=Number(summary.match(/\["performance"\]=([\d.eE+-]+)/)?.[1]);
  const role=summary.match(/\["role"\]="(healer|dps|tank)"/)?.[1];
  if(!metric||!role||metric!==(role==='healer'?'hps':'dps')||!Number.isFinite(score)||score<0||
     !/\["complete"\]=true/.test(summary)||!/\["kill"\]=true/.test(summary)||!/\["gameVersion"\]=\d+/.test(summary)||
     /\["rankingScope"\]="(?!dungeon")/.test(summary))continue;
  const specKey=className+':'+normalize(spec)+':'+(role==='tank'?'tank':metric);
  const group=specKey+':'+dungeon,id=code+':'+fight+':'+actor;
  if(!groups.has(group))groups.set(group,new Map());
  const candidatesInGroup=groups.get(group);
  const previous=candidatesInGroup.get(id);
  if(!previous||score>previous.score)candidatesInGroup.set(id,{id,code,fight:Number(fight),actor:Number(actor),specKey,dungeon,metric,score});
 }
 return [...groups.values()].map(group=>[...group.values()].sort((a,b)=>b.score-a.score||a.id.localeCompare(b.id)));
}
function findChanges(spec){
 for(const [dungeon,levels] of Object.entries(spec.samples)){
  const eligible=Object.keys(levels).map(Number).filter(level=>levels[level].runs>=3).sort((a,b)=>a-b);
  for(let i=1;i<eligible.length;i++){
   const low=eligible[i-1],high=eligible[i],before=levels[low],after=levels[high];
   for(const [oldKey,used] of Object.entries(before.uses)){
    if(used*2<before.runs||Object.entries(levels).some(([level,group])=>Number(level)>=high&&group.uses[oldKey]))continue;
    const alternate=Object.keys(after.uses).filter(key=>!before.uses[key]&&after.uses[key]*2>=after.runs)
     .sort((a,b)=>after.uses[b]-after.uses[a]||a.localeCompare(b))[0];
    if(!alternate)continue;
    const change={dungeon,low,high,before:before.runs,after:after.runs,old:spec.abilities[oldKey].name,new:spec.abilities[alternate].name};
    (spec.abilities[oldKey].changes??=[]).push(change);
    (spec.abilities[alternate].changes??=[]).push(change);
   }
  }
 }
 delete spec.samples;
}
function observedAbilities(report,fight,actor,stream){
 const target=profile(report,fight,actor,stream);
 const pulls=[...(fight.dungeonPulls||[])].sort((a,b)=>a.startTime-b.startTime);
 const effects=new Map(),abilities=new Map();
 for(const event of target.events){
  if(event.sourceID!==actor.id||!['damage','heal','interrupt','dispel','applydebuff','applybuff'].includes(event.type))continue;
  const key=normalize(target.abilities.get(event.abilityGameID)||'');
  const list=effects.get(key)??new Set();
  list.add(event.type);effects.set(key,list);
 }
 let pullIndex=0;
 for(const cast of combatCasts(target,fight.startTime,fight.endTime)){
  const name=target.abilities.get(cast.abilityGameID);
  if(!name)continue;
  const key=normalize(name);
  if(!key)continue;
  while(pulls[pullIndex]&&cast.timestamp>=pulls[pullIndex].endTime)pullIndex++;
  const pull=pulls[pullIndex];
  if((pulls.length&&(!pull||cast.timestamp<pull.startTime))||!isClassSpell(actor.subType,cast.abilityGameID))continue;
  recordCast(abilities,name,cast.abilityGameID,1,pull,effects.get(key));
 }
 return {level:target.level,abilities};
}
function catalogSequences(text,candidates){
 const headers=[...text.matchAll(exampleHeader)],samples=new Map();
 for(let i=0;i<headers.length;i++){
  const header=headers[i], [,code,fight,actor,className,spec,dungeon]=header;
  if(!candidates.get(code)?.get(Number(fight))?.has(Number(actor)))continue;
  const source=text.slice(header.index+header[0].length,headers[i+1]?.index);
  const rotation=source.indexOf('["rotations"]='),end=source.indexOf('["spells"]=',rotation);
  if(rotation<0||end<0)continue;
  const abilities=new Map();
  let hasSequence=false;
  for(const [,kind,body] of source.slice(rotation,end).matchAll(/\["combatOnly"\]=true,\["kind"\]="(boss|trash)"([\s\S]*?)(?=\["combatOnly"\]|$)/g)){
   const sequence=body.match(/\["steps"\]=\{([\s\S]*?)\},\["fullSequence"\]=true,\["combatCasts"\]=\d+,\["complete"\]=true/);
   if(!sequence)continue;
   hasSequence=true;
   const name=body.match(/^,\["name"\]="((?:[^"\\]|\\.)*)"/)?.[1];
   const pull={encounterID:kind==='trash'?0:1,name:name?.replace(/\\(["\\])/g,'$1')};
   const effects=new Map();
   for(const [field,type] of [['damage','damage'],['healing','heal']]){
    const rows=body.match(new RegExp('\\["'+field+'"\\]=\\{([\\s\\S]*?)\\},\\["'))?.[1]||'';
    for(const [,spell] of rows.matchAll(/\["name"\]="((?:[^"\\]|\\.)*)",\["amount"\]=[\d.e+-]+/g)){
     const key=normalize(spell),set=effects.get(key)??new Set();set.add(type);effects.set(key,set);
    }
   }
   for(const [,spell,quoted,count] of sequence[1].matchAll(/\["spellID"\]=(\d+),\["name"\]="([^"\\]*(?:\\.[^"\\]*)*)",\["at"\]=[\d.e+-]+,\["end"\]=[\d.e+-]+,\["count"\]=(\d+)/g)){
    const id=Number(spell),name=quoted.replace(/\\(["\\])/g,'$1');
    if(isClassSpell(className,id))recordCast(abilities,name,id,Number(count),pull,effects.get(normalize(name)));
   }
  }
  if(hasSequence&&abilities.size)samples.set(code+':'+fight+':'+actor,{className,spec,dungeon,abilities,reference:{code,fight,actor}});
 }
 return samples;
}
async function buildRecordedLessons({catalogFile,destinations,cacheDirectory}){
 // The patterns below read ["key"]= rows.
 const text=quoteKeys(fs.readFileSync(catalogFile,'utf8')),candidates=catalogFights(text),specs={};
 const groups=rankedRuns(text,candidates),sequences=catalogSequences(text,candidates);
 // Warcraft Logs reports the primary tree. Stormstrike in an Elemental run
 // proves an Enhancement investment, but does not identify the exact build.
 const hybridGroups=groups.filter(rows=>rows[0].specKey==='SHAMAN:elemental:dps').map(rows=>
  rows.filter(run=>sequences.get(run.id)?.abilities.has('stormstrike'))
   .map(run=>({...run,specKey:'SHAMAN:elehance:dps'}))).filter(rows=>rows.length);
 groups.push(...hybridGroups);
 const client=createClient({cacheDirectory,fetcher:async()=>{throw Error('No cached response');}});
 const missedReports=new Set();
 let observed=0,leveled=0,withoutTopSequence=0;
 async function cachedSample(run){
  if(missedReports.has(run.code))return;
  let report;
  try{report=await client.report(run.code);}catch{missedReports.add(run.code);return;}
  const fight=report.fights.find(row=>row.id===run.fight);
  const actor=report.masterData.actors.find(row=>row.id===run.actor&&row.type==='Player');
  if(!fight?.kill||fight.inProgress||!actor||resolveDungeon(fight.gameZone?.name,fight.name,fight.dungeonPulls)?.key!==run.dungeon)return;
  const spec=specFor(report,fight,actor);
  if(!spec||actor.subType.toUpperCase()+':'+normalize(spec)!==run.specKey.slice(0,run.specKey.lastIndexOf(':')))return;
  let stream;
  try{stream=await client.events(run.code,fight);}catch{return;}
  if(stream.complete)return observedAbilities(report,fight,actor,stream);
 }
 for(const rows of groups){
  for(const run of rows){
   const embedded=sequences.get(run.id);
   const sample=embedded||await cachedSample(run);
   if(!sample?.abilities.size)continue;
   if(run!==rows[0])withoutTopSequence++;
   sampleSet(specs,run.specKey,run.dungeon,sample.level,sample.abilities,{code:run.code,fight:run.fight,actor:run.actor},run.metric);
   observed++;if(levelKnown(sample.level))leveled++;
   break;
  }
 }
 if(!observed)throw Error('No complete report streams or recorded cast sequences were available for Learn.');
 for(const [specKey,spec] of Object.entries(specs)){
  const minimum=Math.min(2,spec.runs);
  for(const item of Object.values(spec.abilities)){
   if((item.rotationRuns||0)>=minimum)item.category='rotation';
   else if(item.utility||!item.harmful)item.category='utility';
   if(specKey.endsWith(':hps')&&item.effects.heal&&item.category!=='rotation')item.category='utility';
  }
 }
 for(const spec of Object.values(specs))findChanges(spec);
 const data={schema:4,observed,total:groups.length,leveled,withoutTopSequence,specs};
 const lua='-- Recorded dungeon ability evidence. Regenerate from the public report cache.\nForeverCoaching=ForeverCoaching or {}\nForeverCoaching.RecordedAbilityEvidence='+toLua(data)+'\n';
 for(const destination of destinations)writeCatalogText(destination,lua);
 return data;
}
if(require.main===module){
 const root=path.resolve(__dirname,'..');
 buildRecordedLessons({
  catalogFile:path.join(root,'addons/ForeverCoaching_Reports/Data/PublicReportCatalog.lua'),
  destinations:[path.join(root,'addons/ForeverCoaching/Data/RecordedAbilityEvidence.lua')],
  cacheDirectory:path.join(root,'.local/warcraftlogs/api-cache')
 }).then(({observed,total,leveled,withoutTopSequence,specs})=>console.log({observed,total,leveled,withoutTopSequence,specs:Object.keys(specs).length})).catch(e=>{console.error(e.message);process.exitCode=1;});
}
module.exports={buildRecordedLessons,catalogFights,catalogSequences,rankedRuns,sampleSet,findChanges,observedAbilities};
