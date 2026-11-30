const assert=require('node:assert/strict'),fs=require('node:fs');
const {catalogFights,rankedRuns,sampleSet,findChanges}=require('../tools/Build-RecordedAbilityEvidence.cjs');
const f=require('../tools/preview-runtime/node_modules/fengari');
const header=(code,id,dungeon)=>`["code"]="${code}",["fightID"]=1,["actorID"]=${id},["class"]="SHAMAN",["spec"]="Enhancement",["dungeonKey"]="${dungeon}"`;
const original=header('PublicReport0001',1,'sunken-temple');
const replacement=header('PublicReport0002',2,'sunken-temple');
const addendum=header('PublicReport0003',3,'blackrock-depths');
const reportIndex=catalogFights(original+'\n-- Dungeon update sunken-temple\n'+replacement+'\n-- End dungeon update sunken-temple\n'+addendum);
assert.deepEqual([...reportIndex.keys()],['PublicReport0002','PublicReport0003']);
const score=(code,metric,performance,complete=true)=>'{'+header(code,1,'sunken-temple')+',["gameVersion"]=1,["role"]="'+(metric==='hps'?'healer':'dps')+'",["metric"]="'+metric+'",["performance"]='+performance+',["complete"]='+complete+',["kill"]=true}';
const scored=[score('PublicReport0001','dps',150),score('PublicReport0002','dps',200),score('PublicReport0003','hps',800),score('PublicReport0004','dps',900,false)].join(',');
const ranks=rankedRuns(scored,catalogFights(scored));
assert.deepEqual(ranks.map(rows=>rows.map(row=>row.score)),[[200,150],[800]],'Rank complete examples by dungeon, spec and output metric');
const mixed=scored+','+score('PublicReport0005','dps',175).replace('["role"]="dps"','["role"]="tank"');
assert.equal(rankedRuns(mixed,catalogFights(mixed)).at(-1)[0].specKey,'SHAMAN:enhancement:tank','Tank DPS has its own role-specific examples');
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
local shaman=data.specs['SHAMAN:enhancement:dps']
assert(data.observed>0 and data.observed<=data.total and shaman.abilities.stormstrike)
assert(data.schema==4 and shaman.abilities.stormstrike.category=='rotation')
assert(data.specs['SHAMAN:restoration:hps'].abilities.chainheal.category=='rotation','Healers learn from the highest HPS examples')
local elemental=data.specs['SHAMAN:elemental:dps'].abilities
local restoration=data.specs['SHAMAN:restoration:hps'].abilities
local hybrid=data.specs['SHAMAN:elehance:dps'].abilities
assert(elemental.manaspringtotem and elemental.magmatotem and elemental.chainlightning)
assert(restoration.healingstreamtotem and restoration.manatidetotem and restoration.watershield)
assert(hybrid.stormstrike and hybrid.strengthofearthtotem and hybrid.windfurytotem,'Elehance uses its own Stormstrike-matched examples')
assert(not shaman.abilities.farsight,'Far Sight does not appear in the recorded combat choices')
assert(not shaman.abilities.behemothbone,'Item casts must stay out of Learn')
assert(shaman.abilities.purge and shaman.abilities.purge.category=='utility','Purge belongs to helpful and utility lessons')
local examples=0;for _,instance in pairs(shaman.abilities.purge.instances)do
 for encounter,example in pairs(instance.examples or {})do assert(#encounter>0 and #example.code==16 and tonumber(example.fight) and example.casts>0);examples=examples+1 end
end
assert(examples>0,'Utility spells retain encounter-specific report examples')
assert(next(shaman.abilities.stormstrike.spellIDs),'An actual recorded ability preserves the logged rank IDs')
`);
f.lua.lua_close(L);
console.log('PASS: current dungeon replacements, observed versus missing levels, rank IDs, supported usage shifts and recorded Enhancement examples.');
