local CreateFrame = ForeverCoaching and ForeverCoaching.CreateLocalizedFrame or CreateFrame

-- ForeverCoaching.lua
-- Main dashboard UI

ForeverCoaching = ForeverCoaching or {}
local FC = ForeverCoaching
local unpack = unpack or table.unpack

-- Register before dashboard setup so preview load failures remain diagnosable.
SLASH_FOREVERCOACHINGARTPREVIEW1 = "/fcpreview"
if not SlashCmdList then SlashCmdList = {} end
if not SlashCmdList.FOREVERCOACHINGARTPREVIEW then
SlashCmdList.FOREVERCOACHINGARTPREVIEW = function(query)
    if type(FC.OpenTalentArtPreview) == "function" then
        FC:OpenTalentArtPreview(query)
    else
        print("Forever Coaching: UI/TalentArtPreview.lua has not loaded. Enable errors with /console scriptErrors 1, then /reload and report the first error. Check the installed TOC includes UI/TalentArtPreview.lua.")
    end
end
end

print("Forever Coaching: Main UI loaded")

-- Theme
local Theme = FC.ClassicTheme
local GOLD = Theme:Palette({1,.72,.20},{.68,.84,1})
local TEXT  = { 0.88, 0.92, 1.00 }
local MUTED = FC.ClassicTheme and FC.ClassicTheme.MUTED or { 0.85, 0.83, 0.78 }
local DARK  = { 0.045, 0.035, 0.025, 0.96 }
local PANEL = { 0.075, 0.060, 0.040, 0.94 }
local EDGE  = { 0.34, 0.27, 0.17 }

-- Layout: SimGear-style slim header (title row, then a row of tabs sized to their text),
-- no sidebar, one window size for every tab (UI/ClassicTheme.lua METRICS).
local M = Theme.METRICS
local CONTENT_W = M.width - 2 * M.gutter
local CARD_W = CONTENT_W - 2 * 18 - 26 -- inside a scroll frame: margins and the scroll bar

local function MakeBackdrop(frame, color, edgeColor, theme)
    if not frame.SetBackdrop then
        return
    end

    frame:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = false,
        edgeSize = 12,
        insets = { left = 4, right = 4, top = 4, bottom = 4 },
    })

    theme=theme or Theme:ForFrame(frame)
    if theme:IsAlliance() and color[1]>color[3] then
        local r,g,b,a=unpack(color)
        color={b*.72,g*1.12,r*1.32,a}
    end
    edgeColor=theme:Palette(edgeColor,theme:Colors().edge)
    frame:SetBackdropColor(
        color[1], color[2], color[3], color[4] or 1
    )

    frame:SetBackdropBorderColor(
        edgeColor[1], edgeColor[2], edgeColor[3], 1
    )
end

local function AddText(parent, text, size, color)
    local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    fs:SetFont("Fonts\\FRIZQT__.TTF", size, "")
    fs:SetTextColor(color[1], color[2], color[3])
    fs:SetText(text)
    return fs
end

local function AddResourceCompass(page,ink)
    local compass=CreateFrame("Frame",nil,page)
    compass:SetSize(82,48)
    compass:SetPoint("TOPRIGHT",-12,-10)
    local north=AddText(compass,"N",10,ink)
    north:SetPoint("TOP",0,0)
    local function stroke(x1,y1,x2,y2)
        local line=compass:CreateLine(nil,"ARTWORK")
        line:SetStartPoint("TOP",compass,x1,y1)
        line:SetEndPoint("TOP",compass,x2,y2)
        line:SetThickness(1)
        line:SetColorTexture(ink[1],ink[2],ink[3],.78)
    end
    stroke(0,-12,-6,-24)
    stroke(0,-12,6,-24)
    stroke(-6,-24,0,-21)
    stroke(6,-24,0,-21)
    stroke(0,-21,0,-30)
    local coordinates=AddText(compass,"",10,ink)
    coordinates:SetPoint("TOP",0,-34)
    local function updateCoordinates()
        local mapID=C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
        local position=mapID and C_Map.GetPlayerMapPosition and C_Map.GetPlayerMapPosition(mapID,"player")
        if position then
            local x,y=position:GetXY()
            coordinates:SetText(string.format("%.1f, %.1f",x*100,y*100))
        else
            coordinates:SetText("—, —")
        end
    end
    local elapsed=0
    compass:SetScript("OnUpdate",function(_,delta)
        elapsed=elapsed+delta
        if elapsed<.5 then return end
        elapsed=0
        updateCoordinates()
    end)
    updateCoordinates()
end

local function FitButton(button, minimum)
    return Theme:FitButton(button, minimum, 18)
end

local function NewButton(parent, label, minimum)
    return Theme:ForFrame(parent):NewButton(parent, label, minimum)
end

-- Main window
local frame = CreateFrame(
    "Frame",
    "ForeverCoachingFrame",
    UIParent,
    "BackdropTemplate"
)

frame:SetSize(M.width, M.height)
frame:SetPoint("CENTER")
frame:SetFrameStrata("DIALOG")
frame:SetMovable(true)
frame:EnableMouse(true)
frame:RegisterForDrag("LeftButton")
frame:SetScript("OnDragStart", function(self)
    if self:IsMovable() then self:StartMoving() end
end)
frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
frame:SetClampedToScreen(true)
-- Let Blizzard's standard Escape handling close the dashboard.
if not UISpecialFrames then UISpecialFrames = {} end
local registeredForEscape = false
for _, name in ipairs(UISpecialFrames) do
    if name == "ForeverCoachingFrame" then registeredForEscape = true; break end
end
if not registeredForEscape then
    table.insert(UISpecialFrames, "ForeverCoachingFrame")
end
MakeBackdrop(frame, DARK, GOLD)
if FC.ClassicTheme then FC.ClassicTheme:Artwork(frame,.30) end

-- Header: row 1 icon, title, character and close; row 2 the tabs and Language.
local header = CreateFrame("Frame", nil, frame, "BackdropTemplate")
header:SetPoint("TOPLEFT", frame, "TOPLEFT", M.gutter, -M.gutter)
header:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -M.gutter, -M.gutter)
header:SetHeight(M.headerHeight)
MakeBackdrop(header, { PANEL[1], PANEL[2], PANEL[3], .66 }, GOLD)
Theme:AlliancePaper(header)

local logo = header:CreateTexture(nil, "ARTWORK")
logo:SetTexture("Interface\\AddOns\\ForeverCoaching\\Media\\ForeverCoachingIcon.tga")
logo:SetSize(18, 18)
logo:SetPoint("TOPLEFT", header, "TOPLEFT", 12, -15)

local title = AddText(header, "FOREVER COACHING", 14, GOLD)
title:SetPoint("LEFT", logo, "RIGHT", 8, 0)

local characterText = AddText(header, "Loading character...", 11, MUTED)
characterText:SetPoint("LEFT", title, "RIGHT", 20, 0)
characterText:SetPoint("RIGHT", header, "TOPRIGHT", -32, -24)
characterText:SetJustifyH("RIGHT")
characterText:SetWordWrap(false)

local close = CreateFrame("Button", nil, header, "UIPanelCloseButton")
close:SetSize(24, 24)
close:SetPoint("TOPRIGHT", header, "TOPRIGHT", -2, -12)
close:SetScript("OnClick", function()
    frame:Hide()
end)

local TAB_TOP = -48

-- Language: a dropdown at the right of the tab row. Its list belongs to the header, so it
-- always opens above the dashboard (the separate window opened behind it).
local languageButton, languageMenu
local localization = FC.Localization
if localization and localization.languages then
    languageButton = Theme:Dropdown(header, 112, false)
    languageButton:SetPoint("TOPRIGHT", header, "TOPRIGHT", -10, TAB_TOP)
    languageMenu = Theme:Menu(languageButton, 152)
    languageMenu:ClearAllPoints()
    languageMenu:SetPoint("TOPRIGHT", languageButton, "BOTTOMRIGHT", 0, -2)
    local selectedCaption = languageButton:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    selectedCaption:SetPoint("LEFT", languageButton, "LEFT", 8, 0)
    selectedCaption:SetPoint("RIGHT", languageButton, "RIGHT", -22, 0)
    selectedCaption:SetJustifyH("LEFT")
    selectedCaption:SetWordWrap(false)
    local rows = {}
    local function syncLanguage()
        local code = localization:GetLanguage()
        for _, language in ipairs(localization.languages) do
            if language.code == code then
                localization:SetNativeLabel(selectedCaption, language)
                return
            end
        end
    end
    for index, language in ipairs(localization.languages) do
        local row = Theme:NewButton(languageMenu, "", false)
        -- Button font states can replace the font on its managed FontString.
        -- The language names need their own font regardless of the hover state.
        local caption = localization:Bind(row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"))
        caption:SetPoint("LEFT", row, "LEFT", 6, 0)
        caption:SetPoint("RIGHT", row, "RIGHT", -6, 0)
        caption:SetJustifyH(language.code == "ar" and "RIGHT" or "LEFT")
        caption:SetWordWrap(false)
        localization:SetNativeLabel(caption, language)
        row.languageCaption = caption
        row:SetPoint("TOPLEFT", languageMenu, "TOPLEFT", 4, -4 - (index - 1) * 21)
        row:SetPoint("TOPRIGHT", languageMenu, "TOPRIGHT", -4, -4 - (index - 1) * 21)
        local code = language.code
        row:SetScript("OnClick", function()
            languageMenu:Hide(); Theme:SetOpen(languageButton, false)
            localization:SetLanguage(code)
        end)
        rows[index] = row
    end
    languageMenu:SetHeight(#rows * 21 + 7)
    languageButton:SetScript("OnClick", function()
        if languageMenu:IsShown() then languageMenu:Hide(); Theme:SetOpen(languageButton, false); return end
        if FC.openGuidePicker then FC.openGuidePicker:Hide() end
        FC.openGuidePicker = languageMenu
        for index, row in ipairs(rows) do
            local selected = localization.languages[index].code == localization:GetLanguage()
            Theme:SetSelected(row, selected)
            local colors = Theme:Colors()
            row.languageCaption:SetTextColor(unpack(selected and colors.gold or colors.text))
        end
        languageMenu:Show(); Theme:SetOpen(languageButton, true)
    end)
    languageButton:HookScript("OnShow", syncLanguage)
    syncLanguage()
    FC.languageListeners = FC.languageListeners or {}
    table.insert(FC.languageListeners, syncLanguage)
    -- /fclanguage and other callers open this menu on the dashboard.
    function FC:OpenLanguageMenu()
        if not frame:IsShown() then FC:ToggleWindow() end
        if not languageMenu:IsShown() then languageButton:GetScript("OnClick")(languageButton) end
    end
end

-- Content panel: its background stays in place when tabs change. Translucent, so the
-- background art shows; reading panels and text groups keep darker strips behind text.
local content = CreateFrame("Frame", nil, frame, "BackdropTemplate")
content:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, -6)
content:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -M.gutter, M.gutter)
MakeBackdrop(content, { PANEL[1], PANEL[2], PANEL[3], M.contentAlpha }, EDGE)
if FC.ClassicTheme then FC.ClassicTheme:Artwork(content,.34) end

-- Character details, one line in the header.
local function UpdateCharacterInfo()
    local name = UnitName("player") or "Unknown"
    local level = UnitLevel("player") or "?"
    local _, class = UnitClass("player")
    local className = class and class:sub(1,1)..class:sub(2):lower() or "Unknown"

    if FC.GetCharacterInfo then
        local ok, info = pcall(FC.GetCharacterInfo, FC)
        if ok and info then
            name = info.name or name
            level = info.level or level
            className = info.className or className
        end
    end

    local specName
    if GetSpecialization and GetSpecializationInfo and FC.SpecScenarios and FC.SpecScenarios.NameForSpecialization then
        local specIndex = GetSpecialization()
        if specIndex then
            local specID = GetSpecializationInfo(specIndex)
            if not (issecretvalue and issecretvalue(specID)) then
                specName = FC.SpecScenarios:NameForSpecialization(class,specID)
            end
        end
    end

    local levelLabel = FC.Localization and FC.Localization:Text("Level") or "Level"
    characterText:SetText(
        tostring(name) .. "  ·  " .. levelLabel .. " " .. tostring(level) .. "  ·  " .. tostring(className) ..
        (specName and ("  ·  " .. specName) or "")
    )
end

-- Page helpers
local currentPage

-- Heading and its description on one line; the description is cut with "..." when long.
local function AddSection(parent, heading, description)
    local theme=Theme:ForFrame(parent)
    local headingText = AddText(parent, heading, 14, theme:Palette({1,.72,.20},GOLD))
    headingText:SetPoint("TOPLEFT", parent, "TOPLEFT", M.pagePadding, M.pageTop)

    local desc = AddText(parent, description, 11, theme.MUTED)
    desc:SetPoint("LEFT", headingText, "RIGHT", 12, 0)
    desc:SetPoint("RIGHT", parent, "RIGHT", -M.pagePadding, 0)
    desc:SetWordWrap(false)
    desc:SetJustifyH("LEFT")

    return headingText
end

local function AddCard(parent, heading, body, y, height)
    local card = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    card:SetPoint("TOPLEFT", parent, "TOPLEFT", 18, y)
    card:SetSize(CARD_W, height)
    MakeBackdrop(card, DARK, EDGE)
    Theme:CopperSurface(card,.74,34)

    local cardTitle = AddText(card, heading, 12, GOLD)
    card.title=cardTitle
    cardTitle:SetPoint("TOPLEFT", card, "TOPLEFT", 12, -10)

    local cardBody = AddText(card, body, 11, TEXT)
    cardBody:SetPoint("TOPLEFT", cardTitle, "BOTTOMLEFT", 0, -8)
    cardBody:SetPoint("RIGHT", card, "RIGHT", -12, 0)
    cardBody:SetJustifyH("LEFT")
    cardBody:SetJustifyV("TOP")
    cardBody:SetWordWrap(true)

    return card,cardBody
end

-- External tool URLs are selectable in the addon so they can be copied without chat.
local pages = {
    Journey = {
        heading = "My Journey",
        description = "Browse milestones for your character.",
        cards = {},
    },
    MyLogs = {
        heading = "My Logs",
        description = "Review whole-dungeon damage or healing and find a goal for your next run.",
        cards = {},
    },
    Rotation = {
        heading = "Optimization",
        description = "Whole-dungeon, trash and boss performance from recorded runs.",
        cards = {},
    },
    Talents = {
        heading = "Talent Builds",
        description = "Browse every class, compare activities, and open a build for its talents.",
        cards = {},
    },
    Scenarios = {
        heading = "Combat Scenarios",
        description = "Browse a class, specialization and combat situation.",
        cards = {},
    },
    Learn = {
        heading = "Learn Your Class",
        description = "learn.intro.body",
        cards = {},
    },
    Gear = {
        heading = "gear.heading",
        description = "Useful stats and upgrade comparisons for your chosen build.",
        cards = {},
    },
    Professions = {
        heading = "Professions",
        description = "Compare primary professions and leveling guides for your spec.",
        cards = {},
    },
    Resources = {
        heading = "Resources & Performance",
        description = "Sources, inspiration and companion tools. Select a URL and press Ctrl+C to copy.",
        cards = {},
    },
    Tutorial = {
        heading = "Tutorial",
        cards = {},
    },
}

local navButtons = {}
local ShowTab, StyleMyJourneyButton
local journeySpellHistory = CreateFrame("Frame")
if journeySpellHistory.RegisterEvent then
    pcall(journeySpellHistory.RegisterEvent, journeySpellHistory, "LEARNED_SPELL_IN_TAB")
end
journeySpellHistory:SetScript("OnEvent", function(_, _, spellID)
    if (issecretvalue and issecretvalue(spellID)) or type(spellID) ~= "number" or spellID <= 0 then return end
    ForeverCoachingDB = ForeverCoachingDB or {}
    local guid = UnitGUID("player")
    if not guid or (issecretvalue and issecretvalue(guid)) then return end
    local histories = ForeverCoachingDB.journeyLearnedSpells or {}
    ForeverCoachingDB.journeyLearnedSpells = histories
    local spells = histories[guid] or {}
    histories[guid] = spells
    for i = #spells, 1, -1 do if spells[i] == spellID then table.remove(spells, i) end end
    table.insert(spells, 1, spellID)
    if #spells > 64 then table.remove(spells) end
end)

local journeyTabs = {
    Talents = "Talents", ["Spell practice"] = "Learn",
    Professions = "Professions", Gear = "Gear", ["Dungeon reviews"] = "MyLogs",
}

local journeyMilestones = {
    {10, "First talent point"}, {25, "Leveling milestone"},
    {40, "Mount milestone"}, {50}, {60, "Level cap"},
}
local professionCheckpoints = {75, 150, 225, 300}
local journeyRarities = {
    Common = {25, .92, .91, .86},
    Uncommon = {40, .49, .88, .42},
    Rare = {60, .46, .74, 1},
    Epic = {100, .81, .58, 1},
    Legendary = {200, 1, .61, .26},
}
local journeyRarityOrder = {"Common", "Uncommon", "Rare", "Epic", "Legendary"}
local journeyCoreAwards = {
    firstTalent="Uncommon", capstone="Epic", spellQuiz="Rare",
    firstDungeon="Common", improvedDungeonAllMetrics="Rare", beatDungeonReference="Legendary",
    learnRotationPractice="Common", scenarioRotationPractice="Uncommon", professionRecipe="Legendary",
    ["gear:stats"]="Epic", ["gear:almost"]="Epic", ["gear:equipped"]="Legendary",
}
local function JourneyReward(key, rarity)
    if key == "gear:almost" then return 150 end
    return journeyRarities[rarity][1]
end
local function LevelRarity(level)
    if level == 60 then return "Legendary" end
    if level == 50 then return "Epic" end
    if level == 40 then return "Rare" end
    if level == 25 then return "Uncommon" end
    return "Common"
end
local professionRarities = {[75]="Common", [150]="Uncommon", [225]="Rare", [300]="Epic"}

