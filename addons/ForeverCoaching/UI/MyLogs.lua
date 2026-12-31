local FC=ForeverCoaching
local CreateFrame=FC.CreateLocalizedFrame or CreateFrame
local function output(analysis,section)
 if not analysis then return 'No matching encounter data' end
 if section=='cast' then
  local count=0
  for _,event in ipairs(analysis.events or {}) do if event.kind=='cast' then count=count+1 end end
  return count>0 and (count..' timed cast entries') or 'No timed casts available'
 end
 local total=analysis[section]
 if type(total)~='number' then return 'Section data unavailable' end
 if section=='damage' or section=='healing' then
  if analysis.duration and analysis.duration>0 then
   return string.format('%.1f %s  /  %.1fs',total/analysis.duration,section=='healing' and 'HPS' or 'DPS',analysis.duration)
  end
 end
 local label=section=='damageTaken' and 'damage taken' or section
 return string.format('%.0f %s',total,label)
end
local function openShared(token)
 if issecretvalue and issecretvalue(token) then return end
 local lines=FC.MyLogs:ReadFightLink(token)
 if not lines then print('ForeverCoaching: invalid fight link.');return end
 if InCombatLockdown and InCombatLockdown() then print('Open this review after combat.');return end
 if not FC.myLogsView or not FC.myLogsView.parent:IsVisible() then FC:OpenMyLogs() end
 local v=FC.myLogsView
 if v then v.shared=lines;v.refresh() end
end
if SlashCmdList then
 SLASH_FOREVERCOACHINGFIGHT1='/fcfight'
 SlashCmdList.FOREVERCOACHINGFIGHT=openShared
end
local filter=ChatFrameUtil and ChatFrameUtil.AddMessageEventFilter or ChatFrame_AddMessageEventFilter
if filter and EventRegistry and EventRegistry.RegisterCallback then
 local function linkify(_,_,message,...)
  if issecretvalue and issecretvalue(message) then return false end
  if type(message)~='string' or message:sub(1,5)~='FCF1:' then return false end
  local _,label=FC.MyLogs:ReadFightLink(message,true)
  if not label then return false end
  return false,'|cff66ccff|Haddon:ForeverCoaching:'..message..'|h'..label..'|h|r',...
 end
 for _,channel in ipairs({'PARTY','PARTY_LEADER','RAID','RAID_LEADER','GUILD','WHISPER','INSTANCE_CHAT','INSTANCE_CHAT_LEADER'}) do
  pcall(filter,'CHAT_MSG_'..channel,linkify)
 end
 pcall(EventRegistry.RegisterCallback,EventRegistry,'SetItemRef',function(_,link)
  if issecretvalue and issecretvalue(link) then return end
  local token=type(link)=='string' and link:match('^addon:ForeverCoaching:(FCF1:.*)$')
  if token then openShared(token) end
 end,FC.MyLogs)
