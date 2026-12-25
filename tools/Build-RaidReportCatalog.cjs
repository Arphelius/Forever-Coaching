const fs=require('node:fs'),path=require('node:path');
const {createClient,profile,HOST}=require('./warcraftlogs-client.cjs');
const {raidEncounterRotation}=require('./combat-rotations.cjs');
const {scanReports}=require('./public-report-scan.cjs');
const {toLua}=require('./lua-data.cjs');
const {writeCatalogText,isolateCatalogRows}=require('./Build-PublicReportCatalog.cjs');

const launchZones=new Set([3001,3002,3003]);
const specKey=(className,spec)=>className+':'+spec.toLowerCase().replace(/[^a-z0-9]/g,'');
const budgetError=error=>['WCL_RATE_LIMIT','WCL_REQUEST_BUDGET'].includes(error.code);

async function collectRaids(client,{reports=[],zoneIDs=[],maxReports=30,maxPages=2,onProgress=()=>{}}={}){
 const requested=new Set([...launchZones,...zoneIDs]);
 const available=await client.zones(3000,[...requested]);
 const zones=available.filter(zone=>zone.id!==3000&&Array.isArray(zone.encounters)&&zone.encounters.length
  &&(requested.has(zone.id)||zone.difficulties?.some(difficulty=>[3,4,5].includes(difficulty.id))));
 if(!zones.length)throw Error('No verified Forever raid zones were returned.');
 const encounters=new Map(zones.flatMap(zone=>zone.encounters.map(boss=>[boss.id,{boss,zone}])));
 const batches=[];
 for(const zone of zones) batches.push(await scanReports(client,[],{zoneIDs:[zone.id],maxReports,maxPages,onProgress}));
 if(reports.length)batches.push(await scanReports(client,reports,{discover:false,maxReports,maxPages,onProgress}));
 const reportIndex=new Map(batches.flatMap(batch=>batch.reports).map(report=>[report.code,report]));
 const scan={reports:reportIndex.size,incomplete:batches.some(batch=>batch.scan.incomplete),
  discoveryPages:batches.reduce((sum,batch)=>sum+batch.scan.discoveryPages,0),publicApiOnly:true};
 const groups=new Map(),notes=batches.flatMap(batch=>batch.notes);
 const seen=new Set(),taken=new Map(),contexts=new Map();
 for(const report of reportIndex.values()){
  for(const fight of report.fights){
   const encounter=encounters.get(fight.encounterID);
   const id=report.code+':'+fight.id;
   if(!encounter||fight.difficulty===10||fight.kill!==true||fight.inProgress||!(fight.endTime>fight.startTime)||seen.has(id))continue;
   const {boss,zone}=encounter;
   seen.add(id);
   try{
    const damage=await client.observedPlayers(report.code,fight,'dps');
    const healing=await client.observedPlayers(report.code,fight,'hps');
    const duration=(fight.endTime-fight.startTime)/1000;
    for(const actor of report.masterData.actors){
     const index=fight.friendlyPlayers?.indexOf(actor.id)??-1;
     const spec=fight.friendlySpecs?.[index];
     if(index<0||actor.type!=='Player'||!actor.subType||typeof spec!=='string'||/^(unknown|none)?$/i.test(spec))continue;
     const d=damage.find(row=>row.id===actor.id),h=healing.find(row=>row.id===actor.id);
     if(d&&h&&d.role!==h.role)continue;
     const role=d?.role||h?.role;
     // DPS and HPS determine throughput examples. Tanks use longer successful
     // encounters as observation samples, independent of damage output.
     const output=role==='healer'?h:d;
     if(!output||!role||!Number.isSafeInteger(fight.difficulty)||!Number.isSafeInteger(report.masterData.gameVersion))continue;
     const className=actor.subType.toUpperCase(),specID=specKey(className,spec);
     const size=fight.friendlyPlayers.length;
     const mode=fight.hardModeLevel??0;
     const key=[zone.id,boss.id,specID,role,fight.difficulty,mode,size,report.masterData.gameVersion].join(':');
     if(!groups.has(key))groups.set(key,[]);
     groups.get(key).push({id,report,fight,zone,boss,actor,className,spec,specID,role,d,h,output,duration,size,mode});
    }
   }catch(error){if(budgetError(error))throw error;scan.incomplete=true;notes.push(id+': '+error.message);}
  }
 }
 const examples=[];
 for(const rows of groups.values()){
  if(rows[0].role!=='tank')rows.sort((a,b)=>b.output.total/b.duration-a.output.total/a.duration);
  else rows.sort((a,b)=>b.duration-a.duration);
  for(const row of rows){
   const {id,report,fight,zone,boss,actor,className,spec,specID,role,d,h,output,duration,size,mode}=row;
   try{
    if(!taken.has(id))taken.set(id,await client.events(report.code,fight));
    const stream=taken.get(id);
    if(!stream.complete){scan.incomplete=true;continue;}
    const player=profile(report,fight,actor,stream);
    const breakdown=raidEncounterRotation(player);
    // The raid view reads exact cast timestamps from reportEvents. The
    // compact dungeon sequences are redundant for a single boss.
    delete breakdown.steps;
    delete breakdown.opener;
    delete breakdown.repeated;
    if(!contexts.has(id)){
     try{contexts.set(id,await client.raidFightContext?.(report.code,fight));}
     catch(error){if(budgetError(error))throw error;contexts.set(id,undefined);notes.push(id+': raid phase or NPC context unavailable.');}
    }
    examples.push({code:report.code,fightID:fight.id,actorID:actor.id,
     zoneID:zone.id,encounterID:boss.id,encounter:boss.name,class:className,spec,specKey:specID,
     role,difficulty:fight.difficulty,hardMode:mode,size,gameVersion:report.masterData.gameVersion,
     duration,totalDamage:d?.total,totalHealing:h?.total,recordedDeaths:player.deaths.length,
     performance:output.total/duration,kill:true,complete:true,rankingScope:'raid',
     link:`${HOST}/reports/${report.code}#fight=${fight.id}&source=${actor.id}`,
     rotations:[breakdown],context:contexts.get(id)});
    break;
   }catch(error){if(budgetError(error))throw error;scan.incomplete=true;notes.push(id+': '+error.message);}
  }
 }
 return {schema:1,zones,examples,scan,notes:[...new Set(notes)]};
}

