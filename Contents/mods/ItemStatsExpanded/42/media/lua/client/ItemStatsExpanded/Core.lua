-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

--[[
    Item Stats Expanded: shared helpers.

    Precision tiers. Each stat lists the skill level that unlocks each tier, as { bar, coarse, fine, exact }.
    A nil entry means that tier can't be reached: some values are too obscure to know exactly.
      0 hidden   the stat isn't shown
      1 bar      a colored bar only (a bar is already imprecise, so no "low / high" word is added)
      2 coarse   bar and a wide range ("1.5 to 2")
      3 fine     bar and a narrow range ("1.6 to 1.7")
      4 exact    bar and the value
    Sandbox offsets add to every threshold, so +2 makes everything need two more levels.

    The functions here don't touch the game except through the small wrappers at the end, so the offline
    tests can load this file with stubs.
]]

ItemStatsExpanded = ItemStatsExpanded or {}
local ISE = ItemStatsExpanded

ISE.MOD_ID = "ItemStatsExpanded"
ISE.TIER = { HIDDEN = 0, BAR = 1, COARSE = 2, FINE = 3, EXACT = 4 }

-- Values used when SandboxVars has no entry (e.g. a save made before the mod was added, until it's reloaded).
ISE.SANDBOX_DEFAULTS = {
    EnableMelee = true, MeleeOffset = 0,
    EnableFirearm = true, FirearmOffset = 0,
    EnableFood = true, FoodOffset = 0,
    EnableVanillaNumbers = true,
    GlobalOffset = 0,
    PoisonNaturalCooking = 5,
    PoisonAddedCooking = 9,
    PoisonHerbalForaging = 5,
}

function ISE.sandbox(name)
    local t = SandboxVars and SandboxVars.ItemStatsExpanded
    local v = t and t[name]
    if v == nil then return ISE.SANDBOX_DEFAULTS[name] end
    return v
end

-- Sum of the global offset and a category's offset ("Melee", "Firearm", "Food").
function ISE.offset(category)
    return (tonumber(ISE.sandbox("GlobalOffset")) or 0) + (tonumber(ISE.sandbox(category .. "Offset")) or 0)
end

-- The highest tier whose threshold `level` reaches. thresholds = { bar, coarse, fine, exact }, nil = never.
function ISE.tierFor(level, thresholds, offset)
    if not thresholds then return ISE.TIER.HIDDEN end
    offset = offset or 0
    local tier = ISE.TIER.HIDDEN
    for i = 1, 4 do
        local t = thresholds[i]
        if t ~= nil and level >= t + offset then tier = i end
    end
    return tier
end

-- A tier limited to maxTier (e.g. a guess from Cooking can't be exact).
function ISE.cappedTier(tier, maxTier)
    if maxTier and tier > maxTier then return maxTier end
    return tier
end

-- A round step near `raw`: 1, 2, 2.5, or 5 times a power of ten.
function ISE.niceStep(raw)
    if not raw or raw <= 0 then return 1 end
    -- math.log10 isn't certain to exist in the game's Lua (Kahlua), so divide natural logs.
    local exp = math.floor(math.log(raw) / math.log(10) + 1e-9)
    local base = 10 ^ exp
    local f = raw / base
    if f < 1 - 1e-9 then base = base / 10; f = raw / base end
    local nice
    if f <= 1 then nice = 1
    elseif f <= 2 then nice = 2
    elseif f <= 2.5 then nice = 2.5
    elseif f <= 5 then nice = 5
    else nice = 10 end
    return nice * base
end

-- Decimal places needed to print multiples of `step` exactly (2.5 -> 1, 0.25 -> 2, 50 -> 0).
function ISE.decimalsFor(step)
    for d = 0, 4 do
        local scaled = step * 10 ^ d
        if math.abs(scaled - math.floor(scaled + 0.5)) < 1e-6 then return d end
    end
    return 4
end

-- Rounds half away from zero, then prints with `decimals` places, dropping trailing zeros.
function ISE.formatNumber(v, decimals)
    decimals = decimals or 0
    local m = 10 ^ decimals
    local r = v >= 0 and math.floor(v * m + 0.5) / m or -math.floor(-v * m + 0.5) / m
    local s = string.format("%." .. decimals .. "f", r)
    if decimals > 0 then s = s:gsub("0+$", ""):gsub("%.$", "") end
    if s == "-0" then s = "0" end
    return s
end

-- The bucket of width `step` that holds v: lo <= v < lo + step.
function ISE.bucket(v, step)
    local lo = math.floor(v / step + 1e-9) * step
    return lo, lo + step
end

-- Bucket step for a tier, from the stat's spread across the game (max - min).
function ISE.stepFor(tier, min, max)
    local spread = (max or 0) - (min or 0)
    if spread <= 0 then spread = math.abs(max or 1) end
    if spread <= 0 then spread = 1 end
    if tier == ISE.TIER.COARSE then return ISE.niceStep(spread / 5) end
    return ISE.niceStep(spread / 20)
end

--[[
    Text for a value at a tier, or nil when the tier shows no number (hidden or bar only).
    spec: { min, max, decimals, suffix, rangeFmt } where rangeFmt(lo, hi) builds "lo to hi" and suffix is added
    after the number (" ft", "%"). min and max are the stat's spread across the game, in the same units as v.
]]
function ISE.formatValue(v, tier, spec)
    if v == nil or tier < ISE.TIER.COARSE then return nil end
    spec = spec or {}
    local suffix = spec.suffix or ""
    if tier >= ISE.TIER.EXACT then
        return ISE.formatNumber(v, spec.decimals or 0) .. suffix
    end
    local step = ISE.stepFor(tier, spec.min, spec.max)
    local lo, hi = ISE.bucket(v, step)
    local d = ISE.decimalsFor(step)
    local a, b = ISE.formatNumber(lo, d), ISE.formatNumber(hi, d)
    if spec.rangeFmt then return spec.rangeFmt(a, b) .. suffix end
    return a .. " to " .. b .. suffix
end

-- Position of v between the game's lowest and highest value, 0..1. A stat where low is good can pass lowGood.
function ISE.barFraction(v, min, max)
    if v == nil or min == nil or max == nil then return nil end
    if max <= min then return 1 end
    local f = (v - min) / (max - min)
    if f < 0 then f = 0 elseif f > 1 then f = 1 end
    return f
end

-- Lengths are in tiles. A tile is treated as 1 meter.
ISE.FEET_PER_METER = 3.28084

function ISE.convertLength(tiles, units)
    if tiles == nil then return nil end
    if units == "m" then return tiles end
    return tiles * ISE.FEET_PER_METER
end

function ISE.lerp(a, b, f) return a + (b - a) * f end

-- How much faster food ages at the server's FoodRotSpeed (1 very fast .. 5 very slow). The table, ISE.ROT_SPEED,
-- is the game's and lives in Formulas_TIS.lua.
function ISE.rotSpeed()
    local v = SandboxVars and tonumber(SandboxVars.FoodRotSpeed)
    return (ISE.ROT_SPEED and ISE.ROT_SPEED[v or 3]) or 1.0
end

function ISE.scaledDays(days)
    if days == nil then return nil end
    return days / ISE.rotSpeed()
end

-- Highest level among perks (by Perks name). Unknown perk names count as 0.
function ISE.bestLevel(player, perkNames)
    local best = 0
    if not player or not perkNames then return best end
    for _, name in ipairs(perkNames) do
        local perk = Perks and Perks[name]
        if perk then
            local ok, lvl = pcall(function() return player:getPerkLevel(perk) end)
            if ok and lvl and lvl > best then best = lvl end
        end
    end
    return best
end

function ISE.perkLevel(player, perkName)
    return ISE.bestLevel(player, { perkName })
end

-- Translated text, or the key itself when the game has no translation.
function ISE.text(key, ...)
    if getText then return getText(key, ...) end
    return key
end

-- Colors from the game's options (the same "good" and "bad" highlight colors vanilla tooltips use).
function ISE.goodColor()
    local c = getCore and getCore():getGoodHighlitedColor()
    if c then return c:getR(), c:getG(), c:getB() end
    return 0.2, 1.0, 0.2
end

function ISE.badColor()
    local c = getCore and getCore():getBadHighlitedColor()
    if c then return c:getR(), c:getG(), c:getB() end
    return 1.0, 0.2, 0.2
end

return ISE
