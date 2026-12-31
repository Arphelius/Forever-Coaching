const fs = require('fs');
const {lua,lauxlib,lualib,to_luastring,to_jsstring} = require('../tools/preview-runtime/node_modules/fengari');
const L = lauxlib.luaL_newstate();
lualib.luaL_openlibs(L);
function run(source) {
  if (lauxlib.luaL_dostring(L,to_luastring(source)) !== lua.LUA_OK)
    throw Error(to_jsstring(lua.lua_tostring(L,-1)));
}
const read = name => fs.readFileSync('addons/ForeverCoaching/'+name+'.lua','utf8');
run('ForeverCoaching={}');
run(read('Data/LocaleMessages'));
for (const name of ['Data/SpecScenarios','Data/ScenarioActions','Data/CombatSituations','Data/CombatQuiz','Core/SpecScenarios']) run(read(name));
const source=read('ForeverCoaching');
const builder=source.slice(source.indexOf('local previousQuiz ='),source.indexOf('local function OpenJourneyQuiz'));
run(`local FC=ForeverCoaching
local count=0
for _,card in pairs(FC.CombatQuizCards) do
 for i=2,4 do
  local key=assert(FC.LearnSourceMessages[card[i]],card[i])
  assert(FC.LocaleDefaults[key]==card[i])
  for _,code in ipairs({'ro','es','fr','de','pt','it','zhcn','ru','da','nb','sv','ja','ar'}) do
   local text=FC.LocaleMessages[code][key]
   assert(text and text:find('%S') and text~=card[i],code..' '..key)
  end
  count=count+1
 end
end
assert(count==495)
${builder}
math.randomseed(132)
local count,positions=0,{}
local known={}
C_Spell={GetSpellInfo=function(name)return {spellID=known[name]} end}
IsSpellKnown=function(id)return id~=nil end
for class,profiles in pairs(FC.SpecScenarioProfiles) do
 for index in ipairs(profiles) do
  GetPrimaryTalentTree=function()return index end
  local context={class=class,role='unknown'}
  local key=class..index
  local function check(expected,version)
   local pool={}
   for _,scenario in ipairs(FC.SpecScenarios:ForCurrent(context).scenarios) do
    for _,step in ipairs(scenario.steps) do
     if step.spell and not step.item then pool[step.spell]=true end
    end
   end
   local quiz=BuildCombatQuiz(context,key,version)
   assert(#quiz==expected,key..' got '..#quiz)
   local prompts={}
   for _,q in ipairs(quiz) do
    assert(not prompts[q[1]] and q[2]==q.ability and #q[6]>15)
    prompts[q[1]]=true
    local seen={}
    for i,slot in ipairs(q.options) do
     local name=q[slot]
     assert(pool[name] and not seen[name] and not q[1]:lower():find(name:lower(),1,true),key..' '..name)
     seen[name]=true
     if slot==2 then positions[i]=true end
    end
    assert(#q.options==4 and seen[q.ability])
    if q.ability=='Earth Shock' then
     assert(seen['Frost Shock'] and seen['Flame Shock'] and seen.Purge)
    end
   end
   return quiz
  end
  known=setmetatable({},{__index=function()return 1 end})
  local full=check(20,1)
  local second=check(20,2)
  assert(full[1].signature~=second[1].signature)
  known={}
  for i=1,3 do known[full[i].ability]=i end
  check(0,3)
  count=count+1
 end
end
assert(count==27 and positions[1] and positions[2] and positions[3] and positions[4])
GetPrimaryTalentTree=function()return 1 end
local context={class='MAGE',role='damage'}
known={Counterspell=1,Blink=2,Polymorph=3,Evocation=4}
local limited=BuildCombatQuiz(context,'limited',1)
assert(#limited==8)
for _,q in ipairs(limited) do
 for slot=2,5 do assert(known[q[slot]],'Unlearned option') end
end
known['Arcane Power']=5
context.activeTalents={{name='Arcane Power',rank=1}}
assert(#BuildCombatQuiz(context,'talented',1)==10)
print('PASS: 27 specs, 54 full quizzes, sparse spellbooks, distinct learned options, answer shuffle and explanations.')
`);
lua.lua_close(L);
