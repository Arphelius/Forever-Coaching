local FC=ForeverCoaching
local W={alerts={},lastLog={}};FC.RoleWarnings=W
local function read(fn,...)
 if not fn then return end
 local ok,a,b,c,d,e,f,g,h=pcall(fn,...);if not ok then return end
 for _,v in pairs({a,b,c,d,e,f,g,h})do if issecretvalue and issecretvalue(v)then return end end
 return a,b,c,d,e,f,g,h
end
local function now()return read(GetTime) or 0 end
function W:Role()
 local assigned=read(UnitGroupRolesAssigned,'player')
 if assigned=='TANK' then return 'tank' elseif assigned=='HEALER' then return 'healer' elseif assigned=='DAMAGER' then return 'damage' end
 local context=FC.EncounterCoach and FC.EncounterCoach:GetBuildContext()
 local spec=context and FC.SpecScenarios and FC.SpecScenarios:ForCurrent(context,true)
 return spec and spec.available and spec.role or 'unknown'
end
-- Tank threat on the current target. Forever exposes threat only for your target (and focus or group
-- targets), so only the target is read. Thresholds are coaching policy, not game rules: warn when
-- someone else reaches 80% of the pull point; after a loss, 70% or more of yours is "close" (a quick
-- threat spell wins it back) and below that a taunt is advised.
W.WARN_AT,W.CLOSE_AT=80,70
local TAUNT={WARRIOR='Taunt',DRUID='Growl',PALADIN='Hand of Reckoning'}
local function knownSpell(name)
 local data=C_Spell and read(C_Spell.GetSpellInfo,name)
 local id=data and read(function()return data.spellID end)
 if not id then local _,_,_,_,_,_,legacy=read(GetSpellInfo,name);id=legacy end
 if id and (read(IsPlayerSpell,id)==true or read(IsSpellKnown,id)==true) then return name end
