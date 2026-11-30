local CreateFrame=ForeverCoaching and ForeverCoaching.CreateLocalizedFrame or CreateFrame
local FC=ForeverCoaching
local unpack=unpack or table.unpack
local positions={Scenarios=1,Talents=1}
local enhancementPages={
 rotation={
  {'Windfury Weapon','Before the pull, when your weapon imbue is missing.','Apply Windfury Weapon to your weapon.','Keeps your melee swings contributing to burst damage and Maelstrom Weapon opportunities.'},
  {'Strength of Earth Totem','At the start of a pull when the melee group will fight within totem range.','Drop Strength of Earth Totem near the melee group.','Gives nearby allies Strength. Keep the existing totem if it still covers the group.'},
  {'Windfury Totem','At the start of a pull when the group can benefit from Windfury and stay in range.','Drop Windfury Totem near the melee group.','Provides the air-slot melee buff while the group fights around the totem.'},
  {'Magma Totem','Several enemies are grouped and area damage will not break crowd control.','Drop Magma Totem beside the pack.','Damages nearby enemies. This is the fire-slot choice for area damage.','aoe','Fire Totem'},
  {'Searing Totem','One enemy is the main target and it is safe for a damage totem to attack.','Drop Searing Totem in range of the target.','Provides single-target fire damage. Use it in place of Magma Totem for this pull.','single','Fire Totem'},
  {'Mana Spring Totem','Use this water totem when the group needs Mana more than steady healing.','Drop Mana Spring Totem within range of the group.','Restores Mana. It shares the water slot with Healing Stream Totem.','mana','Water Totem'},
  {'Healing Stream Totem','Use this water totem when allies will benefit more from steady healing than Mana recovery.','Drop Healing Stream Totem within range of the party.','Provides steady group healing. Use it in place of Mana Spring Totem.','healing','Water Totem'},
  {'Rage of the Farseer','It is ready and you can stay in melee on an attackable target long enough to benefit.','Activate Rage of the Farseer while you can keep swinging.','Use the attack-speed window on weapon swings. Save it if the pull will end immediately or force you out of melee.'},
  {'Stormstrike','You are in safe melee range of the priority target and Stormstrike is ready.','Press Stormstrike on the target that needs to die first.','Deals melee damage and sets up your eligible Lightning Bolt or Earth Shock follow-up.'},
  {'Fire Nova','Your fire totem is close enough to hit several enemies without breaking crowd control.','Press Fire Nova while the pack is beside your fire totem.','The area damage centers on the totem. Place the totem where you want the damage.','aoe'},
  {'Lightning Bolt','Maelstrom Weapon makes Lightning Bolt instant and your priority target is in range.','Spend the instant cast on Lightning Bolt.','Adds ranged damage without pausing for a hard cast. Skip this step if your build does not have the proc.'},
  {'Flame Shock','Your target will live long enough for the damage over time and Flame Shock is missing or has expired.','Press Flame Shock on the priority target.','Maintains damage between melee abilities. It shares a cooldown with Earth Shock.','dot','Shock'},
  {'Earth Shock','Flame Shock is already active or the enemy will die quickly. Keep Earth Shock ready if you have the next interrupt.','Press Earth Shock on the priority target.','Adds instant damage. Hold it if your party needs it to stop the next cast.','instant','Shock'},
 },
 utility={
  {'Healing Wave','You or an ally need a substantial heal and you can finish the cast safely.','Cast Healing Wave on the injured target.','Use it to cover a healing gap before returning to melee.'},
  {'Lesser Healing Wave','An ally needs a faster direct heal and there is no time for Healing Wave.','Cast Lesser Healing Wave on the injured target if you have it learned.','Trades Mana efficiency for a faster response.'},
  {'Cure Disease','An ally has a removable Disease and the mechanic allows cleansing.','Cast Cure Disease on the affected ally.','Removes the Disease so the party does not have to heal through its remaining effect.'},
  {'Cure Poison','An ally has a removable Poison and the mechanic allows cleansing.','Cast Cure Poison on the affected ally.','Removes the Poison before it continues to affect the ally.'},
  {'Cure Toxins','An ally has a harmful effect your learned Cure Toxins can remove.','Cast Cure Toxins on that ally.','Use a direct cleanse when one target needs help right away.'},
  {'Purge','An enemy gains a beneficial Magic effect you can remove.','Cast Purge on the buffed enemy.','Removes an eligible enemy buff such as a shield or a damage boost.'},
  {'Poison Cleansing Totem','Party members keep taking removable Poison effects while fighting in the same area.','Drop Poison Cleansing Totem within range of the affected party members.','Use it to cover repeated poisoning. Use a direct cleanse when an ally cannot wait for a pulse.'},
  {'Cleansing Totem','The fight repeatedly applies effects your Cleansing Totem can remove.','Place Cleansing Totem near the affected allies.','Cover repeated ailments while the group stays near the totem.'},
  {'Grounding Totem','A dangerous enemy spell is about to land and the spell can be grounded.','Drop Grounding Totem near the party before the spell lands.','Cover the incoming spell, then restore Windfury Totem when the danger passes.'},
  {'Tremor Totem','An upcoming Fear or similar effect can be cleared by Tremor Totem.','Drop Tremor Totem where affected allies will stay in range.','Keeps the group fighting through the control effect. Restore Strength of Earth Totem afterward when appropriate.'},
  {'Earthbind Totem','Enemies need to be slowed so your group can kite or reposition.','Drop Earthbind Totem along the enemies’ path.','Slows enemies crossing its area. Use it when movement matters more than the regular earth-slot buff.'},
  {'Stoneskin Totem','Physical hits are putting sustained pressure on your party.','Drop Stoneskin Totem within range of the allies taking the hits.','Reduces physical damage taken. Return to Strength of Earth when the protection is no longer needed.'},
  {'Stoneclaw Totem','Loose enemies can be taunted by the totem and temporarily drawing them off the party would help.','Drop Stoneclaw Totem near the loose enemies and away from the next pack.','Buys a short window to reposition. Coordinate with your tank before moving enemies.'},
  {'Fire Resistance Totem','The pull has sustained Fire damage that the party can mitigate with resistance.','Drop Fire Resistance Totem near the group.','Use the resistance when it matters more than the fire-slot damage totem.'},
  {'Frost Resistance Totem','The pull has sustained Frost damage that the party can mitigate with resistance.','Drop Frost Resistance Totem near the group.','Use the resistance for that damage window, then restore the regular totem for its slot.'},
  {'Nature Resistance Totem','The group will take sustained Nature damage that can be mitigated with resistance.','Drop Nature Resistance Totem near the group.','Use it when Nature protection matters more than the normal totem buff.'},
  {'Grace of Air Totem','Your party wants the Agility buff and already has its Windfury needs covered.','Drop Grace of Air Totem within range of the allies using it.','Provides an air-slot group buff for that setup.'},
  {'Flametongue Totem','Your melee group benefits from the Flametongue buff more than another fire totem for this pull.','Drop Flametongue Totem within range of the melee group.','Adds fire damage to eligible melee hits while allies stay in range.'},
  {'Call of the Elements','You need to place the totem set you prepared for the next pull.','Press Call of the Elements after checking your Totem Bar.','Places the configured set together. Check the fire and water choices before you press it.'},
  {'Totemic Call','The party has moved away from your active totems and still needs them.','Press Totemic Call from the new position.','Moves active totems to you without choosing a new set.'},
  {'Totemic Recall','The pull is over and the group is leaving its current totem position.','Press Totemic Recall before moving on if the old totems are no longer needed.','Removes the old totems and returns some of their Mana cost.'},
  {'Water Walking','The group’s route crosses water and a party member needs to stay on the surface.','Cast Water Walking before that player enters the water.','Use it to help with the crossing, then resume normal pull preparation.'},
 },
}
local shamanLessons={}
for _,chapter in pairs(enhancementPages) do
 for _,lesson in ipairs(chapter) do shamanLessons[lesson[1]]=lesson end