if(require.main===module){
 (async()=>{
  const flags=Object.fromEntries(process.argv.slice(2).reduce((pairs,value,index,args)=>{
   if(index%2===0)pairs.push([value,args[index+1]]);
   return pairs;
  },[]));
  const requestBudget=Number(flags['--request-budget']??100);
  if(!Number.isSafeInteger(requestBudget)||requestBudget<1||requestBudget>1000)throw Error('Choose a request budget between 1 and 1000.');
  const client=createClient({requestBudget,cacheDirectory:path.resolve(__dirname,'../.local/warcraftlogs/api-cache')});
  const catalog=await collectRaids(client,{reports:flags['--reports']?.split(',')??[],
   zoneIDs:flags['--raid-zones']?.split(',').map(Number)??[],maxReports:Number(flags['--max-reports']??30),
   maxPages:Number(flags['--max-pages']??2),onProgress:console.log});
  const destination=path.resolve(__dirname,'../addons/ForeverCoaching_Reports/Data/PublicRaidReports.lua');
  if(!catalog.examples.length&&fs.existsSync(destination)&&fs.readFileSync(destination,'utf8').includes('["fightID"]'))throw Error('No raid examples collected. Existing examples were preserved.');
  writeCatalogText(destination,isolateCatalogRows('ForeverCoaching.PublicRaidReports='+toLua(catalog)+'\n'));
  console.log(`Collected ${catalog.examples.length} raid examples from ${catalog.scan.reports} reports in ${catalog.zones.length} verified zones. Partial scan: ${catalog.scan.incomplete}.`);
 })().catch(error=>{console.error(error.message);process.exitCode=budgetError(error)?75:1;});
}
module.exports={collectRaids};
