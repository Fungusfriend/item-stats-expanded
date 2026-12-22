-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

-- Changing the mod's two keys in Options > Mods, on the game's own options page: MainOptions, ModOptions, GameOption,
-- ISSetKeybindDialog, and ISDuplicateKeybindDialog run from the game's install (never copied into this repo), with
-- the Java side stubbed. Needs the game's media/lua path as arg[2], and is skipped without it. ModOptions.ini is a
-- list of lines here, and nothing is drawn. Run tests/run-tests.ps1.
local gameLua = arg[2]
if not gameLua or gameLua == "" then
    print("skipped: needs the game's Lua")
    os.exit(0)
end
local T = dofile(((arg[0]:gsub("\\", "/"):match("^(.*)/[^/]+$")) or ".") .. "/stubs.lua")(arg)
local check = T.check
package.path = package.path .. ";" .. gameLua .. "/client/?.lua;" .. gameLua .. "/shared/?.lua"

-- Stubs ---------------------------------------------------------------------
-- An object whose every method does nothing.
local function stub() return setmetatable({}, { __index = function() return function() end end }) end

-- Like Translator.getText (build 27379912): a key gives its text, anything else comes back unchanged.
local texts = {}
do
    local f = assert(io.open(T.root .. "/shared/Translate/EN/UI.json", "rb"))
    for k, v in f:read("*a"):gmatch('"([%w_]+)"%s*:%s*"(.-)"%s*,?%s*\n') do texts[k] = v end
    f:close()
end
getText = function(key, ...) return texts[key] or key end

isDebugEnabled = function() return false end
isTable = function(t) return type(t) == "table" end
getISUIStackTrace = function() return "" end
getSoundManager = stub
getJoypadAimingAxisX = function() return 0 end
updateJoypadFocus = function() end
DebugType = setmetatable({}, { __index = stub })
LogSeverity = {}
JoypadState = {}
GameKeyboard = { setDoLuaKeyPressed = function() end }
Keyboard = { KEY_LSHIFT = 42, KEY_RSHIFT = 54, KEY_LCONTROL = 29, KEY_RCONTROL = 157, KEY_LMENU = 56, KEY_RMENU = 184,
    initKeyNames = function() end, isKeyDown = function(k) return isKeyDown(k) end }
Mouse = { BTN_OFFSET = 10000 }
UIFont = { Small = "Small", Medium = "Medium", Large = "Large", NewSmall = "NewSmall" }
string.contains = function(s, part) return s:find(part, 1, true) ~= nil end
string.trim = function(s) return s:match("^%s*(.-)%s*$") end
string.split = function(s) return { s } end -- only used on text without the separator
local texture = { getWidth = function() return 10 end, getHeight = function() return 10 end,
    getWidthOrig = function() return 10 end, getHeightOrig = function() return 10 end }
getTexture = function() return texture end
local color = { getR = function() return 1 end, getG = function() return 1 end, getB = function() return 1 end }
local core = setmetatable({
    getScreenWidth = function() return 1920 end, getScreenHeight = function() return 1080 end,
    getOptionFontSizeReal = function() return 1 end, getOptionTooltipFont = function() return "Small" end,
    getGoodHighlitedColor = function() return color end, getBadHighlitedColor = function() return color end,
}, { __index = function() return function() end end })
getCore = function() return core end
getTextManager = function()
    return {
        getFontHeight = function() return 15 end,
        getFontFromEnum = function() return { getLineHeight = function() return 15 end } end,
        MeasureStringX = function(_, _, s) return #tostring(s) * 6 end,
        MeasureStringY = function() return 15 end,
        MeasureFont = function() return 15 end,
    }
end
UITransition = { new = function()
    return { setFadeIn = function() end, update = function() end, fraction = function() return 0 end }
end }
getKeyName = function(code)
    if type(code) ~= "number" then error("getKeyName: not a number") end
    return code == 0 and "NONE" or "key " .. code
end
UIManager = stub()
UIElement = { new = function()
    return setmetatable({}, { __index = function(_, name)
        if name:find("^[gG]et") then return function() return 0 end end
        return function() end
    end })
end }

-- Files, as lists of lines.
local function file()
    local f = { content = {} }
    function f:writer()
        f.content = {}
        return { write = function(_, s) table.insert(f.content, (s:gsub("\r\n$", ""))) end, close = function() end }
    end
    function f:lines() return f.content end
    return f
end
GameFile = { MOD_OPTIONS = file(), KEYS_B42 = file() }
iter = function(list) return ipairs(list) end

for _, name in ipairs({ "ISUI/Gamepad/ISControllerTestPanel", "ISUI/Gamepad/ISControllerBindingsEditorPanel",
        "ISUI/ISVolumeControl", "gamepadBinding", "defines", "ISUI/ISTextEntryBox",
        "TimedActions/ISTimedActionQueue" }) do
    package.preload[name] = function() return true end
end
require "ISUI/ISPanel"
require "ISUI/ISPanelJoypad"
ISTextEntryBox = ISPanel
require "ISUI/ISScrollBar"
require "ISUI/ISLabel"
require "ISUI/ISButton"
ISRichTextPanel = ISPanel:derive("ISRichTextPanel")
function ISRichTextPanel:setText(text) self.text = text end
function ISRichTextPanel:paginate() end
require "ISUI/ISToolTip"
require "ISUI/ISTickBox"
require "ISUI/ISComboBox"
require "ISUI/ISModalDialog"
require "RadioCom/ISUIRadio/ISSliderPanel"
require "ISUI/ISSetKeybindDialog"
require "ISUI/ISDuplicateKeybindDialog"
require "PZAPI/ModOptions"
require "OptionScreens/MainOptions"
MainScreen = { instance = { bottomPanel = stub() } }

