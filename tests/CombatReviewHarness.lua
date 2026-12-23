-- Minimal UI/event model for review flow tests; this does not render WoW UI.
TestFrames = {}
local methods = {}
local noop = function() end
local meta = { __index = function(_, key)
    if methods[key] then return methods[key] end
    if key:match('^Set') or key:match('^Get') or key:match('^Register')
        or key:match('^Enable') or key:match('^Start') or key:match('^Stop') or key:match('^Clear') then return noop end
end }
function CreateFrame(frameType, name, parent, template)
    local frame = setmetatable({ frameType=frameType, name=name, parent=parent, hidden=false, scripts={}, events={} }, meta)
    if TestLazyQuizCaptions and frameType == 'Button' and template == 'BackdropTemplate' and parent == ForeverCoachingJourneyQuiz then
        frame.GetFontString = function(self) return self.fontString end
        frame.SetFontString = function(self, label) self.fontString = label end
        frame.SetText = function(self, value)
            methods.SetText(self, value)
            if value ~= '' or self.fontString then methods.GetFontString(self):SetText(value) end
        end
    end
    TestFrames[#TestFrames+1] = frame
    if name then _G[name]=frame end
    return frame
end
function methods:RegisterEvent(event) self.events[event]=true end
function methods:SetScript(event, fn) self.scripts[event]=fn end
function methods:GetScript(event) return self.scripts[event] end
function methods:HookScript(event, fn) local old=self.scripts[event]; self.scripts[event]=old and function(...) old(...); fn(...) end or fn end
function methods:SetParent(parent) self.parent=parent end
function methods:GetParent() return self.parent end
function methods:GetFontString() self.fontString=self.fontString or CreateFrame("FontString",nil,self); return self.fontString end
function methods:UnregisterEvent(event) self.events[event]=nil end
function methods:IsShown()
    return not self.hidden and (not self.parent or self.parent:IsShown())
end
methods.IsVisible = methods.IsShown
function methods:Show()
    local wasShown=self:IsShown(); self.hidden=false
    if not wasShown and self.scripts.OnShow then self.scripts.OnShow(self) end
end
function methods:Hide()
    local wasShown=self:IsShown();self.hidden=true
    if wasShown and self.scripts.OnHide then self.scripts.OnHide(self) end
end
function methods:SetShown(value) if value then self:Show() else self:Hide() end end
function methods:CreateFontString() return CreateFrame('FontString',nil,self) end
function methods:CreateTexture() return CreateFrame('Texture',nil,self) end
function methods:CreateLine() return CreateFrame('Line',nil,self) end
function methods:CreateAnimationGroup() return CreateFrame('AnimationGroup',nil,self) end
function methods:CreateAnimation() return CreateFrame('Animation',nil,self) end
function methods:Play() self.playing=true;self.plays=(self.plays or 0)+1 end
function methods:SetAlpha(value)self.alpha=value end
function methods:Stop() self.playing=false end
function methods:IsPlaying() return self.playing==true end
function methods:SetTexture(texture) self.texture=texture end
function methods:GetTexture() return self.texture end
function methods:GetWidth() return self.width or 40 end
function methods:GetHeight() return self.height or 40 end
function methods:GetSize() return self:GetWidth(),self:GetHeight() end
function methods:GetTop() return 80 end
function methods:GetEffectiveScale() return 1 end
function methods:GetFrameStrata() return 'MEDIUM' end
function methods:GetFrameLevel() return 10 end
function methods:SetText(text) self.text=text end
function methods:GetText() return self.text end
function methods:HighlightText() self.highlighted=true end
function methods:SetHeight(height) self.height=height end
function methods:SetSize(width,height) self.width=width;self.height=height end
function methods:GetStringHeight() return 30 end
UIParent=CreateFrame('Frame','UIParent')
UIParent:SetSize(1920,1080)
UnitName=function() return 'Fixture' end
GetRealmName=function() return 'TestRealm' end
UnitLevel=function() return 2 end
UnitClass=function() return 'Shaman','SHAMAN' end
UnitGUID=function() return 'target-fixture' end
GetTime=function() return TestNow or 10 end
time=function() return 1000 end
issecretvalue=function() return false end
C_Spell={ GetSpellInfo=function() return {name='Lightning Bolt'} end }
TestTimers={}
C_Timer={After=function(_,fn) TestTimers[#TestTimers+1]=fn end}
ForeverCoachingDB={reviews={},settings={showCombatAnalysisNotice=false}}

-- Exercise the local addon hyperlink path without sending a chat message.
TestChatFilters={}
ChatFrameUtil={AddMessageEventFilter=function(event,callback)TestChatFilters[event]=callback end}
EventRegistry={RegisterCallback=function(_,event,callback,owner)
 if event=='SetItemRef' then TestClickChatLink=function(link)callback(owner,link)end end
end}
