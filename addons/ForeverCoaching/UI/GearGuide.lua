local CreateFrame=ForeverCoaching and ForeverCoaching.CreateLocalizedFrame or CreateFrame
local FC=ForeverCoaching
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
 draw=function()
  document:Reset()
  document.scroll:SetVerticalScroll(0)
  insignia:Hide()
  link:Hide();referenceLink:Hide()
  if faction=='Alliance' or faction=='Horde' then
   bannerTitle:SetText('Gear stat priorities')
   insignia:Show();document:AddWidget(insignia,47)
  end
  theme:SetSelected(simGearButton,showSimGear)
  simGearRow:Show();document:AddWidget(simGearRow,54)
  if showSimGear then
   document:Line('SimGearForever on CurseForge. Select the link and press Ctrl+C to copy it.',false,'muted')
   link:SetText(provider.url);link:Show();document:AddWidget(link,32)
   document:Line('Guide checked against SimGearForever '..provider.simGearVersion,false,'muted')
   for _,chapter in ipairs(provider.simGearChapters) do
    document:Line(chapter.label,true):SetFont('Fonts\\FRIZQT__.TTF',19,'OUTLINE')
    for _,section in ipairs(chapter.sections) do document:Group(section[1],section[2]) end
   end
   document:Finish()
   return
  end
  local class,build=FC.GuideBrowser:GetContext()
  local level=previewLevel>0 and previewLevel or liveLevel or (UnitLevel and UnitLevel('player'))
  local guide=FC.GearGuide:ForBuild(class,build,level)
  if not guide.available then document:Line(guide.notice or 'Choose a build.') else
   document:Line((guide.spec or guide.title or class)..(guide.role and ' / '..guide.role or ''),true)
   if guide.band then
    local locale=FC.Localization
    local heading=previewLevel==0 and (locale and locale:Message('gear.current_level_band',
     {level=guide.level,band={message=guide.bandMessage or guide.band}}) or 'Level '..guide.level..' / '..guide.band)
     or (locale and guide.bandMessage and locale:Text(guide.bandMessage) or guide.band)
    if previewLevel==0 and guide.level==60 then heading=guide.band end
    document:Line(heading,true):SetFont('Fonts\\FRIZQT__.TTF',22,'OUTLINE')
   end
   if guide.level==60 then
    for index,row in ipairs(guide.stats) do
     document:Group(index==1 and 'Level 60 stat priorities' or row.name,index==1 and (row.name..'\n\n'..row.why) or row.why)
    end
    document:Line(guide.limits,false,'muted')
   else
    document:Tiles(guide.stats or {})
    if guide.band then document:Line(guide.plan,false,'muted') end
   end
  end
  local reference=guide.level==60 and guide.statReference or guide.levelingReference or guide.guideReference and guide.guideReference.url
  if reference then
   document:Line(guide.level==60 and 'Wowhead Forever stat reference' or 'Wowhead Forever leveling reference',true)
   if guide.checked then document:Line('Reviewed '..guide.checked,false,'muted') end
   referenceLink:SetText(reference);referenceLink:Show();document:AddWidget(referenceLink,32)
  end
  document:Finish()
 end
 local _,toolbar=self:BuildGuideSelectors(parent,draw)
 local levels=FC.GearGuide.levels or {{value=0,label='Current level'}}
 levelPicker=self:GuidePicker(parent,0,0,155,function(value)
  previewLevel=value
  levelPicker:SetOptions(levels,previewLevel)
  draw()
 end)
 levelPicker:SetOptions(levels,previewLevel)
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
end
