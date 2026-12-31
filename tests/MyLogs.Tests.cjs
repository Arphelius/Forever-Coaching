const assert=require('assert/strict'),fs=require('fs'),path=require('path'),os=require('os');
const {csv,logParser}=require('../tools/local-combat-log.cjs');
const {writePersonalLog}=require('../tools/Import-MyCombatLogs.cjs');
const {toLua}=require('../tools/lua-data.cjs');
const f=require('../tools/preview-runtime/node_modules/fengari');
assert.deepEqual(csv('1,"quoted,name",[(1,2),(3,4)],last'),['1','quoted,name','[(1,2),(3,4)]','last']);
const guid='Player-1-OWNER',other='Player-1-OTHER',enemy='Creature-1-ENEMY';
const event=(type,source=guid,flags='0x511',tail=[])=>[type,source,'"Fixture"',flags,'0',enemy,'"Enemy"','0x10a48','0',...tail].join(',');
{
 const parser=logParser(),line=(t,s)=>parser.consume('12/28/2026 21:00:'+t+'.0000  '+s);
 line(10,'COMBAT_LOG_VERSION,22,ADVANCED_LOG_ENABLED,0');
 line(11,'ZONE_CHANGE,2981,"Hyjal Summit",242');
 line(12,'ENCOUNTER_START,3338,"First",242,20,2981');
 line(13,'ENCOUNTER_END,3338,"First",242,20,0');
 line(14,'ZONE_CHANGE,1,"Mount Hyjal",0');
 line(17,'ZONE_CHANGE,2981,"The Rootspire",242');
 line(18,'ENCOUNTER_START,3343,"Last",242,20,2981');
 line(19,event('SPELL_CAST_SUCCESS',guid,'0x511',[403,'"Lightning Bolt"',8]));
 line(20,'ZONE_CHANGE,2981,"Hyjal Summit",242');
 line(21,'ENCOUNTER_END,3343,"Last",242,20,1');
 const {runs}=parser.finish();
 assert.equal(runs.length,1);
 assert.deepEqual(runs[0].raid.attempts.map(a=>a.kill),[false,true]);
 assert.equal(runs[0].segments.length,1);
 assert.equal(runs[0].segments[0].duration,3);
}
function sample(advanced){
 const parser=logParser(),line=(time,body)=>parser.consume('11/8/2026 15:00:'+String(time).padStart(2,'0')+'.0000  '+body);
 line(0,`COMBAT_LOG_VERSION,22,ADVANCED_LOG_ENABLED,${advanced?1:0}`);line(0,'ZONE_CHANGE,48,"Blackfathom Deeps",1');
 // Numeric COMBATANT_INFO payload must never identify another player as the owner.
 line(0,`COMBATANT_INFO,${other},0,3,5,7,9,11`);
 const fields=[...(advanced?Array(19).fill(0):[]),120,120,20,1,0,0,0];
 line(1,event('SPELL_DAMAGE',guid,'0x511',[403,'"Lightning Bolt"',8,...fields]));
 line(2,event('SPELL_DAMAGE',other,'0x512',[403,'"Lightning Bolt"',8,...fields]));
 line(3,event('SPELL_CAST_SUCCESS',guid,'0x511',[403,'"Lightning Bolt"',8]));
 line(5,'ENCOUNTER_START,99,"Fixture boss",1,5,48');
 line(6,event('SPELL_DAMAGE',guid,'0x511',[403,'"Lightning Bolt"',8,...fields]));
 line(7,event('SWING_DAMAGE',guid,'0x511',fields));line(7,event('SWING_DAMAGE_LANDED',guid,'0x511',fields));
 const friendly=value=>value.replace(enemy+',"Enemy",0x10a48',guid+',"Fixture",0x511');
 line(8,friendly(event('SPELL_HEAL',guid,'0x511',[331,'"Healing Wave"',8,...(advanced?Array(19).fill(0):[]),200,200,50,0])));
 line(8,friendly(event('SPELL_ABSORBED',enemy,'0x10a48',[guid,'"Fixture"','0x511',0,17,'"Power Word: Shield"',2,25,30,'nil'])));
 line(8,friendly(event('SPELL_ABSORBED',enemy,'0x10a48',[403,'"Enemy spell"',8,guid,'"Fixture"','0x511',0,17,'"Power Word: Shield"',2,35,40,'nil'])));
 line(9,event('SPELL_CAST_SUCCESS',guid,'0x511',[403,'"Lightning Bolt"',8]));
 line(9,friendly(event('SPELL_DAMAGE',enemy,'0x10a48',[403,'"Enemy spell"',8,...fields])));
 line(9,event('SPELL_DISPEL',guid,'0x511',[370,'"Purge"',8,135,'"Fixture effect"',8,'BUFF']));
 line(10,'ENCOUNTER_END,99,"Fixture boss",1,5,1,5000');
 line(12,event('SPELL_DAMAGE',guid,'0x511',[403,'"Lightning Bolt"',8,...fields]));
 line(14,event('SPELL_DAMAGE',guid,'0x511',[403,'"Lightning Bolt"',8,...fields]));
 line(20,'ZONE_CHANGE,0,"Wetlands",0');return parser.finish();
}
// Death context must stay with its victim and stop at each death.
for(const advanced of [false,true]){
 const parser=logParser(),line=(time,body)=>parser.consume('11/8/2026 15:00:'+time+'.0000  '+body);
 line('00','COMBAT_LOG_VERSION,22,ADVANCED_LOG_ENABLED,'+Number(advanced));
 line('01','ZONE_CHANGE,48,"Blackfathom Deeps",1');
 line('02','ENCOUNTER_START,99,"Fixture boss",1,5,48');
 const victim=body=>body.replace(enemy+',"Enemy",0x10a48',guid+',"Fixture",0x511');
 const hit=(name,overkill)=>victim(event('SPELL_DAMAGE',enemy,'0x10a48',[403,name,8,...(advanced?Array(19).fill(0):[]),120,120,overkill,1])).replace('"Fixture"','"Hostile mage"');
 line('03',hit('Old',-1));
 line('15',hit('Bolt',-1));
 line('16',hit('Blast',10));
 line('16',victim(event('UNIT_DIED',enemy,'0x10a48')));
 line('20',hit('Bolt',-1));
 line('21',victim(event('UNIT_DIED',enemy,'0x10a48')));
 line('23','ENCOUNTER_END,99,"Fixture boss",1,5,1,21000');
 line('25','ZONE_CHANGE,0,"Wetlands",0');
 const [first,second]=parser.finish().runs[0].segments[0].events;
 assert.deepEqual(first.incoming.map(h=>h.name),['Bolt','Blast']);
 assert.equal(first.incoming[1].source,'Hostile mage');
 assert.equal(first.killingBlow,true);
 assert.equal(second.incoming.length,1);
 assert.equal(second.killingBlow,undefined);
}
for(const advanced of [false,true]){
 const data=sample(advanced);assert.equal(data.malformedDamageEvents,0);assert.equal(data.fights.length,2,'One combined trash entry and one boss');
 assert(data.fights.every(v=>v.guid===guid),'Never import other group members');
 const boss=data.fights.find(v=>v.kind==='boss'),trash=data.fights.find(v=>v.kind==='trash');
 assert.equal(boss.damage.reduce((n,s)=>n+s.amount,0),200,'Exclude overkill and duplicate SWING_DAMAGE_LANDED');assert.equal(boss.healing,210,'Effective healing includes consumed shields from both absorbed-event layouts');assert(boss.kill);assert.equal(boss.duration,5);
 assert.equal(trash.damage.reduce((n,s)=>n+s.amount,0),300,'Trash excludes boss damage and other players');assert.equal(trash.duration,4,'Separate trash intervals exclude boss and downtime');
 const [run]=data.runs;
 assert.equal(run.dungeonKey,'blackfathom-deeps');
 assert.equal(run.duration,9,'Include time between pulls through the last recorded boss kill');
 assert.equal(run.damage.reduce((n,s)=>n+s.amount,0),300,'Exclude combat after the last recorded boss kill');
 assert.equal(run.healing,210);
 const detail=run.segments.find(v=>v.kind==='boss');
 assert.equal(detail.damageTaken,100);
 assert.equal(detail.dispels,1);
 assert.deepEqual(detail.events.map(e=>e.kind),['cast','dispel']);
 assert.equal(detail.events[1].effect,'Fixture effect');
 assert.equal(detail.healingBySpell.reduce((n,s)=>n+s.amount,0),210);
}
assert.throws(()=>logParser().consume('11/8/2026 15:00:00.000  COMBAT_LOG_VERSION,21,ADVANCED_LOG_ENABLED,1'),/not supported/);
const tmp=fs.mkdtempSync(path.join(os.tmpdir(),'my-logs-'));
let detailedImport;
try{const file=path.join(tmp,'private.lua');fs.writeFileSync(file,'keep');assert.throws(()=>writePersonalLog({fights:[]},file));assert.equal(fs.readFileSync(file,'utf8'),'keep');assert.throws(()=>writePersonalLog({fights:[{}],malformedDamageEvents:1},file));assert.equal(fs.readFileSync(file,'utf8'),'keep');writePersonalLog(sample(true),file);detailedImport=fs.readFileSync(file,'utf8');}finally{fs.rmSync(tmp,{recursive:true,force:true});}
const L=f.lauxlib.luaL_newstate();f.lualib.luaL_openlibs(L);
function run(source){if(f.lauxlib.luaL_dostring(L,f.to_luastring(source)))throw Error(f.to_jsstring(f.lua.lua_tostring(L,-1)));}
run(fs.readFileSync('tests/CombatReviewHarness.lua','utf8'));run('unpack=unpack or table.unpack;ForeverCoaching={}');
run(`local create=CreateFrame
CreateFrame=function(...)
 local frame=create(...)
 if select(1,...)=='FontString' then frame.SetPoint=function(self,...)self.anchor={...}end end
 return frame
end`);
for(const file of ['Data/SupportedDungeons.lua','Core/MyLogs.lua','UI/GuideSelectors.lua','UI/ClassicTheme.lua','UI/WarcraftLogs.lua','UI/MyLogs.lua'])run(fs.readFileSync('addons/ForeverCoaching/'+file,'utf8'));
run(detailedImport);
run(`
local fc=ForeverCoaching
local run=fc.PersonalCombatLog.runs[1]
local overall=fc:BuildReportAnalysis(run,'overall',false)
local bossName=run.segments[2].name
local old=ForeverDungeonJournal_NS
ForeverDungeonJournal_NS={DB={['Blackfathom Deeps']={bosses={{name='Journal boss',aliases={bossName}}}}},
 SetBossPortrait=function(texture,dungeon,boss) assert(dungeon=='Blackfathom Deeps' and boss.name=='Journal boss');return true end}
local options=fc:GetReviewEncounterOptions(run,{rotations={{kind='boss',name=bossName}}})
assert(#options==3 and options[1].value=='overall' and options[2].value=='trash' and options[3].label=='Journal boss')
assert(options[3].portrait({}),'Use the Journal portrait and merge equivalent encounters')
assert(#options[3].attempts==1,'Reference encounters are not player attempts')
local repeated={dungeonKey=run.dungeonKey,started=run.started,segments={run.segments[2],run.segments[1],run.segments[2]}}
local choices=fc:GetReviewEncounterOptions(repeated)
assert(#choices==3 and #choices[3].attempts==2 and choices[3].attempts[2].value=='pull:3')
assert(fc:BuildReportAnalysis(repeated,'pull:3',false,choices[3].keys).damage==200)
ForeverDungeonJournal_NS=old
local boss=fc:BuildReportAnalysis(run,options[3].value,false,options[3].keys)
local trash=fc:BuildReportAnalysis(run,'trash',false)
assert(overall.damage==300 and boss.damage==200 and trash.damage==100,'Reloaded report totals: '..tostring(overall.damage)..' / '..tostring(boss.damage)..' / '..tostring(trash.damage))
assert(boss.damageTaken==100 and boss.spells.damageTaken[1].amount==100,'The imported report keeps incoming damage and its spell')
assert(overall.damageTaken==100 and trash.damageTaken==0,'Incoming damage stays in its selected encounter')
assert(boss.dispels==1 and boss.events[2].effect=='Fixture effect' and trash.dispels==0,'The dispel belongs to the boss pull')
local reference={rotations={{kind='boss',name=bossName,start=3,['end']=8,damage={{name='Reference hit',amount=500}}}}}
fc.WarcraftLogs={GetPublicEncounterReference=function(_,spec,dungeon,scope,metric)
 assert(spec=='SHAMAN:enhancement' and dungeon=='blackfathom-deeps' and scope==options[3].value and metric=='dps')
 return reference
end}
local used,analysis=fc:ResolveOptimizationReport(nil,'SHAMAN:enhancement','blackfathom-deeps',options[3].value,'dps',options[3].keys)
assert(used==reference and analysis.damage==500,'The shared resolver uses the exact boss when the Overall reference lacks it')
reference.metric='dps';reference.difficulty=10;reference.gameVersion=7
reference.rotations[1].kill=true
reference.rotations[2]={kind='boss',name=bossName,start=10,['end']=15,kill=false,damage={{name='Wipe hit',amount=200}}}
fc.WarcraftLogs.GetVerifiedEncounterReference=function()return reference,{start=3,score=100,count=4}end
used,analysis=fc:ResolveOptimizationReport(reference,'SHAMAN:enhancement','blackfathom-deeps',options[3].value,'dps',options[3].keys)
assert(used==reference and analysis.damage==500 and analysis.verifiedStatus:find('4 comparable encounter samples',1,true),
 'A ranked boss review uses the exact scored kill and excludes other attempts')
`);
run(`
local fc=ForeverCoaching
local cases={{'DRUID','Guardian','tank'},{'HUNTER','Beast Mastery','dps'},{'MAGE','Fire','dps'},{'PALADIN','Holy','healer'},{'PRIEST','Discipline','healer'},{'ROGUE','Combat','dps'},{'SHAMAN','Enhancement','dps'},{'WARLOCK','Demonology','dps'},{'WARRIOR','Protection','tank'}}
for _,case in ipairs(cases)do
 local class,spec,role=unpack(case);UnitClass=function()return class,class end
 ForeverCoachingDB={};fc.ForeverSpellCatalog={classes={[class]={spells={['Fixture class ability']={}}}}}
 local fight={id='run-1',guid='target-fixture',dungeonKey='blackfathom-deeps',kind='run',name='Overall dungeon',difficulty=1,started=1,duration=60,kill=true,deaths=0,healing=1200,damage={{spellID=1,name='Fixture class ability',amount=6000}},casts={{spellID=1,name='Fixture class ability',count=2}}}
 local boss={id='9',guid='target-fixture',dungeonKey='blackfathom-deeps',kind='boss',duration=60,difficulty=1,damage={},casts={},kill=true}
 local trash={id='10',guid='target-fixture',dungeonKey='blackfathom-deeps',kind='trash',duration=60,difficulty=1,damage={},casts={},kill=true}
 fc.PersonalCombatLog={schema=1,runs={fight,{id='alien',guid='other-character',kind='run',duration=60,difficulty=1,damage={},casts={},kill=true}},fights={boss,trash}}
 local peer={specKey=class..':fixture',spec=spec,class=class,dungeonKey='blackfathom-deeps',difficulty=10,role=role,complete=true,kill=true,rankingScope='dungeon',performance=200,duration=60,rotations={
  {kind='trash',fullSequence=true,complete=true,steps={{name='Fixture class ability',count=4}}},
  {kind='boss',name='Fixture boss',fullSequence=true,complete=true,kill=true,steps={{name='Fixture class ability',count=6}}}}}
 fc.WarcraftLogs={PublicExamples=function()return {peer}end,GetPublicReportModel=function()return {selectedSpec=class..':fixture'}end,GetLogging=function()return false end}
 fc.MyLogs:SetFight('9')
 local model=fc.MyLogs:GetModel();assert(#model.fights==1 and model.selectedFight=='run-1' and model.reference==peer and model.difficultyNotice:find('cannot be verified',1,true),'Ignore boss and trash entries, including a stale boss selection')
 assert(not model.next and not model.good,'Cast frequency alone does not establish a rotation judgment')
 if role=='healer'then assert(model.outputHeading=='Dungeon healing and HPS' and model.yourOutput:find('20 HPS',1,true) and model.referenceOutput:find('200 HPS',1,true) and not model.yourOutput:find('DPS',1,true),'Healers compare healing and HPS, not damage')else assert(model.yourOutput:find('100 DPS',1,true) and model.referenceOutput:find('200 DPS',1,true))end
 assert(model.message:find('does not verify',1,true),'Selected spec must not be presented as recorded fact')
 fight.character='Fixture-Normal-EU';peer.player='Fixture';assert(fc.MyLogs:GetModel().missing,'Skip a reference identifiable as the same character');fight.character=nil;peer.player=nil
 local differentRole=role=='tank' and 'healer' or 'tank'
 ForeverCoachingDB.myLogs['target-fixture'].role=differentRole
 assert(fc.MyLogs:GetModel().selectedRole==role,'An old manual role selection cannot override the reference spec')
 peer.role=differentRole;assert(fc.MyLogs:GetModel().missing,'Reference must match the inferred role');peer.role=role
 peer.difficulty=2;assert(fc.MyLogs:GetModel().missing,'Reject unrelated ranking difficulties');peer.difficulty=10;fight.difficulty=2;assert(fc.MyLogs:GetModel().missing,'Do not substitute a heroic client run');fight.difficulty=1
 peer.rotations[1].fullSequence=false;assert(not fc.MyLogs:GetModel().next,'Withhold practice goals without guide-based evidence');peer.rotations[1].fullSequence=true
 fight.kill=false;assert(not fc.MyLogs:GetModel().ready and fc.MyLogs:GetModel().message:find('record a visit automatically',1,true),'Legacy boss and trash rows cannot stand in for an overall run');fight.kill=true
 fight.casts[1].count=10;assert(not fc.MyLogs:GetModel().good,'Matching the reference cast count is insufficient for praise')
 local parent=CreateFrame('Frame');parent:SetSize(800,440);parent:Show();local view=fc:BuildMyLogsPage(parent);assert(view.document and view.fightPicker and view.specPicker and view.loadLatestButton and not view.rolePicker)
 local reportTabs=view.reportControls.sectionPicker.buttons
 assert(#reportTabs==7 and reportTabs[3]:GetText()=='Cast sequence' and reportTabs[7]:GetText()=='Interrupts','My Logs has the same sections as Optimization')
 reportTabs[4]:GetScript('OnClick')()
 assert(view.reportControls.section=='damageTaken','Selecting Damage taken opens its own report section')
 local timeline=view.reportControls.timeline
 timeline:SetWidth(328)
 timeline:SetCasts({{at=5,name='Fixture ability',count=81}},0)
 local phase
 for _,widget in ipairs(TestFrames) do
  if widget.text=='During the fight' and widget.parent and widget.parent.parent==timeline then phase=widget end
 end
 assert(phase and phase.anchor[1]=='TOPLEFT' and phase.anchor[2]==timeline and phase.anchor[4]>=0,
  'Overall phase labels start inside the timeline even when there are no opener casts')
 for _,widget in ipairs(TestFrames)do assert(widget.text~='Class ability use','My Logs keeps ability-level comparisons in the practice suggestion')end
 assert(view.loadLatestButton:GetText()=='Import logs' and not view.codeInput and not view.submitImport,'The Import logs button uses the helper flow')
 assert(view.loadLatestButton:GetParent():GetParent()==view.document.content and view.loadLatestButton:GetHeight()==36,'The larger import button sits in the page body')
 assert(view.loadLatestButton:GetParent():GetHeight()>=view.loadLatestButton:GetHeight(),'The scroll frame can display the full button inside its row')
 assert(view.document.groups[1].body:GetText():find('Native recording is automatic',1,true),'Explain the automatic in-game review beside the optional import')
 assert(not view.reportCodeBox and not view.importReportButton,'The My Logs landing page does not offer report-code import')
 assert(view.model==nil and not view.fightPicker:IsShown(),'A saved run stays behind Check latest review')
 assert(view.categories.buttons[2]:GetText()=='Check latest review')
 view.categories.buttons[2]:GetScript('OnClick')()
 assert(view.model.ready and view.fightPicker:IsShown() and not view.loadLatestButton:GetParent():IsShown())
 fight.raid={name='Hyjal Summit',attempts={{name='Fixture',start=1000,['end']=2000,kill=false},
  {name='Fixture',start=3000,['end']=5000,kill=true}}}
 fight.segments={{kind='boss',name='Fixture',started=3000,duration=2,kill=true,
  damage={{spellID=1,name='Fixture class ability',amount=600}},events={{kind='cast',spellID=1,name='Fixture class ability',at=0.25}}}}
 local pick=fc.GuidePicker
 function fc:GuidePicker(p,x,y,w,choose,...)
  local widget=pick(self,p,x,y,w,choose,...)
  widget.selectTestValue=choose
  return widget
 end
 local function reviewText(start,needle)
  for i=start,#TestFrames do
   if tostring(TestFrames[i].text):find(needle,1,true) then return true end
  end
 end
 local firstRaidFrame=#TestFrames+1
 view=fc:BuildMyLogsPage(parent)
 fc.GuidePicker=pick
 assert(view.model.fight==fight and not view.model.reference)
 assert(not view.specPicker:IsShown() and view.options[1].label=='Overall' and view.options[2].label=='Trash')
 assert(#view.options==3 and view.options[3].label=='Fixture','One boss picker entry for both pulls')
 local found=false
 for i=firstRaidFrame,#TestFrames do
  local widget=TestFrames[i]
  local label=tostring(widget.text)
  assert(not label:find('Imported raid combat log',1,true) and not label:find('Optimization reference',1,true))
  assert(not label:find('Fixture • Wipe',1,true) and not label:find('Fixture • Kill',1,true),'Keep attempt details in the picker')
  if type(widget.text)=='string' and widget.text:find('2 attempts • 1 kill • 1 wipe',1,true) then found=true end
 end
 assert(found,'Imported raid attempts should appear without a public reference')
 view.sectionPicker.selectTestValue(view.options[3].value)
 assert(view.analysis.damage/view.analysis.duration==300 and view.attemptPicker:IsShown())
 view.reportControls.sectionPicker.buttons[3]:GetScript('OnClick')()
 local timeline=view.reportControls.timeline
 assert(#timeline.events==1 and math.abs(timeline.events[1].at-timeline.origin-0.25)<0.00001)
 view.attemptPicker.selectTestValue('unmatched:1')
 assert(not view.analysis and not timeline:IsShown(),'An unmatched wipe must clear the kill timeline')
 view.attemptPicker.selectTestValue('pull:1')
 assert(view.analysis.damage==600 and timeline:IsShown())
 assert(reviewText(firstRaidFrame,'No native runs saved for this character'))
 assert(reviewText(firstRaidFrame,'Next pull'))
 local oldNative=fc.NativeCombat
 fc.NativeCombat={}
 ForeverCoachingDB.nativeCombat={visits={{id=78,guid='target-fixture',name='Native fixture',periods={{id=1}}}}}
 fc.MyLogs:SetFight(fight.id)
 view.fightPicker:GetScript('OnClick')()
 assert(reviewText(firstRaidFrame,'Native • Native fixture'))
 assert(reviewText(firstRaidFrame,'choose a run marked Native'))
 fc.NativeCombat=oldNative
 ForeverCoachingDB.nativeCombat=nil
 fight.raid=nil
 fc.MyLogs:CloseReview();view.refresh()
 assert(view.model==nil and view.loadLatestButton:GetParent():IsShown(),'Closing a review restores the import landing page')
end
fc.PersonalCombatLog={};assert(not fc.MyLogs:GetModel().ready,'Clear personal data on characters without a matching import')
fc.myLogsView.refresh()
for _,widget in ipairs(TestFrames)do
 assert(widget.text~='Import review code' and widget.text~='Archon recommended' and widget.text~='Set up the desktop shortcuts once','Setup and code import stay out of My Logs even when no review is loaded')
end
ForeverCoachingDB={}
UnitClass=function()return 'Mage','MAGE' end
local f=fc.MyLogs
local dungeon,difficulty='Blackfathom Deeps',1
local clock='2026-11-29T12:00:00'
date=function()return clock end
GetInstanceInfo=function()if dungeon then return dungeon,'party',difficulty,nil,nil,nil,nil,48 end;return 'Wetlands','none',0 end
assert(not f:TrackDungeon())
dungeon=nil
assert(not f:TrackDungeon(),'Leaving before completion does not produce a reminder')
dungeon='Blackfathom Deeps'
f:TrackDungeon();f:CompleteDungeon()
assert(not f:TrackDungeon(),'Completion alone does not trigger the reminder')
clock='2026-11-29T12:10:00';dungeon=nil
local visit=f:TrackDungeon()
assert(visit and visit.name=='Blackfathom Deeps' and not f:TrackDungeon(),'Leaving a completed dungeon produces exactly one reminder')
f:SelectDungeonReview(visit)
local run={id='run-1',guid='target-fixture',dungeonKey='blackfathom-deeps',kind='run',zoneName='Blackfathom Deeps',difficulty=1,started=1,duration=60,kill=true,name='Overall dungeon',damage={},casts={},startedLocal='2026-11-29T12:01:00',endedLocal='2026-11-29T12:09:00'}
local peer={key='PublicReport0001:1:2',specKey='MAGE:fire',spec='Fire',class='MAGE',dungeonKey='blackfathom-deeps',difficulty=10,role='dps',complete=true,kill=true,rankingScope='dungeon',performance=350,duration=100,rotations={}}
local lower={specKey='MAGE:fire',spec='Fire',class='MAGE',dungeonKey='blackfathom-deeps',difficulty=10,role='dps',complete=true,kill=true,rankingScope='dungeon',performance=200,duration=100,rotations={{fullSequence=true,complete=true,start=0,['end']=5,steps={}}}}
fc.WarcraftLogs={PublicExamples=function()return {lower}end,PublicRuns=function()return {lower,peer}end,GetLiveSpecKey=function()return 'MAGE:fire'end,GetLogging=function()return false end}
fc.PersonalCombatLog={schema=1,runs={run}}
local overall=f:GetModel()
assert(overall.reference==peer and overall.referenceOutput:find('350 DPS',1,true) and overall.referenceURL:find('#fight=1&source=2',1,true))
assert(overall.referenceOutput and not overall.next,'Show the top overall score when its ability details are unavailable')
peer.rotations={{kind='boss',fullSequence=true,complete=true,kill=true,start=0,['end']=30,steps={{name='Fixture class ability',count=5}}}}
fc.ForeverSpellCatalog={classes={MAGE={spells={['Fixture class ability']={}}}}}
overall=f:GetModel()
assert(not overall.next,'The reference alone does not define the practice goal')
run.startedLocal='2026-11-28T12:01:00'
assert(not f:GetModel().ready,'Never open an earlier visit from a dungeon reminder')
f:SetFight('run-1');assert(f:GetModel().ready,'Manual selection still works for earlier visits')
local previous={id='run-0',guid=run.guid,dungeonKey=run.dungeonKey,kind='run',difficulty=10,
 started=1,duration=120,kill=true,damage={},casts={},reportRole='dps',reportSpec='Fire',reportTotal=36000}
fc.PersonalCombatLog.runs={run,previous}
run.started=2;run.difficulty=10;run.reportRole='dps';run.reportSpec='Fire';run.reportTotal=24000
assert(f:GetModel().journeyImproved and not f:GetModel().journeyBeatReference,'A higher DPS beats the older run but cannot earn the audited reference milestone without audit evidence')
peer.verifiedCount=5
assert(f:GetModel().journeyBeatReference,'Higher DPS than the matching audited reference earns the reference milestone')
previous.reportSpec='Frost'
assert(not f:GetModel().journeyImproved,'An incomparable specialization cannot earn the improvement milestone')
fc.PersonalCombatLog.runs={run}
run.started=2;run.difficulty=1;run.reportRole=nil;run.reportSpec=nil;run.reportTotal=nil;peer.verifiedCount=nil
run.deaths=2;run.damage={{amount=10000}};run.segments={{damageTaken=1000,interrupts=0,dispels=0}}
f:SetSpec('MAGE:fire')
f:GetModel()
local improved={id='run-2',guid=run.guid,dungeonKey=run.dungeonKey,kind='run',difficulty=1,
 started=3,duration=60,kill=true,damage={{amount=9000}},casts={},deaths=1,segments={{damageTaken=800,interrupts=2,dispels=1}}}
fc.PersonalCombatLog.runs={improved}
f:SetFight('run-2')
f:SetSpec('MAGE:fire')
peer.verifiedCount=5
local improvements=f:GetModel()
assert(not improvements.journeyImproved and not improvements.journeyImprovements.dps and improvements.journeyImprovements.deaths
 and improvements.journeyImprovements.damageTaken and improvements.journeyImprovements.interrupts
 and improvements.journeyImprovements.dispels,'Survival and utility improvements do not earn the milestone when DPS drops')
assert(not improvements.journeyBeatReference,'A lower local DPS does not beat the audited benchmark')
improved.damage[1].amount=24000
assert(f:GetModel().journeyImproved,'A meaningful DPS gain earns the milestone')
improved.segments[1].interrupts=0
assert(f:GetModel().journeyImproved,'Two zero interrupt counts do not establish an opportunity to improve')
improved.deaths=2
assert(f:GetModel().journeyImproved,'A tied death count does not veto a meaningful DPS gain')
assert(f:GetModel().journeyBeatReference,'A qualifying local helper import can beat the audited benchmark')
local previousAwardHandler, retroactive = fc.RecordJourneyDungeonReview, 0
fc.RecordJourneyDungeonReview=function(_,model,only)
 if only and model.journeyImproved then retroactive=retroactive+1 end
end
assert(f:CheckJourneyRunHistory() and retroactive==1,'Confirmed imported history can award retroactively')
fc.RecordJourneyDungeonReview=previousAwardHandler
run.deaths=nil;run.damage={};run.segments=nil;peer.verifiedCount=nil
fc.PersonalCombatLog.runs={run}
f:SetFight('run-1')
local reloaded=false
ReloadUI=function()reloaded=true end
fc.myLogsView.loadLatestButton:GetScript('OnClick')()
local requested,notice=f:ConsumeReviewReload()
assert(reloaded and requested and not notice and f.reviewOpen and f:GetModel().fight==run and not f:ConsumeReviewReload(),
 'An explicit import opens the usable full review even when the helper file already loaded on a previous reload')
assert(f:LoadLatestReview())
run.started=2
assert(f:ConsumeReviewReload() and f.reviewOpen,'A fresh run opens even when the helper reused a run ID')
f:CloseReview();assert(not f.reviewOpen)
assert(f:OpenLatestSavedReview() and f.reviewOpen,'Closing and checking latest never deletes the imported run')
f:CloseReview()
f:RememberCompletedDungeon(visit)
assert(not f:ConsumeReviewReload() and not f.reviewOpen,'An older import waits for the matching visit')
run.startedLocal='2026-11-29T12:01:00'
assert(f:ConsumeReviewReload() and f.reviewOpen,'The matching prepared capture opens on load without clicking Import')
assert(not f:ConsumeReviewReload(),'The completed visit is consumed exactly once')
fc.WarcraftLogs.ResolvePublicDungeon=function()return {key='blackfathom-deeps'} end
local quick
visit.pendingPulls=1
f:RememberCompletedDungeon(visit,function(capture)quick=capture end)
assert(not quick,'Wait for the final post-combat capture before opening')
f:CaptureQuickPull(visit,{started=10,ended=20,damageMeterAvailable=true,damage={{spellID=1,name='Fixture class ability',damage=150}}},
 {started=10,events={{time=1,kind='cast_succeeded',unit='player',spellID=1,spellName='Fixture class ability'}}},'Fixture boss',{[2]=45})
assert(quick and quick.quickReview and f:GetModel().fight==quick,'The completed visit produces a review without reloading')
local captured=fc:BuildReportAnalysis(quick,'overall',false)
assert(captured.damage==150 and captured.healing==45 and captured.events[1].kind=='cast','Keep readable output and cast events')
assert(captured.interrupts==nil and captured.dispels==nil,'Unrecorded combat metrics are unavailable')
assert(fc:BuildReportAnalysis(quick,'boss:fixture boss',false).damage==150,'Keep boss-scoped damage when WoW identified the encounter')
local boss={id=42,name='Fixture raid boss',difficulty=3,size=20,started=10,ended=20,spec='Enhancement',role='dps'}
local pull={started=10,ended=20,characterGUID=UnitGUID('player'),damageMeterAvailable=true,
 damage={{spellID=1,name='Fixture class ability',damage=150}}}
f:CaptureQuickRaid(boss,pull)
assert(f:GetModel().fight==quick,'A raid attempt requires a confirmed boss kill')
boss.completed=true
f:CaptureQuickRaid(boss,pull,nil,{[2]=45})
local raid=f:GetModel()
assert(raid.fight.quickReview and raid.fight.raid.encounterID==42 and not raid.reference,'Save native raid kills without claiming an unverified reference')
local raidOutput=fc:BuildReportAnalysis(raid.fight,'overall',false)
assert(raidOutput.damage==150 and raidOutput.healing==45 and raidOutput.interrupts==nil,'Native raid analysis uses only recorded data')
`);
run(fs.readFileSync('addons/ForeverCoaching/UI/CombatNotification.lua','utf8'));
run(`
local fc=ForeverCoaching
local notice=ForeverCoachingCombatNotice
local liveComplete=fc.MyLogs.CompleteDungeon
fc.MyLogs.dungeonVisit={name='Dalaran'}
fc.WarcraftLogs.ResolvePublicDungeon=function(_,name)
 if name=='Dalaran' then return {key='city-of-dalaran',finalEncounterID=3303} end
end
notice:GetScript('OnEvent')(notice,'ENCOUNTER_END',3302,'Unstable Sentinel',1,5,1)
assert(not fc.MyLogs.dungeonVisit.completed,'A non-final boss does not complete the Dalaran visit')
notice:GetScript('OnEvent')(notice,'ENCOUNTER_END',3303,'Shade of the Archmage',1,5,0)
assert(not fc.MyLogs.dungeonVisit.completed,'A wipe on the final boss does not complete the visit')
notice:GetScript('OnEvent')(notice,'ENCOUNTER_END',3303,'Shade of the Archmage',1,5,1)
assert(fc.MyLogs.dungeonVisit.completed and fc.MyLogs.CompleteDungeon==liveComplete,'A final boss kill can complete Dalaran without an LFG reward')
local visit={name='Blackfathom Deeps'}
local opened
fc.OpenMyLogs=function(_,review)opened=review end
fc.CombatReview={GetReadyNoticeEnabled=function()return true end}
local dispatch=notice:GetScript('OnEvent')
assert(not notice:IsShown())
fc.MyLogs.TrackDungeon=function()return visit end
local completed=false
fc.MyLogs.CompleteDungeon=function()completed=true end
dispatch(notice,'LFG_COMPLETION_REWARD')
assert(completed and not notice:IsShown())
dispatch(notice,'PLAYER_ENTERING_WORLD')
assert(notice:IsShown())
for _,button in ipairs(TestFrames)do
 if button.parent==notice and button.text=='Review dungeon' then button:GetScript('OnClick')() end
end
assert(opened==visit and not notice:IsShown())
fc.CombatReview.GetReadyNoticeEnabled=function()return false end
dispatch(notice,'ZONE_CHANGED_NEW_AREA')
assert(not notice:IsShown(),'Existing reminder preference silences dungeon notices')
`);
run(`
local fc=ForeverCoaching
UnitClass=function()return 'Warlock','WARLOCK' end
UnitGUID=function()return 'rotation-fixture' end
local function cast(name,at)return {kind='cast',name=name,at=at} end
local good={cast('Bane of Agony',2),cast('Curse of the Elements',3),cast('Corruption',4),cast('Shadow Bolt',8)}
local early={cast('Bane of Agony',2),cast('Curse of the Elements',3),cast('Shadow Bolt',8)}
local personal={id='rotation-run',guid='rotation-fixture',kind='run',kill=true,started=1,duration=120,difficulty=1,
 dungeonKey='city-of-dalaran',damage={{amount=12000}},casts={},segments={
 {kind='boss',kill=true,name='Arcane Anomaly',duration=45,events=good},
 {kind='boss',kill=true,name='Fel Ancient',duration=45,events=early}}}
local peer={key='fixture-peer',class='WARLOCK',spec='Affliction',specKey='WARLOCK:affliction',dungeonKey='city-of-dalaran',
 difficulty=10,role='dps',complete=true,kill=true,rankingScope='dungeon',performance=110,duration=100,totalDamage=11000,
 rotations={{kind='boss',kill=true,name='Arcane Anomaly',start=0,['end']=45,reportEvents=early}}}
fc.PersonalCombatLog={schema=1,runs={personal}}
fc.WarcraftLogs={PublicRuns=function()return {peer}end,GetLiveSpecKey=function()return 'WARLOCK:affliction'end}
local model=fc.MyLogs:GetModel()
assert(model.good:find('more total damage',1,true) and model.good:find('100.0 DPS vs 110.0 DPS',1,true),'Total damage and DPS are distinct')
assert(model.good:find('Arcane Anomaly',1,true) and model.good:find('on the same boss',1,true),'The timed opener supports a same-boss comparison')
assert(model.next:find('Fel Ancient',1,true) and model.next:find('Corruption',1,true),'Advice includes a boss and the missed opener action')
local analysis={damage=1200,healing=0,damageTaken=300,deaths=1,interrupts=0,dispels=0,duration=30,
 timelineStart=20,events={{kind='death',at=25,name='Death'}},spells={damageTaken={{name='Arcane Burst',amount=300}}}}
local function review(section,scope)
 return fc.MyLogs:GetSectionReview(model,analysis,nil,peer,scope or 'boss:arcane anomaly',nil,section)
end
assert(review('damage').good:find('Arcane Anomaly',1,true) and not review('damage').next:find('Fel Ancient',1,true),'Damage coaching stays on the selected boss')
assert(review('damage','boss:fel ancient').next:find('Corruption',1,true),'An alternate boss gets its own opener advice')
assert(review('healing').summary:find('no healer throughput goal',1,true) and not review('healing').good,'DPS healing gets neutral feedback')
assert(review('damageTaken').next:find('Arcane Burst',1,true),'Incoming damage focuses on the selected mechanic')
assert(review('deaths').next:find('0:05.0',1,true),'Deaths use time relative to the selected fight')
assert(review('interrupts').summary and not review('interrupts').next and not review('dispels').next,'Zero stops and dispels never produce negative coaching')
analysis.interrupts=1
assert(review('interrupts').good:find('successful interrupt',1,true),'Recorded interrupts earn positive credit')
fc.WarcraftLogs.PublicRuns=function()return {}end
model=fc.MyLogs:GetModel()
assert(model.missing and model.next:find('Fel Ancient',1,true) and model.rotationGuideURL:find('wowhead.com/forever',1,true),'The Wowhead baseline still works without the example')
`);
run(`
 local fc=ForeverCoaching
 local m=fc.MyLogs
 local guid=UnitGUID('player')
 local saved=ForeverCoachingDB.myLogs[guid]
 local function stage(start,owner,id)
  fc.PersonalCombatLog={schema=1,runs={{id=id or 'run-1',guid=owner or guid,kind='run',kill=true,
   started=start,duration=15,difficulty=1,damage={},casts={},segments={{casts={{name='test'}}}}}}}
  m:MigrateImports()
 end
 stage(1,'other')
 assert(#saved.imports==0)
 stage(1);stage(1);stage(1,guid,'run-42')
 assert(#saved.imports==1)
 local first=saved.imports[1]
 m:ToggleFavorite(first)
 for i=2,25 do stage(i) end
 assert(#saved.imports==21 and saved.imports[21]==first)
 assert(first.segments[1].casts[1].name=='test')
 local ids={}
 for _,r in ipairs(saved.imports) do assert(not ids[r.id]);ids[r.id]=true end
 m:DeleteRecording(first);stage(1)
 assert(#saved.imports==20 and not saved.imports[20].favorite)
`);
f.lua.lua_close(L);
console.log('PASS: local version-22 standard/advanced combat parsing, owner isolation, overkill/duplicate prevention, boss/trash segmentation, effective healing, safe delivery, nine-class comparisons, context/spec disclosure, coaching and real My Logs UI. Synthetic fixtures only.');
