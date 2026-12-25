// Each dashboard tab keeps one page: the game never frees frames.
const fs=require('fs'),path=require('path'),os=require('os');let f;
for(const p of ['tools/preview-runtime/node_modules/fengari',path.join(os.tmpdir(),'fc-lua-test-runtime/node_modules/fengari')]){try{f=require(path.resolve(p));break;}catch{}}
const {lua,lauxlib,lualib,to_luastring,to_jsstring}=f,L=lauxlib.luaL_newstate();lualib.luaL_openlibs(L);
function run(code,name){if(lauxlib.luaL_dostring(L,to_luastring(code))!==lua.LUA_OK)throw Error((name||'')+': '+to_jsstring(lua.lua_tostring(L,-1)));}
run('unpack=unpack or table.unpack');
run(fs.readFileSync('tests/CombatReviewHarness.lua','utf8'));
// Sizes the dashboard does arithmetic with, which the shared harness leaves empty.
run(`local create=CreateFrame
 CreateFrame=function(...)local frame=create(...)
  for _,name in ipairs({'GetVerticalScroll','GetVerticalScrollRange','GetStringWidth','GetLeft','GetBottom'})do frame[name]=function()return 0 end end
  return frame
 end`);
const root='addons/ForeverCoaching/';
// The files after the dashboard only add the minimap button and notices.
for(const line of fs.readFileSync(root+'ForeverCoaching.toc','utf8').split(/\r?\n/))
{ if(line.endsWith('.lua'))run(fs.readFileSync(root+line.replace(/\\/g,'/'),'utf8'),line);
 if(line==='ForeverCoaching.lua')break; }
run(`local fc=ForeverCoaching
local tabs={'Talents','Learn','Scenarios','Rotation','MyLogs','Gear','Professions','Resources','Tutorial','Journey'}
local function open(tab)local ok,e=xpcall(function()assert(fc:OpenPage(tab),tab)end,debug.traceback);assert(ok,tab..tostring(e))end
for _,tab in ipairs(tabs)do open(tab)end
local frames=#TestFrames
for round=1,20 do for _,tab in ipairs(tabs)do
 local before=#TestFrames;open(tab)
 assert(#TestFrames==before,tab..' created '..(#TestFrames-before)..' frames on click '..round)
end end
local function shown(text)
 for _,widget in ipairs(TestFrames)do
  if widget:IsShown() and widget.text==text then return true end
 end
end
fc.GuideBrowser.class,fc.GuideBrowser.buildID='SHAMAN',nil;open('Learn');open('Gear')
assert(shown('Shaman')and not shown('Mage'))
fc.GuideBrowser.class,fc.GuideBrowser.buildID='MAGE',nil
open('Learn');assert(shown('Mage')and not shown('Shaman'),'Kept Learn page must show the class picked while it was hidden')
`);
console.log('PASS: every tab keeps one page, 20 clicks create no new frames, and a kept page follows a class changed while it was hidden.');
