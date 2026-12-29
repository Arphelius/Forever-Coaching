ForeverCoaching={}
local FC=ForeverCoaching
UnitClass=function()return 'Shaman','SHAMAN' end
dofile('addons/ForeverCoaching/Core/MyLogs.lua')
dofile('addons/ForeverCoaching/UI/WarcraftLogs.lua')
dofile('addons/ForeverCoaching/UI/MyLogs.lua')
local name='Kathris the Haunted'
local function pull(start,kill,total,kind)
 return {name=name,kind=kind or 'boss',started=start,duration=10,kill=kill,damage={{name='Shock',spellID=1,amount=total}},
 events={{at=1,kind='cast',name='Shock',spellID=1}}}
end
local run={started=1000,duration=100,raid={name='Hyjal Summit',attempts={
 {id=31,name=name,start=12000,['end']=22000,kill=false},
 {id=31,name=name,start=24000,['end']=34000,kill=false},
 {id=31,name=name,start=40000,['end']=50000,kill=true}}},
 segments={pull(1000,false,50,'trash'),pull(12000,false,100),pull(40000,true,300)}}
local options=FC:GetReviewEncounterOptions(run)
assert(#options==3 and options[3].value=='pull:3')
local attempts=options[3].attempts
assert(#attempts==3 and attempts[2].value=='unmatched:2')
assert(not FC:BuildReportAnalysis(run,attempts[2].value,false))
local win=FC:BuildReportAnalysis(run,attempts[3].value,false)
assert(win.damage==300 and win.duration==10 and win.events[1].at-win.timelineStart==1)
assert(FC:BuildReportAnalysis(run,attempts[1].value,false).damage==100)
assert(FC:BuildReportAnalysis(run,'trash',false).damage==50)
assert(FC:BuildReportAnalysis(run,'overall',false).duration==100)
assert(FC.MyLogs:ExportReview(run,win,name,3):find('"attempt":3',1,true))
run.segments[4]=run.segments[3]
assert(FC:GetReviewEncounterOptions(run)[3].value=='unmatched:3')
assert(#FC:GetReviewEncounterOptions({raid={name=name}})==1)
for _,row in ipairs({
 {3337,'Bandalar, Summit Guardian','Bandalar'},
 {3340,'Sylvestris and Stormwraith','Sylvestris Dusksong'},
 {3341,'Priestess of the Eclipse','Anara Chillwind'},
 {3342,"The Restoration of Ala'ro",'Elder Minderel'},
}) do
 local boss={name=row[3]}
 ForeverDungeonJournal_NS={DB={['Hyjal Summit']={bosses={boss}}},
  SetBossPortrait=function(_,zone,entry) return zone=='Hyjal Summit' and entry==boss end}
 local option=FC:GetReviewEncounterOptions({raid={name='Hyjal Summit',attempts={{id=row[1],name=row[2]}}}})[3]
 assert(option.portrait and option.portrait({}) and option.label==row[2])
end
print('Imported raid attempts passed')
