-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

--[[
    Per-player options (Options > Mods), saved on each player's machine in ModOptions.ini:
    - Show key (default Left Shift): hold to show the extra stats.
    - Hide bonuses key (default Left Alt): hold to show the stats without your skill bonuses. It shows the stats
      too, so you don't have to hold both keys.
    - Units for lengths: feet or meters.
    - For each kind of stat, whether it shows without holding a key.
]]

require "ItemStatsExpanded/Core"
local ISE = ItemStatsExpanded

local O = {}
ISE.Options = O

local OPTIONS_ID = "ItemStatsExpanded"
local KEY_LSHIFT = (Keyboard and Keyboard.KEY_LSHIFT) or 42
local KEY_LMENU = (Keyboard and Keyboard.KEY_LMENU) or 56

O.SECTIONS = { "Melee", "Firearm", "Food", "VanillaNumbers" }

local opts = {}

if PZAPI and PZAPI.ModOptions then
    local options = PZAPI.ModOptions:create(OPTIONS_ID, "UI_ItemStatsExpanded_Options")
    opts.showKey = options:addKeyBind("ShowKey", "UI_ItemStatsExpanded_ShowKey", KEY_LSHIFT,
        "UI_ItemStatsExpanded_ShowKey_tooltip")
    opts.hideBonusKey = options:addKeyBind("HideBonusKey", "UI_ItemStatsExpanded_HideBonusKey", KEY_LMENU,
        "UI_ItemStatsExpanded_HideBonusKey_tooltip")
    opts.units = options:addComboBox("Units", "UI_ItemStatsExpanded_Units", "UI_ItemStatsExpanded_Units_tooltip")
    opts.units:addItem("UI_ItemStatsExpanded_Feet", true)
    opts.units:addItem("UI_ItemStatsExpanded_Meters", false)
    opts.always = {}
    for _, s in ipairs(O.SECTIONS) do
        opts.always[s] = options:addTickBox("Always" .. s, "UI_ItemStatsExpanded_Always" .. s, false,
            "UI_ItemStatsExpanded_Always_tooltip")
    end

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
    if opts.units and opts.units:getValue() == 2 then return "m" end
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
