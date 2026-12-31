// Offline, owner-scoped recovery. No addon installation or network access.
const fs=require('fs'),readline=require('readline');
const {csv,timestamp,logParser}=require('./local-combat-log.cjs');

async function recoverVisits(file,guid,instances){
 const parser=logParser(),visits=[];
 let visit,part,advanced,last;
 const open=new Map();
 function split(at){
  if(part){
   const stats=part.actors.get(guid);
   if(stats&&at>part.start){
    const rows=m=>Array.from(m.values());
    visit.segments.push({started:part.start,duration:(at-part.start)/1000,
     kind:open.size?'boss':'trash',attempts:Array.from(open.values(),a=>a.start),
     damage:rows(stats.damage),healing:stats.healing,healingBySpell:rows(stats.healingBySpell),
     damageTaken:stats.damageTaken,damageTakenBySpell:rows(stats.damageTakenBySpell),
     dispels:stats.dispels,interrupts:stats.interrupts,deaths:stats.deaths,events:stats.events});
   }
  }
  part={start:at,actors:new Map()};
 }
 function finish(at){
  if(!visit)return;
  split(at);
  visit.end=at;
  if(open.size)visit.incomplete=true;
  open.clear();part=null;visit=null;
 }
 for await(const line of readline.createInterface({input:fs.createReadStream(file),crlfDelay:Infinity})){
  const cut=line.indexOf('  ');
  if(cut<0)continue;
  const at=timestamp(line.slice(0,cut));
  if(!Number.isFinite(at))continue;
  last=at;
  const p=csv(line.slice(cut+2)),type=p[0],id=Number(p[1]);
  if(type==='COMBAT_LOG_VERSION'){
   finish(at);
   if(id!==22)throw Error('Unsupported combat log version');
   advanced=p[3]==='1';
  }else if(type==='ZONE_CHANGE'){
   const difficulty=Number(p[3]);
   if(visit&&visit.instanceID===id&&visit.difficulty===difficulty)continue;
   finish(at);
   if(instances.includes(id)&&difficulty>0){
    if(advanced===undefined)throw Error('Missing combat log version');
    visit={guid,instanceID:id,difficulty,started:at,segments:[],attempts:[]};
    visits.push(visit);split(at);
   }
  }else if(visit&&type==='ENCOUNTER_START'){
   if(Number(p[5])!==visit.instanceID||open.has(id))throw Error('Unverified encounter start');
   split(at);
   const attempt={id,name:p[2],start:at};
   visit.attempts.push(attempt);open.set(id,attempt);
  }else if(visit&&type==='ENCOUNTER_END'){
   const a=open.get(id);
   if(!a||a.name!==p[2]||!['0','1'].includes(p[5]))throw Error('Unverified encounter end');
   split(at);a.end=at;a.kill=p[5]==='1';open.delete(id);
  }else if(visit){
   parser.record(part,p,at,advanced);
  }
 }
 if(visit){visit.incomplete=true;finish(last)}
 if(parser.finish().malformedDamageEvents)throw Error('Malformed damage events');
 return visits.filter(v=>v.segments.length);
}
module.exports={recoverVisits};
