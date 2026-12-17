local FC=ForeverCoaching
local Theme=FC.ClassicTheme
local window
local tabs={{"overview","coach.overview"},{"professions","Professions"},
    {"completed","coach.completed"},{"hidden","journey.hidden.title"}}
local sections={
    {"roadmap.section.today",{daily=true,outdoor=true,training=true,preparation=true}},
    {"roadmap.section.week",{weekly=true,raid=true,pvp=true}},
    {"roadmap.section.equipment",{equipment=true}},
    {"roadmap.section.quests",{questline=true,access=true,reputation=true}},
    {"roadmap.section.long",{}},
    {"coach.optional",{}},
}
local icons={outdoor="INV_Misc_Map_01",raid="INV_Misc_Head_Dragon_01",pvp="Ability_DualWield",
    weekly="INV_Scroll_03",daily="INV_Misc_Coin_16",equipment="INV_Chest_Chain_05",
    questline="INV_Misc_Book_09",reputation="INV_Misc_Ribbon_01",riding="Ability_Mount_RidingHorse"}
local white="Interface\\Buttons\\WHITE8X8"

local function display(widget,key,values)
    if values and widget.SetMessage then widget:SetMessage(key,values)
    else widget:SetText(key or "") end
end

local function screen()
    return math.max(1,UIParent:GetWidth()),math.max(1,UIParent:GetHeight())
end

local function fitWindow(frame)
    local w,h=screen()
    if frame.SetScale then frame:SetScale(math.min(1,math.max(1,w-12)/frame:GetWidth(),math.max(1,h-12)/frame:GetHeight())) end
end

local function saveWindow(frame)
    if not ForeverCoachingDB or not frame.GetCenter then return end
    local x,y=frame:GetCenter()
    if not x or not y then return end
    local localScale=frame.GetScale and frame:GetScale() or 1
    local w,h=screen()
    ForeverCoachingDB.nextStepsWindow={w=frame:GetWidth(),h=frame:GetHeight(),x=x*localScale/w,y=y*localScale/h}
end

