local FC=ForeverCoaching
local CreateFrame=FC.CreateLocalizedFrame or CreateFrame
function FC:BuildMyLogsPage(parent)
 local Theme=self.ClassicTheme;local M=Theme.METRICS
 local document=Theme:Document(parent,M.documentTop);local toolbar=Theme:Toolbar(parent,M.toolbarTop,M.pagePadding)
 local fight=self:GuidePicker(parent,0,0,240,function(key)FC.MyLogs:SetFight(key)end)
 local spec=self:GuidePicker(parent,0,0,135,function(key)FC.MyLogs:SetSpec(key)end)
 local role=self:GuidePicker(parent,0,0,90,function(key)FC.MyLogs:SetRole(key)end)
 local logging=Theme:NewButton(parent,'Start logging',100);local import=Theme:NewButton(parent,'Import report',100)
 toolbar:Add(fight,0);toolbar:Add(spec,8);toolbar:Add(role,8);toolbar:Add(logging,8);toolbar:Add(import,8);toolbar:SetFlexible(fight,180)
 local view={parent=parent,document=document,fightPicker=fight,specPicker=spec,rolePicker=role,loggingButton=logging,importButton=import};FC.myLogsView=view
 local function copyBox(value)
  local box=CreateFrame('EditBox',nil,document.content,'InputBoxTemplate');box:SetAutoFocus(false);box:SetHeight(24);box:SetText(value)
  box:SetScript('OnEscapePressed',function(self)self:ClearFocus()end)
  box:SetScript('OnEditFocusGained',function(self)self:HighlightText()end)
  return box
 end
 local archon=copyBox('https://www.archon.gg/download')
 local helper=copyBox('Interface\\AddOns\\ForeverCoaching\\Helpers\\Create-Import-Shortcut.cmd')
 local reference=copyBox('')
 local getMetadata=C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata
 local importURL=getMetadata and getMetadata('ForeverCoaching','X-ForeverCoaching-Import-URL')
 local service=copyBox(importURL or '')
 local code=copyBox('');code:SetMaxLetters(16000)
 local submit=Theme:NewButton(document.content,'Import review code',150)
 local localImport=Theme:NewButton(document.content,'Import a local file',150)
 local loadLatest=Theme:NewButton(document.content,'Load latest review',150)
 view.codeInput=code;view.submitImport=submit;view.loadLatestButton=loadLatest
 function view.refresh()
  local model=FC.MyLogs:GetModel();view.model=model;document:Reset()
  for _,widget in ipairs({archon,helper,reference,service,code,submit,localImport,loadLatest})do widget:Hide()end
  fight:SetOptions(model.fights,model.selectedFight,'Choose a dungeon run');spec:SetOptions(model.specs,model.selectedSpec,'Reference spec')
  role:SetOptions(model.roles,model.selectedRole,'Role')
  logging:SetText(FC.WarcraftLogs:GetLogging() and 'Stop logging' or 'Start logging');toolbar:Layout()
  if view.notice then document:Line(view.notice,false,'caution')end
  document:Line(model.message,false,'muted')
  loadLatest:Show();document:AddWidget(loadLatest,28)
  if view.importGuide or not model.ready then
   document:Group('Import from Warcraft Logs','Copy a public report link from Archon. Open the report importer in your browser, choose your completed dungeon and character, then paste the generated review code here.')
   if importURL and importURL~='' then
    service:Show();document:AddWidget(service,28)
   else
    document:Line('The report importer has no public web address configured in this build.',false,'muted')
   end
   code:Show();document:AddWidget(code,28)
   submit:Show();document:AddWidget(submit,28)
   localImport:Show();document:AddWidget(localImport,28)
  end
  if view.localGuide and (view.importGuide or not model.ready) then
   document:Group('Automatic local import','Start Watch Forever Logs from your desktop before playing. Archon can log as usual. After leaving a dungeon, wait for the helper to prepare the run, then choose Load latest review.')
   document:Group('Set up the desktop shortcuts once','Open the ForeverCoaching addon folder in your addon manager or game folder. In Helpers, double-click Create-Import-Shortcut.cmd. You can also use the Import Forever Logs shortcut for a manual import.')
   helper:Show();document:AddWidget(helper,28)
   document:Group('Archon recommended','Install Archon to upload or live-log your runs to Warcraft Logs. Configure combat logging and select the Forever service in Archon. Importing the local file here works separately and needs no Warcraft Logs API credentials. The local helper requires Node.js.')
   archon:Show();document:AddWidget(archon,28)
  end
  if not model.ready and #model.fights==0 then
   document:Group('Sample Next Run Review','Example only. You used a class cooldown once. The reference used it twice over a similar window. Next run, look for a safe opportunity for a second use.',true)
  end
  if model.ready then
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
    document:Group('Class ability use',model.abilityUse,true)
   end
  end
  document:Finish()
 end
 import:SetScript('OnClick',function()view.importGuide=not view.importGuide;view.refresh()end)
 localImport:SetScript('OnClick',function()view.localGuide=not view.localGuide;view.refresh()end)
 loadLatest:SetScript('OnClick',function()
  local ok,message=FC.MyLogs:LoadLatestReview()
  if not ok then view.notice=message;view.refresh()end
 end)
 local function importCode()
  local ok,message=FC.MyLogs:ImportReport(code:GetText())
  view.notice=message
  if ok then code:SetText('');code:ClearFocus();view.importGuide=false end
  view.refresh()
 end
 code:SetScript('OnEnterPressed',importCode)
 submit:SetScript('OnClick',importCode)
 logging:SetScript('OnClick',function()local ok,message=FC.WarcraftLogs:SetLogging(not FC.WarcraftLogs:GetLogging());view.notice=not ok and message or nil;view.refresh()end)
 view.refresh();return view
end
