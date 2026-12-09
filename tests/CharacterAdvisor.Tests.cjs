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
assert(advisor:PermanentEnchant("|Hitem:123:0:0|h[Chest]|h")==0)
assert(advisor:PermanentEnchant("|Hitem:123:456:0|h[Chest]|h")==456)
assert(advisor:PermanentEnchant("item:123")==nil)
local rows=advisor:GetActions(20)
assert(find(rows,"Find a dungeon for your level").destination.dungeon=="hall-of-thanes")
assert(not find(rows,"Enchant your chest"))
assert(not find(rows,"Stock up on healing potions"))
GetInventoryItemLink=function()return "|Hitem:123:0:0|h[Chest]|h" end
C_Item={GetItemInfo=function()return "Potion",nil,nil,nil,10 end,GetItemCount=function()return 0 end}
rows=advisor:GetActions(20)
assert(find(rows,"Enchant your chest"))
assert(find(rows,"Stock up on healing potions").destination.professionView=="preparation")
fc.ForeverSpellCatalog={classes={MAGE={spells={Fireball={ids={133}}}}}}
GetNumTrainerServices=function()return 2 end
GetTrainerServiceInfo=function(index)return "Fireball",index==1 and "available" or "used",nil,nil,"Rank 2" end
assert(#advisor:TrainingActions("MAGE")==0)
advisor.trainerOpen=true
local training=advisor:TrainingActions("MAGE")
assert(#training==1 and training[1][2]=="Fireball (Rank 2)" and training[1].destination.spell=="Fireball")
`);