-- The options screen ---------------------------------------------------------
require "ItemStatsExpanded/Options"
local O = ItemStatsExpanded.Options
local ours = PZAPI.ModOptions:getOptions("ItemStatsExpanded")
local show, hide = ours:getOption("ShowKey"), ours:getOption("HideBonusKey")
-- Another mod's key bind, named with a translation key.
texts.UI_Test_Key = "Test key"
local byKey = PZAPI.ModOptions:create("Test", "Test"):addKeyBind("Key", "UI_Test_Key", 30)

-- MainOptions:create without the game's own pages.
MainOptions.loadKeys = function() end
local screen
local function open()
    MainOptions.keyText = {}
    screen = MainOptions:new(0, 0, 1200, 600)
    screen:initialise()
    MainOptions.instance = screen
    screen.keyButtonWidth = 100
    screen.tabs = ISPanel:new(0, 0, 1200, 500)
    screen.tabs:initialise()
    screen.tabs.tabHeight = 20
    function screen.tabs:addView() end
    screen:addModOptionsPanel()
    screen:toUI()
end
local function apply() screen:apply(false) end

local function openDialog(option)
    MainOptions.onKeyBindingBtnPress(screen, option.element.btn, 0, 0)
    return MainOptions.setKeybindDialog
end
-- Clicks the key's button, then presses a key.
local function press(option, key) openDialog(option):onKeyRelease(key) end
local function pageIs(option, key)
    return option.element.keyCode == key and option.element.btn:getTitle() == getKeyName(key)
end
local function fileHas(line)
    for _, l in ipairs(GameFile.MOD_OPTIONS.content) do if l == line then return true end end
    return false
end
local function held(fn, key)
    T.keysDown = { [key] = true }
    local r = fn()
    T.keysDown = {}
    return r
end

-- The vanilla bug this works around. If these fail after a game update, the game may have fixed it.
open()
local ok, err = pcall(press, byKey, 40)
check("vanilla: a key bind named with a translation key can't be changed", not ok
    and tostring(err):find("keyBinded", 1, true) ~= nil and byKey.element.keyCode == 30)
openDialog(byKey):onClear()
check("vanilla: nor cleared", byKey.element.keyCode == 30)

-- The mod's keys
open()
check("page: the keys' names are translated", show.element.txt:getName() == "Show item stats (hold)"
    and hide.element.txt:getName() == "Show stats without skill bonuses (hold)")
check("page: the default keys", pageIs(show, 42) and pageIs(hide, 56))
for _, k in ipairs({ { "Show key", show, 40 }, { "Hide bonuses key", hide, 41 } }) do
    local name, option, key = k[1], k[2], k[3]
    screen.gameOptions.changed = false
    check(name .. ": pressing a key raises no error", pcall(press, option, key))
    check(name .. ": the page shows it, and Apply turns on", pageIs(option, key) and screen.gameOptions.changed)
end
check("not applied: the mod still uses the old keys", held(O.showHeld, 42) and not held(O.showHeld, 40)
    and held(O.hideBonusHeld, 56) and not held(O.hideBonusHeld, 41))
apply()
check("applied: the mod uses the new keys", held(O.showHeld, 40) and not held(O.showHeld, 42)
    and held(O.hideBonusHeld, 41) and not held(O.hideBonusHeld, 56))
check("applied: saved under the option ids", fileHas("keybind|ItemStatsExpanded|ShowKey|40")
    and fileHas("keybind|ItemStatsExpanded|HideBonusKey|41"))

-- The saved lines don't hold the key's name, so ModOptions.ini from before this fix still applies.
GameFile.MOD_OPTIONS.content = { "keybind|ItemStatsExpanded|ShowKey|44", "keybind|ItemStatsExpanded|HideBonusKey|45" }
open()
check("ModOptions.ini read by id", pageIs(show, 44) and pageIs(hide, 45) and held(O.showHeld, 44))

-- The dialog's Default and Clear buttons
openDialog(show):onDefault()
check("Default: back to Left Shift", pageIs(show, 42))
openDialog(hide):onClear()
check("Clear: no key", pageIs(hide, 0))
apply()
check("Clear, applied: no key hides the bonuses", not held(O.hideBonusHeld, 0) and not held(O.hideBonusHeld, 45)
    and held(O.showHeld, 42))

-- A key the other key bind has: the game asks, and Clear takes it from the other one.
press(show, 40)
press(hide, 41)
local duplicate
local new = ISDuplicateKeybindDialog.new
ISDuplicateKeybindDialog.new = function(...) duplicate = new(...); return duplicate end
press(hide, 40)
check("taken key: the game asks first", duplicate ~= nil and pageIs(show, 40) and pageIs(hide, 41))
if duplicate then duplicate:onClear() end
check("taken key, Clear: moved to the other key bind", pageIs(show, 0) and pageIs(hide, 40))

-- Reset to defaults, after the keys were changed on the page and applied
apply()
local reset = ours:getOption("ResetDefaults")
reset.onclick(nil, reset.element)
check("reset: the default keys on the page", pageIs(show, 42) and pageIs(hide, 56))
press(show, 46)
apply()
check("reset, then a key press and Apply: that key is saved", show:getValue() == 46 and hide:getValue() == 56)

T.done()