end
local function bossSummary(doc,report,result)
 local b=report.boss
 if not b then return end
 local casts={}
 for _,event in ipairs(report.events) do
  if event.kind=='cast' and #casts<4 then casts[#casts+1]=event.name end
 end
 doc:Line((b.outcome=='success' and 'Kill' or b.outcome=='wipe' and 'Wipe' or 'Attempt')..
  '  /  '..(b.seconds and ('%.1fs'):format(b.seconds) or 'Duration unavailable')..'  /  '..(b.spec or 'Spec unavailable'))
 if report.linkedMeter then doc:Line(report.note,false,'muted')
 elseif #casts>0 then doc:Line('First recorded casts  /  '..table.concat(casts,'  >  ')) end
 if b.outcome=='success' and b.spec then report.comparison=report.comparison or FC.MyLogs:CompareBoss(b) end
 local focus=FC.MyLogs:BossFocus(report)
 doc:Line('Next pull')
 if focus then
  for _,line in ipairs(focus) do doc:Line(line) end
 else
  local reason=not b.spec and 'Specialization was not recorded for this attempt.'
   or (not b.seconds or report.limited or report.incompleteTiming) and 'This attempt has incomplete timing or event data.'
   or b.outcome~='success' and 'Damage comparisons require a kill. No interrupt or control tip is available for this attempt.'
   or not b.dps and 'No reliable DPS was recorded for this boss. No interrupt or control tip is available.'
   or 'No specific tip for this attempt. Damage advice requires lower DPS than a comparable earlier kill.'
  doc:Line(reason,false,'muted')
 end
 local scores=result and (result.scores or {[result.metric]=result.percentile})
 if scores then
  local fields={}
  for i,key in ipairs({'dps','hps','playerspeed','bossdps'}) do
   fields[i]=({'DPS','HPS','Speed','Boss DPS'})[i]..' '..(scores[key] and ('%.2f'):format(scores[key]) or '-')
  end
  doc:Line('Imported WCL  /  '..table.concat(fields,'    '))
 end
 if b.outcome~='success' or not b.spec then return end
 local fields={}
 for i,key in ipairs({'dps','hps','seconds'}) do
  local c=report.comparison[key]
  if b[key] then fields[#fields+1]=({'DPS','HPS','Speed'})[i]..' '..(c and c.percentile and ('%.1f (%d)'):format(c.percentile,c.n) or ((c and c.n or 0)..'/3 kills')) end
 end
 if #fields>0 then doc:Line('Local same-spec percentiles  /  '..table.concat(fields,'    '),false,'muted') end
end
-- Keep this check independent of the TOC version for partial installations.
if SlashCmdList then
 SLASH_FOREVERCOACHINGLOGSBUILD1='/fclogsbuild'
 SlashCmdList.FOREVERCOACHINGLOGSBUILD=function()
  local view=FC.myLogsView
  local run=view and view.model and view.model.fight
  local raid=run and run.raid
  local attempts=raid and raid.attempts
  print(('FC My Logs • unified 1 • %s • %d attempts • %d choices'):format(
   not run and 'no selection' or run.native and 'native' or attempts and 'imported raid' or 'comparison',
   attempts and #attempts or 0,run and view.options and #view.options or 0))
 end
end

function FC:BuildMyLogsPage(parent)
 local Theme=self.ClassicTheme;local M=Theme.METRICS
 local document=Theme:Document(parent,M.documentTop-32,'report')
 local toolbar=Theme:Toolbar(parent,M.toolbarTop-26,M.pagePadding)
 local header=Theme:Toolbar(parent,M.toolbarTop,M.pagePadding)
 local fight=self:GuidePicker(parent,0,0,240,function(key)FC.MyLogs:SetFight(key)end)
 local spec=self:GuidePicker(parent,0,0,135,function(key)FC.MyLogs:SetSpec(key)end,true)
 local logging=Theme:NewButton(parent,'Start logging',100)
 local view={parent=parent,document=document,fightPicker=fight,specPicker=spec,loggingButton=logging};FC.myLogsView=view
 local scope,attemptScope='overall'
 local encounter=self:GuidePicker(parent,0,0,220,function(value)scope=value;attemptScope=nil;view.refresh()end)
 local attempt=self:GuidePicker(parent,0,0,130,function(value)attemptScope=value;view.refresh()end)
 view.attemptPicker=attempt
 toolbar:Add(fight,0);toolbar:Add(spec,8);toolbar:Add(encounter,8);toolbar:Add(attempt,8);toolbar:SetFlexible(fight,180)
 view.sectionPicker=encounter
 local report=FC:NewReportControls(document,function()view.refresh()end,true,true)
 view.reportControls=report
 local showExample=false
 local sources=Theme:Segmented(document.content,{'Your details','Optimization details'},function(index)
  showExample=index==2;view.refresh()
 end)
 local categories=Theme:Segmented(parent,{'Import','Check latest review'},function(index)
  view.notice=nil
  if index==1 then FC.MyLogs:CloseReview()
  else
   view.optionsRun=nil;view.lastScope=nil
   local ok,message=FC.MyLogs:OpenLatestSavedReview()
   if not ok then view.notice=message end
  end
  view.refresh()
 end)
 view.categories=categories
 header:Add(categories,0);header:Add(logging,10)
 local function copyBox(value)
  local box=CreateFrame('EditBox',nil,document.content,'InputBoxTemplate');box:SetAutoFocus(false);box:SetHeight(24);box:SetText(value)
  box:SetScript('OnEscapePressed',function(self)self:ClearFocus()end)
  box:SetScript('OnEditFocusGained',function(self)self:HighlightText()end)
  return box
 end
 local export=Theme:NewButton(parent,'Export logs',96)
 local link=Theme:NewButton(parent,'Link parse',90)
 header:Add(export,8);header:Add(link,6)
 local back=Theme:NewButton(parent,'Back to My Logs',135)
 header:Add(back,6)
 view.sharedBack=back
 back:SetScript('OnClick',function()view.shared=nil;view.refresh()end)
 local field=copyBox('')
 local share=copyBox('')
 share:SetMaxLetters(0)
 view.shareField=share
 field:SetMaxLetters(0)
 view.exportButton,view.parseButton,view.transferField=export,link,field
 local function toggle(mode)
  view.transfer=view.transfer~=mode and mode or nil
  view.notice=nil
  view.refresh()
  if view.transfer and field:IsShown() then
   local box=share:IsShown() and share or field
   box:SetFocus();box:HighlightText()
  end
 end
 export:SetScript('OnClick',function()toggle('export')end)
 link:SetScript('OnClick',function()toggle('parse')end)
 field:SetScript('OnEscapePressed',function(self) self:ClearFocus();view.transfer=nil;view.refresh() end)
 field:SetScript('OnEnterPressed',function(self)
  if view.transfer~='parse' then return end
  local ok,msg=FC.MyLogs:AttachParse(view.model.fight,view.transferScope,self:GetText())
  view.notice=msg
  if ok then self:ClearFocus();view.transfer=nil end
  view.refresh()
 end)
 local function transferRow(run,label,attemptNumber)
  local result=FC.MyLogs:LinkedParse(run,view.transferScope)
  view.linkedResult=result
  if view.transfer=='export' then
   if view.yourAnalysis and view.yourAnalysis.boss then
    local token=FC.MyLogs:FightLink(view.yourAnalysis,attemptNumber,result)
    if token then
     document:Line('Ctrl+C to share your name and fight summary in chat. Open with /fcfight followed by the code.')
     share:SetText(token);share:Show();document:AddWidget(share,28)
    else document:Line('Summary too long for chat. Use JSON below.') end
   end
   local text=FC.MyLogs:ExportReview(run,view.yourAnalysis,label,attemptNumber)
   if not text then document:Line('No personal data available for this selection.');return end
   document:Line('Your review (JSON). Press Ctrl+C to copy. This is not a raw combat log for uploading.')
   field:SetText(text)
   if field:GetText()~=text then field:SetText('');document:Line('Too large to copy. Select a smaller encounter.');return end
  elseif view.transfer=='parse' then
   document:Line('Paste the FCWCL1 result from the optional Warcraft Logs helper and press Enter.')
   field:SetText('')
  else return end
  field:Show();document:AddWidget(field,28)
 end
 local reference=copyBox('')
 local rotationGuide=copyBox('')
 local importRow=CreateFrame('Frame',nil,document.content)
 local actions=CreateFrame('Frame',nil,document.content)
 local favorite=Theme:NewButton(actions,'Favorite',140)
 local delete=Theme:NewButton(actions,'Delete',145)
 local cancel=Theme:NewButton(actions,'Cancel',90)
 actions:SetHeight(favorite:GetHeight())
 favorite:SetPoint('TOPLEFT')
 delete:SetPoint('LEFT',favorite,'RIGHT',8,0)
 cancel:SetPoint('LEFT',delete,'RIGHT',8,0)
 local pending
 local function selected()
  return view.model and view.model.fight
 end
 favorite:SetScript('OnClick',function()
  pending=nil
  FC.MyLogs:ToggleFavorite(selected())
  view.refresh()
 end)
 cancel:SetScript('OnClick',function()pending=nil;view.refresh()end)
 delete:SetScript('OnClick',function()
  local run=selected()
  if not run then return end
  if pending==(run.visit or run) then
   local ok,message=FC.MyLogs:DeleteRecording(run)
   view.notice=ok and 'Recording deleted.' or message
   pending=nil
   view.transfer=nil
  else
   pending=run.visit or run
  end
  view.refresh()
 end)
 local import=Theme:NewButton(importRow,'Import logs',200)
 import:SetHeight(36);import:SetNormalFontObject('GameFontHighlightLarge');import:SetHighlightFontObject('GameFontHighlightLarge')
 import.themeStaticHover=true
 Theme:OutlineOnHover(import)
 importRow:SetHeight(import:GetHeight())
 import:SetPoint('TOPLEFT',importRow,'TOPLEFT',0,0)
 Theme:SetSelected(import,true)
 view.loadLatestButton=import
 local owner=parent:GetParent()
 local function indexReady()
  if FC.myLogsView==view and parent:GetParent()==owner then view.refresh() end
 end
 function view.refresh()
  actions:Hide()
  if view.shared or not FC.MyLogs.reviewOpen then pending=nil end
  report:Hide()
  field:Hide();share:Hide();export:Hide();link:Hide()
  categories:SetShown(not view.shared);logging:SetShown(not view.shared);back:SetShown(view.shared~=nil)
  if view.shared then
   view.transfer=nil
   for _,w in ipairs({fight,spec,encounter,attempt,importRow,reference,rotationGuide,sources}) do w:Hide() end
   document:Reset();document:ReportHeading('Shared fight')
   for _,line in ipairs(view.shared) do document:Line(line) end
   document:Line('Player-supplied summary. Missing values are shown as dashes. Meter totals may include adds. Excluded from rankings.',false,'muted')
   document:Finish();return
  end
  local reviewing=FC.MyLogs.reviewOpen==true
  categories:Select(reviewing and 2 or 1)
  fight:SetShown(reviewing);spec:SetShown(reviewing);encounter:SetShown(reviewing);attempt:Hide()
  importRow:SetShown(not reviewing)
  logging:SetText(FC.WarcraftLogs:GetLogging() and 'Stop logging' or 'Start logging')
  reference:Hide();rotationGuide:Hide()
  sources:Hide()
  if not reviewing then
   view.transfer=nil
   view.model=nil;document:Reset()
   if view.notice then document:Line(view.notice,false,'caution')end
   document:Group('Dungeon & Raid Reviews','Play a dungeon or raid, then select Check latest review. Native recording is automatic. Start logging and Import are optional.')
   local instructions=FC.Localization and FC.Localization:Text('my_logs.full_import') or 'For a full combat log, use Watch My Logs and click Import logs when the helper has prepared the review. WoW reloads the interface to read the file.'
   document:Line(instructions,false,'muted')
   document:AddWidget(importRow,importRow:GetHeight())
   document:Finish()
   return
  end
  local model=FC.MyLogs:GetModel(indexReady)
  local waiting=model.needsReports and FC.WarcraftLogs:NeedReports(parent,view.refresh)
  -- Loaded at once or not installed: build the page with what there is.
  if model.needsReports and not waiting then model=FC.MyLogs:GetModel(indexReady) end
  view.waiting=waiting~=nil
  if waiting then model.message=waiting end
  view.model=model;document:Reset()
  if FC.RecordJourneyDungeonReview and reviewing and model.ready and not model.loading and model.fight and not model.fight.native and parent:IsVisible() then
   FC:RecordJourneyDungeonReview(model)
  end
  -- Keep the compact instance/date caption, identify native runs in the open list.
  local choices,caption,hasNative={},nil,false
  for i,entry in ipairs(model.fights) do
   if entry.value==model.selectedFight then caption=entry.label end
   if entry.native then
    hasNative=true
    choices[i]={value=entry.value,label='Native • '..entry.label,tooltip=entry.tooltip}
   else choices[i]=entry end
  end
  fight:SetOptions(choices,model.selectedFight,'Choose an instance review')
  if caption then fight:SetText(caption) end
  spec:SetOptions(model.specs,model.selectedSpec,'Reference spec')
  if view.notice then document:Line(view.notice,false,'caution')end
  local current=model.fight
  if not current or pending~=(current.visit or current) then pending=nil end
  if current then
   local source=(current.native or current.quickReview) and 'Native recording' or 'Imported recording'
   document:Line(pending and 'Permanently delete this recording and its attempts?' or source,false,pending and 'caution' or 'muted')
   favorite:SetText((current.visit or current).favorite and 'Unfavorite' or 'Favorite')
   delete:SetText(pending and 'Confirm deletion' or 'Delete')
   cancel:SetShown(pending~=nil)
   actions:Show()
   document:AddWidget(actions,actions:GetHeight())
  end
  local importedRaid=current and current.raid and current.raid.attempts
  local personal=current and (current.native or type(importedRaid)=='table')
  if not personal then
   document:Line(model.message,false,'muted')
   if FC.WarcraftLogs.reportsMissing then document:Line(FC.WarcraftLogs.REPORTS_MISSING,false,'caution') end
  end
  if model.ready then
   local run=model.fight
   spec:SetShown(not personal)
   -- The toolbar allocates space even for a hidden picker.
   encounter:ClearAllPoints()
   encounter:SetPoint('LEFT',personal and fight or spec,'RIGHT',8,0)
   attempt:ClearAllPoints()
   attempt:SetPoint('LEFT',encounter,'RIGHT',8,0)
   if run.quickReview then
    document:Line('In-game capture. The Overall rate uses the span between the first and last captured pulls. Detailed events may be unavailable.',false,'muted')
   end
   if view.lastRun~=run and not (run.native and view.lastRun and view.lastRun.visit==run.visit) then
    scope='overall';attemptScope=nil;showExample=false;view.lastRun=run;view.lastScope=nil
   end
   if run.native and view.optionsRun and view.optionsRun.visit==run.visit then
    run=view.optionsRun
    model.fight=run
   end
   if view.optionsRun~=run or view.optionsReference~=model.reference then
    view.optionsRun=run;view.optionsReference=model.reference
    view.options=FC:GetReviewEncounterOptions(run,model.reference)
   end
   local selected=view.options[1]
   for _,option in ipairs(view.options) do if option.value==scope then selected=option;break end end
   scope=selected.value
   encounter:SetOptions(view.options,scope,'Choose encounter')
   local attempts=selected.attempts
   local analysisScope,attemptNumber=scope,nil
   if attempts and #attempts>1 then
    attemptNumber=#attempts
    for i,item in ipairs(attempts) do if item.value==attemptScope then attemptNumber=i;break end end
    analysisScope=attempts[attemptNumber].value
    attempt:SetOptions(attempts,analysisScope,'Choose attempt')
    attempt:Show()
   end
   export:Show()
   link:SetShown(FC.MyLogs:CanLinkParse(run,analysisScope))
   if view.transferRun~=run.id or view.transferScope~=analysisScope then view.transfer=nil;view.notice=nil end
   view.transferRun,view.transferScope=run.id,analysisScope
   if personal then
    if view.lastScope~=analysisScope then
     view.analysis=FC:BuildReportAnalysis(run,analysisScope,false)
     view.lastScope=analysisScope
    end
    view.yourAnalysis=view.analysis
    view.referenceRun,view.referenceAnalysis=nil,nil
    export:SetShown(view.analysis~=nil)
    local number=attemptNumber or (importedRaid and attempts and 1 or nil)
    if view.analysis then transferRow(run,selected.label,number) end
    document:ReportHeading(selected.label)
    if view.analysis and view.analysis.recovered then
     local boss=view.analysis.boss
     document:Line('Local combat log recovery. Overall includes downtime and counts overlapping boss events once. Trash covers time outside encounters.',false,'muted')
     if boss then document:Line((boss.outcome=='success' and 'Kill' or 'Wipe')..('  /  %.1fs'):format(boss.seconds)) end
    elseif run.native then
     if attempts and view.analysis then bossSummary(document,view.analysis,view.linkedResult)
     elseif run.entryFragment then
      document:Line('This short entry was saved while the instance was loading. Select the other visit on the same date for the dungeon report.',false,'muted')
     elseif #view.options>2 then document:Line('Native recording • Select a boss for Next pull coaching.',false,'muted')
     else document:Line('No boss markers for this visit. Overall includes any recorded pulls.',false,'muted') end
    elseif number and attempts[number].fight then
     local a=attempts[number].fight
     document:Line(('Attempt %d • %s • %.1fs'):format(number,a.kill and 'Kill' or 'Wipe',(a['end']-a.start)/1000))
    elseif scope=='overall' then
     local kills=0
     for _,a in ipairs(importedRaid) do if a.kill then kills=kills+1 end end
     local function count(n,label) return n..' '..label..(n==1 and '' or 's') end
     document:Line(count(#importedRaid,'attempt')..' • '..count(kills,'kill')..' • '..count(#importedRaid-kills,'wipe')..'. Overall rates include downtime.',false,'muted')
    end
    if importedRaid then
     if attempts then document:Line('Next pull') end
     document:Line(hasNative and 'Imported log • For coaching, choose a run marked Native in the left menu and select a boss.'
      or 'Imported log • No native runs saved for this character. Use /fcnative health to check recording.',false,'muted')
    end
    if view.analysis then report:Draw(view.analysis,selected.label)
    else document:Line('No matching personal combat segment for this selection.',false,'muted') end
    document:Finish()
    return
   end
   if view.lastScope~=analysisScope or view.lastReference~=model.reference or view.lastSpec~=model.selectedSpec then
    view.yourAnalysis=FC:BuildReportAnalysis(run,analysisScope,false,selected.keys)
    if run.raid then
     view.referenceRun=model.reference
     view.referenceAnalysis=FC:BuildReportAnalysis(model.reference,'overall',true)
    else
     view.referenceRun,view.referenceAnalysis=FC:ResolveOptimizationReport(model.reference,model.selectedSpec,run.dungeonKey,
      scope,model.selectedRole=='healer' and 'hps' or 'dps',selected.keys)
    end
    local peer=view.referenceRun
    if peer and peer~=model.reference and (peer.role~=model.selectedRole or peer.difficulty~=10
      or peer.key==run.id or not run.reportRole and run.difficulty~=1) then
     view.referenceRun,view.referenceAnalysis=nil,nil
    end
    view.lastScope=analysisScope;view.lastReference=model.reference;view.lastSpec=model.selectedSpec
   end
   local section=report.section or report.metric
   transferRow(run,selected.label,attemptNumber)
   document:ReportHeading(selected.label..' comparison')
   document:Tiles({
    {name='Your run',why=output(view.yourAnalysis,section)},
    {name='Optimization reference',why=output(view.referenceAnalysis,section)},
   })
   sources:Show();sources:Select(showExample and 2 or 1)
   document:AddWidget(sources,26)
   local peer=view.referenceRun
   local url=peer and (peer.link or peer.scenario and peer.scenario.sourceURL)
   if url then
    document:Line('Optimization source on Warcraft Logs',false,'muted')
    reference:SetText(url);reference:Show();document:AddWidget(reference,28)
   end
   view.analysis=showExample and view.referenceAnalysis or not showExample and view.yourAnalysis or nil
   report:Draw(view.analysis,selected.label)
   if run.raid then
    if model.missing then document:Line(model.missing,false,'muted') end
    document:Line(run.quickReview and 'In-game raid review. Detailed report data is available in Archon.'
     or 'Imported raid summary. Phase, target and assignment differences can affect throughput.',false,'muted')
   elseif not showExample then
   local review=FC.MyLogs:GetSectionReview(model,view.yourAnalysis,view.referenceAnalysis,view.referenceRun,analysisScope,selected.keys,section)
   if review.summary then document:Group(selected.label..' review',review.summary) end
   if review.good then document:Group('What you did well',review.good,true) end
   if review.next then document:Group('Next Run Review',review.next,true) end
   if review.rotationGuideURL then
    document:Line('Wowhead Forever rotation guide. Select the link and press Ctrl+C to copy it.',false,'muted')
    rotationGuide:SetText(review.rotationGuideURL);rotationGuide:Show();document:AddWidget(rotationGuide,28)
   end
   if scope=='overall' and (section=='damage' or section=='healing') then
    if model.difficultyNotice then document:Line(model.difficultyNotice,false,'caution')end
    if model.runNotice then document:Line(model.runNotice,false,'muted')end
    if model.missing then document:Line(model.missing,false,'caution')end
   end
   end
  else
   encounter:SetOptions({},nil,'Choose encounter')
  end
  document:Finish()
 end
 import:SetScript('OnClick',function()
  local ok,message=FC.MyLogs:LoadLatestReview()
  if not ok then view.notice=message;view.refresh()end
 end)
 logging:SetScript('OnClick',function()local ok,message=FC.WarcraftLogs:SetLogging(not FC.WarcraftLogs:GetLogging());view.notice=not ok and message or nil;view.refresh()end)
 local function openReview(to)
  if to and to.review then
   local ok,message=FC.MyLogs:OpenLatestSavedReview()
   if not ok then view.notice=message end
  else
   FC.MyLogs:OpenNativeReview()
  end
 end
 openReview(parent.journeyDestination)
 if FC.RecordJourneyDungeonReview then
  parent:HookScript('OnShow',function()
   local model=view.model
   if FC.MyLogs.reviewOpen and model and model.ready and not model.loading and model.fight and not model.fight.native then FC:RecordJourneyDungeonReview(model) end
  end)
 end
 view.refresh()
 parent.refreshLanguage=view.refresh
 parent.reopen=function(to)
  view.notice,view.shared,view.transfer=nil,nil,nil
  scope,attemptScope,showExample='overall',nil,false
  openReview(to);view.refresh()
 end
 parent:HookScript('OnShow',function()if view.waiting then view.refresh()end end)
 return view
end
