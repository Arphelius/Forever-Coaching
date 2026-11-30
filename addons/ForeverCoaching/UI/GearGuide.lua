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
 local draw
 local link=CreateFrame('EditBox',nil,document.content,'InputBoxTemplate');link:SetSize(480,24);link:SetAutoFocus(false)
 local referenceLink=CreateFrame('EditBox',nil,document.content,'InputBoxTemplate');referenceLink:SetSize(680,24);referenceLink:SetAutoFocus(false);referenceLink:SetScript('OnEditFocusGained',function(self)self:HighlightText()end);referenceLink:SetScript('OnEscapePressed',function(self)self:ClearFocus()end)
 link:SetScript('OnEditFocusGained',function(self)self:HighlightText()end);link:SetScript('OnEscapePressed',function(self)self:ClearFocus()end)
 draw=function()
  document:Reset()
  insignia:Hide()
  link:Hide();referenceLink:Hide()
  local class,build=FC.GuideBrowser:GetContext()
  local guide=FC.GearGuide:ForBuild(class,build,UnitLevel and UnitLevel('player'))
  if faction=='Alliance' or faction=='Horde' then insignia:Show();document:AddWidget(insignia,62) end
  if not guide.available then document:Line(guide.notice or 'Choose a build.') else
   document:Line((guide.spec or guide.title or class)..(guide.role and ' / '..guide.role or ''),true)
   document:Tiles(guide.stats or {})
  end
  document:Group('Compare upgrades with SimGearForever',guide.companion)
  local steps={};for i,text in ipairs(guide.steps or {}) do steps[#steps+1]=i..'. '..text end
  if #steps>0 then document:Group('How to use SimGearForever',table.concat(steps,'\n\n')) end
  link:SetText(guide.url);link:Show();document:AddWidget(link,32)
  document:Line('Select the link and press Ctrl+C to copy it.')
  if guide.guideReference then document:Line('Wowhead Forever guide',true);referenceLink:SetText(guide.guideReference.url);referenceLink:Show();document:AddWidget(referenceLink,32)end
  document:Finish()
 end
 self:BuildGuideSelectors(parent,draw)
 draw()
end
