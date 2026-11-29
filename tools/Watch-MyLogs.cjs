const fs=require('node:fs'),path=require('node:path'),readline=require('node:readline');
const {setTimeout:delay}=require('node:timers/promises');
const {parseLog,timestamp}=require('./local-combat-log.cjs');
const {newestLog,personalLogDestination,writePersonalLog}=require('./Import-MyCombatLogs.cjs');
function lastCompleteByte(file,size){
 const tail=Buffer.alloc(Math.min(size,65536)),start=size-tail.length;
 const fd=fs.openSync(file,'r');
 try{
  const bytes=fs.readSync(fd,tail,0,tail.length,start);
  const newline=tail.subarray(0,bytes).lastIndexOf(10);
  return newline<0?null:start+newline;
 }finally{fs.closeSync(fd);}
}
function createWatcher(gameRoot,{publish=writePersonalLog,onReady=()=>{}}={}){
 const destination=personalLogDestination(gameRoot);
 let inspected,source,identity,offset=0;
 return async function poll(){
  const file=newestLog(gameRoot);
  if(!file)return false;
  const snapshot=fs.statSync(file),fingerprint=[snapshot.dev,snapshot.ino,snapshot.birthtimeMs].join(':');
  if(inspected&&inspected.file===file&&inspected.size===snapshot.size&&inspected.mtimeMs===snapshot.mtimeMs&&identity===fingerprint)return false;
  if(source!==file||identity!==fingerprint||snapshot.size<offset)offset=0;
  source=file;identity=fingerprint;
  const end=lastCompleteByte(file,snapshot.size);
  if(end===null||end<offset)return false;
  const exits=new Set();
  const priorImport=fs.statSync(destination,{throwIfNoEntry:false});
  const scanExisting=inspected||!priorImport||snapshot.mtimeMs>priorImport.mtimeMs;
  if(scanExisting){
   const input=fs.createReadStream(file,{start:offset,end,encoding:'utf8'});
   for await(const line of readline.createInterface({input,crlfDelay:Infinity})){
    const boundary=line.indexOf('  ZONE_CHANGE,');
    if(boundary>=0)exits.add(timestamp(line.slice(0,boundary)));
   }
  }
  let delivered=false;
  if(exits.size){
   const catalog=await parseLog(file,{end});
   if(catalog.runs.some(run=>exits.has(run.exitedAt))){
    publish({...catalog,fights:[],sourceFile:path.basename(file),importedAt:Date.now()},destination);
    onReady();delivered=true;
   }
  }
  offset=end+1;
  inspected={file,size:snapshot.size,mtimeMs:snapshot.mtimeMs};
  return delivered;
 };
}
async function main(){
 const [option,root]=process.argv.slice(2);
 if(option!=='--game-root'||!root||process.argv.length!==4)throw Error('Use --game-root GAME_FOLDER.');
 const poll=createWatcher(root,{onReady:()=>console.log('Dungeon review prepared. In WoW, choose Load latest review in My Logs.')});
 console.log('Watching the WoW combat log. Keep this window open while you play.');
 let lastError;
 for(;;){
  try{await poll();lastError=null;}
  catch(error){if(lastError!==error.message){console.error(error.message);lastError=error.message;}}
  await delay(5000);
 }
}
if(require.main===module)main().catch(error=>{console.error(error.message);process.exitCode=1;});
module.exports={createWatcher};
