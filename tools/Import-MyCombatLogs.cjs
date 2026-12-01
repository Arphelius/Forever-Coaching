const fs=require('fs'),path=require('path'),crypto=require('crypto');
const {parseLog}=require('./local-combat-log.cjs');
const {addonDirectory}=require('./coaching-delivery.cjs');
const {toLua}=require('./lua-data.cjs');
function serializePersonalLog(data){
 const runs=(data.runs||[]).map(({segments,...summary})=>summary);
 const lines=['-- PRIVATE player combat data. Excluded from releases.',
  'ForeverCoaching=ForeverCoaching or {}',
  'local data='+toLua({...data,runs}),
  'ForeverCoaching.PersonalCombatLog=data'];
 for(const [index,run] of (data.runs||[]).entries()){
  if(!run.segments)continue;
  lines.push('data.runs['+(index+1)+'].segments={}');
  for(const segment of run.segments){
   const {events,...summary}=segment;
   lines.push('do local segments=data.runs['+(index+1)+'].segments',
    'local segment=(function() return '+toLua(summary)+' end)()',
    'segment.events={}', 'segments[#segments+1]=segment');
   for(let start=0;start<events.length;start+=200){
    lines.push('for _,event in ipairs((function() return '+toLua(events.slice(start,start+200))+' end)()) do segment.events[#segment.events+1]=event end');
   }
   lines.push('end');
  }
 }
 return lines.join('\n')+'\n';
}
function writePersonalLog(data,destination){
 if(!data.fights?.length&&!data.runs?.length)throw Error('No identifiable player fights in supported dungeons were found. Existing imports were preserved.');
 if(data.malformedDamageEvents)throw Error('Some damage events could not be decoded safely. Existing imports were preserved.');
 if(fs.existsSync(destination)&&fs.lstatSync(destination).isSymbolicLink())throw Error('Personal log file must not be redirected.');
 const temp=destination+'.'+crypto.randomBytes(8).toString('hex')+'.tmp';
 try{fs.writeFileSync(temp,serializePersonalLog(data),{flag:'wx'});fs.renameSync(temp,destination);}finally{if(fs.existsSync(temp))fs.unlinkSync(temp);}
}
function personalLogDestination(gameRoot){
 const addon=addonDirectory(gameRoot),manifest=fs.readFileSync(path.join(addon,'ForeverCoaching.toc'),'utf8');
 if(!manifest.includes('Data\\PersonalCombatLog.lua'))throw Error('Install the My Logs addon update first.');
 return path.join(addon,'Data','PersonalCombatLog.lua');
}
function newestLog(gameRoot){
 const dir=path.join(gameRoot,'Logs');
 if(!fs.existsSync(dir))return;
 return fs.readdirSync(dir,{withFileTypes:true}).filter(entry=>entry.isFile()&&/^WoWCombatLog.*\.txt$/i.test(entry.name))
  .map(entry=>path.join(dir,entry.name)).sort((a,b)=>fs.statSync(b).mtimeMs-fs.statSync(a).mtimeMs)[0];
}
async function importLog(gameRoot,file){
 const destination=personalLogDestination(gameRoot);
 file=file||newestLog(gameRoot);
 if(!file)throw Error('No combat log was found. Enable combat logging and record a dungeon first.');
 const data=await parseLog(file);data.sourceFile=path.basename(file);data.importedAt=Date.now();
 writePersonalLog(data,destination);
 return data;
}
if(require.main===module){let gameRoot,file;try{const args=process.argv.slice(2);for(let i=0;i<args.length;i+=2){if(args[i]==='--game-root')gameRoot=args[i+1];else if(args[i]==='--file')file=args[i+1];else throw Error('Use --game-root GAME_FOLDER and optional --file COMBAT_LOG.');}importLog(gameRoot,file).then(data=>console.log(`Imported ${data.fights.length} personal encounter/trash summaries from ${data.sourceFile}. Use /reload, then My Logs. Spec is selected in-game; raw logs do not verify the selected spec. No Warcraft Logs credentials are required.`)).catch(error=>{console.error(error.message);process.exitCode=1;});}catch(error){console.error(error.message);process.exitCode=1;}}
module.exports={importLog,writePersonalLog,newestLog,personalLogDestination};
