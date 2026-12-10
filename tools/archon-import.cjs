const http=require('node:http'),fs=require('node:fs'),path=require('node:path');
const {createClient,reportCode,specFor,profile}=require('./warcraftlogs-client.cjs');
const {resolveDungeon}=require('./forever-dungeons.cjs');
const {isDungeonRun,combatCasts}=require('./combat-rotations.cjs');
const assets=path.join(__dirname,'archon-import');
function playerSpec(report,fight,actor){
 const spec=specFor(report,fight,actor);
 if(typeof spec==='string'&&spec.trim()&&!/^(unknown|none)$/i.test(spec.trim()))return spec;
}
function dungeonFights(report){
 return report.fights.flatMap(fight=>{
  const dungeon=resolveDungeon(fight.gameZone?.name,fight.name,fight.dungeonPulls);
  return dungeon&&fight.kill&&!fight.inProgress&&fight.difficulty===10&&fight.endTime>fight.startTime&&isDungeonRun(fight)?[{fight,dungeon}]:[];
 });
}
async function supportedFights(client,report){
 const dungeon=dungeonFights(report);
 const candidates=report.fights.filter(fight=>fight.encounterID>0&&fight.difficulty!==10&&fight.kill===true&&!fight.inProgress);
 if(!client.zones||!candidates.length)return dungeon;
 const zones=(await client.zones()).filter(zone=>zone.id!==3000
  &&([3001,3002,3003].includes(zone.id)||zone.difficulties?.some(d=>[3,4,5].includes(d.id))));
 return dungeon.concat(candidates.flatMap(fight=>{
  const zone=zones.find(zone=>zone.encounters?.some(boss=>boss.id===fight.encounterID));
  const boss=zone?.encounters.find(boss=>boss.id===fight.encounterID);
  return boss&&fight.kill===true&&!fight.inProgress&&fight.endTime>fight.startTime&&Number.isSafeInteger(fight.difficulty)
   &&Number.isSafeInteger(report.masterData.gameVersion)?[{fight,dungeon:{key:'raid-'+zone.id,name:boss.name},zone,boss}]:[];
 }));
}
async function inspect(client,code){
 const report=await client.report(code);
 return (await supportedFights(client,report)).map(({fight,dungeon,zone})=>({id:fight.id,name:zone?zone.name+' / '+dungeon.name:dungeon.name,players:report.masterData.actors.filter(actor=>actor.type==='Player'&&playerSpec(report,fight,actor)).map(({id,name,server})=>({id,name,server}))})).filter(fight=>fight.players.length);
}
async function prepare(client,code,fightID,actorID){
 const report=await client.report(code);
 const entry=(await supportedFights(client,report)).find(({fight})=>fight.id===fightID);
 const actor=report.masterData.actors.find(a=>a.id===actorID&&a.type==='Player'&&entry?.fight.friendlyPlayers?.includes(a.id));
 if(!entry||!actor)throw Error('Choose a player from a completed dungeon run or raid encounter.');
 const {fight,dungeon}=entry,spec=playerSpec(report,fight,actor);
 if(!spec||!actor.subType)throw Error('The report does not identify this player’s spec.');
 const [damage,healing]=await Promise.all([client.observedPlayers(code,fight,'dps'),client.observedPlayers(code,fight,'hps')]);
 const damageRow=damage.find(r=>r.id===actorID),healingRow=healing.find(r=>r.id===actorID);
 const output=(healingRow?.role||damageRow?.role)==='healer'?healingRow:damageRow;
 if(!output||damageRow&&healingRow&&damageRow.role!==healingRow.role)throw Error('The report does not have a consistent role and output for this player.');
 const events=await client.events(code,fight,30);
 if(!events.complete)throw Error('The run is too large to import through this service.');
 const target=profile(report,fight,actor,events),counts=new Map();
 for(const cast of combatCasts(target,fight.startTime,fight.endTime)){
  const name=target.abilities.get(cast.abilityGameID);
  if(typeof name==='string'&&name.length<=100)counts.set(name,(counts.get(name)||0)+1);
 }
 const fields=['FCRUN1',code,fightID,actorID,actor.name,actor.server||'',actor.subType.toUpperCase(),spec,dungeon.key,
  Math.round(report.startTime+fight.startTime),Math.round(fight.endTime-fight.startTime),output.role,output.total,target.deaths.length];
 if(entry.zone){
  fields[0]='FCRUN2';
  fields.push(entry.zone.id,entry.boss.id,fight.difficulty,fight.hardModeLevel??0,fight.friendlyPlayers.length,
   report.masterData.gameVersion,entry.boss.name);
 }
 const token=[...fields.map(v=>encodeURIComponent(String(v))),...[...counts].sort((a,b)=>b[1]-a[1]).slice(0,150).map(([name,count])=>count+':'+encodeURIComponent(name))].join('|');
 if(token.length>16000)throw Error('The review exceeds the in-game import limit.');
 return token;
}
function createArchonImport({clientFactory=()=>createClient({requestBudget:36}),maxConcurrent=2}={}){
 let active=0;
 const staticFiles={'/':['index.html','text/html'],'/import.js':['import.js','text/javascript'],'/import.css':['import.css','text/css']};
 const server=http.createServer(async(req,res)=>{
  res.setHeader('Cache-Control','no-store');
  res.setHeader('Content-Security-Policy',"default-src 'self'; base-uri 'none'; frame-ancestors 'none'; form-action 'self'");
  res.setHeader('X-Content-Type-Options','nosniff');
  res.setHeader('Referrer-Policy','no-referrer');
  const send=(status,data)=>{
   res.writeHead(status,{'Content-Type':'application/json; charset=utf-8'});res.end(JSON.stringify(data));
  };
  const asset=req.method==='GET'&&Object.hasOwn(staticFiles,req.url)&&staticFiles[req.url];
  if(asset){res.writeHead(200,{'Content-Type':asset[1]+'; charset=utf-8'});res.end(fs.readFileSync(path.join(assets,asset[0])));return;}
  if(req.method!=='POST'||!['/inspect','/prepare'].includes(req.url)){send(404,{error:'Page not found.'});return;}
  if(!/^application\/json(?:;|$)/i.test(req.headers['content-type']||'')){send(415,{error:'Expected a JSON request.'});return;}
  if(active>=maxConcurrent){send(503,{error:'The importer is busy. Try again in a moment.'});return;}
  active++;
  try{
   let bytes=0;const chunks=[];
   for await(const chunk of req){
    bytes+=chunk.length;
    if(bytes>4096){send(413,{error:'Request too large.'});return;}
    chunks.push(chunk);
   }
   const body=JSON.parse(Buffer.concat(chunks).toString('utf8'));
   const code=reportCode(body.report),client=clientFactory();
   if(req.url==='/inspect'){send(200,{fights:await inspect(client,code)});return;}
   if(![body.fight,body.player].every(n=>Number.isSafeInteger(n)&&n>0))throw Error('Choose a dungeon and character.');
   send(200,{code:await prepare(client,code,body.fight,body.player)});
  }catch(error){
   const status=error.code==='WCL_RATE_LIMIT'?503:error.code==='WCL_REPORT_PERMISSION'?403:400;
   send(status,{error:error instanceof SyntaxError?'The request could not be read.':error.message});
  }finally{active--;}
 });
 server.requestTimeout=15000;server.headersTimeout=10000;
 return server;
}
if(require.main===module){
 const port=Number(process.env.PORT||4320),host=process.env.HOST||'127.0.0.1';
 createArchonImport().listen(port,host,()=>console.log('Forever Coaching report importer listening on '+host+':'+port));
}
module.exports={createArchonImport,prepare};
