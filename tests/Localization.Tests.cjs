const fs=require('fs'),path=require('path'),os=require('os'),vm=require('vm'),assert=require('assert');let f;
for(const p of ['tools/preview-runtime/node_modules/fengari',path.join(os.tmpdir(),'fc-lua-test-runtime/node_modules/fengari')]){try{f=require(path.resolve(p));break;}catch{}}
const {lua,lauxlib,lualib,to_luastring,to_jsstring}=f,L=lauxlib.luaL_newstate();lualib.luaL_openlibs(L);
const utf8=new TextDecoder('utf-8',{fatal:true});
for(const file of fs.readdirSync('localization').filter(name=>name.endsWith('.tsv'))){
 assert(!utf8.decode(fs.readFileSync(path.join('localization',file))).includes('\ufffd'),file);
}
function run(s){if(lauxlib.luaL_dostring(L,to_luastring(s))!==lua.LUA_OK)throw Error(to_jsstring(lua.lua_tostring(L,-1)));}
run(fs.readFileSync('tests/CombatReviewHarness.lua','utf8'));run('ForeverCoaching={};ForeverCoachingDB={}');
for(const file of ['Data/LocaleMessages.lua','Core/Localization.lua','Data/ForeverSpellCatalog.lua','Data/SpecScenarios.lua'])run(fs.readFileSync('addons/ForeverCoaching/'+file,'utf8'));
run(`for _,frame in ipairs(TestFrames) do
 if frame.events.PLAYER_LOGIN and frame.events.ADDON_LOADED then
  frame.scripts.OnEvent(frame,'ADDON_LOADED','ForeverCoaching')
  frame.scripts.OnEvent(frame,'PLAYER_LOGIN')
  break
 end
end`);
const localeCodes=['en','ro','es','fr','de','pt','it','zhcn','ru','da','nb','sv','ja','ar'];
const localizationSource=fs.readFileSync('addons/ForeverCoaching/Core/Localization.lua','utf8');
for(const mode of ['cold login','UI reload','late load']){
 for(const code of localeCodes){
  run(`local old=ForeverCoaching
ForeverCoaching={LocaleMessages=old.LocaleMessages,LocaleDefaults=old.LocaleDefaults,ArabicForms=old.ArabicForms}
ForeverCoachingDB=nil
GetLocale=function()return 'enUS'end
IsLoggedIn=function()return ${mode==='late load'} end
StartupTimers={}
StartupBundledAttempts=0
StartupResourcesReady=${mode!=='cold login'}
C_Timer={After=function(delay,callback) StartupTimers[#StartupTimers+1]={delay,callback} end}
`);
  run(localizationSource);
  run(`local fc=ForeverCoaching;local locale=fc.Localization
local events=TestFrames[#TestFrames];local dispatch=events:GetScript('OnEvent')
local function fire(event,...)
 if events.events[event] then dispatch(events,event,...) end
end
local function makeLabel()
 local frame=fc.CreateLocalizedFrame('Frame')
 local label=frame:CreateFontString()
 label.GetFontString=false
 label.fontPath='Fonts/FRIZQT__.TTF'
 label.GetFont=function(self)return self.fontPath,13,'OUTLINE'end
 label.SetFont=function(self,path,size,flags)
  assert(size==13 and flags=='OUTLINE')
  if path:find('AddOns',1,true) then
   StartupBundledAttempts=StartupBundledAttempts+1
   if not StartupResourcesReady then self.fontPath=nil;return false end
  end
  self.fontPath=path
  return true
 end
 return label
end
local body=makeLabel()
body:SetText('Combat Review')
local labels={}
for i,language in ipairs(locale.languages) do
 labels[i]=makeLabel()
 locale:SetNativeLabel(labels[i],language)
end
assert(StartupBundledAttempts==0,'Font assignment must not use bundled assets during file load')
fire('ADDON_LOADED','AnotherAddon')
assert(ForeverCoachingDB==nil and #StartupTimers==0)
local db={settings={language='${code}',preserve=true}}
ForeverCoachingDB=db
fire('ADDON_LOADED','ForeverCoaching')
assert(body.text==locale:Text('Combat Review','${code}') and db.settings.preserve)
assert(StartupBundledAttempts==0)
if '${mode}'=='cold login' then
 fire('PLAYER_LOGIN')
 fire('PLAYER_ENTERING_WORLD',true,false)
elseif '${mode}'=='UI reload' then
 fire('PLAYER_ENTERING_WORLD',false,true)
end
assert(#StartupTimers==1,'Startup events must coalesce into one next-frame refresh')
local nextFrame=table.remove(StartupTimers,1)
assert(nextFrame[1]==0);nextFrame[2]()
if not StartupResourcesReady then
 assert(#StartupTimers==1 and StartupTimers[1][1]==.25,'One retry when font assignment is initially rejected')
 assert(labels[2].fontPath=='Fonts/FRIZQT__.TTF','Preserve a drawable fallback when SetFont clears it')
 StartupResourcesReady=true
 table.remove(StartupTimers,1)[2]()
end
assert(body.text==locale:Text('Combat Review','${code}') or '${code}'=='ar')
for index,language in ipairs(locale.languages) do
 local scriptFonts={zhcn='Chinese.ttf',ja='Japanese.ttf',ar='Arabic.ttf'}
 local file=scriptFonts[language.code] or (language.code=='en' and 'FRIZQT__.TTF' or 'Latin.ttf')
 assert(labels[index].fontPath:sub(-#file)==file and labels[index].text~='',language.code..' has no startup font or text')
end
assert(ForeverCoachingDB==db and db.settings.language=='${code}' and #StartupTimers==0)
`);
 }
}
console.log('PASS: all 14 saved languages and native labels on cold login, UI reload and late addon load.');
run(`local l=ForeverCoaching.Localization
GetLocale=function()return 'enUS'end
hooksecurefunc=function(object,method,after)
 local original=object[method]
 object[method]=function(self,...)
  local result=original(self,...)
  after(self,...)
  return result
 end
end
local expected={'English','Română','Español','Français','Deutsch','Português','Italiano','简体中文','Русский','Dansk','Norsk bokmål','Svenska','日本語','العربية'}
local scripts={zhcn='Chinese.ttf',ja='Japanese.ttf',ar='Arabic.ttf'}
local labels={}
for i,language in ipairs(l.languages) do
 assert(language.name==expected[i])
 local label=CreateFrame('FontString')
 label.GetFontString=false
 label.GetFont=function(self)return self.fontPath,self.fontSize,self.fontFlags end
 label.SetFont=function(self,path,size,flags)self.fontPath,self.fontSize,self.fontFlags=path,size,flags;return true end
 l:SetNativeLabel(label,language)
 labels[i]=label
end
for _,selected in ipairs(l.languages) do
 assert(l:SetLanguage(selected.code))
 for i,language in ipairs(l.languages) do
  local label=labels[i]
  local file=scripts[language.code] or (language.code=='en' and 'FRIZQT__.TTF' or 'Latin.ttf')
  assert(label.fontPath:sub(-#file)==file and label.fontSize==12,language.code..' has the wrong font')
  assert(label.text~='' and (language.code=='ar' or label.text==expected[i]))
  if language.code=='ar' then assert(label.text~=expected[i],'Arabic label should be shaped') end
 end
end
labels[2]:SetFont('Fonts/FRIZQT__.TTF',15,'OUTLINE')
assert(labels[2].fontPath:sub(-9)=='Latin.ttf' and labels[2].fontSize==15 and labels[2].fontFlags=='OUTLINE',
 'A later style update must preserve the locale font while applying size and flags')
assert(l:SetLanguage('en'))
hooksecurefunc=nil
`);
const bodyKeys=['tab-body.tsv','learn-professions.tsv','body-trace.tsv','gear-translations.tsv','progression-templates.tsv'].flatMap(file=>
 fs.readFileSync('localization/'+file,'utf8').trimEnd().split(/\r?\n/).slice(1).map(row=>row.split('\t',1)[0]));