local function createWindow()
    local frame=CreateFrame("Frame","ForeverCoachingNextSteps",UIParent,"BackdropTemplate")
    frame:Hide()
    local theme=Theme:ForFrame(frame)
    local metal=theme:Palette({.72,.47,.25,1},{.45,.65,.88,1})
    local paper=theme:Palette({.13,.076,.044,1},{.075,.115,.18,1})
    local gold=theme:Palette({1,.79,.42,1},{.75,.88,1,1})
    local ink={.96,.91,.82,1}
    local advisor=FC.CharacterAdvisor
    local tab="overview"
    local saved=ForeverCoachingDB and ForeverCoachingDB.nextStepsWindow or {}
    frame:SetSize(math.max(520,math.min(1200,tonumber(saved.w) or 800)),
        math.max(390,math.min(950,tonumber(saved.h) or 645)))
    fitWindow(frame)
    local w,h=screen()
    local scale=frame.GetScale and frame:GetScale() or 1
    local x,y=tonumber(saved.x) or .5,tonumber(saved.y) or .5
    local halfW,halfH=frame:GetWidth()*scale/2,frame:GetHeight()*scale/2
    frame:SetPoint("CENTER",UIParent,"BOTTOMLEFT",
        math.max(halfW,math.min(w-halfW,x*w))/scale,
        math.max(halfH,math.min(h-halfH,y*h))/scale)
    if frame.SetClampedToScreen then frame:SetClampedToScreen(true) end
    frame:SetFrameStrata("DIALOG")
    frame:SetBackdrop({bgFile=white,edgeFile=white,edgeSize=2})
    frame:SetBackdropColor(unpack(paper));frame:SetBackdropBorderColor(unpack(metal))
    if frame.SetMovable then frame:SetMovable(true) end
    if frame.SetResizable then frame:SetResizable(true) end
    if frame.SetResizeBounds then frame:SetResizeBounds(520,390,1200,950)
    elseif frame.SetMinResize and frame.SetMaxResize then frame:SetMinResize(520,390);frame:SetMaxResize(1200,950) end
    if UISpecialFrames then table.insert(UISpecialFrames,"ForeverCoachingNextSteps") end

    local function label(parent,key,template,color)
        local text=parent:CreateFontString(nil,"OVERLAY",template or "GameFontHighlight")
        if FC.Localization then FC.Localization:Bind(text) end
        text:SetJustifyH("LEFT");text:SetWordWrap(true)
        text:SetTextColor(unpack(color or ink));text:SetText(key or "")
        return text
    end
    local function button(parent,key,minimum)
        local control=theme:NewButton(parent,key,minimum)
        if FC.Localization then FC.Localization:Bind(control) end
        control:SetText(key)
        return control
    end
    local header=CreateFrame("Frame",nil,frame)
    header:SetPoint("TOPLEFT",2,-2);header:SetPoint("TOPRIGHT",-2,-2);header:SetHeight(99)
    Theme:CopperSurface(header,.8,99)
    header:EnableMouse(true)
    if header.RegisterForDrag and frame.StartMoving then
        header:RegisterForDrag("LeftButton")
        header:SetScript("OnDragStart",function() frame:StartMoving() end)
        header:SetScript("OnDragStop",function() frame:StopMovingOrSizing();saveWindow(frame) end)
    end
    local emblem=header:CreateTexture(nil,"ARTWORK")
    emblem:SetPoint("TOPLEFT",17,-16);emblem:SetSize(44,44)
    emblem:SetTexture("Interface\\Icons\\INV_Misc_Map_01")
    local title=label(header,"coach.title","GameFontNormalLarge",gold)
    title:SetPoint("TOPLEFT",74,-14)
    local identity=label(header,nil,"GameFontHighlight")
    identity:SetPoint("TOPLEFT",title,"BOTTOMLEFT",0,-6)
    local stage=label(header,nil,"GameFontHighlightSmall",gold)
    stage:SetPoint("TOPLEFT",74,-64);stage:SetPoint("RIGHT",header,"RIGHT",-15,0)
    local close=CreateFrame("Button",nil,header,"UIPanelCloseButton")
    close:SetPoint("TOPRIGHT",-3,-3)
    close:SetScript("OnClick",function() frame:Hide();if frame.returnToJourney then frame.returnToJourney() end end)
    local grip=CreateFrame("Button",nil,frame)
    grip:SetPoint("BOTTOMRIGHT",-1,1);grip:SetSize(20,20)
    local gripArt=grip:CreateTexture(nil,"ARTWORK")
    gripArt:SetAllPoints();gripArt:SetTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    grip:SetScript("OnMouseDown",function(_,mouse) if mouse=="LeftButton" and frame.StartSizing then frame:StartSizing("BOTTOMRIGHT") end end)
    grip:SetScript("OnMouseUp",function() if frame.StopMovingOrSizing then frame:StopMovingOrSizing();fitWindow(frame);saveWindow(frame) end end)

    local scroll=CreateFrame("ScrollFrame",nil,frame)
    scroll:SetPoint("TOPLEFT",16,-141);scroll:SetPoint("BOTTOMRIGHT",-29,22)
    if scroll.SetClipsChildren then scroll:SetClipsChildren(true) end
    local canvas=CreateFrame("Frame",nil,scroll)
    canvas:SetSize(470,1);scroll:SetScrollChild(canvas);theme:ScrollBar(frame,scroll)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel",function(_,delta)
        scroll:SetVerticalScroll(math.max(0,math.min(scroll:GetVerticalScrollRange(),scroll:GetVerticalScroll()-delta*56)))
    end)
    local refresh, render
    local tabButtons={}
    for i, entry in ipairs(tabs) do
        local key=entry[1]
        local control=theme:Tab(frame,entry[2])
        if FC.Localization then FC.Localization:Bind(control) end
        control:SetText(entry[2])
        control:SetPoint("TOPLEFT",16+(i-1)*122,-103);control:SetSize(118,30)
        control:SetScript("OnClick",function() tab=key;refresh(true) end)
        tabButtons[key]=control
    end
    local focusOptions={}
    for _, name in ipairs(FC.ProgressionSystems and FC.ProgressionSystems.focusNames or {}) do
        focusOptions[#focusOptions+1]={value=name,label="roadmap.focus."..name}
    end
    local focus
    if #focusOptions>0 then
        focus=FC:GuidePicker(header,0,0,129,function(value) advisor:SetProgressionFocus(value);refresh(true) end)
        focus:ClearAllPoints();focus:SetPoint("TOPRIGHT",-43,-14)
        identity:SetPoint("RIGHT",focus,"LEFT",-8,0)
    end

    local model, cards, headings = nil, {}, {}
    local function makeCard()
        local card=CreateFrame("Frame",nil,canvas,"BackdropTemplate")
        card:SetBackdrop({bgFile=white,edgeFile=white,edgeSize=1})
        local image=card:CreateTexture(nil,"ARTWORK")
        local eyebrow=label(card,nil,"GameFontHighlightSmall",gold)
        local name=label(card,nil,"GameFontNormalLarge",gold)
        local detail=label(card,nil,"GameFontHighlight")
        local bar=card:CreateTexture(nil,"ARTWORK")
        bar:SetHeight(4);bar:SetColorTexture(unpack(gold))
        return {frame=card,image=image,eyebrow=eyebrow,name=name,detail=detail,bar=bar,controls={}}
    end
    local function navigate(goal) if frame.navigate then frame.navigate(goal,frame) end end
    local function cardArt(goal)
        if goal.art then return goal.art,goal.artCoords end
        local dungeon=goal.id and goal.id:match("^daily%-reals:(.+)$")
        if dungeon and FC.GetJournalDungeonEntry then
            for _, entry in ipairs(FC.SupportedDungeons or {}) do
                if entry.key==dungeon then
                    local _,art,coords=FC:GetJournalDungeonEntry(entry)
                    return art,coords
                end
            end
        end
        local raid=goal.destination and goal.destination.raid
        if not raid then return end
        local target=raid:gsub("^raid:",""):gsub("[^%a]","")
        local journal=_G.ForeverDungeonJournal_NS
        for _, entry in ipairs(journal and journal.RAIDS or {}) do
            if entry.art and entry.page and entry.page:lower():gsub("[^%a]","")==target then return entry.art end
        end
    end
    local function drawCard(row,goal,isHero,width,offset)
        local card=row.frame
        card:ClearAllPoints();card:SetPoint("TOPLEFT",canvas,"TOPLEFT",0,-offset)
        card:SetWidth(width)
        card:SetBackdropColor(unpack(isHero and theme:Palette({.26,.15,.075,.99},{.12,.22,.33,.99}) or paper))
        card:SetBackdropBorderColor(unpack(isHero and gold or metal));card:Show()
        local art,coords=cardArt(goal)
        local imageWidth=art and (isHero and 146 or 110) or (isHero and 54 or 42)
        local imageHeight=art and math.floor(imageWidth*.56) or imageWidth
        row.image:ClearAllPoints();row.image:SetPoint("TOPLEFT",12,-12)
        if art and FC.SetJournalArtwork then FC:SetJournalArtwork(row.image,art,coords,imageWidth,imageHeight)
        else
            row.image:SetSize(imageWidth,imageHeight);row.image:SetTexCoord(.07,.93,.07,.93)
            row.image:SetTexture(goal[5] or "Interface\\Icons\\"..(icons[goal.roadmapLane] or "INV_Misc_Map_01"))
        end
        local left=imageWidth+26
        local available=width-left-12
        local top=12
        row.eyebrow:ClearAllPoints()
        local tag=isHero and "roadmap.start" or goal.optional and "coach.optional_goal" or nil
        row.eyebrow:SetShown(tag~=nil)
        if tag then
            row.eyebrow:SetPoint("TOPLEFT",left,-top);row.eyebrow:SetWidth(available);row.eyebrow:SetText(tag)
            top=top+row.eyebrow:GetStringHeight()+4
        end
        row.name:ClearAllPoints();row.name:SetPoint("TOPLEFT",left,-top);row.name:SetWidth(available)
        display(row.name,goal[1],goal.titleValues)
        top=top+row.name:GetStringHeight()+7
        row.detail:ClearAllPoints();row.detail:SetPoint("TOPLEFT",left,-top);row.detail:SetWidth(available)
        local reason=goal.roadmapBody
        local body=reason and FC.Localization and FC.Localization:Message(reason,goal.roadmapValues or {})
            or FC:Text(goal[2] or "")
        if goal.detailValues and not reason and FC.Localization then body=FC.Localization:Message(goal[2],goal.detailValues) end
        if goal.hint then body=body.."\n"..FC:Text(goal.hint) end
        if goal.questList and #goal.questList>0 then body=body.."\n"..table.concat(goal.questList,"\n") end
        if goal.gearItems and #goal.gearItems>0 then body=body.."\n"..table.concat(goal.gearItems,", ") end
        if FC.Localization then
            for _, objective in ipairs(goal.activityReasons or {}) do
                body=body.."\n"..FC.Localization:Message(objective.key,objective.values)
            end
            if goal.preparation and #goal.preparation>0 then
                body=body.."\n\n"..FC:Text("roadmap.activity.prepare")
                for _, step in ipairs(goal.preparation) do
                    body=body.."\n"..FC.Localization:Message(step.pickup and "roadmap.activity.pickup.at"
                        or "roadmap.activity.pickup",step)
                end
            end
        end
        row.detail:SetText(body)
        top=math.max(top+row.detail:GetStringHeight()+10, imageHeight+20)
        row.bar:SetShown(goal.progress~=nil)
        if goal.progress then
            row.bar:ClearAllPoints();row.bar:SetPoint("TOPLEFT",left,-top)
            row.bar:SetWidth(math.max(1,available*math.max(0,math.min(1,goal.progress))));top=top+12
        end
        local actions={}
        local function add(key,click) actions[#actions+1]={key,click} end
        if goal.destination then
            add(goal.button or "coach.open",function() navigate(goal) end)
            local to=goal.destination
            if to.dungeon then
                if goal.quest and to.journalName then add("View Quest",function() navigate({destination={tab="DungeonJournal",journalName=to.journalName,quest=goal.quest}}) end) end
                add("Compare Gear",function() navigate({destination={tab="Gear",simGear="dungeons"}}) end)
                add("Study Fights",function() navigate({destination={tab="Rotation",dungeon=to.dungeon}}) end)
                add("Review Run",function() navigate({destination={tab="MyLogs",dungeon=to.dungeon}}) end)
            end
            if goal.source then
                add("Sources",function() navigate({destination={tab="Resources",
                    roadmapSource={goal.source.title,"roadmap.source.raids.body",goal.source.url}}}) end)
            end
            local state=advisor:RoadmapState()
            local pinned=state and state.pins[goal.id]
            local pin=goal.optional and (pinned and "roadmap.drop_goal" or "roadmap.accept_goal")
                or (pinned and "roadmap.unpin" or "roadmap.pin")
            add(pin,function() advisor:ToggleRoadmapPin(goal.id);refresh(false) end)
            if goal.dailyReward then add(goal.dailyChecked and "roadmap.undo_claim" or "roadmap.claim",
                function() advisor:ToggleDailyReward(goal.id);refresh(false) end) end
            add("journey.hidden.hide",function() advisor:HideRecommendation(goal);refresh(false) end)
        elseif goal.restore then
            add("journey.hidden.restore",function() advisor:RestoreRecommendation(goal.restore);refresh(false) end)
        elseif goal.restoreAll then
            add("journey.hidden.restore_all",function() advisor:RestoreRecommendation();refresh(true) end)
        end
        local x=12
        for i, entry in ipairs(actions) do
            local control=row.controls[i] or button(card,entry[1],74)
            row.controls[i]=control
            control:SetText(entry[1]);Theme:FitButton(control,74,16)
            if x+control:GetWidth()>width-12 and x>12 then x=12;top=top+29 end
            control:ClearAllPoints();control:SetPoint("TOPLEFT",x,-top)
            control:SetScript("OnClick",entry[2]);control:Show()
            x=x+control:GetWidth()+5
        end
        for i=#actions+1,#row.controls do row.controls[i]:Hide() end
        card:SetHeight(top+(#actions>0 and 34 or 1))
        return card:GetHeight()+10
    end

    render=function(reset)
        if not model then return end
        local offset,cardsUsed,headingsUsed=0,0,0
        local width=frame:GetWidth()-45
        canvas:SetWidth(width)
        for _, block in ipairs(model) do
            if block.heading then
                headingsUsed=headingsUsed+1
                local caption=headings[headingsUsed] or label(canvas,nil,"GameFontNormalLarge",gold)
                headings[headingsUsed]=caption
                caption:SetText(block.heading);caption:ClearAllPoints();caption:SetPoint("TOPLEFT",2,-offset)
                caption:SetWidth(width-4);caption:Show()
                offset=offset+caption:GetStringHeight()+11
            end
            for _, goal in ipairs(block.rows) do
                cardsUsed=cardsUsed+1
                local row=cards[cardsUsed] or makeCard()
                cards[cardsUsed]=row
                offset=offset+drawCard(row,goal,block.hero,width,offset)
            end
        end
        for i=cardsUsed+1,#cards do cards[i].frame:Hide() end
        for i=headingsUsed+1,#headings do headings[i]:Hide() end
        canvas:SetHeight(math.max(1,offset))
        scroll:SetVerticalScroll(reset and 0 or math.min(scroll:GetVerticalScroll(),scroll:GetVerticalScrollRange()))
    end

    refresh=function(reset)
        if not frame:IsShown() then return end
        local level=UnitLevel("player") or 1
        local class=UnitClass("player")
        local name=UnitName("player")
        local character=FC.GetCharacterInfo and FC:GetCharacterInfo()
        if character then name,class=character.name or name,character.className or class end
        local coach=FC.EncounterCoach
        local context=coach and coach.GetCombatContext and coach:GetCombatContext()
        display(identity,"coach.identity",{name=name or "",level=level,class=class or "",spec=context and context.spec or FC:Text("coach.spec_unknown")})
        if focus then focus:SetOptions(focusOptions,advisor:GetProgressionFocus()) end
        for key, control in pairs(tabButtons) do Theme:SelectTab(control,key==tab) end
        local goals,progression,completion
        if tab=="overview" then goals,progression,completion=FC:GetNextStepsRoadmap(level,context) end
        stage:SetText(progression or (level>=60 and "roadmap.stage.endgame" or level>=50 and "roadmap.stage.pre_raid"
            or level>=20 and "roadmap.stage.middle" or "roadmap.stage.early"))
        model={}
        local function section(heading,rows,hero)
            if #rows>0 then model[#model+1]={heading=heading,rows=rows,hero=hero} end
        end
        if tab=="overview" then
            local buckets,primary={},nil
            for _, goal in ipairs(goals) do
                if not primary and not goal.dailyChecked and goal.roadmapPrimaryEligible then
                    primary=goal
                else
                    local index=goal.optional and #sections or #sections-1
                    if not goal.optional then
                        for i, category in ipairs(sections) do
                            if category[2][goal.roadmapLane] then index=i;break end
                        end
                    end
                    buckets[index]=buckets[index] or {}
                    table.insert(buckets[index],goal)
                end
            end
            if primary then section(nil,{primary},true)
            elseif completion==true and #goals==0 then section(nil,{{"coach.complete","coach.complete.body"}},true)
            else section(nil,{{"coach.unknown","roadmap.no_verified_next"}},true) end
            for i, category in ipairs(sections) do section(category[1],buckets[i] or {}) end
        elseif tab=="professions" then
            local visible,hidden={},advisor:HiddenRecommendations() or {}
            for _, goal in ipairs(advisor:GetProfessionActions(level,context,FC.ReadProfessions(true))) do
                if not hidden[goal.id] then visible[#visible+1]=goal end
            end
            section("Professions",#visible>0 and visible or {{"coach.no_professions"}})
        elseif tab=="completed" then
            local today,earlier={},{}
            for _, entry in ipairs(advisor:RoadmapHistory()) do
                local bucket=entry.today and today or earlier
                bucket[#bucket+1]={entry.label,entry.manual and "roadmap.history.manual" or "roadmap.history.verified"}
            end
            section("coach.history.today",today)
            section("roadmap.section.history",earlier)
            if #model==0 then section(nil,{{"coach.no_history"}}) end
        else
            local rows={}
            for id, item in pairs(advisor:HiddenRecommendations() or {}) do
                rows[#rows+1]={item.title,item.group,nil,nil,item.icon,titleValues=item.titleValues,
                    art=item.art,artCoords=item.artCoords,restore=id}
            end
            table.sort(rows,function(a,b) if a[1]~=b[1] then return a[1]<b[1] end return a.restore<b.restore end)
            if #rows>0 then table.insert(rows,1,{"journey.hidden.title",restoreAll=true})
            else rows[1]={"journey.hidden.empty"} end
            section(nil,rows)
        end
        render(reset)
    end

    local pending,resetTimer,lastRaidRequest,subscribedAPI
    local function queueRefresh()
        if pending or not frame:IsShown() then return end
        if InCombatLockdown and InCombatLockdown() then return end
        if not (C_Timer and C_Timer.After) then refresh(false);return end
        pending=true
        C_Timer.After(0,function() pending=false;refresh(false) end)
    end
    local function watchSimGear()
        local api=_G.SimGearForeverAPI
        if api and api.dungeonEvaluationVersion==1 and api~=subscribedAPI
            and type(api.RegisterDungeonEvaluationCallback)=="function"
            and pcall(api.RegisterDungeonEvaluationCallback,queueRefresh) then subscribedAPI=api end
    end
    local function scheduleReset()
        local seconds=advisor:SecondsUntilRoadmapReset()
        if not resetTimer and seconds and C_Timer and C_Timer.NewTimer then
            resetTimer=C_Timer.NewTimer(seconds+2,function()
                resetTimer=nil
                if frame:IsShown() then queueRefresh();scheduleReset() end
            end)
        end
    end
    frame:SetScript("OnSizeChanged",function() if frame:IsShown() then render(false) end end)
    frame:SetScript("OnEvent",function(_,event)
        if event=="ADDON_LOADED" then watchSimGear() end
        if event=="DISPLAY_SIZE_CHANGED" or event=="UI_SCALE_CHANGED" then fitWindow(frame) end
        queueRefresh()
    end)
    local events={"PLAYER_LEVEL_UP","PLAYER_REGEN_ENABLED","DISPLAY_SIZE_CHANGED","UI_SCALE_CHANGED"}
    for _, event in ipairs(advisor.events or {}) do events[#events+1]=event end
    frame:SetScript("OnShow",function()
        fitWindow(frame)
        for _, event in ipairs(events) do pcall(frame.RegisterEvent,frame,event) end
        watchSimGear();scheduleReset();refresh(false)
        if RequestRaidInfo and (UnitLevel("player") or 1)>=60 then
            local now=GetTime()
            if not lastRaidRequest or now-lastRaidRequest>=30 then lastRaidRequest=now;pcall(RequestRaidInfo) end
        end
    end)
    frame:SetScript("OnHide",function()
        for _, event in ipairs(events) do pcall(frame.UnregisterEvent,frame,event) end
        if resetTimer then resetTimer:Cancel();resetTimer=nil end
        saveWindow(frame)
    end)
    FC.languageListeners=FC.languageListeners or {}
    table.insert(FC.languageListeners,queueRefresh)
    frame.Refresh=refresh
    return frame
end

function FC:OpenNextSteps(navigate,returnToJourney)
    if not window then window=createWindow();self.NextStepsWindow=window end
    window.navigate=navigate or window.navigate
    window.returnToJourney=returnToJourney or window.returnToJourney
    if window:IsShown() then window.Refresh(false) else window:Show() end
    return window
end
