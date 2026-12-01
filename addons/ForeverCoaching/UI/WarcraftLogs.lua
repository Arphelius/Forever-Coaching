local FC=ForeverCoaching
local CreateFrame=FC.CreateLocalizedFrame or CreateFrame
local unpack=unpack or table.unpack
local function key(text)return tostring(text or ''):lower():gsub('[^%w]','')end
local function clean(text)return tostring(text or ''):gsub('[%c]',' '):gsub('|','||')end
local function spellTexture(id)
 if not id then return end
 return C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(id)
  or GetSpellTexture and GetSpellTexture(id)
end
local function spellIcon(id)
 local texture=spellTexture(id)
 return texture and ('|T'..texture..':15:15|t  ') or ''
end
local function short(value)
 if value==nil then return 'Unavailable' end
 if value>=1000000 then return string.format('%.1fm',value/1000000) end
 if value>=1000 then return string.format('%.1fk',value/1000) end
 return string.format('%.0f',value)
end
local metricFields={damageTaken=true,dispels=true,interrupts=true,deaths=true}
local function sum(spells)
 if not spells then return end
 local total=0
 for _,spell in ipairs(spells) do total=total+(spell.amount or 0) end
 return total
end
function FC:BuildReportAnalysis(run,scope,public,bossKeys)
 if not run then return end
 scope=scope or 'overall'
 local report={events={},spells={damage={},healing={},damageTaken={}},duration=0,partial=false}
 local parts=public and run.rotations or run.segments
 local map={damage={},healing={},damageTaken={}}
 local ranges,available={},{}
 local function addMetric(field,value)
  if type(value)~='number' then available[field]=false;return end
  report[field]=(report[field] or 0)+value
 end
 local function addSpells(field,spells)
  if type(spells)~='table' then return end
  for _,spell in ipairs(spells) do
   local id=spell.spellID or spell.name
   if id and type(spell.amount)=='number' then
    local row=map[field][id]
    if not row then
     row={name=public and spell.name or clean(spell.name),spellID=spell.spellID,amount=0};map[field][id]=row
     report.spells[field][#report.spells[field]+1]=row
    end
    row.amount=row.amount+spell.amount
   end
  end
 end
 for index,part in ipairs(parts or {}) do
  local selected=scope=='overall' or scope=='trash' and part.kind=='trash'
   or scope=='pull:'..index or scope:sub(1,5)=='boss:' and part.kind=='boss'
    and (key(scope:sub(6))==key(part.name) or bossKeys and bossKeys[key(part.name)])
  if selected and (not public or type(part.start)=='number' and type(part['end'])=='number') then
   local duration=public and part['end']-part.start or part.duration
   local offset=public and part.start or (part.started-run.started)/1000
   ranges[#ranges+1]={offset,offset+duration}
   addSpells('damage',part.damage)
   addMetric('damage',sum(part.damage))
   addSpells('healing',public and part.healing or part.healingBySpell)
   addSpells('damageTaken',part.damageTakenBySpell)
   addMetric('healing',public and sum(part.healing) or not public and part.healing)
   for field in pairs(metricFields) do addMetric(field,part[field]) end
   local events=public and part.reportEvents or part.events
   if not events and public and part.fullSequence then events=part.steps;report.partial=true end
   if not events then report.partial=true end
   for _,event in ipairs(events or {}) do
    report.events[#report.events+1]={at=offset+event.at,last=event['end'] and offset+event['end'],kind=event.kind or 'cast',
     sequence=#report.events+1,name=public and event.name or clean(event.name),spellID=event.spellID,count=event.count,
     target=event.target and (public and event.target or clean(event.target)),effect=event.effect and clean(event.effect)}
   end
  end
 end
 table.sort(ranges,function(a,b)return a[1]<b[1]end)
 local previousEnd=0
 for _,range in ipairs(ranges) do
  report.duration=report.duration+math.max(0,range[2]-math.max(range[1],previousEnd))
  previousEnd=math.max(previousEnd,range[2])
 end
 report.timelineStart=scope~='overall' and ranges[1] and ranges[1][1] or 0
 report.timelineEnd=previousEnd
 for field in pairs(available) do report[field]=nil end
 if scope=='overall' then
  report.duration=run.duration or report.duration
  if public then
   report.damage=run.totalDamage or (run.metric=='dps' and run.performance and run.performance*report.duration) or report.damage
   report.healing=run.totalHealing or (run.metric=='hps' and run.performance and run.performance*report.duration) or report.healing
   report.deaths=run.recordedDeaths or report.deaths
  else
   report.damage=run.reportRole~='healer' and run.reportTotal or not run.reportRole and sum(run.damage) or report.damage
   report.healing=run.reportRole=='healer' and run.reportTotal or run.healing
   report.deaths=run.deaths or report.deaths
   if #ranges==0 then addSpells('damage',run.damage) end
   if not run.segments then report.castCounts=run.casts end
  end
 end
 if #ranges==0 and scope~='overall' then return end
 if #ranges==0 then report.partial=true end
 for _,spells in pairs(report.spells) do table.sort(spells,function(a,b)return a.amount>b.amount end) end
 table.sort(report.events,function(a,b)if a.at==b.at then return a.sequence<b.sequence end;return a.at<b.at end)
 return report
end

local function timeLabel(seconds)
 return string.format('%d:%02d',math.floor(seconds/60),math.floor(seconds%60))
end

local function newCastTimeline(parent)
 local frame=CreateFrame('Frame',nil,parent)
 frame:SetHeight(74)
 local rail=frame:CreateTexture(nil,'BACKGROUND')
 rail:SetPoint('LEFT',frame,'LEFT',16,-9);rail:SetPoint('RIGHT',frame,'RIGHT',-16,-9)
 rail:SetHeight(3);rail:SetColorTexture(.38,.57,.79,.8)
 local ticks,markers={},{}
 for i=1,5 do
  local tick=frame:CreateTexture(nil,'ARTWORK')
  tick:SetSize(1,13);tick:SetColorTexture(.48,.65,.82,.8)
  ticks[i]={line=tick,label=frame:CreateFontString(nil,'OVERLAY','GameFontHighlightSmall')}
 end
 function frame:Layout()
  if not self.events then return end
  local width=math.max(100,(self:GetWidth() or 0)-32)
  local span=self.last-self.first
  for i,tick in ipairs(ticks) do
   local fraction=(i-1)/4
   tick.line:ClearAllPoints();tick.line:SetPoint('CENTER',self,'LEFT',16+width*fraction,-9)
   tick.label:ClearAllPoints();tick.label:SetPoint('BOTTOM',tick.line,'TOP',0,15)
   tick.label:SetText(timeLabel(self.first+span*fraction-self.origin))
  end
  local groups={}
  for _,event in ipairs(self.events) do
   if event.at>=self.first and (event.at<self.last or self.final and event.at==self.last) then
    local x=width*(event.at-self.first)/span
    local group=groups[#groups]
    if not group or x-group.x>=29 then
     group={x=x,events={},count=0};groups[#groups+1]=group
    end
    group.events[#group.events+1]=event
    group.count=group.count+(event.count or 1)
   end
  end
  for i,group in ipairs(groups) do
   local marker=markers[i]
   if not marker then
    marker=CreateFrame('Button',nil,self);marker:SetSize(25,25)
    marker.icon=marker:CreateTexture(nil,'ARTWORK');marker.icon:SetAllPoints(marker)
    marker.badge=marker:CreateFontString(nil,'OVERLAY','GameFontNormalSmall')
    marker.badge:SetPoint('BOTTOMRIGHT',marker,'BOTTOMRIGHT',0,-2)
    marker:SetScript('OnEnter',function(button)
     GameTooltip:SetOwner(button,'ANCHOR_TOP')
     GameTooltip:SetText(button.group.count==1 and 'Recorded cast' or (button.group.count..' recorded casts'))
     for index=1,math.min(12,#button.group.events) do
      local event=button.group.events[index]
      local elapsed=event.at-button:GetParent().origin
      local timing=string.format('%d:%06.3f',math.floor(elapsed/60),elapsed%60)
      local count=event.count and event.count>1 and (' x'..event.count..' through '..timeLabel((event.last or event.at)-button:GetParent().origin)) or ''
      GameTooltip:AddLine(timing..'  '..event.name..count..(event.target and event.target~='' and (' / '..event.target) or ''),1,1,1,true)
     end
     if #button.group.events>12 then GameTooltip:AddLine('Zoom in to separate nearby casts.') end
     GameTooltip:Show()
    end)
    marker:SetScript('OnLeave',function()GameTooltip:Hide()end)
    markers[i]=marker
   end
   marker.group=group
   marker:ClearAllPoints();marker:SetPoint('CENTER',self,'LEFT',16+group.x,-9)
   marker.icon:SetTexture(spellTexture(group.events[1].spellID) or 'Interface\\Icons\\INV_Misc_QuestionMark')
   marker.badge:SetText(group.count>1 and tostring(group.count) or '')
   marker:Show()
  end
  for i=#groups+1,#markers do markers[i]:Hide();markers[i].group=nil end
  return #groups
 end
 frame:SetScript('OnSizeChanged',frame.Layout)
 return frame
end

function FC:NewReportControls(document,refresh)
 local theme=self.ClassicTheme
 local row=CreateFrame('Frame',nil,document.content)
 row:SetHeight(26)
 local control={metric='damage',page=1}
 local timeline=newCastTimeline(document.content)
 control.timeline=timeline
 local windows={4,16,64,256}
 local zoom=2
 local tabs=theme:Segmented(document.content,{'Damage Done','Healing Done'},function(index)
  control.metric=index==2 and 'healing' or 'damage';refresh()
 end)
 local previous=theme:NewButton(row,'Previous',72);previous:SetPoint('LEFT',row,'LEFT',0,0)
 local nextPage=theme:NewButton(row,'Next',54);nextPage:SetPoint('LEFT',previous,'RIGHT',4,0)
 local zoomIn=theme:NewButton(row,'Zoom in',70);zoomIn:SetPoint('LEFT',nextPage,'RIGHT',12,0)
 local zoomOut=theme:NewButton(row,'Zoom out',76);zoomOut:SetPoint('LEFT',zoomIn,'RIGHT',4,0)
 local page=nextPage:CreateFontString(nil,'OVERLAY','GameFontHighlightSmall');page:SetPoint('LEFT',zoomOut,'RIGHT',8,0)
 local function changeZoom(delta)
  local offset=(control.page-1)*windows[zoom]
  zoom=zoom+delta
  control.page=math.floor(offset/windows[zoom])+1;refresh()
 end
 zoomIn:SetScript('OnClick',function()changeZoom(-1)end)
 zoomOut:SetScript('OnClick',function()changeZoom(1)end)
 previous:SetScript('OnClick',function()control.page=control.page-1;refresh()end)
 nextPage:SetScript('OnClick',function()control.page=control.page+1;refresh()end)
 function control:Hide()tabs:Hide();row:Hide();timeline:Hide()end
 local function drawBreakdown(report,kind,label,rate)
   local total=report[kind]
   local perSecond=total and rate and report.duration>0 and string.format(' / %.1f %s',total/report.duration,rate) or ''
   document:Line(label..' / '..short(total)..perSecond,true)
   local entries={}
   local casts={}
   for _,event in ipairs(report.events) do
    if event.kind=='cast' and event.spellID then casts[event.spellID]=(casts[event.spellID] or 0)+(event.count or 1) end
   end
   for _,event in ipairs(report.castCounts or {}) do if event.spellID then casts[event.spellID]=event.count end end
   for _,spell in ipairs(report.spells[kind] or {}) do
    local share=total and total>0 and 100*spell.amount/total or 0
    local value=short(spell.amount)..(total and total>0 and string.format('  /  %.1f%%',share) or '')
    if report.duration>0 then value=value..string.format('  /  %.1f per sec',spell.amount/report.duration) end
    local count=kind~='damageTaken' and casts[spell.spellID]
    if count and count>0 then value=value..string.format('  /  %d casts  /  %s per cast',count,short(spell.amount/count)) end
    entries[#entries+1]={name=spellIcon(spell.spellID)..spell.name,value=value,share=share}
   end
   if #entries>0 then document:Meter('By ability',entries)
   else document:Line('No ability breakdown is available for this metric.',false,'muted') end
 end
 local function drawEvents(self,report,events,kind,label)
  document:Line(label..(kind~='cast' and (' / '..short(report[kind])) or ''),true)
  if #events==0 and kind=='cast' and #((report.castCounts) or {})>0 then
   document:Line('This import contains cast counts only. Reimport a raw log for timestamps.',false,'muted')
   for _,entry in ipairs(report.castCounts) do document:Line(clean(entry.name)..'  ×'..entry.count) end
  elseif #events==0 then
   if kind=='cast' or report[kind] and report[kind]>0 then document:Line('No timeline entries are available for this metric.',false,'muted') end
  else
   if kind=='cast' then
    local origin=report.timelineStart
    local ending=math.max(origin+1,report.timelineEnd,events[#events].at)
    if origin==0 then ending=math.max(ending,report.duration) end
    local span=windows[zoom]
    local count=math.ceil((ending-origin)/span)
    if self.timelineEvents~=report.events then
     self.timelineEvents=report.events
     self.page=math.floor((events[1].at-origin)/span)+1
    end
    self.page=math.max(1,math.min(count,self.page))
    local first=origin+(self.page-1)*span
    local last=math.min(ending,first+span)
    previous:SetEnabled(self.page>1);nextPage:SetEnabled(self.page<count)
    zoomIn:SetEnabled(zoom>1);zoomOut:SetEnabled(zoom<#windows)
    page:SetText(timeLabel(first-origin)..' – '..timeLabel(last-origin))
    row:Show();document:AddWidget(row,26)
    timeline.events=events;timeline.origin=origin;timeline.first=first;timeline.last=last;timeline.final=self.page==count
    timeline:Show();document:AddWidget(timeline,74)
    if timeline:Layout()==0 then
     document:Line('This time window has no recorded casts. Use Previous or Next to move along the timeline.',false,'muted')
    else
     document:Line(report.partial and 'Hover over an icon for cast details. Some older casts are grouped.' or 'Hover over an icon for spell and target details.',false,'muted')
    end
    return
   end
   document:Line('Time from start of run',false,'muted')
   for _,event in ipairs(events) do
    local leading=spellIcon(event.spellID)
    local suffix=event.count and event.count>1 and ('  ×'..event.count..' through '..string.format('%.1fs',event.last)) or ''
    document:Line(string.format('%02d:%06.3f  ',math.floor(event.at/60),event.at%60)..leading..event.name..suffix..
     (event.target and event.target~='' and ('  →  '..event.target) or '')..(event.effect and ('  /  '..event.effect) or ''))
   end
  end
 end
 function control:Draw(report)
  tabs:Show();tabs:Select(self.metric=='healing' and 2 or 1)
  document:AddWidget(tabs,26)
  row:Hide()
  timeline:Hide()
  if not report then document:Line('This encounter has no recorded report for the selected spec.',false,'muted');return end
  if self.metric=='healing' then drawBreakdown(report,'healing','Healing done','HPS')
  else drawBreakdown(report,'damage','Damage done','DPS') end
  local events={cast={},death={},dispel={},interrupt={}}
  for _,event in ipairs(report.events) do
   local list=events[event.kind]
   if list then list[#list+1]=event end
  end
  if report.partial then document:Line('This report contains summary data or grouped casts. Some details are unavailable.',false,'muted') end
  drawEvents(self,report,events.cast,'cast','Cast sequence')
  drawBreakdown(report,'damageTaken','Damage taken')
  drawEvents(self,report,events.death,'deaths','Deaths')
  drawEvents(self,report,events.dispel,'dispels','Dispels')
  drawEvents(self,report,events.interrupt,'interrupts','Interrupts')
 end
 return control
end

local function journalIndex()
 local journal=_G.ForeverDungeonJournal_NS
 local lookup={}
 for name in pairs(journal and journal.DB or {}) do lookup[key(name)]=name end
 return journal,lookup
end
local function journalEntry(journal,lookup,dungeon)
 if not journal or not dungeon then return end
 local name=lookup[key(dungeon.name)]
 for _,alias in ipairs(dungeon.aliases or {}) do name=name or lookup[key(alias)] end
 if name then return journal.DB[name],journal.DUNGEON_HOME_ART and journal.DUNGEON_HOME_ART[name],
  journal.DUNGEON_HOME_TEXCOORD and journal.DUNGEON_HOME_TEXCOORD[name],name end
end
function FC:GetReviewEncounterOptions(run,reference)
 local journal,lookup=journalIndex()
 local dungeon
 for _,entry in ipairs(self.SupportedDungeons or {}) do
  if entry.key==run.dungeonKey then dungeon=entry;break end
 end
 local record,_,_,dungeonName=journalEntry(journal,lookup,dungeon or {name=run.dungeonKey})
 local options={{value='overall',label='Overall',icon='Interface\\Icons\\INV_Misc_Book_09'},
  {value='trash',label='Trash',icon='Interface\\Icons\\Ability_Warrior_Cleave'}}
 local bosses,ordered={},{}
 for _,boss in ipairs(record and record.bosses or {}) do
  if type(boss.name)=='string' and not boss.trash and not boss.listHidden then
   local name=boss.name
   local entry={value='boss:'..name,label=clean(name),keys={[key(name)]=true},icon='Interface\\Icons\\INV_Misc_QuestionMark'}
   if journal.SetBossPortrait then
    entry.portrait=function(texture)return journal.SetBossPortrait(texture,dungeonName,boss) end
   end
   ordered[#ordered+1]=entry;bosses[key(name)]=entry
   for _,alias in ipairs(boss.aliases or {}) do entry.keys[key(alias)]=true;bosses[key(alias)]=entry end
  end
 end
 local function mark(parts)
  for _,part in ipairs(parts or {}) do
   if part.kind=='boss' then
    local id=key(part.name)
    if not bosses[id] then
     bosses[id]={value='boss:'..part.name,label=clean(part.name),keys={[id]=true},icon='Interface\\Icons\\INV_Misc_QuestionMark'}
     ordered[#ordered+1]=bosses[id]
    end
    bosses[id].recorded=true
   end
  end
 end
 mark(run.segments);mark(reference and reference.rotations)
 for _,entry in ipairs(ordered) do if entry.recorded then options[#options+1]=entry end end
 return options
end
local function raidJournal()
 local raids={}
 if not EJ_GetInstanceByIndex or not EJ_GetEncounterInfoByIndex then return raids end
 for index=1,100 do
  local ok,id,name,_,_,art=pcall(EJ_GetInstanceByIndex,index,true)
  if not ok or not id or not name then break end
  local bosses={}
  for encounter=1,60 do
   local available,boss=pcall(EJ_GetEncounterInfoByIndex,encounter,id)
   if not available or not boss then break end
   bosses[#bosses+1]={name=boss}
  end
  raids[#raids+1]={value='raid:'..id,name=name,icon=art,bosses=bosses}
 end
 return raids
end

function FC:BuildOptimizationPage(parent)
 local W=self.WarcraftLogs;local Theme=self.ClassicTheme;local M=Theme.METRICS
 local document=Theme:Document(parent,M.documentTop,'report')
 document.panel:ClearAllPoints()
 document.panel:SetPoint('TOPLEFT',parent,'TOPLEFT',235,M.documentTop)
 document.panel:SetPoint('BOTTOMRIGHT',parent,'BOTTOMRIGHT',-14,14)
 local toolbar=Theme:Toolbar(parent,M.toolbarTop,M.pagePadding)
 local view={parent=parent,document=document,toolbar=toolbar}
 local spec=self:GuidePicker(parent,0,0,220,function(value)view.unrecorded=nil;W:SetPublicSpec(value)end,true)
 local function chooseDungeon(value)
  view.unrecorded=nil
  if view.raidMode then view.raid=value;view.refresh() else W:SetPublicEncounter(value) end
 end
 local encounter=self:GuidePicker(parent,0,0,235,function(value)
  view.unrecorded=nil
  if view.raidMode or not W:SetPublicSection(value) then view.unrecorded=value;view.refresh() end
 end)
 toolbar:Add(spec,0);toolbar:Add(encounter,8)
 view.specPicker=spec;view.sectionPicker=encounter
 local catalog=CreateFrame('Frame',nil,parent,'BackdropTemplate')
 catalog:SetPoint('TOPLEFT',parent,'TOPLEFT',14,M.documentTop);catalog:SetWidth(211)
 catalog:SetPoint('BOTTOMLEFT',parent,'BOTTOMLEFT',14,14)
 catalog:SetBackdrop({bgFile='Interface\\Buttons\\WHITE8X8',edgeFile='Interface\\Buttons\\WHITE8X8',edgeSize=1})
 catalog:SetBackdropColor(.061,.075,.106,.98);catalog:SetBackdropBorderColor(.29,.37,.53,1)
 local title=catalog:CreateFontString(nil,'OVERLAY','GameFontNormal');title:SetPoint('TOPLEFT',10,-9);title:SetText('Instance catalog')
 local journalType=Theme:Segmented(catalog,{'Dungeons','Raids'},function(index)
  view.raidMode=index==2;view.unrecorded=nil;view.resetCatalog=true;view.refresh()
 end)
 journalType:SetPoint('TOPLEFT',10,-29);journalType:Select(1)
 local search=CreateFrame('EditBox',nil,catalog,'InputBoxTemplate')
 search:SetPoint('TOPLEFT',12,-56);search:SetSize(188,24);search:SetAutoFocus(false)
 search:SetScript('OnEscapePressed',function(self)self:ClearFocus()end)
 search:SetScript('OnEnterPressed',function(self)self:ClearFocus()end)
 local hint=catalog:CreateFontString(nil,'OVERLAY','GameFontDisableSmall')
 hint:SetPoint('LEFT',search,'LEFT',4,0);hint:SetText('Search instances')
 local rows={}
 for i=1,6 do
  local row=Theme:NewButton(catalog,'',192)
  row:SetWidth(191);row:SetHeight(38);row:SetPoint('TOPLEFT',10,-86-(i-1)*41)
  row.icon=row:CreateTexture(nil,'ARTWORK');row.icon:SetSize(39,29);row.icon:SetPoint('LEFT',4,0)
  row.label=row:CreateFontString(nil,'OVERLAY','GameFontHighlightSmall')
  row.label:SetPoint('LEFT',row.icon,'RIGHT',8,0);row.label:SetWidth(132)
  row.label:SetJustifyH('LEFT');row.label:SetWordWrap(true);row.label:SetMaxLines(2)
  row:SetScript('OnClick',function(self)if self.entry then chooseDungeon(self.entry.value) end end)
  rows[i]=row
 end
 local previous=Theme:NewButton(catalog,'‹',35);previous:SetPoint('BOTTOMLEFT',10,10)
 local nextPage=Theme:NewButton(catalog,'›',35);nextPage:SetPoint('BOTTOMRIGHT',-10,10)
 local pageLabel=catalog:CreateFontString(nil,'OVERLAY','GameFontHighlightSmall');pageLabel:SetPoint('BOTTOM',0,14)
 local catalogPage,catalogEntries=1,{}
 local function drawCatalog()
  local query=key(search:GetText())
  hint:SetShown(query=='')
  local matches={}
  for _,entry in ipairs(catalogEntries) do
   local match=key(entry.name):find(query,1,true)
   for _,alias in ipairs(entry.aliases or {}) do match=match or key(alias):find(query,1,true) end
   if match then matches[#matches+1]=entry end
  end
  local count=math.max(1,math.ceil(#matches/#rows));catalogPage=math.min(catalogPage,count)
  previous:SetEnabled(catalogPage>1);nextPage:SetEnabled(catalogPage<count)
  pageLabel:SetText(#matches==0 and 'No matching instance' or catalogPage..' / '..count)
  for i,row in ipairs(rows) do
   local entry=matches[(catalogPage-1)*#rows+i];row.entry=entry;row:SetShown(entry~=nil)
   if entry then
    row.label:SetText(entry.name);row.icon:SetTexture(entry.icon or 'Interface\\Icons\\INV_Misc_Map_01')
    if type(entry.coords)=='table' then row.icon:SetTexCoord(unpack(entry.coords))else row.icon:SetTexCoord(0,1,0,1)end
    Theme:SetSelected(row,entry.value==(view.raidMode and view.raid or view.model and view.model.selectedEncounter))
   end
  end
 end
 search:SetScript('OnTextChanged',function()catalogPage=1;drawCatalog()end)
 previous:SetScript('OnClick',function()catalogPage=catalogPage-1;drawCatalog()end)
 nextPage:SetScript('OnClick',function()catalogPage=catalogPage+1;drawCatalog()end)
 view.catalog=catalog;view.catalogRows=rows;view.catalogSearch=search
 drawCatalog()
 local report=FC:NewReportControls(document,function()view.refresh()end);view.reportControls=report
 local source=CreateFrame('EditBox',nil,document.content,'InputBoxTemplate')
 source:SetAutoFocus(false);source:SetHeight(22)
 source:SetScript('OnEscapePressed',function(self)self:ClearFocus()end)
 source:SetScript('OnEditFocusGained',function(self)self:HighlightText()end)
 local owner=parent:GetParent()
 local function indexReady()
  if FC.optimizationView==view and parent:GetParent()==owner then view.refresh() end
 end
 function view.refresh()
  report:Hide()
  source:Hide()
  if W.QueuePublicRunIndex and W:QueuePublicRunIndex(indexReady) then
   view.model=nil;document:Reset()
   spec:SetOptions({},nil,'Choose spec');encounter:SetOptions({},nil,'Choose encounter')
   document:Line('Preparing dungeon references...',false,'muted');document:Finish()
   return
  end
  local model=W:GetOptimizationModel();view.model=model;document:Reset()
  if not view.raidMode and (view.baseSection~=model.selectedSection or view.baseEncounter~=model.selectedEncounter) then
   view.unrecorded=nil
  end
  view.baseSection=model.selectedSection;view.baseEncounter=model.selectedEncounter
  if view.resetCatalog then catalogPage=1;view.resetCatalog=nil end
  if view.raidMode then
   catalogEntries=raidJournal()
   local chosen
   for _,entry in ipairs(catalogEntries) do
    if entry.value==view.raid then chosen=entry end
   end
   chosen=chosen or catalogEntries[1];view.raid=chosen and chosen.value
   drawCatalog()
   spec:SetOptions(model.specs,model.selectedSpec,'Choose spec')
   local sections={{value='overall',label='Overall'},{value='trash',label='Trash mobs'}}
   for _,boss in ipairs(chosen and chosen.bosses or {}) do sections[#sections+1]={value='journal:'..boss.name,label=boss.name} end
   encounter:SetOptions(chosen and sections or {},view.unrecorded or 'overall','Choose encounter')
   document:Line(chosen and chosen.name or 'Raid catalog',true)
   for _,section in ipairs(sections) do if section.value==view.unrecorded then document:Line(section.label,true);break end end
   document:Line(chosen and 'Raid entries come from the client journal. The current report catalog contains dungeon logs.' or
    'This client has no raid entries available through its Encounter Journal.',false,'muted')
   document:Finish();return
  end
  local journal,lookup=journalIndex()
  local roster={}
  for _,entry in ipairs(FC.SupportedDungeons or {}) do roster[entry.key]=entry end
  catalogEntries={}
  local selectedJournal,selectedJournalName
  for _,entry in ipairs(model.encounters or {}) do
   local supported=roster[entry.dungeonKey] or {name=entry.label}
   local item,art,coords,journalName=journalEntry(journal,lookup,supported)
   catalogEntries[#catalogEntries+1]={value=entry.value,name=supported.name,aliases=supported.aliases,coords=coords,
    icon=art or item and item.icon or 'Interface\\Icons\\INV_Misc_Map_01'}
   if entry.value==model.selectedEncounter then selectedJournal=item;selectedJournalName=journalName end
  end
  drawCatalog()
  spec:SetOptions(model.specs,model.selectedSpec,'Choose spec')
  local sections={{value='overall',label='Overall',icon='Interface\\Icons\\INV_Misc_Book_09'},
   {value='trash',label='Trash',icon='Interface\\Icons\\Ability_Warrior_Cleave'}}
  local seen,listed={},{overall=true,trash=true}
  for _,section in ipairs(model.sections or {}) do seen[key(section.label)]=section.value end
  for _,boss in ipairs(selectedJournal and selectedJournal.bosses or {}) do
   if type(boss.name)=='string' and not boss.trash and not boss.listHidden then
    local match=seen[key(boss.name)]
    for _,alias in ipairs(boss.aliases or {}) do match=match or seen[key(alias)] end
    local value=match or 'journal:'..boss.name
    if not listed[value] then
     local entry={value=value,label=boss.name,icon='Interface\\Icons\\INV_Misc_QuestionMark'}
     if journal.SetBossPortrait then entry.portrait=function(texture)return journal.SetBossPortrait(texture,selectedJournalName,boss) end end
     sections[#sections+1]=entry;listed[value]=true
    end
   end
  end
  for _,section in ipairs(model.sections or {}) do
   if not listed[section.value] then
    sections[#sections+1]={value=section.value,label=section.label,icon='Interface\\Icons\\INV_Misc_QuestionMark'}
    listed[section.value]=true
   end
  end
  local selectedSection=view.unrecorded or model.selectedSection or 'overall'
  encounter:SetOptions(sections,selectedSection,'Choose encounter')
  if model.dungeonName then
   local title=document:Line(model.dungeonName,true)
   title:SetFont('Fonts\\FRIZQT__.TTF',23,'OUTLINE')
  end
  document:Line(model.notice,false,'caution')
  document:Line(model.metrics,true)
  document:Line(model.status,false,'muted')
  for _,section in ipairs(sections) do if section.value==selectedSection then document:Line(section.label,true);break end end
  if model.referenceRun or view.unrecorded then
   if view.lastRun~=model.referenceRun or view.lastScope~=selectedSection then
    view.lastRun=model.referenceRun;view.lastScope=selectedSection
    view.analysis=FC:BuildReportAnalysis(model.referenceRun,selectedSection,true)
    report.page=1
   end
   report:Draw(view.analysis)
   local url=model.referenceRun and model.referenceRun.scenario and model.referenceRun.scenario.sourceURL
   if url and report.metric=='summary' then
    document:Line('Source report on Warcraft Logs',false,'muted')
    source:SetText(url);source:Show();document:AddWidget(source,24)
   end
  end
  document:Finish()
 end
 self.optimizationView=view;view.refresh()
 local listener=CreateFrame('Frame',nil,parent)
 for _,event in ipairs({'PLAYER_TALENT_UPDATE','TRAIT_CONFIG_UPDATED','ACTIVE_TALENT_GROUP_CHANGED','PLAYER_SPECIALIZATION_CHANGED'})do pcall(listener.RegisterEvent,listener,event)end
 listener:SetScript('OnEvent',function()if parent:IsShown()then view.refresh()end end)
 return view
end

function FC:BuildWarcraftLogsPanel(parent,width)
 if not self.WarcraftLogs then return end
 local panel=CreateFrame('Frame',nil,parent)
 panel:SetSize(width,160);panel:SetPoint('TOPLEFT',parent,'TOPLEFT',18,0)
 local function text(value,x,y,w,font)
  local label=panel:CreateFontString(nil,'OVERLAY',font or 'GameFontHighlightSmall')
  label:SetPoint('TOPLEFT',x,y);label:SetWidth(w);label:SetJustifyH('LEFT');label:SetWordWrap(true);label:SetText(value);return label
 end
 text('Spec',0,-8,math.floor(width*.44),'GameFontNormal')
 local encounterLabel=text('Dungeon',math.floor(width*.46),-8,math.floor(width*.54),'GameFontNormal')
 local result={frame=panel,height=160,comparisonView=true,rows={}}
 local spec=FC:GuidePicker(panel,0,-30,math.floor(width*.44),function(key)local w=FC.WarcraftLogs;if w.GetPublicReportModel then w:SetPublicSpec(key)else w:SetComparisonSpec(key)end end,true)
 local encounter=FC:GuidePicker(panel,math.floor(width*.46),-30,math.floor(width*.54),function(key)local w=FC.WarcraftLogs;if w.GetPublicReportModel then w:SetPublicEncounter(key)else w:SetComparisonEncounter(key)end end)
 local status=text('',0,-72,width)
 local headers={text('ACTION',0,-112,math.floor(width*.34),'GameFontNormal'),text('YOU',math.floor(width*.36),-112,math.floor(width*.28),'GameFontNormal'),text('100-PARSE PLAYERS',math.floor(width*.67),-112,math.floor(width*.33),'GameFontNormal')}
 local nextHeading=text('NEXT FIGHT',0,-160,width,'GameFontNormal')
 local nextStep=text('',0,-184,width)
 function result.refresh()
  local w=FC.WarcraftLogs;local model=w.GetPublicReportModel and w:GetPublicReportModel() or w:GetComparisonModel();result.model=model;result.metrics=model.metrics
  encounterLabel:SetText(model.rotationView and 'Dungeon' or 'Instance / encounter')
  spec:SetOptions(model.specs,model.selectedSpec,'Choose spec')
  encounter:SetOptions(model.encounters,model.selectedEncounter,'No encounter data')
  status:SetText((model.notice and (model.notice..'\n\n') or '')..model.status)
  headers[1]:SetText(model.rotationView and 'ENCOUNTER' or model.referenceOnly and 'RECORDED SPELL' or 'ACTION')
  headers[1]:SetWidth(math.floor(width*(model.rotationView and .28 or model.referenceOnly and .64 or .34)))
  headers[3]:SetText(model.rotationView and 'OBSERVED ROTATION' or model.referenceOnly and 'RECORDED USES' or model.referenceHeading or 'REFERENCE')
  headers[3]:SetWidth(math.floor(width*(model.rotationView and .68 or .33)))
  for _,header in ipairs(headers)do header:SetShown(model.ready)end
  headers[2]:SetShown(model.ready and not model.referenceOnly)
  local headerTop=92+math.max(20,status:GetStringHeight())
  for column,header in ipairs(headers)do header:ClearAllPoints();header:SetPoint('TOPLEFT',column==1 and 0 or column==2 and math.floor(width*.36) or math.floor(width*(model.rotationView and .32 or .67)),-headerTop)end
  local offset=headerTop+30
  for index,row in ipairs(model.rows)do
   local labels=result.rows[index]
   if not labels then labels={text('',0,0,math.floor(width*.34)),text('',math.floor(width*.36),0,math.floor(width*.28)),text('',math.floor(width*.67),0,math.floor(width*.33))};result.rows[index]=labels end
   local height=0
   for column,value in ipairs({row.action,row.you or '',row.reference})do
    local label=labels[column];label:SetText(value);label:ClearAllPoints()
    if column==1 then label:SetWidth(math.floor(width*(model.rotationView and .28 or model.referenceOnly and .64 or .34)))end
    if column==3 then label:SetWidth(math.floor(width*(model.rotationView and .68 or .33)))end
    label:SetPoint('TOPLEFT',column==1 and 0 or column==2 and math.floor(width*.36) or math.floor(width*(model.rotationView and .32 or .67)),-offset)
    label:SetShown(column~=2 or not model.referenceOnly);height=math.max(height,label:GetStringHeight())
   end
   offset=offset+math.max(28,height)+18
  end
  for index=#model.rows+1,#result.rows do for _,label in ipairs(result.rows[index])do label:Hide()end end
  nextHeading:SetShown(model.ready and model.nextFight~=nil);nextStep:SetShown(model.ready and model.nextFight~=nil)
  if model.nextFight then
   nextHeading:ClearAllPoints();nextHeading:SetPoint('TOPLEFT',0,-offset-12)
   nextStep:SetText(model.nextFight);nextStep:ClearAllPoints();nextStep:SetPoint('TOPLEFT',0,-offset-38)
   offset=offset+58+nextStep:GetStringHeight()
  end
  result.height=model.ready and offset+20 or model.notice and headerTop+20 or 120;panel:SetHeight(result.height)
 end
 result.specPicker=spec;result.encounterPicker=encounter
 result.status=status;result.nextStep=nextStep;result.refresh();return result
end
