-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

-- Options.lua with the mod options API: what the page lists, and that Reset to defaults changes the page and not the
-- saved values, so Apply saves and Cancel discards. Run tests/run-tests.ps1.
local T = dofile(((arg[0]:gsub("\\", "/"):match("^(.*)/[^/]+$")) or ".") .. "/stubs.lua")(arg)
local check = T.check

getKeyName = function(k) return "key " .. tostring(k) end
getText = function(key, ...) return "text of " .. key end

-- PZAPI.ModOptions stub: options keep their saved values. page lists what the options page shows, in order.
local saved, page, resetButton = {}, {}, {}
PZAPI = { ModOptions = { load = function(self) end } }
function PZAPI.ModOptions:create(modOptionsID, name)
    local o = {}
    local function add(id, option)
        saved[id] = option
        page[#page + 1] = id
        return option
    end
    function o:addKeyBind(id, name, key, tooltip)
        return add(id, { name = name, key = key, defaultkey = key, tooltip = tooltip,
            getValue = function(self) return self.key end })
    end
    function o:addComboBox(id, _, tooltip)
        local option = { selected = 1, items = {}, tooltip = tooltip }
        function option:addItem(name, isSelected)
            self.items[#self.items + 1] = name
            if isSelected then self.selected = #self.items end
        end
        function option:getValue() return self.selected end
        return add(id, option)
    end
    function o:addTickBox(id, _, value, tooltip)
        return add(id, { value = value, tooltip = tooltip, getValue = function(self) return self.value end })
    end
    function o:addDescription(text) page[#page + 1] = text end
    function o:addButton(id, _, tooltip, onclick)
        page[#page + 1] = id
        resetButton = { tooltip = tooltip, onclick = onclick }
    end
    return o
end

require "ItemStatsExpanded/Options"
local O = ItemStatsExpanded.Options
local TICKS = { "AlwaysMelee", "AlwaysFirearm", "AlwaysFood", "AlwaysVanillaNumbers" }

-- The page
check("page: help right under Units, reset button last", table.concat(page, ",") ==
    "ShowKey,HideBonusKey,Units,UI_ItemStatsExpanded_Units_help,AlwaysMelee,AlwaysFirearm,AlwaysFood,"
    .. "AlwaysVanillaNumbers,ResetDefaults")
check("Units: no tooltip, which the game never shows", saved.Units.tooltip == nil)
check("key binds and tick boxes keep their tooltips", saved.ShowKey.tooltip ~= nil and saved.HideBonusKey.tooltip ~= nil
    and saved.AlwaysMelee.tooltip ~= nil)
check("key binds are named with their text: the page can't change one named with a translation key",
    saved.ShowKey.name == "text of UI_ItemStatsExpanded_ShowKey"
    and saved.HideBonusKey.name == "text of UI_ItemStatsExpanded_HideBonusKey")
check("reset button has a tooltip", resetButton.tooltip == "UI_ItemStatsExpanded_ResetDefaults_tooltip")
check("defaults: feet, nothing always shown", O.units() == "ft" and not O.sectionVisible("Melee"))

check("reset with the page not built: no error", pcall(resetButton.onclick, nil, {}))

-- The options screen. gameOptions has an entry for each combo box and tick box, but none for key binds, as in vanilla:
-- MainOptions saves those from the page's keyCode, and Cancel leaves them alone.
GameOption = {}
function GameOption:new(name, control) return setmetatable({ name = name, control = control }, { __index = self }) end

local function each(gameOptions, method)
    for _, entry in ipairs(gameOptions.options) do if entry[method] then entry[method](entry) end end
end

local function buildPage()
    local gameOptions = { options = {}, changed = false }
    function gameOptions:add(entry) entry.gameOptions = self; self.options[#self.options + 1] = entry end
    function gameOptions:onChange(option) self.changed = true end
    for _, id in ipairs({ "ShowKey", "HideBonusKey" }) do
        saved[id].element = { keyCode = saved[id].key, defaultKeyCode = saved[id].defaultkey,
            btn = { title = getKeyName(saved[id].key), setTitle = function(self, title) self.title = title end } }
    end
    local combo = { selected = saved.Units.selected }
    saved.Units.element = combo
    gameOptions:add({ toUI = function() combo.selected = saved.Units.selected end,
        apply = function() saved.Units.selected = combo.selected end })
    for _, id in ipairs(TICKS) do
        local box = { selected = { saved[id].value } }
        function box:setSelected(i, v) self.selected[i] = v end
        saved[id].element = box
        gameOptions:add({ toUI = function() box:setSelected(1, saved[id].value) end,
            apply = function() saved[id].value = box.selected[1] end })
    end
    MainOptions = { instance = { gameOptions = gameOptions } }
    return gameOptions
end

local function apply(gameOptions)
    each(gameOptions, "apply")
    gameOptions.changed = false
    for _, id in ipairs({ "ShowKey", "HideBonusKey" }) do saved[id].key = saved[id].element.keyCode end
    each(gameOptions, "toUI")
end

local function cancelAndReopen(gameOptions)
    each(gameOptions, "restoreOriginalValue")
    gameOptions.changed = false
    each(gameOptions, "toUI")
end

local function setSaved(showKey, hideKey, units, ticks)
    saved.ShowKey.key, saved.HideBonusKey.key, saved.Units.selected = showKey, hideKey, units
    for _, id in ipairs(TICKS) do saved[id].value = ticks end
end
local function savedIs(showKey, hideKey, units, ticks)
    for _, id in ipairs(TICKS) do if saved[id].value ~= ticks then return false end end
    return saved.ShowKey.key == showKey and saved.HideBonusKey.key == hideKey and saved.Units.selected == units
end
local function pageIs(showKey, hideKey, units, ticks)
    for _, id in ipairs(TICKS) do if saved[id].element.selected[1] ~= ticks then return false end end
    for id, key in pairs({ ShowKey = showKey, HideBonusKey = hideKey }) do
        local e = saved[id].element
        if e.keyCode ~= key or e.btn.title ~= getKeyName(key) then return false end
    end
    return saved.Units.element.selected == units
end

setSaved(30, 31, 2, true)
local gameOptions = buildPage()
saved.ShowKey.element.ctrl = true
local entries = #gameOptions.options
resetButton.onclick(nil, {}) -- ISButton calls onclick(target, button, ...); the mod sets no target
check("reset: every control back to its default", pageIs(42, 56, 1, false))
check("reset: a Ctrl set with the key is cleared", not saved.ShowKey.element.ctrl)
check("reset: Apply turned on", gameOptions.changed)
check("reset: saved values unchanged until applied", savedIs(30, 31, 2, true))
check("reset: the mod still uses the saved units", O.units() == "m")

cancelAndReopen(gameOptions)
check("cancel: the page shows the saved values again, keys included", pageIs(30, 31, 2, true))
apply(gameOptions)
check("cancel, then a later Apply: the saved values stay", savedIs(30, 31, 2, true))

resetButton.onclick(nil, {})
apply(gameOptions)
check("apply: the defaults are saved", savedIs(42, 56, 1, false))
check("apply: the page keeps the defaults", pageIs(42, 56, 1, false))
check("apply: the mod uses the defaults", O.units() == "ft" and not O.sectionVisible("Food"))
check("resetting twice adds one entry to the page", #gameOptions.options == entries + 1)

-- A page built again (new Options screen) gets its own entry.
setSaved(30, 31, 2, true)
gameOptions = buildPage()
resetButton.onclick(nil, {})
cancelAndReopen(gameOptions)
check("rebuilt page: cancel restores the keys too", pageIs(30, 31, 2, true))

T.done()
