local CreateFrame = ForeverCoaching and ForeverCoaching.CreateLocalizedFrame or CreateFrame
ForeverCoaching = ForeverCoaching or {}

local button = CreateFrame(
    "Button",
    "ForeverCoachingMinimapButton",
    Minimap
)

button:SetSize(31, 31)
button:SetFrameStrata("MEDIUM")
button:SetFrameLevel(8)
button:RegisterForClicks("LeftButtonUp")
button:RegisterForDrag("LeftButton")
button:SetMovable(true)
button:EnableMouse(true)
button:SetClampedToScreen(false)

local angle = math.rad(135)
-- Collectors discover named Minimap children and reparent the original frame.
-- Leave placement and visibility to the collector while it owns the button.
local function onMinimap()
    return button:GetParent() == Minimap
end

local function direction(x, y)
    if math.atan2 then return math.atan2(y, x) end
    if x > 0 then return math.atan(y / x) end
    if x < 0 then return math.atan(y / x) + (y >= 0 and math.pi or -math.pi) end
    if y ~= 0 then return y > 0 and math.pi / 2 or -math.pi / 2 end
    return angle
end

local function positionOnRing()
    if not onMinimap() then return end
    -- Offsets are in the button's scale; the radius follows the minimap size.
    local scale = Minimap:GetEffectiveScale() / button:GetEffectiveScale()
    local radiusX = (Minimap:GetWidth() / 2 + 8) * scale
    local radiusY = (Minimap:GetHeight() / 2 + 8) * scale
    button:ClearAllPoints()
    button:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * radiusX, math.sin(angle) * radiusY)
end

local function followCursor()
    if not onMinimap() then
        button:SetScript("OnUpdate", nil)
        return
    end
    local centerX, centerY = Minimap:GetCenter()
    if not centerX or not centerY then return end
    local x, y = GetCursorPosition()
    local scale = Minimap:GetEffectiveScale()
    angle = direction(x / scale - centerX, y / scale - centerY)
    positionOnRing()
end

positionOnRing()
Minimap:HookScript("OnSizeChanged", positionOnRing)

button:SetScript("OnDragStart", function(self)
    if not onMinimap() then return end
    GameTooltip:Hide()
    self:SetScript("OnUpdate", followCursor)
    followCursor()
end)

button:SetScript("OnDragStop", function(self)
    self:SetScript("OnUpdate", nil)
    if not onMinimap() then return end
    followCursor()
    ForeverCoachingDB = ForeverCoachingDB or {}
    ForeverCoachingDB.minimapAngle = angle
    ForeverCoachingDB.minimapPosition = nil
end)

-- SavedVariables are available when this addon's ADDON_LOADED event fires.
button:RegisterEvent("ADDON_LOADED")
button:SetScript("OnEvent", function(self, event, addonName)
    if addonName ~= "ForeverCoaching" then return end
    ForeverCoachingDB = ForeverCoachingDB or {}
    local savedAngle = ForeverCoachingDB.minimapAngle
    local position = ForeverCoachingDB.minimapPosition
    if type(savedAngle) == "number" then
        angle = savedAngle
    elseif type(position) == "table" and type(position.x) == "number" and type(position.y) == "number" then
        local centerX, centerY = Minimap:GetCenter()
        if centerX and centerY then
            local scale = UIParent:GetEffectiveScale() / Minimap:GetEffectiveScale()
            angle = direction(position.x * scale - centerX, position.y * scale - centerY)
        end
    end
    positionOnRing()
    ForeverCoachingDB.minimapAngle = angle
    ForeverCoachingDB.minimapPosition = nil
    self:UnregisterEvent("ADDON_LOADED")
end)

button.icon = button:CreateTexture(nil, "BACKGROUND")
local iconPath = "Interface\\AddOns\\ForeverCoaching\\Media\\ForeverCoachingIcon.tga"
button.icon:SetTexture(iconPath)
button.icon:SetSize(28, 28)
button.icon:SetPoint("CENTER", button, "CENTER")

-- The artwork already contains the bronze rim and transparent corners.
button:SetHighlightTexture(iconPath, "ADD")
local highlight = button:GetHighlightTexture()
highlight:ClearAllPoints()
highlight:SetAllPoints(button.icon)
highlight:SetAlpha(.22)

button:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:SetText("Forever Coaching")
    GameTooltip:AddLine("Click to open or close your coaching window.", 1, 1, 1, true)
    if onMinimap() then
        GameTooltip:AddLine("Left-drag around the minimap ring.", 1, 1, 1, true)
    end
    if ForeverCoachingDB and ForeverCoachingDB.combatAnalysisReady then
        GameTooltip:AddLine("Combat analysis is ready to review.", 1, 0.82, 0.25, true)
    end
    GameTooltip:Show()
end)

button:SetScript("OnLeave", function()
    GameTooltip:Hide()
end)

button:SetScript("OnClick", function()
    if not ForeverCoaching or not ForeverCoaching.ToggleWindow then
        print("Forever Coaching: The coaching window isn't available.")
        return
    end
    ForeverCoaching:ToggleWindow()
end)
