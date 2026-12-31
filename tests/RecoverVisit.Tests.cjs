const assert=require('node:assert/strict');
const fs=require('node:fs'),path=require('node:path'),os=require('node:os');
const {recoverVisits}=require('../tools/recover-visit.cjs');
const owner='Player-1-FIXTURE';
const hit=amount=>'SPELL_DAMAGE,'+owner+',"Test",0x511,0,Creature-1,"Enemy",0x10a48,0,55,"Hit",1,'+amount+',0,-1';
const zone='ZONE_CHANGE,109,"Sunken Temple",1',exit='ZONE_CHANGE,1,"Outside",0';
const lines=['COMBAT_LOG_VERSION,22,ADVANCED_LOG_ENABLED,0',zone,hit(5),exit,
 zone,'ENCOUNTER_START,3588,"First",1,5,109',hit(10),
 'ENCOUNTER_START,3587,"Second",1,5,109','ZONE_CHANGE,109,"Interior",1',hit(15),
 'ENCOUNTER_END,3588,"First",1,5,0',hit(20),'ENCOUNTER_END,3587,"Second",1,5,1',hit(25),exit];
(async()=>{
 const dir=fs.mkdtempSync(path.join(os.tmpdir(),'fc-log-'));
 const file=path.join(dir,'fixture.txt');
 try{
  fs.writeFileSync(file,lines.map((s,i)=>'12/30/2026 16:00:'+String(i).padStart(2,'0')+'.0000  '+s).join('\n'));
  const visits=await recoverVisits(file,owner,[109]);
  assert.equal(visits.length,2);
  assert.equal(visits[0].attempts.length,0);
  assert.equal(visits[0].segments[0].damage[0].amount,5);
  assert.deepEqual(visits[1].segments.map(p=>p.attempts.length),[1,2,1,0]);
  assert.deepEqual(visits[1].attempts.map(a=>a.kill),[false,true]);
  assert.deepEqual(await recoverVisits(file,'Player-1-OTHER',[109]),[]);
  console.log('PASS: trash-only, same-instance subzones, overlapping kill/wipe, post-boss damage and character isolation.');
 }finally{fs.unlinkSync(file);fs.rmdirSync(dir)}
})().catch(err=>{console.error(err);process.exitCode=1});
