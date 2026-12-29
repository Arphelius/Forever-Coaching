-- Exercise the production milestone code with a simulated WoW checkbox.
local file=assert(io.open("addons/ForeverCoaching/ForeverCoaching.lua","r"))
local source=file:read("*a")
file:close()
assert(loadstring and loadstring(source) or load(source))
local function block(first,last)
    local a=assert(source:find(first,1,true),first)
    local b=assert(source:find(last,a+1,true),last)
    return source:sub(a,b-1)
end
local chunk=[[
local FC,ForeverCoachingDB,guid={},{},'main'
local function UnitGUID() return guid end
local function JourneyCapstone() end
local function QuizRecords() return {} end
local function AnnounceJourneyMilestone() end
]]..block('local journeyMilestones =','local toast, toastStarted')
..block('local journeyDungeonGoals =','SLASH_FOREVERCOACHINGTOAST1')
..block('local function MilestoneRecord','function FC:CheckJourneyRecipeMilestone')
..block('local function JourneyPointTotals','local function OpenNextStepsWindow')
..[[
local function goals(category)
]]..block('if category == "Dungeon reviews" then','return journeyGoals[category]')..[[
end
local function render(i)
    local goal=goals("Dungeon reviews")[i]
    local cb={}
    function cb:SetEnabled(v) self.enabled=v end
    function cb:SetChecked(v) self.checked=v end
    function cb:GetChecked() return self.checked end
    function cb:Show() end
    function cb:SetScript(_,fn) self.click=fn end
    local level,completed,row,manualKey=60,goal[4]=="Reached",{gearCheck=cb},goal.reviewKey
    local function redrawMilestones() end
]]..block('local checkbox = row.gearCheck','row[4]:SetPoint("LEFT", checkbox')..[[
    return cb
end
local function points() return JourneyPointTotals(60,{}) end
local base=points()
for i,n in ipairs({25,60,200}) do
    local cb=render(i)
    assert(cb.enabled and not cb.checked)
    cb.checked=true; cb:click()
    cb=render(i)
    assert(cb.enabled and cb.checked and points()==base+n)
    guid='alt';assert(not render(i).checked and points()==base)
    guid='main';cb.checked=false;cb:click()
    assert(points()==base and not render(i).checked)
end
local cb=render(2)
cb.checked=true;cb:click()
FC:RecordJourneyDungeonReview({journeyImproved=true},true)
cb=render(2)
assert(not cb.enabled and cb.checked and points()==base+60)
assert(not GearMilestones() and not render(1).checked and not render(3).checked)
print('Dungeon review checkbox tests passed')
]]
assert((loadstring or load)(chunk))()
