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
function FC:BuildMyLogsPage(parent)
 local Theme=self.ClassicTheme;local M=Theme.METRICS
 local document=Theme:Document(parent,M.documentTop-32,'report')
 local toolbar=Theme:Toolbar(parent,M.toolbarTop-26,M.pagePadding)
 local header=Theme:Toolbar(parent,M.toolbarTop,M.pagePadding)
 local fight=self:GuidePicker(parent,0,0,240,function(key)FC.MyLogs:SetFight(key)end)
 local spec=self:GuidePicker(parent,0,0,135,function(key)FC.MyLogs:SetSpec(key)end,true)
 local logging=Theme:NewButton(parent,'Start logging',100)
 local view={parent=parent,document=document,fightPicker=fight,specPicker=spec,loggingButton=logging};FC.myLogsView=view
 local scope='overall'
 local encounter=self:GuidePicker(parent,0,0,220,function(value)scope=value;view.refresh()end)
 toolbar:Add(fight,0);toolbar:Add(spec,8);toolbar:Add(encounter,8);toolbar:SetFlexible(fight,180)
 view.sectionPicker=encounter
 local report=FC:NewReportControls(document,function()view.refresh()end,true)
 view.reportControls=report
 local showExample=false
 local sources=Theme:Segmented(document.content,{'Your details','Optimization details'},function(index)
  showExample=index==2;view.refresh()
 end)
 local categories=Theme:Segmented(parent,{'Import','Check latest review'},function(index)
  view.notice=nil
  if index==1 then FC.MyLogs:CloseReview()
  else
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
 local reference=copyBox('')
 local rotationGuide=copyBox('')
 local reportCode=copyBox('')
 if reportCode.SetMaxLetters then reportCode:SetMaxLetters(16000) end
 local importReport=Theme:NewButton(document.content,'Import report code',144)
 view.reportCodeBox=reportCode
 view.importReportButton=importReport
 local function submitReport()
  local ok,message=FC.MyLogs:ImportReport(reportCode:GetText())
  if ok then reportCode:SetText('');reportCode:ClearFocus() end
  view.notice=message
  view.refresh()
 end
 importReport:SetScript('OnClick',submitReport)
 reportCode:SetScript('OnEnterPressed',submitReport)
 local importRow=CreateFrame('Frame',nil,document.content)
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
  report:Hide()
  local reviewing=FC.MyLogs.reviewOpen==true
  categories:Select(reviewing and 2 or 1)
  fight:SetShown(reviewing);spec:SetShown(reviewing);encounter:SetShown(reviewing)
  importRow:SetShown(not reviewing)
  reportCode:SetShown(not reviewing);importReport:SetShown(not reviewing)
  logging:SetText(FC.WarcraftLogs:GetLogging() and 'Stop logging' or 'Start logging')
  reference:Hide();rotationGuide:Hide()
  sources:Hide()
  if not reviewing then
   view.model=nil;document:Reset()
   if view.notice then document:Line(view.notice,false,'caution')end
   document:Group('Dungeon & Raid Reviews','Dungeon reviews can open automatically after a completed dungeon. Import a supported Warcraft Logs raid review to study an individual raid boss.')
   document:Line('For a full combat log, use Watch My Logs and click Import logs when the helper has prepared the review. WoW reloads the interface to read the file.',false,'muted')
   document:AddWidget(importRow,importRow:GetHeight())
   document:Line('Paste a review code from the Warcraft Logs report importer for a completed dungeon or raid boss.',false,'muted')
   document:AddWidget(reportCode,24)
   document:AddWidget(importReport,importReport:GetHeight())
   document:Line('Open Check latest review to revisit imported dungeon runs and raid boss fights.',false,'muted')
   document:Finish()
   return
  end
  local model=FC.MyLogs:GetModel(indexReady);view.model=model;document:Reset()
  if FC.RecordJourneyDungeonReview and reviewing and model.ready and not model.loading and model.fight and parent:IsVisible() then
   FC:RecordJourneyDungeonReview(model)
  end
  fight:SetOptions(model.fights,model.selectedFight,'Choose an instance review');spec:SetOptions(model.specs,model.selectedSpec,'Reference spec')
  if view.notice then document:Line(view.notice,false,'caution')end
  document:Line(model.message,false,'muted')
  if model.ready then
   local run=model.fight
   if run.quickReview then
    document:Line('In-game capture. The Overall rate uses the span between the first and last captured pulls. Detailed events may be unavailable.',false,'muted')
   end
   if view.lastRun~=run then scope='overall';showExample=false;view.lastRun=run;view.lastScope=nil end
   if view.optionsRun~=run or view.optionsReference~=model.reference then
    view.optionsRun=run;view.optionsReference=model.reference
    view.options=FC:GetReviewEncounterOptions(run,model.reference)
   end
   local selected=view.options[1]
   for _,option in ipairs(view.options) do if option.value==scope then selected=option;break end end
   scope=selected.value
   encounter:SetOptions(view.options,scope,'Choose encounter')
   if view.lastScope~=scope or view.lastReference~=model.reference or view.lastSpec~=model.selectedSpec then
    view.yourAnalysis=FC:BuildReportAnalysis(run,scope,false,selected.keys)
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
    view.lastScope=scope;view.lastReference=model.reference;view.lastSpec=model.selectedSpec
   end
   local section=report.section or report.metric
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
    document:Line('Imported raid summary. Phase, target and assignment differences can affect throughput.',false,'muted')
   elseif not showExample then
   local review=FC.MyLogs:GetSectionReview(model,view.yourAnalysis,view.referenceAnalysis,view.referenceRun,scope,selected.keys,section)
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
 if parent.journeyDestination and parent.journeyDestination.review then
  local ok,message=FC.MyLogs:OpenLatestSavedReview()
  if not ok then view.notice=message end
 end
 if FC.RecordJourneyDungeonReview then
  parent:HookScript('OnShow',function()
   local model=view.model
   if FC.MyLogs.reviewOpen and model and model.ready and not model.loading and model.fight then FC:RecordJourneyDungeonReview(model) end
  end)
 end
 view.refresh()
 parent.refreshLanguage=view.refresh
 return view
end
