-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

--[[
    Per-player options (Options > Mods), saved on each player's machine in ModOptions.ini:
    - Show key (default Left Shift): hold to show the extra stats.
    - Hide bonuses key (default Left Alt): hold to show the stats without your skill bonuses. It shows the stats
      too, so you don't have to hold both keys.
    - Units for lengths: feet or meters.
    - For each kind of stat, whether it shows without holding a key.
    - Reset to defaults: a button that puts every option above back to its default on the page. Like any other change
      there, it is only kept once the player applies it.
]]

require "ItemStatsExpanded/Core"
local ISE = ItemStatsExpanded

local O = {}
ISE.Options = O

local OPTIONS_ID = "ItemStatsExpanded"
local KEY_LSHIFT = (Keyboard and Keyboard.KEY_LSHIFT) or 42
local KEY_LMENU = (Keyboard and Keyboard.KEY_LMENU) or 56

local UNITS_FEET, UNITS_METERS = 1, 2 -- positions in the Units combo box
local UNITS_DEFAULT = UNITS_FEET
local ALWAYS_DEFAULT = false

O.SECTIONS = { "Melee", "Firearm", "Food", "VanillaNumbers" }

local opts = {}

-- Shows a key on the page, without saving it. Mod options save no modifier (Shift, Ctrl, Alt), so it clears them.
local function setPageKey(option, keyCode)
    local e = option.element
    if not e then return end
    e.keyCode = keyCode
    e.shift, e.ctrl, e.alt = nil, nil, nil
    e.btn:setTitle(getKeyName(keyCode))
end

-- Puts the saved keys back on the page, for a player who leaves without applying.
local function restorePageKeys()
    for _, option in ipairs({ opts.showKey, opts.hideBonusKey }) do
        local saved = tonumber(option:getValue()) or 0
        if option.element and option.element.keyCode ~= saved then setPageKey(option, saved) end
    end
end

-- The game's own record of what the page has to save or undo has no entry for mod key binds (build 27379912): Cancel
-- leaves a changed key on the page, and the next Apply saves it. This adds an entry that undoes ours.
local keysEntry
local function watchPageKeys(gameOptions)
    if keysEntry and keysEntry.gameOptions == gameOptions then return end
    keysEntry = GameOption:new(OPTIONS_ID .. ".Keys", {})
    keysEntry.toUI = restorePageKeys
    keysEntry.restoreOriginalValue = restorePageKeys
    keysEntry.apply = function() end -- PZAPI.ModOptions:save() reads the keys from the page itself
    gameOptions:add(keysEntry)
end

-- The Reset to defaults button. It changes the page's controls, not the saved values, so the page's Apply saves the
-- defaults and Cancel drops them. Controls only exist (option.element) while the page is built.
local function resetToDefaults()
    for _, option in ipairs({ opts.showKey, opts.hideBonusKey }) do
        setPageKey(option, option.defaultkey)
    end
    if opts.units.element then opts.units.element.selected = UNITS_DEFAULT end
    for _, option in pairs(opts.always) do
        if option.element then option.element:setSelected(1, ALWAYS_DEFAULT) end
    end
    -- None of these changes turns Apply on when made from Lua, so tell the page.
    local gameOptions = MainOptions and MainOptions.instance and MainOptions.instance.gameOptions
    if gameOptions then
        watchPageKeys(gameOptions)
        gameOptions:onChange(keysEntry)
    end
end

-- The options page never shows a combo box's tooltip (a vanilla bug), so the help for Units is a description line
-- below it. Key binds and tick boxes do show theirs.
-- Key binds are named with their text, not its translation key: the page finds the key bind to change by comparing the
-- name given here with the translated label, so with a translation key, pressing a key is a Lua error and Clear does
-- nothing (a vanilla bug, build 27379912). The page translates the name again, which leaves the text as it is.
if PZAPI and PZAPI.ModOptions then
    local options = PZAPI.ModOptions:create(OPTIONS_ID, "UI_ItemStatsExpanded_Options")
    opts.showKey = options:addKeyBind("ShowKey", getText("UI_ItemStatsExpanded_ShowKey"), KEY_LSHIFT,
        "UI_ItemStatsExpanded_ShowKey_tooltip")
    opts.hideBonusKey = options:addKeyBind("HideBonusKey", getText("UI_ItemStatsExpanded_HideBonusKey"), KEY_LMENU,
        "UI_ItemStatsExpanded_HideBonusKey_tooltip")
    opts.units = options:addComboBox("Units", "UI_ItemStatsExpanded_Units")
    opts.units:addItem("UI_ItemStatsExpanded_Feet", UNITS_DEFAULT == UNITS_FEET)
    opts.units:addItem("UI_ItemStatsExpanded_Meters", UNITS_DEFAULT == UNITS_METERS)
    options:addDescription("UI_ItemStatsExpanded_Units_help")
    opts.always = {}
    for _, s in ipairs(O.SECTIONS) do
        opts.always[s] = options:addTickBox("Always" .. s, "UI_ItemStatsExpanded_Always" .. s, ALWAYS_DEFAULT,
            "UI_ItemStatsExpanded_Always_tooltip")
    end
    options:addButton("ResetDefaults", "UI_ItemStatsExpanded_ResetDefaults",
        "UI_ItemStatsExpanded_ResetDefaults_tooltip", resetToDefaults)

    -- The game reads ModOptions.ini when it builds its Options screen. Read it again once every mod has
    -- registered its options, so saved values apply before that screen is opened.
    Events.OnGameStart.Add(function()
        pcall(PZAPI.ModOptions.load, PZAPI.ModOptions)
    end)
end

local function key(option, default)
    local v = option and tonumber(option:getValue())
    if not v then return default end
    return v
end

local function down(k)
    return k and k > 0 and isKeyDown and isKeyDown(k)
end

-- "ft" or "m".
function O.units()
    if opts.units and opts.units:getValue() == UNITS_METERS then return "m" end
    return "ft"
end

function O.hideBonusHeld()
    return down(key(opts.hideBonusKey, KEY_LMENU)) and true or false
end

function O.showHeld()
    return (down(key(opts.showKey, KEY_LSHIFT)) or O.hideBonusHeld()) and true or false
end

-- Whether a section ("Melee", "Firearm", "Food", "VanillaNumbers") shows right now.
function O.sectionVisible(section)
    if O.showHeld() then return true end
    local t = opts.always and opts.always[section]
    return t and t:getValue() and true or false
end

-- Skill bonuses show unless the hide-bonuses key is held.
function O.showBonuses()
    return not O.hideBonusHeld()
end

return O
