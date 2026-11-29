const assert=require('node:assert/strict'),fs=require('node:fs');
const {createArchonImport}=require('../tools/archon-import.cjs');
const f=require('../tools/preview-runtime/node_modules/fengari');
const fight={id:1,name:'Blackfathom Deeps',gameZone:{name:'Blackfathom Deeps'},difficulty:10,kill:true,startTime:1000,endTime:61000,friendlyPlayers:[1],friendlySpecs:['Fire']};
const report={code:'PublicReport0001',startTime:1793900000000,masterData:{
 actors:[{id:1,type:'Player',name:'Fixture',subType:'Mage'}],abilities:[{gameID:133,name:'Fireball'}]},
 fights:[fight,{...fight,id:2,kill:false}]};
const client={
 async report(){return report;},
 async observedPlayers(_,fight,metric){return metric==='dps'?[{id:1,role:'dps',total:9000}]:[];},
 async events(){return {complete:true,events:[
  {timestamp:2000,type:'cast',sourceID:1,abilityGameID:133},
  {timestamp:2100,type:'damage',sourceID:1,abilityGameID:133,amount:120},
  {timestamp:2200,type:'cast',sourceID:2,abilityGameID:133}
 ]};}
};
async function main(){
 const server=createArchonImport({clientFactory:()=>client});
 await new Promise(resolve=>server.listen(0,'127.0.0.1',resolve));
 let code;
 try{
  const base='http://127.0.0.1:'+server.address().port;
  assert.match(await (await fetch(base)).text(),/Generate review code/);
  const link='https://forever.warcraftlogs.com/reports/'+report.code;
  const post=(route,body)=>fetch(base+route,{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify(body)});
  const inspected=await (await post('/inspect',{report:link})).json();
  assert.deepEqual(inspected.fights.map(x=>[x.id,x.players.map(p=>p.id)]),[[1,[1]]]);
  assert.equal((await post('/prepare',{report:link,fight:2,player:1})).status,400);
  assert.equal((await post('/inspect',{report:'https://example.com/reports/'+report.code})).status,400);
  const generated=await post('/prepare',{report:link,fight:1,player:1});
  assert.equal(generated.status,200);
  ({code}=await generated.json());
  assert.match(code,/\|1:Fireball$/);
 }finally{await new Promise(resolve=>server.close(resolve));}
 const L=f.lauxlib.luaL_newstate();f.lualib.luaL_openlibs(L);
 const run=lua=>{if(f.lauxlib.luaL_dostring(L,f.to_luastring(lua)))throw Error(f.to_jsstring(f.lua.lua_tostring(L,-1)));};
 run(fs.readFileSync('tests/CombatReviewHarness.lua','utf8'));
 run('ForeverCoaching={};unpack=unpack or table.unpack');
 for(const file of ['Data/SupportedDungeons.lua','Core/MyLogs.lua','UI/GuideSelectors.lua','UI/ClassicTheme.lua','UI/MyLogs.lua'])run(fs.readFileSync('addons/ForeverCoaching/'+file,'utf8'));
 run(`
 UnitClass=function()return 'Mage','MAGE'end
 local fc=ForeverCoaching
 local ref={key='PublicReport0002:3:4',specKey='MAGE:fire',spec='Fire',class='MAGE',dungeonKey='blackfathom-deeps',difficulty=10,role='dps',complete=true,kill=true,rankingScope='dungeon',performance=250,duration=60,rotations={}}
 fc.WarcraftLogs={PublicExamples=function()return {ref}end,PublicRuns=function()return {ref}end,GetLiveSpecKey=function()return 'MAGE:fire'end,GetLogging=function()return false end}
 local view=fc:BuildMyLogsPage(UIParent)
 local code=${JSON.stringify(code)}
 view.codeInput:SetText(code)
 view.submitImport:GetScript('OnClick')()
 assert(view.model.ready and view.model.yourOutput:find('150 DPS',1,true))
 assert(view.model.reference==ref and view.model.referenceOutput:find('250 DPS',1,true))
 assert(not fc.MyLogs:ImportReport('https://forever.warcraftlogs.com/reports/PublicReport0001'))
 assert(not fc.MyLogs:ImportReport(code..'|2:%00'))
 UnitName=function()return 'AnotherPlayer'end
 assert(not fc.MyLogs:ImportReport(code))
 UnitGUID=function()return 'different-guid'end
 assert(not fc.MyLogs:GetModel().ready)
 `);
 f.lua.lua_close(L);
 console.log('PASS: report lookup, completed run and actor validation, encoded casts, in-game paste, instant comparison and character isolation.');
}
main().catch(error=>{console.error(error);process.exitCode=1;});
