local FC=ForeverCoaching
local M={};FC.MyLogs=M
local function normal(value)return tostring(value or ''):lower():gsub('[^%w]','')end
local function plain(value)return tostring(value or ''):gsub('|','||')end
local function finite(value)return type(value)=='number' and value==value and value>-math.huge and value<math.huge end
local function state()
 ForeverCoachingDB=ForeverCoachingDB or {};ForeverCoachingDB.myLogs=ForeverCoachingDB.myLogs or {};local guid=UnitGUID('player')
 if (issecretvalue and issecretvalue(guid)) or not guid then return {},nil end
 ForeverCoachingDB.myLogs[guid]=ForeverCoachingDB.myLogs[guid] or {};return ForeverCoachingDB.myLogs[guid],guid
end
local function role(class,spec)
 local s=normal(spec)
 if s=='restoration' or s=='holy' or class=='PRIEST' and s=='discipline'then return 'healer'end
 if s=='protection' or s=='guardian'then return 'tank'end
 return 'dps'
end
local function amount(value)if value>=1000000 then return string.format('%.1fm',value/1000000)elseif value>=1000 then return string.format('%.1fk',value/1000)end;return string.format('%.0f',value)end
local function decodeField(text)
 if not text or text:gsub('%%%x%x',''):find('%%')then return nil end
 local value=text:gsub('%%(%x%x)',function(hex)return string.char(tonumber(hex,16))end)
 if #value>100 or value:find('[%c|]')then return nil end
 return value
end
local function numberField(value,minimum,maximum,integer)
 local n=tonumber(value)
 if finite(n) and n>=minimum and n<=maximum and (not integer or n%1==0)then return n end
