const fs=require('fs'),readline=require('readline');
const {resolveDungeon}=require('./forever-dungeons.cjs');
const reentryWindow=5*60*1000;
const hyjalSummit={key:'hyjal-summit',finalEncounterID:3343};
const damageEvents=new Set(['SWING_DAMAGE','SPELL_DAMAGE','SPELL_PERIODIC_DAMAGE','RANGE_DAMAGE','SPELL_BUILDING_DAMAGE','ENVIRONMENTAL_DAMAGE']);
function csv(text){
 const fields=[];let value='',quoted=false,depth=0;
 for(let i=0;i<text.length;i++){const c=text[i];
  if(c==='"'){if(quoted&&text[i+1]==='"'){value+='"';i++;}else quoted=!quoted;}
  else if(c===','&&!quoted&&depth===0){fields.push(value);value='';}
  else{if(!quoted&&'(['.includes(c))depth++;if(!quoted&&')]'.includes(c))depth--;value+=c;}
 }fields.push(value);return fields;
}
function timestamp(text){const m=text.match(/^(\d+)\/(\d+)\/(\d{4}) (\d+):(\d+):(\d+)(?:\.(\d+))?$/);if(!m)return;return Date.UTC(+m[3],+m[1]-1,+m[2],+m[4],+m[5],+m[6],Math.floor(Number('0.'+(m[7]||0))*1000));}
function logParser(){
 const identities=new Map(),fights=[],visits=new Map();let version,advanced=false,zone,zoneDifficulty=0,boss,trash,last=0,serial=0,malformed=0,zoneSerial=0;
 function segment(kind,start,name,difficulty=zoneDifficulty){return {kind,start,end:start,name,difficulty,dungeonKey:zone.key,zoneSerial,actors:new Map()};}
 function actor(s,guid){
  if(!s.actors.has(guid))s.actors.set(guid,{damage:new Map(),healingBySpell:new Map(),damageTakenBySpell:new Map(),healing:0,damageTaken:0,casts:new Map(),deaths:0,dispels:0,interrupts:0,events:[]});
  return s.actors.get(guid);
 }
 function addAmount(spells,spellID,name,amount){
  if(!amount)return;
  const key=spellID||name;
  const row=spells.get(key)||{spellID,name,amount:0};
  row.amount+=amount;spells.set(key,row);
 }
 function addHealing(stats,spellID,name,amount){
  stats.healing+=amount;
  if(Number.isSafeInteger(spellID)&&spellID>0)addAmount(stats.healingBySpell,spellID,name,amount);
 }
 function close(s,end,kill){if(!s)return;s.end=Math.max(s.start+1000,end);s.kill=kill;fights.push(s);}
 function closeTrash(){if(trash){close(trash,trash.end,true);trash=null;}}
 function closeZone(){closeTrash();if(boss){close(boss,last,false);boss=null;}zone=null;}
 function identify(p){
  if(p[1]?.startsWith('Player-')&&/^0x/i.test(p[3]||'')&&(Number(p[3])&1))identities.set(p[1],p[2]);
  if(p[5]?.startsWith('Player-')&&/^0x/i.test(p[7]||'')&&(Number(p[7])&1))identities.set(p[5],p[6]);
 }
 function consume(line){
  const split=line.indexOf('  ');if(split<0)return;const at=timestamp(line.slice(0,split));if(!Number.isFinite(at))return;last=at;
  const p=csv(line.slice(split+2)),type=p[0];
  if(type==='COMBAT_LOG_VERSION'){if(zone)zoneSerial++;closeZone();version=Number(p[1]);advanced=p[3]==='1';if(version!==22)throw Error(`Combat log version ${version} is not supported; no private data was delivered.`);return;}
  if(type==='ZONE_CHANGE'){
   // Hyjal's interior subzones emit ZONE_CHANGE even in the middle of a boss.
   const hyjal=p[1]==='2981'&&Number(p[3])>0;
   if(hyjal&&zone?.key==='hyjal-summit'&&zoneDifficulty===Number(p[3]))return;
   if(zone)visits.get(zoneSerial).exitedAt=at;
   closeZone();zone=hyjal?hyjalSummit:resolveDungeon(p[2]);zoneDifficulty=Number(p[3])||0;
   if(zone){
    const visit=visits.get(zoneSerial);
    if(zone.finalEncounterID&&visit?.dungeonKey===zone.key&&visit.difficulty===zoneDifficulty&&
       !visit.completedAt&&visit.exitedAt!==undefined&&at-visit.exitedAt<=reentryWindow){
     delete visit.exitedAt;
    }else{
     zoneSerial++;
     visits.set(zoneSerial,{dungeonKey:zone.key,zoneName:hyjal?'Hyjal Summit':p[2],difficulty:zoneDifficulty,finalEncounterID:zone.finalEncounterID});
    }
   }
   return;
  }
  if(!zone)return;
  if(type==='ENCOUNTER_START'){closeTrash();if(boss)close(boss,at,false);boss=segment('boss',at,p[2],Number(p[3]));boss.encounterID=Number(p[1]);return;}
  if(type==='ENCOUNTER_END'){
   if(boss&&boss.name===p[2]&&boss.encounterID===Number(p[1])){
    const kill=p[5]==='1';
    if(zone.key==='hyjal-summit'&&(kill||p[5]==='0')){
     const visit=visits.get(zoneSerial);
     (visit.attempts??=[]).push({id:boss.encounterID,name:boss.name,start:boss.start,end:at,kill});
    }
    close(boss,at,kill);boss=null;
    if(kill&&Number(p[1])===zone.finalEncounterID)visits.get(zoneSerial).completedAt=at;
   }
   return;
  }
  identify(p);
  if(trash&&at-trash.end>15000)closeTrash();
  const damage=damageEvents.has(type);
  const hostile=!!((Number(p[3])|Number(p[7]))&0x40);
  if(!boss&&hostile&&(damage||type==='SPELL_CAST_SUCCESS'||type==='SPELL_ABSORBED')){if(!trash)trash=segment('trash',at,'Trash mobs');trash.end=at;}
  const current=boss||trash;if(!current)return;
  record(current,p,at,advanced,true);
 }
 // The recovery reader supplies exact non-overlapping windows rather than
 // relying on final boss kills or the standard importer's trash timeout.
 function record(current,p,at,advanced,identified=false){
  const type=p[0],damage=damageEvents.has(type);
  if(!identified)identify(p);
  const elapsed=(at-current.start)/1000;
  if(type==='UNIT_DIED'&&identities.has(p[5])){
   const stats=actor(current,p[5]);
   const death={kind:'death',at:elapsed,name:'Death'};
   const hits=(stats.incoming||[]).filter(hit=>hit.at<=at&&at-hit.at<=10000);
   if(hits.length){
    death.incoming=hits.map(hit=>({name:hit.name,source:hit.source,spellID:hit.spellID,ago:(at-hit.at)/1000}));
    // Do not call the last hit lethal just because it preceded UNIT_DIED.
    const lastHit=hits[hits.length-1];
    if(lastHit.overkill>0&&at-lastHit.at<=1000&&hits.filter(hit=>hit.overkill>0).length===1)death.killingBlow=true;
   }
   stats.incoming=[];stats.deaths++;stats.events.push(death);
  }
  if(damage){
   const source=identities.has(p[1]),target=identities.has(p[5]);
   if(!source&&!target)return;
   const swing=type==='SWING_DAMAGE',environment=type==='ENVIRONMENTAL_DAMAGE',base=swing?9:environment?10:12;
   const index=base+(advanced?19:0),amount=Number(p[index]),overkill=Number(p[index+2]);
   if(!Number.isFinite(amount)||amount<0||!Number.isFinite(overkill)){if(!environment)malformed++;return;}
   const effective=Math.max(0,amount-Math.max(0,overkill));
   const id=swing?6603:environment?undefined:Number(p[9]);
   const name=swing?'Melee':environment?p[9]:p[10];
   if(target){
    const stats=actor(current,p[5]);stats.damageTaken+=effective;
    if(effective>0&&name){
     const incoming=stats.incoming||(stats.incoming=[]);
     incoming.push({at,name,spellID:id,source:!environment&&p[2]&&p[2]!=='nil'?p[2]:undefined,overkill});
     if(incoming.length>3)incoming.shift();
    }
    addAmount(stats.damageTakenBySpell,Number.isSafeInteger(id)&&id>0?id:undefined,name||'Unknown source',effective);
   }
   if(source&&!environment){
    if(!Number.isSafeInteger(id)||id<=0){malformed++;return;}
    addAmount(actor(current,p[1]).damage,id,name,effective);
   }
   return;
  }
  if(type==='SPELL_ABSORBED'){
   const caster=p[9]?.startsWith('Player-')?9:12;
   if(p[caster]?.startsWith('Player-')&&/^0x/i.test(p[caster+2]||'')&&(Number(p[caster+2])&1)&&(Number(p[7])&0x10)){
    identities.set(p[caster],p[caster+1]);const absorbed=Number(p[caster+7]);
    if(Number.isFinite(absorbed)&&absorbed>=0)addHealing(actor(current,p[caster]),Number(p[caster+4]),p[caster+5],absorbed);
   }return;
  }
  if(!identities.has(p[1]))return;
  if(type==='SPELL_CAST_SUCCESS'){
   const id=Number(p[9]);if(!Number.isSafeInteger(id)||id<=0)return;
   const casts=actor(current,p[1]).casts,spell=casts.get(id)||{spellID:id,name:p[10],count:0,first:(at-current.start)/1000,last:0};spell.count++;spell.last=(at-current.start)/1000;casts.set(id,spell);
   actor(current,p[1]).events.push({kind:'cast',at:elapsed,spellID:id,name:p[10],target:p[6]});
  }
  if(type==='SPELL_DISPEL'||type==='SPELL_STOLEN'||type==='SPELL_INTERRUPT'){
   const stats=actor(current,p[1]),interrupt=type==='SPELL_INTERRUPT';
   if(interrupt)stats.interrupts++;else stats.dispels++;
   stats.events.push({kind:interrupt?'interrupt':'dispel',at:elapsed,spellID:Number(p[9])||undefined,name:p[10],target:p[6],effect:p[13]});
  }
  if(type==='SPELL_HEAL'||type==='SPELL_PERIODIC_HEAL'){
   const index=12+(advanced?19:0),amount=Number(p[index]),overheal=Number(p[index+2]);
   if((Number(p[7])&0x10)&&Number.isFinite(amount)&&amount>=0&&Number.isFinite(overheal))
    addHealing(actor(current,p[1]),Number(p[9]),p[10],Math.max(0,amount-Math.max(0,overheal)));
  }
 }
 function finish(){
  closeZone();const output=[],trashGroups=new Map(),runs=new Map();
  for(const s of fights){
   const visit=visits.get(s.zoneSerial);
   if(visit.completedAt)visit.bossEnd=visit.completedAt;
   else if(visit.exitedAt&&s.kind==='boss'&&s.kill&&!visit.finalEncounterID)visit.bossEnd=s.end;
  }
  for(const s of fights){
   for(const [guid,stats]of s.actors){
    const duration=(s.end-s.start)/1000,key=s.zoneSerial+':'+guid,trashGroup=trashGroups.get(key);
    const visit=visits.get(s.zoneSerial);
    if(visit.bossEnd&&s.end<=visit.bossEnd){
     if(!runs.has(key))runs.set(key,{id:'run-' + s.zoneSerial,guid,character:identities.get(guid),dungeonKey:s.dungeonKey,kind:'run',
      ...(s.dungeonKey==='hyjal-summit'?{name:'Hyjal Summit',raid:{name:'Hyjal Summit',difficulty:visit.difficulty,attempts:visit.attempts}}:{name:'Overall dungeon'}),
      zoneName:visit.zoneName,difficulty:visit.difficulty,started:s.start,exitedAt:visit.exitedAt,completedAt:visit.completedAt,
      startedLocal:new Date(s.start).toISOString().slice(0,19),endedLocal:new Date(visit.bossEnd).toISOString().slice(0,19),
      duration:(visit.bossEnd-s.start)/1000,kill:true,deaths:0,healing:0,damage:new Map(),casts:new Map(),segments:[]});
     const run=runs.get(key);run.deaths+=stats.deaths;run.healing+=stats.healing;
     run.segments.push({kind:s.kind,name:s.name,started:s.start,duration,kill:s.kill,damage:[...stats.damage.values()].map(item=>({...item})),
      healing:stats.healing,healingBySpell:[...stats.healingBySpell.values()],damageTaken:stats.damageTaken,damageTakenBySpell:[...stats.damageTakenBySpell.values()],
      deaths:stats.deaths,dispels:stats.dispels,interrupts:stats.interrupts,events:stats.events});
     for(const item of stats.damage.values()){const old=run.damage.get(item.spellID);if(old)old.amount+=item.amount;else run.damage.set(item.spellID,{...item});}
     for(const item of stats.casts.values()){const old=run.casts.get(item.spellID);if(old)old.count+=item.count;else run.casts.set(item.spellID,{spellID:item.spellID,name:item.name,count:item.count});}
    }
    if(s.kind==='trash'&&trashGroup){
     trashGroup.duration+=duration;trashGroup.deaths+=stats.deaths;trashGroup.healing+=stats.healing;
     for(const item of stats.damage.values()){const old=trashGroup.damage.find(v=>v.spellID===item.spellID);if(old)old.amount+=item.amount;else trashGroup.damage.push({...item});}
     for(const item of stats.casts.values()){const old=trashGroup.casts.find(v=>v.spellID===item.spellID);if(old)old.count+=item.count;else trashGroup.casts.push({...item});}
    }else{
     const fight={id:String(++serial),guid,character:identities.get(guid),dungeonKey:s.dungeonKey,kind:s.kind,name:s.name,difficulty:s.difficulty,started:s.start,duration,kill:s.kill,deaths:stats.deaths,healing:stats.healing,damage:[...stats.damage.values()],casts:[...stats.casts.values()]};output.push(fight);if(s.kind==='trash')trashGroups.set(key,fight);
    }
   }
  }
  return {schema:1,source:'Local combat log',malformedDamageEvents:malformed,fights:output.slice(-200),
   runs:[...runs.values()].slice(-50).map(run=>({...run,damage:[...run.damage.values()],casts:[...run.casts.values()]}))};
 }
 return {consume,finish,record};
}
async function parseLog(file,{end}={}){const parser=logParser();for await(const line of readline.createInterface({input:fs.createReadStream(file,{encoding:'utf8',end}),crlfDelay:Infinity}))parser.consume(line);return parser.finish();}
module.exports={csv,timestamp,logParser,parseLog,hyjalSummit};
