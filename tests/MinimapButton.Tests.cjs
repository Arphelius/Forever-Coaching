const fs = require('node:fs');
const path = require('node:path');
const os = require('node:os');

const local = path.resolve('tools/preview-runtime/node_modules/fengari');
const runtime = fs.existsSync(local) ? local : path.join(os.tmpdir(), 'fc-lua-test-runtime/node_modules/fengari');
const { lua, lauxlib, lualib, to_luastring, to_jsstring } = require(runtime);
const addon = fs.readFileSync('addons/ForeverCoaching/UI/MinimapButton.lua', 'utf8');
const harness = fs.readFileSync('tests/CombatReviewHarness.lua', 'utf8');

for (const mode of ['standalone', 'collector-first', 'addon-first', 'reload']) {
    const state = lauxlib.luaL_newstate();
    lualib.luaL_openlibs(state);
    function run(code) {
        if (lauxlib.luaL_dostring(state, to_luastring(code)) !== lua.LUA_OK) {
            throw new Error(mode + ': ' + to_jsstring(lua.lua_tostring(state, -1)));
        }
    }
    run(harness);
    run(`mode = "${mode}"
        ForeverCoachingDB.minimapAngle = mode == "reload" and -1 or nil
        local create = CreateFrame
        CreateFrame = function(...)
            local f = create(...)
            f.SetPoint = function(self, ...) self.point = {...} end
            f.ClearAllPoints = function(self) self.point = nil end
            f.SetHighlightTexture = function(self, texture)
                self.highlight = self:CreateTexture()
                self.highlight:SetTexture(texture)
            end
            f.GetHighlightTexture = function(self) return self.highlight end
            return f
        end
        Minimap = CreateFrame("Frame", "Minimap", UIParent)
        Minimap.GetCenter = function() return 100, 100 end
        GetCursorPosition = function() return 200, 100 end
        local function noop() end
        GameTooltip = { Hide = noop, Show = noop, SetOwner = noop, SetText = noop,
            AddLine = function(self, line) self.lastLine = line end }
        clicks = 0
        ForeverCoaching = { ToggleWindow = function() clicks = clicks + 1 end }
        if mode == "collector-first" then tray = CreateFrame("Frame", nil, UIParent) end
    `);
    run(addon);
    run(`local button = assert(ForeverCoachingMinimapButton)
        assert(button:GetParent() == Minimap and button.name:find("MinimapButton"))
        assert(button.icon.texture:find("ForeverCoachingIcon.tga", 1, true))
        button.scripts.OnEvent(button, "ADDON_LOADED", "ForeverCoaching")
        if mode == "reload" then
            assert(math.abs(button.point[5] - math.sin(-1) * 28) < 0.00001)
        end
        button.scripts.OnClick()
        assert(clicks == 1)
        button.scripts.OnEnter(button)
        assert(GameTooltip.lastLine:find("Left-drag", 1, true))
        if mode == "standalone" then
            button.scripts.OnDragStart(button)
            button.scripts.OnDragStop(button)
            assert(ForeverCoachingDB.minimapAngle == 0)
        else
            -- Model the published collector's scan of named Minimap children
            -- and its transfer of the original frame into the tray.
            tray = tray or CreateFrame("Frame", nil, UIParent)
            local count = 0
            local startDrag = button.scripts.OnDragStart
            startDrag(button)
            for _, child in ipairs(TestFrames) do
                if child:GetParent() == Minimap and child.name and child.name:find("MinimapButton") then
                    child:SetParent(tray)
                    child:SetPoint("CENTER", tray, "CENTER")
                    child:SetScript("OnDragStart", nil)
                    child:SetScript("OnDragStop", nil)
                    count = count + 1
                end
            end
            assert(count == 1)
            local point = button.point
            local savedAngle = ForeverCoachingDB.minimapAngle
            Minimap.scripts.OnSizeChanged(Minimap)
            button.scripts.OnUpdate()
            assert(button.point == point and not button.scripts.OnUpdate)
            assert(ForeverCoachingDB.minimapAngle == savedAngle and button:GetParent() == tray)
            button:Hide()
            Minimap.scripts.OnSizeChanged(Minimap)
            assert(not button:IsShown())
            button:Show()
            button.scripts.OnClick()
            assert(clicks == 2)
            button.scripts.OnEnter(button)
            assert(GameTooltip.lastLine:find("Click to open", 1, true))
        end
    `);
    lua.lua_close(state);
}
console.log('PASS: standalone button, collector load orders and saved position after reload.');