end
local function nativeVisits(guid)
 local db=ForeverCoachingDB and ForeverCoachingDB.nativeCombat
 local runs,periods={},{}
 if not guid or not db or not FC.NativeCombat then return runs,periods end
 local active={}
 for _,rows in ipairs({db.encounters or {},db.sessions or {}}) do
  for _,row in ipairs(rows) do if row.guid==guid and row.visitID then active[row.visitID]=true end end
 end
 for _,bucket in ipairs({db.visits or {},db.raidVisits or {}}) do
  for _,visit in ipairs(bucket) do
   if visit.guid==guid and (#visit.periods>0 or active[visit.id] or visit.recoveredLog
    or next(visit.savedMeters or {}) or next(visit.bossSessions or {}) or next(visit.savedEncounters or {})) then
    local source=FC.WarcraftLogs
    local dungeon=visit.kind~='raid' and source and source.ResolvePublicDungeon and source:ResolvePublicDungeon(visit.name)
    local run={guid=guid,id='native:'..visit.id,native=true,visit=visit,aliases={},quickParts={},
     started=(visit.enteredAt or 0)*1000.0,dungeonKey=dungeon and dungeon.key,zoneName=visit.name}
    if visit.kind=='party' and visit.difficulty==0 and visit.enteredAt then
     for _,other in ipairs(db.visits or {}) do
      if other.guid==guid and other.instanceID==visit.instanceID and (other.difficulty or 0)>0
       and other.enteredAt and other.enteredAt>=visit.enteredAt and other.enteredAt-visit.enteredAt<=30 then
       run.entryFragment=true
       break
      end
     end
    end
    runs[#runs+1]=run
    for _,p in ipairs(visit.periods) do if p.id then periods[p.id]=run end end
   end
  end
 end
 return runs,periods
end

-- Legacy raid summaries were saved per pull. Require the exact encounter,
-- pull offset and length before reusing a timeline from the older recorder.
local function raidPeriod(quick,part,periods)
 if not quick.raid or not finite(quick.started) or not finite(part.started) or not finite(part.duration) then return end
 local db=ForeverCoachingDB.nativeCombat
 local offset=(part.started-quick.started)/1000
 for _,e in ipairs(db.encounters or {}) do
  if e.guid==quick.guid and e.id==quick.raid.encounterID and e.difficulty==quick.raid.difficulty
   and e.start and e.finish and e.recordedAt and math.abs(e.recordedAt-quick.started/1000)<2
   and finite(quick.duration) and math.abs(e.finish-e.start-quick.duration)<.001 then
   for _,visit in ipairs(db.raidVisits or {}) do
    if visit.id==e.visitID and visit.guid==quick.guid then
     for _,p in ipairs(visit.periods) do
      local d=p.diagnostic
      if periods[p.id] and d and d.start and d.finish and math.abs(d.start-e.start-offset)<.001
       and math.abs(d.finish-d.start-part.duration)<.001 then
       for _,key in ipairs(p.encounterKeys or {}) do if key==e.key then return p.id end end
      end
     end
    end
   end
  end
 end
end

local function sameCapture(run,periods)
 if not next(periods) then return end
 local match,parts=nil,{}
 for _,part in ipairs(run.segments or {}) do
  local id=part.nativePeriodID or raidPeriod(run,part,periods)
  local current=periods[id]
  if not current or match and match~=current then return end
  match=current
  parts[id]=part
 end
 if match then
  match.aliases[run.id]=true
  for id,part in pairs(parts) do match.quickParts[id]=part end
 end
 return match
end

function M:OpenNativeReview()
 local saved,guid=state()
 if saved.dungeonReview or self.reviewOpen then return end
 local latest
 for _,run in ipairs(nativeVisits(guid)) do
  if not latest or run.started>latest.started or run.started==latest.started and run.visit.id>latest.visit.id then latest=run end
 end
 if latest then
  saved.fight=latest.id
  self.reviewOpen=true
 end
end

local function importKey(run)
 return table.concat({run.id,run.dungeonKey or '',tostring(run.started or ''),run.startedLocal or '',tostring(run.duration)},':')
end
local function trim(rows,limit)
 local count=0
 for i,row in ipairs(rows) do
  if not row.favorite then
   count=count+1
   if count>limit then return table.remove(rows,i) end
  end
 end
end

local function validImport(run,guid)
 return type(run)=='table' and run.guid==guid and run.kind=='run' and run.kill and type(run.id)=='string'
  and finite(run.duration) and run.duration>0 and finite(run.difficulty) and type(run.damage)=='table'
  and type(run.casts)=='table' and (not run.startedLocal or type(run.startedLocal)=='string')
  and (not run.dungeonKey or type(run.dungeonKey)=='string')
end

-- The helper reuses run numbers across files. Keep the original identity
-- separate from the unique picker ID. Store only runs, never the fights index.
function M:MigrateImports()
 local saved,guid=state()
 local catalog=FC.PersonalCombatLog
 if not guid or not catalog or catalog.schema~=1 or type(catalog.runs)~='table' then return end
 local rows=saved.imports or {}
 local known,ids={},{}
 for _,row in ipairs(rows) do known[row.importIdentity]=row;ids[row.id]=true end
 for _,run in ipairs(catalog.runs) do
  if validImport(run,guid) then
   -- A different file can assign a different zone serial to the same visit.
   local key=finite(run.started) and table.concat({run.dungeonKey or '',run.difficulty,run.started,run.duration},':')
    or importKey(run)
   if not known[key] and not (saved.removedImports or {})[key] then
    local id=run.id
    if ids[id] then id='import:'..key end
    run.id=id;run.importIdentity=key
    ids[id]=true;known[key]=run
    rows[#rows+1]=run
   end
  end
 end
 saved.imports=rows
 table.sort(rows,function(a,b)return (tonumber(a.started) or 0)>(tonumber(b.started) or 0) end)
 saved.removedImports=saved.removedImports or {}
 while true do
  local expired=trim(rows,20)
  if not expired then break end
  saved.removedImports[expired.importIdentity]=true
 end
 -- Release duplicate fight data after login. The file remains private staging.
 FC.PersonalCombatLog={}
end

local function manage(run,remove)
 local saved,guid=state()
 if not guid or not run or run.guid~=guid then return end
 local target=run.visit or run
 local favorite=not target.favorite
 local function update(rows,match)
  for i=#rows,1,-1 do
   local row=rows[i]
   if row.guid==guid and match(row) then
    if remove then table.remove(rows,i) else row.favorite=favorite or nil end
   end
  end
 end
 if run.native then
  local db=ForeverCoachingDB.nativeCombat
  if remove and FC.NativeCombat.visit==target then return false,'Leave the instance before deleting this visit.' end
  for _,rows in ipairs({db.visits or {},db.raidVisits or {},db.sessions or {},db.records or {},db.encounters or {}}) do
   update(rows,function(row)
    return row==target or row.visitID==target.id or row.meterContext and row.meterContext.visitID==target.id
   end)
  end
  update(saved.quickRuns or {},function(row)return run.aliases[row.id] end)
 else
  for _,rows in ipairs({saved.imports or {},saved.quickRuns or {},saved.archonRuns or {}}) do
   update(rows,function(row)return row==run end)
  end
  if remove and run.importIdentity then saved.removedImports[run.importIdentity]=true end
 end
 if remove then saved.fight=nil;saved.dungeonReview=nil end
 return true
end
function M:ToggleFavorite(run)return manage(run,false)end
function M:DeleteRecording(run)return manage(run,true)end

local function availableRuns(saved,guid,withNative)
 local catalog=FC.PersonalCombatLog
 local runs={}
 if not guid then return runs end
 local imported={}
 local function addImport(run)
  local id=importKey(run)
  if imported[id] then return end
  imported[id]=true
  runs[#runs+1]=run
 end
 for _,run in ipairs(saved.archonRuns or {})do if run.guid==guid then addImport(run) end end
 for _,run in ipairs(saved.imports or {}) do if run.guid==guid then addImport(run) end end
 local periods={}
 if withNative then
  local visits
  visits,periods=nativeVisits(guid)
  for _,run in ipairs(visits) do runs[#runs+1]=run end
 end
 for _,run in ipairs(saved.quickRuns or {})do
  if run.guid==guid and not sameCapture(run,periods) then runs[#runs+1]=run end
 end
 if catalog and catalog.schema==1 and type(catalog.runs)=='table' then
  for _,run in ipairs(catalog.runs)do
   if validImport(run,guid) then
    addImport(run)
   end
  end
 end
 table.sort(runs,function(a,b)
  local left,right=finite(a.started) and a.started or 0,finite(b.started) and b.started or 0
  if left==right then return a.id<b.id end
  return left>right
 end)
 return runs
end
function M:GetCompletedDungeonKeys()
 local saved,guid=state()
 local completed={}
 for _,run in ipairs(availableRuns(saved,guid)) do
  if run.kind=='run' and run.kill==true and not run.raid and type(run.dungeonKey)=='string'
   and (run.quickReview or type(run.startedLocal)=='string' and type(run.endedLocal)=='string') then
   completed[run.dungeonKey]=true
  end
 end
 return completed
end
local function matchesVisit(fight,visit)
 local sameZone=normal(fight.zoneName)==normal(visit.name)
 local source=FC.WarcraftLogs
 if not sameZone and source and source.ResolvePublicDungeon then
  local dungeon=source:ResolvePublicDungeon(visit.name)
  sameZone=dungeon and dungeon.key==fight.dungeonKey
 end
 return not fight.quickReview and fight.kind=='run' and fight.difficulty==visit.difficulty and sameZone
  and type(fight.startedLocal)=='string' and type(fight.endedLocal)=='string'
  and fight.startedLocal>=visit.entered and fight.endedLocal<=visit.exited
end

function M:ImportReport(text)
 if UnitAffectingCombat then
  local combat=UnitAffectingCombat('player')
  if issecretvalue and issecretvalue(combat) or combat then return false,'Import reports after combat.' end
 end
 if type(text)~='string' or #text>16000 then return false,'This review code exceeds the import limit.' end
 local parts={}
 for field in (text:match('^%s*(.-)%s*$')..'|'):gmatch('(.-)|')do parts[#parts+1]=field end
 local raid=parts[1]=='FCRUN2'
 local metadataFields=raid and 21 or 14
 if (not raid and parts[1]~='FCRUN1') or #parts<metadataFields or #parts>metadataFields+150 then return false,'Paste the review code generated by the report importer.' end
 local code,character,realm,reportedClass,spec,dungeon=parts[2],decodeField(parts[5]),decodeField(parts[6]),parts[7],decodeField(parts[8]),parts[9]
 local fight=numberField(parts[3],1,1000000,true)
 local actor=numberField(parts[4],1,1000000,true)
 local started=numberField(parts[10],1,1000000000000000,true)
 local duration=numberField(parts[11],1,86400000,true)
 local recordedRole,total,deaths=parts[12],numberField(parts[13],0,1e15),numberField(parts[14],0,100000,true)
 local recognized
 for _,entry in ipairs(FC.SupportedDungeons or {})do if dungeon==entry.key then recognized=true;break end end
 local raidInfo
 if raid then
  local zone=numberField(parts[15],1,1000000,true)
  local boss=numberField(parts[16],1,1000000,true)
  local difficulty=numberField(parts[17],1,1000,true)
  local mode=numberField(parts[18],0,1000,true)
  local size=numberField(parts[19],1,100,true)
  local version=numberField(parts[20],1,1000000,true)
  local name=decodeField(parts[21])
  recognized=zone and dungeon=='raid-'..zone and boss and difficulty and mode and size and version and name and name~=''
  if recognized then raidInfo={zoneID=zone,encounterID=boss,difficulty=difficulty,hardMode=mode,size=size,gameVersion=version,name=name} end
 end
 if #code~=16 or not code:match('^%w+$') or not fight or not actor or not started or not duration or not total or not deaths or not recognized
  or not spec or normal(spec)=='' or not character or character=='' or realm==nil or not ({dps=true,healer=true,tank=true})[recordedRole]then return false,'The review code contains invalid run data.' end
 local player=UnitName('player');local _,class=UnitClass('player')
 if issecretvalue and (issecretvalue(player) or issecretvalue(class)) then return false,'Character identity is unavailable.' end
 if not player or player:lower()~=character:lower() or reportedClass~=class then return false,'Choose the report player matching your current character.' end
 local saved,guid=state();if not guid then return false,'Character identity is unavailable.' end
 local casts={}
 for i=metadataFields+1,#parts do
  local amount,name=parts[i]:match('^(%d+):(.+)$')
  local count=numberField(amount,1,1000000,true);name=decodeField(name)
  if not count or not name or normal(name)=='' then return false,'The review code contains invalid ability data.' end
  casts[#casts+1]={name=name,count=count}
 end
 local id=code..':'..fight..':'..actor
 local reports=saved.archonRuns or {}
 local favorite
 for i=#reports,1,-1 do
  if reports[i].id==id then favorite=reports[i].favorite;table.remove(reports,i) end
 end
 table.insert(reports,1,{id=id,favorite=favorite,guid=guid,character=character,dungeonKey=dungeon,kind='run',name='Warcraft Logs run',
  started=started,duration=duration/1000,difficulty=10,kill=true,damage={},casts=casts,deaths=deaths,
  reportSpec=spec,reportRole=recordedRole,reportTotal=total,raid=raidInfo})
 trim(reports,10)
 saved.archonRuns=reports;saved.fight=id;saved.dungeonReview=nil
 self:CheckJourneyRunHistory()
 self.reviewOpen=true
 if FC.myLogsView and FC.myLogsView.parent:IsVisible() then FC.myLogsView.refresh() end
 return true,'Report imported.'
end
function M:SetFight(key)local s=state();s.fight=key;s.dungeonReview=nil;if FC.myLogsView then FC.myLogsView.refresh()end end
function M:SetSpec(key)
 local saved,guid=state()
 saved.spec=key
 for _,run in ipairs(availableRuns(saved,guid)) do
  if run.id==saved.fight and not run.reportRole and not run.quickReview then
   saved.journeyRunSpecs=saved.journeyRunSpecs or {}
   saved.journeyRunSpecs[importKey(run)]=key
   break
  end
 end
 self:CheckJourneyRunHistory()
 if FC.myLogsView then FC.myLogsView.refresh() end
end
function M:SelectDungeonReview(visit)
 local saved=state();saved.dungeonReview=visit;saved.fight=nil
 if visit then saved.spec=visit.spec end
 self:CloseReview()
end
function M:CloseReview()
 self.reviewOpen=nil
end
local function completeQuickReview(visit)
 local ready=visit.quickReady
 if not ready or (visit.pendingPulls or 0)>0 then return end
 visit.quickReady=nil
 local source=FC.WarcraftLogs
 local dungeon=source and source.ResolvePublicDungeon and source:ResolvePublicDungeon(visit.name,visit.name)
 local parts=visit.pulls or {}
 local saved,guid=state()
 if not dungeon or not guid or #parts==0 then ready();return end
 table.sort(parts,function(a,b)return a.started<b.started end)
 local first=parts[1].started
 local finished=parts[#parts].started+parts[#parts].duration
 local started=math.floor(((time and time() or 0)-(GetTime()-first))*1000)
 local id='quick-'..started
 for _,part in ipairs(parts) do part.started=started+(part.started-first)*1000 end
 local run={id=id,guid=guid,character=UnitName('player'),dungeonKey=dungeon.key,kind='run',
  name='In-game review',started=started,duration=finished-first,difficulty=visit.difficulty,
  kill=true,damage={},casts={},segments=parts,quickReview=true}
 saved.quickRuns=saved.quickRuns or {}
 table.insert(saved.quickRuns,1,run)
 trim(saved.quickRuns,10)
 saved.fight=id;saved.dungeonReview=nil
 if visit.spec then saved.spec=visit.spec end
 ready(run)
end
function M:RememberCompletedDungeon(visit,ready)
 local saved=state()
 saved.pendingVisit={name=visit.name,difficulty=visit.difficulty,entered=visit.entered,exited=visit.exited,spec=visit.spec}
 visit.quickReady=ready
 completeQuickReview(visit)
end
local function quickPull(session,timeline,boss,healing,spellName)
 local part={kind=boss and 'boss' or 'combat',name=boss or 'Combat',
  started=session.started,duration=session.ended-session.started}
 if session.damageMeterAvailable then
  part.damage={}
  for _,row in pairs(session.damage)do
   if row.damage>0 then part.damage[#part.damage+1]={spellID=row.spellID,name=row.name,amount=row.damage} end
  end
 end
 if healing then
  part.healing=0;part.healingBySpell={}
  for id,amount in pairs(healing)do
   part.healing=part.healing+amount
   part.healingBySpell[#part.healingBySpell+1]={spellID=id,name=spellName and spellName(id) or 'Spell '..id,amount=amount}
  end
 end
 if timeline and math.abs(timeline.started-session.started)<=1
  and (not session.characterGUID or timeline.character==session.characterGUID) then
  part.events={}
  part.nativePeriodID=timeline.nativePeriodID
  if not timeline.truncated and not (timeline.missing and timeline.missing.events) then part.deaths=0 end
  for _,event in ipairs(timeline.events) do
   local at=event.time+timeline.started-session.started
   if event.unit=='player' and at>=0 and at<=part.duration then
    if event.kind=='cast_succeeded' and event.spellID and event.spellName then
     part.events[#part.events+1]={kind='cast',at=at,spellID=event.spellID,name=event.spellName}
    elseif event.kind=='death' then
     if part.deaths then part.deaths=part.deaths+1 end
     part.events[#part.events+1]={kind='death',at=at,name='Player death'}
    end
   end
  end
 end
 return part
end
function M:CaptureQuickPull(visit,session,timeline,boss,healing,spellName)
 local part=quickPull(session,timeline,boss,healing,spellName)
 if part.duration>0 then
  visit.pulls=visit.pulls or {}
  visit.pulls[#visit.pulls+1]=part
 end
 visit.pendingPulls=math.max(0,(visit.pendingPulls or 1)-1)
 completeQuickReview(visit)
end
function M:CaptureQuickRaid(encounter,session,timeline,healing,spellName)
 local saved,guid=state()
 if not guid or not encounter.completed or session.characterGUID~=guid then return end
 local duration=encounter.ended-encounter.started
 if duration<=0 then return end
 local part=quickPull(session,timeline,encounter.name,healing,spellName)
 local started=math.floor(((time and time() or 0)-(GetTime()-encounter.started))*1000)
 part.started=started+(session.started-encounter.started)*1000
 local id='quick-raid-'..encounter.id..'-'..started
 saved.quickRuns=saved.quickRuns or {}
 for _,run in ipairs(saved.quickRuns) do if run.id==id then return end end
 table.insert(saved.quickRuns,1,{id=id,guid=guid,dungeonKey='raid-local',kind='run',
  name=encounter.name,started=started,duration=duration,difficulty=encounter.difficulty,
  kill=true,casts={},segments={part},quickReview=true,
  raid={name=encounter.name,encounterID=encounter.id,difficulty=encounter.difficulty,size=encounter.size},
  reportSpec=encounter.spec,reportRole=encounter.role})
 trim(saved.quickRuns,10)
 saved.fight=id;saved.dungeonReview=nil
end
function M:OpenLatestSavedReview(dungeon)
 local saved,guid=state()
 local latest
 for _,run in ipairs(availableRuns(saved,guid,true)) do
  if not dungeon or run.dungeonKey==dungeon then latest=run;break end
 end
 if not latest then
  self:CloseReview()
  return false,dungeon and 'No saved review for this dungeon.' or 'No saved review yet. Play a dungeon or raid, then return to My Logs.'
 end
 saved.fight=latest.id;saved.dungeonReview=nil
 self.reviewOpen=true
 return true
end
function M:LoadLatestReview()
 local saved,guid=state()
 if not guid or not ReloadUI then return false,'Reload is unavailable.' end
 if UnitAffectingCombat then
  local combat=UnitAffectingCombat('player')
  if issecretvalue and issecretvalue(combat) or combat then return false,'Load your review after combat.' end
 end
 local seen={}
 for _,run in ipairs(availableRuns(saved,guid)) do seen[importKey(run)]=true end
 saved.openAfterReload={seen=seen}
 ReloadUI()
 return true
end
function M:ConsumeReviewReload()
 local saved,guid=state()
 local request=saved.openAfterReload
 if not request then
  local visit=saved.pendingVisit
  if not visit then return false end
  for _,run in ipairs(availableRuns(saved,guid)) do
   if matchesVisit(run,visit) then
    saved.pendingVisit=nil;saved.dungeonReview=nil;saved.fight=run.id
    if visit.spec then saved.spec=visit.spec end
    self.reviewOpen=true
    return true
   end
  end
  return false
 end
 saved.openAfterReload=nil
 local seen=type(request)=='table' and request.seen or {}
 self:CloseReview()
 local latest,newRun
 for _,run in ipairs(availableRuns(saved,guid)) do
  if not run.quickReview and (not saved.dungeonReview or matchesVisit(run,saved.dungeonReview)) then
   latest=latest or run
   if not seen[importKey(run)] then newRun=run;break end
  end
 end
 local run=newRun or latest
 if run then
  saved.fight=run.id;saved.dungeonReview=nil
  if saved.pendingVisit and matchesVisit(run,saved.pendingVisit) then
   if saved.pendingVisit.spec then saved.spec=saved.pendingVisit.spec end
   saved.pendingVisit=nil
  end
  self.reviewOpen=true
  return true
 end
 return true,'No prepared combat log matches this review. Check Watch My Logs, then try Import logs again.'
end
function M:TrackDungeon()
 if not GetInstanceInfo or not date then return end
 local name,kind,difficulty,_,_,_,_,id,_,_,_,server=GetInstanceInfo()
 if issecretvalue and (issecretvalue(name) or issecretvalue(kind) or issecretvalue(difficulty) or issecretvalue(id) or issecretvalue(server)) then return end
 if type(kind)~='string' then return end
 local now=date('%Y-%m-%dT%H:%M:%S')
 local previous=self.dungeonVisit
 if kind=='party' then
  if not name or not id then return end
  if previous and previous.id==id and previous.server==server then return end
  self.dungeonVisit={name=name,id=id,server=server,difficulty=difficulty,entered=now}
 else
  self.dungeonVisit=nil
 end
 if previous and previous.completed then
  previous.exited=now
  return previous
 end
end
function M:CompleteDungeon(encounterID)
 local visit,source=self.dungeonVisit,FC.WarcraftLogs
 if not visit then return end
 if encounterID then
  local dungeon=source and source.ResolvePublicDungeon and source:ResolvePublicDungeon(visit.name)
  if not dungeon or dungeon.finalEncounterID~=encounterID then return end
 end
 visit.completed=true
 if source and source.GetLiveSpecKey then visit.spec=source:GetLiveSpecKey() end
end
local function afflictionOpeners(parts, public, bossKeys, pull)
 local results={}
 for index,part in ipairs(parts or {}) do
  local events=public and part.reportEvents or not public and part.events
  local duration=public and finite(part.start) and finite(part['end']) and part['end']-part.start or part.duration
  if part.kind=='boss' and part.kill and (not bossKeys or bossKeys[normal(part.name)]) and (not pull or index==pull)
   and finite(duration) and duration>=15 and events then
   local bane,curse,corruption
   for _,event in ipairs(events) do
    if event.kind=='cast' and finite(event.at) and event.at>=0 then
     local name=normal(event.name)
     if name=='baneofagony' or name=='baneofdoom' or name=='curseofagony' or name=='curseofdoom' then bane=true
     elseif name:match('^curseof') then curse=true
     elseif name=='corruption' then corruption=true
     elseif name=='wrack' or (name=='shadowbolt' and (event.at>4 or bane or curse or corruption)) then
      local missing={}
      if not bane then missing[#missing+1]='your Bane' end
      if not curse then missing[#missing+1]='your Curse' end
      if not corruption then missing[#missing+1]='Corruption' end
      results[#results+1]={name=part.name,key=normal(part.name),at=event.at,spell=event.name,missing=missing}
      break
     end
    end
   end
  end
 end
 return results
end

local function reviewRotation(model,class,run,scope,keys)
 local guides=FC.GuideSources
 for tree,spec in ipairs(guides and guides.specs and guides.specs[class] or {}) do
  if normal(spec[1])==normal(model.specName) then
   local guide=guides:ForSpec(class,tree,model.selectedRole)
   model.rotationGuideURL=guide.url:gsub('overview%-pve%-','rotation-cooldowns-pve-')
   break
  end
 end
 local positives={}
 if model.outputComparison then positives[#positives+1]=model.outputComparison end
 if class=='WARLOCK' and normal(model.specName)=='affliction' then
  model.rotationGuideURL=model.rotationGuideURL or 'https://www.wowhead.com/forever/guide/classes/warlock/affliction/rotation-cooldowns-pve-dps'
  local pull=scope and tonumber(scope:match('^pull:(%d+)$'))
  local bossKeys
  if scope and scope:sub(1,5)=='boss:' then
   bossKeys={[normal(scope:sub(6))]=true}
   for key in pairs(keys or {}) do bossKeys[normal(key)]=true end
  end
  local referenceByBoss={}
  for _,result in ipairs(afflictionOpeners(model.reference and model.reference.rotations,true,bossKeys)) do
   referenceByBoss[result.key]=result
  end
  local best,improve,better
  local parts=scope=='trash' and {} or run.segments
  for _,result in ipairs(afflictionOpeners(parts,false,bossKeys,pull)) do
   if #result.missing==0 then
    best=best or result
    local peer=referenceByBoss[result.key]
    if peer and #peer.missing>0 then better=better or result end
   else
    improve=improve or result
   end
  end
  if better or best then
   local pull=better or best
   positives[#positives+1]=string.format('%s: The log shows your Bane, Curse, and Corruption before %s at %.1fs. %s',
    plain(pull.name),plain(pull.spell),pull.at,better and 'The example did not record all three before its filler on the same boss.' or 'That matches the guide’s opener priority.')
  end
  if improve then
   model.next=string.format('%s: At %.1fs you cast %s. The log shows no earlier cast of %s. On the next similar pull, apply those effects before your filler when the target will live long enough.',
    plain(improve.name),improve.at,plain(improve.spell),table.concat(improve.missing,', '))
  elseif best then
   model.next='Keep your Bane, Curse, and Corruption ahead of filler. Use the guide to check refresh timing. Cast events alone do not measure debuff uptime.'
  end
 end
 model.good=#positives>0 and table.concat(positives,'\n\n') or nil
 if not model.next and model.rotationGuideURL then
  model.next='Use the Wowhead Forever priorities for your build. This review has insufficient evidence for a specific rotation correction.'
 end
end

local sectionMetrics={damage='damage',healing='healing',damageTaken='damage taken',
 deaths='deaths',interrupts='interrupts',dispels='dispels'}

local function eventDetail(analysis,kind)
 for _,event in ipairs(analysis.events or {}) do
  if event.kind==kind and finite(event.at) then
   local since=math.max(0,event.at-(analysis.timelineStart or 0))
   local time=string.format('%d:%04.1f',math.floor(since/60),since%60)
   local detail=event.effect or event.name
   return detail and detail~='' and time..' · '..plain(detail) or time
  end
 end
end

function M:GetSectionReview(model,analysis,reference,referenceRun,scope,keys,section)
 local review={}
 local metric=sectionMetrics[section]
 if not analysis or (metric and not finite(analysis[section])) then
  review.summary='There is no recorded '..(metric or 'cast sequence')..' data for this selection.'
  return review
 end
 local value=analysis[section]
 if section=='damage' or section=='healing' then
  local rateLabel=section=='damage' and 'DPS' or 'HPS'
  local rate=analysis.duration>0 and value/analysis.duration
  local peer=reference and reference[section]
  local peerRate=finite(peer) and reference.duration>0 and peer/reference.duration
  review.summary=amount(value)..' '..metric..(rate and string.format(' / %.1f %s',rate,rateLabel) or '')..' recorded.'
  if finite(peer) then
   review.summary=review.summary..' The example recorded '..amount(peer)..(peerRate and string.format(' / %.1f %s',peerRate,rateLabel) or '')..'.'
   if value>peer then review.good='You recorded more total '..metric..' than the matching example.' end
   if rate and peerRate and rate>peerRate then
    local higher=string.format('Your recorded %s was higher (%.1f vs %.1f).',rateLabel,rate,peerRate)
    review.good=review.good and review.good..' '..higher or higher
   end
  end
  if section=='healing' then
   if model.selectedRole=='healer' then
    review.next='Check healing timing against incoming damage and your assignment. Healing totals also depend on how much damage the group took.'
   else
    review.summary=review.summary..' Your selected role has no healer throughput goal.'
   end
  end
 elseif section=='damageTaken' then
  local largest
  for _,spell in ipairs(analysis.spells and analysis.spells.damageTaken or {}) do
   if finite(spell.amount) and (not largest or spell.amount>largest.amount) then largest=spell end
  end
  review.summary=amount(value)..' damage taken in this selection.'
  if value==0 then review.good='You took no recorded damage in this selection.' end
  if largest and largest.amount>0 then
   review.next=plain(largest.name)..' accounted for '..amount(largest.amount)..' damage. Check the encounter mechanic and decide whether positioning, mitigation, or a defensive applies.'
  end
 elseif section=='deaths' then
  if value==0 then review.summary='No deaths were recorded in this selection.'
  else
   local death=eventDetail(analysis,'death')
   review.summary=string.format('%d %s recorded.',value,value==1 and 'death' or 'deaths')
   review.next=(death and 'First recorded death at '..death..'. ' or '')..'Check the incoming damage and mechanics leading up to the death.'
  end
 elseif section=='interrupts' or section=='dispels' then
  if value>0 then
   local event=eventDetail(analysis,section=='interrupts' and 'interrupt' or 'dispel')
   review.good=string.format('You recorded %d successful %s.',value,value==1 and metric:sub(1,-2) or metric)
   if event then review.summary='First recorded action at '..event..'.' end
  else
   review.summary='No '..metric..' recorded. This report does not establish which actions your build had available or which casts were assigned to you.'
  end
 end
 if section=='damage' or section=='cast' then
  local _,class=UnitClass('player')
  local rotation={specName=model.specName,selectedRole=model.selectedRole,reference=referenceRun}
  reviewRotation(rotation,class,model.fight,scope,keys)
  review.rotationGuideURL=rotation.rotationGuideURL
  if rotation.good then review.good=review.good and review.good..'\n\n'..rotation.good or rotation.good end
  review.next=rotation.next
  if section=='cast' and not review.good and not review.next then review.summary='No guide-based cast judgment is available for this selection.' end
 end
 if scope=='overall' and model.journeyImprovements then
  local field=section=='damage' and 'dps' or section=='healing' and 'hps' or section
  local improvement=model.journeyImprovements[field]
  if section=='healing' then improvement=improvement or model.journeyImprovements.healing end
  if improvement then
   local note=improvement..' than your previous comparable run.'
   review.good=review.good and review.good..'\n\n'..note or note
  end
 end
 return review
end

local function journeyRunStats(run,spec,selectedRole)
 if run.quickReview or not run.kill or not spec or not finite(run.started) or not finite(run.duration) or run.duration<=0 then return end
 local stats={key=importKey(run),started=run.started,dungeon=run.dungeonKey,difficulty=run.difficulty,
  duration=run.duration,
  source=run.reportRole and 'report' or 'helper',spec=run.reportSpec and normal(run.reportSpec) or normal(spec:match(':(.+)$') or spec),
  role=run.reportRole or selectedRole,deaths=run.deaths}
 if run.raid then
  local r=run.raid
  if not (r.zoneID and r.encounterID and r.difficulty and r.hardMode~=nil and r.size and r.gameVersion) then return end
  stats.encounter=table.concat({r.zoneID,r.encounterID,r.difficulty,tostring(r.hardMode),r.size,r.gameVersion},':')
 end
 if run.reportRole then
  if finite(run.reportTotal) then
   if stats.role=='healer' then stats.healing=run.reportTotal;stats.hps=run.reportTotal/run.duration
   else stats.dps=run.reportTotal/run.duration end
  end
 else
  if run.damage and #run.damage>0 then
   local damage=0
   for _,spell in ipairs(run.damage) do if not finite(spell.amount) then damage=nil;break end;damage=damage+spell.amount end
   if damage then stats.dps=damage/run.duration end
  end
  if finite(run.healing) then stats.healing=run.healing;stats.hps=run.healing/run.duration end
 end
 for _,field in ipairs({'damageTaken','interrupts','dispels'}) do
  if run.segments and #run.segments>0 then
   local total=0
   for _,segment in ipairs(run.segments) do
    if not finite(segment[field]) then total=nil;break end
    total=total+segment[field]
   end
   stats[field]=total
  end
 end
 return stats
end

local function compatibleJourneyRuns(before,after)
 return before and before.key~=after.key and finite(before.started) and before.started<after.started
  and before.dungeon==after.dungeon and before.difficulty==after.difficulty and before.encounter==after.encounter
  and before.spec==after.spec and before.role==after.role and before.source==after.source
  and (not after.encounter or finite(before.duration) and math.abs(before.duration-after.duration)<=after.duration*.2)
end

local function primaryRate(run)
 if run.role=='healer' then return run.hps end
 if run.role=='tank' then
  if finite(run.damageTaken) and run.damageTaken>0 and finite(run.duration) and run.duration>0 then
   return run.damageTaken/run.duration
  end
  return
 end
 if run.role=='dps' or run.role=='damage' then return run.dps end
end

local function meaningfulImprovement(before,after)
 if not compatibleJourneyRuns(before,after) then return false end
 local old,new=primaryRate(before),primaryRate(after)
 if not finite(old) or not finite(new) then return false end
 local change=after.role=='tank' and old-new or new-old
 return change>=math.max(.01,math.abs(old)*.01)
end

function M:CheckJourneyRunHistory()
 local saved,guid=state()
 if not guid or not FC.RecordJourneyDungeonReview then return end
 local _,class=UnitClass('player')
 if (issecretvalue and issecretvalue(class)) or not class then return end
 local history={}
 for _,record in ipairs(saved.journeyRunHistory or {}) do
  local confirmed=(saved.journeyRunSpecs or {})[record.key]
  if record.source=='report' or confirmed and normal(confirmed:match(':(.+)$') or confirmed)==record.spec then
   history[#history+1]=record
  end
 end
 for _,run in ipairs(availableRuns(saved,guid)) do
  local spec=run.reportRole and run.reportSpec or (saved.journeyRunSpecs or {})[importKey(run)]
  local stats=spec and journeyRunStats(run,spec,run.reportRole or role(class,spec:match(':(.+)$') or spec))
  if stats then history[#history+1]=stats end
 end
 for _,current in ipairs(history) do
  local prior
  if finite(primaryRate(current)) and finite(current.started) then
   for _,candidate in ipairs(history) do
    if compatibleJourneyRuns(candidate,current) and finite(primaryRate(candidate))
     and (not prior or candidate.started>prior.started) then prior=candidate end
   end
   if meaningfulImprovement(prior,current) then
    FC:RecordJourneyDungeonReview({journeyImproved=true},true)
    return true
   end
  end
 end
end

local function journeyCompare(model,saved,selected,available,live,reference)
 local confirmed=saved.journeyRunSpecs or {}
 local key=importKey(selected)
 local spec=selected.reportRole and model.selectedSpec or confirmed[key]
 if not spec and model.selectedSpec==live then spec=live end
 if spec~=model.selectedSpec then return end
 local current=journeyRunStats(selected,spec,model.selectedRole)
 if not current then return end

 local prior,primaryPrior
 local function consider(record)
  if not compatibleJourneyRuns(record,current) then return end
  if not prior or record.started>prior.started then prior=record end
  if (record.source=='report' or confirmed[record.key]) and finite(primaryRate(record))
   and (not primaryPrior or record.started>primaryPrior.started) then primaryPrior=record end
 end
 local history=saved.journeyRunHistory or {}
 for _,record in ipairs(history) do consider(record) end
 for _,run in ipairs(available) do
  local recordedSpec=run.reportRole and model.selectedSpec or confirmed[importKey(run)]
  consider(journeyRunStats(run,recordedSpec,model.selectedRole))
 end
 local improvements={}
 local function better(field,label,lower,skipZeroTie)
  if not prior then return end
  local before,after=prior[field],current[field]
  if not finite(before) or not finite(after) or skipZeroTie and before==0 and after==0 then return end
  if (lower and after<before) or (not lower and after>before) then
   improvements[field]=label
  end
 end
 if current.role=='healer' then
  better('hps','Higher HPS')
  better('healing','More healing')
 else
  better('dps','Higher DPS')
 end
 better('deaths','Fewer deaths',true,true)
 better('damageTaken','Less damage taken',true,true)
 better('interrupts','More successful interrupts',false,true)
 better('dispels','More successful dispels',false,true)
 model.journeyImprovements=improvements
 model.journeyImproved=(selected.reportRole or confirmed[key]) and meaningfulImprovement(primaryPrior,current) or false

 local metric=current.role=='healer' and 'hps' or 'dps'
 local rate=current[metric]
 if reference and reference.verifiedCount and (not reference.metric or reference.metric==metric)
  and finite(rate) and finite(reference.performance) then
  model.journeyBeatReference=rate>reference.performance
 end

 for i=#history,1,-1 do if history[i].key==current.key then table.remove(history,i) end end
 history[#history+1]=current
 table.sort(history,function(a,b)return a.started>b.started end)
 if #history>40 then table.remove(history) end
 saved.journeyRunHistory=history
end

-- My Logs consumes a read-only projection of the retained visit. No native
-- visit is copied into import history or used as a completed Journey run.
local function nativeSpell(id)
 local fn=C_Spell and C_Spell.GetSpellName or GetSpellInfo
 if fn then
  local ok,name=pcall(fn,id)
  if ok and not (issecretvalue and issecretvalue(name)) and type(name)=='string' then return plain(name) end
 end
 return 'Spell #'..id
end

-- Portable review, not a reconstruction of Blizzard's raw combat log.
local function quote(value)
 local s=tostring(value or '')
 return '"'..s:gsub('[%c"\\|]',function(c)return ('\\u%04x'):format(c:byte()) end)..'"'
end
local function numberJSON(n)
 return finite(n) and ('%.17g'):format(n):gsub(',','.') or 'null'
end

function M:ExportReview(run,report,label,attempt)
 if not run or not report then return end
 local lines={'{"format":"ForeverCoaching/1","source":'..quote(run.native and 'native' or run.quickReview and 'quick' or 'import'),
  '"run":'..quote(run.zoneName or run.name or run.dungeonKey),'"startMs":'..numberJSON(run.started and run.started>0 and run.started),
  '"selection":'..quote(label),'"attempt":'..numberJSON(attempt),'"coverage":"recorded data only"',
  '"meterSessions":'..numberJSON(report.sessionCount)}
 if report.boss then
  lines[#lines+1]='"bossSeconds":'..numberJSON(report.boss.seconds)
  lines[#lines+1]='"linkedMeter":'..tostring(report.linkedMeter==true)
 end
 for _,key in ipairs({'damage','healing','damageTaken','interrupts','dispels','deaths'}) do
  local rows={}
  for _,spell in ipairs(report.spells and report.spells[key] or {}) do
   rows[#rows+1]='['..numberJSON(spell.spellID)..','..quote(spell.name)..','..numberJSON(spell.amount)..']'
  end
  lines[#lines+1]=quote(key)..':{"total":'..numberJSON(report[key])..',"sessions":'..
    numberJSON(report.coverage and report.coverage[key])..',"abilities":['..table.concat(rows,',')..']}'
 end
 local events,counts={},{}
 for _,e in ipairs(report.events or {}) do
  events[#events+1]='['..numberJSON(e.at)..','..quote(e.kind)..','..numberJSON(e.spellID)..','..quote(e.name)..','..numberJSON(e.count)..']'
 end
 for _,e in ipairs(report.castCounts or {}) do
  counts[#counts+1]='['..numberJSON(e.spellID)..','..quote(e.name)..','..numberJSON(e.count)..']'
 end
 lines[#lines+1]='"events":['..table.concat(events,',')..']'
 lines[#lines+1]='"castCounts":['..table.concat(counts,',')..']'
 return table.concat(lines,',')..'}'
end

local function identity(s)
 return (s or ''):lower():gsub("[%s'%-]","")
end
local function parseKey(run,scope)
 local i=tonumber(scope:match('^nativeBoss:(%d+)$'))
 local boss=run and run.native and run.data and run.data.bosses[i]
 local e=boss and boss.encounter
 if e and e.key and e.outcome=='success' and finite(e.id) and e.id>0 and finite(e.difficulty)
  and finite(e.recordedAt) and e.recordedAt>0 and finite(e.start) and finite(e.finish) and e.finish>e.start then
  return table.concat({run.guid,run.visit.id,e.key,e.id,e.recordedAt},'/'),e
 end
end
function M:CanLinkParse(run,scope) return parseKey(run,scope)~=nil end
function M:LinkedParse(run,scope)
 local key=parseKey(run,scope)
 local saved=ForeverCoachingDB and ForeverCoachingDB.linkedParses
 return key and saved and saved[key]
end
-- Only translate client raid IDs within the corresponding single-difficulty WCL zone.
local raidZones={[9]=3001,[242]=3002,[243]=3003}
local function matchesFight(e,id,difficulty)
 if e.id==id and e.difficulty==difficulty then return true end
 if difficulty~=3 or (e.id==1084 and 251084 or e.id)~=id then return false end
 if FC.WarcraftLogs and FC.WarcraftLogs.LoadReports then FC.WarcraftLogs:LoadReports() end
 for _,zone in ipairs(FC.PublicRaidReports and FC.PublicRaidReports.zones or {}) do
  if zone.id==raidZones[e.difficulty] and zone.difficulties and #zone.difficulties==1 and zone.difficulties[1].id==difficulty then
   for _,boss in ipairs(zone.encounters or {}) do if boss.id==id then return true end end
  end
 end
 return false
end
function M:AttachParse(run,scope,input)
 local key,e=parseKey(run,scope)
 if not key then return false,'Select a native boss kill with recorded start and end times.' end
 local code,fight,id,diff,start,duration,name,realm,metric,score=input:match(
  '^%s*FCWCL1:([%w]+):(%d+):(%d+):(%d+):(%d+):(%d+):([^:|%c]+):([^:|%c]+):([a-z]+):(%d+%.?%d*)%s*$')
 score=tonumber(score)
 if not ({dps=true,hps=true,playerspeed=true,bossdps=true})[metric] or not code or #code~=16 or not score or score>100 or #fight>8 or tonumber(fight)<1 or tonumber(duration)<1 then return false,'Invalid Warcraft Logs result.' end
 if UnitGUID('player')~=run.guid or (UnitName('player') or ''):lower()~=name:lower() or identity(GetRealmName())~=identity(realm)
  or not matchesFight(e,tonumber(id),tonumber(diff)) or math.abs(tonumber(start)-e.recordedAt)>5
  or math.abs(tonumber(duration)-(e.finish-e.start))>5 then
  return false,'The player, realm, boss, difficulty or timing does not match this kill.'
 end
 local saved=ForeverCoachingDB
 saved.linkedParses=saved.linkedParses or {}
 local old=saved.linkedParses[key]
 local scores={}
 if old and old.code==code and old.fight==fight then
  scores=old.scores or {[old.metric]=old.percentile}
 end
 scores[metric]=score
 saved.linkedParses[key]={code=code,fight=fight,metric=metric,percentile=score,scores=scores}
 return true,'Imported Warcraft Logs result for this kill.'
end

-- A recovery made before logout may extend into a later native visit.
-- Compare elapsed wall time from a linked encounter, independent of time zone.
-- Project a report view only. Keep the original recovery intact.
local function visitRecovery(log,byKey)
 local db=ForeverCoachingDB and ForeverCoachingDB.nativeCombat
 if not log.incomplete or not db or not db.encounters then return log end
 local function matches(a,e)
  return e.guid==log.guid and e.instanceID==log.instanceID and e.difficulty==log.difficulty
   and e.id==a.id and e.outcome==(a.kill and 'success' or 'wipe')
   and e.recordedAt and e.finish and e.start and a['end'] and a.start
   and math.abs(e.finish-e.start-(a['end']-a.start)/1000)<2
 end
 local offset
 for _,a in ipairs(log.attempts) do
  local boss=byKey[a.nativeKey]
  if boss and matches(a,boss.encounter) then
   local delta=a.start/1000-boss.encounter.recordedAt
   if offset and math.abs(offset-delta)>=2 then return log end
   offset=delta
  end
 end
 if not offset then return log end
 local excluded={}
 for _,a in ipairs(log.attempts) do
  if not a.nativeKey then
   local owner
   for _,e in ipairs(db.encounters) do
    if matches(a,e) and math.abs(a.start/1000-offset-e.recordedAt)<2 then
     if owner then return log end
     owner=e.visitID
    end
   end
   if owner and owner~=log.visitID then excluded[a.start]=true end
  end
 end
 if not next(excluded) then return log end
 local view={}
 for k,v in pairs(log) do view[k]=v end
 view.attempts,view.segments={},{}
 for _,a in ipairs(log.attempts) do
  if not excluded[a.start] then table.insert(view.attempts,a) end
 end
 for _,part in ipairs(log.segments) do
  local keep=#part.attempts==0
  for _,at in ipairs(part.attempts) do if not excluded[at] then keep=true end end
  if keep then table.insert(view.segments,part) end
 end
 return view
end

function M:NativeOptions(run)
 local data=FC.NativeCombat:GetDungeonAnalysis(run.guid,run.visit.id)
 run.data=data
 -- Verified local recovery uses wall-clock encounter windows. Keep the
 -- original native rows intact, including split starts/ends from old clients.
 local log=run.visit.recoveredLog
 if log and log.guid==run.guid and log.instanceID==run.visit.instanceID and log.visitID==run.visit.id
  and log.enteredAt==run.visit.enteredAt and log.difficulty==run.visit.difficulty then
  local byKey={}
  for _,boss in ipairs(data.bosses) do byKey[boss.encounter.key]=boss end
  log=visitRecovery(log,byKey)
  data.recovery=log
  data.bosses={}
  for i=#log.attempts,1,-1 do
   local a=log.attempts[i]
   local boss=byKey[a.nativeKey] or {name=a.name,encounter=a}
   boss.window=a
   data.bosses[#data.bosses+1]=boss
  end
 end
 local options={{value='overall',label='Overall',icon='Interface\\Icons\\INV_Misc_Book_09'},
  {value='trash',label='Trash',icon='Interface\\Icons\\Ability_Warrior_Cleave'}}
 local groups={}
 -- Native encounters are stored newest first. Keep the original indices for analysis.
 for i=#data.bosses,1,-1 do
  local boss=data.bosses[i]
  local e=boss.encounter
  local id=tonumber(e.id)
  local identity=id and id>0 and id or (e.name and e.name~='' and e.name:lower() or e)
  local option=groups[identity]
  if not option then
   option={label=plain(boss.name),id=id,attempts={}}
   groups[identity]=option
   options[#options+1]=option
  end
  option.value='nativeBoss:'..i
  local n=#option.attempts+1
  option.attempts[n]={value=option.value,label='Attempt '..n}
 end
 return options
end

-- Blackrock Spire NPC variants verified by spell ID, damage event and school.
-- These are presentation families for incoming hits only, not spell aliases.
local spireHits={[13748]=13748,[15979]=13748,[15496]=15496,[15754]=15496}
local removedEffects={[6742]=true,[15981]=true,[13585]=true,[16170]=true}

local function sessionRate(report,session,field,metric)
 if field~='damage' and field~='healing' then return end
 local seconds=metric.meterDuration
 local archive=session.metrics.meterDuration
 local read=session.readDiagnostics and session.readDiagnostics[field]
 if session.phase~='settled' or not finite(seconds) or seconds<=0 or not archive or archive.value~=seconds
  or read and (read.state~='total readable' or read.sourceDuration~=seconds or read.archiveDuration~=seconds) then return end
 -- Archive IDs have no verified start/end pair. Never sum their durations.
 local value=metric.value/seconds
 local rates=report.rates[field] or {low=value,high=value,count=0}
 rates.low,rates.high=math.min(rates.low,value),math.max(rates.high,value)
 rates.count=rates.count+1
 report.rates[field]=rates
end

local function meterRows(report,sessions,instanceID)
 report.rates={}
 for _,field in ipairs({'damage','healing','damageTaken','dispels','interrupts','deaths'}) do
  local amounts,reads={},0
  for _,session in ipairs(sessions) do
   local metric=session.metrics[field]
   if metric and metric.status=='recorded' and finite(metric.value) then
    report[field]=(report[field] or 0)+metric.value
    sessionRate(report,session,field,metric)
    reads=reads+1
    local breakdown=session.breakdowns and session.breakdowns[field]
    if breakdown and breakdown.value and breakdown.meterDuration==metric.meterDuration then
     for _,spell in ipairs(breakdown.value) do
      amounts[spell.spellID]=(amounts[spell.spellID] or 0)+spell.amount
     end
    end
   end
  end
  report.coverage[field]=reads
  local rows={}
  report.spells[field]=rows
  local sum,groups=0,{}
  for id,n in pairs(amounts) do
   sum=sum+n
   local family=field=='damageTaken' and instanceID==229 and spireHits[id] or id
   local row=groups[family]
   if not row then
    row={amount=0,ids={}}
    groups[family]=row
    rows[#rows+1]=row
   end
   row.ids[#row.ids+1]=id
   row.amount=row.amount+n
   if field=='dispels' and not removedEffects[id] then report.unknownDispel=true end
  end
  for _,row in ipairs(rows) do
   table.sort(row.ids)
   row.spellID=row.ids[1]
   row.name=nativeSpell(row.spellID)
  end
  if sum>(report[field] or 0) then report.spells[field]={} end
  table.sort(rows,function(a,b)return a.amount>b.amount end)
 end
end

-- Meter updates establish overlap only. Keep the whole session labelled as
-- such and exclude ambiguous links, even if one of the sessions is settled.
local function singleSession(data,e)
 if not e.key or not e.start or not e.finish or e.finish<=e.start or data.visit.truncated then return end
 if data.visit.incompleteBossMeters and data.visit.incompleteBossMeters[e.key] then return end
 local match
 for _,s in ipairs(data.sessions) do
  if s.encounterLinks and s.encounterLinks[e.key] then
   if match or s.scope~='boss-overlap-unverified' or s.linksTruncated
    or s.hasNonEncounterPeriod or s.encounterCount~=1 or s.periodCount~=1 then return end
   local id,link=next(s.periodLinks or {})
   if not id or next(s.periodLinks,id) or link.state~='verified-update' or not s.metrics then return end
   for _,p in ipairs(data.periods) do
    local d,keys=p.diagnostic,p.row.encounterKeys
    if p.row.id==id and keys and #keys==1 and keys[1]==e.key and not d.eventsTruncated
     and d.start and d.finish and d.finish>e.start and d.start<e.finish
     and (not link.first or d.start+link.first<=e.finish)
     and (not link.last or d.start+link.last>=e.start) then match=s end
   end
   if not match then return end
  end
 end
 return match
end

-- Only compare one complete, clock-aligned personal period per kill.
local function castSample(p,e,s)
 if not p or not p.row.timeline or p.row.timelineLimited or p.diagnostic.eventsTruncated then return end
 local counts,damage={},{}
 for _,event in ipairs(p.row.timeline) do
  if not finite(event[1]) or event[1]<0 then return end
  local t=p.diagnostic.start+event[1]
  if not event[3] and event[2] and event[2]>0 and t>=e.start and t<e.finish and t<=p.diagnostic.finish then
   local name=nativeSpell(event[2])
   counts[name]=(counts[name] or 0)+1
  end
 end
 if not next(counts) then return end
 local breakdown=s.breakdowns and s.breakdowns.damage
 if breakdown and breakdown.meterDuration==s.metrics.damage.meterDuration then
  for _,spell in ipairs(breakdown.value or {}) do
   if spell.spellID and finite(spell.amount) and spell.amount>0 then damage[nativeSpell(spell.spellID)]=true end
  end
 end
 return {counts=counts,damage=damage,profile=p.row.reviewProfile}
end

local function comparable(b,peer)
 if not b.dps or not peer.dps or not b.casts or not peer.casts or not b.guid or peer.guid~=b.guid
  or peer.start>=b.start or math.abs(peer.seconds-b.seconds)>b.seconds*.2 then return false end
 local a,c=b.casts.profile,peer.casts.profile
 if (a and a.role)~=(c and c.role) or (a and a.talents)~=(c and c.talents) then return false end
 return not (a and a.role=='healer' or b.healer)
end

local function damageAdvice(b,peer)
 if not peer or peer.dps<=b.dps or peer.dps<=0 then return end
 local profile=b.casts.profile
 local basis=profile and profile.talents and (profile.title and plain(profile.title) or 'same talent ranks') or 'same spec, build unknown'
 local lines={('Linked DPS %.0f vs %.0f (%.1f%% lower). Your run vs a similar earlier kill • %s • %.1fs vs %.1fs.'):format(
  b.dps,peer.dps,100*(peer.dps-b.dps)/peer.dps,basis,b.seconds,peer.seconds)}
 local changes={}
 for name,n in pairs(peer.casts.counts) do
  local count=b.casts.counts[name] or 0
  local action=profile and profile.actions[name]
  local eligible=profile and (action=='single' or action=='burst') or not profile and peer.casts.damage[name]
  if eligible and name~='Attack' and name~='Auto Shot' and name~='Melee' and count<n and count/b.seconds<n/peer.seconds then
   changes[#changes+1]={name=name,n=n,count=count,delta=n/peer.seconds-count/b.seconds}
  end
 end
 table.sort(changes,function(x,y) if x.delta==y.delta then return x.name<y.name end return x.delta>y.delta end)
 for i=1,math.min(2,#changes) do
  local c=changes[i]
  lines[#lines+1]=('%s • %s vs %d casts (%.1f vs %.1f/min).'):format(c.name,c.count==0 and 'none recorded' or tostring(c.count),c.n,
   60*c.count/b.seconds,60*c.n/peer.seconds)
 end
 if changes[1] then
  local name=changes[1].name
  local condition=profile and profile.conditions and profile.conditions[name]
  lines[#lines+1]=profile and (name..' • '..(condition and plain(condition) or 'Review its priority in Scenarios.')..' Mechanics and adds can change DPS.')
   or 'Compare both cast sequences. These differences alone cannot explain the DPS change.'
 end
 return lines
end

local function performance(data,e,s)
 local sample={id=e.id,difficulty=e.difficulty,start=e.recordedAt,outcome=e.outcome,name=e.name}
 if e.start and e.finish and e.finish>e.start then sample.seconds=e.finish-e.start end
 local identity,aligned,source
 for _,period in ipairs(data.periods) do
  for _,key in ipairs(period.row.encounterKeys or {}) do
   if key==e.key then
    local d=period.diagnostic
    source=period
    aligned=aligned==nil and sample.seconds and d.start and d.finish
     and math.abs(d.start-e.start)<=1 and math.abs(d.finish-e.finish)<=1 or false
    local r=period.record or period.row
    if not r.class or not r.spec or r.specSource~='detected' or r.spec=='Unknown specialization' then return sample end
    local spec=r.class..' '..r.spec
    if identity and identity~=spec then return sample end
    identity=spec
   end
  end
 end
 sample.spec=identity
 if not s or s.phase~='settled' or not aligned then return sample end
 -- Only compare aligned meter and encounter clocks. Never treat add damage
 -- as boss-target damage.
 local archive=s.metrics.meterDuration and s.metrics.meterDuration.value
 if not finite(archive) or archive<=0 or math.abs(archive-sample.seconds)>1 then return sample end
 for metric,field in pairs({dps='damage',hps='healing'}) do
  local m=s.metrics[field]
  if m and m.status=='recorded' and finite(m.value) then
   local tmp={rates={}}
   sessionRate(tmp,s,field,m)
   sample[metric]=tmp.rates[field] and tmp.rates[field].low
  end
 end
 if sample.dps then
  sample.guid=e.guid
  sample.healer=role(source.row.class,source.row.spec)=='healer' and not source.row.reviewProfile
  sample.casts=castSample(source,e,s)
 end
 return sample
end

-- Compare against other retained kills. No remote or pasted scores enter this pool.
function M:CompareBoss(current)
 local counts,results={},{}
 if not current or current.outcome~='success' or not current.spec or not current.id
  or not current.difficulty or not current.start or not current.seconds then return results end
 local db=ForeverCoachingDB.nativeCombat
 local closest
 local seen={}
 for _,visits in ipairs({db.visits or {},db.raidVisits or {}}) do
  for _,v in ipairs(visits) do
   local data
   for _,e in ipairs(db.encounters or {}) do
    if e.visitID==v.id and e.guid==v.guid and e.outcome=='success' and e.id==current.id
     and e.difficulty==current.difficulty and e.recordedAt and e.recordedAt~=current.start then
     data=data or FC.NativeCombat:GetDungeonAnalysis(v.guid,v.id)
     local peer=data and performance(data,e,singleSession(data,e))
     local key=tostring(v.guid)..'/'..e.recordedAt
     if peer and peer.seconds and peer.spec==current.spec and not seen[key] then
      seen[key]=true
      if comparable(current,peer) then
       local delta=math.abs(current.seconds-peer.seconds)
       if not closest or delta<closest.delta or delta==closest.delta and peer.start>closest.start then
        closest=peer
        closest.delta=delta
       end
      end
      for _,k in ipairs({'dps','hps','seconds'}) do
       if current[k] and peer[k] then
        local c=counts[k] or {n=0,below=0}
        counts[k]=c
        c.n=c.n+1
        local diff=(current[k]-peer[k])*(k=='seconds' and -1 or 1)
        c.below=c.below+(diff>0 and 1 or diff==0 and .5 or 0)
       end
      end
     end
    end
   end
  end
 end
 current.advice=damageAdvice(current,closest)
 for key,c in pairs(counts) do
  results[key]={n=c.n,percentile=c.n>=3 and 100*c.below/c.n or nil}
 end
 return results
end

-- An observed enemy cast is different from the player's own interrupted cast.
function M:BossFocus(report)
 local b=report and report.native and report.boss
 if not b or not b.spec or not b.seconds or report.limited or report.incompleteTiming then return end
 local lines={}
 for _,line in ipairs(b.advice or {}) do lines[#lines+1]=line end
 local o=report.stop
 if o and report.hasTimeline and not (report.interrupts and report.interrupts>0) then
  local used={}
  for _,event in ipairs(report.events) do
   if event.kind=='cast' then used[event.name]=true end
  end
  if o.kick and not used[o.kick] then
   lines[#lines+1]=('%s at %.1fs • No %s cast recorded. If assigned, save it for this cast and coordinate with your group.'):format(
    plain(o.spell),o.at,plain(o.kick))
  end
  if o.control and not used[o.control] and not (o.kick and used[o.kick]) then
   lines[#lines+1]=('For susceptible adds only, consider %s if safe. %s'):format(plain(o.control),o.controlWhen and plain(o.controlWhen) or 'Check immunity and avoid breaking other control.')
  end
 end
 if #lines>0 then return lines end
end

local markerNames={movement_start='Moving',movement_stop='Stationary',death='Player death',cast_interrupted='Cast interrupted'}
local function recoveredAnalysis(log,scope,attempt)
 local parts={}
 local origin=attempt and attempt.start or log.started
 for _,part in ipairs(log.segments) do
  local selected=scope=='overall' or scope=='trash' and part.kind=='trash'
  if attempt then
   for _,at in ipairs(part.attempts) do if at==origin then selected=true end end
  end
  if selected then parts[#parts+1]=part end
 end
 -- Each interval occurs once in Overall even when two encounters overlap.
 -- Never add native meter totals to a second source for the same interval.
 local report=FC:BuildReportAnalysis({segments=parts,started=origin,quickReview=true},'overall',false)
 report.recovered=true
 report.partial=report.partial or log.incomplete or #parts==0
 if attempt then
  report.duration=(attempt['end']-origin)/1000
  report.boss={name=attempt.name,outcome=attempt.kill and 'success' or 'wipe',
   seconds=report.duration}
 elseif scope=='overall' then
  report.duration=(log['end']-origin)/1000
 end
 return report
end

function M:NativeAnalysis(run,scope)
 if not run.data then self:NativeOptions(run) end
 local data=run.data
 local period=data.periods[tonumber(scope:match('^period:(%d+)$'))]
 local boss=data.bosses[tonumber(scope:match('^nativeBoss:(%d+)$'))]
 local encounter=boss and boss.encounter
 if data.recovery and (encounter or scope=='overall' or scope=='trash') then
  return recoveredAnalysis(data.recovery,scope,boss and boss.window)
 end
 local sessions=scope=='overall' and data.sessions or scope=='trash' and data.trashSessions or {}
 local candidate=encounter and singleSession(data,encounter)
 local linked=candidate and candidate.phase=='settled' and candidate or nil
 if linked then sessions={linked} end
 local report={native=true,events={},spells={},coverage={},timelineStart=0,castCounts={},
  sessionCount=#sessions,periods=0,timed=0,limited=data.visit.truncated}
 meterRows(report,sessions,data.visit.instanceID)
 if encounter then
  report.boss=performance(data,encounter,linked)
  report.linkedMeter=linked~=nil
  for _,p in ipairs(data.periods) do
   for _,key in ipairs(p.row.encounterKeys or {}) do
    if key==encounter.key and next(p.diagnostic.events or {}) then report.meterUpdates=true end
   end
  end
  -- A mixed or evolving session is context only. Never copy these values
  -- into the attempt's metrics, exported totals or comparison sample.
  if candidate and candidate.phase=='evolving' then
   local context={native=true,evolving=true,coverage={},spells={},sessionCount=1}
   meterRows(context,{candidate},data.visit.instanceID)
   report.contextMeter=context
  elseif not linked then
   for _,s in ipairs(data.sessions) do
    if s.encounterLinks and s.encounterLinks[encounter.key] and not s.linksTruncated and s.metrics then
     if report.contextMeter then report.contextMeter=nil;break end
     local function read(k)
      local m=s.metrics[k]
      if m and m.status=='recorded' and finite(m.value) then return m.value end
     end
     report.contextMeter={damage=read('damage'),healing=read('healing'),damageTaken=read('damageTaken'),
      evolving=s.phase~='settled'}
    end
   end
  end
 end
 report.meterDeaths=report.deaths
 local deaths,previousEnd,pull={},nil,nil
 local origin=period and period.diagnostic.start or encounter and encounter.start
 local counts,names={},{}
 local function add(at,id,kind,context,target,health)
  kind=kind or 'cast'
  if id and id<=0 then id=nil end
  if id and not names[id] then names[id]=nativeSpell(id) end
  local name=markerNames[kind] or names[id]
  if kind=='cast_interrupted' and id then name=name..' / '..names[id] end
  if not name then return end
  if kind=='death' then
   if deaths[at] then return end
   deaths[at]=true
   report.recordedDeaths=(report.recordedDeaths or 0)+1
  end
  report.events[#report.events+1]={at=at,kind=kind,name=name,spellID=id,context=context,target=target and plain(target),
   sequence=#report.events+1,pull=pull,health=health}
 end
 for _,p in ipairs(data.periods) do
  local selected=scope=='overall' or scope=='trash' and p.trash or period==p
  if encounter then
   for _,k in ipairs(p.row.encounterKeys or {}) do if k==encounter.key then selected=true end end
  end
  if selected then
   if encounter and encounter.start and encounter.finish and p.row.reviewProfile then
    for _,o in ipairs(p.row.stops or {}) do
     if finite(o.at) and o.at>=encounter.start and o.at<encounter.finish and (not report.stop or o.kick and not report.stop.kick) then
      report.stop={spell=o.spell,kick=o.kick,control=p.row.reviewProfile.control,controlWhen=p.row.reviewProfile.controlWhen,at=o.at-encounter.start}
     end
    end
   end
   report.periods=report.periods+1
   local start=p.diagnostic.start
   pull={id=p.row.id}
   if previousEnd and start and start>=previousEnd then pull.gap=start-previousEnd end
   if not origin and not encounter then origin=start end
   if origin and start then pull.start=math.max(0,start-origin) end
   local function timed(at,id,kind,context,target,health)
    if not finite(at) or at<0 or not start or not origin then
     if encounter then report.incompleteTiming=true end
     return
    end
    local absolute=start+at
    if p.diagnostic.finish and absolute>p.diagnostic.finish then return end
    if encounter and (not encounter.finish or absolute<encounter.start or absolute>=encounter.finish) then return end
    if absolute>=origin then add(absolute-origin,id,kind,context,target,health) end
   end
   local samples=p.record and p.record.observations
   local casts=samples and samples.casts and samples.casts.value
   local quick=run.quickParts[p.row.id]
   if start and origin and (p.row.timeline or casts or quick and quick.events) then
    local before=#report.events
    if p.row.timeline and (not encounter or encounter.finish) then report.hasTimeline=true end
    if p.row.timeline then
     for _,e in ipairs(p.row.timeline) do timed(e[1],e[2],e[3],nil,e[4],e.health) end
     if p.row.timelineLimited and p.row.usage and not encounter then
      local retained={}
      for i=before+1,#report.events do
       local e=report.events[i]
       if e.kind=='cast' then retained[e.spellID]=(retained[e.spellID] or 0)+1 end
      end
      for id,n in pairs(p.row.usage.counts) do
       local extra=n-(retained[id] or 0)
       if extra>0 then counts[id]=(counts[id] or 0)+extra end
      end
     end
    elseif casts then
     for _,e in ipairs(casts) do timed(e.time,e.spellID,nil,not encounter and e.sincePrevious or nil) end
    else
     for _,e in ipairs(quick.events) do timed(e.at,e.spellID,e.kind) end
    end
    for i=before+1,#report.events do
     if report.events[i].kind=='cast' then report.timed=report.timed+1;break end
    end
    if p.row.timelineLimited or samples and samples.truncated then report.limited=true end
   elseif encounter then report.incompleteTiming=true
   elseif p.row.usage then
    for id,n in pairs(p.row.usage.counts) do counts[id]=(counts[id] or 0)+n end
   end
  end
  previousEnd=selected and p.diagnostic.finish or nil
 end
 if report.recordedDeaths then
  report.deathConflict=report.meterDeaths~=nil and report.meterDeaths~=report.recordedDeaths
  report.deaths=report.recordedDeaths
 end
 for id,n in pairs(counts) do
  report.castCounts[#report.castCounts+1]={name=nativeSpell(id),spellID=id,count=n}
 end
 table.sort(report.events,function(a,b)
  if a.at==b.at then return a.sequence<b.sequence end
  return a.at<b.at
 end)
 if encounter and (not encounter.start or not encounter.finish) then
  report.note='The boss start or end was not recorded. Events cannot be assigned to this fight.'
 elseif linked then
  report.note='Linked meter session. Totals can include adds and time outside the boss fight.'
 elseif encounter or period then
  report.note='Only events inside this window are shown. Separate meter totals are unavailable.'
 elseif scope=='trash' then
  report.note='Pulls without a boss link. Some bosses may have gone unmarked.'
 else
  report.note='Recorded portions of this visit. Rates are hidden because the clocks can differ.'
 end
 return report
end

local months={'Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'}
local function recordingOption(fight,zone)
 local stamp,shortDate
 -- The helper encodes wall time as UTC milliseconds. Use its local text
 -- directly so the player does not see a second time-zone conversion.
 if fight.startedLocal then
  local month,day=fight.startedLocal:match('^%d%d%d%d%-(%d%d)%-(%d%d)')
  if month and months[tonumber(month)] then
   shortDate=tonumber(day)..' '..months[tonumber(month)]
   stamp=fight.startedLocal:gsub('T',' ')
  end
 elseif date and finite(fight.started) and fight.started>0 then
  local seconds=math.floor(fight.started/1000)
  shortDate=date('%d %b',seconds):gsub('^0','')
  stamp=date('%Y-%m-%d %H:%M:%S',seconds)
 end
 if stamp and finite(fight.started) and fight.started%1000~=0 then
  stamp=stamp..('.%03d'):format(fight.started%1000)
 end
 local source=fight.native and 'Native recording' or fight.quickReview and 'In-game review'
  or fight.reportRole and 'Imported report' or 'Imported combat log'
 local id=fight.native and fight.visit.id or fight.id
 local label=((fight.visit or fight).favorite and "[Favorite] " or "")..plain(zone or fight.name or 'Recording')
 if fight.native and fight.visit.recoveredLog then label=label..' (log recovered)'
 elseif fight.entryFragment then label=label..' (entry fragment)' end
 return {value=fight.id,native=fight.native==true,label=label..(shortDate and ' — '..shortDate or ''),
  tooltip={label,source..' #'..plain(id),stamp or 'Start time unavailable'}}
end

function M:GetModel(onIndexReady)
 local saved,guid=state();local _,class=UnitClass('player');local model={fights={},specs={},ready=false}
 local available=availableRuns(saved,guid,true)
 local selected
 for _,fight in ipairs(available)do
  local dungeon=fight.native and fight.zoneName or fight.raid and fight.raid.name or fight.dungeonKey
  for _,d in ipairs(FC.SupportedDungeons or {})do if d.key==dungeon then dungeon=d.name;break end end
  model.fights[#model.fights+1]=recordingOption(fight,dungeon)
  if not selected and (saved.dungeonReview and matchesVisit(fight,saved.dungeonReview)
   or fight.id==saved.fight or fight.native and fight.aliases[saved.fight])then selected=fight end
 end
 if not saved.dungeonReview then selected=selected or available[1] end
 model.selectedFight=selected and selected.id
 if not selected then
  model.message=saved.dungeonReview and ('No matching review for ' .. plain(saved.dungeonReview.name) .. '. Select Check latest review to browse saved runs.') or 'Play a dungeon or raid to record a visit automatically.'
  return model
 end
 local source=FC.WarcraftLogs
 model.fight=selected;model.ready=true
 if selected.native then
  model.message='Native recording. Only what the game shared is shown.'
  return model
 end
 if selected.raid and selected.raid.attempts then
  model.message='Imported raid combat log. Native meter and build data are unavailable.'
  return model
 end
 if source and source.ReportsNeeded and source:ReportsNeeded() then
  model.needsReports=true;model.loading=true
  return model
 end
 if selected.raid then
  local raid=selected.raid
  model.selectedSpec=class..':'..normal(selected.reportSpec)
  model.specName=selected.reportSpec;model.selectedRole=selected.reportRole
  model.specs=model.specName and {{value=model.selectedSpec,label=plain(model.specName)}} or {}
  model.message=selected.quickReview and 'In-game raid review. Detailed report data is available in Archon.'
   or 'Imported raid encounter. Comparisons require matching difficulty, raid size, game version, role and similar fight length.'
  for _,entry in ipairs(FC.PublicRaidReports and FC.PublicRaidReports.examples or {}) do
   if raid.zoneID and entry.kill and entry.complete and entry.zoneID==raid.zoneID and entry.encounterID==raid.encounterID
    and entry.difficulty==raid.difficulty and entry.hardMode==raid.hardMode and entry.size==raid.size and entry.gameVersion==raid.gameVersion
    and entry.specKey==model.selectedSpec and entry.role==model.selectedRole
    and math.abs(entry.duration-selected.duration)<=selected.duration*.2
    and table.concat({entry.code,entry.fightID,entry.actorID},':')~=selected.id then
    model.reference=entry;break
   end
  end
  if not model.reference then
   model.missing=selected.quickReview and 'This in-game review does not verify the Warcraft Logs raid, difficulty, and game version match.'
    or 'No comparable raid example has been collected for this encounter.'
  end
  return model
 end
 if onIndexReady and source.QueuePublicRunIndex and source:QueuePublicRunIndex(onIndexReady) then
  model.loading=true;model.message='Preparing dungeon references...';return model
 end
 local examples=source.PublicRuns and source:PublicRuns(class) or source:PublicExamples();local specs={}
 for _,entry in ipairs(examples)do if entry.class==class and not specs[entry.specKey]then specs[entry.specKey]=entry.spec;model.specs[#model.specs+1]={value=entry.specKey,label=entry.spec}end end
 table.sort(model.specs,function(a,b)return a.label<b.label end)
 local live
 if FC.WarcraftLogs.GetLiveSpecKey then live=FC.WarcraftLogs:GetLiveSpecKey()else live=FC.WarcraftLogs:GetPublicReportModel().selectedSpec end
 local preferred=selected.quickReview and saved.spec or saved.journeyRunSpecs and saved.journeyRunSpecs[importKey(selected)] or saved.spec
 model.selectedSpec=specs[preferred] and preferred or specs[live] and live or model.specs[1] and model.specs[1].value
 model.specName=specs[model.selectedSpec]
 if not model.specName then
  local current=type(live)=='string' and live:match('^'..class..':([%w%-]+)$')
  if current then
   model.selectedSpec=live
   model.specName=(current:gsub('^%l',string.upper))
   model.specs={{value=live,label=model.specName}}
  end
 end
 model.selectedRole=role(class,model.specName)
 model.message='Reference spec: '..plain(model.specName or 'choose a spec')..'. The local log does not verify your spec. The review uses the role associated with the selected spec.'
 if selected.reportRole then
  model.selectedSpec=class..':'..normal(selected.reportSpec);model.specName=selected.reportSpec
  model.selectedRole=selected.reportRole
  model.specs={{value=model.selectedSpec,label=plain(model.specName)}}
  model.message='Spec and role from the imported Warcraft Logs run.'
 end
 local chosen
 local ownName=normal((selected.character or ''):gsub('%-Normal%-%u%u$',''))
 -- Warcraft Logs difficulty 10 is a dungeon category, not client difficulty 10.
 -- Only normal client dungeons are supported here; the catalog does not verify
 -- exact client difficulty, so disclose that instead of equating the two IDs.
 local function comparable(entry)
  return entry and entry.class==class and entry.specKey==model.selectedSpec and entry.dungeonKey==selected.dungeonKey
   and entry.difficulty==10 and (selected.reportRole or selected.difficulty==1) and entry.role==model.selectedRole
   and entry.complete and entry.kill and entry.rankingScope=='dungeon' and entry.performance and entry.key~=selected.id
   and (ownName=='' or normal(entry.player)~=ownName)
 end
 if source.SelectOptimizationRun then
  local winner=source:SelectOptimizationRun(model.selectedSpec,selected.dungeonKey,comparable)
  if comparable(winner) then chosen=winner end
 else
  for _,entry in ipairs(examples)do
   if comparable(entry) and (not chosen or entry.performance>chosen.performance
    or entry.performance==chosen.performance and entry.key and chosen.key and entry.key<chosen.key) then chosen=entry end
  end
 end
 local yourDamage=0;for _,spell in ipairs(selected.damage)do if finite(spell.amount) and spell.amount>=0 then yourDamage=yourDamage+spell.amount end end
 local healing=model.selectedRole=='healer';local yourTotal=selected.reportTotal or (healing and (selected.healing or 0) or yourDamage)
 journeyCompare(model,saved,selected,available,live,chosen)
 model.outputHeading=healing and 'Dungeon healing and HPS' or 'Dungeon damage and DPS'
 if not selected.quickReview then
  model.yourOutput=amount(yourTotal)..(healing and ' healing - ' or ' dmg - ')..string.format('%.0f %s',yourTotal/selected.duration,healing and 'HPS' or 'DPS')..' / '..string.format('%.1fs',selected.duration)..' / '..(finite(selected.deaths) and tostring(selected.deaths)..' deaths' or 'Death count unavailable')
 end
 if not chosen then
  model.missing='No overall dungeon reference matches this spec, role, dungeon and difficulty in the current catalog.'
  reviewRotation(model,class,selected)
  return model
 end
 if source.GetPublicRunDetails then chosen=source:GetPublicRunDetails(chosen) end
 model.difficultyNotice='The catalog uses a general dungeon category; the reference\'s exact client difficulty cannot be verified.'
 model.reference=chosen
 local code,fightID,actorID=(chosen.key or ''):match('^(%w+):(%d+):(%d+)$')
 if code and #code==16 then model.referenceURL='https://forever.warcraftlogs.com/reports/'..code..'#fight='..fightID..'&source='..actorID end
 local referenceTime=chosen.duration
 if not finite(referenceTime) or referenceTime<=0 then
  model.missing='The reference run duration is unavailable.'
 else
  local metric=healing and 'HPS' or 'DPS'
  local referenceTotal=(healing and chosen.totalHealing or not healing and chosen.totalDamage) or chosen.performance*referenceTime
  model.referenceOutput=amount(referenceTotal)..(healing and ' healing - ' or ' dmg - ')..string.format('%.0f %s',chosen.performance,metric)..' / '..string.format('%.1fs',referenceTime)
  if not selected.quickReview then
   local rate=yourTotal/selected.duration
   if yourTotal>referenceTotal then
    model.outputComparison=string.format('You recorded more total %s than the example (%s vs %s). Your rate was %.1f %s vs %.1f %s over the recorded windows.',
     healing and 'healing' or 'damage',amount(yourTotal),amount(referenceTotal),rate,metric,chosen.performance,metric)
   elseif rate>chosen.performance then
    model.outputComparison=string.format('Your recorded rate was higher than the example (%.1f vs %.1f %s).',rate,chosen.performance,metric)
   end
  end
 end
 if not selected.reportRole and not selected.quickReview then
  model.runNotice='Your recorded window combines trash and bosses from the first captured combat through the last recorded boss kill. Warcraft Logs uses its full run window.'
 end
 reviewRotation(model,class,selected)
 return model
end

-- A self-contained, untrusted summary. Never deserialize executable data,
-- write to the recipient's history or submit a shared score for comparison.
local function hex(s)
 return (s:gsub('.',function(c)return ('%02x'):format(c:byte())end))
end
local function unhex(s)
 if #s%2~=0 or #s>160 or s:find('[^%x]') then return end
 local text=s:gsub('%x%x',function(pair)return string.char(tonumber(pair,16))end)
 if not text:find('[|%c]') then return text end
end
local function digits(v)
 return finite(v) and v>=0 and ('%.0f'):format(v) or '-'
end
local metrics={'dps','hps','playerspeed','bossdps'}
function M:FightLink(report,attempt,result)
 local b=report.boss
 if not b then return end
 local scores=result and (result.scores or {[result.metric]=result.percentile}) or {}
 local parts={'FCF1',hex(UnitName('player') or '?'),hex(b.name or '?'),hex(b.spec or '?'),
  digits(b.id),digits(b.difficulty),digits(b.start),digits(attempt or 1),b.outcome or 'unknown',
  digits(b.seconds and b.seconds*1000),digits(report.damage),digits(report.healing),digits(report.damageTaken),
  digits(report.deaths),digits(report.interrupts),digits(report.dispels)}
 for _,metric in ipairs(metrics) do parts[#parts+1]=digits(scores[metric] and scores[metric]*100) end
 parts[#parts+1]=result and result.code or '-'
 parts[#parts+1]=result and result.fight or '-'
 local token=table.concat(parts,':')
 if #token>250 then parts[4]=hex('?');token=table.concat(parts,':') end
 if #token<=250 and self:ReadFightLink(token) then return token end
end
function M:ReadFightLink(token,withLabel)
 if type(token)~='string' or #token>250 or not token:match('^FCF1:[%w:%-]+$') then return end
 local p={}
 for s in (token..':'):gmatch('([^:]*):') do p[#p+1]=s end
 if #p~=22 or not ({success=true,wipe=true,unknown=true})[p[9]] then return end
 for i=2,4 do p[i]=unhex(p[i]);if not p[i] or p[i]=='' then return end end
 for i=5,20 do
  if i~=9 then
   if p[i]=='-' then p[i]=nil
   elseif not p[i]:match('^%d+$') or #p[i]>13 or i>=17 and tonumber(p[i])>10000 then return
   else p[i]=tonumber(p[i]) end
  end
 end
 if p[21]=='-' and p[22]~='-' then return end
 if p[21]~='-' and (#p[21]~=16 or not p[21]:match('^%w+$') or not p[22]:match('^%d+$') or #p[22]>8) then return end
 local lines={p[2]..'  /  '..p[4]..'  /  '..p[3]..'  /  Attempt '..(p[8] or '?')..'  /  '..p[9],
  'Difficulty '..(p[6] or '?')..'  /  '..(p[10] and ('%.1fs'):format(p[10]/1000) or 'Time unavailable'),
  'Linked meter  /  Damage '..(p[11] or '-')..'    Healing '..(p[12] or '-')..'    Taken '..(p[13] or '-'),
  'Deaths '..(p[14] or '-')..'    Interrupts '..(p[15] or '-')..'    Dispels '..(p[16] or '-')}
 if p[21]~='-' then
  local scores={}
  for i,label in ipairs({'DPS','HPS','Speed','Boss DPS'}) do
   if p[i+16] then scores[#scores+1]=label..' '..p[i+16]/100 end
  end
  lines[#lines+1]='Shared percentiles  /  '..table.concat(scores,'    ')
  lines[#lines+1]='https://forever.warcraftlogs.com/reports/'..p[21]..'#fight='..p[22]
 end
 if withLabel then
  -- Keep untrusted markup, brackets and oversized names out of chat labels.
  local boss=#p[3]<=48 and p[3]:match("^[%w][%w '.,%-]*$") or 'Fight'
  local attempt=p[8] and p[8]>=1 and p[8]<=999 and (' #'..p[8]) or ''
  return lines,'[FC · '..boss..attempt..']'
 end
 return lines
end