local function JourneyAwards(create)
    local guid = UnitGUID("player")
    if (issecretvalue and issecretvalue(guid)) or not guid then return end
    ForeverCoachingDB = ForeverCoachingDB or {}
    if create then
        ForeverCoachingDB.journeyAwards = ForeverCoachingDB.journeyAwards or {}
        local awards = ForeverCoachingDB.journeyAwards
        awards[guid] = awards[guid] or {}
    end
    return ForeverCoachingDB.journeyAwards and ForeverCoachingDB.journeyAwards[guid]
end

local function JourneyAward(key, rarity)
    local awards = JourneyAwards(true)
    if awards then awards[key] = rarity end
end

local toast, toastStarted
local toastQueue = {}

local function ShowNextJourneyToast()
    local milestone = table.remove(toastQueue, 1)
    if not milestone then toast:Hide(); return end
    toast.icon:SetTexture("Interface\\Icons\\" .. milestone[2])
    toast.title:SetText(milestone[1])
    toastStarted = 0
    toast:SetAlpha(1)
    toast:Show()
end

local function QueueJourneyToast(title, icon)
    toastQueue[#toastQueue+1] = {title, icon}
    if not toast then
        toast = CreateFrame("Frame", "ForeverCoachingJourneyMilestoneToast", UIParent, "BackdropTemplate")
        toast:SetPoint("TOP", UIParent, "TOP", 0, -104)
        toast:SetSize(356, 76)
        toast:SetFrameStrata("HIGH")
        toast:EnableMouse(false)
        toast:Hide()
        local theme = Theme:ForFrame(toast)
        local accent = theme:Palette({1,.72,.20}, GOLD)
        MakeBackdrop(toast, {.11,.071,.036,.97}, accent, theme)
        toast.icon = toast:CreateTexture(nil, "ARTWORK")
        toast.icon:SetSize(42, 42)
        toast.icon:SetPoint("LEFT", 16, 0)
        local heading = AddText(toast, "Journey milestone earned", 12, accent)
        heading:SetPoint("TOPLEFT", 70, -17)
        toast.title = AddText(toast, "", 16, TEXT)
        toast.title:SetPoint("TOPLEFT", 70, -35)
        toast.title:SetWidth(270)
        toast.title:SetJustifyH("LEFT")
        toast:SetScript("OnUpdate", function(self, elapsed)
            toastStarted = toastStarted + elapsed
            if toastStarted >= 5 then ShowNextJourneyToast()
            elseif toastStarted > 4 then self:SetAlpha(5 - toastStarted) end
        end)
    end
    if not toast:IsShown() then ShowNextJourneyToast() end
end

local function AnnounceJourneyMilestone(key, title, icon)
    local guid = UnitGUID("player")
    if (issecretvalue and issecretvalue(guid)) or not guid then return end
    ForeverCoachingDB = ForeverCoachingDB or {}
    local notices = ForeverCoachingDB.journeyMilestoneNotices or {}
    ForeverCoachingDB.journeyMilestoneNotices = notices
    local character = notices[guid] or {}
    notices[guid] = character
    if character[key] then return end
    character[key] = true
    QueueJourneyToast(title, icon)
end

local journeyDungeonGoals = {
    {key="firstDungeon", title="Review your first dungeon", detail="journey.review.first.body", toast="Reviewed your first dungeon"},
    {key="improvedDungeonAllMetrics", title="Improve on a previous run", detail="journey.review.improve.primary", field="journeyImproved", toast="Improved on a previous run"},
    {key="beatDungeonReference", title="Beat your matching reference", detail="journey.review.reference.body", field="journeyBeatReference", toast="Beat your matching dungeon reference"},
}

function FC:RecordJourneyDungeonReview(model, improvementOnly)
    local awards = JourneyAwards(true)
    if not awards then return end
    for _, goal in ipairs(journeyDungeonGoals) do
        if (not improvementOnly or goal.field == "journeyImproved")
            and not awards[goal.key] and (not goal.field or (model and model[goal.field])) then
            JourneyAward(goal.key, journeyCoreAwards[goal.key])
            AnnounceJourneyMilestone(goal.key, goal.toast, "INV_Misc_Spyglass_03")
        end
    end
end

SLASH_FOREVERCOACHINGTOAST1 = "/fctesttoast"
SlashCmdList.FOREVERCOACHINGTOAST = function()
    QueueJourneyToast("Preview · Reached level 40", "INV_Misc_Book_11")
end

local function ReadProfessions(includeSecondary)
    local learned = {}
    for index, skills in ipairs({FC.ProfessionSkills or {}, includeSecondary and FC.SecondaryProfessionSkills or {}}) do
        for name, skill in pairs(skills) do
            local rank, cap
            if FC.CraftedItems then rank, cap = FC.CraftedItems:GetProfessionRank(skill[1], skill[2]) end
            if rank and rank > 0 then
                local icon = FC.ProfessionIcons and FC.ProfessionIcons[name]
                learned[#learned+1] = {name=name, rank=rank, cap=cap, icon=icon, secondary=index==2}
            end
        end
    end
    table.sort(learned, function(a, b) return a.name < b.name end)
    return learned
end
FC.ReadProfessions=ReadProfessions

local coreScenarios = {single=true, aoe=true, burst=true}
local gatheringProfessions = {Herbalism=true, Mining=true, Skinning=true}

local function PracticeSpellName(name)
    if name == "Judgment" then return "Judgement" end
    if name == "Swipe (Bear)" then return "Swipe" end
    return name
end

local function MatchesPracticeRotation(steps, spells, casts, targetCount)
    local names, spellNames, available = {}, {}, 0
    for _, step in ipairs(steps or {}) do
        local name = PracticeSpellName(step.spell)
        if name then
            local spell = spells[name]
            if spell and spell.ids and #spell.ids > 0 and not names[name] then
                names[name] = true
                available = available + 1
                for _, id in ipairs(spell.ids) do
                    spellNames[id] = name
                end
            end
        end
    end
    if available == 0 then return false end
    local required = math.min(available, math.max(2, math.ceil(available * 0.6)))
    local seen, matched, matchingCasts, sawContext = {}, 0, 0, false
    for _, cast in ipairs(casts) do
        local name, targets = spellNames[cast.spellID], cast.practiceTargets
        if targets and (targetCount == 3 and targets >= 3 or targets == targetCount and targetCount > 0) then
            sawContext = true
        end
        if name then
            matchingCasts = matchingCasts + 1
            if not seen[name] then
                seen[name] = true
                matched = matched + 1
            end
        end
    end
    return (sawContext or targetCount == 0) and matched >= required
        and (targetCount == 0 or matchingCasts >= 2)
end

local function CoreScenarioProgress(context, casts, countCoreRotation)
    if not context or not context.tree or not JourneyAwards(true) then return end
    local catalog = FC.ForeverSpellCatalog and FC.ForeverSpellCatalog.classes[context.class]
    local model = catalog and FC.SpecScenarios and FC.SpecScenarios:ForCurrent(context)
    if not model or not model.available or model.treeIndex ~= context.tree or model.role ~= context.role then return end
    local key = context.class .. ":" .. context.tree .. ":" .. context.role .. ":" .. model.spec
    ForeverCoachingDB.journeyRotationPractice = ForeverCoachingDB.journeyRotationPractice or {}
    local records = ForeverCoachingDB.journeyRotationPractice
    local guid = UnitGUID("player")
    records[guid] = records[guid] or {}
    local progress = records[guid][key] or {}
    records[guid][key] = progress
    local awards = JourneyAwards()
    if countCoreRotation and not awards.learnRotationPractice then
        for _, scenario in ipairs(model.scenarios) do
            if scenario.id == "single" and (progress.single == true or MatchesPracticeRotation(scenario.steps, catalog.spells, casts, 1)) then
                JourneyAward("learnRotationPractice", journeyCoreAwards.learnRotationPractice)
                AnnounceJourneyMilestone("learnRotationPractice", "Completed your core rotation", "Spell_Nature_Lightning")
                break
            end
        end
    end
    local castIDs, castNames = {}, {}
    for _, cast in ipairs(casts or {}) do
        if cast.spellID then castIDs[cast.spellID] = true end
        if cast.spellName then castNames[cast.spellName] = true end
    end
    local lessons = {}
    for _, lesson in ipairs(FC.EncounterCoach and FC.EncounterCoach.lessons or {}) do
        lessons[PracticeSpellName(lesson.canonicalName or lesson.name)] = lesson
    end
    progress.abilities = progress.abilities or {}
    local checklist = {}
    for _, scenario in ipairs(model.scenarios) do
        if coreScenarios[scenario.id] then
            local used, required = 0, 0
            local visited = {}
            for _, step in ipairs(scenario.steps or {}) do
                local name = PracticeSpellName(step.spell)
                if name and name ~= "Auto Attack" and name ~= "Attack" and not visited[name] then
                    visited[name] = true
                    local spell = catalog.spells[name]
                    local lesson = lessons[name]
                    local id = lesson and lesson.spellID or spell and spell.ids[1]
                    local info = C_Spell and C_Spell.GetSpellInfo and C_Spell.GetSpellInfo(id or name)
                    local ids = spell and #spell.ids > 0 and spell.ids or id and {id} or info and info.spellID and {info.spellID} or {}
                    if castNames[lesson and lesson.name or info and info.name or name] then progress.abilities[name] = true end
                    for _, id in ipairs(ids) do
                        if castIDs[id] then progress.abilities[name] = true end
                    end
                    required = required + 1
                    if progress.abilities[name] then used = used + 1 end
                end
            end
            checklist[scenario.id] = progress[scenario.id] == true or (required > 0 and used == required)
        end
    end
    local complete = true
    for id in pairs(coreScenarios) do complete = complete and checklist[id] end
    if complete and not awards.scenarioRotationPractice then
        JourneyAward("scenarioRotationPractice", journeyCoreAwards.scenarioRotationPractice)
        AnnounceJourneyMilestone("scenarioRotationPractice", "Complete core combat scenarios", "Spell_Nature_Lightning")
    end
end

function FC:RecordJourneyRotationPractice(result)
    if result.casts and #result.casts > 0 then
        CoreScenarioProgress(result.build, result.casts, not result.truncated and not result.playerDied)
        if self.RefreshJourneyScenarioProgress then self:RefreshJourneyScenarioProgress() end
    end
end

local function JourneyCapstone(context)
    local layouts = FC.WowheadTalentLayouts and FC.WowheadTalentLayouts.classes
    local trees = context and layouts and layouts[context.class]
    local tree = trees and context.tree and trees[context.tree]
    local signature
    local feral = context and (context.role == "tank" and "Primal Bite" or "Shifting Power")
    for _, talent in ipairs(tree or {}) do
        if talent.row == 6 and (not signature or talent.name == feral) then signature = talent end
    end
    if not signature then return end
    local snapshot = FC.TalentSnapshot and FC.TalentSnapshot:GetActiveTalentSnapshot()
    for _, talent in pairs(snapshot or {}) do
        if talent.name == signature.name and talent.rank > 0 then return signature, "Reached" end
    end
    return signature, snapshot and "Upcoming" or "Goal"
end

local observedProfessions, observedCapstones = {}, {}
local milestonesInitialized = false
local function ScanJourneyMilestones(initial, scanTalents)
    if scanTalents then
        local coach = FC.EncounterCoach
        local signature, status = JourneyCapstone(coach and coach.GetCombatContext and coach:GetCombatContext())
        if signature and status == "Reached" then
            local name = signature.name
            if not initial and not observedCapstones[name] then
                JourneyAward("capstone", "Epic")
                AnnounceJourneyMilestone("talent:" .. name, "Unlocked " .. name, "Ability_Marksmanship")
            end
            observedCapstones[name] = true
        end
        return
    end
    for _, profession in ipairs(ReadProfessions()) do
        local name, rank = profession.name, profession.rank
        local previous = observedProfessions[name] or 0
        observedProfessions[name] = rank
        if not initial then
            for _, target in ipairs(professionCheckpoints) do
                if previous < target and rank >= target then
                    local award = "profession:" .. target
                    local awards = JourneyAwards()
                    if not (awards and awards[award]) then
                        JourneyAward(award, professionRarities[target])
                        AnnounceJourneyMilestone(award, name .. " reached skill " .. target, profession.icon or "Trade_Engineering")
                    end
                end
            end
        end
    end
end

local journeyEvents = CreateFrame("Frame", "ForeverCoachingJourneyMilestoneEvents")
for _, event in ipairs({"PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "PLAYER_LEVEL_UP", "SKILL_LINES_CHANGED", "PLAYER_TALENT_UPDATE", "TRAIT_CONFIG_UPDATED", "SPELLS_CHANGED"}) do
    pcall(journeyEvents.RegisterEvent, journeyEvents, event)
end
journeyEvents:SetScript("OnEvent", function(_, event, newLevel)
    if event == "PLAYER_LOGIN" then
        if FC.MyLogs and FC.MyLogs.CheckJourneyRunHistory then FC.MyLogs:CheckJourneyRunHistory() end
        return
    end
    if event == "PLAYER_LEVEL_UP" then
        for _, milestone in ipairs(journeyMilestones) do
            if milestone[1] == tonumber(newLevel) then
                JourneyAward("level:" .. milestone[1], LevelRarity(milestone[1]))
                local title = "Reached level " .. milestone[1]
                if milestone[2] then title = title .. " · " .. milestone[2] end
                AnnounceJourneyMilestone("level:" .. milestone[1], title, "INV_Misc_Book_11")
                break
            end
        end
        return
    end
    local initial = event == "PLAYER_ENTERING_WORLD"
    local function scan()
        local baseline = not milestonesInitialized
        if initial or event == "SKILL_LINES_CHANGED" then ScanJourneyMilestones(baseline, false) end
        if event ~= "SKILL_LINES_CHANGED" and event ~= "SPELLS_CHANGED" then ScanJourneyMilestones(baseline, true) end
        if initial then milestonesInitialized = true end
        if event ~= "SKILL_LINES_CHANGED" then
            local coach = FC.EncounterCoach
            if coach and coach.GetCombatContext then CoreScenarioProgress(coach:GetCombatContext()) end
        end
    end
    if C_Timer and C_Timer.After then C_Timer.After(0, scan) else scan() end
end)

local function SimGearStatus()
    local loaded = C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
    local info = C_AddOns and C_AddOns.GetAddOnInfo or GetAddOnInfo
    if loaded and loaded("SimGearForever") then return "Ready" end
    if info and info("SimGearForever") then return "Enable addon" end
    return "Install addon"
end

local function GearMilestones(create)
    local guid = UnitGUID("player")
    if (issecretvalue and issecretvalue(guid)) or not guid or not ForeverCoachingDB then return end
    local records = ForeverCoachingDB.journeyGearReviews
    if not records and create then
        records = {}
        ForeverCoachingDB.journeyGearReviews = records
    end
    if records and create and not records[guid] then records[guid] = {} end
    return records and records[guid]
end

function FC:CheckJourneyRecipeMilestone()
    if (JourneyAwards() or {}).professionRecipe or not self.ProfessionProgress then return end
    local coach = self.EncounterCoach
    local context = coach and coach.GetCombatContext and coach:GetCombatContext()
    for _, profession in ipairs(ReadProfessions(true)) do
        for _, entry in ipairs(self.ProfessionProgress:RareRecipes(profession.name, context)) do
            if entry.known and entry.qualifies then
                JourneyAward("professionRecipe", journeyCoreAwards.professionRecipe)
                AnnounceJourneyMilestone("professionRecipe", "Learned a rare recipe for your spec", profession.icon or "INV_Scroll_06")
                return
            end
        end
    end
end

local recipeEvents = CreateFrame("Frame", "ForeverCoachingJourneyRecipeEvents")
for _, event in ipairs({"PLAYER_ENTERING_WORLD", "SKILL_LINES_CHANGED", "SPELLS_CHANGED", "PLAYER_TALENT_UPDATE", "PLAYER_SPECIALIZATION_CHANGED"}) do
    pcall(recipeEvents.RegisterEvent, recipeEvents, event)
end
recipeEvents:SetScript("OnEvent", function() FC:CheckJourneyRecipeMilestone() end)

local journeyCompanion
local function OpenSimGear(mode, item)
    local command = SlashCmdList and SlashCmdList.SIMGEARFOREVER
    if SimGearStatus() ~= "Ready" or type(command) ~= "function" then return false end
    if item then
        command("search " .. item)
    elseif mode == "enchants" then
        command("weights")
        local panel = _G.SimGearForeverPanel
        local weights = panel and panel.weightsView
        local enchants = weights and weights.pageTabs and weights.pageTabs.enchants
        if enchants and enchants.Click then enchants:Click() end
    elseif mode == "best" then
        command("best")
    else
        local panel = _G.SimGearForeverPanel
        if not panel or not panel:IsShown() then command("panel") end
        panel = _G.SimGearForeverPanel
        local tab = panel and panel.viewTabs and panel.viewTabs[mode == "dungeons" and "dungeons" or "gear"]
        if tab then tab:Click() end
    end
    local panel = _G.SimGearForeverPanel
    if panel and panel:IsShown() then return panel end
end

local function OpenJourneyCompanion(open, unavailable)
    frame:Hide()
    if frame:IsShown() then return end
    local ok, window = pcall(open)
    if ok and window then journeyCompanion = window; return true end
    frame:Show()
    print(FC.Localization and FC.Localization:Text(unavailable) or unavailable)
end

function FC:OpenProfessionTraining(recipe)
    OpenJourneyCompanion(function()
        local command = SlashCmdList and SlashCmdList.WHATSTRAINING
        if type(command) ~= "function" then return end
        local window = _G.WhatsTrainingFloatingFrame
        if not window or not window:IsShown() then command("") end
        window = _G.WhatsTrainingFloatingFrame
        if not window or not window:IsShown() then return end
        if window.SetProfessionView then
            window:SetProfessionView(true)
            local list = window.professionsPage and window.professionsPage.recipeList
            if list and list.searchBox then list.searchBox:SetText(recipe or "") end
        end
        return window
    end, "Could not open What's Training? Check that it is installed and enabled.")
end

-- Spell names and effects follow the Wowhead Forever spell catalog.
-- Options are authored here and the correct answer is stored first.
local function QuizIdentity(context)
    local _, playerClass = UnitClass("player")
    local class = context and context.class or playerClass
    local tree = context and context.tree or 0
    local role = context and context.role or ""
    return class, tree, role, class and (class .. ":" .. tree .. ":" .. role)
end

local function QuizRecords(create)
    local guid = UnitGUID("player")
    if (issecretvalue and issecretvalue(guid)) or not guid or not ForeverCoachingDB then return end
    if create then
        ForeverCoachingDB.journeyQuizzes = ForeverCoachingDB.journeyQuizzes or {}
        local records = ForeverCoachingDB.journeyQuizzes
        records[guid] = records[guid] or {}
    end
    return ForeverCoachingDB.journeyQuizzes and ForeverCoachingDB.journeyQuizzes[guid]
end

local quizVersions = {}
local function NextQuizVersion(key)
    local rotation = quizVersions[key]
    if not rotation then
        quizVersions[key] = {last=1, remaining={2, 3, 4, 5, 6, 7}}
        return 1
    end
    if #rotation.remaining == 0 then
        for version = 1, 7 do
            if version ~= rotation.last then rotation.remaining[#rotation.remaining+1] = version end
        end
        local first = table.remove(rotation.remaining, math.random(#rotation.remaining))
        rotation.remaining[#rotation.remaining+1] = rotation.last
        rotation.last = first
    else
        rotation.last = table.remove(rotation.remaining, math.random(#rotation.remaining))
    end
    return rotation.last
end

local previousQuiz = {}
local function BuildCombatQuiz(context, identity, version)
    local model = context and FC.SpecScenarios and FC.SpecScenarios:ForCurrent(context)
    local questions, seen, byScenario = {}, {}, {}
    local choices = {
        aoe={"Keep your single-target priority on the marked enemy.", "Spread your sustained effects before committing to area damage.", "Wait for another enemy to join the group."},
        movement={"Finish the current cast before repositioning.", "Reposition and wait until the entire mechanic ends to act.", "Save movement tools and take the shortest path back into range."},
        interrupt={"Finish your next rotation action before trying to interrupt.", "Reserve your interrupt for the next cast in the sequence.", "Use a defensive and plan to take the cast instead."},
        resources={"Continue your normal priority until your resource is empty.", "Spend the resource on burst while the target remains available.", "Pause your assigned action until your resource recovers naturally."},
        heal={"Use a slower efficient heal and trust it to land in time.", "Use group healing to cover possible follow-up damage.", "Hold the emergency response for the next damage window."},
        burst={"Use filler until the next window so more cooldowns can line up.", "Use the cooldown now but hold the rest of the sequence for a later window.", "Save the cooldown for the last part of the encounter."},
    }
    local default = {"Continue your usual filler priority.", "Save the action for the next similar opportunity.", "Spend the next action preparing for the follow-up mechanic."}
    for _, scenario in ipairs(model and model.scenarios or {}) do
        local pool = {}
        byScenario[#byScenario+1] = pool
        local alternatives = choices[scenario.id] or default
        for _, step in ipairs(scenario.steps or {}) do
            local key = step.spell and (step.spell .. ":" .. step.action:lower():gsub("[^%w]", ""))
            if step.spell and not seen[key] and not step.when:lower():find(step.spell:lower(), 1, true) then
                seen[key] = true
                pool[#pool+1] = {
                    step.when,
                    step.action, alternatives[1], alternatives[2], alternatives[3], step.why,
                    scenarioTitle=scenario.title, actionKey=step.actionKey, whenKey=step.whenKey, whyKey=step.whyKey,
                    topic=scenario.id, ability=step.spell, signature=key,
                }
            end
        end
    end
    local more, round = true, 1
    while more do
        more = false
        for _, pool in ipairs(byScenario) do
            if pool[round] then
                questions[#questions+1] = pool[round]
                more = true
            end
        end
        round = round + 1
    end
    if #questions > 1 then
        for _ = 1, (version - 1) % #questions do questions[#questions+1] = table.remove(questions, 1) end
    end
    local selected, recent, abilityCount = {}, previousQuiz[identity] or {}, {}
    local used = {}
    for pass = 1, 2 do
        for _, question in ipairs(questions) do
            if #selected < 20 and (recent[question.signature] == true) == (pass == 2)
                and (abilityCount[question.ability] or 0) < 2 then
                abilityCount[question.ability] = (abilityCount[question.ability] or 0) + 1
                used[question.signature] = true
                selected[#selected+1] = question
                question.options = {2, 3, 4, 5}
                for i = 4, 2, -1 do
                    local j = math.random(i)
                    question.options[i], question.options[j] = question.options[j], question.options[i]
                end
            end
        end
    end
    if #selected > 1 and selected[1].signature == recent.first then
        selected[#selected+1] = table.remove(selected, 1)
    end
    used.first = selected[1] and selected[1].signature
    previousQuiz[identity] = used
    return selected
end

local function OpenJourneyQuiz(context)
    local class, tree, role, key = QuizIdentity(context)
    if not class then return end
    local questions = BuildCombatQuiz(context, key, NextQuizVersion(key))
    local quiz = _G.ForeverCoachingJourneyQuiz
    if not quiz then
        quiz = CreateFrame("Frame", "ForeverCoachingJourneyQuiz", UIParent, "BackdropTemplate")
        quiz:SetPoint("CENTER")
        quiz:SetSize(570, 465)
        quiz:SetFrameStrata("DIALOG")
        quiz:SetClampedToScreen(true)
        quiz:SetMovable(true)
        quiz:EnableMouse(true)
        MakeBackdrop(quiz, {.10,.07,.045,.98}, {.62,.46,.25})
        local header = CreateFrame("Frame", nil, quiz)
        header:SetPoint("TOPLEFT")
        header:SetPoint("TOPRIGHT", -34, 0)
        header:SetHeight(40)
        header:EnableMouse(true)
        header:RegisterForDrag("LeftButton")
        local dragging
        local function StopDragging()
            if not dragging then return end
            dragging = nil
            quiz:StopMovingOrSizing()
        end
        header:SetScript("OnDragStart", function()
            quiz:StartMoving()
            dragging = true
        end)
        header:SetScript("OnDragStop", StopDragging)
        quiz:HookScript("OnHide", StopDragging)
        local close = CreateFrame("Button", nil, quiz, "UIPanelCloseButton")
        close:SetPoint("TOPRIGHT", -4, -4)
        close:SetScript("OnClick", function() quiz:Hide() end)
        table.insert(UISpecialFrames, "ForeverCoachingJourneyQuiz")
        quiz.heading = AddText(quiz, "quiz.knowledge.title", 19, GOLD)
        quiz.heading:SetPoint("TOPLEFT", 18, -16)
        quiz.progress = AddText(quiz, "", 12, TEXT)
        quiz.progress:SetPoint("TOPLEFT", 18, -43)
        quiz.bar = CreateFrame("StatusBar", nil, quiz)
        quiz.bar:SetPoint("TOPLEFT", 18, -64)
        quiz.bar:SetSize(534, 5)
        quiz.bar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
        quiz.bar:SetStatusBarColor(.82, .58, .24)
        quiz.prompt = AddText(quiz, "", 14, TEXT)
        quiz.prompt:SetPoint("TOPLEFT", 18, -82)
        quiz.prompt:SetWidth(534)
        quiz.prompt:SetJustifyH("LEFT")
        quiz.prompt:SetWordWrap(true)
        quiz.options = {}
        for i = 1, 4 do
            local option = NewButton(quiz, "", 534)
            option:SetSize(534, 38)
            local label = option:GetFontString()
            -- Blank buttons can defer creating their caption until the first SetText.
            if not label then
                label = option:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                label:SetPoint("CENTER")
                option:SetFontString(label)
            end
            label:SetWidth(508)
            label:SetWordWrap(true)
            option.answerLabel = label
            quiz.options[i] = option
        end
        quiz.feedback = AddText(quiz, "", 12, TEXT)
        quiz.feedback:SetWidth(534)
        quiz.feedback:SetJustifyH("LEFT")
        quiz.feedback:SetWordWrap(true)
        quiz.advance = NewButton(quiz, "Next question", 115)
        quiz.advance:SetPoint("BOTTOMRIGHT", -18, 14)
        function quiz:LayoutText()
            local offset = math.max(150, 100 + self.prompt:GetStringHeight())
            for _, button in ipairs(self.options) do
                if button:IsShown() then
                    local height = math.max(38, button.answerLabel:GetStringHeight() + 14)
                    button:ClearAllPoints()
                    button:SetPoint("TOPLEFT", self, "TOPLEFT", 18, -offset)
                    button:SetHeight(height)
                    offset = offset + height + 5
                end
            end
            self.feedback:ClearAllPoints()
            self.feedback:SetPoint("TOPLEFT", self, "TOPLEFT", 18, -(offset + 7))
            Theme:FitButton(self.advance, 115)
            local height = math.max(465, offset + self.feedback:GetStringHeight() + 62)
            self:SetHeight(height)
            self:SetScale(math.min(1, (UIParent:GetHeight() - 24) / height))
        end
        FC.languageListeners = FC.languageListeners or {}
        table.insert(FC.languageListeners, function()
            if quiz:IsShown() and quiz.RefreshQuestionLanguage then quiz:RefreshQuestionLanguage() end
        end)
    end
    local index, score, answered = 1, 0, false
    local answeredOption
    local function localized(message)
        local sources=FC.LearnSourceMessages
        return FC.Localization and FC.Localization:Text(sources and sources[message] or message) or message
    end
    local function answerText(question, option)
        if option == 2 and question.actionKey and FC.Localization then
            return FC.Localization:Message(question.actionKey, {spell=question.ability})
        end
        return localized(question[option])
    end
    local function showFeedback(question, option)
        local locale=FC.Localization
        local feedback
        if option == 2 then
            feedback=locale and locale:Text("quiz.correct") or "Correct."
        else
            local answer=answerText(question,2)
            feedback=locale and locale:Message("quiz.answer",{answer=answer}) or "Answer: "..answer
        end
        quiz.feedback:SetText(feedback.." "..localized(question.whyKey or question[6]))
    end
    function quiz:RefreshQuestionLanguage()
        local question=questions[index]
        if question then
            local ask=FC.Localization and FC.Localization:Text("quiz.what_to_do") or "What should you do?"
            self.prompt:SetText(table.concat({localized(question.scenarioTitle),localized(question.whenKey or question[1]),ask},"\n"))
            for i, button in ipairs(self.options) do
                button:SetText(("%s. %s"):format(string.char(64+i),answerText(question,question.options[i])))
            end
            if answeredOption then showFeedback(question,answeredOption) end
        end
        self:LayoutText()
    end
    local function Draw()
        answered,answeredOption = false,nil
        local question = questions[index]
        quiz.bar:SetMinMaxValues(0, math.max(1, #questions))
        quiz.bar:SetValue(math.min(index - 1, #questions))
        quiz.progress:SetText(("%s  /  %s  /  %d of %d  /  Score %d"):format(tree > 0 and context.spec or class, role, math.min(index,#questions), #questions, score))
        if not question and #questions>0 and FC.Localization and quiz.prompt.SetMessage then
            quiz.prompt:SetMessage("You got {score} out of {total} correct.",{score=score,total=#questions})
        else
            quiz.prompt:SetText(question and "" or (#questions == 0 and "quiz.questions.empty" or ("You got %d out of %d correct."):format(score,#questions)))
        end
        quiz.feedback:SetText((question or #questions == 0) and "" or (score == #questions and "Milestone complete." or "Try again to complete the milestone."))
        quiz.advance:SetText(question and "Next question" or score == #questions and "Done" or "Retry")
        quiz.advance:SetShown(not question)
        for i, button in ipairs(quiz.options) do
            button:SetShown(question ~= nil)
            button:SetAlpha(1)
            if question then
                local option = question.options[i]
                button:SetScript("OnClick", function()
                    if answered then return end
                    answered = true
                    answeredOption = option
                    if option == 2 then score = score + 1 end
                    if option ~= 2 and question.topic then
                        local records = QuizRecords(true)
                        if records then
                            records.practice = records.practice or {}
                            records.practice[key] = records.practice[key] or {}
                            local topics = records.practice[key]
                            topics[question.topic] = (topics[question.topic] or 0) + 1
                        end
                    end
                    quiz.progress:SetText(("%s  /  %s  /  %d of %d  /  Score %d"):format(context.spec or class, role, index, #questions, score))
                    quiz.bar:SetValue(index)
                    showFeedback(question,option)
                    quiz:LayoutText()
                    for position, choice in ipairs(quiz.options) do
                        choice:SetAlpha(question.options[position] == 2 and 1 or .6)
                    end
                    quiz.advance:Show()
                end)
            end
        end
        quiz:RefreshQuestionLanguage()
    end
    quiz.advance:SetScript("OnClick", function()
        if index <= #questions then
            if not answered then return end
            index = index + 1
            if index > #questions and score == #questions and questions[1].topic then
                local records = QuizRecords(true)
                if records and not records[key] then
                    records[key] = true
                    JourneyAward("spellQuiz", "Rare")
                    AnnounceJourneyMilestone("quiz:" .. key, "Passed the spell knowledge quiz", "Spell_Nature_Lightning")
                end
            end
            Draw()
        elseif score == #questions then quiz:Hide()
        else
            OpenJourneyQuiz(FC.EncounterCoach and FC.EncounterCoach:GetCombatContext())
        end
    end)
    for _, event in ipairs({"PLAYER_TALENT_UPDATE", "PLAYER_SPECIALIZATION_CHANGED", "SPELLS_CHANGED", "PLAYER_LEVEL_UP"}) do
        pcall(quiz.RegisterEvent, quiz, event)
    end
    quiz:SetScript("OnEvent", function(self)
        if self:IsShown() and FC.EncounterCoach then OpenJourneyQuiz(FC.EncounterCoach:GetCombatContext()) end
    end)
    frame:Hide()
    Draw()
    quiz:Show()
end

local function OpenJourneyGoal(category, goal)
    local destination = goal.destination or {tab = journeyTabs[category], review = category == "Dungeon reviews"}
    local journal = destination.onyxia and _G.ForeverDungeonJournal_NS
    if journal and type(journal.OpenOnyxiaChain) == "function" then
        local opened = OpenJourneyCompanion(function()
            local window = _G.ForeverDungeonJournalFrame
            if not window then return end
            local wasShown = window:IsShown()
            window:Show()
            local ok = pcall(journal.OpenOnyxiaChain)
            if ok and journal.GetSelectedDungeon and journal.GetSelectedDungeon() == journal.ONYXIA_PAGE then return window end
            if not wasShown then window:Hide() end
        end, "roadmap.source.onyxia")
        if opened then return end
    end
    if destination.tab == "DungeonJournal" then
        return OpenJourneyCompanion(function() return FC.CharacterAdvisor:OpenDungeon(destination) end,
            "Could not open this dungeon in ForeverDungeonJournal.")
    end
    if destination.tab == "MyLogs" and destination.dungeon and FC.MyLogs then
        local _, notice = FC.MyLogs:OpenLatestSavedReview(destination.dungeon)
        FC:OpenMyLogs(nil, notice)
        return
    end
    if destination.simGear then
        return OpenJourneyCompanion(function() return OpenSimGear(destination.simGear, destination.item) end,
            "Could not open SimGearForever. Check that it is installed and enabled.")
    end
    local browser, coach = FC.GuideBrowser, FC.EncounterCoach
    local context = coach and coach.GetCombatContext and coach:GetCombatContext()
    if destination.quiz then OpenJourneyQuiz(context); return end
    if context and context.class and browser and FC.BuildPlanner then
        local activity = (UnitLevel("player") or 60) < 60 and "leveling" or "raids"
        local buildID, fallback
        for _, choice in ipairs(FC.BuildPlanner:GetVisibleSpecBuilds(context.class, activity, 60)) do
            if choice.build and choice.specIndex == context.tree then
                fallback = fallback or choice.build.id
                if choice.build.id == context.id or (choice.build.role == context.role and not buildID) then
                    buildID = choice.build.id
                    if buildID == context.id then break end
                end
            end
        end
        browser.class, browser.buildID, browser.activity = context.class, buildID or fallback or context.id, activity
    end
    ShowTab(destination.tab, destination)
    if destination.dungeon and FC.WarcraftLogs then
        FC.WarcraftLogs:SetPublicEncounter("dungeon:" .. destination.dungeon)
    end
end
local journeyCategories = {
    {"Leveling", "INV_Misc_Book_11"},
    {"Talents", "Ability_Marksmanship"},
    {"Spell practice", "Spell_Nature_Lightning"},
    {"Professions", "Trade_BlackSmithing"},
    {"Gear", "INV_Chest_Chain_05"},
    {"Dungeon reviews", "INV_Misc_Spyglass_03", "Dungeon & Raid Reviews"},
}
if FC.CharacterAdvisor then
    table.insert(journeyCategories, 1, {"Next steps", "INV_Misc_Map_01"})
end

local journeyGoals = {
    Talents = {
        {"Unlock your first talent point", "Open Talent Builds and choose a route for your spec.", 10, rarity=journeyCoreAwards.firstTalent},
    },
    ["Spell practice"] = {
        {"Complete your core rotation", "Use most of your learned single-target abilities in one fight, in any order."},
        {"Complete core combat scenarios", "journey.scenarios.practice"},
        {"Test Your Combat Knowledge", "Make combat decisions with your current class and learned abilities.", destination={quiz=true}},
    },
}

local function JourneyPointTotals(level, learned)
    local awards = JourneyAwards(true) or {}
    local catalog = {}
    for key, rarity in pairs(journeyCoreAwards) do catalog[key] = rarity end
    for _, milestone in ipairs(journeyMilestones) do
        local key, rarity = "level:" .. milestone[1], LevelRarity(milestone[1])
        catalog[key] = rarity
        if level >= milestone[1] then awards[key] = rarity end
    end
    if level >= 10 then awards.firstTalent = journeyCoreAwards.firstTalent end
    local highestSkill = 0
    for _, profession in ipairs(learned) do highestSkill = math.max(highestSkill, profession.rank) end
    local highestEarned = highestSkill
    for key in pairs(awards) do
        local target = tonumber(key:match("^profession:[^:]+:(%d+)$"))
        if target and professionRarities[target] then highestEarned = math.max(highestEarned, target) end
    end
    for _, target in ipairs(professionCheckpoints) do
        local key, rarity = "profession:" .. target, professionRarities[target]
        catalog[key] = rarity
        if highestEarned >= target then awards[key] = rarity end
    end
    local coach = FC.EncounterCoach
    local _, talentStatus = JourneyCapstone(coach and coach.GetCombatContext and coach:GetCombatContext())
    if talentStatus == "Reached" then awards.capstone = journeyCoreAwards.capstone end
    for _, passed in pairs(QuizRecords() or {}) do
        if passed then awards.spellQuiz = journeyCoreAwards.spellQuiz; break end
    end
    local gear = GearMilestones() or {}
    if gear.bisStatsLevel then awards["gear:stats"] = journeyCoreAwards["gear:stats"] end
    if gear.bisGearAt60 then awards["gear:equipped"] = journeyCoreAwards["gear:equipped"] end
    if gear.almostAt60 or awards["gear:equipped"] then awards["gear:almost"] = journeyCoreAwards["gear:almost"] end
    local earned, total = 0, 0
    for key, rarity in pairs(catalog) do
        local points = JourneyReward(key, rarity)
        total = total + points
        if awards[key] or gear.manual and gear.manual[key] then earned = earned + points end
    end
    return earned, total
end

local journeyWidth, journeyHeight = 960, 684
local function BuildJourneyPage(parent)
    local theme = Theme:ForFrame(parent)
    local accent = theme:Palette({1,.72,.20}, GOLD)
    local width = journeyWidth - 100
    local trackWidth = width
    local metal = theme:Palette({.72,.38,.18}, {.48,.67,.91})
    local panel = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    panel:SetPoint("TOPLEFT", 28, -36)
    panel:SetSize(width + 44, 148)
    parent.journeyProgressPanel = panel
    MakeBackdrop(panel, {.12,.065,.037,.97}, metal, theme)
    Theme:CopperSurface(panel,.75,136)

    local trackTitle = AddText(panel, "Journey Points", 23, TEXT)
    trackTitle:SetPoint("TOPLEFT", 22, -17)
    local pointsText = AddText(panel, "", 21, accent)
    pointsText:SetPoint("TOPRIGHT", -22, -18)
    local track = CreateFrame("Frame", nil, panel, "BackdropTemplate")
    track:SetPoint("TOPLEFT", 22, -55)
    track:SetSize(trackWidth, 18)
    track:SetBackdrop({edgeFile="Interface\\Buttons\\WHITE8X8", edgeSize=1})
    track:SetBackdropBorderColor(unpack(theme:Palette({.72,.47,.23,1}, {.55,.7,.95,1})))
    local background = track:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints()
    background:SetColorTexture(unpack(theme:Palette({.13,.075,.05,1}, {.07,.12,.19,1})))
    local activeTrack = track:CreateTexture(nil, "BORDER")
    activeTrack:SetPoint("TOPLEFT")
    activeTrack:SetHeight(18)
    activeTrack:SetColorTexture(unpack(theme:Palette({.24,.13,.08,1}, {.11,.20,.34,1})))
    local fill = track:CreateTexture(nil, "ARTWORK")
    fill:SetPoint("TOPLEFT")
    fill:SetHeight(18)
    local fillColor = theme:Palette({.83,.43,.20,1}, {.19,.46,.91,1})
    local shine = theme:Palette({1,.72,.44,.68}, {.66,.88,1,.68})
    fill:SetColorTexture(unpack(fillColor))
    if fill.SetGradient and CreateColor then
        local low = theme:Palette({.48,.20,.09,1}, {.08,.23,.57,1})
        local high = theme:Palette({1,.65,.36,1}, {.36,.69,1,1})
        fill:SetGradient("VERTICAL", CreateColor(unpack(low)), CreateColor(unpack(high)))
    end
    local highlight = track:CreateTexture(nil, "ARTWORK", nil, 1)
    highlight:SetPoint("TOPLEFT", fill, "TOPLEFT", 0, -2)
    highlight:SetPoint("TOPRIGHT", fill, "TOPRIGHT", 0, -2)
    highlight:SetHeight(2)
    highlight:SetColorTexture(unpack(shine))

    local function NewJourneyDivider()
        local divider = track:CreateTexture(nil, "OVERLAY", nil, -1)
        divider:SetSize(2, 16)
        return divider
    end

    local function NewJourneyCheckpoint(size, target, title)
        local badge = {target=target, divider=NewJourneyDivider(), label=AddText(panel, "", target and 11 or 12, TEXT),
            title=AddText(panel, title, target and 10 or 11, TEXT)}
        for i, offset in ipairs({8, 4, 0, -3, -6}) do
            local layer = track:CreateTexture(nil, "OVERLAY", nil, i-2)
            layer:SetSize(size + offset, size + offset)
            if layer.SetRotation then layer:SetRotation(math.pi / 4) end
            badge[i] = layer
        end
        return badge
    end
    local function PaintJourneyCheckpoint(badge, x, reached, visible, labelAbove)
        local rim = reached and shine or {.48,.48,.48,1}
        local face = reached and fillColor or {.25,.25,.25,1}
        local center = reached and {.98,.93,.79,1} or {.62,.62,.62,1}
        local colors = {{rim[1],rim[2],rim[3],.19}, {rim[1],rim[2],rim[3],.38},
            {rim[1],rim[2],rim[3],1}, {face[1],face[2],face[3],1}, center}
        for i, layer in ipairs(badge) do
            layer:ClearAllPoints()
            layer:SetPoint("CENTER", track, "LEFT", x, 0)
            layer:SetColorTexture(unpack(colors[i]))
            layer:SetShown(visible and (i > 2 or reached))
        end
        badge.divider:ClearAllPoints()
        badge.divider:SetPoint("CENTER", track, "LEFT", x, 0)
        badge.divider:SetColorTexture(rim[1], rim[2], rim[3], .52)
        badge.divider:SetShown(visible)
        badge.label:ClearAllPoints()
        if labelAbove then badge.label:SetPoint("BOTTOM", track, "TOPLEFT", x, 5)
        else badge.label:SetPoint("TOP", track, "BOTTOMLEFT", x, -7) end
        badge.label:SetTextColor(center[1], center[2], center[3])
        badge.label:SetShown(visible)
        badge.title:ClearAllPoints()
        if labelAbove then badge.title:SetPoint("BOTTOM", badge.label, "TOP", 0, 2)
        else badge.title:SetPoint("TOP", badge.label, "BOTTOM", 0, -2) end
        badge.title:SetTextColor(center[1], center[2], center[3])
        badge.title:SetShown(visible)
    end

    local markers = {}
    for i, checkpoint in ipairs({{100,"Intermediate"}, {250,"Veteran"}, {500,"Champion"}, {1000,"Conqueror"}, {2000,"Ascendant"}}) do
        local target, title = unpack(checkpoint)
        markers[i] = NewJourneyCheckpoint(12, target, title)
        markers[i].label:SetText(tostring(target))
    end
    local finish = NewJourneyCheckpoint(15)
    local nextText = AddText(panel, "", 13, TEXT)
    nextText:SetPoint("BOTTOMLEFT", 22, 11)

    local destination=parent.journeyDestination
    local category, level = destination and destination.journeyCategory or (FC.CharacterAdvisor and "Next steps" or "Leveling"), 1
    local sidebar = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    sidebar:SetPoint("TOPLEFT", panel, "BOTTOMLEFT", 0, -10)
    sidebar:SetSize(188, 346)
    MakeBackdrop(sidebar, {.14,.075,.039,.93}, metal, theme)
    Theme:CopperSurface(sidebar,.42)
    local rarityKey = AddText(sidebar, "Milestone rarities", 13, TEXT)
    rarityKey:SetPoint("TOPLEFT", 13, FC.CharacterAdvisor and -257 or -234)
    for i, name in ipairs(journeyRarityOrder) do
        local tier = journeyRarities[name]
        local y = FC.CharacterAdvisor and (-276 - (i - 1) * 13) or (-255 - (i - 1) * 16)
        local rarity = AddText(sidebar, name, 12, {tier[2], tier[3], tier[4]})
        rarity:SetPoint("TOPLEFT", 13, y)
        local points = AddText(sidebar, tier[1] .. " pts", 11, TEXT)
        points:SetPoint("TOPRIGHT", -13, y)
    end
    local list = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    list:SetPoint("TOPLEFT", sidebar, "TOPRIGHT", 10, 0)
    list:SetSize(width - 154, 346)
    MakeBackdrop(list, {.10,.055,.035,.94}, metal, theme)
    local listTitle = AddText(list, "", 16, accent)
    listTitle:SetPoint("TOPLEFT", 12, -9)
    local advisor = FC.CharacterAdvisor
    local professionHeader = CreateFrame("Frame", nil, list)
    professionHeader:SetPoint("TOPLEFT", 12, -34)
    professionHeader:SetPoint("TOPRIGHT", -12, -34)
    professionHeader:SetHeight(30)
    local professionRank = AddText(professionHeader, "", 13, accent)
    professionRank:SetPoint("RIGHT", -4, 0)
    local professionTabs, selectedProfession = {}, nil
    local advisorTab, advisorTabs = "journey.advisor.general", {}
    local advisorNotice = AddText(list, "", 11, TEXT)
    advisorNotice:SetPoint("TOPLEFT", 12, -65)
    advisorNotice:SetPoint("RIGHT", list, "RIGHT", -20, 0)
    advisorNotice:SetJustifyH("LEFT")
    local drawAdvisorPage, RequestRoadmapRaidInfo
    local focusPicker, focusOptions, focusLabel
    if advisor and FC.ProgressionSystems then
        focusOptions = {}
        for _, name in ipairs(FC.ProgressionSystems.focusNames) do
            focusOptions[#focusOptions+1] = {value=name,label="roadmap.focus."..name}
        end
        focusLabel = AddText(list,"roadmap.focus.label",11,TEXT)
        focusPicker = FC:GuidePicker(list,0,0,148,function(value)
            advisor:SetProgressionFocus(value)
            drawAdvisorPage(true)
        end)
        focusPicker:ClearAllPoints()
        focusPicker:SetPoint("TOPRIGHT",list,"TOPRIGHT",-12,-34)
        focusLabel:SetPoint("RIGHT",focusPicker,"LEFT",-8,0)
    end
    local restoreAll, hiddenEmpty
    if advisor then
        restoreAll = NewButton(list, "journey.hidden.restore_all", 126)
        FC.Localization:Bind(restoreAll)
        restoreAll:SetText("journey.hidden.restore_all")
        restoreAll:SetPoint("TOPRIGHT", -12, -5)
        restoreAll:SetScript("OnClick", function()
            advisor:RestoreRecommendation()
            drawAdvisorPage(true)
        end)
        hiddenEmpty = AddText(list, "journey.hidden.empty", 13, TEXT)
        hiddenEmpty:SetPoint("TOPLEFT", 12, -78)
    end
    if advisor then
        for i, tab in ipairs({"journey.advisor.general", "Professions", "journey.hidden.title"}) do
            local button = Theme:Tab(list, tab)
            FC.Localization:Bind(button)
            button:SetText(tab)
            button:SetPoint("TOPLEFT", 10 + (i - 1) * 138, -34)
            button:SetSize(134, 26)
            button:SetScript("OnClick", function() advisorTab = tab; drawAdvisorPage(true) end)
            advisorTabs[tab] = button
        end
    end

    local scroll = CreateFrame("ScrollFrame", nil, list)
    scroll:SetPoint("TOPLEFT", 10, -33)
    scroll:SetPoint("BOTTOMRIGHT", -24, 8)
    if scroll.SetClipsChildren then scroll:SetClipsChildren(true) end
    local contents = CreateFrame("Frame", nil, scroll)
    contents:SetSize(width - 188, 1)
    scroll:SetScrollChild(contents)
    theme:ScrollBar(list, scroll)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(_, delta)
        scroll:SetVerticalScroll(math.max(0, math.min(scroll:GetVerticalScrollRange(), scroll:GetVerticalScroll() - delta * 51)))
    end)

    local rows, filters, categoryIcons = {}, {}, {}
    local function NewRow()
        local card = CreateFrame("Button", nil, contents, "BackdropTemplate")
        card:SetSize(width - 188, 53)
        MakeBackdrop(card, {.19,.12,.07,.95}, EDGE, theme)
        Theme:CopperSurface(card,.66,52)
        local icon = card:CreateTexture(nil, "ARTWORK")
        icon:SetPoint("LEFT", 9, 0)
        icon:SetSize(26, 26)
        local title = AddText(card, "", 13, TEXT)
        title:SetPoint("TOPLEFT", 43, -7)
        local detail = AddText(card, "", 11, TEXT)
        detail:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
        detail:SetJustifyH("LEFT")
        local reward = AddText(card, "", 11, TEXT)
        reward:SetPoint("BOTTOMRIGHT", -9, 8)
        local status = AddText(card, "", 11, accent)
        status:SetPoint("RIGHT", reward, "LEFT", -12, 0)
        local rarity = AddText(card, "", 15, TEXT)
        rarity:SetPoint("TOPRIGHT", -9, -7)
        local check = card:CreateTexture(nil, "OVERLAY")
        check:SetSize(18, 18)
        check:SetPoint("RIGHT", status, "LEFT", -4, 0)
        check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
        local gear = AddText(card, "", 11, TEXT)
        gear:SetPoint("TOPLEFT", detail, "BOTTOMLEFT", 0, -3)
        gear:SetPoint("RIGHT", card, "RIGHT", -12, 0)
        gear:SetJustifyH("LEFT")
        gear:SetWordWrap(true)
        local roadmap = AddText(card, "", 11, TEXT)
        roadmap:SetJustifyH("LEFT")
        roadmap:SetWordWrap(true)
        roadmap:Hide()
        return {card, title, detail, status, icon, reward, rarity, check, gear=gear, roadmap=roadmap}
    end

    local function Goals(profession)
        if category == "Next steps" and advisorTab ~= "journey.hidden.title" then
            local coach = FC.EncounterCoach
            local context = coach and coach.GetCombatContext and coach:GetCombatContext()
            if advisorTab == "Professions" then
                return advisor:GetProfessionActions(level, context, ReadProfessions(true))
            end
            local _, _, _, key = QuizIdentity(context)
            local records = QuizRecords()
            local topics = records and records.practice and records.practice[key]
            local model = topics and FC.SpecScenarios:ForCurrent(context)
            local weakest, misses
            for _, scenario in ipairs(model and model.scenarios or {}) do
                local count = topics[scenario.id] or 0
                if count >= 2 and count > (misses or 0) then weakest, misses = scenario, count end
            end
            local practice
            if weakest then
                local scenarioID = weakest.id
                practice = {"Practice "..weakest.title, "Review decisions you missed in the combat quiz.", nil, nil,
                    "Interface\\Icons\\Spell_Nature_Lightning", priority=3, group="Character", button="Open scenario", practiceScenario=weakest.title,
                    id="quiz-practice:"..key..":"..scenarioID, roadmapLane="learning", roadmapScore=66,
                    destination={tab="Scenarios", scenario=scenarioID, onScenarioOpened=function()
                        topics[scenarioID] = nil
                    end}}
            end
            local awards, gear = JourneyAwards() or {}, GearMilestones() or {}
            local talent, status = JourneyCapstone(context)
            local guid = UnitGUID("player")
            local builds = ForeverCoachingDB and ForeverCoachingDB.activeTalentBuilds
            local stage, actions = advisor:BuildRoadmap(level, context, {
                professions=ReadProfessions(true), practice=practice, full=true,
                completedDungeons=FC.MyLogs and FC.MyLogs.GetCompletedDungeonKeys and FC.MyLogs:GetCompletedDungeonKeys(),
                needsBuild=context and context.class and guid and not (issecretvalue and issecretvalue(guid))
                    and not (builds and builds[guid]),
                capstone=not awards.capstone and status=="Upcoming" and talent and talent.name,
                bestGear=awards["gear:equipped"] or gear.manual and gear.manual["gear:equipped"],
                almostGear=awards["gear:almost"] or gear.manual and gear.manual["gear:almost"],
            })
            return actions, stage
        end
        if category == "Next steps" and advisorTab == "journey.hidden.title" then
            local goals = {}
            for id, item in pairs(advisor:HiddenRecommendations() or {}) do
                goals[#goals+1] = {item.title, item.name or "", nil, nil, item.icon,
                    id=id, group=item.group, practiceScenario=item.scenario, titleValues=item.titleValues,
                    art=item.art, artCoords=item.artCoords, hiddenDungeon=item.dungeon}
            end
            table.sort(goals, function(a, b)
                if a.group ~= b.group then return a.group < b.group end
                return a[1] == b[1] and a.id < b.id or a[1] < b[1]
            end)
            return goals
        end
        if category == "Leveling" then
            local goals = {}
            for i, milestone in ipairs(journeyMilestones) do
                local guidance = milestone[1] % 2 == 0 and "Check your trainer for new spells or ranks, then review your build and gear." or "Review your talent route and compare gear upgrades."
                goals[i] = {"journey.level.title", milestone[2] or guidance, milestone[1], titleValues={level=milestone[1]}, rarity=LevelRarity(milestone[1])}
            end
            return goals
        end
        if category == "Gear" then
            local record = GearMilestones() or {}
            local awards = JourneyAwards() or {}
            local function gearGoal(key, title, detail, minimumLevel)
                local previouslyEarned = awards[key] ~= nil
                local complete = previouslyEarned or record.manual and record.manual[key]
                return {title, detail, nil, complete and "Reached" or "Upcoming",
                    gearKey=key, minimumLevel=minimumLevel, previouslyEarned=previouslyEarned,
                    rarity=journeyCoreAwards[key], points=JourneyReward(key, journeyCoreAwards[key])}
            end
            return {
                gearGoal("gear:stats", "Get BiS stats at some point in your journey", "journey.gear.manual.stats", 1),
                gearGoal("gear:almost", "journey.gear.almost", "journey.gear.manual.almost", 60),
                gearGoal("gear:equipped", "Get BiS gear at level 60", "journey.gear.manual.bis", 60),
            }
        end
        if category == "Professions" then
            if not profession then
                return {{"Train a primary profession", "Skill milestones appear when your profession rank can be read."}}
            end
            local goals = {}
            local destination = {tab="Professions", profession=profession.name}
            local icon = profession.icon and ("Interface\\Icons\\" .. profession.icon)
            local awards = JourneyAwards() or {}
            for _, target in ipairs(professionCheckpoints) do
                local reached = profession.rank >= target
                local pointsEarned = awards["profession:" .. target]
                local alreadyAwarded = not reached and pointsEarned
                local detail = alreadyAwarded and "Points already earned with another profession." or "journey.skill.body"
                goals[#goals+1] = {"journey.skill.title", detail, nil, reached and "Reached" or "Upcoming", icon,
                    titleValues={rank=target}, detailValues=not alreadyAwarded and {profession=profession.name},
                    rarity=professionRarities[target], destination=destination}
            end
            if not gatheringProfessions[profession.name] then
                local recipeStatus = awards.professionRecipe and "Reached" or "Upcoming"
                goals[#goals+1] = {"Learn a rare recipe for your spec", "Learn a qualifying recipe listed in My Progress.", nil, recipeStatus, icon, rarity=journeyCoreAwards.professionRecipe, destination={tab="Professions", profession=profession.name, professionView="progress"}}
            end
            return goals
        end
        if category == "Talents" then
            local goals = {journeyGoals.Talents[1]}
            local coach = FC.EncounterCoach
            local context = coach and coach.GetCombatContext and coach:GetCombatContext()
            local signature, status = JourneyCapstone(context)
            if signature then
                goals[2] = {"journey.talent.unlock", "journey.talent.capstone", nil, status,
                    titleValues={talent=signature.name}, detailValues={spec=context.spec},
                    rarity=journeyCoreAwards.capstone, destination={tab="Talents", talent=signature.name, tree=context.tree}}
            else
                goals[2] = {"Choose your specialization", "Spend talent points so My Journey can identify your active tree."}
            end
            return goals
        end
        if category == "Spell practice" then
            local goals = journeyGoals[category]
            local coach = FC.EncounterCoach
            local context = coach and coach.GetCombatContext and coach:GetCombatContext()
            local _, _, _, key = QuizIdentity(context)
            CoreScenarioProgress(context)
            local records = QuizRecords()
            local quiz = goals[3]
            local awards = JourneyAwards() or {}
            local practice = {}
            for i, award in ipairs({"learnRotationPractice", "scenarioRotationPractice"}) do
                local goal = goals[i]
                practice[i] = {goal[1], goal[2], nil, awards[award] and "Reached" or "Upcoming", rarity=journeyCoreAwards[award], destination=goal.destination}
            end
            practice[3] = {quiz[1], quiz[2], nil, records and records[key] and "Reached" or "Goal", rarity=journeyCoreAwards.spellQuiz, destination=quiz.destination}
            return practice
        end
        if category == "Dungeon reviews" then
            local goals, awards = {}, JourneyAwards() or {}
            for i, goal in ipairs(journeyDungeonGoals) do
                goals[i] = {goal.title, goal.detail, nil, awards[goal.key] and "Reached" or "Upcoming", rarity=journeyCoreAwards[goal.key]}
            end
            return goals
        end
        return journeyGoals[category]
    end

    local groupHeaders = {}
    local roadmapHeaders, expandedRoadmap = {}, {}
    local roadmapGroups = {
        {"roadmap.section.today",{daily=true,dungeon=true,outdoor=true,training=true,preparation=true}},
        {"roadmap.section.week",{weekly=true,raid=true,pvp=true}},
        {"roadmap.section.equipment",{equipment=true}},
        {"roadmap.section.quests",{questline=true,access=true,reputation=true}},
        {"roadmap.section.long",{}},
        {"roadmap.section.history",{}},
    }
    local function DrawGoals(resetScroll)
        local professions = ReadProfessions()
        local earned, total = JourneyPointTotals(level, professions)
        local scale = math.max(2000, math.ceil((total + 250) / 500) * 500)
        local finishX = trackWidth * total / scale
        activeTrack:SetWidth(finishX)
        fill:SetWidth(math.max(1, trackWidth * earned / scale))
        fill:SetShown(earned > 0)
        highlight:SetShown(earned > 0)
        if FC.Localization and pointsText.SetMessage then pointsText:SetMessage("{earned} / {total} points",{earned=earned,total=total})
        else pointsText:SetText(("%d / %d points"):format(earned,total)) end
        nextText:SetText(earned == total and "Finish line reached" or "journey.points.body")
        local closeToCheckpoint = false
        for _, marker in ipairs(markers) do
            local target = marker.target
            local x = trackWidth * target / scale
            if target < total and finishX - x < 36 then closeToCheckpoint = true end
            PaintJourneyCheckpoint(marker, x, earned >= target, target < total)
        end
        finish.label:SetText(tostring(total))
        finish.title:SetText(theme:IsAlliance() and "Hero of the Alliance" or "Hero of the Horde")
        PaintJourneyCheckpoint(finish, finishX, earned == total, true, closeToCheckpoint)
        local learned = category == "Professions" and professions or {}
        local active = learned[1]
        for _, profession in ipairs(learned) do
            if profession.name == selectedProfession then active = profession; break end
        end
        professionHeader:SetShown(active ~= nil)
        if active then
            selectedProfession = active.name
            professionRank:SetMessage("professions.progress.skill",{skill=active.rank,cap=300})
        end
        for i, profession in ipairs(learned) do
            local button = professionTabs[i]
            if not button then
                button = Theme:Tab(professionHeader, profession.name)
                button:SetSize(146, 28)
                button:SetPoint("LEFT", (i - 1) * 152, 0)
                button.icon = button:CreateTexture(nil, "ARTWORK")
                button.icon:SetSize(19, 19)
                button.icon:SetPoint("LEFT", 8, 0)
                local label = button:GetFontString()
                label:ClearAllPoints()
                label:SetPoint("LEFT", button.icon, "RIGHT", 7, 0)
                professionTabs[i] = button
            end
            button:SetText(profession.name)
            button.icon:SetTexture(profession.icon and ("Interface\\Icons\\" .. profession.icon))
            button:SetScript("OnClick", function() selectedProfession = profession.name; DrawGoals(true) end)
            Theme:SelectTab(button, profession == active)
            button:Show()
        end
        for i = #learned + 1, #professionTabs do professionTabs[i]:Hide() end
        scroll:ClearAllPoints()
        local isAdvisor = category == "Next steps"
        local isHidden = isAdvisor and advisorTab == "journey.hidden.title"
        for tab, button in pairs(advisorTabs) do
            button:SetShown(isAdvisor)
            Theme:SelectTab(button, tab == advisorTab)
        end
        local showDungeonNotice = isAdvisor and advisorTab == "journey.advisor.general"
        if focusPicker then
            focusLabel:SetShown(showDungeonNotice)
            focusPicker:SetShown(showDungeonNotice)
            if showDungeonNotice then focusPicker:SetOptions(focusOptions,advisor:GetProgressionFocus()) end
        end
        advisorNotice:SetShown(showDungeonNotice)
        scroll:SetPoint("TOPLEFT", 10, showDungeonNotice and -91 or (active or isAdvisor) and -74 or -33)
        scroll:SetPoint("BOTTOMRIGHT", -24, 8)
        local goals, roadmapStage = Goals(active)
        if showDungeonNotice then advisorNotice:SetText(#goals > 0 and roadmapStage or "roadmap.empty") end
        local hidden = advisor and advisor:HiddenRecommendations() or {}
        if not isHidden then
            local filtered = {}
            for _, goal in ipairs(goals) do
                if not hidden[goal.id] then
                    filtered[#filtered+1] = goal
                end
            end
            goals = filtered
        end
        if isHidden then
            listTitle:SetText("journey.hidden.title")
        elseif roadmapStage then
            listTitle:SetMessage("roadmap.title", {count=#goals})
        elseif isAdvisor then
            listTitle:SetText(("Smart Character Advisor  (%d)"):format(#goals))
        else
            listTitle:SetMessage("journey.category.milestones",{category={message=category}})
        end
        if restoreAll then
            Theme:FitButton(restoreAll, 126)
            restoreAll:SetShown(isHidden and #goals > 0)
            hiddenEmpty:SetShown(isHidden and #goals == 0)
        end
        local offset = 0
        local headings = {}
        if roadmapStage then
            local ordered, buckets = {}, {}
            for _, goal in ipairs(goals) do
                if #ordered==0 and not goal.dailyChecked and goal.roadmapPrimaryEligible then
                    goal.roadmapPrimary = true
                    ordered[1] = goal
                else
                    local group = #roadmapGroups-1
                    for j, entry in ipairs(roadmapGroups) do
                        if entry[2][goal.roadmapLane] then group=j;break end
                    end
                    buckets[group] = buckets[group] or {}
                    table.insert(buckets[group],goal)
                end
            end
            for _, entry in ipairs(advisor:RoadmapHistory()) do
                local group = entry.today and 1 or #roadmapGroups
                buckets[group]=buckets[group] or {}
                table.insert(buckets[group],{entry.label,entry.manual and "roadmap.history.manual"
                    or "roadmap.history.verified",nil,"Reached"})
            end
            if #ordered==0 then advisorNotice:SetText("roadmap.no_verified_next") end
            for index, entry in ipairs(roadmapGroups) do
                local bucket = buckets[index]
                if bucket then
                    headings[#ordered+1] = {key=entry[1],count=#bucket}
                    if expandedRoadmap[entry[1]] then
                        for _, goal in ipairs(bucket) do ordered[#ordered+1]=goal end
                    else
                        ordered[#ordered+1]={sectionOnly=true}
                    end
                end
            end
            goals=ordered
        end
        for _, header in pairs(roadmapHeaders) do header:Hide() end
        local routeState = roadmapStage and advisor:RoadmapState()
        local groupCount, previousGroup, cardIndex = 0, nil, 0
        for i, goal in ipairs(goals) do
            local heading = headings[i]
            if heading then
                local key=heading.key
                local button=roadmapHeaders[key] or NewButton(contents,"",280)
                roadmapHeaders[key]=button
                button:ClearAllPoints()
                button:SetPoint("TOPLEFT",3,-offset)
                button:SetText((expandedRoadmap[key] and "− " or "+ ")..FC:Text(key).." ("..heading.count..")")
                button:SetScript("OnClick",function()
                    expandedRoadmap[key]=not expandedRoadmap[key]
                    drawAdvisorPage(false)
                end)
                button:Show()
                offset=offset+31
            end
            if not goal.sectionOnly then
            local recommendation = goal.id ~= nil and not isHidden
            local roadmap = roadmapStage ~= nil
            local group = isHidden and goal.group
            if group and group ~= previousGroup then
                groupCount = groupCount + 1
                local heading = groupHeaders[groupCount] or AddText(contents, "", 13, accent)
                groupHeaders[groupCount] = heading
                heading:ClearAllPoints()
                heading:SetPoint("TOPLEFT", 3, -offset)
                heading:SetText(group)
                heading:Show()
                previousGroup = group
                offset = offset + 24
            end
            cardIndex=cardIndex+1
            local row = rows[cardIndex] or NewRow()
            rows[cardIndex] = row
            row[1]:ClearAllPoints()
            row[1]:SetPoint("TOPLEFT", contents, "TOPLEFT", 0, -offset)
            local dungeon = recommendation and goal.destination.tab == "DungeonJournal"
            local artwork = dungeon or goal.hiddenDungeon
            row[3]:SetWidth(width - 188 - (artwork and 96 or 43) - (goal.gearKey and 12 or 144))
            row[1]:SetHeight(dungeon and 86 or recommendation and 77 or 53)
            row.gear:SetShown(dungeon and goal.gearStatus ~= nil)
            row[1]:Show()
            local status = goal[4] or (goal[3] and (level >= goal[3] and "Reached" or "Upcoming")) or "Goal"
            if goal.practiceScenario and FC.Localization and row[2].SetMessage then
                row[2]:SetMessage("Practice {scenario}",{scenario=FC:Text(goal.practiceScenario)})
            elseif goal.titleValues and row[2].SetMessage then row[2]:SetMessage(goal[1],goal.titleValues)
            else row[2]:SetText(goal[1]) end
            if dungeon then
                row[3]:SetText(roadmap and goal.questList and #goal.questList>0 and table.concat(goal.questList,"\n")
                    or goal.hasActiveQuests and "Active quests" or goal.hasActiveQuests == false
                    and "No active quests" or "Dungeon quest information unavailable")
                row[3]:SetTextColor(unpack(goal.hasActiveQuests and {1,.72,.20} or theme.MUTED))
                if goal.gearStatus then
                    local L = FC.Localization
                    local message = L and L:Text(goal.gearStatus) or goal.gearStatus
                    if goal.gearCount then
                        message = message .. " (" .. goal.gearCount .. ")"
                        if #goal.gearItems > 0 then message = message .. " — " .. table.concat(goal.gearItems, ", ") end
                    elseif goal.gearReason then
                        message = message .. " — " .. goal.gearReason
                    end
                    row.gear:SetText(message)
                    row.gear:SetTextColor(unpack(goal.gearCount and {.54,.88,.53} or theme.MUTED))
                    row[1]:SetHeight(74 + math.max(12, row.gear:GetStringHeight()))
                end
                row[1]:SetHeight(row[1]:GetHeight()+math.max(0,row[3]:GetStringHeight()-14))
            else
                if roadmap and goal[2]==goal.roadmapBody then row[3]:SetText("")
                elseif goal.detailValues and FC.Localization and row[3].SetMessage then row[3]:SetMessage(goal[2],goal.detailValues)
                else row[3]:SetText(goal[2]) end
                if goal.hint then
                    row.gear:SetText(FC:Text(goal.hint))
                    row.gear:SetTextColor(unpack(TEXT))
                    row.gear:Show()
                end
                if recommendation then
                    row[1]:SetHeight(math.max(77, 50 + row[3]:GetStringHeight() + (goal.hint and row.gear:GetStringHeight() or 0)))
                elseif goal.points then row[1]:SetHeight(math.max(53, 35 + row[3]:GetStringHeight())) end
                row[3]:SetTextColor(unpack(TEXT))
            end
            local completed = status == "Reached"
            row[4]:SetText(completed and "Complete" or status)
            row[2]:ClearAllPoints()
            row[2]:SetPoint("TOPLEFT", artwork and 96 or 43, -7)
            row[4]:ClearAllPoints()
            if goal.gearKey then
                row[2]:SetPoint("TOPRIGHT", row[1], "TOPRIGHT", -144, -7)
                row[3]:SetWordWrap(true)
                row[1]:SetHeight(math.max(76, 43 + row[2]:GetStringHeight() + row[3]:GetStringHeight()))
                if not row.gearCheck then
                    row.gearCheck = CreateFrame("CheckButton", nil, row[1], "UICheckButtonTemplate")
                    row.gearCheck:SetSize(22, 22)
                    row.gearCheck:SetPoint("BOTTOMLEFT", 42, 4)
                end
                local checkbox = row.gearCheck
                local eligible = level >= goal.minimumLevel
                checkbox:SetChecked(completed)
                checkbox:SetEnabled(eligible and not goal.previouslyEarned)
                checkbox:Show()
                checkbox:SetScript("OnClick", function(self)
                    if eligible and not goal.previouslyEarned then
                        local record = GearMilestones(true)
                        if record then
                            record.manual = record.manual or {}
                            record.manual[goal.gearKey] = self:GetChecked() and true or nil
                            if record.manual[goal.gearKey] then
                                AnnounceJourneyMilestone(goal.gearKey, goal[1], "INV_Chest_Chain_05")
                            end
                        end
                    end
                    drawAdvisorPage(false)
                end)
                row[4]:SetPoint("LEFT", checkbox, "RIGHT", 3, 0)
                row[4]:SetText(goal.previouslyEarned and "journey.gear.manual.earned"
                    or not eligible and "journey.gear.manual.locked"
                    or completed and "journey.gear.manual.completed" or "journey.gear.manual.mark")
            else
                if row.gearCheck then row.gearCheck:Hide() end
                row[4]:SetPoint("RIGHT", row[6], "LEFT", -12, 0)
            end
            row[5]:ClearAllPoints()
            if artwork then
                row[5]:SetPoint("LEFT", 9, 0)
                FC:SetJournalArtwork(row[5], goal.art, goal.artCoords, 78, 44)
            else
                row[5]:SetPoint("LEFT", 9, 0)
                row[5]:SetSize(26, 26)
                row[5]:SetTexCoord(0, 1, 0, 1)
                row[5]:SetTexture(goal[5] or categoryIcons[category])
            end
            row[5]:SetDesaturated(completed)
            row[8]:SetShown(completed and not goal.gearKey)
            row[8]:SetVertexColor(.85,.85,.85)
            local color = completed and TEXT or theme.MUTED
            row[4]:SetTextColor(color[1], color[2], color[3])
            local reward = goal.rarity and journeyRarities[goal.rarity]
            row[6]:SetText(reward and ((goal.points or reward[1]) .. " pts") or "")
            row[7]:SetText(reward and goal.rarity or "")
            if recommendation then
                if roadmap then
                    if goal.roadmapPrimary then row[7]:SetText("roadmap.start")
                    else row[7]:SetText("") end
                else
                    row[7]:SetText(dungeon and "" or goal.priority <= 2 and "High priority" or goal.priority <= 5 and "Recommended" or "Explore")
                end
                row[7]:SetTextColor(unpack(accent))
                row[4]:SetText("")
                if not row.action then
                    row.action = theme:NewButton(row[1], "", 145)
                    row.progress = row[1]:CreateTexture(nil, "ARTWORK")
                    row.progress:SetPoint("BOTTOMLEFT", 196, 16)
                    row.progress:SetHeight(3)
                    row.progress:SetColorTexture(unpack(accent))
                end
                row.action:ClearAllPoints()
                row.action:SetPoint("BOTTOMLEFT", dungeon and 95 or 42, 5)
                row.action:SetText(goal.button)
                row.action:SetScript("OnClick", function() OpenJourneyGoal(category, goal) end)
                row.progress:SetWidth(math.max(1, 180 * (goal.progress or 0)))
            end
            row.roadmap:SetShown(roadmap and goal.roadmapBody ~= nil)
            if roadmap and goal.roadmapBody then
                row.roadmap:ClearAllPoints()
                row.roadmap:SetPoint("TOPLEFT", dungeon and goal.gearStatus and row.gear or row[3], "BOTTOMLEFT", 0, -4)
                row.roadmap:SetWidth(width - 188 - (dungeon and 108 or 55))
                if goal.roadmapValues then row.roadmap:SetMessage(goal.roadmapBody, goal.roadmapValues)
                else row.roadmap:SetText(goal.roadmapBody) end
                row[1]:SetHeight(row[1]:GetHeight() + row.roadmap:GetStringHeight() + 6)
            end
            if goal.source and not row.source then
                row.source = NewButton(row[1], "Sources", 84)
                row.source:SetPoint("LEFT", row.action, "RIGHT", 5, 0)
            end
            if row.source then
                row.source:SetShown(roadmap and goal.source ~= nil)
                if goal.source then
                    row.source:SetScript("OnClick", function()
                        ShowTab("Resources", {roadmapSource={goal.source.title, "roadmap.source.raids.body", goal.source.url}})
                    end)
                end
            end
            if goal.id and not row.visibility then
                row.visibility = NewButton(row[1], "journey.hidden.hide", 88)
                FC.Localization:Bind(row.visibility)
                row.visibility:SetPoint("TOPRIGHT", -8, -5)
                row.eye = CreateFrame("Frame", nil, row.visibility)
                row.eye:SetPoint("LEFT", 6, 0)
                row.eye:SetSize(14, 14)
                -- Draw the crossed-out eye at button size using native UI lines.
                for _, points in ipairs({
                    {0, 7, 3, 10}, {3, 10, 4, 10}, {8, 11, 11, 10}, {11, 10, 14, 7},
                    {14, 7, 11, 4}, {11, 4, 10, 4}, {6, 3, 3, 4}, {3, 4, 0, 7},
                    {7, 6, 7, 8}, {1, 13, 13, 1},
                }) do
                    local line = row.eye:CreateLine(nil, "ARTWORK")
                    line:SetThickness(1.3)
                    line:SetColorTexture(.95, .82, .66, 1)
                    line:SetStartPoint("BOTTOMLEFT", row.eye, points[1], points[2])
                    line:SetEndPoint("BOTTOMLEFT", row.eye, points[3], points[4])
                end
            end
            row[7]:ClearAllPoints()
            if row.visibility then
                row.visibility:SetShown(goal.id ~= nil)
                if goal.id then
                    row.visibility:SetText(isHidden and "journey.hidden.restore" or "journey.hidden.hide")
                    Theme:FitButton(row.visibility, 88, 34)
                    local label = row.visibility:GetFontString()
                    label:ClearAllPoints()
                    label:SetPoint("CENTER", row.visibility, "CENTER", isHidden and 0 or 7, 0)
                    row.eye:SetShown(not isHidden)
                    row.visibility:SetScript("OnClick", function()
                        if isHidden then advisor:RestoreRecommendation(goal.id)
                        else advisor:HideRecommendation(goal) end
                        drawAdvisorPage(false)
                        scroll:SetVerticalScroll(math.min(scroll:GetVerticalScroll(), scroll:GetVerticalScrollRange()))
                    end)
                end
            end
            if recommendation then row[7]:SetPoint("RIGHT", row.visibility, "LEFT", -8, 0)
            else row[7]:SetPoint("TOPRIGHT", -9, -7) end
            if isHidden then row[4]:SetText("") end
            if dungeon then
                if not row.workflow then
                    row.workflow = {}
                    for i, label in ipairs({"View Quest", "Compare Gear", "Study Fights", "Review Run"}) do
                        local button = theme:NewButton(row[1], label, 85)
                        row.workflow[i] = button
                    end
                end
                local destination = goal.destination
                local routes = {{tab="DungeonJournal", journalName=destination.journalName, quest=goal.quest},
                    {tab="Gear", simGear="dungeons"}, {tab="Rotation", dungeon=destination.dungeon},
                    {tab="MyLogs", dungeon=destination.dungeon}}
                local previous = row.action
                for i, button in ipairs(row.workflow) do
                    local visible = i ~= 1 or goal.quest ~= nil
                    button:SetShown(visible)
                    if visible then
                        button:ClearAllPoints()
                        button:SetPoint("LEFT", previous, "RIGHT", 4, 0)
                        previous = button
                    end
                    button:SetScript("OnClick", function() OpenJourneyGoal(category, {destination=routes[i]}) end)
                end
            elseif row.workflow then
                for _, button in ipairs(row.workflow) do button:Hide() end
            end
            if row.action then
                row.action:SetShown(recommendation)
                row.progress:SetShown(recommendation and goal.progress ~= nil)
            end
            if roadmap and recommendation and not row.pin then
                row.pin=NewButton(row[1],"roadmap.pin",100)
                row.pin:SetPoint("BOTTOMRIGHT",-8,5)
                row.claim=NewButton(row[1],"roadmap.claim",140)
                row.claim:SetPoint("RIGHT",row.pin,"LEFT",-5,0)
            end
            if row.pin then
                row.pin:SetShown(roadmap and recommendation)
                row.claim:SetShown(roadmap and goal.dailyReward==true)
                if roadmap and recommendation then
                    row[1]:SetHeight(row[1]:GetHeight()+29)
                    local pinned=routeState and routeState.pins[goal.id]
                    row.pin:SetText(pinned and (goal.optional and "roadmap.drop_goal" or "roadmap.unpin")
                        or (goal.optional and "roadmap.accept_goal" or "roadmap.pin"))
                    row.pin:SetScript("OnClick",function()
                        advisor:ToggleRoadmapPin(goal.id)
                        drawAdvisorPage(false)
                    end)
                    row.claim:SetText(goal.dailyChecked and "roadmap.undo_claim" or "roadmap.claim")
                    row.claim:SetScript("OnClick",function()
                        advisor:ToggleDailyReward(goal.id)
                        drawAdvisorPage(false)
                    end)
                end
            end
            if reward then
                if completed then row[7]:SetTextColor(.69,.69,.69)
                else row[7]:SetTextColor(reward[2], reward[3], reward[4]) end
            end
            local cardColor = completed and {.067,.067,.067,.98} or {.19,.12,.07,.95}
            local border = completed and {.28,.28,.28} or roadmap and i == 1 and accent or EDGE
            MakeBackdrop(row[1], cardColor, border, theme)
            if completed then row[1]:SetBackdropBorderColor(border[1], border[2], border[3], 1) end
            Theme:CopperSurface(row[1],completed and .19 or .66,52)
            row[1].copperSurface:SetDesaturated(completed)
            local hover = completed and {.52,.52,.52} or accent
            local clickable = not goal.gearKey and not isHidden and category ~= "Leveling" and (category ~= "Spell practice" or goal.destination ~= nil)
            row[1]:EnableMouse(clickable)
            row[1]:SetScript("OnClick", clickable and function() OpenJourneyGoal(category, goal) end or nil)
            row[1]:SetScript("OnEnter", clickable and function(button) button:SetBackdropBorderColor(hover[1], hover[2], hover[3], 1) end or nil)
            row[1]:SetScript("OnLeave", clickable and function(button)
                MakeBackdrop(button, cardColor, border, theme)
                if completed then button:SetBackdropBorderColor(border[1], border[2], border[3], 1) end
            end or nil)
            offset = offset + row[1]:GetHeight() + (dungeon and 5 or 8)
            end
        end
        for i = groupCount + 1, #groupHeaders do groupHeaders[i]:Hide() end
        for i = cardIndex + 1, #rows do rows[i][1]:Hide() end
        contents:SetHeight(math.max(1, offset))
        if resetScroll then scroll:SetVerticalScroll(0) end
        for name, button in pairs(filters) do Theme:SelectTab(button, name == category) end
        if RequestRoadmapRaidInfo then RequestRoadmapRaidInfo() end
    end
    for i, entry in ipairs(journeyCategories) do
        local name, icon = entry[1], entry[2]
        categoryIcons[name] = "Interface\\Icons\\" .. icon
        local filter = Theme:Tab(sidebar, entry[3] or name)
        filter:SetPoint("TOPLEFT", 8, -8 - (i - 1) * 31)
        filter:SetSize(172, 28)
        local picture = filter:CreateTexture(nil, "OVERLAY")
        picture:SetPoint("LEFT", 6, 0)
        picture:SetSize(19, 19)
        picture:SetTexture(categoryIcons[name])
        local label = filter:GetFontString()
        label:ClearAllPoints()
        label:SetPoint("LEFT", picture, "RIGHT", 6, 0)
        filter:SetScript("OnClick", function() category = name; DrawGoals(true) end)
        filters[name] = filter
    end

    drawAdvisorPage = DrawGoals
    parent.refreshLanguage = DrawGoals
    local function Refresh(newLevel)
        level = math.max(1, math.min(60, tonumber(newLevel) or UnitLevel("player") or 1))
        DrawGoals()
    end
    function FC:RefreshJourneyScenarioProgress()
        if panel:IsVisible() and category == "Spell practice" then Refresh() end
    end
    local pending = false
    local function RefreshAdvisor()
        if (category ~= "Next steps" and category ~= "Professions") or pending then return end
        if not (C_Timer and C_Timer.After) then Refresh(); return end
        pending = true
        C_Timer.After(0, function()
            pending = false
            if panel:IsVisible() and (category == "Next steps" or category == "Professions") then Refresh() end
        end)
    end
    local subscribedGearAPI
    local lastRaidRequest
    local roadmapResetTimer
    RequestRoadmapRaidInfo = function()
        if not parent:IsVisible() then return end
        if category ~= "Next steps" or advisorTab ~= "journey.advisor.general" or level < 60 then return end
        if not roadmapResetTimer and advisor and advisor.SecondsUntilRoadmapReset and C_Timer and C_Timer.NewTimer then
            local seconds = advisor:SecondsUntilRoadmapReset()
            if seconds then
                roadmapResetTimer = C_Timer.NewTimer(seconds+2,function()
                    roadmapResetTimer=nil
                    if parent:IsVisible() then RefreshAdvisor() end
                end)
            end
        end
        if not RequestRaidInfo then return end
        local now = GetTime()
        if lastRaidRequest and now - lastRaidRequest < 30 then return end
        lastRaidRequest = now
        pcall(RequestRaidInfo)
    end
    local function WatchDungeonEvaluation()
        local api = _G.SimGearForeverAPI
        if type(api) == "table" and api.dungeonEvaluationVersion == 1 and api ~= subscribedGearAPI
            and type(api.RegisterDungeonEvaluationCallback) == "function" then
            local ok = pcall(api.RegisterDungeonEvaluationCallback, function()
                if panel:IsVisible() then RefreshAdvisor() end
            end)
            if ok then subscribedGearAPI = api end
        end
    end
    panel:SetScript("OnEvent", function(_, event, newLevel)
        if event == "PLAYER_LEVEL_UP" then Refresh(newLevel); return end
        if event == "ADDON_LOADED" then WatchDungeonEvaluation() end
        RefreshAdvisor()
    end)
    local function RegisterJourneyEvents()
        WatchDungeonEvaluation()
        panel:RegisterEvent("PLAYER_LEVEL_UP")
        for _, event in ipairs(FC.CharacterAdvisor and FC.CharacterAdvisor.events or {}) do
            pcall(panel.RegisterEvent, panel, event)
        end
    end
    panel:SetScript("OnShow", function()
        RegisterJourneyEvents()
        Refresh()
    end)
    panel:SetScript("OnHide", function()
        panel:UnregisterEvent("PLAYER_LEVEL_UP")
        for _, event in ipairs(FC.CharacterAdvisor and FC.CharacterAdvisor.events or {}) do
            pcall(panel.UnregisterEvent, panel, event)
        end
    end)
    if frame:IsShown() then RegisterJourneyEvents() end
    Refresh()
end

local currentTab = "Rotation"
local guidedTab
local reviewText
local reviewWidgets
local reviewExpanded=false
local function reviewDisplay(value)
    return value or ''
end

local function UpdateReviewText()
    if reviewWidgets and reviewWidgets.warcraftLogs and reviewWidgets.warcraftLogs.comparisonView then
        local view=reviewWidgets.warcraftLogs
        view.refresh();reviewWidgets.metrics:SetText(view.metrics or '')
        reviewWidgets.content:SetHeight(view.height+20)
        return
    end
    if reviewWidgets and FC.CombatReview and FC.CombatReview.GetLatestSummary then
        local filter=FC.GuideBrowser and FC.GuideBrowser:GetReviewFilter()
        local ok,result=pcall(FC.CombatReview.GetLatestSummary,FC.CombatReview,filter)
        if ok and result then
            reviewWidgets.metrics:SetText(result.metrics)
            reviewWidgets.observation:SetText(reviewDisplay(result.goodText or result.observation))
            reviewWidgets.takeaway:SetText(reviewDisplay(result.wrongText or result.takeaway))
            reviewWidgets.nextStep:SetText(reviewDisplay(result.improveText or result.nextStep))
            if reviewWidgets.coverage then reviewWidgets.coverage:SetText(result.coverage or "Local cast observations; no full encounter event stream is loaded.") end
            if reviewWidgets.cards then
                local offset=0
                if reviewWidgets.warcraftLogs then
                    reviewWidgets.warcraftLogs.refresh()
                    offset=reviewWidgets.warcraftLogs.height+14
                end
                for i,body in ipairs({reviewWidgets.observation,reviewWidgets.takeaway,reviewWidgets.nextStep}) do
                    local card=reviewWidgets.cards[i]
                    card:Show()
                    card.title:SetText(result.headings and result.headings[i] or ({"WHAT YOU DID WELL","WHAT WENT WRONG","WHAT TO IMPROVE"})[i])
                    local height=math.max(84,body:GetStringHeight()+44)
                    card:ClearAllPoints();card:SetPoint("TOPLEFT",reviewWidgets.content,"TOPLEFT",18,-offset);card:SetHeight(height)
                    offset=offset+height+8
                end
                reviewWidgets.coverage:SetShown(reviewExpanded)
                reviewWidgets.attribution:Hide()
                if reviewExpanded then
                    reviewWidgets.coverage:ClearAllPoints();reviewWidgets.coverage:SetPoint("TOPLEFT",20,-offset)
                    offset=offset+math.max(50,reviewWidgets.coverage:GetStringHeight())+18
                end
                reviewWidgets.content:SetHeight(offset+20)
            end
        else
            reviewWidgets.metrics:SetText("Review unavailable")
            reviewWidgets.observation:SetText("The saved review could not be read.")
            reviewWidgets.takeaway:SetText("");reviewWidgets.nextStep:SetText("")
        end
        return
    end
    if not reviewText or not FC.CombatReview then return end
    local ok, text = pcall(FC.CombatReview.GetLatestText, FC.CombatReview)
    if not ok then
        FC.combatReviewDisplayError = tostring(text)
        text = "The combat review could not be displayed."
    elseif type(text) ~= "string" or text == "" then
        text = "Finish a fight to see your combat review here."
    end
    reviewText:SetText(text)
    reviewText:Show()
end

function FC:RefreshCombatReview()
    UpdateReviewText()
    local view=self.optimizationView
    if view and view.parent:IsShown() then view.refresh() end
end

ShowTab = function(tabName, destination)
    if guidedTab and tabName~=guidedTab then return end
    local pageData = pages[tabName]
    if not pageData then
        return
    end

    currentTab = tabName
    reviewWidgets=nil
    local width, height = M.width, M.height
    if tabName == "Journey" then width, height = journeyWidth, journeyHeight end
    frame:SetSize(width,height)
    frame:SetScale(math.min(1,((UIParent:GetWidth() or 800)-40)/width,((UIParent:GetHeight() or 600)-40)/height))

    if currentPage then
        currentPage:Hide()
        currentPage:SetParent(nil)
        currentPage = nil
    end

    -- The open tab is gold and underlined, the others plain.
    for name, button in pairs(navButtons) do Theme:SelectTab(button, name == tabName) end
    if StyleMyJourneyButton then StyleMyJourneyButton(tabName == "Journey") end
    if FC.openGuidePicker then FC.openGuidePicker:Hide() end

    currentPage = CreateFrame("Frame", nil, content)
    currentPage.journeyDestination = destination
    currentPage.sharedFactionStyle=tabName=="Resources" or tabName=="Professions" or tabName=="Tutorial"
    local pageTheme=Theme:ForFrame(currentPage)
    MakeBackdrop(frame,DARK,pageTheme:Palette({1,.72,.20},GOLD),pageTheme)
    MakeBackdrop(content,{PANEL[1],PANEL[2],PANEL[3],M.contentAlpha},EDGE,pageTheme)
    currentPage:SetPoint("TOPLEFT", content, "TOPLEFT", 0, 0)
    currentPage:SetPoint("BOTTOMRIGHT", content, "BOTTOMRIGHT", 0, 0)

    -- Talent Builds lays out its own title row; the tab names the page.
    if tabName ~= "Talents" and tabName ~= "Tutorial" then AddSection(currentPage, pageData.heading, pageData.description) end

    for _, cardData in ipairs((tabName=="Scenarios" or tabName=="Learn") and {} or pageData.cards) do
        AddCard(
            currentPage,
            cardData[1],
            cardData[2],
            cardData[3],
            cardData[4]
        )
    end

    if tabName == "Talents" and FC.BuildTalentPage then
        FC:BuildTalentPage(currentPage)
    end
    if (tabName=="Scenarios" or tabName=="Learn") and FC.BuildEncounterLearningPage then
        FC:BuildEncounterLearningPage(currentPage,tabName)
    end
    if tabName=="Gear" and FC.BuildGearGuidePage then FC:BuildGearGuidePage(currentPage) end
    if tabName=="Professions" and FC.BuildProfessionGuidePage then FC:BuildProfessionGuidePage(currentPage) end
    if tabName=="MyLogs" and FC.BuildMyLogsPage then FC:BuildMyLogsPage(currentPage) end
    if tabName=="Tutorial" and FC.BuildSetupTutorialPage then FC:BuildSetupTutorialPage(currentPage) end
    if tabName=="Journey" then BuildJourneyPage(currentPage) end

    if tabName == "Rotation" then
        if FC.BuildOptimizationPage and FC.WarcraftLogs and FC.WarcraftLogs.GetPublicReportModel then
            FC:BuildOptimizationPage(currentPage)
            if frame:IsShown() and FC.CombatReview then FC.CombatReview:MarkLatestViewed()end
            UpdateCharacterInfo()
            return
        end
        local comparisonView=FC.WarcraftLogs and FC.BuildWarcraftLogsPanel
        if not comparisonView then
            local toolbar=Theme:Toolbar(currentPage,M.toolbarTop)
            local detailButton=NewButton(currentPage,'Show details',96)
            local function detailLabel()detailButton:SetText(reviewExpanded and 'Less detail' or 'Show details');FitButton(detailButton,96);toolbar:Layout()end
            detailLabel();detailButton:SetScript('OnClick',function()reviewExpanded=not reviewExpanded;detailLabel();UpdateReviewText()end)
            toolbar:Add(detailButton,6)
        end

        local rowTop=comparisonView and M.toolbarTop or M.toolbarTop-M.buttonHeight-6
        reviewText=nil
        reviewWidgets={}
        reviewWidgets.metrics=AddText(currentPage,"",11,MUTED)
        reviewWidgets.metrics:SetPoint("TOPLEFT",M.pagePadding+2,rowTop-5)
        reviewWidgets.metrics:SetPoint("RIGHT",currentPage,"RIGHT",-M.pagePadding,0)
        reviewWidgets.metrics:SetJustifyH("LEFT");reviewWidgets.metrics:SetWordWrap(false)
        local scrollTop=rowTop-M.buttonHeight-8
        local reviewScroll=CreateFrame("ScrollFrame",nil,currentPage,"UIPanelScrollFrameTemplate")
        reviewScroll:SetPoint("TOPLEFT",currentPage,"TOPLEFT",0,scrollTop);reviewScroll:SetPoint("BOTTOMRIGHT",currentPage,"BOTTOMRIGHT",-26,12)
        local reviewContent=CreateFrame("Frame",nil,reviewScroll);reviewContent:SetSize(CARD_W+36,1040);reviewScroll:SetScrollChild(reviewContent)
        if FC.BuildWarcraftLogsPanel then reviewWidgets.warcraftLogs=FC:BuildWarcraftLogsPanel(reviewContent,CARD_W) end
        reviewWidgets.content=reviewContent
        if comparisonView then
            UpdateReviewText()
            if frame:IsShown() then FC.CombatReview:MarkLatestViewed()end
            UpdateCharacterInfo()
            return
        end
        local goodCard,observation=AddCard(reviewContent,"WHAT YOU DID WELL","",0,300)
        local wrongCard,takeaway=AddCard(reviewContent,"WHAT WENT WRONG","",-312,300)
        local improveCard,nextStep=AddCard(reviewContent,"WHAT TO IMPROVE","",-624,300)
        reviewWidgets.cards={goodCard,wrongCard,improveCard};reviewWidgets.content=reviewContent
        reviewWidgets.coverage=AddText(reviewContent,"",10,MUTED);reviewWidgets.coverage:SetPoint("TOPLEFT",20,-940);reviewWidgets.coverage:SetWidth(CARD_W-20)
        reviewWidgets.attribution=AddText(reviewContent,"Warcraft Logs: https://forever.warcraftlogs.com/  |  Supplied comparisons are snapshots, not live website access.",10,MUTED)
        reviewWidgets.attribution:SetPoint("TOPLEFT",20,-996);reviewWidgets.attribution:SetWidth(CARD_W-20)
        reviewWidgets.observation=observation;reviewWidgets.takeaway=takeaway;reviewWidgets.nextStep=nextStep
        UpdateReviewText()
        if frame:IsShown() and FC.CombatReview then FC.CombatReview:MarkLatestViewed() end
    end

    if tabName == "Resources" then
        local GOLD={1,.72,.20}
        local resources={
            {"Consult your build guide"},
            {"Scout Warcraft Logs","resources.wcl.body","https://forever.warcraftlogs.com/"},
            {"Survey Forever Logs","resources.foreverlogs.body","https://foreverlogs.gg/"},
            {"Study MythicSim","resources.mythicsim.body","https://mythicsim.com/"},
            {"Compare gear with SimGear","resources.simgear.body","https://www.curseforge.com/wow/addons/simgearforever"},
            {"Companion Addons"},
        }
        local roadmapResource
        if destination and destination.roadmapSource then
            roadmapResource = #resources
            table.insert(resources, roadmapResource, destination.roadmapSource)
        end
        local companions={
            {id="SimGearForever",name="SimGearForever",icon="INV_Chest_Plate04",slug="simgearforever",
             description="resources.companion.simgear",
             command="SIMGEARFOREVER",ready=function()
                 local api=_G.SimGearForeverAPI
                 return api and api.dungeonEvaluationVersion==1 and type(api.GetDungeonEvaluation)=="function"
             end,open=function()return OpenSimGear("gear")end},
            {id="ForeverDungeonJournal",name="DungeonJournal",icon="INV_Misc_Book_09",slug="dungeonjournal",
             description="resources.companion.journal",
             command="FOREVERDUNGEONJOURNAL",ready=function()
                 local journal=_G.ForeverDungeonJournal_NS
                 return journal and journal.DB and type(journal.OpenBossPage)=="function"
             end,window="ForeverDungeonJournalFrame"},
            {id="WhatsTraining",name="What's Training?",icon="INV_Misc_Book_09",slug="whats-training",
             description="resources.companion.training",
             command="WHATSTRAINING",ready=function()
                 local training=_G.WhatsTrainingFloatingFrame
                 return training and type(training.SetProfessionView)=="function"
             end,window="WhatsTrainingFloatingFrame"},
        }
        local journal=CreateFrame("Frame",nil,currentPage,"BackdropTemplate")
        journal:SetPoint("TOPLEFT",24,M.toolbarTop-8)
        journal:SetSize(214,46+#resources*36+8)
        MakeBackdrop(journal,{.045,.04,.035,.82},EDGE)
        AddText(journal,"Resource journal",14,GOLD):SetPoint("TOPLEFT",14,-15)
        local page=CreateFrame("Frame",nil,currentPage,"BackdropTemplate")
        local mapWidth,mapHeight=432,236
        local paper=pageTheme:ReadingStyle("book")
        page:SetPoint("TOPLEFT",journal,"TOPRIGHT",10,0);page:SetSize(mapWidth,mapHeight)
        MakeBackdrop(page,paper.panel,paper.border)
        page:SetBackdropColor(unpack(paper.panel))
        AddResourceCompass(page,paper.ink)
        local title=AddText(page,"",17,paper.title)
        title:SetPoint("TOPLEFT",24,-24);title:SetWidth(mapWidth-128)
        title:SetJustifyH("LEFT");title:SetWordWrap(true)
        local objective=AddText(page,"Objective",11,paper.title)
        objective:SetPoint("TOPLEFT",title,"BOTTOMLEFT",0,-16)
        local body=AddText(page,"",12,paper.ink)
        body:SetPoint("TOPLEFT",objective,"BOTTOMLEFT",0,-7);body:SetWidth(mapWidth-48)
        body:SetJustifyH("LEFT");body:SetWordWrap(true)
        local url=CreateFrame("EditBox",nil,page,"InputBoxTemplate")
        url:SetPoint("TOPLEFT",body,"BOTTOMLEFT",3,-15);url:SetWidth(mapWidth-54)
        url:SetHeight(22);url:SetAutoFocus(false);url:SetFontObject("GameFontHighlightSmall")
        url:SetScript("OnEditFocusGained",function(self) self:HighlightText() end)
        url:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
        local copyHint=AddText(page,"Ctrl+C to copy the link",10,paper.ink)
        copyHint:SetPoint("TOPLEFT",url,"BOTTOMLEFT",0,-8)
        local companionPicker,copyLink,openAddon
        local entries,selected={},roadmapResource or (destination and destination.companions and #resources or 1)
        local companionIndex=1
        local status=AddText(page,"",11,paper.ink)
        status:SetPoint("TOPLEFT",body,"BOTTOMLEFT",0,-6);status:SetWidth(mapWidth-48);status:SetWordWrap(true)
        local function drawResource()
            local resource=resources[selected]
            local heading,description,link=resource[1],resource[2],resource[3]
            local isCompanion=selected==#resources
            companionPicker:SetShown(isCompanion);copyLink:SetShown(isCompanion)
            copyHint:ClearAllPoints()
            copyHint:SetPoint("TOPLEFT",isCompanion and copyLink or url,"BOTTOMLEFT",0,-8)
            status:SetShown(isCompanion);openAddon:Hide()
            url:ClearAllPoints()
            url:SetPoint("TOPLEFT",isCompanion and status or body,"BOTTOMLEFT",3,-15)
            if isCompanion then
                local companion=companions[companionIndex]
                heading,description,link=companion.name,companion.description,"https://www.curseforge.com/wow/addons/"..companion.slug
                local command=SlashCmdList and SlashCmdList[companion.command]
                local api=C_AddOns
                local loaded=type(command)=="function" or api and api.IsAddOnLoaded and api.IsAddOnLoaded(companion.id)
                local installed=loaded or api and api.GetAddOnInfo and api.GetAddOnInfo(companion.id)~=nil
                local install=loaded and "Installed and loaded" or installed and "Installed, not loaded" or "Not installed"
                local integration=loaded and companion.ready() and "Integration available" or "Integration unavailable"
                local translate=FC.Text
                status:SetText((translate and translate(FC,install) or install).."\n"..(translate and translate(FC,integration) or integration))
                openAddon:SetShown(type(command)=="function")
            end
            if selected==1 then
                local class,build=FC.GuideBrowser:GetContext()
                heading=build and build.title or class
                description="resources.build.body"
                link=FC.BuildPlanner:GetBuildEvidenceUrl(build,class)
            end
            objective:SetText(isCompanion and "Companion integration" or "Objective")
            objective:ClearAllPoints()
            objective:SetPoint("TOPLEFT",isCompanion and companionPicker or title,"BOTTOMLEFT",0,-9)
            page:SetHeight(isCompanion and 326 or mapHeight)
            if resource[4] and not isCompanion and title.SetMessage and body.SetMessage then
                title:SetMessage(heading,resource[4]);body:SetMessage(description,resource[4])
            else
                title:SetText(heading);body:SetText(description)
            end
            url:SetText(link or "")
            for index,entry in ipairs(entries) do
                local active=index==selected
                entry.selection:SetShown(active)
                entry.marker:SetText(active and "?" or "!")
                entry.label:SetTextColor(unpack(active and GOLD or TEXT))
            end
        end
        local options={}
        for i,companion in ipairs(companions) do
            options[i]={value=i,label=companion.name,icon="Interface\\Icons\\"..companion.icon}
        end
        companionPicker=FC:GuidePicker(page,24,-58,205,function(value)
            companionIndex=value;companionPicker:SetOptions(options,value);drawResource()
        end)
        companionPicker:SetOptions(options,companionIndex)
        copyLink=NewButton(page,"Copy Download Link",152)
        copyLink:SetPoint("TOPLEFT",url,"BOTTOMLEFT",0,-8)
        copyLink:SetScript("OnClick",function()if url.SetFocus then url:SetFocus() end;url:HighlightText()end)
        openAddon=NewButton(page,"Open Addon",102)
        openAddon:SetPoint("LEFT",copyLink,"RIGHT",8,0)
        openAddon:SetScript("OnClick",function()
            local companion=companions[companionIndex]
            OpenJourneyCompanion(function()
                if companion.open then return companion.open() end
                local command=SlashCmdList and SlashCmdList[companion.command]
                if type(command)~="function" then return end
                local window=_G[companion.window]
                if not window or not window:IsShown() then command("") end
                window=_G[companion.window]
                if window and window:IsShown() then return window end
            end,"Could not open the companion addon.")
        end)
        for index,resource in ipairs(resources) do
            local entry=CreateFrame("Button",nil,journal)
            entry:SetSize(198,32);entry:SetPoint("TOPLEFT",8,-46-(index-1)*36)
            entry:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight","ADD")
            entry.selection=entry:CreateTexture(nil,"BACKGROUND")
            entry.selection:SetAllPoints(entry)
            entry.selection:SetColorTexture(GOLD[1],GOLD[2],GOLD[3],.15)
            entry.marker=AddText(entry,"!",18,GOLD);entry.marker:SetPoint("LEFT",3,0)
            entry.label=AddText(entry,resource[1],11,TEXT);entry.label:SetPoint("LEFT",24,0)
            entry:SetScript("OnClick",function() selected=index;url:ClearFocus();drawResource() end)
            entries[index]=entry
        end
        currentPage.refreshLanguage=drawResource
        drawResource()
    end

    UpdateCharacterInfo()

end

-- Navigation: one row of tabs under the title, each as wide as its label.
local tabs = {
    { name = "Talents", label = "Talent Builds" },
    { name = "Learn", label = "Learn" },
    { name = "Scenarios", label = "Scenarios" },
    { name = "Rotation", label = "Optimization" },
    { name = "MyLogs", label = "My Logs" },
    { name = "Gear", label = "Gear" },
    { name = "Professions", label = "Professions" },
    { name = "Resources", label = "Resources" },
    { name = "Tutorial", label = "Tutorial" },
}

local function LayoutTabs()
    -- Both dashboard layouts use at least this logical width before UI scaling.
    local available=M.width-2*M.gutter-12
    local reserved=languageButton and languageButton:GetWidth()+10 or 0
    local width
    for size=13,11,-1 do
        width=2*(#tabs-1)
        for _,tab in ipairs(tabs) do
            local button=navButtons[tab.name]
            button:GetFontString():SetFont("Fonts\\FRIZQT__.TTF",size,"")
            if localization then localization:RefreshWidget(button) end
            Theme:FitButton(button,32,12)
            width=width+button:GetWidth()
        end
        if width<=available-reserved then break end
    end
    local previous, used, row = nil, 0, 0
    for _,tab in ipairs(tabs) do
        local button=navButtons[tab.name]
        local limit=available-(row==0 and reserved or 0)
        if previous and used+2+button:GetWidth()>limit then
            previous, used, row = nil, 0, row+1
        end
        button:ClearAllPoints()
        if previous then
            button:SetPoint("LEFT",previous,"RIGHT",2,0)
            used=used+2
        else
            button:SetPoint("TOPLEFT",header,"TOPLEFT",6,TAB_TOP-row*(M.tabHeight+2))
        end
        used=used+button:GetWidth()
        previous=button
    end
    header:SetHeight(M.headerHeight+row*(M.tabHeight+2))
end

for i, tab in ipairs(tabs) do
    local button = Theme:Tab(header, tab.label)
    button:SetScript("OnClick", function()
        ShowTab(tab.name)
    end)

    navButtons[tab.name] = button
    button.navigationIndex=i
end
LayoutTabs()
local journeyButton = Theme:Tab(header, "My Journey")
journeyButton:SetPoint("TOP", header, "TOP", 0, -13)
journeyButton:SetSize(150, 23)
journeyButton:GetFontString():SetFont("Fonts\\FRIZQT__.TTF", 15, "")
if localization then localization:RefreshWidget(journeyButton) end
journeyButton:SetScript("OnClick", function() ShowTab("Journey") end)
navButtons.Journey = journeyButton
local journeyEndCaps = {}
for _, side in ipairs({"Left", "Right"}) do
    local art = header:CreateTexture(nil, "ARTWORK", nil, 2)
    art:SetSize(45, 37)
    if side == "Left" then art:SetPoint("RIGHT", journeyButton, "LEFT", -2, 0)
    else art:SetPoint("LEFT", journeyButton, "RIGHT", 2, 0) end
    journeyEndCaps[side] = art
end

local function ActionBarEndCap(side)
    local bar = _G.MainActionBar or _G.MainMenuBar
    local caps = bar and bar.EndCaps
    local region = caps and caps[side .. "EndCap"] or _G["MainMenuBar" .. side .. "EndCap"]
    if region and region.GetTexture then return region end
    if region and region.GetRegions then
        for _, child in ipairs({region:GetRegions()}) do
            if child.GetTexture then return child end
        end
    end
end

StyleMyJourneyButton = function(selected)
    local alliance = Theme:IsAlliance()
    Theme:CopperSurface(journeyButton, selected and .94 or .76)
    journeyButton.copperSurface:SetTexture("Interface\\AddOns\\ForeverCoaching\\Media\\ClassicTheme\\" ..
        (alliance and "AlliancePatina.tga" or "CopperPatina.tga"))
    journeyButton:SetBackdropBorderColor(unpack(alliance and {.43,.63,.89,1} or {.77,.47,.23,1}))
    for side, art in pairs(journeyEndCaps) do
        local native = ActionBarEndCap(side)
        local atlas = native and native.GetAtlas and native:GetAtlas()
        local texture = native and native:GetTexture()
        if atlas and art.SetAtlas then
            art:SetAtlas(atlas)
        elseif texture then
            art:SetTexture(texture)
            if native.GetTexCoord then art:SetTexCoord(native:GetTexCoord()) end
        else
            local fallback = "ui-hud-actionbar-" .. (alliance and "gryphon-" or "wyvern-") .. side:lower()
            if art.SetAtlas and C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(fallback) then
                art:SetAtlas(fallback)
            else
                art:SetTexture("Interface\\MainMenuBar\\UI-MainMenuBar-EndCap-" .. (alliance and "Dwarf" or "Human"))
                if side == "Right" then art:SetTexCoord(1,0,0,1) else art:SetTexCoord(0,1,0,1) end
            end
        end
    end
end
StyleMyJourneyButton(false)

-- A language change re-translates labels; re-fit the tabs and rebuild the open page.
FC.languageListeners = FC.languageListeners or {}
table.insert(FC.languageListeners, function()
    LayoutTabs()
    UpdateCharacterInfo()
    if frame:IsShown() then
        if currentPage and currentPage.refreshLanguage then currentPage.refreshLanguage()
        else ShowTab(currentTab) end
    end
end)

-- Window controls
function FC:ToggleWindow()
    if frame:IsShown() then
        frame:Hide()
    else
        if not journeyCompanion and ForeverCoachingDB and ForeverCoachingDB.combatAnalysisReady then
            ShowTab("Rotation")
        end
        UpdateCharacterInfo()
        UpdateReviewText()
        frame:Show()
    end
end

function FC:OpenCombatReview()
    if FC.GuideBrowser then FC.GuideBrowser.class=nil;FC.GuideBrowser.buildID=nil end
    ShowTab("Rotation")
    UpdateReviewText()
    UpdateCharacterInfo()
    if FC.CombatReview then FC.CombatReview:MarkLatestViewed() end
    frame:Show()
end

function FC:OpenMyLogs(visit,notice)
    if visit then self.MyLogs:SelectDungeonReview(visit) end
    ShowTab("MyLogs")
    if self.myLogsView and notice then self.myLogsView.notice=notice;self.myLogsView.refresh() end
    frame:Show()
end

local myLogsReload=CreateFrame("Frame")
myLogsReload:RegisterEvent("PLAYER_ENTERING_WORLD")
myLogsReload:SetScript("OnEvent",function()
    if not FC.MyLogs then return end
    local requested,notice=FC.MyLogs:ConsumeReviewReload()
    if requested then FC:OpenMyLogs(nil,notice) end
end)

frame:SetScript("OnHide",function()
    if guidedTab then frame:Show();return end
    if FC.MyLogs then FC.MyLogs:CloseReview() end
    if FC.myLogsView then FC.myLogsView.notice=nil end
end)
frame:SetScript("OnShow", function()
    if journeyCompanion then
        local companion = journeyCompanion
        journeyCompanion = nil
        if companion:IsShown() then companion:Hide() end
    end
    UpdateCharacterInfo()
    UpdateReviewText()
    if currentTab=="MyLogs" and FC.myLogsView then
        FC.myLogsView.refresh()
    elseif currentTab == "Rotation" then
        if FC.CombatReview then FC.CombatReview:MarkLatestViewed() end
        if FC.HideCombatAnalysisNotice then FC:HideCombatAnalysisNotice() end
    end
end)
-- Initial setup: the dashboard opens on Talent Builds; a finished fight opens Combat Review.
UpdateCharacterInfo()
ShowTab("Talents")
frame:Hide()

local setupTutorial
-- Bump only when returning players should see setup again.
local setupTutorialRevision=2
local setupWidth,setupHeight=440,272
local tourWidth,tourHeight=388,176
local setupIconHeight,setupIconGap=35,3
local setupIconSpace=setupIconHeight+setupIconGap
local function markSetupSeen()
    ForeverCoachingDB=ForeverCoachingDB or {}
    ForeverCoachingDB.setupTutorialSeen=true
    ForeverCoachingDB.setupTutorialRevision=setupTutorialRevision
end
local function buildSetupTutorial()
    local overlay=CreateFrame("Frame",nil,frame)
    overlay:SetAllPoints(frame);overlay:SetFrameStrata("FULLSCREEN_DIALOG")
    overlay:EnableMouse(false);overlay:EnableMouseWheel(false);overlay:Hide()
    local shade=overlay:CreateTexture(nil,"BACKGROUND")
    shade:SetAllPoints(overlay);shade:SetColorTexture(0,0,0,.62)
    local window=CreateFrame("Frame","ForeverCoachingSetupTutorial",UIParent,"BackdropTemplate")
    window:SetFrameStrata("FULLSCREEN_DIALOG")
    window:SetFrameLevel(overlay:GetFrameLevel()+2)
    window:Hide()
    window.sharedFactionStyle=true
    local palette=Theme:ForFrame(window)
    local GOLD,MUTED={1,.72,.20},palette.MUTED
    window:SetSize(setupWidth,setupHeight)
    window:EnableMouse(true)
    MakeBackdrop(window,{.105,.075,.045,.97},{.62,.46,.25})
    window:SetClampedToScreen(true)
    window.overlay=overlay
    local close=CreateFrame("Button",nil,window,"UIPanelCloseButton")
    close:SetPoint("TOPRIGHT",window,"TOPRIGHT",-4,-4)
    window.closeButton=close
    local targetOutline=CreateFrame("Frame",nil,overlay,"BackdropTemplate")
    targetOutline:SetBackdrop({edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=2})
    targetOutline:SetBackdropBorderColor(1,.17,.12,1)
    local pointer={}
    for i=1,3 do
        local line=overlay:CreateLine(nil,"OVERLAY")
        line:SetColorTexture(1,.16,.12,1);line:SetThickness(3)
        pointer[i]=line
    end

    local icon=window:CreateTexture(nil,"ARTWORK")
    icon:SetTexture("Interface\\TutorialFrame\\UI-TUTORIAL-FRAME")
    -- Normal artwork from Blizzard's TutorialFrameAlertButton.
    icon:SetTexCoord(.7167969,.9414063,.0019531,.1386719)
    icon:SetSize(58,setupIconHeight)
    icon:SetPoint("BOTTOM",window,"TOP",0,setupIconGap)

    local titleBar=CreateFrame("Frame",nil,window)
    titleBar:SetPoint("TOPLEFT",window,"TOPLEFT",4,-4)
    titleBar:SetPoint("TOPRIGHT",window,"TOPRIGHT",-34,-4)
    titleBar:SetHeight(38)
    local title=AddText(titleBar,"Forever Coaching Setup",17,GOLD)
    title:SetPoint("LEFT",titleBar,"LEFT",12,-2)
    local rule=titleBar:CreateTexture(nil,"ARTWORK")
    rule:SetTexture("Interface\\Buttons\\WHITE8X8");rule:SetVertexColor(.70,.49,.27,.65)
    rule:SetPoint("BOTTOMLEFT",titleBar,"BOTTOMLEFT",10,-6);rule:SetPoint("BOTTOMRIGHT",titleBar,"BOTTOMRIGHT",8,-6);rule:SetHeight(1)
    local progress=AddText(window,"",11,MUTED)
    progress:SetPoint("TOPRIGHT",window,"TOPRIGHT",-40,-21)
    local heading=AddText(window,"",14,GOLD)
    heading:SetPoint("TOPLEFT",window,"TOPLEFT",18,-54)
    local body=AddText(window,"",12,TEXT)
    body:SetPoint("TOPLEFT",heading,"BOTTOMLEFT",0,-8)
    body:SetWidth(404)
    body:SetJustifyH("LEFT")
    body:SetWordWrap(true)
    local copyField=CreateFrame("EditBox",nil,window,"InputBoxTemplate")
    copyField:SetPoint("BOTTOMLEFT",window,"BOTTOMLEFT",22,94)
    copyField:SetWidth(392)
    copyField:SetHeight(22)
    copyField:SetAutoFocus(false)
    local copyValue=""
    copyField:SetScript("OnEditFocusGained",function(self) self:HighlightText() end)
    copyField:SetScript("OnTextChanged",function(self,userInput) if userInput then self:SetText(copyValue);self:HighlightText() end end)
    copyField:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    local action=NewButton(window,"Start logging manually",120)
    action:SetPoint("BOTTOMLEFT",window,"BOTTOMLEFT",18,50)
    local status=AddText(window,"",10,MUTED)
    status:SetPoint("BOTTOMLEFT",action,"TOPLEFT",0,5)
    status:SetWidth(404)
    status:SetJustifyH("LEFT")
    local nextButton=NewButton(window,"Next",64)
    nextButton:SetPoint("BOTTOMRIGHT",window,"BOTTOMRIGHT",-18,16)
    local back=NewButton(window,"Back",64)
    back:SetPoint("RIGHT",nextButton,"LEFT",-8,0)
    local skip=NewButton(window,"Skip tutorial",100)
    skip:SetPoint("BOTTOMLEFT",window,"BOTTOMLEFT",18,16)

    local steps={
        {"Guided tour","Start with Next Steps in My Journey. Select Next to tour the addon, or skip and return to Tutorial later."},
        {"My Journey and Journey Points",{"Complete milestones to earn Journey Points. Browse the categories to see your progress and the rewards.","journey.customization.tutorial"},tab="Journey"},
        {"Talent Builds","Pick a class, specialization, and activity. Select Use this build for talent-point guidance, or scroll down to browse its level-by-level route.",tab="Talents"},
        {"Learn","Choose your class and spec. Turn the pages to see when each harmful or utility spell is useful.",tab="Learn"},
        {"Scenarios","Choose a combat situation. Read the spell conditions and priorities. Follow a fixed order only when the guide specifies one.",tab="Scenarios"},
        {"Optimization","Choose a specialization and a dungeon or raid. Study a recorded boss example where available. Dungeons also offer Overall and Trash views.",tab="Rotation"},
        {"My Logs",{"my_logs.auto_review","After a raid boss kill, open Check latest review for the combat data WoW made available. Archon keeps the detailed uploaded report. Use Optimization to browse public raid examples.","Choose your run and encounter in My Logs. Compare with Optimization when a compatible example exists. Fight length, assignments, and group composition affect the numbers."},tab="MyLogs",setup=true},
        {"Optional: turn on combat logging","Click Start logging manually before your dungeon. If you already use Archon, select WoW: Forever, enable Auto Log, and make sure ArchonLogger is enabled in the WoW AddOns list.","https://www.archon.gg/download",tab="MyLogs",setup=true,logging=true},
        {"Optional: import the full review",{"Open your WoW Forever game folder, run Watch-MyLogs.cmd from the path below, and keep it open while you play.","my_logs.full_import"},"Interface\\AddOns\\ForeverCoaching\\Helpers\\Watch-MyLogs.cmd",tab="MyLogs",setup=true},
        {"Equipment and enchantments","Gear explains stat priorities for your level and spec. Next Steps flags missing enchants on eligible items. SimGearForever can help evaluate upgrades.",tab="Gear"},
        {"Professions",{"Use Rankings to compare professions by goal, Profession guide for leveling and trainers, and Preparation for consumables.","Select a learned profession in My Progress to see its skill, suggested recipes, and material requirements."},tab="Professions",destination={professionView="progress"}},
        {"Resources and Companion Addons","Open Companion Addons to check which integrations are available, copy an official download link, or open a supported addon.",tab="Resources",destination={companions=true}},
        {"Tutorial",{"Open the language selector to change ForeverCoaching's language. Untranslated guidance uses English, and game tooltips use your client language.","You're all set! Enjoy the journey, and we'll see you at the finish line!"},tab="Tutorial",language=true},
    }
    local step=1
    local visit=NewButton(window,"Open feature",118)
    visit:SetPoint("BOTTOMLEFT",window,"BOTTOMLEFT",18,46)
    visit:SetScript("OnClick",function()
        local page=steps[step]
        if page.language then FC:OpenLanguageMenu()
        elseif page.tab then ShowTab(page.tab,page.destination) end
    end)
    local function render(message)
        local page=steps[step]
        guidedTab=page.tab
        local target=guidedTab and navButtons[guidedTab]
        local compact=target and not page.setup
        frame:SetMovable(not target)
        window:ClearAllPoints()
        local height=(compact and tourHeight or setupHeight)+(page.tab and not page.setup and 28 or 0)
        if step==#steps then height=height+30 end
        window:SetSize(compact and tourWidth or setupWidth,height)
        body:SetWidth((compact and tourWidth or setupWidth)-36)
        if target then
            if currentTab~=guidedTab or page.destination then ShowTab(guidedTab,page.destination) end
            frame:Show()
            -- Keep the standalone window anchored to its own UIParent family.
            local x=target.GetCenter and target:GetCenter()
            local y=target.GetBottom and target:GetBottom()
            if x and y then
                local scale=target:GetEffectiveScale()/window:GetEffectiveScale()
                local progressPanel = currentPage and currentPage.journeyProgressPanel
                local top = progressPanel and progressPanel:GetBottom() or y - 28
                window:SetPoint("TOP",UIParent,"BOTTOMLEFT",x*scale,top*scale)
            else
                window:SetPoint("CENTER")
            end
            targetOutline:ClearAllPoints();targetOutline:SetAllPoints(target)
            pointer[1]:SetStartPoint("BOTTOM",target,0,-28);pointer[1]:SetEndPoint("BOTTOM",target,0,-2)
            for i=2,3 do
                pointer[i]:SetStartPoint("BOTTOM",target,0,-2)
                pointer[i]:SetEndPoint("BOTTOM",target,i==2 and -7 or 7,-11)
            end
        else
            window:SetPoint("CENTER",0,-setupIconSpace/2)
        end
        targetOutline:SetShown(target~=nil);icon:SetShown(not target)
        for _,line in ipairs(pointer) do line:SetShown(target~=nil) end
        local format=FC.Text and FC:Text("Step %d of %d") or "Step %d of %d"
        progress:SetText(string.format(format,step,#steps))
        heading:SetText(page[1])
        if type(page[2])=="table" then
            local paragraphs={}
            for i, paragraph in ipairs(page[2]) do paragraphs[i]=FC:Text(paragraph) end
            body:SetText(table.concat(paragraphs,"\n\n"))
        else body:SetText(page[2]) end
        local requiredHeight=body:GetStringHeight()+(page[3] and 195 or page.setup and 105 or 142)
        if requiredHeight>height then window:SetHeight(requiredHeight) end
        local logging=page.logging and FC.WarcraftLogs and FC.WarcraftLogs:GetLogging()
        copyField:ClearFocus()
        copyValue=page[3] or "";copyField:SetText(copyValue);copyField:SetShown(page[3]~=nil)
        status:SetText(message or (logging and "Combat logging is active." or page[3] and "Select the field and press Ctrl+C to copy." or ""))
        action:SetShown(page.logging==true and FC.WarcraftLogs~=nil and not logging)
        visit:SetShown(page.tab~=nil and not page.setup)
        back:SetShown(step>1)
        nextButton:SetText(step==#steps and "Done" or "Next");FitButton(nextButton,64)
    end
    window:SetScript("OnShow",function() step=1;render() end)
    window:SetScript("OnHide",function()
        guidedTab=nil
        frame:SetMovable(true)
        overlay:Hide()
    end)
    back:SetScript("OnClick",function() if step>1 then step=step-1;render() end end)
    local function finishTutorial()
        markSetupSeen()
        window:Hide()
    end
    skip:SetScript("OnClick",finishTutorial)
    close:SetScript("OnClick",finishTutorial)
    nextButton:SetScript("OnClick",function()
        if step==#steps then
            finishTutorial()
        else
            step=step+1;render()
        end
    end)
    action:SetScript("OnClick",function()
        if steps[step].logging and FC.WarcraftLogs then
            local ok,message=FC.WarcraftLogs:SetLogging(true)
            if ok then render() else render(message) end
        end
    end)
    return window
end

function FC:OpenSetupTutorial()
    if not setupTutorial then setupTutorial=buildSetupTutorial() end
    if setupTutorial:IsShown() then return end
    local width,height=UIParent:GetWidth(),UIParent:GetHeight()
    if width and height and width>40 and height>40 then
        setupTutorial:SetScale(math.min(1,(width-40)/setupWidth,(height-40)/(setupHeight+setupIconSpace)))
    end
    setupTutorial.overlay:Show();setupTutorial:Show()
end

function FC:BuildSetupTutorialPage(parent)
    AddSection(parent,"Tutorial","Replay the setup steps and learn how to use each tab.")
    local start=NewButton(parent,"Start guided tutorial",226)
    start:GetFontString():SetFont("Fonts\\FRIZQT__.TTF",15,"")
    if localization then localization:RefreshWidget(start) end
    start:SetHeight(34)
    start:SetPoint("TOPLEFT",parent,"TOPLEFT",M.pagePadding,M.toolbarTop)
    start:SetScript("OnClick",function() FC:OpenSetupTutorial() end)
end

local setupStartup=CreateFrame("Frame")
setupStartup:RegisterEvent("PLAYER_LOGIN")
setupStartup:SetScript("OnEvent",function(self)
    if ForeverCoachingDB and (tonumber(ForeverCoachingDB.setupTutorialRevision) or 0)>=setupTutorialRevision then
        self:UnregisterEvent("PLAYER_LOGIN")
        self:UnregisterEvent("PLAYER_REGEN_ENABLED")
    elseif InCombatLockdown and InCombatLockdown() then
        self:RegisterEvent("PLAYER_REGEN_ENABLED")
    else
        self:UnregisterEvent("PLAYER_LOGIN")
        self:UnregisterEvent("PLAYER_REGEN_ENABLED")
        FC:OpenSetupTutorial()
    end
end)

SLASH_FOREVERCOACHINGTUTORIAL1="/fctutorial"
SlashCmdList.FOREVERCOACHINGTUTORIAL=function() ShowTab("Tutorial");frame:Show() end

print("Forever Coaching: Dashboard ready")
