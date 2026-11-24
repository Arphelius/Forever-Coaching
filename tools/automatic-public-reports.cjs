// Scheduled, resumable public discovery. No secrets enter the state or catalog.
const fs=require('fs'),path=require('path');
const {reportCode}=require('./warcraftlogs-client.cjs');
const {KNOWN_REPORTS,collectPublicReports,writePublicCatalog,writeCatalogText}=require('./Build-PublicReportCatalog.cjs');
const {dungeons}=require('./forever-dungeons.cjs');
const {scanReports}=require('./public-report-scan.cjs');
const {toLua}=require('./lua-data.cjs');
// Keep the existing Lua catalog loadable while replacing one dungeon at a time.
// The final catalog replaces the base and all interim updates in one write.
function writeDungeonUpdate(catalog,dungeonKey,destination){
 if(!fs.existsSync(destination))return;
 if(fs.lstatSync(destination).isSymbolicLink())throw Error('Catalog cannot be a symbolic link.');
 const original=fs.readFileSync(destination,'utf8');
 if(!original.includes('ForeverCoaching.PublicReportCatalog='))throw Error('Existing catalog format is unsupported.');
 const start='\n-- Dungeon update '+dungeonKey+'\n',end='\n-- End dungeon update '+dungeonKey+'\n';
 const offset=original.indexOf(start),endOffset=offset<0?-1:original.indexOf(end,offset+start.length);
 if(offset>=0&&endOffset<0)throw Error('Existing dungeon update is incomplete.');
 const key=toLua(dungeonKey);
 const update=start+'do\nlocal catalog=ForeverCoaching.PublicReportCatalog\nlocal update='+toLua({examples:catalog.examples,additionalExamples:catalog.additionalExamples,runs:catalog.runs})+'\nfor field,rows in pairs(update) do\n local merged={}\n for _,row in ipairs(catalog[field] or {}) do if row.dungeonKey~='+key+' then merged[#merged+1]=row end end\n for _,row in ipairs(rows) do merged[#merged+1]=row end\n catalog[field]=merged\nend\nif catalog.scan then catalog.scan.incomplete=true end\nend'+end;
 const next=offset<0?original+update:original.slice(0,offset)+update+original.slice(endOffset+end.length);
 if(next!==original)writeCatalogText(destination,next);
}
function save(file,state){
 fs.mkdirSync(path.dirname(file),{recursive:true});
 if(fs.existsSync(file)&&fs.lstatSync(file).isSymbolicLink())throw Error('Update state cannot be a symbolic link.');
 const tmp=file+'.'+require('crypto').randomBytes(8).toString('hex')+'.tmp';
 try{fs.writeFileSync(tmp,JSON.stringify(state),{flag:'wx'});fs.renameSync(tmp,file);}finally{if(fs.existsSync(tmp))fs.unlinkSync(tmp);}
}
async function refresh({client,stateFile,destinations,seeds=[],hours=4,now=Date.now,collect=collectPublicReports,write=writePublicCatalog,onProgress=()=>{},progressive=false}){
 if(!Number.isInteger(hours)||hours<1||hours>24)throw Error('Update interval must be 1–24 hours.');
 let state={schema:1,codes:[]};
 if(fs.existsSync(stateFile)){
  if(fs.lstatSync(stateFile).isSymbolicLink())throw Error('Update state cannot be a symbolic link.');
  state=JSON.parse(fs.readFileSync(stateFile,'utf8'));
  if(state.schema!==1||!Array.isArray(state.codes))throw Error('Invalid automatic update state; existing catalog preserved.');
 }
 if(state.nextCheckAt>now()){onProgress('Next check: '+new Date(state.nextCheckAt).toISOString());return {status:'waiting'};}
 state.codes=[...new Set([...state.codes,...KNOWN_REPORTS,...seeds].map(reportCode))];
 const checkpoint=()=>save(stateFile,state);
 try{
  // Freeze the end time for pagination and resume. New cycles use a fresh
  // end time (and thus fresh cache keys). Search all start dates: a report
  // uploaded today may describe a dungeon played weeks ago.
  state.window=state.window||{end:now(),page:1,seen:[]};checkpoint();
  while(!state.window.complete){
   const w=state.window;
   if(w.page>1000)throw Error('Discovery exceeded 1000 pages; existing catalog preserved.');
   onProgress('Discovering All Dungeons page '+w.page);
   const batch=await client.instanceReports(null,w.page,{zoneID:3000,startTime:0,endTime:w.end});
   const codes=batch.codes.map(reportCode),seen=new Set(w.seen);
   if(batch.hasMore&&(!codes.length||codes.every(c=>seen.has(c))))throw Error('Discovery repeated an empty/previous page; existing catalog preserved.');
   state.codes=[...new Set([...state.codes,...codes])];
   if(state.codes.length>5000)throw Error('Discovery exceeds 5000 reports; existing catalog preserved.');
   w.seen=[...new Set([...w.seen,...codes])];w.page++;w.complete=!batch.hasMore;checkpoint();
  }
  const options={client,reports:state.codes,discover:false,maxReports:5000,strictFetch:true,onProgress};
  if(progressive){
   options.scannedReports=await scanReports(client,state.codes,options);
   const {scan,notes}=options.scannedReports;
   if(scan.reports+scan.permissionDenied.length!==state.codes.length)throw Error('Report metadata scan did not finish. '+notes.slice(0,3).join(' '));
   if(scan.permissionDenied.length)onProgress(`Warcraft Logs denied access to ${scan.permissionDenied.length} reports; scoring ${scan.reports} accessible reports.`);
   const completed=new Set(state.window.completedDungeons||[]);
   for(const dungeon of dungeons){
    if(completed.has(dungeon.key))continue;
    onProgress('Scoring '+dungeon.name);
    const partial=await collect({...options,dungeonKey:dungeon.key});
    if(partial.examples.length){
     for(const file of destinations)writeDungeonUpdate(partial,dungeon.key,file);
     onProgress('Dungeon saved: '+dungeon.name+'. Reload WoW to load updated examples.');
    }
    completed.add(dungeon.key);state.window.completedDungeons=[...completed];checkpoint();
   }
  }
  const catalog=await collect(options);
  const inaccessible=progressive?options.scannedReports.scan.permissionDenied.length:0;
  if(!catalog.examples.length||catalog.coverage.some(r=>r.unavailable)||catalog.scan.reportsAttempted!==state.codes.length||catalog.scan.reports+inaccessible!==state.codes.length)
   throw Error('Collection did not finish successfully; existing catalog preserved.');
  // Validate every delivery destination before touching any catalog.
  for(const file of destinations){fs.mkdirSync(path.dirname(file),{recursive:true});if(fs.existsSync(file)&&fs.lstatSync(file).isSymbolicLink())throw Error('Catalog cannot be a symbolic link.');}
  for(const file of destinations)write(catalog,file);
  state.lastSuccess=now();state.nextCheckAt=state.lastSuccess+hours*3600000;delete state.window;delete state.lastError;checkpoint();
  onProgress('Catalog saved. Reload WoW to load updated examples.');
  return {status:'saved',reports:catalog.scan.reports};
 }catch(error){
  state.lastError=String(error.message).slice(0,500);
  // One request batch per task invocation; later invocations resume its cache.
  state.nextCheckAt=now()+(error.code==='WCL_RATE_LIMIT'?3600000:15*60000);checkpoint();throw error;
 }
}
module.exports={refresh,writeDungeonUpdate};