end
local function groupUnits()
 local units={'pet'};for i=1,4 do units[#units+1]='party'..i;units[#units+1]='partypet'..i end
 for i=1,40 do units[#units+1]='raid'..i end
 return units
end
-- Threat advice concerns a tank protecting other players. A pet, an empty
-- roster slot or a tank specialization while solo does not establish that job.
function W:GroupThreatRelevant(role)
 if (IsInGroup or IsInRaid) and read(IsInGroup)~=true and read(IsInRaid)~=true then return false end
 local player=read(UnitGUID,'player');local grouped=false
 for _,prefix in ipairs({'party','raid'}) do
  for i=1,(prefix=='party' and 4 or 40) do
   local unit=prefix..i;local guid=read(UnitGUID,unit)
   if guid and guid~=player and read(UnitIsConnected,unit)~=false then
    grouped=true
    if read(UnitGroupRolesAssigned,unit)=='TANK' and read(UnitIsDeadOrGhost,unit)==false then return true end
   end
  end
 end
 return role=='tank' and read(UnitGroupRolesAssigned,'player')=='TANK' and grouped
end
-- Returns nil outside a tank's fight, {state='unknown'} when the game hides threat, else
-- state = secure | warning | other-tank | lost-close | lost-far | lost (distance unknown),
-- with name/percent of the closest other player and mine (my scaled percent).
function W:TankThreat()
 if read(UnitAffectingCombat,'player')~=true or read(UnitCanAttack,'player','target')~=true then return nil end
 local tanking,_,mine=read(UnitDetailedThreatSituation,'player','target')
 if tanking==nil then return {state='unknown'} end
 local holder,holderUnit,top,topPct
 local seen={};seen[read(UnitGUID,'player') or 'player']=true
 for _,unit in ipairs(groupUnits())do
  local guid=read(UnitGUID,unit)
  if guid and not seen[guid] then
   seen[guid]=true
   local t,_,s=read(UnitDetailedThreatSituation,unit,'target')
   if t==true then holder,holderUnit=read(UnitName,unit) or unit,unit end
   if type(s)=='number' and (not topPct or s>topPct) then top,topPct=read(UnitName,unit) or unit,s end
  end
 end
 mine=type(mine)=='number' and mine or nil
 if tanking==true then
  return {state=topPct and topPct>=self.WARN_AT and 'warning' or 'secure',name=top,percent=topPct,mine=mine}
 end
 if not holderUnit and read(UnitCanAssist,'player','targettarget')==true then holder,holderUnit=read(UnitName,'targettarget'),'targettarget' end
 if not holderUnit then return {state='unknown'} end
 local result={name=holder,percent=topPct,mine=mine}
 if read(UnitGroupRolesAssigned,holderUnit)=='TANK' then result.state='other-tank'
 elseif not mine then result.state='lost'
 elseif mine>=self.CLOSE_AT then result.state='lost-close'
 else result.state='lost-far' end
 return result
end
-- Threat warnings retain observed state and known taunts without rotation advice.
function W:ThreatAction(t)
 local state=t and t.state
 if state~='warning' and state~='lost-close' and state~='lost-far' and state~='lost' then return nil end
 local enemy=read(UnitName,'target') or 'your target'
 if state=='warning' then
  return {state=state,color='yellow',message='Threat slipping'}
 end
 local spell
 if state~='lost-close' then local _,class=read(UnitClass,'player');spell=TAUNT[class] and knownSpell(TAUNT[class]) end
 return {state=state,color='red',spell=spell,message='Lost aggro on '..enemy..(spell and (' — '..spell) or '')}
end
function W:Sample()
 local combat=read(UnitAffectingCombat,'player')==true
 self.threat=nil;self.threatAction=nil
 -- Every alert needs combat: once they are gone there is nothing to work out.
 if not combat and #self.alerts==0 then self.lastTankState=nil;return self.alerts end
 local alerts,seen={},{};local role=self:Role()
 local function add(key,kind,message,priority,blocks,shortMessage)
  if seen[key]then return end;seen[key]=true
  alerts[#alerts+1]={key=key,kind=kind,message=message,priority=priority,blocksRotation=blocks==true,shortMessage=shortMessage,emergency=true}
 end
 if combat then
  local health,max=read(UnitHealth,'player'),read(UnitHealthMax,'player')
  if type(health)=='number' and type(max)=='number' and max>0 and health>0 and health/max<.2 then
   local message= 'Low health — move out of danger and seek healing.'
   add('self-health','health',message,2,false,message)
  end
  local threatRelevant=self:GroupThreatRelevant(role) and read(UnitCanAttack,'player','target')==true
  local _,status
  if threatRelevant then _,status=read(UnitDetailedThreatSituation,'player','target') else self.lastTankState=nil end
  if threatRelevant and role=='tank' then
   local t=self:TankThreat();self.threat=t
   local action=self:ThreatAction(t)
   if action and action.color~='red' then action=nil end
   self.threatAction=action
   self.lastTankState=t and t.state
   -- Calm, short lines: what happened and what to press. Shown once per change (toast cooldown).
   if action then
    add('threat','threat',action.message,action.color=='red' and 2 or 4,false,action.message)
   end
  elseif threatRelevant and type(status)=='number' and status>=3 then add('threat','threat','You have aggro — reduce threat and let the tank recover it.',2,false,'You have aggro — let the tank recover it.') end
  for _,o in ipairs(FC.EncounterCoach and FC.EncounterCoach.currentOffers or {})do
   if o.expires>=now() and o.status=='observed' then
    if o.kind=='healing' and role=='healer' then
     local h,m=read(UnitHealth,o.unit),read(UnitHealthMax,o.unit)
     if type(h)=='number' and type(m)=='number' and m>0 and h>0 and h/m<.2 then
      add(o.key,'healing','URGENT HEAL: '..(read(UnitName,o.unit) or o.unit)..' — '..(o.name or 'use a ready heal')..'.',2)
     end
    end
   end
  end
 end
 if not combat then self.lastTankState=nil end
 if combat and role=='tank' then
  local units={};for i=1,4 do units[#units+1]='party'..i end;for i=1,40 do units[#units+1]='raid'..i end
  local groupSeen={}
  for _,unit in ipairs(units)do
   local guid=read(UnitGUID,unit)
   if guid and not groupSeen[guid] and read(UnitGroupRolesAssigned,unit)=='HEALER' and read(UnitIsDeadOrGhost,unit)==false then
    groupSeen[guid]=true
    local mana,max=read(UnitPower,unit,0),read(UnitPowerMax,unit,0)
    if type(mana)=='number' and type(max)=='number' and max>0 and mana/max<.05 then add('healer-mana:'..guid,'mana',(read(UnitName,unit) or 'Healer')..' is nearly out of Mana — avoid additional pulls.',2) end
   end
  end
 end
 table.sort(alerts,function(a,b)if a.priority==b.priority then return a.key<b.key end;return a.priority<b.priority end)
 self.alerts=alerts
 local present={}
 for _,alert in ipairs(alerts)do
  present[alert.key]=true
  if not self.lastLog[alert.key]then
   if FC.FightRecorder then FC.FightRecorder:Record('role_warning',{message=alert.message,warningKind=alert.kind,role=role,unit='player'}) end
  end
 end
 self.lastLog=present
 return alerts
end
function W:GetBlockingRecommendation()
 for _,alert in ipairs(self.alerts)do if alert.blocksRotation then return {message=alert.message,reason=alert.message,situation=alert.kind,encounterPrompt=true,blocksRotation=true,queue={}} end end
end
