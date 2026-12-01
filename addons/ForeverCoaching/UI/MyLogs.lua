local FC=ForeverCoaching
local CreateFrame=FC.CreateLocalizedFrame or CreateFrame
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
 local report=FC:NewReportControls(document,function()view.refresh()end)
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
 local importRow=CreateFrame('Frame',nil,document.content)
 local import=Theme:NewButton(importRow,'Import logs',200)
 import:SetHeight(36);import:SetNormalFontObject('GameFontHighlightLarge')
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
  logging:SetText(FC.WarcraftLogs:GetLogging() and 'Stop logging' or 'Start logging')
  reference:Hide()
  if not reviewing then
   view.model=nil;document:Reset()
   if view.notice then document:Line(view.notice,false,'caution')end
   document:Group('Load your dungeon review','After you leave the dungeon, wait for "Dungeon review prepared" in the Watch My Logs window. Then click Import logs. WoW reloads the interface and opens the newly imported review.')
   document:AddWidget(importRow,importRow:GetHeight())
   document:Finish()
   return
  end
  local model=FC.MyLogs:GetModel(indexReady);view.model=model;document:Reset()
  fight:SetOptions(model.fights,model.selectedFight,'Choose a dungeon run');spec:SetOptions(model.specs,model.selectedSpec,'Reference spec')
  if view.notice then document:Line(view.notice,false,'caution')end
  document:Line(model.message,false,'muted')
  if model.ready then
   local run=model.fight
   if view.lastRun~=run then scope='overall';view.lastRun=run;view.lastScope=nil end
   local scopes={{value='overall',label='Overall dungeon'}}
   local trash,trashCount=false,0
   for index,pull in ipairs(run.segments or {}) do
    if pull.kind=='trash' then
     if not trash then scopes[#scopes+1]={value='trash',label='All trash'};trash=true end
     trashCount=trashCount+1
    end
    local label=pull.kind=='trash' and ('Trash pull '..trashCount) or pull.name..(pull.kill and '' or ' / attempt')
    scopes[#scopes+1]={value='pull:'..index,label=label:gsub('|','||')}
   end
   encounter:SetOptions(scopes,scope,'Choose encounter')
   if view.lastScope~=scope then
    view.analysis=FC:BuildReportAnalysis(run,scope,false);view.lastScope=scope;report.page=1
   end
   report:Draw(view.analysis)
   if scope=='overall' and report.metric=='summary' and model.outputHeading then
   if model.next then document:Group('Next Run Review',(model.observation and (model.observation..'\n') or '')..model.next,true)end
   document:Group(model.outputHeading,'You: '..model.yourOutput..(model.referenceOutput and ('\nTop matching catalog example: '..model.referenceOutput) or ''),true)
   if model.referenceURL then
    document:Line('Warcraft Logs reference',false,'muted')
    reference:SetText(model.referenceURL);reference:Show();document:AddWidget(reference,28)
   end
   if model.difficultyNotice then document:Line(model.difficultyNotice,false,'caution')end
   if model.runNotice then document:Line(model.runNotice,false,'muted')end
   if model.missing then document:Line(model.missing,false,'caution')else
    document:Line('Level, gear, talents, group composition and route affect recorded output. Healing also depends on incoming damage and assignments. This review compares recorded output and class-ability counts.',false,'muted')
    document:Group('What you did well',model.good,true)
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
 view.refresh();return view
end
