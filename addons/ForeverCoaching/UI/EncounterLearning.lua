local CreateFrame=ForeverCoaching and ForeverCoaching.CreateLocalizedFrame or CreateFrame
local FC=ForeverCoaching
local positions={Learn=1,Scenarios=1,Talents=1}
local effects={{'damage','damage'},{'heal','healing'},{'interrupt','interrupts'},{'dispel','dispels'},{'applydebuff','debuffs'},{'applybuff','buffs'}}
local function recordedLessons(class,build,category)
 local source=FC.RecordedAbilityEvidence
 local guide=FC.GuideSources and FC.GuideSources:ForBuild(class,build)
 local specs=guide and FC.GuideSources.specs and FC.GuideSources.specs[class]
 local entry=specs and specs[guide.tree]
 if not entry or not source or source.schema~=3 then return {} end
 local spec=entry[1]:gsub('[^%w]','')
 if class=='DRUID' and spec=='feral' and build and build.role=='tank' then spec='guardian' end
 local sample=source.specs[class..':'..spec]
 if not sample then return {} end
 local items={}
 for _,item in pairs(sample.abilities)do if item.category==category then items[#items+1]=item end end
 table.sort(items,function(a,b)return a.name<b.name end)
 return items,sample
end
local function observedLevels(levels)
 local values,count={},0
 for level,n in pairs(levels or {})do values[#values+1]=tonumber(level);count=count+n end
 table.sort(values)
 for i,level in ipairs(values)do values[i]=tostring(level) end
 return #values>0 and table.concat(values,', ') or 'unavailable',count
end
local function utilityGuidance(class,item,spell)
 local trigger,purpose
 for _,lesson in ipairs(FC.AbilityLessons and FC.AbilityLessons[class] or {}) do
  local matches=lesson.name==item.name
  for _,id in ipairs(lesson.ids or {}) do
   if item.spellIDs and item.spellIDs[tostring(id)] then matches=true;break end
  end
  if matches then trigger,purpose=lesson.when,lesson.why;break end
 end
 if not trigger then
  if item.name=='Purge' then trigger='An enemy has a beneficial Magic effect you can remove.'
  elseif item.effects.interrupt then trigger='A dangerous, interruptible enemy cast is underway and it is your turn to stop it.'
  elseif item.effects.dispel then trigger='A target has an effect this spell can remove and the mechanic allows safe removal.'
  elseif item.effects.heal then trigger='An ally has taken damage and this heal fits the urgency and number of injured targets.'
  elseif item.effects.applybuff then trigger='The party needs the spell’s buff before or during the pull, or the buff is about to expire.'
  else trigger='Use it when the situation matches the ability effect described above.' end
 end
 local examples={}
 for _,dungeon in ipairs(FC.SupportedDungeons or {}) do
  local instance=item.instances[dungeon.key]
  for encounter,reference in pairs(instance and instance.examples or {}) do
   examples[#examples+1]={encounter=encounter,dungeon=dungeon.name,casts=reference.casts}
  end
 end
 table.sort(examples,function(a,b)
  local aTrash,bTrash=a.encounter=='Trash pulls',b.encounter=='Trash pulls'
  if aTrash~=bTrash then return not aTrash end
  if a.casts~=b.casts then return a.casts>b.casts end
  if a.dungeon~=b.dungeon then return a.dungeon<b.dungeon end
  return a.encounter<b.encounter
 end)
 local paragraphs={'|cffffcc66When to use it|r\n'..trigger:gsub('|','||')}
 purpose=purpose or spell and spell.description
 if purpose and purpose~='' then paragraphs[#paragraphs+1]=purpose:gsub('|','||') end
 if #examples>0 then
  local names={}
  for i=1,math.min(3,#examples) do
   local example=examples[i]
   names[i]='• '..example.dungeon:gsub('|','||')..' / '..example.encounter:gsub('|','||')
  end
  paragraphs[#paragraphs+1]='|cffffcc66Recorded encounters|r\n'..table.concat(names,'\n')
  paragraphs[#paragraphs+1]='Use the trigger above when it occurs. The examples show where players cast the spell.'
 end
 return table.concat(paragraphs,'\n\n')
end
local function showRecordedAbility(document,class,item,sample)
 local book=FC.ForeverSpellCatalog and FC.ForeverSpellCatalog.classes[class]
 local spell=book and book.spells[item.name]
 local levels,known=observedLevels(item.levels)
 local text='Observed player levels: '..levels..'\n\nRecorded in '..item.runs..' of '..sample.runs..' sampled runs for this spec.'
 if item.category=='rotation' then
  text=text..' Repeated on trash pulls in '..item.rotationRuns..' of those runs.'
 end
 if known<item.runs then text=text..' Player level was unavailable in '..(item.runs-known)..' of those runs.' end
 if spell and type(spell.level)=='number' and spell.level>0 then text=text..'\nListed unlock level: '..spell.level..'.' end
 local rankLevels={}
 for _,rank in ipairs(spell and spell.rankEffects or {})do
  if item.spellIDs and item.spellIDs[tostring(rank.id)] and type(rank.level)=='number' and rank.level>0 then rankLevels[rank.level]=1 end
 end
 if next(rankLevels) then text=text..'\nListed unlock levels for recorded ranks: '..observedLevels(rankLevels)..'.' end
 if spell and spell.description and spell.description~='' then text=text..'\n\nAbility effect: '..spell.description:gsub('|','||') end
 document:Group(item.name:gsub('|','||'),text)
 if item.category=='utility' then
  document:Group('Why use it',utilityGuidance(class,item,spell))
 end
 local observed={}
 for _,effect in ipairs(effects)do
  local count=item.effects[effect[1]]
  if count then observed[#observed+1]=effect[2]..' in '..count..' runs' end
 end
 if #observed>0 then document:Group('Recorded effects',table.concat(observed,', ')..'. These are effects attributed to the recorded ability.') end
 local changes={}
 for _,change in ipairs(item.changes or {})do
  changes[change.dungeon]=changes[change.dungeon] or {}
  local list=changes[change.dungeon]
  list[#list+1]=string.format('Level %d (%d sampled runs) → level %d (%d runs): %s dropped out and %s appeared.',change.low,change.before,change.high,change.after,change.old,change.new):gsub('|','||')
 end
 if not next(changes) and item.category=='rotation' then
  document:Line('The samples do not establish a usual level to stop using this ability or switch to another one.',false,'muted')
 elseif next(changes) then
  document:Line('The changes below compare runs at different levels within the same dungeon. The reports do not establish why a player switched.',false,'muted')
 end
 local firstExample
 for _,dungeon in ipairs(FC.SupportedDungeons or {})do
  local instance=item.instances[dungeon.key]
  local changesHere=changes[dungeon.key]
  if instance or changesHere then
   local details=''
   if instance then
    local instanceLevels=observedLevels(instance.levels)
    details='Player levels: '..instanceLevels..'. Used in '..instance.runs..' runs.'
    if instance.trash>0 or instance.boss>0 then details=details..'\n\nRecorded on trash in '..instance.trash..' runs and on bosses in '..instance.boss..' runs.' end
    if item.category=='utility' then
     local encounters={}
     for encounter in pairs(instance.examples or {}) do encounters[#encounters+1]=encounter end
     table.sort(encounters)
     for _,encounter in ipairs(encounters) do
      local example=instance.examples[encounter]
      details=details..'\n\n'..encounter:gsub('|','||')..' / '..example.casts..(example.casts==1 and ' cast' or ' casts')..' / report '..example.code..', fight '..example.fight
      if not firstExample then firstExample={dungeon=dungeon.name,encounter=encounter,reference=example} end
     end
    end
   end
   if changesHere then details=details..(instance and '\n\n' or '')..table.concat(changesHere,'\n') end
   document:Group(dungeon.name,details)
  end
 end
 return firstExample
end
function FC:BuildEncounterLearningPage(parent,mode)
 local coach=self.EncounterCoach;if not coach then return end
 local Theme=FC.ClassicTheme
 local document=Theme:Document(parent,Theme.METRICS.documentTop,'book')
 local guideLink=CreateFrame('EditBox',nil,document.content,'InputBoxTemplate');guideLink:SetSize(680,24);guideLink:SetAutoFocus(false)
 guideLink:SetScript('OnEditFocusGained',function(self)self:HighlightText()end);guideLink:SetScript('OnEscapePressed',function(self)self:ClearFocus()end)
 local previous,nextButton,counter,picker,draw
 local category='rotation'
 local function paragraph(title,body,tone)
  if body and body~='' then document:Line(title,true,tone);document:Line(body) end
 end
 draw=function()
  document:Reset()
  guideLink:Hide()
  local class,build,live=FC.GuideBrowser:GetContext()
  local scenarios
  if mode=='Scenarios' and FC.SpecScenarios then
   scenarios=build and FC.SpecScenarios.ForPreview and FC.SpecScenarios:ForPreview(class,build) or FC.SpecScenarios:ForCurrent(live)
  end
  local items,sample
  if mode=='Learn' then items,sample=recordedLessons(class,build,category)
  else items=mode=='Scenarios' and scenarios and scenarios.scenarios or mode=='Talents' and build and build.talents or {} end
  positions[mode]=math.max(1,math.min(positions[mode],math.max(1,#items)))
  local index=positions[mode];local item=items[index]
  local options={}
  for i,value in ipairs(items) do options[#options+1]={value=i,label=value.title or value.name} end
  picker:SetOptions(options,index,mode=='Scenarios' and 'Choose a scenario' or 'Choose a lesson')
  counter:SetText((item and index or 0)..' / '..#items);previous:SetEnabled(index>1);nextButton:SetEnabled(index<#items)
  if not item then document:Line(mode=='Scenarios' and 'Choose a specialization to see its scenarios.' or mode=='Learn' and (category=='rotation' and 'No harmful spells with repeated trash-pull casts are available for this specialization yet.' or 'No helpful or utility spells are available from the recorded examples for this specialization yet.') or 'No lessons available for this selection.')
  elseif mode=='Scenarios' then
   document:Line((scenarios.spec or class)..' / '..item.title,true)
   paragraph('When',item.trigger)
   if #(item.steps or {})>0 then
    for i,step in ipairs(item.steps) do
     document:Group(i..'. '..step.action,'|cffffcc66When:|r '..step.when..'\n\n|cffffcc66Why:|r '..step.why)
    end
   else paragraph('What to do',item.react) end
   paragraph('Before',item.prepare)
   paragraph('Avoid',item.avoid,'caution')
   if #(item.unavailable or {})>0 then paragraph('Not included',table.concat(item.unavailable,', '),'muted') end
  elseif mode=='Talents' then
   local lesson=FC.TalentLessons and FC.TalentLessons:GetLesson(class,build,item)
   if lesson then document:Group(item.name..' / rank '..item.rank,'|cffffcc66What it does:|r '..lesson.effect..'\n\n|cffffcc66Why it is used:|r '..lesson.why..'\n\n|cffffcc66Good for this build:|r '..(lesson.buildBenefit or lesson.why)) end
  else
   local example=showRecordedAbility(document,class,item,sample)
   if example then
    local report=example.reference
    document:Line('Copy example link / '..example.dungeon..' / '..example.encounter:gsub('|','||'),true)
    guideLink:SetText('https://forever.warcraftlogs.com/reports/'..report.code..'#fight='..report.fight..'&source='..report.actor)
    guideLink:Show();document:AddWidget(guideLink,32)
   end
  end
  local reference=FC.GuideSources and FC.GuideSources:ForBuild(class,build)
  if reference and mode~='Learn' then document:Line('Wowhead Forever guide',true);guideLink:SetText(reference.url);guideLink:Show();document:AddWidget(guideLink,32)end
  document:Finish()
 end
 local _,toolbar=self:BuildGuideSelectors(parent,function()positions[mode]=1;draw()end)
 if mode=='Learn' then
  local categoryPicker=self:GuidePicker(parent,0,0,144,function(value)category=value;positions[mode]=1;draw()end)
  categoryPicker:SetOptions({{value='rotation',label='Harmful rotation'},{value='utility',label='Helpful & utility'}},category,'Ability category')
  toolbar:Add(categoryPicker,8)
 end
 -- One toolbar row: class, spec, then Previous / n of m / Next and the direct picker.
 local height=Theme.METRICS.buttonHeight
 -- Small step buttons around the counter; the tooltip names them for screen readers and translators.
 local function step(label,tip)
  local b=Theme:NewButton(parent,label,false);b:SetWidth(24)
  b:HookScript('OnEnter',function(self)if GameTooltip then GameTooltip:SetOwner(self,'ANCHOR_TOP');GameTooltip:SetText(FC.Text and FC:Text(tip) or tip);GameTooltip:Show()end end)
  b:HookScript('OnLeave',function()if GameTooltip then GameTooltip:Hide()end end)
  return b
 end
 previous=step('<','Previous')
 counter=parent:CreateFontString(nil,'OVERLAY','GameFontHighlightSmall');counter:SetSize(44,height);counter:SetJustifyH('CENTER');if counter.SetJustifyV then counter:SetJustifyV('MIDDLE') end
 nextButton=step('>','Next')
 picker=self:GuidePicker(parent,0,0,220,function(index)positions[mode]=index;draw()end)
 toolbar:Add(previous,12);toolbar:Add(counter,2);toolbar:Add(nextButton,2);toolbar:Add(picker,8);toolbar:SetFlexible(picker,110)
 previous:SetScript('OnClick',function()positions[mode]=math.max(1,positions[mode]-1);draw()end)
 nextButton:SetScript('OnClick',function()positions[mode]=positions[mode]+1;draw()end)
 draw()
 local listener=CreateFrame('Frame',nil,parent)
 for _,event in ipairs({'PLAYER_TALENT_UPDATE','TRAIT_CONFIG_UPDATED','ACTIVE_TALENT_GROUP_CHANGED','PLAYER_SPECIALIZATION_CHANGED','SPELLS_CHANGED'}) do pcall(listener.RegisterEvent,listener,event) end
 listener:SetScript('OnEvent',function()if parent:IsShown() then draw()end end)
end