end
-- Forever guides supply timing and purpose. The selected spec's ranked
-- Warcraft Logs examples determine which lessons the book can show.
local shamanRotation={
 elemental={
  {'Call of the Elements','Before engaging, when you have time to place the configured totems.','Press Call of the Elements to place your prepared set.','Use Mana Spring for caster sustain. Configure Strength of Earth and Windfury when the melee group needs their buffs.'},
  {'Mana Spring Totem','Your Mana-using allies can stay within range during the pull.','Drop Mana Spring Totem near the Mana users.','Helps sustain repeated spell casts over the pull.'},
  shamanLessons['Magma Totem'],shamanLessons['Searing Totem'],
  {'Flame Shock','Your priority target will live long enough for the damage over time to matter.','Press Flame Shock on the priority target.','Let the existing effect finish before replacing it.'},
  {'Lightning Mastery','The enemies are in range and you can stand still for the burst window.','Activate Lightning Mastery if your build has learned it.','Use the shorter lightning casts while you can finish them safely.'},
  {'Chain Lightning','Nearby enemies can all be hit safely. On one target use it selectively when Clearcasting and Mana allow.','Cast Chain Lightning on the priority target.','Spend Mana on jumps that matter and keep it away from controlled enemies.','aoe'},
  {'Fire Nova','Your active fire totem is beside a group you can damage safely.','Press Fire Nova when the pack is in range of the totem.','Deals area damage around the fire totem.','aoe'},
  {'Lightning Bolt','You have a safe cast window and no higher-priority spell is due.','Cast Lightning Bolt on the priority target.','Use it as your main filler while managing Mana.'},
 },
 restoration={
  {'Call of the Elements','Before the pull, while the party is safe and you can finish the setup cast.','Place your configured healing and support totem set.','Choose the water totem for the group’s needs and coordinate shared buffs with other Shamans.'},
  {'Stoneskin Totem','Repeated physical hits are pressuring the tank or party.','Place Stoneskin Totem in range of the allies taking damage.','Use the earth slot for mitigation when it has more value than a melee buff.','protection','Earth Totem'},
  {'Strength of Earth Totem','The melee group needs the Strength buff and physical damage is manageable.','Place Strength of Earth Totem in range of those allies.','Use the earth slot for group damage during a stable pull.','melee','Earth Totem'},
  {'Healing Stream Totem','The group will take steady damage while staying near your water totem.','Drop Healing Stream Totem in range of the group.','Provides passive recovery and shares a slot with Mana Spring Totem.','healing','Water Totem'},
  {'Mana Spring Totem','Mana users will benefit more from steady recovery than the group would from passive healing.','Drop Mana Spring Totem near the Mana users.','Use it in place of Healing Stream while the group needs Mana.','mana','Water Totem'},
  {'Mana Tide Totem','Your party has spent enough Mana to benefit and can stay in range.','Drop Mana Tide Totem if talented. Restore your usual water totem after it expires.','Use the recovery window before the group runs out of Mana.'},
  {'Riptide','An ally can benefit from healing over time or is a good starting target for an upcoming Chain Heal.','Apply Riptide to that ally when talented.','Prepares sustained recovery and supports a later Chain Heal.'},
  {'Chain Heal','Several injured allies are close enough for the heal to jump.','Start Chain Heal on an injured ally near the others.','Prefer a suitable Riptide target when the jumps will still reach the group.','healing'},
  {'Healing Wave','One ally needs substantial healing and your cast will land in time.','Cast Healing Wave on that ally.','Use direct healing for concentrated damage.','single'},
  {'Lesser Healing Wave','An ally needs direct healing before Healing Wave could finish.','Use Lesser Healing Wave if learned.','Trade efficiency for a quicker response.'},
  {'Searing Totem','The group is stable and you have Mana to spare for safe single-target damage.','Place Searing Totem where it can reach the target.','Adds passive damage while you stay focused on healing.','single'},
 },
 elehance={
  {'Strength of Earth Totem','Your melee-heavy group needs the Strength buff and can stay within range.','Place Strength of Earth Totem near the melee group.','Supports the melee group this hybrid is built around.'},
  {'Windfury Totem','Your melee group needs Windfury and another Shaman is not covering it.','Place Windfury Totem near the group.','Maintains melee support while you weave swings and casts.'},
  {'Flametongue Weapon','Before combat, when preparing the hybrid’s fire-imbued weapon.','Apply Flametongue Weapon if it is missing.','Keep the imbue active so melee swings contribute between spells.'},
  {'Mana Spring Totem','You and other Mana users will stay in range while you alternate melee with spells.','Drop Mana Spring Totem within reach of the group.','Supports repeated casts without changing your melee setup.'},
  shamanLessons['Magma Totem'],shamanLessons['Searing Totem'],
  {'Stormstrike','You can reach the priority target safely and Stormstrike is ready.','Use Stormstrike in melee, then look for a safe offensive spell follow-up.','Keeps the hybrid’s melee setup working alongside its Elemental spells.'},
  {'Fire Nova','The group is safely stacked around your active fire totem.','Use Fire Nova from the totem’s position.','Adds pack damage without committing to a hard cast.','aoe'},
  {'Flame Shock','Your priority target will live long enough for the damage over time to matter.','Apply Flame Shock and refresh when it falls off.','Maintains pressure between swings and other spells.'},
  {'Lightning Bolt','You have a safe cast window between melee swings.','Cast Lightning Bolt on your priority target when the cast fits.','Return to melee actions when the cast would cost you a swing.'},
  shamanLessons['Earth Shock'],
 },
}
local shamanUtilityNames={
 'Purge','Cure Disease','Cure Poison','Cure Toxins','Poison Cleansing Totem','Cleansing Totem',
 'Grounding Totem','Tremor Totem','Earthbind Totem','Stoneskin Totem','Stoneclaw Totem',
 'Fire Resistance Totem','Frost Resistance Totem','Nature Resistance Totem','Grace of Air Totem',
 'Flametongue Totem','Totemic Call','Totemic Recall',
}
local waterShield={'Water Shield','Before a pull, check whether Water Shield is missing or its charges are spent.','Apply or refresh Water Shield during a safe moment.','Helps sustain Mana for healing. Handle urgent heals before refreshing it.'}
local interrupt={'Earth Shock','A dangerous enemy cast is interruptible and it is your turn to stop it.','Use Earth Shock on the caster before the cast finishes.','Hold the shock for that cast when the group needs the interrupt.'}
local function spellbookPages(class,build,category)
 local source=FC.RecordedAbilityEvidence
 local guide=FC.GuideSources and FC.GuideSources:ForBuild(class,build)
 local specs=FC.GuideSources and FC.GuideSources.specs and FC.GuideSources.specs[class]
 local entry=guide and specs and specs[guide.tree]
 if not entry then return {} end
 local function key(name)return (name or ''):lower():gsub('[^%w]','') end
 local spec=key(entry[1])
 if class=='SHAMAN' and build and (build.title or ''):lower():find('elehance',1,true) then spec='elehance' end
 if class=='DRUID' and spec=='feral' and build and build.role=='tank' then spec='guardian' end
 local metric=build and build.role=='healer' and 'hps' or 'dps'
 local sample=source and source.schema==4 and source.specs[class..':'..spec..':'..metric]
 if not sample then return {} end
 if class=='SHAMAN' and (spec=='enhancement' or shamanRotation[spec]) then
  local lessons=enhancementPages[category]
  if spec~='enhancement' then
   if category=='rotation' then lessons=shamanRotation[spec]
   else
    lessons={}
    if spec=='restoration' then lessons[#lessons+1]=waterShield
    else
     lessons[#lessons+1]=shamanLessons['Healing Wave']
     lessons[#lessons+1]=shamanLessons['Lesser Healing Wave']
    end
    if spec~='elehance' then lessons[#lessons+1]=interrupt end
    for _,name in ipairs(shamanUtilityNames) do
     if spec~='restoration' or name~='Stoneskin Totem' then lessons[#lessons+1]=shamanLessons[name] end
    end
   end
  end
  local pages,groups={},{}
  for _,lesson in ipairs(lessons) do
   local name,when,action,effect,phase,slot=unpack(lesson)
   local item=sample.abilities[key(name)]
   if item then
    local page={item=item,step={when=when,action=action,why=effect},phase=phase}
    local slotPage=slot and groups[slot]
    if slotPage then
     local first=pages[slotPage]
     pages[slotPage]={item=first.item,title=slot,choices={first,page}}
    else
     pages[#pages+1]=page
     if slot then groups[slot]=#pages end
    end
   end
  end
  return pages
 end

 local items,added={},{}
 local function add(spell,step,phase)
  local id=key(spell)
  local item=sample.abilities[id]
  if item and item.category==category and not added[id] then
   added[id]=true
   items[#items+1]={item=item,step=step,phase=phase}
  end
 end
 local profile=build and FC.SpecScenarios and FC.SpecScenarios.ForPreview and FC.SpecScenarios:ForPreview(class,build)
 local phases=category=='rotation' and {'aoe','cleave','single'} or {'interrupt','utility','heal','movement','resources','burst'}
 for _,id in ipairs(phases) do
  for _,scenario in ipairs(profile and profile.scenarios or {}) do
   if scenario.id==id then
    for _,step in ipairs(scenario.steps or {}) do add(step.spell,step,id) end
   end
  end
 end
 if category=='utility' then
  for _,lesson in ipairs(FC.AbilityLessons and FC.AbilityLessons[class] or {}) do add(lesson.name,lesson) end
 elseif #items==0 then
  for _,item in pairs(sample.abilities) do
   if item.category=='rotation' then items[#items+1]={item=item} end
  end
  table.sort(items,function(a,b)
   if a.item.rotationRuns==b.item.rotationRuns then return a.item.name<b.item.name end
   return a.item.rotationRuns>b.item.rotationRuns
  end)
  for i=#items,6,-1 do items[i]=nil end
 end
 return items
end

local function buildLearnSpellbook(owner,parent)
 local theme=FC.ClassicTheme
 local ink={.25,.13,.07}
 local book=CreateFrame('Frame',nil,parent,'BackdropTemplate')
 book:SetPoint('TOPLEFT',72,theme.METRICS.documentTop)
 book:SetPoint('BOTTOMRIGHT',-72,28)
 book:SetBackdrop({bgFile='Interface\\Buttons\\WHITE8X8',edgeFile='Interface\\Buttons\\WHITE8X8',edgeSize=2})
 book:SetBackdropColor(.82,.67,.45,1);book:SetBackdropBorderColor(.37,.20,.095,1)
 local function stripe(left,width,color)
  local texture=book:CreateTexture(nil,'ARTWORK')
  texture:SetColorTexture(color[1],color[2],color[3],1)
  texture:SetPoint('TOPLEFT',left,-3);texture:SetPoint('BOTTOMLEFT',left,3);texture:SetWidth(width)
 end
 stripe(3,16,{.48,.29,.15});stripe(19,2,{.69,.49,.29})
 local rule=book:CreateTexture(nil,'ARTWORK')
 rule:SetColorTexture(.51,.32,.16,.6);rule:SetPoint('TOPLEFT',47,-87);rule:SetPoint('TOPRIGHT',-39,-87);rule:SetHeight(1)
 local function label(size,width)
  local fs=book:CreateFontString(nil,'OVERLAY','GameFontNormal')
  fs:SetFont('Fonts\\FRIZQT__.TTF',size,'');fs:SetShadowColor(0,0,0,0)
  fs:SetWidth(width);fs:SetTextColor(ink[1],ink[2],ink[3]);fs:SetJustifyH('LEFT');fs:SetWordWrap(true)
  return fs
 end
 local chapter=label(13,500);chapter:SetPoint('TOPLEFT',47,-29)
 local function outlined(size,width)
  local fs=label(size,width)
  fs:SetFont('Fonts\\FRIZQT__.TTF',size,'OUTLINE');fs:SetTextColor(1,.85,.56)
  return fs
 end
 local situation=outlined(18,222)
 situation:SetJustifyH('RIGHT');situation:SetPoint('TOPRIGHT',-39,-24)
 local icon=book:CreateTexture(nil,'ARTWORK')
 icon:SetSize(30,30);icon:SetPoint('TOPLEFT',47,-48);icon:SetTexCoord(.06,.94,.06,.94)
 local name=label(23,490);name:SetPoint('LEFT',icon,'RIGHT',10,0);name:SetMaxLines(1)
 local whenTitle=label(15,520);whenTitle:SetPoint('TOPLEFT',47,-104);whenTitle:SetText('When')
 local when=label(14,520);when:SetPoint('TOPLEFT',whenTitle,'BOTTOMLEFT',0,-7);when:SetMaxLines(4)
 local actionTitle=label(15,520);actionTitle:SetPoint('TOPLEFT',when,'BOTTOMLEFT',0,-17);actionTitle:SetText('What to press')
 local action=label(14,520);action:SetPoint('TOPLEFT',actionTitle,'BOTTOMLEFT',0,-7);action:SetMaxLines(3)
 local effect=label(13,520);effect:SetPoint('TOPLEFT',action,'BOTTOMLEFT',0,-14);effect:SetMaxLines(4)
 local alternatives={}
 for i=1,2 do
  local spellIcon=book:CreateTexture(nil,'ARTWORK')
  spellIcon:SetSize(25,25);spellIcon:SetTexCoord(.06,.94,.06,.94)
  spellIcon:SetPoint('TOPLEFT',47,-104-(i-1)*93)
  local title=outlined(19,485);title:SetPoint('LEFT',spellIcon,'RIGHT',10,0)
  local body=label(14,485);body:SetPoint('TOPLEFT',title,'BOTTOMLEFT',0,-8);body:SetMaxLines(4)
  alternatives[i]={icon=spellIcon,title=title,body=body}
 end
 local counter=label(12,112);counter:SetJustifyH('CENTER');counter:SetPoint('BOTTOM',book,'BOTTOM',0,22)
 local category,pages,index='rotation',{},1
 local activeClass,healing
 local previous=theme:NewButton(book,'<',34);previous:SetPoint('BOTTOMRIGHT',counter,'BOTTOMLEFT',-8,-3)
 local nextPage=theme:NewButton(book,'>',34);nextPage:SetPoint('BOTTOMLEFT',counter,'BOTTOMRIGHT',8,-3)
 local fold=book:CreateTexture(nil,'OVERLAY',nil,7)
 fold:SetColorTexture(.44,.25,.12,.88);fold:Hide()
 local labels={rotation='Rotation',utility='Helpful & utility'}
 local timings={aoe='AoE',cleave='Two Targets',single='Single Target',mana='Mana Recovery',healing='Group Healing',
  protection='Physical Protection',melee='Melee Support',dot='Damage Over Time',instant='Instant Damage'}
 local function setSpellIcon(texture,item,catalog)
  local spell=catalog and catalog.spells[item.name]
  local spellID=tonumber((next(item.spellIDs or {}))) or spell and spell.ids and spell.ids[1]
  local image=spellID and ((C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(spellID)) or (GetSpellTexture and GetSpellTexture(spellID)))
  texture:SetTexture(image or 'Interface\\Icons\\INV_Misc_Book_09')
  return spell
 end
 local function draw()
  local page=pages[index]
  local item=page and page.item
  local step=page and page.step
  local paired=page~=nil and page.choices~=nil
  chapter:SetText(labels[category])
  situation:SetText(paired and 'Choose one' or page and timings[page.phase] or '')
  counter:SetText(item and ('Page '..index..' / '..#pages) or 'Page 0 / 0')
  previous:SetEnabled(index>1);nextPage:SetEnabled(index<#pages)
  for _,widget in ipairs({icon,whenTitle,actionTitle,action,effect}) do widget:SetShown(item~=nil and not paired) end
  when:SetShown(not paired)
  for _,row in ipairs(alternatives) do row.icon:SetShown(paired);row.title:SetShown(paired);row.body:SetShown(paired) end
  local catalog=FC.ForeverSpellCatalog and FC.ForeverSpellCatalog.classes[activeClass]
  name:ClearAllPoints()
  if paired then
   name:SetPoint('TOPLEFT',47,-49);name:SetText(page.title)
   for i,row in ipairs(alternatives) do
    local choice=page.choices[i]
    setSpellIcon(row.icon,choice.item,catalog)
    row.title:SetText(timings[choice.phase]..' / '..choice.item.name)
    row.body:SetText(choice.step.when..'\n'..choice.step.action)
   end
   return
  end
  name:SetPoint('LEFT',icon,'RIGHT',10,0)
  name:SetText(item and item.name or 'No lesson available')
  if not item then
   when:SetText(category=='rotation' and 'No normal-pull spells were verified in the highest-output examples for this spec.' or 'No utility spells with situational guidance were found in the highest-output examples for this spec.')
   return
  end
  local spell=setSpellIcon(icon,item,catalog)
  when:SetText(step and step.when or healing and 'An ally needs recovery and this heal fits the incoming damage.' or 'This attack was repeatedly used on normal pulls. Check the target and whether your build has learned it.')
  action:SetText(step and (step.action or step.how) or 'Press '..item.name..(healing and ' when it can help the injured target or group.' or ' on your attackable target.'))
  local detail=step and step.why or spell and spell.description
  effect:SetText(detail or '')
 end
 local function cancelTurn()
  book:SetScript('OnUpdate',nil);fold:Hide()
 end
 local function turn(target)
  if target<1 or target>#pages or target==index then return end
  cancelTurn()
  local elapsed,changed=0,false
  local forward=target>index
  local edge=forward and 'RIGHT' or 'LEFT'
  local offset=forward and -3 or 3
  fold:ClearAllPoints()
  fold:SetPoint('TOP'..edge,offset,-3);fold:SetPoint('BOTTOM'..edge,offset,3)
  if fold.SetGradient and CreateColor then
   local paper=CreateColor(.85,.70,.49,1)
   local crease=CreateColor(.35,.18,.08,.98)
   fold:SetGradient('HORIZONTAL',forward and crease or paper,forward and paper or crease)
  end
  fold:SetWidth(1);fold:Show()
  book:SetScript('OnUpdate',function(_,delta)
   elapsed=elapsed+delta
   local fraction=math.min(1,elapsed/.28)
   fold:SetWidth(math.max(1,(book:GetWidth()-6)*(1-math.abs(1-2*fraction))))
   if fraction>=.5 and not changed then index=target;changed=true;draw() end
   if fraction>=1 then cancelTurn() end
  end)
 end
 previous:SetScript('OnClick',function()turn(index-1)end)
 nextPage:SetScript('OnClick',function()turn(index+1)end)
 local function refresh(reset)
  cancelTurn()
  local class,build=FC.GuideBrowser:GetContext()
  activeClass=class
  healing=build and build.role=='healer'
  pages=spellbookPages(class,build,category)
  index=reset and 1 or math.max(1,math.min(index,#pages))
  draw()
 end
 local _,toolbar=owner:BuildGuideSelectors(parent,function()refresh(true)end)
 local tabs=theme:Segmented(parent,{labels.rotation,labels.utility},function(chapterIndex)
  category=chapterIndex==1 and 'rotation' or 'utility';refresh(true)
 end)
 toolbar:Add(tabs,10);tabs:Select(1)
 refresh(true)
 local listener=CreateFrame('Frame',nil,parent)
 for _,event in ipairs({'PLAYER_TALENT_UPDATE','TRAIT_CONFIG_UPDATED','ACTIVE_TALENT_GROUP_CHANGED','PLAYER_SPECIALIZATION_CHANGED','SPELLS_CHANGED'}) do pcall(listener.RegisterEvent,listener,event) end
 listener:SetScript('OnEvent',function()if parent:IsShown() then refresh(false) end end)
end

function FC:BuildEncounterLearningPage(parent,mode)
 local coach=self.EncounterCoach;if not coach then return end
 if mode=='Learn' then return buildLearnSpellbook(self,parent) end
 local Theme=FC.ClassicTheme
 local document=Theme:Document(parent,Theme.METRICS.documentTop,'book')
 local guideLink=CreateFrame('EditBox',nil,document.content,'InputBoxTemplate');guideLink:SetSize(680,24);guideLink:SetAutoFocus(false)
 guideLink:SetScript('OnEditFocusGained',function(self)self:HighlightText()end);guideLink:SetScript('OnEscapePressed',function(self)self:ClearFocus()end)
 local previous,nextButton,counter,picker,draw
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
  local items=mode=='Scenarios' and scenarios and scenarios.scenarios or mode=='Talents' and build and build.talents or {}
  positions[mode]=math.max(1,math.min(positions[mode],math.max(1,#items)))
  local index=positions[mode];local item=items[index]
  local options={}
  for i,value in ipairs(items) do options[#options+1]={value=i,label=value.title or value.name} end
  picker:SetOptions(options,index,mode=='Scenarios' and 'Choose a scenario' or 'Choose a lesson')
  counter:SetText((item and index or 0)..' / '..#items);previous:SetEnabled(index>1);nextButton:SetEnabled(index<#items)
  if not item then document:Line(mode=='Scenarios' and 'Choose a specialization to see its scenarios.' or 'No lessons available for this selection.')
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
  end
  local reference=FC.GuideSources and FC.GuideSources:ForBuild(class,build)
  if reference and mode~='Learn' then document:Line('Wowhead Forever guide',true);guideLink:SetText(reference.url);guideLink:Show();document:AddWidget(guideLink,32)end
  document:Finish()
 end
 local _,toolbar=self:BuildGuideSelectors(parent,function()positions[mode]=1;draw()end)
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
