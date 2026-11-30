const assert=require('node:assert/strict'),fs=require('node:fs');
const {catalogFights,sampleSet,findChanges}=require('../tools/Build-RecordedAbilityEvidence.cjs');
const f=require('../tools/preview-runtime/node_modules/fengari');
const header=(code,id,dungeon)=>`["code"]="${code}",["fightID"]=1,["actorID"]=${id},["class"]="SHAMAN",["spec"]="Enhancement",["dungeonKey"]="${dungeon}"`;
const original=header('PublicReport0001',1,'sunken-temple');
const replacement=header('PublicReport0002',2,'sunken-temple');
const addendum=header('PublicReport0003',3,'blackrock-depths');
const reportIndex=catalogFights(original+'\n-- Dungeon update sunken-temple\n'+replacement+'\n-- End dungeon update sunken-temple\n'+addendum);
assert.deepEqual([...reportIndex.keys()],['PublicReport0002','PublicReport0003']);
const specs={},key='SHAMAN:enhancement';
function spell(name,id){return {name,boss:true,trash:false,effects:new Set(['damage']),spellIDs:new Set([id])};}
for(let i=0;i<3;i++){
 sampleSet(specs,key,'sunken-temple',40,new Map([['old',spell('Old ability',100)]]));
 sampleSet(specs,key,'sunken-temple',50,new Map([['new',spell('New ability',101)]]));
}
sampleSet(specs,key,'blackrock-depths',undefined,new Map([['old',spell('Old ability',100)]]));
findChanges(specs[key]);
const old=specs[key].abilities.old;
assert.deepEqual(old.levels,{40:3});
assert.equal(old.instances['blackrock-depths'].boss,1);
assert.equal(old.spellIDs[100],true);
assert.equal(old.changes[0].high,50);
assert.deepEqual(specs[key].abilities.new.changes,old.changes);
const missing={};
for(let i=0;i<9;i++)sampleSet(missing,key,'sunken-temple',undefined,new Map([['old',spell('Old ability',100)]]));
findChanges(missing[key]);
assert.equal(missing[key].abilities.old.changes,undefined);
const L=f.lauxlib.luaL_newstate();f.lualib.luaL_openlibs(L);
function run(source){if(f.lauxlib.luaL_dostring(L,f.to_luastring(source)))throw Error(f.to_jsstring(f.lua.lua_tostring(L,-1)));}
run(fs.readFileSync('addons/ForeverCoaching/Data/RecordedAbilityEvidence.lua','utf8'));
run(`local data=ForeverCoaching.RecordedAbilityEvidence
local shaman=data.specs['SHAMAN:enhancement']
assert(data.observed>0 and data.observed<=data.total and shaman.abilities.stormstrike)
assert(data.schema==2)
assert(not shaman.abilities.farsight,'Far Sight does not appear in the recorded combat choices')
assert(not shaman.abilities.behemothbone and not shaman.abilities.purge,'Items and situational utility must stay out of rotation lessons')
assert(next(shaman.abilities.stormstrike.spellIDs),'An actual recorded ability preserves the logged rank IDs')
`);
f.lua.lua_close(L);
console.log('PASS: current dungeon replacements, observed versus missing levels, rank IDs, supported usage shifts and recorded Enhancement examples.');
