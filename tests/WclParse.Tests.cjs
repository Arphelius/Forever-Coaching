'use strict';
const assert = require('node:assert/strict');
const lookup = require('../tools/wcl-parse.cjs');
const args = ['1234567890ABCDEF','1','Fixture','TestRealm'];
const env = {WCL_CLIENT_ID:'example',WCL_CLIENT_SECRET:'fixture-secret'};
const player = {name:'Fixture',id:5142,server:{name:'Test Realm'},rankPercent:94.2};
const fight = {id:1,kill:true,encounterID:444,difficulty:2,startTime:10000,endTime:20000};
const report = {startTime:70000,fights:[fight],masterData:{actors:[{name:'Fixture',id:12,server:'Test Realm'}]},
  rankings:{data:[{fightID:1,roles:{dps:{characters:[player]}}}]}};
async function request(url, options) {
  assert.equal(options.redirect,'error');
  if (url === 'https://www.warcraftlogs.com/oauth/token') return {ok:true,json:()=>({access_token:'token'})};
  assert.equal(url,'https://www.warcraftlogs.com/api/v2/client');
  assert.equal(options.headers.authorization,'Bearer token');
  assert.deepEqual(JSON.parse(options.body).variables,{code:args[0],ids:[1]});
  assert.doesNotMatch(options.body,/Fixture|fixture-secret/);
  return {ok:true,json:()=>({data:{reportData:{report}}})};
}
(async()=>{
  assert.equal(await lookup(args,env,request),'FCWCL1:1234567890ABCDEF:1:444:2:80:10:Fixture:Test Realm:dps:94.2');
  for (const metric of ['bossdps','playerspeed']) {
    assert.equal(await lookup([...args,metric],env,async(url,options)=>{
      if (url.endsWith('client')) assert.ok(JSON.parse(options.body).query.includes('playerMetric:'+metric));
      return request(url,options);
    }), 'FCWCL1:1234567890ABCDEF:1:444:2:80:10:Fixture:Test Realm:'+metric+':94.2');
  }
  player.server.name='Wrong';
  await assert.rejects(lookup(args,env,request),/percentile/);
  player.server.name='Test Realm';
  const characters=report.rankings.data[0].roles.dps.characters;
  characters.push({...player});
  await assert.rejects(lookup(args,env,request),/percentile/);
  characters.pop();
  await assert.rejects(lookup([...args,'bad'],env,request),/Usage/);
  await assert.rejects(lookup(args,{},request),/Set WCL/);
  await assert.rejects(lookup(args,env,async()=>({ok:false,status:401})),/401/);
  await assert.rejects(lookup([...args.slice(0,3),'Other'],env,request),/realm/);
  fight.kill=false;
  await assert.rejects(lookup(args,env,request),/kill/);
  fight.kill=true;
  player.rankPercent=null;
  await assert.rejects(lookup(args,env,request),/unavailable/);
  player.rankPercent=0;
  assert.match(await lookup([...args,'hps'],env,request),/:hps:0$/);
  report.rankings.data[0].fightID=2;
  await assert.rejects(lookup(args,env,request),/ranked fight/);
  console.log('PASS: Warcraft Logs helper fixtures');
})().catch(err=>{console.error(err);process.exitCode=1;});
