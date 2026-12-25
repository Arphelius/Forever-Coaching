// Public run output selection. No target character, personal comparison, or global-rank claim.
const fs=require('fs'),path=require('path');
const {createClient,reportCode,profile,recordedCastTimeline,recordedScenario,HOST,PLAYER}=require('./warcraftlogs-client.cjs');
const {toLua}=require('./foreverlogs-review.cjs');
const {shortKeys}=require('./lua-data.cjs');
const {addonDirectory}=require('./coaching-delivery.cjs');
const {resolveDungeon}=require('./forever-dungeons.cjs');
const {encounterRotations,encounterDamageSummaries,isDungeonRun}=require('./combat-rotations.cjs');
const {scanReports}=require('./public-report-scan.cjs');
const {readReportPages}=require('./saved-report-pages.cjs');
const KNOWN_REPORTS=['bcVxQRyHF6qjXhLk','gFd1CVbHJqkKwfMN','ZT329XazM8GAphBf'];
function spellsFromActions(actions){
 const counts=new Map();for(const e of actions){if(!e.spellID)continue;const row=counts.get(e.spellID)||{spellID:e.spellID,name:e.name,count:0};row.count++;counts.set(e.spellID,row);}
 return [...counts.values()].sort((a,b)=>b.count-a.count||a.spellID-b.spellID).slice(0,20);
}
async function collectPublicReports({reports=KNOWN_REPORTS,client=createClient(),discover=true,maxReports=500,maxPages=100,strictFetch=false,onProgress=()=>{},dungeonKey,scannedReports}={}){
 const codes=[...new Set(reports.map(reportCode))];if(!codes.length||codes.length>5000)throw Error('Supply one to five thousand public report codes.');
 const found=scannedReports?{...scannedReports,scan:{...scannedReports.scan}}:await scanReports(client,codes,{discover,maxReports,maxPages,zoneIDs:[3000],onProgress});
 const examples=[],notes=[...found.notes],coverage=[],candidates=new Map(),streams=new Map();
 for(const report of found.reports){
  const code=report.code;
  if(!dungeonKey)onProgress(`Scoring dungeon runs in ${code}`);
  try{
   let recorded=0;
   for(const fight of report.fights.filter(f=>f.encounterID>=0&&!f.inProgress&&f.endTime>f.startTime&&f.kill&&isDungeonRun(f))){
    const dungeon=resolveDungeon(fight.gameZone?.name,fight.name,fight.dungeonPulls);
    if(dungeonKey&&dungeon?.key!==dungeonKey)continue;
    if(!dungeon){notes.push(`${code}, fight ${fight.id}: unsupported or ambiguous dungeon/wing; skipped. Raids are outside the current scope.`);continue;}
    const outputs=new Map(),damageTotals=new Map(),healingTotals=new Map();
    for(const metric of ['dps','hps']){try{for(const row of await client.observedPlayers(code,fight,metric)){
     if(metric==='dps')damageTotals.set(row.id,row.total);
     if(metric==='hps')healingTotals.set(row.id,row.total);
     if((row.role==='healer'&&metric==='hps')||(row.role!=='healer'&&metric==='dps'))outputs.set(row.id,{...row,metric});
    }}catch(error){if((strictFetch&&error.code!=='WCL_REPORT_PERMISSION')||['WCL_RATE_LIMIT','WCL_REQUEST_BUDGET'].includes(error.code))throw error;found.scan.incomplete=true;notes.push(`${code}, fight ${fight.id}, ${metric}: ${error.message}`);}}
    for(const actor of report.masterData.actors.filter(a=>a.type==='Player'&&fight.friendlyPlayers?.includes(a.id))){
     const index=fight.friendlyPlayers.indexOf(actor.id),spec=fight.friendlySpecs?.[index],output=outputs.get(actor.id);
     if(typeof spec!=='string'||['unknown','none',''].includes(spec.toLowerCase())||!actor.subType||!output){found.scan.incomplete=true;notes.push(`${code}, fight ${fight.id}: a player lacks spec, role or output metadata and cannot be ranked.`);continue;}
     const performance=output.total/((fight.endTime-fight.startTime)/1000);
     const key=[dungeon.key,actor.subType.toUpperCase(),spec.toLowerCase(),output.role,fight.difficulty,report.masterData.gameVersion].join(':');
     if(!candidates.has(key))candidates.set(key,[]);
     candidates.get(key).push({report,fight,actor,spec,output,dungeon,performance,totalDamage:damageTotals.get(actor.id),totalHealing:healingTotals.get(actor.id)});
     recorded++;
    }
   }
   if(!recorded)notes.push(`${code}: no rankable completed dungeon runs were found. Runs require a supported dungeon, completion status, spec, role and output metadata.`);
   coverage.push({code,rankedCandidates:recorded});
  }catch(error){if(strictFetch||['WCL_RATE_LIMIT','WCL_REQUEST_BUDGET'].includes(error.code))throw error;notes.push(`${code}: ${error.message}`);coverage.push({code,examples:0,unavailable:true});}
 }
 let candidateGroup=0;
 for(const rows of candidates.values()){
  candidateGroup++;
  rows.sort((a,b)=>b.performance-a.performance||(b.report.startTime+b.fight.startTime)-(a.report.startTime+a.fight.startTime));
  for(const candidate of rows){
   const {report,fight,actor,spec,output,dungeon,performance}=candidate,code=report.code;
   try{
    onProgress(`Preparing example ${candidateGroup}/${candidates.size}: ${dungeon.name} / ${actor.subType} ${spec} / ${output.role}. ${examples.length} examples complete. Reading ${code}, fight ${fight.id}.`);
    const key=code+':'+fight.id;if(!streams.has(key))streams.set(key,await client.events(code,fight));
    const stream=streams.get(key);if(!stream.complete){found.scan.incomplete=true;notes.push(`${code}, fight ${fight.id}: top candidate events were incomplete; trying the next scored run.`);continue;}
    const p=profile(report,fight,actor,stream),rotations=encounterRotations(p);
    candidate.playerLevel=p.level??output.level;
    if(!rotations.length){found.scan.incomplete=true;notes.push(`${code}, fight ${fight.id}: no usable encounter sequences for a scored candidate; trying the next run.`);continue;}
    const url=`${HOST}/reports/${code}#fight=${fight.id}&source=${actor.id}`;
    examples.push({code,fightID:fight.id,actorID:actor.id,player:PLAYER,class:actor.subType.toUpperCase(),spec,
     dungeonKey:dungeon.key,instanceId:fight.gameZone.id,instance:dungeon.name,encounterId:fight.encounterID,encounter:fight.name,difficulty:fight.difficulty,gameVersion:report.masterData.gameVersion,rankingScope:'dungeon',
     started:report.startTime+fight.startTime,duration:p.duration,role:output.role,metric:output.metric,performance,playerLevel:candidate.playerLevel,gearLevel:output.gearLevel,totalDamage:candidate.totalDamage,totalHealing:candidate.totalHealing,recordedDeaths:p.deaths.length,complete:true,kill:true,
     scenario:recordedScenario(p,url),castTimeline:recordedCastTimeline(p),rotations,spells:[...p.counts.values()].filter(r=>r.id>0).sort((a,b)=>b.count-a.count||a.id-b.id).slice(0,20).map(r=>({spellID:r.id,name:r.name,count:r.count})),spellCountsComplete:true});
    break;
   }catch(error){if((strictFetch&&error.code!=='WCL_REPORT_PERMISSION')||['WCL_RATE_LIMIT','WCL_REQUEST_BUDGET'].includes(error.code))throw error;found.scan.incomplete=true;notes.push(`${code}, fight ${fight.id}: candidate event retrieval failed: ${error.message}`);}
  }
 }
 const runs=[],winnerKeys=new Set(examples.map(e=>`${e.code}:${e.fightID}:${e.actorID}`)),extraExamples=[];
 const scoredCount=[...candidates.values()].reduce((n,rows)=>n+rows.length,0);
 for(const rows of candidates.values())for(const candidate of rows){
  const {report,fight,actor,spec,output,dungeon,performance,totalDamage,totalHealing}=candidate,code=report.code,key=`${code}:${fight.id}:${actor.id}`;
  const stream=streams.get(code+':'+fight.id);
  const playerLevel=candidate.playerLevel??stream?.events.find(event=>event.type==='combatantinfo'&&event.sourceID===actor.id)?.level??output.level;
  const common={code,fightID:fight.id,actorID:actor.id,class:actor.subType.toUpperCase(),spec,dungeonKey:dungeon.key,instance:dungeon.name,difficulty:fight.difficulty,gameVersion:report.masterData.gameVersion,started:report.startTime+fight.startTime,duration:(fight.endTime-fight.startTime)/1000,role:output.role,metric:output.metric,performance,playerLevel,gearLevel:output.gearLevel,totalDamage,totalHealing,complete:true,kill:true,rankingScope:'dungeon'};
  runs.push({...common,encounters:[...new Map((fight.dungeonPulls||[]).map(s=>{const section={kind:s.encounterID===0?'trash':'boss',name:s.encounterID===0?'Trash mobs':s.name};return [section.kind+':'+section.name,section];})).values()]});
  if(runs.length%250===0)onProgress(`Exporting scored logs ${runs.length}/${scoredCount}; ${extraExamples.length} additional cached breakdowns prepared.`);
  if(!winnerKeys.has(key)&&stream?.complete){
   const p=profile(report,fight,actor,stream),rotations=encounterDamageSummaries(p);
   if(rotations.length){const scenario=recordedScenario(p,`${HOST}/reports/${code}#fight=${fight.id}&source=${actor.id}`);scenario.casts=[];scenario.items=[];scenario.buffs=[];
    extraExamples.push({...common,player:PLAYER,instanceId:fight.gameZone.id,encounterId:fight.encounterID,encounter:fight.name,recordedDeaths:p.deaths.length,scenario,castTimeline:recordedCastTimeline(p),rotations,spells:[],spellCountsComplete:false});}
  }
 }
 found.scan.rankedCandidates=coverage.reduce((n,r)=>n+(r.rankedCandidates||0),0);
 found.scan.winnerRuns=examples.length;
 found.scan.cachedBreakdowns=examples.length+extraExamples.length;
 return {schema:1,source:'Warcraft Logs',examples,additionalExamples:extraExamples,runs,coverage,scan:found.scan,notes:[...new Set(notes)]};
}
// Seed only genuinely recorded actions already retrieved from a public report.
// These are excerpts: never extrapolate their spell counts to a full run.
function fromSavedComparisons(results){
 const examples=[];
 for(const r of results){const payload=r.analysis?.comparison,context=payload?.context,scenario=payload?.scenario;
  if(!r.analysis?.mentoring?.ready||!scenario)continue;
  const peer=context.referencePlayers?.find(p=>p.url===scenario.sourceURL);if(!peer)continue;
  const match=peer.url.match(/\/reports\/([A-Za-z0-9]{16})#fight=(\d+)&source=(\d+)$/);if(!match||!KNOWN_REPORTS.includes(match[1]))continue;
  examples.push({code:match[1],fightID:Number(match[2]),actorID:Number(match[3]),player:PLAYER,class:peer.class,spec:peer.spec,
   instanceId:peer.instanceId,instance:context.instance,encounterId:peer.encounterId,encounter:context.encounter,difficulty:peer.difficulty,
   duration:scenario.duration,role:peer.role||'unknown',metric:peer.metric,performance:peer.performance,recordedDeaths:peer.recordedDeaths||0,
   complete:true,kill:true,scenario,spells:spellsFromActions(scenario.casts),spellCountsComplete:scenario.castCount===scenario.casts.length});
 }
 return {schema:1,source:'Warcraft Logs',examples,coverage:[],notes:['Cached public-report excerpts only. Refresh the known reports to include every recorded dungeon and spec.']};
}
function writePublicCatalog(catalog,destination){
 if(!catalog.examples.length)throw Error(['No public examples collected; existing catalog was preserved.',
  catalog.scan?`Examined ${catalog.scan.reports} reports; scored ${catalog.scan.rankedCandidates||0} candidates.`:'',
  ...(catalog.notes||[])].filter(Boolean).join('\n'));
 writeCatalogText(destination,'-- Public Warcraft Logs examples. No credentials or personal comparisons.\nForeverCoaching=ForeverCoaching or {}\nForeverCoaching.PublicReportCatalog='+toLua(catalog)+'\n');
}
// Lua 5.1 limits the number of constants in each compiled function. Keep each
// report row in its own function while preserving the catalog's ordinary tables.
function isolateCatalogRows(text){
 const rows=/\{(?:\["code"\]|code)="[A-Za-z0-9]{16}",(?:\["fightID"\]|fightID)=\d+,/g;
 const tokens=/[{}"]|\\./g;
 const prefix='(function() return ';
 const chunks=[];
 let start=0,match;
 while((match=rows.exec(text))){
  if(text.slice(match.index-prefix.length,match.index)===prefix)continue;
  let depth=1,quoted=false,token;
  tokens.lastIndex=rows.lastIndex;
  while((token=tokens.exec(text))){
   if(token[0]==='"')quoted=!quoted;
   if(quoted)continue;
   if(token[0]==='{')depth++;
   if(token[0]==='}'&&--depth===0)break;
  }
  if(!token)throw Error('Unclosed public report row; existing catalog was preserved.');
  chunks.push(text.slice(start,match.index),prefix,text.slice(match.index,tokens.lastIndex),' end)()');
  start=rows.lastIndex=tokens.lastIndex;
 }
 return chunks.length?chunks.join('')+text.slice(start):text;
}
// The installed copy lives in the load-on-demand reports addon beside the main one.
function installedReportsFile(addon,name){
 const reports=path.join(path.dirname(addon),'ForeverCoaching_Reports'),data=path.join(reports,'Data');
 const plain=part=>fs.existsSync(part)&&!fs.lstatSync(part).isSymbolicLink();
 const manifest=path.join(reports,'ForeverCoaching_Reports.toc');
 if(![reports,data,manifest].every(plain)||!fs.readFileSync(manifest,'utf8').includes('Data\\'+name))throw Error('Install the Forever Coaching Reports addon first.');
 return path.join(data,name);
}
function writeCatalogText(destination,text){
 if(path.basename(destination)==='PublicReportCatalog.lua'||text.includes('ForeverCoaching.PublicReportCatalog='))text=shortKeys(isolateCatalogRows(text));
 fs.mkdirSync(path.dirname(destination),{recursive:true});
 if(fs.existsSync(destination)&&fs.lstatSync(destination).isSymbolicLink())throw Error('The public catalog must not be redirected.');
 const tmp=destination+'.'+require('crypto').randomBytes(8).toString('hex')+'.tmp';
 try{fs.writeFileSync(tmp,text,{flag:'wx'});fs.renameSync(tmp,destination);}finally{if(fs.existsSync(tmp))fs.unlinkSync(tmp);}
}
if(require.main===module){
 const args=process.argv.slice(2);let reports=KNOWN_REPORTS,gameRoot,reportPages,requestBudget=100;const limits={};
 try{
  for(let i=0;i<args.length;i+=2){if(args[i]==='--reports'&&args[i+1])reports=args[i+1].split(',');else if(args[i]==='--request-budget'&&args[i+1])requestBudget=Number(args[i+1]);else if(args[i]==='--report-pages'&&args[i+1])reportPages=args[i+1];else if(args[i]==='--game-root'&&args[i+1])gameRoot=args[i+1];else if(['--max-pages','--max-reports'].includes(args[i])&&args[i+1])limits[args[i]==='--max-pages'?'maxPages':'maxReports']=Number(args[i+1]);else throw Error('Use --reports CODE,CODE, --report-pages HTML_FILE_OR_FOLDER, optional --game-root PATH, --request-budget N, --max-pages N and --max-reports N.');}
  if(!Number.isSafeInteger(requestBudget)||requestBudget<1||requestBudget>1000)throw Error('Use --request-budget between 1 and 1000.');
  if(reportPages){const saved=readReportPages(reportPages);reports=[...new Set([...reports,...saved.codes])];console.log(`Loaded ${saved.codes.length} report links from ${saved.pages} saved pages. Only links present in those pages are included; additional website pages may exist.`);}
  const client=createClient({cacheDirectory:path.resolve(__dirname,'../.local/warcraftlogs/api-cache'),requestBudget,onRequest:stats=>console.log(`API request ${stats.network}/${requestBudget}; ${stats.cached} cached responses reused.`)});
  console.log('Resume cache enabled (7-day snapshots). Successful responses are saved after each request; credentials are never cached.');
  collectPublicReports({reports,...limits,client,onProgress:message=>console.log(message)}).then(catalog=>{
   const destination=path.resolve(__dirname,'../addons/ForeverCoaching_Reports/Data/PublicReportCatalog.lua');
   writePublicCatalog(catalog,destination);
   if(gameRoot)writePublicCatalog(catalog,installedReportsFile(addonDirectory(gameRoot),'PublicReportCatalog.lua'));
   console.log(`Published ${catalog.runs.length} scored player-runs, including ${catalog.examples.length} highest-output selections and ${catalog.scan.cachedBreakdowns} cached encounter breakdowns, after examining ${catalog.scan.reports} public reports. ${catalog.scan.incomplete?'Coverage is incomplete.':'Available discovery pages were exhausted.'} This is not a verified global ranking.`);
   for(const note of catalog.notes)console.log(note);
   console.log('Catalog saved. Reload WoW after updating; a first installation with a changed TOC requires restarting the game.');
  }).catch(e=>{console.error(e.message);console.log(`${client.requestStats.network} new API requests; ${client.requestStats.cached} cached responses reused.`);if(e.code==='WCL_RATE_LIMIT')console.log('Completed responses are cached. Wait for the API limit to reset, then run the same command again.');process.exitCode=e.code==='WCL_REQUEST_BUDGET'?75:1;});
 }catch(e){console.error(e.message);process.exitCode=1;}
}
module.exports={installedReportsFile,KNOWN_REPORTS,collectPublicReports,fromSavedComparisons,writePublicCatalog,writeCatalogText,isolateCatalogRows};
