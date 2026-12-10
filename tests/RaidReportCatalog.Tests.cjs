const assert=require('node:assert/strict');
const {test}=require('node:test');
const {collectRaids}=require('../tools/Build-RaidReportCatalog.cjs');
const {prepare}=require('../tools/archon-import.cjs');
const {createClient}=require('../tools/warcraftlogs-client.cjs');

test('direct raid zone lookup recovers metadata when the Forever expansion list is empty',async()=>{
 const client=createClient({accessToken:'fixture-token',fetcher:async(_,options)=>{
  const {query,variables}=JSON.parse(options.body);
  const worldData=query.includes('expansion{id}')?{zone:{expansion:{id:99}}}
   :query.includes('zones(')?{zones:[]}
   :{zone:{id:variables.id,name:'Fixture raid',encounters:[{id:7,name:'Boss'}]}};
  return {ok:true,text:async()=>JSON.stringify({data:{worldData}})};
 }});
 assert.deepEqual((await client.zones(3000,[3001])).map(zone=>zone.id),[3001]);
});

test('raid collector scopes successful bosses and separates raid brackets and roles',async()=>{
 const code='RaidFixture00001';
 const fight={id:1,name:'Onyxia',encounterID:23,startTime:1000,endTime:11000,
  difficulty:3,hardModeLevel:0,kill:true,friendlyPlayers:[1,2,3],friendlySpecs:['Protection','Holy','Retribution']};
 const report={code,zone:{id:3001},startTime:1700000000000,fights:[fight,{...fight,id:2,kill:false},{...fight,id:3,difficulty:4}],
  masterData:{gameVersion:7,actors:[1,2,3].map(id=>({id,name:'Player'+id,type:'Player',subType:'Paladin'})),abilities:[{gameID:879,name:'Exorcism'}]}};
 let calls=0;
 const client={
  zones:async()=>[{id:3001,name:'Onyxia',encounters:[{id:23,name:'Onyxia'}],difficulties:[{id:3,name:'Normal'}]}],
  instanceReports:async()=>({codes:[code,code],hasMore:false}),
  report:async()=>report,
  observedPlayers:async(_,f,metric)=>{
   assert.notEqual(f.id,2);
   return [{id:1,role:'tank',total:100},{id:2,role:'healer',total:metric==='hps'?500:20},{id:3,role:'dps',total:900}];
  },
  events:async()=>{calls++;return {complete:true,events:[
   {timestamp:1900,type:'cast',sourceID:3,targetID:100,abilityGameID:879},
   {timestamp:2000,type:'damage',sourceID:100,targetID:1,abilityGameID:879,amount:50},
  ]};},
  raidFightContext:async()=>({phases:[{id:2,at:4}],enemyCount:1}),
 };
 const result=await collectRaids(client);
 assert.equal(result.scan.reports,1);
 assert.equal(result.examples.length,6);
 assert.equal(calls,2,'each successful fight event stream is shared by all roles');
 const tank=result.examples.find(row=>row.role==='tank'&&row.difficulty===3);
 assert.equal(tank.rotations[0].damageTaken,50);
 assert.equal(tank.context.phases[0].at,4);
 assert.equal(result.examples.find(row=>row.role==='healer').performance,50);
 assert.equal(result.examples.find(row=>row.role==='dps').rotations[0].reportEvents.find(e=>e.kind==='cast').spellID,879);
 const token=await prepare(client,code,1,3);
 assert.equal(token.split('|')[0],'FCRUN2');
 assert.deepEqual(token.split('|').slice(14,21),['3001','23','3','0','3','7','Onyxia']);
});
