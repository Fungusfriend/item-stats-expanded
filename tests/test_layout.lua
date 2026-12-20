-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

-- VanillaLayout_TIS.lua: the predicted rows of vanilla's weapon and food tooltips, and where their bars land.
-- Text width is stubbed as 6 px per character, line spacing 14. Whether the prediction matches the game is
-- checked in game by the height check and TESTING.md. Run tests/run-tests.ps1.
local T = dofile(((arg[0]:gsub("\\", "/"):match("^(.*)/[^/]+$")) or ".") .. "/stubs.lua")(arg)
local check = T.check
require "ItemStatsExpanded/Core"
require "ItemStatsExpanded/VanillaLayout_TIS"
local L = ItemStatsExpanded.VanillaLayout

local tooltipFont = "small"
getTextManager = function()
    return { MeasureStringX = function(self, font, s) return #s * 6 end }
end
local fontSize = "Small"
local showModInfo = false
getCore = function()
    return {
        getOptionTooltipFont = function() return fontSize end,
        getOptionShowItemModInfo = function() return showModInfo end,
    }
end
isDebugEnabled = function() return false end
isAdmin = function() return false end
getSandboxOptions = function() return { isUnstableScriptNameSpam = function() return false end } end
instanceItem = function(t) return { getDisplayName = function() return t .. "Name" end } end

local tooltip = {
    getFont = function() return tooltipFont end,
    getLineSpacing = function() return 14 end,
    getWeightOfStack = function() return 0 end,
}
local emptyList = { isEmpty = function() return true end, size = function() return 0 end }
local script = {
    getResearchableRecipes = function() return emptyList end,
    isFavouriteRecipeInput = function() return false end,
    getForageFocusCategories = function() return emptyList end,
}

-- Fields every item has, at values that add no rows.
local function common(extra)
    local f = {
        ExtraItems = T.NIL, ScriptItem = script, isNoRecipes = false, isUnwanted = false, MaxAmmo = 0,
        AmmoType = T.NIL, GunType = T.NIL, FatigueChange = 0, RemoteControlID = -1, HaveBeenRepaired = 0,
        hasTimesHeadRepaired = false, TimesHeadRepaired = 0, isEquippedNoSprint = false, isWet = false,
        MaxCapacity = 0, hasSharpness = false, ConditionMax = 10, Condition = 10, MechanicType = 0,
        isRecordedMedia = false, isFishingLure = false, Attributes = T.NIL, FluidContainer = T.NIL, WorldItem = T.NIL,
        DurabilityComponent = T.NIL, VisionModifier = 1, HearingModifier = 1, DiscomfortModifier = 0,
        isVanilla = true, Tooltip = T.NIL, FullType = "Base.Thing", hasTag = false, ModData = {},
    }
    for k, v in pairs(extra) do f[k] = v end
    return f
end

local bat = T.obj(common({
    hasHeadCondition = false, MaxDamage = 1.5, BloodLevel = 0, isRanged = false, isTwoHandWeapon = true,
    isRequiresEquippedBothHands = false, FireMode = T.NIL, isCantAttackWithLowestEndurance = false,
    isJammed = false, haveChamber = false, isRoundChambered = false, CurrentAmmoCount = 0, SpentRoundCount = 0,
    MagazineType = T.NIL, AllWeaponParts = emptyList,
}), { "HandWeapon" })
local player = T.player({})

local pred = L.predict(bat, tooltip, player)
check("bat: prediction made", pred ~= nil)
if not pred then io.stderr:write(tostring(L.lastError) .. "\n") end
local labels = {}
for _, row in ipairs(pred.rows) do labels[#labels + 1] = row.label end
check("bat: rows in vanilla's order", table.concat(labels, ",") ==
    "Tooltip_item_Weight:,Tooltip_weapon_Condition:,Tooltip_weapon_Damage:,Tooltip_item_TwoHandWeapon")
check("bat: header is the name line only", pred.header == 1)

-- Geometry: pad = width("0") = 6, top pad 3; header line 14 + 5; mid = max(label, 80) + max(width("W"), 8).
local geo = L.geometry(pred, tooltip)
local longest = #"Tooltip_weapon_Condition:" * 6 -- 150, wider than 80
check("bar column after the widest valued label", geo.bars[1].x == 6 + longest + 8)
check("condition bar is the second row", geo.bars[1].id == "condition" and geo.bars[1].rowY == 3 + 19 + 14)
check("bar y is mid-line minus 1", geo.bars[1].y == geo.bars[1].rowY + 7 - 1)
check("damage bar on the third row", geo.bars[2].id == "damage" and geo.bars[2].rowY == 3 + 19 + 28)
check("height = pads + header + 4 rows", geo.height == 3 + 19 + 4 * 14 + 3)
check("label-only rows don't widen the bar column", (function()
    local p2 = { header = 1, rows = { { label = string.rep("x", 60), valued = false, lines = 1 },
        { label = "a:", valued = true, lines = 1, bar = "condition" } } }
    return L.geometry(p2, tooltip).bars[1].x == 6 + 80 + 8
end)())
check("a two-line tooltip text counts as two lines", (function()
    local tip = T.obj(common({ hasHeadCondition = false, MaxDamage = 0, BloodLevel = 0, isRanged = false,
        isTwoHandWeapon = false, isRequiresEquippedBothHands = false, isCantAttackWithLowestEndurance = false,
        isJammed = false, haveChamber = false, SpentRoundCount = 0, AllWeaponParts = emptyList, Tooltip = "a\nb",
        FireMode = T.NIL, MagazineType = T.NIL, isRoundChambered = false, CurrentAmmoCount = 0 }),
        { "HandWeapon" })
    local p = L.predict(tip, tooltip, player)
    if not p then io.stderr:write(tostring(L.lastError) .. "\n") return false end
    return p.rows[#p.rows].lines == 2
end)())

fontSize = "Large"
check("bar height 7 with the large tooltip font", L.barHeight() == 7)
fontSize = "Small"

-- Items the port can't predict.
local withFluid = T.obj(common({ hasHeadCondition = false, MaxDamage = 1, BloodLevel = 0, isRanged = false,
    isTwoHandWeapon = false, isCantAttackWithLowestEndurance = false, isJammed = false, haveChamber = false,
    SpentRoundCount = 0, AllWeaponParts = emptyList, FluidContainer = {},
    FireMode = T.NIL, MagazineType = T.NIL, isRoundChambered = false, CurrentAmmoCount = 0 }), { "HandWeapon" })
check("fluid container: no prediction", L.predict(withFluid, tooltip, player) == nil)
check("not a weapon or food: no prediction", L.predict(T.obj({}, { "Clothing" }), tooltip, player) == nil)
isDebugEnabled = function() return true end
getDebugOptions = function() return { getBoolean = function(self, n) return n == "Tooltip.Info" end } end
check("debug tooltip info on: no prediction", L.predict(bat, tooltip, player) == nil)
isDebugEnabled = function() return false end

-- Food: thirst and stress bars after hunger.
local soup = T.obj(common({
    HungerChange = -0.2, ThirstChange = -0.1, EnduranceChange = 0, StressChange = 0.05, BoredomChange = 0,
    UnhappyChange = 0, isIsCookable = false, isFrozen = false, isBurnt = false, Heat = 1, FreezingTime = 0,
    isFertilized = false, isPackaged = false, isbDangerousUncooked = false, isCooked = true, isGoodHot = false,
    isBadCold = false, isCookedInMicrowave = false, MilkType = "", hasSpices = false, isTainted = false,
}), { "Food" })
local fp = L.predict(soup, tooltip, player)
check("soup: prediction made", fp ~= nil)
local fg = L.geometry(fp, tooltip)
check("soup: thirst then stress bars", fg.bars[1].id == "thirst" and fg.bars[2].id == "stress")
check("soup: thirst is the third row (weight, hunger, thirst)", fg.bars[1].rowY == 3 + 19 + 28)
local nutritionist = T.player({}, nil, { Nutritionist = true })
check("Nutritionist adds the five nutrition rows", #L.predict(soup, tooltip, nutritionist).rows == #fp.rows + 5)

T.done()
