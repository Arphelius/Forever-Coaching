// Shipped data and its generators never carry a character name.
const assert=require('assert/strict'),fs=require('fs'),path=require('path');
const {PLAYER,recordedCastTimeline}=require('../tools/warcraftlogs-client.cjs');
const files=dir=>fs.readdirSync(dir,{withFileTypes:true}).flatMap(e=>e.isDirectory()?files(path.join(dir,e.name)):[path.join(dir,e.name)]);
let players=0;
for(const file of files('addons').filter(f=>f.endsWith('.lua'))){
 for(const match of fs.readFileSync(file,'utf8').matchAll(/(?:\["player"\]=|[{,]player=)"((?:[^"\\]|\\.)*)"/g)){
  assert.equal(match[1],PLAYER,file);players++;
 }
}
assert(players>1000,'The check must see the report data');
// A player as a cast target is hidden too; creature names stay.
const timeline=recordedCastTimeline({fight:{startTime:0},abilities:new Map(),
 report:{masterData:{actors:[{id:1,type:'Player',name:'Somebody Real'},{id:2,type:'NPC',name:'Onyxia'}]}},
 casts:[{timestamp:1,targetID:1},{timestamp:2,targetID:2}]});
assert.deepEqual(timeline.map(row=>row[3]),[PLAYER,'Onyxia']);
console.log('PASS: '+players+' shipped player fields are the placeholder; generators hide player targets.');
