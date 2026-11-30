local CreateFrame=ForeverCoaching and ForeverCoaching.CreateLocalizedFrame or CreateFrame
local FC=ForeverCoaching
function FC:BuildGearGuidePage(parent)
 local document=FC.ClassicTheme:Document(parent,FC.ClassicTheme.METRICS.documentTop,'faction')
 local faction=UnitFactionGroup and UnitFactionGroup('player')
 local insignia=CreateFrame('Frame',nil,document.content)
 insignia:SetHeight(62);insignia:Hide()
 local emblem=insignia:CreateTexture(nil,'ARTWORK')
 emblem:SetSize(54,54);emblem:SetPoint('CENTER',0,3)
 emblem:SetTexCoord(0,.64,0,.64)
 if faction=='Alliance' or faction=='Horde' then
  emblem:SetTexture('Interface\\TargetingFrame\\UI-PVP-'..faction)
  local alliance=faction=='Alliance'
  local banner=insignia:CreateTexture(nil,'BACKGROUND')
  banner:SetTexture('Interface\\Buttons\\WHITE8X8')
  banner:SetVertexColor(alliance and .12 or .44,alliance and .28 or .10,alliance and .48 or .075,.42)
  banner:SetPoint('TOPLEFT');banner:SetPoint('BOTTOMRIGHT',0,5)
 end
 local draw,levelPicker
 local previewLevel,liveLevel=0
 local link=CreateFrame('EditBox',nil,document.content,'InputBoxTemplate');link:SetSize(480,24);link:SetAutoFocus(false)
 local referenceLink=CreateFrame('EditBox',nil,document.content,'InputBoxTemplate');referenceLink:SetSize(680,24);referenceLink:SetAutoFocus(false);referenceLink:SetScript('OnEditFocusGained',function(self)self:HighlightText()end);referenceLink:SetScript('OnEscapePressed',function(self)self:ClearFocus()end)
 link:SetScript('OnEditFocusGained',function(self)self:HighlightText()end);link:SetScript('OnEscapePressed',function(self)self:ClearFocus()end)
 draw=function()
  document:Reset()
  insignia:Hide()
  link:Hide();referenceLink:Hide()
  local class,build=FC.GuideBrowser:GetContext()
  local level=previewLevel>0 and previewLevel or liveLevel or (UnitLevel and UnitLevel('player'))
  local guide=FC.GearGuide:ForBuild(class,build,level)
  if faction=='Alliance' or faction=='Horde' then insignia:Show();document:AddWidget(insignia,62) end
  if not guide.available then document:Line(guide.notice or 'Choose a build.') else
   document:Line((guide.spec or guide.title or class)..(guide.role and ' / '..guide.role or ''),true)
   if guide.band then
    local heading=previewLevel==0 and ('Level '..guide.level..' / '..guide.band) or guide.band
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
  document:Group('Compare upgrades with SimGearForever',guide.companion)
  local steps={};for i,text in ipairs(guide.steps or {}) do steps[#steps+1]=i..'. '..text end
  if #steps>0 then document:Group('How to use SimGearForever',table.concat(steps,'\n\n')) end
  link:SetText(guide.url);link:Show();document:AddWidget(link,32)
  document:Line('Select the link and press Ctrl+C to copy it.')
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
end
