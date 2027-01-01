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
local classCastIndexes={}
local function classCastIndex(class)
 local catalog=FC.ForeverSpellCatalog
 local book=class and catalog and catalog.classes and catalog.classes[class]
 if not book then return end
 if classCastIndexes[book] then return classCastIndexes[book] end
 local index={names={},ids={}}
 for _,entries in ipairs({book.spells or {},book.talents or {}}) do
  for name,spell in pairs(entries) do
   if not spell.passive then
    index.names[key(name)]=true
    for _,id in ipairs(spell.ids or {}) do index.ids[id]=true end
   end
  end
 end
 classCastIndexes[book]=index
 return index
end
local function sum(spells)
 if not spells then return end
 local total=0
 for _,spell in ipairs(spells) do total=total+(spell.amount or 0) end
 return total
end
function FC:BuildReportAnalysis(run,scope,public,bossKeys)
 if not run then return end
 if run.native then return self.MyLogs:NativeAnalysis(run,scope or 'overall') end
 scope=scope or 'overall'
 local report={events={},spells={damage={},healing={},damageTaken={}},duration=0,partial=false}
 report.classCasts=classCastIndex(public and run.class or not public and select(2,UnitClass('player')))
 local parts=public and run.rotations or run.segments
 local castTimeline=public and run.castTimeline
 local savedCasts=public and run.scenario and run.scenario.casts or {}
 local recovered={}
 local map={damage={},healing={},damageTaken={}}
 local ranges,available={},{}
 local function recoverCasts(first,last,known)
  for index,cast in ipairs(savedCasts) do
   if cast.at>=last then break end
   if cast.at>=first and not recovered[index] and not known[cast.spellID] then
    recovered[index]=true
    report.events[#report.events+1]={at=cast.at,kind='cast',sequence=#report.events+1,name=cast.name,spellID=cast.spellID}
   end
  end
 end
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
   -- A single pull already has an exact elapsed duration. Subtracting two
   -- run-relative timestamps can move DPS across a rounding boundary.
   if not public and scope=='pull:'..index then report.duration=duration end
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
   local known={}
   for _,event in ipairs(events or {}) do
    local kind=event.kind or 'cast'
    if not castTimeline or kind~='cast' then
     report.events[#report.events+1]={at=offset+event.at,last=event['end'] and offset+event['end'],kind=kind,
     sequence=#report.events+1,name=public and event.name or clean(event.name),spellID=event.spellID,count=event.count,
     partIndex=index,incoming=event.incoming,killingBlow=event.killingBlow,health=event.health,
     target=event.target and (public and event.target or clean(event.target)),effect=event.effect and clean(event.effect)}
    end
    if event.spellID and kind=='cast' then known[event.spellID]=true end
   end
   if public and not castTimeline and not part.reportEvents then recoverCasts(part.start,part['end'],known) end
  end
 end
 table.sort(ranges,function(a,b)return a[1]<b[1]end)
 local previousEnd=0
 if public or scope:sub(1,5)~='pull:' then
  for _,range in ipairs(ranges) do
   report.duration=report.duration+math.max(0,range[2]-math.max(range[1],previousEnd))
   previousEnd=math.max(previousEnd,range[2])
  end
 end
 report.timelineStart=scope~='overall' and ranges[1] and ranges[1][1] or 0
 if castTimeline then
  if scope=='overall' then report.recordedCastCount=#castTimeline end
  local index=1
  for _,cast in ipairs(castTimeline) do
   while ranges[index] and cast.at>=ranges[index][2] do index=index+1 end
   local range=ranges[index]
   if scope=='overall' or range and cast.at>=range[1] then
    report.events[#report.events+1]={at=cast.at,kind='cast',sequence=#report.events+1,name=cast.name,spellID=cast.spellID,target=cast.target}
   end
  end
 end
 for field in pairs(available) do report[field]=nil end
 if scope=='overall' then
  report.duration=run.duration or report.duration
  if public then
   if #ranges==0 and not castTimeline then recoverCasts(0,report.duration+0.001,{}) end
   report.damage=run.totalDamage or (run.metric=='dps' and run.performance and run.performance*report.duration) or report.damage
   report.healing=run.totalHealing or (run.metric=='hps' and run.performance and run.performance*report.duration) or report.healing
   report.deaths=run.recordedDeaths or report.deaths
  else
   report.damage=run.reportRole~='healer' and run.reportTotal or not run.reportRole and not run.quickReview and sum(run.damage) or report.damage
   report.healing=run.reportRole=='healer' and run.reportTotal or run.healing or report.healing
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

function FC:ResolveOptimizationReport(run,spec,dungeon,scope,metric,bossKeys,levelMatched)
 local function resolve(section,aliases)
  local source=self.WarcraftLogs
  if source.GetVerifiedEncounterReference then
   local winner,proof=source:GetVerifiedEncounterReference(run,section,aliases,levelMatched)
   if winner and winner.rotations and proof then
    local pull=section=='trash' and section or nil
    if not pull then
     local boss=key(section:sub(6))
     for index,part in ipairs(winner.rotations) do
      local name=key(part.name)
      if part.kind=='boss' and part.kill and math.abs(part.start-proof.start)<.001 and
       (name==boss or aliases and aliases[name]) then pull='pull:'..index;break end
     end
    end
    local measured=pull and self:BuildReportAnalysis(winner,pull,true)
    local total=measured and measured[winner.metric=='hps' and 'healing' or 'damage']
    if total and measured.duration>0 and math.abs(total/measured.duration-proof.score)<.01 then
     local label=proof.count==1 and 'One comparable encounter sample checked.' or
      string.format('Highest %s in %d comparable encounter samples checked.',winner.metric:upper(),proof.count)
     measured.verifiedStatus=levelMatched and source.OptimizationLevelLabel and source:OptimizationLevelLabel(winner,dungeon)
      or label..string.format(' Difficulty %d, game version %d.',winner.difficulty,winner.gameVersion)
     return winner,measured
    end
   end
  end
  local analysis=self:BuildReportAnalysis(run,section,true,aliases)
  if analysis then return run,analysis end
  if section=='overall' or not source.GetPublicEncounterReference then return end
  local fallback=source:GetPublicEncounterReference(spec,dungeon,section,metric,aliases,levelMatched)
  analysis=self:BuildReportAnalysis(fallback,section,true,aliases)
  if analysis then return fallback,analysis end
 end
 local selected,analysis=resolve(scope,bossKeys)
 if not analysis and dungeon=='scarlet-monastery-cathedral' and key(scope:sub(6))=='scarletcommandermograine' then
  selected,analysis=resolve('boss:high inquisitor whitemane')
  return selected,analysis,analysis~=nil
 end
 return selected,analysis,false
end

local function sequence(report,grouped)
 local rows,groups,ordered={}, {}, {}
 local function count(e,n)
  local id=e.spellID or e.name
  if not groups[id] then
   groups[id]={name=e.name,spellID=e.spellID,count=0,untimed=true}
   ordered[#ordered+1]=groups[id]
  end
  groups[id].count=groups[id].count+n
 end
 local timed=false
 for _,e in ipairs(report.events) do
  if e.kind=='cast' then
   count(e,e.count or 1)
   if type(e.at)=='number' and not e.untimed and (e.count or 1)==1 then
    timed=true
    rows[#rows+1]=e
   end
  end
 end
 for _,e in ipairs(report.castCounts or {}) do
  if e.count and (report.native or not groups[e.spellID or e.name]) then count(e,e.count) end
 end
 if grouped and timed or not timed and #ordered>0 then
  table.sort(ordered,function(a,b)
   if a.count==b.count then return a.name<b.name end
   return a.count>b.count
  end)
  return ordered,timed
 end
 return rows,timed
end

local function newCastTimeline(parent,individual)
 local frame=CreateFrame('Frame',nil,parent)
 local spacing,rowHeight,maxRows=82,98,3
 frame:SetHeight(rowHeight)
 local accent=FC.ClassicTheme:ReadingStyle('report').accent
 local rails,dividers={},{}
 for row=1,maxRows do
  local rail=frame:CreateTexture(nil,'BACKGROUND')
  rail:SetHeight(4);rail:SetColorTexture(accent[1],accent[2],accent[3],.65)
  local divider=frame:CreateTexture(nil,'ARTWORK')
  divider:SetSize(3,48);divider:SetColorTexture(unpack(accent))
  rails[row],dividers[row]=rail,divider
 end
 local markers={}
 function frame:Layout()
  if not self.events then return end
  self.layoutWidth=self:GetWidth()
  local columns=math.max(1,math.floor(self.layoutWidth/spacing))
  local visible=columns*maxRows
  local maxFirst=math.max(1,#self.events-visible+1)
  self.maxFirst=maxFirst
  self.first=math.max(1,math.min(self.first,maxFirst))
  self:EnableMouse(maxFirst>1)
  local count=math.min(visible,#self.events-self.first+1)
  self:SetHeight(math.max(1,math.ceil(count/columns))*rowHeight)
  local timedCount=math.min(count,math.max(0,self.timedEnd-self.first+1))
  local boundary=self.openerEnd-self.first+1
  for row=1,maxRows do
   local rail,divider=rails[row],dividers[row]
   local offset=(row-1)*columns
   local timedInRow=math.max(0,math.min(columns,timedCount-offset))
   local boundaryInRow=boundary-offset
   rail:ClearAllPoints();rail:SetPoint('TOPLEFT',self,'TOPLEFT',spacing/2,-52-(row-1)*rowHeight)
   rail:SetWidth(math.max(1,(timedInRow-1)*spacing));rail:SetShown(timedInRow>1 and not self.events[self.first].pull)
   divider:ClearAllPoints();divider:SetPoint('TOP',self,'TOPLEFT',boundaryInRow*spacing,-27-(row-1)*rowHeight)
   divider:SetShown(boundaryInRow>0 and boundaryInRow<timedInRow and not self.events[self.first].pull)
  end
  local phaseRight={}
  for i=1,count do
   local marker=markers[i]
   if not marker then
    marker=CreateFrame('Frame',nil,self);marker:SetSize(spacing,80)
    marker.icon=marker:CreateTexture(nil,'ARTWORK');marker.icon:SetSize(30,30);marker.icon:SetPoint('TOP',marker,'TOP',0,-37)
    marker.count=marker:CreateFontString(nil,'OVERLAY','GameFontHighlightSmall');marker.count:SetPoint('BOTTOM',marker.icon,'TOP',0,3)
    marker.phase=marker:CreateFontString(nil,'OVERLAY','GameFontNormalSmall')
    marker.phase:SetFont('Fonts\\FRIZQT__.TTF',12,'OUTLINE')
    marker.name=marker:CreateFontString(nil,'OVERLAY','GameFontHighlightSmall')
    marker.name:SetPoint('TOP',marker.icon,'BOTTOM',0,-4);marker.name:SetWidth(spacing-6);marker.name:SetWordWrap(true)
    if marker.name.SetMaxLines then marker.name:SetMaxLines(2) end
    if individual then
     marker:EnableMouse(true)
     marker.link=marker:CreateTexture(nil,'BACKGROUND')
     marker.link:SetSize(spacing,4);marker.link:SetPoint('TOPRIGHT',marker,'TOP',0,-50)
     marker.link:SetColorTexture(accent[1],accent[2],accent[3],.65)
     marker:SetScript('OnMouseDown',function(_,button) self:GetScript('OnMouseDown')(self,button) end)
     marker:SetScript('OnMouseUp',function() self:SetScript('OnUpdate',nil) end)
     marker:SetScript('OnEnter',function(widget)
      local e=widget.event
      if not e or not GameTooltip then return end
      GameTooltip:SetOwner(widget,'ANCHOR_RIGHT')
      GameTooltip:SetText(e.name)
      if e.spellID then GameTooltip:AddLine('Spell #'..e.spellID) end
      if e.untimed then GameTooltip:AddLine('Recorded casts: '..tostring(e.count or '?'))
      else GameTooltip:AddLine(('Time: %.3fs'):format(e.at-(self.origin or 0))) end
      if e.pull and e.pull.id then
       GameTooltip:AddLine('Combat #'..e.pull.id)
       if e.pull.gap then GameTooltip:AddLine(('Out of combat before pull: %.1fs'):format(e.pull.gap)) end
      end
      if e.target then GameTooltip:AddLine(e.target) end
      if e.context then GameTooltip:AddLine('Since previous cast: '..e.context) end
      GameTooltip:Show()
     end)
     marker:SetScript('OnLeave',function() if GameTooltip then GameTooltip:Hide() end end)
    end
    markers[i]=marker
   end
   local index=self.first+i-1
   local event=self.events[index]
   marker.event=event
   local column=(i-1)%columns
   local row=math.floor((i-1)/columns)
   marker:SetPoint('TOPLEFT',self,'TOPLEFT',column*spacing,-row*rowHeight)
   marker.icon:SetTexture(spellTexture(event.spellID) or 'Interface\\Icons\\INV_Misc_QuestionMark')
   local previous=self.events[index-1]
   local newPull=event.pull and previous and previous.pull~=event.pull
   if marker.link then marker.link:SetShown(event.pull~=nil and column>0 and not newPull) end
   local function opener(e)
    if e.pull and e.pull.start then return e.at<e.pull.start+3 end
    return not e.untimed and e.at<self.origin+3
   end
   local atStart=opener(event)
   local startsPhase=i==1 or newPull or previous and opener(previous)~=atStart or index==self.timedEnd+1
   local phase=startsPhase and (event.untimed and (self.grouped and 'Grouped casts' or 'Order unknown') or atStart and 'Start of fight' or 'During the fight') or ''
   if newPull then
    phase=event.pull.gap and ('New pull  +%.1fs'):format(event.pull.gap) or 'New pull'
   end
   marker.phase:SetText(phase)
   if phase~='' then
    local width=marker.phase.GetStringWidth and marker.phase:GetStringWidth() or #phase*7
    local x=math.max(3,math.min(column*spacing+3,self.layoutWidth-width-3))
    local lower=phaseRight[row] and x<phaseRight[row]+3
    marker.phase:ClearAllPoints()
    marker.phase:SetPoint('TOPLEFT',self,'TOPLEFT',x,-row*rowHeight-(lower and 15 or 1))
    if not lower then phaseRight[row]=x+width end
   end
   if not individual or event.untimed or event.count and event.count>1 then
    marker.count:SetText(event.count and 'x'..event.count or '')
   else marker.count:SetText(('%.1fs'):format(event.at-self.origin)) end
   marker.name:SetText(event.name)
   marker:Show()
  end
  for i=count+1,#markers do markers[i]:Hide();markers[i].event=nil end
 end
 function frame:SetCasts(events,origin)
  self.events=events;self.origin=origin or 0;self.first=self.first or 1
  self.openerEnd=0;self.timedEnd=0
  for index,event in ipairs(events) do
   if event.untimed then break end
   self.timedEnd=index
   if event.at<self.origin+3 then self.openerEnd=index end
  end
  self:Layout()
 end
 local function stopDrag(self)self:SetScript('OnUpdate',nil)end
 frame:SetScript('OnMouseDown',function(self,button)
  if button~='LeftButton' then return end
  local start=GetCursorPosition()
  local first=self.first
  self:SetScript('OnUpdate',function(strip)
   local offset=(start-GetCursorPosition())/(spacing*strip:GetEffectiveScale())
   local nextFirst=math.max(1,math.min(strip.maxFirst,first+math.floor(offset+.5)))
   if nextFirst~=strip.first then strip.first=nextFirst;strip:Layout() end
  end)
 end)
 frame:SetScript('OnMouseUp',stopDrag)
 frame:SetScript('OnHide',stopDrag)
 frame:SetScript('OnSizeChanged',function(self,width)if width~=self.layoutWidth then self:Layout() end end)
 return frame
end

local function deathDetails(document,report,death)
 local health=death.health
 if health then
  local value=tostring(health.value)..(health.maximum and ' / '..health.maximum or '')
  document:Line(('Last health sample  %s  (%.1fs before death)'):format(value,health.ago))
 end
 for i,hit in ipairs(death.incoming or {}) do
  local lethal=death.killingBlow and i==#death.incoming
  local source=hit.source and (' from '..clean(hit.source)) or ''
  local label=lethal and 'Killing blow' or ('%.1fs before death'):format(hit.ago)
  document:Line(label..'  '..spellIcon(hit.spellID)..clean(hit.name)..source,false,lethal and 'caution' or 'muted')
 end
 if not death.killingBlow then
  document:Line('The recording does not identify a killing blow.',false,'muted')
 end
 -- Only successful, individually timed defensive casts from the same pull.
 -- The cast does not establish who benefited or how long the effect lasted.
 local class=select(2,UnitClass('player'))
 local defensive={}
 for _,lesson in ipairs(FC.AbilityLessons and FC.AbilityLessons[class] or {}) do
  if lesson.kind=='defensive' then
   for _,id in ipairs(lesson.ids) do defensive[id]=true end
  end
 end
 local recent={}
 for _,event in ipairs(report.events) do
  if event==death then break end
  if event.pull==death.pull and event.partIndex==death.partIndex then
   if event.kind=='death' then recent={}
   elseif event.kind=='cast' and defensive[event.spellID] and (event.count or 1)==1 and death.at-event.at<=10 then
    recent[#recent+1]=spellIcon(event.spellID)..event.name..(' (%.1fs before death)'):format(death.at-event.at)
   end
  end
 end
 if #recent>0 then document:Line('Defensive casts  '..table.concat(recent,'  /  ')) end
end

local function emptySection(report,kind)
 local names={deaths='deaths',dispels='dispels',interrupts='interrupts',damage='damage',healing='healing',damageTaken='incoming damage'}
 if kind=='cast' then
  if report.native and report.hasTimeline then return 'No casts were recorded in the available portion.' end
  if report.native or report.partial then return 'Cast details are missing from this recording.' end
  return 'No casts were recorded in this selection.'
 end
 local label=names[kind]
 if report[kind]==nil then
  if report.boss and report.sessionCount==0 then
   local context=report.contextMeter
   if context and context[kind] then
    local source=context.evolving and 'Updating meter' or 'Overlapping meter'
    return ('%s recorded %.0f %s. This includes the whole meter session. The boss share is unknown.'):format(source,context[kind],label)
   end
   if report.meterUpdates and not context then
    return 'Meter updates were recorded, but no unique session is available. See Cast sequence for recorded actions.'
   end
   return 'No isolated meter session for this attempt. Check Cast sequence for recorded actions.'
  end
  if report.native and report.sessionCount==0 then
   return 'No usable meter session was retained for this selection. Cast sequence may still contain recorded actions.'
  end
  return 'The recording does not include a total for '..label..'.'
 end
 if report[kind]==0 then
  local partial=report.partial or report.native
  return 'No '..label..' recorded'..(partial and ' in the available portion.' or ' in this selection.')
 end
 return 'Only the total was recorded. Individual details are unavailable.'
end

function FC:NewReportControls(document,refresh,individualSections,myLogs)
 local theme=self.ClassicTheme
 local control={metric='damage'}
 local timeline=newCastTimeline(document.content,myLogs)
 control.timeline=timeline
 local sections={'damage','healing','cast','damageTaken','deaths','dispels','interrupts'}
 local labels=individualSections and {'Damage','Healing','Cast sequence','Damage taken','Deaths','Dispels','Interrupts'}
  or {'Damage Done','Healing Done'}
 local tabs=theme:Segmented(document.content,labels,function(index)
  local selected=sections[index]
  if index<=2 then control.metric=selected end
  if individualSections then control.section=selected end
  refresh()
  if individualSections then document.scroll:SetVerticalScroll(0) end
 end)
 if individualSections then control.sectionPicker=tabs end
 local mode=myLogs and theme:Segmented(document.content,{'Chronological','Grouped'},function(index)
  control.grouped=index==2;timeline.first=1;refresh()
 end)
 control.castMode=mode
 local info=myLogs and CreateFrame('Button',nil,document.content)
 control.info=info
 local function leave() if GameTooltip then GameTooltip:Hide() end end
 local function showInfo(report,section)
  local caption=document:Line('Native recording  /  Partial coverage  (i)',false,'muted')
  info:ClearAllPoints();info:SetAllPoints(caption);info:Show()
  info:SetScript('OnLeave',leave)
  info:SetScript('OnEnter',function(widget)
   GameTooltip:SetOwner(widget,'ANCHOR_RIGHT')
   GameTooltip:SetText('Recording details')
   GameTooltip:AddLine(report.note,1,1,1,true)
   if section=='cast' then
    GameTooltip:AddLine(('Timed casts in %d of %d pulls.'):format(report.timed,report.periods))
    if report.limited then GameTooltip:AddLine('Some events were not retained.') end
    if #report.castCounts>0 then GameTooltip:AddLine('Untimed counts appear in Grouped.') end
   elseif report.sessionCount>0 then
    GameTooltip:AddLine(('Recorded in %d of %d meter sessions.'):format(report.coverage[section] or 0,report.sessionCount))
    local rates=report.rates[section]
    if rates and report.sessionCount>1 then
     GameTooltip:AddLine(('%s range across %d separate sessions: %.1f to %.1f'):format(
      section=='damage' and 'DPS' or 'HPS',rates.count,rates.low,rates.high))
    end
    if section=='damage' or section=='healing' then
     GameTooltip:AddLine('Rates require matching durations. Session boundaries may overlap, so rates are never combined.',1,1,1,true)
    end
   end
   GameTooltip:Show()
  end)
 end
 function control:Hide()
  tabs:Hide();timeline:Hide()
  if mode then mode:Hide();info:Hide() end
 end
 local function drawBreakdown(report,kind,label,rate)
   local context=report.contextMeter
   if context and context.spells and (kind=='damage' or kind=='healing') and context[kind] then
    document:Line('Provisional meter snapshot. Includes the whole pull and may change. Excluded from boss totals and percentiles.',false,'caution')
    report=context
    label=label..' (whole pull)'
   end
   local total=report[kind]
   local perSecond=not report.native and total and rate and report.duration>0 and string.format(' / %.1f %s',total/report.duration,rate) or ''
   if report.native and rate and report.sessionCount==1 and report.rates[kind] then
    perSecond=(' / %.1f %s (session)'):format(report.rates[kind].low,rate)
   end
   document:ReportHeading(label..' / '..short(total)..perSecond)
   local entries={}
   for _,spell in ipairs(report.spells[kind] or {}) do
    local share=total and total>0 and 100*spell.amount/total or 0
    local value=short(spell.amount)..(total and total>0 and string.format('  /  %.1f%%',share) or '')
    local entry={name=spellIcon(spell.spellID)..spell.name,value=value,share=share}
    if spell.ids then
     entry.onEnter=function(bar)
      GameTooltip:SetOwner(bar,'ANCHOR_RIGHT')
      GameTooltip:SetText(spell.name)
      GameTooltip:AddLine('Spell IDs: '..table.concat(spell.ids,', '))
      GameTooltip:Show()
     end
     entry.onLeave=leave
    end
    entries[#entries+1]=entry
   end
   if #entries>0 then
    local heading=kind=='dispels' and (report.unknownDispel and 'Effects reported by the meter' or 'Effects removed') or 'By ability'
    document:Meter(heading,entries)
   elseif myLogs then document:Line(emptySection(report,kind),false,'muted')
   elseif kind=='damageTaken' and total==0 then document:Line('No incoming damage was recorded in this selection.',false,'muted')
   else document:Line('No ability breakdown is available for this metric.',false,'muted') end
 end
 local function drawEvents(self,report,events,kind,label,observed)
  document:ReportHeading(label..(kind~='cast' and (' / '..short(observed or report[kind])) or ''))
  if #events==0 then
   if myLogs then document:Line(emptySection(report,kind),false,'muted')
   elseif not report.native and kind~='cast' and report[kind]==0 then
    local empty={deaths='The player survived this selection.',dispels='No dispels were recorded in this selection.',interrupts='No interrupts were recorded in this selection.'}
    document:Line(empty[kind],false,'muted')
   else
    document:Line('No event details are available for this selection.',false,'muted')
   end
  else
   if kind=='cast' then
    if self.timelineEvents~=report.events then
     self.timelineEvents=report.events;timeline.first=1
    end
    timeline:SetCasts(events,report.timelineStart)
    timeline:Show();document:AddWidget(timeline)
    return
   end
   document:Line(report.native and 'Time from start of selection' or 'Time from start of run',false,'muted')
   for _,event in ipairs(events) do
    local leading=spellIcon(event.spellID)
    local suffix=event.count and event.count>1 and ('  ×'..event.count..' through '..string.format('%.1fs',event.last)) or ''
    document:Line(string.format('%02d:%06.3f  ',math.floor(event.at/60),event.at%60)..leading..event.name..suffix..
     (event.target and event.target~='' and ('  →  '..event.target) or '')..(event.effect and ('  /  '..event.effect) or ''))
    if myLogs and kind=='deaths' then deathDetails(document,report,event) end
   end
  end
 end
 function control:Draw(report,selection)
  local section=individualSections and (self.section or self.metric)
  local active=1
  for index,kind in ipairs(sections) do if kind==(section or self.metric) then active=index;break end end
  tabs:Show();tabs:Select(active)
  document:AddWidget(tabs,26)
  timeline:Hide()
  if not report then document:Line('This encounter has no recorded report for the selected spec.',false,'muted');return end
  if info then
   info:Hide()
   if report.native then showInfo(report,section) end
  end
  if mode and section=='cast' then
   local rows,timed=sequence(report,self.grouped)
   timeline.grouped=self.grouped and timed
   if timed then
    mode:Show();mode:Select(self.grouped and 2 or 1);document:AddWidget(mode,26)
   end
   if not report.native and report.partial then document:Line('Some events may be missing.',false,'muted') end
   drawEvents(self,report,rows,'cast','Cast sequence')
   if #rows>0 and timeline.maxFirst>1 then document:Line('Drag the sequence left to see later casts.',false,'muted') end
   return
  end
  local incomingTitle=selection and ('Damage taken / '..selection) or 'Damage taken'
  if section=='damageTaken' then drawBreakdown(report,section,incomingTitle);return end
  local detailKinds={deaths={'death','Deaths'},dispels={'dispel','Dispels'},interrupts={'interrupt','Interrupts'}}
  local detail=detailKinds[section]
  if detail then
   local selected={}
   for _,event in ipairs(report.events) do if event.kind==detail[1] then selected[#selected+1]=event end end
   if report.native and section=='deaths' and #selected>0 then
    if report.deathConflict then
     document:Line(('Death events: %d  /  Meter total: %d. These counts disagree.'):format(#selected,report.meterDeaths),false,'caution')
    end
    drawEvents(self,report,selected,section,'Recorded deaths',#selected)
   elseif report.native and #(report.spells[section] or {})>0 then
    drawBreakdown(report,section,detail[2])
   else drawEvents(self,report,selected,section,detail[2]) end
   return
  end
  if section~='cast' then
   if self.metric=='healing' then drawBreakdown(report,'healing','Healing done','HPS')
   else drawBreakdown(report,'damage','Damage done','DPS') end
  end
  if report.partial then document:Line('optimization.reference.partial',false,'muted') end
  if section and section~='cast' then return end
  local events={cast={},death={},dispel={},interrupt={}}
  local castByName={}
  local classCasts=report.classCasts
  local function isClassCast(spell)
   return not classCasts or classCasts.ids[spell.spellID] or classCasts.names[key(spell.name)]
  end
  local timedClassCasts=0
  for _,event in ipairs(report.events) do
   if event.kind=='cast' and isClassCast(event) then
    timedClassCasts=timedClassCasts+(event.count or 1)
    local name=event.name:lower()
    local first=castByName[name]
    if first then
     first.count=first.count+(event.count or 1)
    else
     local row={name=event.name,spellID=event.spellID,at=event.at,count=event.count or 1}
     castByName[name]=row
     events.cast[#events.cast+1]=row
    end
   elseif event.kind~='cast' then
    local list=events[event.kind]
    if list then list[#list+1]=event end
   end
  end
  local function addUntimed(spell,name)
   if report.native and not spell.count then return end
   if not isClassCast(spell) then return end
   local id=name:lower()
   if castByName[id] then return end
   local row={untimed=true,name=name,spellID=spell.spellID,count=spell.count}
   castByName[id]=row
   events.cast[#events.cast+1]=row
  end
  for _,spell in ipairs(report.castCounts or {}) do addUntimed(spell,clean(spell.name)) end
  for _,kind in ipairs({'damage','healing'}) do
   for _,spell in ipairs(report.spells[kind]) do addUntimed(spell,spell.name) end
  end
  drawEvents(self,report,events.cast,'cast','Cast sequence')
  if report.recordedCastCount and report.recordedCastCount>0 then
   local caption=timedClassCasts..' recorded class casts'
   if timeline.maxFirst>1 then caption=caption..'. Drag the sequence left to see later casts.' end
   document:Line(caption,false,'muted')
  elseif #events.cast>0 and timeline.maxFirst>1 then
   document:Line('Drag the sequence left to see later casts.',false,'muted')
  end
  if section then return end
  drawBreakdown(report,'damageTaken',incomingTitle)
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
function FC:GetJournalDungeonEntry(dungeon)
 local journal,lookup=journalIndex()
 return journalEntry(journal,lookup,dungeon)
end
function FC:SetJournalArtwork(texture, art, coords, maxWidth, maxHeight)
 local crop=art and type(coords)=='table' and coords or {0,1,0,1}
 local ratio=art and 2*(crop[2]-crop[1])/(crop[4]-crop[3]) or 1
 local width=math.min(maxWidth,maxHeight*ratio)
 texture:SetSize(width,width/ratio)
 texture:SetTexture(art or 'Interface\\Icons\\INV_Misc_Map_01')
 texture:SetTexCoord(unpack(crop))
end
-- The journal indexes these Hyjal encounters by the portrait NPC's name.
local raidPortraitNames={
 [3337]='Bandalar',[3340]='Sylvestris Dusksong',[3341]='Anara Chillwind',[3342]='Elder Minderel',
}
-- Client encounter IDs from BigWigs Forever. Display IDs come from the
-- journal portrait records, not the NPCs used to start combat.
local barrowBosses={
 [3490]={name='Sonya Darkhallow',display=142071},
 [3488]={name='Umbrinoth',display=144614},
}
local function barrowBoss(raidName,name,id)
 local zone=key(raidName)
 if zone~='barrowdeeps' and zone~='thebarrowdeeps' and not barrowBosses[id] then return end
 if barrowBosses[id] then return barrowBosses[id] end
 local n=key(name)
 if n=='sonyadarkhollow' or n=='sonyadarkhallow' then return barrowBosses[3490] end
 if n=='umbrinoth' then return barrowBosses[3488] end
end
-- Warcraft Logs zone 3003 snapshot, in the order of the local raid roster.
-- Umbrinoth has a client encounter ID but no bundled report ID.
local barrowReportIDs={3491,3486,3489,3483,3484,3487,3485,3490}
local function raidBossOption(raidName,bossName,id,value)
 local info=barrowBoss(raidName,bossName,id)
 if info and key(bossName)=='sonyadarkhollow' then bossName=info.name end
 local option={value=value,label=bossName,id=id,icon='Interface\\Icons\\INV_Misc_QuestionMark'}
 local journal,lookup=journalIndex()
 local mapped=journal and journal.RUNLOG_ENCOUNTERS and journal.RUNLOG_ENCOUNTERS[id]
 local zone=mapped and mapped[1] or raidName
 local record,_,_,page=journalEntry(journal,lookup,{name=zone,aliases={((zone or ''):gsub('^The ',''))}})
 if record and journal.SetBossPortrait then
  local wanted=key(info and info.name or mapped and mapped[2] or raidPortraitNames[id] or bossName)
  for _,boss in ipairs(record.bosses or {}) do
   local matches=key(boss.name)==wanted or key(boss.name)==key(bossName)
   for _,alias in ipairs(boss.aliases or {}) do if key(alias)==wanted then matches=true end end
   if matches and not boss.trash then
    option.portrait=function(texture)return journal.SetBossPortrait(texture,page,boss) end
    break
   end
  end
 end
 if info then
  local journalPortrait=option.portrait
  option.portrait=function(texture)
   if journalPortrait and journalPortrait(texture) then return true end
   if type(SetPortraitTextureFromCreatureDisplayID)=='function' then
    texture:SetTexCoord(0,1,0,1)
    texture:SetVertexColor(1,1,1,1)
    local ok,result=pcall(SetPortraitTextureFromCreatureDisplayID,texture,info.display)
    return ok and result~=false
   end
  end
 end
 return option
end
function FC:GetReviewEncounterOptions(run,reference)
 if run.native then
  local options=self.MyLogs:NativeOptions(run)
  for _,entry in ipairs(options) do
   if entry.attempts then
    local boss=raidBossOption(run.visit.name,entry.label,entry.id,entry.value)
    entry.label,entry.icon,entry.portrait=boss.label,boss.icon,boss.portrait
   end
  end
  return options
 end
 if run.raid and run.raid.attempts then
  local options={{value='overall',label='Overall',icon='Interface\\Icons\\INV_Misc_Book_09'},
   {value='trash',label='Trash',icon='Interface\\Icons\\Ability_Warrior_Cleave'}}
  local groups={}
  -- Attempts include pulls without personal events. Never match by ordinal.
  for i,a in ipairs(run.raid.attempts) do
   local id=a.id or a.name
   local group=groups[id]
   if not group then
    group=raidBossOption(run.raid.name,clean(a.name),a.id,'unmatched:'..i)
    group.attempts={}
    groups[id]=group
    options[#options+1]=group
   end
   local match
   for j,part in ipairs(run.segments or {}) do
    if part.kind=='boss' and part.name==a.name and part.started==a.start and part.kill==a.kill
     and math.abs(part.duration*1000-(a['end']-a.start))<1 then
     if match then match=nil;break end
     match=j
    end
   end
   group.value=match and 'pull:'..match or 'unmatched:'..i
   local n=#group.attempts+1
   group.attempts[n]={value=group.value,label=('Attempt %d - %s'):format(n,a.kill and 'Kill' or 'Wipe'),fight=a}
  end
  return options
 end
 if run.raid then
  for _,zone in ipairs(self.PublicRaidReports and self.PublicRaidReports.zones or {}) do
   if zone.id==run.raid.zoneID then return {raidBossOption(zone.name,run.raid.name,run.raid.encounterID,'overall')} end
  end
  return {raidBossOption(nil,run.raid.name,run.raid.encounterID,'overall')}
 end
 local journal,lookup=journalIndex()
 local dungeon
 for _,entry in ipairs(self.SupportedDungeons or {}) do
  if entry.key==run.dungeonKey then dungeon=entry;break end
 end
 local record,_,_,dungeonName=journalEntry(journal,lookup,dungeon or {name=run.dungeonKey})
 local options={{value='overall',label='Overall',icon='Interface\\Icons\\INV_Misc_Book_09'},
  {value='trash',label='Trash',icon='Interface\\Icons\\Ability_Warrior_Cleave'}}
 if run.quickReview then table.remove(options,2) end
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
 local function mark(parts,personal)
  for index,part in ipairs(parts or {}) do
   if part.kind=='boss' then
    local id=key(part.name)
    if not bosses[id] then
     bosses[id]={value='boss:'..part.name,label=clean(part.name),keys={[id]=true},icon='Interface\\Icons\\INV_Misc_QuestionMark'}
     ordered[#ordered+1]=bosses[id]
    end
    local entry=bosses[id]
    entry.recorded=true
    if personal then
     entry.attempts=entry.attempts or {}
     local n=#entry.attempts+1
     entry.attempts[n]={value='pull:'..index,label='Attempt '..n}
    end
   end
  end
 end
 mark(run.segments,true);mark(reference and reference.rotations)
 for _,entry in ipairs(ordered) do if entry.recorded then options[#options+1]=entry end end
 return options
end
-- Level 60 raid roster, with encounter names in client achievement order.
local raids={
 {value='raid:onyxias-lair',zoneID=3001,name="Onyxia's Lair",players=40,
  icon='Interface\\Icons\\INV_Misc_Head_Dragon_01',bosses={'Onyxia'}},
 {value='raid:hyjal-summit',zoneID=3002,name='Hyjal Summit',players=20,
  icon='Interface\\Icons\\INV_Misc_Herb_19',bosses={
   'Bandalar','Ancient of Decay','Time-Lost Battalion','Sylvestris Dusksong','Old Gloomlurker',
   'Gharalis the Abyssal','Kathris the Haunted','Anara Chillwind','Elder Minderel','Tracker Stillwind',
   'Council of Thorns','Nythus the Dreambound','The Wild King'}},
 {value='raid:barrow-deeps',zoneID=3003,name='Barrow Deeps',players=10,
  icon='Interface\\Icons\\INV_Misc_Key_03',bosses={
   'Chillhowl','Elder Tangleclaw','Khalith the Dreadspinner','Well of Sorrow',
   'Amethrax',"Del'lynar Songwood",'Ravus and Darlissa','Sonya Darkhallow','Umbrinoth'}},
}

function FC:BuildOptimizationPage(parent)
 local W=self.WarcraftLogs;local Theme=self.ClassicTheme;local M=Theme.METRICS
 local document=Theme:Document(parent,M.documentTop,'report')
 document.panel:ClearAllPoints()
 document.panel:SetPoint('TOPLEFT',parent,'TOPLEFT',269,M.documentTop)
 document.panel:SetPoint('BOTTOMRIGHT',parent,'BOTTOMRIGHT',-14,14)
 local toolbar=Theme:Toolbar(parent,M.toolbarTop,M.pagePadding)
 local raid=parent.journeyDestination and parent.journeyDestination.raid
 local view={parent=parent,document=document,toolbar=toolbar,raid=raid,raidMode=raid~=nil}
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
 catalog:SetPoint('TOPLEFT',parent,'TOPLEFT',14,M.documentTop);catalog:SetWidth(245)
 catalog:SetPoint('BOTTOMLEFT',parent,'BOTTOMLEFT',14,14)
 Theme:DressReportJournal(catalog,true)
 local title=catalog:CreateFontString(nil,'OVERLAY','GameFontNormal');title:SetPoint('TOPLEFT',10,-9);title:SetText('Instance catalog')
 local journalType=Theme:Segmented(catalog,{'Dungeons','Raids'},function(index)
  view.raidMode=index==2;view.unrecorded=nil;view.resetCatalog=true;view.refresh()
 end)
 journalType:SetPoint('TOPLEFT',10,-29);journalType:Select(raid and 2 or 1)
 if FC.Localization then
  for _,button in ipairs(journalType.buttons) do
   FC.Localization:SetAuditContext(button,'Optimization / instance catalog filter')
  end
 end
 local search=CreateFrame('EditBox',nil,catalog,'InputBoxTemplate')
 search:SetPoint('TOPLEFT',12,-56);search:SetSize(222,24);search:SetAutoFocus(false)
 search:SetScript('OnEscapePressed',function(self)self:ClearFocus()end)
 search:SetScript('OnEnterPressed',function(self)self:ClearFocus()end)
 local hint=catalog:CreateFontString(nil,'OVERLAY','GameFontDisableSmall')
 hint:SetPoint('LEFT',search,'LEFT',4,0);hint:SetText('Search instances')
 local list=CreateFrame('ScrollFrame',nil,catalog)
 list:SetPoint('TOPLEFT',10,-86);list:SetPoint('BOTTOMRIGHT',-23,10)
 if list.SetClipsChildren then list:SetClipsChildren(true) end
 local listContent=CreateFrame('Frame',nil,list)
 listContent:SetSize(212,1);list:SetScrollChild(listContent)
 local scrollbar=Theme:ScrollBar(catalog,list)
 local empty=catalog:CreateFontString(nil,'OVERLAY','GameFontHighlightSmall')
 empty:SetPoint('TOPLEFT',list,'TOPLEFT',2,-4);empty:SetText('No matching instance')
 local rows={}
 local cardHeight=82
 local stride=cardHeight+5
 local function createRow(i)
  local row=Theme:NewButton(listContent,'',212)
  row:SetWidth(212);row:SetHeight(cardHeight);row:SetPoint('TOPLEFT',0,-(i-1)*stride)
  row.icon=row:CreateTexture(nil,'ARTWORK');row.icon:SetPoint('CENTER')
  local shade=row:CreateTexture(nil,'ARTWORK',nil,2)
  shade:SetPoint('TOPLEFT',4,-4);shade:SetPoint('TOPRIGHT',-4,-4);shade:SetHeight(30)
  shade:SetColorTexture(0,0,0,.65)
  row.label=row:CreateFontString(nil,'OVERLAY','GameFontNormal')
  row.label:SetPoint('TOPLEFT',9,-7);row.label:SetWidth(194)
  row.label:SetJustifyH('LEFT');row.label:SetWordWrap(true);row.label:SetMaxLines(2)
  row:SetScript('OnClick',function(self)if self.entry then chooseDungeon(self.entry.value) end end)
  rows[i]=row
  return row
 end
 local catalogEntries={}
 local function drawCatalog()
  local offset=list:GetVerticalScroll()
  local query=key(search:GetText())
  hint:SetShown(query=='')
  local matches={}
  for _,entry in ipairs(catalogEntries) do
   local match=key(entry.name):find(query,1,true)
   for _,alias in ipairs(entry.aliases or {}) do match=match or key(alias):find(query,1,true) end
   if match then matches[#matches+1]=entry end
  end
  empty:SetShown(#matches==0)
  for i,entry in ipairs(matches) do
   local row=rows[i] or createRow(i)
   row.entry=entry;row:Show()
   row.label:SetText(entry.name)
   FC:SetJournalArtwork(row.icon,entry.art,entry.coords,204,entry.art and 74 or 34)
   Theme:SetSelected(row,entry.value==(view.raidMode and view.raid or view.model and view.model.selectedEncounter))
  end
  for i=#matches+1,#rows do rows[i].entry=nil;rows[i]:Hide() end
  listContent:SetHeight(math.max(1,#matches*stride-5))
  local range=math.max(0,listContent:GetHeight()-list:GetHeight())
  list:SetVerticalScroll(math.min(offset,range))
  scrollbar:SetShown(range>0)
 end
 search:SetScript('OnTextChanged',function()list:SetVerticalScroll(0);drawCatalog()end)
 list:EnableMouseWheel(true)
 list:SetScript('OnMouseWheel',function(_,delta)
  list:SetVerticalScroll(math.max(0,math.min(list:GetVerticalScrollRange(),list:GetVerticalScroll()-delta*stride)))
 end)
 list:SetScript('OnSizeChanged',drawCatalog)
 view.catalog=catalog;view.catalogRows=rows;view.catalogSearch=search
 view.catalogScroll=list;view.catalogScrollbar=scrollbar
 drawCatalog()
 local report=FC:NewReportControls(document,function()view.refresh()end,true);view.reportControls=report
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
  local waiting=W.NeedReports and W:NeedReports(parent,indexReady)
  view.waiting=waiting~=nil
  if waiting then
   view.model=nil;document:Reset()
   spec:SetOptions({},nil,'Choose spec');encounter:SetOptions({},nil,'Choose encounter')
   document:Line(waiting,false,'muted');document:Finish()
   return
  end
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
  if view.resetCatalog then list:SetVerticalScroll(0);view.resetCatalog=nil end
  if view.raidMode then
   local journal=_G.ForeverDungeonJournal_NS
   local art={}
   for _,raid in ipairs(journal and journal.RAIDS or {}) do
    if type(raid.art)=='string' and raid.art~='' then art[key(raid.page)]=raid.art end
   end
   catalogEntries={}
   local saved=FC.PublicRaidReports or {}
   local zones={}
   for _,zone in ipairs(saved.zones or {}) do zones[zone.id]=zone end
   for _,raid in ipairs(raids) do
    local zoneID=raid.zoneID
    catalogEntries[#catalogEntries+1]={value=raid.value,name=raid.name,players=raid.players,
     bosses=raid.bosses,art=art[key(raid.name)],zoneID=zoneID,zone=zones[zoneID]}
    zones[zoneID]=nil
   end
   for _,zone in ipairs(saved.zones or {}) do
    if zones[zone.id] then
     catalogEntries[#catalogEntries+1]={value='raid:'..zone.id,name=zone.name,bosses={},zone=zone,zoneID=zone.id,art=art[key(zone.name)]}
    end
   end
   local chosen
   for _,entry in ipairs(catalogEntries) do
    if entry.value==view.raid then chosen=entry end
   end
   chosen=chosen or catalogEntries[1];view.raid=chosen and chosen.value
   drawCatalog()
   spec:SetOptions(model.specs,model.selectedSpec,'Choose spec')
   local sections,optional,barrowOptions={},nil,{}
   for _,boss in ipairs(chosen.zone and chosen.zone.encounters or {}) do
    local option=raidBossOption(chosen.name,boss.name,boss.id,'boss:'..boss.id)
    if chosen.zoneID==3003 then
     barrowOptions[boss.id]=option
     barrowOptions[key(option.label)]=option
    else sections[#sections+1]=option end
   end
   if chosen.zoneID==3003 then
    -- Older report snapshots only contain the eight normal encounters.
    -- Keep journal-only selections separate from Warcraft Logs example IDs.
    for i,name in ipairs(chosen.bosses) do
     sections[i]=barrowOptions[barrowReportIDs[i]] or barrowOptions[key(name)]
      or raidBossOption(chosen.name,name,nil,'boss:'..key(name))
    end
    optional=sections[#sections]
   elseif #sections==0 then
    for _,boss in ipairs(chosen.bosses) do sections[#sections+1]=raidBossOption(chosen.name,boss,nil,'boss:'..key(boss)) end
   end
   local selected=sections[1]
   for _,section in ipairs(sections) do if section.value==view.unrecorded then selected=section;break end end
   encounter:SetOptions(sections,selected and selected.value,'Choose encounter')
   document:ReportHeading(chosen.name)
   if optional and #sections==9 then document:Line(FC.Localization:Text('raid.barrow.count'),true)
   elseif chosen.players then document:Line(('Level 60 / %d players / %d bosses'):format(chosen.players,#sections),true) end
   if chosen.zone and saved.scan and saved.scan.incomplete then document:Line('Public report collection is incomplete.',false,'muted') end
   if selected then document:ReportHeading(selected.label) end
   if optional and selected==optional then
    document:Line(FC.Localization:Text('raid.barrow.umbrinoth'),false,'muted')
   end
   local role=W:GetOptimizationRole(model.selectedSpec)
   local run,runBracket
   local difficultyNames={}
   for _,difficulty in ipairs(chosen.zone and chosen.zone.difficulties or {}) do difficultyNames[difficulty.id]=difficulty.name end
   for _,entry in ipairs(saved.examples or {}) do
    if selected and entry.zoneID==chosen.zoneID and entry.encounterID==selected.id and entry.specKey==model.selectedSpec
     and role==entry.role and entry.kill and entry.complete then
     local bracket=(difficultyNames[entry.difficulty] or ('Difficulty '..entry.difficulty))..' / '..entry.size..' / '..entry.role..
      (entry.hardMode>0 and (' / Mode '..entry.hardMode) or '')..' / v'..entry.gameVersion
     if not runBracket or bracket<runBracket then run,runBracket=entry,bracket end
    end
   end
   local analysis=run and FC:BuildReportAnalysis(run,'overall',true)
   if analysis then
    document:Line(FC.Localization:Message('Successful encounter / {duration}s',{duration=string.format('%.1f',run.duration)}),true)
    if run.context and run.context.enemyCount then document:Line(('Recorded enemy NPCs: %d'):format(run.context.enemyCount),false,'muted') end
    local phases={}
    for _,phase in ipairs(run.context and run.context.phases or {}) do
     phases[#phases+1]=('Phase %d at %.1fs'):format(phase.id,phase.at)
    end
    if #phases>0 then document:Line(table.concat(phases,' / '),false,'muted') end
    document:Line(run.role=='tank' and 'Tank example. Use incoming damage, deaths and cast timing in context. Tank assignments and mitigation rankings are unavailable.' or
     'Observed throughput example. Phase timing, assignments and target count can change the result.',false,'muted')
    report:Draw(analysis,selected.label)
    source:SetText(run.link);source:Show();document:AddWidget(source,24)
   elseif W.reportsMissing then document:Line(W.REPORTS_MISSING,false,'muted')
   elseif not chosen.zone then document:Line('Warcraft Logs raid data is unavailable for this zone.',false,'muted')
   else document:Line('No successful raid example has been collected for this encounter and selection.',false,'muted') end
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
   catalogEntries[#catalogEntries+1]={value=entry.value,name=supported.name,aliases=supported.aliases,art=art,coords=coords,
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
     local entry={value=value,label=boss.name,icon='Interface\\Icons\\INV_Misc_QuestionMark',keys={}}
     for _,alias in ipairs(boss.aliases or {}) do entry.keys[key(alias)]=true end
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
  local dungeonKey=model.selectedEncounter and model.selectedEncounter:match('^dungeon:(.+)$')
  local metric=model.referenceRun and model.referenceRun.metric
  local known,extra={},{}
  for _,section in ipairs(sections) do
   known[key(section.label)]=true
   for alias in pairs(section.keys or {}) do known[alias]=true end
  end
  for name,reference in pairs(W:GetPublicRecordedBosses(model.selectedSpec,dungeonKey,metric) or {}) do
   if name~='trash' and not known[name] then
    extra[#extra+1]={value='boss:'..reference.name,label=clean(reference.name),icon='Interface\\Icons\\INV_Misc_QuestionMark'}
   end
  end
  table.sort(extra,function(a,b)return a.label<b.label end)
  for _,section in ipairs(extra) do sections[#sections+1]=section end
  local selectedSection=view.unrecorded or model.selectedSection or 'overall'
  encounter:SetOptions(sections,selectedSection,'Choose encounter')
  if model.dungeonName then
   local title=document:Line(model.dungeonName,true)
   title:SetFont('Fonts\\FRIZQT__.TTF',23,'OUTLINE')
   if FC.Localization then FC.Localization:RefreshWidget(title) end
  end
  document:Line(model.notice,false,'caution')
  document:Line(model.metrics,true)
  local sectionLabel,bossKeys
  for _,section in ipairs(sections) do if section.value==selectedSection then sectionLabel=section.label;bossKeys=section.keys;document:ReportHeading(sectionLabel);break end end
  if model.referenceRun or view.unrecorded or selectedSection~='overall' then
   if view.lastRun~=model.referenceRun or view.lastScope~=selectedSection or view.lastSpec~=model.selectedSpec or view.lastDungeon~=model.selectedEncounter then
    view.lastRun=model.referenceRun;view.lastScope=selectedSection
    view.lastSpec=model.selectedSpec;view.lastDungeon=model.selectedEncounter
    local scope=selectedSection:gsub('^journal:','boss:')
    view.reportRun,view.analysis,view.paired=FC:ResolveOptimizationReport(model.referenceRun,model.selectedSpec,dungeonKey,scope,metric,bossKeys,model.levelMatched or not model.referenceRun)
    view.levelFallback=false
    if not view.analysis and scope~='overall' then
     local prior=W:SelectOptimizationRun(model.selectedSpec,dungeonKey)
     view.reportRun,view.analysis,view.paired=FC:ResolveOptimizationReport(prior,model.selectedSpec,dungeonKey,scope,metric,bossKeys)
     view.levelFallback=view.analysis~=nil
    end
   end
   if view.paired then document:Line('Warcraft Logs records Mograine and Whitemane as a single encounter.',false,'muted') end
   if view.analysis and view.reportRun~=model.referenceRun then document:Line('This encounter uses another recorded run for the selected spec.',false,'muted') end
   local verified=view.analysis and model.levelMatched and W.OptimizationLevelLabel and W:OptimizationLevelLabel(view.reportRun,dungeonKey)
    or selectedSection=='overall' and model.verifiedOverall or view.analysis and view.analysis.verifiedStatus
   if view.analysis and model.referenceRun and not model.levelMatched and model.verifiedOverall then verified=model.verifiedOverall end
   if view.levelFallback then verified='Showing the previous reference. No level-matched example is available for this encounter.' end
   document:Line(verified or model.status,false,'muted')
   report:Draw(view.analysis,sectionLabel)
   local url=view.reportRun and view.reportRun.scenario and view.reportRun.scenario.sourceURL
   if not url and view.reportRun and view.reportRun.verifiedCount then
    local code,fight,actor=view.reportRun.key:match('^(%w+):(%d+):(%d+)$')
    if code then url='https://forever.warcraftlogs.com/reports/'..code..'#fight='..fight..'&source='..actor end
   end
   if url then
    document:Line('Source report on Warcraft Logs',false,'muted')
    source:SetText(url);source:Show();document:AddWidget(source,24)
   end
  else document:Line(model.status,false,'muted') end
  document:Finish()
 end
 self.optimizationView=view;view.refresh()
 parent:HookScript('OnShow',function()if view.waiting then view.refresh()end end)
 parent.refreshLanguage=view.refresh
 parent.reopen=function(to)
  raid=to and to.raid
  view.raid,view.raidMode,view.unrecorded,view.resetCatalog=raid,raid~=nil,nil,true
  view.lastScope=nil -- resolve the shown run again: logs or level may have changed
  journalType:Select(raid and 2 or 1)
  if (search:GetText() or '')~='' then search:SetText('') end
  view.refresh()
 end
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
