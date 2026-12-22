-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

-- Stats_Food.lua: poison reveal rules, time left, nutrition precision, and rows. Run tests/run-tests.ps1.
local T = dofile(((arg[0]:gsub("\\", "/"):match("^(.*)/[^/]+$")) or ".") .. "/stubs.lua")(arg)
local check, near = T.check, T.near
require "ItemStatsExpanded/Core"
require "ItemStatsExpanded/Stats_Food"
local ISE = ItemStatsExpanded
local D = ISE.Food
local TIER = ISE.TIER

-- poisonText: defaults natural 5, added 9, herbal Foraging 5.
local function p(k)
    local base = { foraging = 0, cooking = 0, vanillaKnown = false, poisoned = false, natural = false, herbal = false }
    for key, v in pairs(k) do base[key] = v end
    return D.poisonText(base)
end
check("nothing known at Cooking 0", p({ poisoned = true, natural = true }) == nil)
check("vanilla's knowledge always shows poison", p({ poisoned = true, vanillaKnown = true }) == "UI_ItemStatsExpanded_Poison_Yes")
check("natural poison at Cooking 5", p({ cooking = 5, poisoned = true, natural = true }) == "UI_ItemStatsExpanded_Poison_Yes")
check("natural poison not at Cooking 4", p({ cooking = 4, poisoned = true, natural = true }) == nil)
check("added poison hidden at Cooking 5: only 'not by nature'",
    p({ cooking = 5, poisoned = true }) == "UI_ItemStatsExpanded_Poison_NotNatural")
check("clean food at Cooking 5: only 'not by nature' (added poison not ruled out)",
    p({ cooking = 5 }) == "UI_ItemStatsExpanded_Poison_NotNatural")
check("added poison spotted at Cooking 9", p({ cooking = 9, poisoned = true }) == "UI_ItemStatsExpanded_Poison_Yes")
check("clean food at Cooking 9: not poisonous", p({ cooking = 9 }) == "UI_ItemStatsExpanded_Poison_No")
check("wild plant: Cooking doesn't tell", p({ cooking = 10, herbal = true, poisoned = true, natural = true }) == nil)
check("wild plant: Foraging 5 tells", p({ foraging = 5, herbal = true, poisoned = true, natural = true })
    == "UI_ItemStatsExpanded_Poison_Yes")
check("safe wild plant at Foraging 5, Cooking 0: not by nature",
    p({ foraging = 5, herbal = true }) == "UI_ItemStatsExpanded_Poison_NotNatural")
SandboxVars.ItemStatsExpanded.PoisonAddedCooking = 11
check("added poison off (11): never spotted", p({ cooking = 10, poisoned = true }) == "UI_ItemStatsExpanded_Poison_NotNatural")
check("added poison off: never says 'not poisonous'", p({ cooking = 10 }) == "UI_ItemStatsExpanded_Poison_NotNatural")
SandboxVars.ItemStatsExpanded = {}

-- remaining
local left, state = D.remaining(1, 3, 6)
check("fresh: days until stale", near(left, 2) and state == "fresh")
left, state = D.remaining(4, 3, 6)
check("stale: days until rotten", near(left, 2) and state == "stale")
check("rotten: nothing left", D.remaining(7, 3, 6) == nil)
check("never rots: nothing", D.remaining(1, 3, D.NEVER_ROTS) == nil)

-- rows
ISE.Knowledge._set("food", {
    freshDays = { min = 1, max = 100 }, rottenDays = { min = 2, max = 200 },
    calories = { min = 0, max = 1000 }, carbs = { min = 0, max = 100 }, proteins = { min = 0, max = 100 },
    fat = { min = 0, max = 100 },
})
local food = T.obj({
    OffAge = 4, OffAgeMax = 8, Age = 1, Calories = 420, Carbohydrates = 50, Proteins = 10, Lipids = 5,
    PoisonPower = 0, HerbalistType = "", ScriptItem = { getPoisonPower = function() return 0 end },
    isPackaged = false, ModData = {},
}, { "Food" })
local function rowsFor(levels, recipes)
    local byId = {}
    for _, r in ipairs((D.rows(food, T.player(levels, nil, recipes)))) do byId[r.id] = r end
    return byId
end
local r0 = rowsFor({})
check("Cooking 0: no food rows", next(r0) == nil)
local r3 = rowsFor({ Cooking = 3 })
check("Cooking 3: freshness coarse", r3.freshDays and r3.freshDays.tier == TIER.COARSE)
check("Cooking 3: nutrition coarse", r3.calories and r3.calories.tier == TIER.COARSE)
check("Cooking 3: no time left", r3.remaining == nil)
local r10 = rowsFor({ Cooking = 10 })
check("Cooking 10: nutrition never exact from Cooking", r10.calories.tier == TIER.FINE)
check("Cooking 10: time left exact", r10.remaining and r10.remaining.tier == TIER.EXACT and near(r10.remaining.value, 3))
check("Cooking 10: poison row says not poisonous", r10.poison and r10.poison.text == "UI_ItemStatsExpanded_Poison_No")
local rN = rowsFor({}, { Nutritionist = true })
check("Nutritionist: exact nutrition at Cooking 0", rN.calories and rN.calories.tier == TIER.EXACT)
SandboxVars.FoodRotSpeed = 1
local rFast = rowsFor({ Cooking = 10 })
check("fast rot: fresh days scaled by 1/1.7", near(rFast.freshDays.value, 4 / 1.7))
SandboxVars.FoodRotSpeed = 3

T.done()
