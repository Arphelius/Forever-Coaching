const assert=require('node:assert/strict'),fs=require('node:fs'),os=require('node:os'),path=require('node:path');
const {createWatcher}=require('../tools/Watch-MyLogs.cjs');
const root=fs.mkdtempSync(path.join(os.tmpdir(),'forever-watch-'));
const logs=path.join(root,'Logs'),addon=path.join(root,'Interface','AddOns','ForeverCoaching');
const file=path.join(logs,'WoWCombatLog-fixture.txt');
function log(seconds,event){return '11/29/2026 12:00:'+String(seconds).padStart(2,'0')+'.0000  '+event;}
const fixture=[
 log(0,'COMBAT_LOG_VERSION,22,ADVANCED_LOG_ENABLED,0'),
 log(1,'ZONE_CHANGE,48,"Blackfathom Deeps",1'),
 log(2,'ENCOUNTER_START,99,"Fixture boss",1,5,48'),
 log(3,'SPELL_DAMAGE,Player-1-OWNER,"Fixture",0x511,0,Creature-1-NPC,"Enemy",0x10a48,0,133,"Fireball",4,400,400,0'),
 log(8,'ENCOUNTER_END,99,"Fixture boss",1,5,1')
].join('\n')+'\n';
async function main(){
 fs.mkdirSync(logs);fs.mkdirSync(path.join(addon,'Data'),{recursive:true});
 fs.writeFileSync(path.join(addon,'ForeverCoaching.toc'),'Data\\CompanionReviews.lua\nData\\PersonalCombatLog.lua\n');
 const updates=[];
 const poll=createWatcher(root,{publish:data=>updates.push(data)});
 assert.equal(await poll(),false,'Idle watcher waits for a combat log');
 fs.writeFileSync(file,fixture);
 assert.equal(await poll(),false,'A kill without a zone exit remains pending');
 fs.appendFileSync(file,log(9,'ZONE_CHANGE,0,"Wetlands",0'));
 assert.equal(await poll(),false,'A partially written exit line is retried');
 fs.appendFileSync(file,'\n');
 assert.equal(await poll(),true);
 assert.equal(updates[0].runs.length,1);
 assert.equal(updates[0].runs[0].damage[0].amount,400);
 assert.equal(updates[0].fights.length,0);
 assert.equal(await poll(),false);
 fs.appendFileSync(file,log(11,'ZONE_CHANGE,48,"Blackfathom Deeps",1')+'\n');
 assert.equal(await poll(),false,'An unrelated zone change does not repeat the last completed run');
 fs.appendFileSync(file,log(12,'ZONE_CHANGE,0,"Wetlands",0')+'\n');
 assert.equal(await poll(),false,'Leaving without killing a boss preserves the review');
 assert.equal(updates.length,1);
 console.log('PASS: watcher detects appended dungeon exits, ignores incomplete writes and preserves the last review.');
}
main().catch(error=>{console.error(error);process.exitCode=1;}).finally(()=>fs.rmSync(root,{recursive:true,force:true}));