run(`local fc=ForeverCoaching;local l=fc.Localization
local label=fc.CreateLocalizedFrame('Frame'):CreateFontString()
local keys={${bodyKeys.map(JSON.stringify).join(',')}}
for _,key in ipairs(keys) do
 local values={rank=150,level=31,profession='Enchanting',spell='Flame Shock',minimum=29,maximum=38,
  talent='Wrack',spec='Affliction',skill=150,cap=225,first=125,last=150,recipe='Heavy Leather',count=10,item='Light Leather',amount=4,owned=20,
  band='20–39',category='Talents',date='2026-11-30',version='0.19.0-test1'}
 assert(l:SetLanguage('en'))
 label:SetMessage(key,values)
 local english=label.text
 for _,language in ipairs(l.languages) do
  if language.code~='en' then
   assert(l:SetLanguage(language.code))
   assert(fc.LocaleMessages[language.code][key],language.code..' missing '..key)
   assert(label.text~=english and not label.text:find('{',1,true),language.code..' did not render '..key)
  end
 end
end
assert(l:SetLanguage('en'))
`);
run(`local fc=ForeverCoaching;local l=fc.Localization
assert(l:SetLanguage('ro'))
l.bodyAudit={}
l:BeginBodyAudit('Professions')
local font=fc.CreateLocalizedFrame('Frame'):CreateFontString()
font.GetText=function(self)return self.text end
local key='professions.secondary.cooking'
font:SetText(key)
l:TraceBody('Professions','secondaryGuide.Cooking.body',nil,key,font)
local row=l.bodyAudit.Professions[1]
assert(row.original==fc.LocaleDefaults[key] and row.key==key and row.hasTranslation)
assert(row.translated==fc.LocaleMessages.ro[key] and row.final==row.translated)
l:BeginBodyAudit('Professions')
assert(#l.bodyAudit.Professions==0)
l.bodyAudit=nil
assert(l:SetLanguage('en'))
`);
run(`local l=ForeverCoaching.Localization
l:SetAuditEnabled(true)
assert(l:SetLanguage('ro'))
local label=ForeverCoaching.CreateLocalizedFrame('Frame'):CreateFontString()
l:SetAuditContext(label,'Audit fixture')
label:SetText('Unregistered development message')
assert(label.text=='Unregistered development message')
local seen
for _,entry in pairs(l.audit.entries) do
 if entry.key=='Unregistered development message' and entry.context=='Audit fixture' and entry.kind=='missing translation' then
  seen=entry.locale=='ro'
 end
end
assert(seen,'Fallback must be recorded with locale and widget context ('..l.audit.unique..' entries)')
local dictionary=ForeverCoaching.LocaleMessages.ro
dictionary['Empty fixture']=''
assert(l:Text('Empty fixture')=='Empty fixture','Empty translations retain safe fallback')
dictionary['Empty fixture']=nil
l:SetAuditEnabled(false)
assert(l:SetLanguage('en'))
`);
run(`local fc=ForeverCoaching;local l=fc.Localization;assert(l:GetLanguage()=='en')
local label=fc.CreateLocalizedFrame('Frame'):CreateFontString();label:SetText('Combat Review')
local names='Warrior / Fireball / Bloodthirst / Heating Up / Holy Fire / Shield Wall'
for _,code in ipairs({'ro','es','fr','de','pt'})do
 assert(l:SetLanguage(code));assert(ForeverCoachingDB.settings.language==code)
 assert(label.text~='Combat Review');assert(l:Text(names)==names,'Class, spell and talent names changed')
 assert(l:Text('Combat Review: Warrior — Fireball'):find('Warrior — Fireball',1,true))
 local note=l:Text('Why: Maelstrom Weapon reduces Lightning Bolt cast time and cost; do not extend the talent to Chain Lightning.')
 assert(note:find('Maelstrom Weapon',1,true) and note:find('Lightning Bolt',1,true) and note:find('Chain Lightning',1,true))
 assert(note=='Why: Maelstrom Weapon reduces Lightning Bolt cast time and cost; do not extend the talent to Chain Lightning.',
  'Missing complete sentences fall back as a whole')
 assert(l:Text('https://example.test/Combat Review'):find('https://example.test/Combat',1,true))
 local marked=l:Text('|cffff0000Combat Review|r');assert(marked:find('|cffff0000',1,true) and marked:find('|r',1,true))
end
for _,code in ipairs({'zhcn','ru','da','nb','sv','ja','ar'})do
 assert(l:SetLanguage(code) and l:GetLanguage()==code)
 assert(label.text~='Combat Review')
 for _,heading in ipairs({'My Journey','My Logs','Optimization','Spell knowledge','Start guided tutorial','Complete core combat scenarios','Missing abilities'})do
  assert(l:Text(heading)~=heading,code..' is missing '..heading)
 end
 assert(l:Text(names..' / Affliction')==names..' / Affliction')
 assert(l:Text('Unknown future text')=='Unknown future text')
end
assert(label.text~=l:Text('Combat Review'),'Arabic font strings receive contextual display forms')
label:SetText('Combat Review: Warrior / Fireball')
assert(label.text:find('Warrior / Fireball',1,true),'Arabic display preserves English names and their order')
label:SetText('Combat Review')
assert(l:SetLanguage('ro'))
assert(l:Text('Use this spec')=='Folosește această specializare','Romanian keeps its diacritics')
assert(l:Text('my_logs.auto_review'):find('Analiza unei temnițe',1,true))
assert(l:Message('gear.current_level_band',{level=35,band={message='gear.levels.20_39'}})=='Nivelul 35 / Nivelurile 20–39')
assert(l:Message('gear.current_level_band',{level=35,band={message='gear.levels.20_39'}},'ru')=='Уровень 35 / Уровни 20–39')
assert(l:Text('Dungeon reviews can open automatically...')=='Dungeon reviews can open automatically...')
for _,language in ipairs(l.languages) do
 if language.code~='en' then
  for _,id in ipairs({'my_logs.auto_review','my_logs.full_import','scenario.why_here','scenario.action.hellfire','scenario.action.assigned_target','scenario.enhancement.flame_shock.when','scenario.enhancement.flame_shock.why','advisor.potion_stock','quiz.what_to_do','quiz.correct','quiz.answer'}) do
   assert(l:Text(id,language.code)~=fc.LocaleDefaults[id],language.code..' falls back for '..id)
  end
  local condition='Three or more enemies are stacked near you, the tank has control, and you can handle the self-damage.'
  assert(l:Text(condition,language.code)~=condition,language.code..' falls back for the Hellfire condition')
 end
end
assert(l:SetLanguage('it') and label.text=='Analisi del combattimento')
label:SetMessage('Page {current} / {total}',{current=2,total=5})
assert(label.text=='Pagina 2 di 5')
assert(l:SetLanguage('fr') and label.text=='Page 2 sur 5','Parameterized widgets redraw in place')
local formatted=CreateFrame('FontString')
formatted.SetFormattedText=function(self,template,...) self:SetText(string.format(template,...)) end
fc.LocaleMessages.fr['Recorded %d actions']='%d actions enregistrées'
l:Bind(formatted):SetFormattedText('Recorded %d actions',3)
assert(formatted.text=='3 actions enregistrées')
assert(l:SetLanguage('en') and formatted.text=='Recorded 3 actions','Printf arguments survive language switching')
label:SetText('Combat Review')
local link='|Hspell:133|h[Fireball]|h'
local texture='|TInterface/Icons/Spell_Fire_FlameBolt:14|t'
assert(l:Text(link..texture)==link..texture)
GetLocale=function()return 'itIT' end
C_Spell={GetSpellName=function(id)assert(id==133);return 'Palla di Fuoco' end,
 GetSpellDescription=function(id)assert(id==133);return 'Infligge 123 danni da fuoco in 2 sec.' end}
ForeverCoachingDB.settings.language=nil
assert(l:GetLanguage()=='it' and l:GameName('spell',133,'Fireball')=='Palla di Fuoco')
assert(l:SpellDescription(133)=='Infligge 123 danni da fuoco in 2 sec.')
assert(l:SetLanguage('de') and l:GameName('spell',133,'Fireball')=='Fireball','Different client locale keeps the canonical name')
assert(not l:SpellDescription(133),'Native descriptions enter localized guidance when client and addon languages match')
GetLocale=function()return 'koKR' end
ForeverCoachingDB.settings.language=nil
assert(l:GetLanguage()=='en')
assert(l:SetLanguage('pt'))
assert(not l:SetLanguage('xx'));assert(l:GetLanguage()=='pt')
assert(l:SetLanguage('en'));assert(label.text=='Combat Review','Switching back must restore original text')
assert(l:Text('Unknown future text')=='Unknown future text','Missing strings need an English fallback')
local original=CreateFrame('Frame');original:SetText('Combat Review');l:SetLanguage('ro');assert(original.text=='Combat Review','Must not translate Blizzard or other addon frames')
print('PASS: fourteen languages, client fallback, saved choice, live switching, protected names, formatting and scoped widgets.')`);
const context={window:{}};vm.runInNewContext(fs.readFileSync('tools/talent-preview/locale-messages.js','utf8'),context);
for(const code of ['ro','es','fr','de','pt'])assert(Object.keys(context.window.AddonLocaleMessages[code]).length>=170);
for(const code of ['zhcn','ru','da','nb','sv','ja','ar'])assert(Object.keys(context.window.AddonLocaleMessages[code]).length>=140);
assert(Object.keys(context.window.AddonLocaleMessages.it).length>=150);
console.log('PASS: browser and addon dictionaries include all thirteen translations.');
const pending=[],storage={},nodes=[{nodeValue:'Combat Review: Warrior / Fireball / Heating Up',parentElement:{closest:()=>null}},{nodeValue:'https://example.test/Combat Review',parentElement:{closest:()=>null}},{nodeValue:'Combat Review',parentElement:{closest:()=>true}}];
function element(){return {dataset:{},append(){},add(){},setAttribute(){}};}
const browser={window:context.window,localStorage:{getItem:k=>storage[k],setItem:(k,v)=>storage[k]=v},queueMicrotask:fn=>pending.push(fn),Option:function(){},MutationObserver:class{observe(){}},NodeFilter:{SHOW_TEXT:4},document:{documentElement:{},body:{},createElement:element,createTextNode:value=>({nodeValue:value}),querySelector:element,createTreeWalker(){let i=0;return {nextNode:()=>nodes[i++]||null}}}};
vm.runInNewContext(fs.readFileSync('tools/talent-preview/localization.js','utf8'),browser);
const api=browser.window.AddonI18n,flush=()=>{while(pending.length)pending.shift()();};
flush();
for(const code of ['ro','es','fr','de','pt','zhcn','ru','da','nb','sv','ja','ar','it']){assert(api.setLanguage(code));flush();assert.equal(nodes[0].nodeValue,'Combat Review: Warrior / Fireball / Heating Up');assert.equal(nodes[2].nodeValue,'Combat Review');assert.equal(browser.document.documentElement.lang,code);assert.equal(storage['fc-language'],code);}
api.setLanguage('en');flush();assert.equal(nodes[0].nodeValue,'Combat Review: Warrior / Fireball / Heating Up');
nodes[0].nodeValue='Talent Builds';api.setLanguage('ro');flush();assert.equal(nodes[0].nodeValue,'Configurații de talente');
console.log('PASS: browser language switching, new rendered text, saved preferences and name/input protection.');
