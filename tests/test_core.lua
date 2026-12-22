-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

-- Core.lua: precision tiers, sandbox offsets, number formatting, ranges, bars, units, and food rot speed.
-- Run tests/run-tests.ps1.
local T = dofile(((arg[0]:gsub("\\", "/"):match("^(.*)/[^/]+$")) or ".") .. "/stubs.lua")(arg)
local check, near = T.check, T.near
require "ItemStatsExpanded/Core"
require "ItemStatsExpanded/Formulas_TIS"
local ISE = ItemStatsExpanded
local TIER = ISE.TIER

-- tierFor
local t = { 1, 3, 5, 8 }
check("level 0: hidden", ISE.tierFor(0, t, 0) == TIER.HIDDEN)
check("level 1: bar", ISE.tierFor(1, t, 0) == TIER.BAR)
check("level 4: coarse", ISE.tierFor(4, t, 0) == TIER.COARSE)
check("level 5: fine", ISE.tierFor(5, t, 0) == TIER.FINE)
check("level 8: exact", ISE.tierFor(8, t, 0) == TIER.EXACT)
check("offset +2: level 4 is only bar", ISE.tierFor(4, t, 2) == TIER.BAR)
check("offset -1: level 0 is bar", ISE.tierFor(0, t, -1) == TIER.BAR)
check("nil exact: never exact", ISE.tierFor(10, { 1, 2, 3, nil }, 0) == TIER.FINE)
check("text stat at 0: exact", ISE.tierFor(0, { nil, nil, nil, 0 }, 0) == TIER.EXACT)
check("no thresholds: hidden", ISE.tierFor(10, nil, 0) == TIER.HIDDEN)
check("cappedTier", ISE.cappedTier(TIER.EXACT, TIER.FINE) == TIER.FINE and ISE.cappedTier(TIER.BAR, TIER.FINE) == TIER.BAR)

-- Sandbox values and offsets
check("sandbox default when unset", ISE.sandbox("PoisonAddedCooking") == 9)
SandboxVars.ItemStatsExpanded.GlobalOffset = 1
SandboxVars.ItemStatsExpanded.MeleeOffset = 2
check("offset adds global and category", ISE.offset("Melee") == 3)
check("offset of a category left at default", ISE.offset("Food") == 1)
SandboxVars.ItemStatsExpanded.EnableFood = false
check("sandbox false is kept, not replaced by the default", ISE.sandbox("EnableFood") == false)
SandboxVars.ItemStatsExpanded = {}

-- niceStep / decimalsFor
check("niceStep(0.3) = 0.5", near(ISE.niceStep(0.3), 0.5))
check("niceStep(1) = 1", near(ISE.niceStep(1), 1))
check("niceStep(1000) = 1000", near(ISE.niceStep(1000), 1000))
check("niceStep(2.2) = 2.5", near(ISE.niceStep(2.2), 2.5))
check("niceStep(7) = 10", near(ISE.niceStep(7), 10))
check("niceStep(0.012) = 0.02", near(ISE.niceStep(0.012), 0.02))
check("decimalsFor(2.5) = 1", ISE.decimalsFor(2.5) == 1)
check("decimalsFor(0.25) = 2", ISE.decimalsFor(0.25) == 2)
check("decimalsFor(50) = 0", ISE.decimalsFor(50) == 0)

-- formatNumber
check("formatNumber(1.25, 1) = 1.3", ISE.formatNumber(1.25, 1) == "1.3")
check("formatNumber(2.0, 2) drops zeros", ISE.formatNumber(2.0, 2) == "2")
check("formatNumber(-0.04, 1) = 0", ISE.formatNumber(-0.04, 1) == "0")
check("formatNumber(-1.5, 0) = -2", ISE.formatNumber(-1.5, 0) == "-2")
check("formatNumber(12.345, 2) = 12.35", ISE.formatNumber(12.345, 2) == "12.35")

-- bucket / formatValue
local lo, hi = ISE.bucket(1.37, 0.25)
check("bucket(1.37, 0.25) = 1.25..1.5", near(lo, 1.25) and near(hi, 1.5))
lo, hi = ISE.bucket(-3, 2)
check("bucket of a negative value", near(lo, -4) and near(hi, -2))
local spec = { min = 0, max = 5, decimals = 2, suffix = " ft" }
check("bar tier shows no number", ISE.formatValue(1.37, TIER.BAR, spec) == nil)
check("coarse: range of width 1", ISE.formatValue(1.37, TIER.COARSE, spec) == "1 to 2 ft")
check("fine: range of width 0.25", ISE.formatValue(1.37, TIER.FINE, spec) == "1.25 to 1.5 ft")
check("exact", ISE.formatValue(1.37, TIER.EXACT, spec) == "1.37 ft")
check("custom range text", ISE.formatValue(1.37, TIER.COARSE,
    { min = 0, max = 5, rangeFmt = function(a, b) return a .. "-" .. b end }) == "1-2")
check("formatValue nil value", ISE.formatValue(nil, TIER.EXACT, spec) == nil)
check("the value is inside its coarse range", (function()
    for _, v in ipairs({ 0.1, 0.99, 1, 3.3, 4.999 }) do
        local s = ISE.formatValue(v, TIER.COARSE, { min = 0, max = 5 })
        local a, b = s:match("^([%d.]+) to ([%d.]+)$")
        if not (tonumber(a) <= v and v < tonumber(b)) then return false end
    end
    return true
end)())

-- barFraction
check("bar at min", ISE.barFraction(1, 1, 3) == 0)
check("bar at middle", near(ISE.barFraction(2, 1, 3), 0.5))
check("bar clamped above", ISE.barFraction(9, 1, 3) == 1)
check("bar when every item is the same", ISE.barFraction(2, 2, 2) == 1)
check("bar without a range", ISE.barFraction(2, nil, 3) == nil)

-- Units
check("1 tile in meters", ISE.convertLength(1, "m") == 1)
check("1 tile in feet", near(ISE.convertLength(1, "ft"), 3.28084))

-- Food rot speed (game's FoodRotSpeed multipliers)
SandboxVars.FoodRotSpeed = 3
check("normal rot speed keeps days", near(ISE.scaledDays(10), 10))
SandboxVars.FoodRotSpeed = 1
check("very fast rot: days / 1.7", near(ISE.scaledDays(17), 10))
SandboxVars.FoodRotSpeed = 5
check("very slow rot: days / 0.4", near(ISE.scaledDays(4), 10))
SandboxVars.FoodRotSpeed = nil
check("missing rot speed counts as normal", near(ISE.scaledDays(4), 4))

T.done()
