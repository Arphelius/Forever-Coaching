const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const assert = require('node:assert/strict');
let runtime;
for (const candidate of ['tools/preview-runtime/node_modules/fengari',
    path.join(os.tmpdir(), 'fc-lua-test-runtime/node_modules/fengari')]) {
    try { runtime = require(path.resolve(candidate)); break; } catch {}
}
assert.ok(runtime, 'Fengari test runtime is required');
const { lua, lauxlib, lualib, to_luastring, to_jsstring } = runtime;
const state = lauxlib.luaL_newstate();
lualib.luaL_openlibs(state);
function run(source) {
    const result = lauxlib.luaL_dostring(state, to_luastring(source));
    if (result !== lua.LUA_OK) throw Error(to_jsstring(lua.lua_tostring(state, -1)));
}
run(fs.readFileSync('tests/CombatReviewHarness.lua', 'utf8'));
for (const file of ['Data/SupportedDungeons.lua', 'Core/CharacterAdvisor.lua']) {
    run(fs.readFileSync(path.join('addons/ForeverCoaching', file), 'utf8'));
}
run(`
local fc=ForeverCoaching
local advisor=fc.CharacterAdvisor
local function find(rows,title)
 for _,row in ipairs(rows) do if row[1]==title then return row end end
end
local rows=advisor:GetActions(20)
assert(#rows==0)
local open, completed
ForeverDungeonJournal_NS={DB={["Hall of Thanes"]={icon="Journal icon",quests={
 {id=96395,name="An Ancient Grudge",requires=10,rewardItems={{279899,"Catacomb Cloak"}}},
 {id=96403,name="Important Heirlooms",requires=10},
}}},OpenBossPage=function(name,index)open=name..":"..index end,OpenQuestPage=function(name,id)open=name..":"..id end}
C_QuestLog={GetLogIndexForQuestID=function(id)return id==96395 and 1 or nil end,
 IsQuestFlaggedCompleted=function()return completed==true end,IsComplete=function()return false end}
local hall=find(advisor:GetActions(60),"Hall of Thanes")
assert(hall and hall.questCount==1 and hall[2]:find("Catacomb Cloak",1,true))
assert(hall.destination.dungeon=="hall-of-thanes" and hall[5]=="Journal icon")
advisor:OpenDungeon(hall.destination)
assert(open=="Hall of Thanes:1")
advisor:OpenDungeon({journalName=hall.destination.journalName,quest=hall.quest})
assert(open=="Hall of Thanes:96395")
completed=true
assert(not find(advisor:GetActions(60),"Hall of Thanes"))
assert(not find(rows,"Enchant your chest"))
assert(not find(rows,"Stock up on healing potions"))
GetInventoryItemLink=function()return "|Hitem:123:0:0|h[Chest]|h" end
C_Item={GetItemInfo=function()return "Potion",nil,nil,nil,10 end,GetItemCount=function()return 0 end}
rows=advisor:GetActions(20)
assert(not find(rows,"Enchant your chest"))
assert(find(rows,"Stock up on healing potions").destination.professionView=="preparation")
fc.ForeverSpellCatalog={classes={MAGE={spells={Fireball={ids={133}}}}}}
GetNumTrainerServices=function()return 2 end
GetTrainerServiceInfo=function(index)return "Fireball",index==1 and "available" or "used",nil,nil,"Rank 2" end
assert(#advisor:TrainingActions("MAGE")==0)
advisor.trainerOpen=true
local training=advisor:TrainingActions("MAGE")
assert(#training==1 and training[1][2]=="Fireball (Rank 2)" and training[1].destination.spell=="Fireball")
`);
