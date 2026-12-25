local CreateFrame=ForeverCoaching and ForeverCoaching.CreateLocalizedFrame or CreateFrame
local FC=ForeverCoaching
local simGearKeys={'item_comparison','current_gear','stat_weights','best_at_60'}
function FC:BuildGearGuidePage(parent)
 local theme=FC.ClassicTheme:ForFrame(parent)
 local document=theme:Document(parent,theme.METRICS.documentTop,'faction')
 local provider=FC.GearGuide
 local simGear=parent.journeyDestination and parent.journeyDestination.simGear
 local showSimGear=simGear~=nil
 local faction=UnitFactionGroup and UnitFactionGroup('player')
 local insignia=CreateFrame('Frame',nil,document.content)
 insignia:SetHeight(47);insignia:Hide()
 local emblem=insignia:CreateTexture(nil,'ARTWORK')
 emblem:SetSize(39,39);emblem:SetPoint('LEFT',8,2)
 emblem:SetTexCoord(0,.64,0,.64)
 if faction=='Alliance' or faction=='Horde' then
  emblem:SetTexture('Interface\\TargetingFrame\\UI-PVP-'..faction)
  local alliance=faction=='Alliance'
  local banner=insignia:CreateTexture(nil,'BACKGROUND')
  banner:SetTexture('Interface\\Buttons\\WHITE8X8')
  banner:SetVertexColor(alliance and .12 or .44,alliance and .28 or .10,alliance and .48 or .075,.42)
  banner:SetPoint('TOPLEFT');banner:SetPoint('BOTTOMRIGHT',0,5)
 end
 local bannerTitle=insignia:CreateFontString(nil,'OVERLAY','GameFontNormalLarge')
 bannerTitle:SetPoint('LEFT',emblem,'RIGHT',12,0)
 local draw,levelPicker
 local simGearRow=CreateFrame('Frame',nil,document.content)
 simGearRow:SetHeight(54)
 local simGearButton=theme:NewButton(simGearRow,'SimGearForever',240)
 simGearButton:SetSize(240,44)
 simGearButton:SetPoint('CENTER',0,2)
 simGearButton:GetFontString():SetFont('Fonts\\FRIZQT__.TTF',18,'')
 theme:CopperSurface(simGearButton,.8)
 simGearButton:SetScript('OnClick',function()
  showSimGear=not showSimGear
  draw()
 end)
 local previewLevel,liveLevel=0
 local link=CreateFrame('EditBox',nil,document.content,'InputBoxTemplate');link:SetSize(480,24);link:SetAutoFocus(false)
 local referenceLink=CreateFrame('EditBox',nil,document.content,'InputBoxTemplate');referenceLink:SetSize(680,24);referenceLink:SetAutoFocus(false);referenceLink:SetScript('OnEditFocusGained',function(self)self:HighlightText()end);referenceLink:SetScript('OnEscapePressed',function(self)self:ClearFocus()end)
 link:SetScript('OnEditFocusGained',function(self)self:HighlightText()end);link:SetScript('OnEscapePressed',function(self)self:ClearFocus()end)
 local locale=FC.Localization
 local function hasTranslation(id)
  local dictionary=locale and FC.LocaleMessages and FC.LocaleMessages[locale:GetLanguage()]
  return id and dictionary and dictionary[id] and dictionary[id]~=''
 end
 local function gearText(id,original)
  return locale and locale:Text(hasTranslation(id) and id or original) or original
 end
 local function gearKey(id,original)
  return hasTranslation(id) and id or original
 end
 local function messageLine(id,values,original)
  local row=document:Line(hasTranslation(id) and '' or original,false,'muted')
  if hasTranslation(id) then row:SetMessage(id,values) end
 end
 local function refreshLevels()
  local options={}
  for i,entry in ipairs(provider.levels or {{value=0,label='Current level'}}) do
   options[i]={value=entry.value,icon=entry.icon,
    label=gearKey(entry.message or 'gear.current_level',entry.label)}
  end
  levelPicker:SetOptions(options,previewLevel)
 end
 draw=function()
  if levelPicker then refreshLevels() end
  document:Reset()
  document.scroll:SetVerticalScroll(0)
  insignia:Hide()
  link:Hide();referenceLink:Hide()
  if faction=='Alliance' or faction=='Horde' then
   bannerTitle:SetText(gearKey('gear.stat_priorities','Gear stat priorities'))
   insignia:Show();document:AddWidget(insignia,47)
  end
  theme:SetSelected(simGearButton,showSimGear)
  simGearRow:Show();document:AddWidget(simGearRow,54)
  if showSimGear then
   document:Line(gearKey('gear.simgear.link','SimGearForever on CurseForge. Select the link and press Ctrl+C to copy it.'),false,'muted')
   link:SetText(provider.url);link:Show();document:AddWidget(link,32)
   messageLine('gear.simgear.version',{version=provider.simGearVersion},'Guide checked against SimGearForever '..provider.simGearVersion)
   for i,chapter in ipairs(provider.simGearChapters) do
    local key='gear.simgear.'..simGearKeys[i]
    local title=document:Line(gearKey(key..'.title',chapter.label),true)
    title:SetFont('Fonts\\FRIZQT__.TTF',19,'OUTLINE')
    if locale and locale:GetLanguage()~='en' then locale:RefreshWidget(title) end
    for j,section in ipairs(chapter.sections) do
     local sectionKey=key..'.step'..j
     document:Group(gearKey(sectionKey..'.title',section[1]),gearKey(sectionKey..'.detail',section[2]))
    end
   end
   document:Finish()
   return
  end
  local class,build=FC.GuideBrowser:GetContext()
  local level=previewLevel>0 and previewLevel or liveLevel or (UnitLevel and UnitLevel('player'))
  local guide=FC.GearGuide:ForBuild(class,build,level)
  if not guide.available then document:Line(gearKey('gear.notice.choose',guide.notice or 'Choose a build.')) else
   local role=guide.role and gearText('gear.role.'..guide.role,guide.role)
   document:Line((guide.spec or guide.title or class)..(role and ' / '..role or ''),true)
   if guide.band then
    local locale=FC.Localization
    local heading=previewLevel==0 and (locale and locale:Message('gear.current_level_band',
     {level=guide.level,band={message=guide.bandMessage or guide.band}}) or 'Level '..guide.level..' / '..guide.band)
     or (locale and guide.bandMessage and locale:Text(guide.bandMessage) or guide.band)
    if previewLevel==0 and guide.level==60 then heading=gearKey(guide.bandMessage,guide.band) end
    local title=document:Line(heading,true)
    title:SetFont('Fonts\\FRIZQT__.TTF',22,'OUTLINE')
    if locale and locale:GetLanguage()~='en' then locale:RefreshWidget(title) end
   end
   if guide.level==60 then
    for index,row in ipairs(guide.stats) do
     if index==1 then
      document:Group(gearKey('gear.endgame.title','Level 60 stat priorities'),
       gearText(row.nameMessage,row.name)..'\n\n'..gearText(row.whyMessage,row.why))
     else document:Group(gearKey(row.nameMessage,row.name),gearKey(row.whyMessage,row.why)) end
    end
    local limits=gearText('gear.limits.general',guide.limits)
    if hasTranslation('gear.limits.general') and guide.role=='healer' then limits=limits..' '..locale:Text('gear.limits.healer') end
    document:Line(limits,false,'muted')
   else
    local tiles={}
    for i,row in ipairs(guide.stats or {}) do
     tiles[i]={name=gearKey(row.nameMessage,row.name),why=gearKey(row.whyMessage,row.why)}
    end
    document:Tiles(tiles)
    if guide.band then document:Line(gearKey(guide.planMessage,guide.plan),false,'muted') end
   end
  end
  local reference=guide.level==60 and guide.statReference or guide.levelingReference or guide.guideReference and guide.guideReference.url
  if reference then
   document:Line(guide.level==60 and gearKey('gear.reference.stats','Wowhead Forever stat reference')
    or gearKey('gear.reference.leveling','Wowhead Forever leveling reference'),true)
   if guide.checked then messageLine('gear.reference.reviewed',{date=guide.checked},'Reviewed '..guide.checked) end
   referenceLink:SetText(reference);referenceLink:Show();document:AddWidget(referenceLink,32)
  end
  document:Finish()
 end
 local syncSelectors,toolbar=self:BuildGuideSelectors(parent,draw)
 levelPicker=self:GuidePicker(parent,0,0,155,function(value)
  previewLevel=value
  draw()
 end)
 toolbar:Add(levelPicker)
 parent:RegisterEvent('PLAYER_LEVEL_UP')
 parent:SetScript('OnEvent',function(_,_,level)
  liveLevel=tonumber(level)
  if previewLevel==0 then draw() end
 end)
 parent:HookScript('OnHide',function()parent:UnregisterEvent('PLAYER_LEVEL_UP')end)
 parent:HookScript('OnShow',function()liveLevel=nil;parent:RegisterEvent('PLAYER_LEVEL_UP');draw()end)
 draw()
 parent.refreshLanguage=draw
 parent.reopen=function(to)
  simGear=to and to.simGear
  showSimGear,previewLevel,liveLevel=simGear~=nil,0,nil
  syncSelectors();draw()
 end
end
