-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

--[[
    Food stats, known from Cooking.
    - Freshness: how many days the food stays fresh and when it rots, at the server's food rot speed. Very high
      Cooking also shows how long this item has left.
    - Nutrition: a Cooking guess that narrows as the skill rises, never exact. Nutritionist, or a readable label
      on packaged food, shows the exact values (vanilla shows them too).
    - Poison, revealed by the paths in the sandbox options (see poisonText) on top of vanilla's own rules.
    Thresholds are { bar, coarse, fine, exact } (see Core.lua).
]]

require "ItemStatsExpanded/Core"
require "ItemStatsExpanded/Formulas_TIS"
require "ItemStatsExpanded/Knowledge"
local ISE = ItemStatsExpanded
local K = ISE.Knowledge

local D = {}
ISE.Food = D

D.GROUP = "food"
D.NEVER_ROTS = 1000000000

D.STATS = {
    freshDays  = { 1, 2, 4, 6 },
    rottenDays = { 1, 3, 5, 7 },
    remaining  = { nil, nil, 8, 10 },
    nutrition  = { 1, 3, 6, nil },
}

function D.isFood(item)
    return item and instanceof(item, "Food")
end

function D.values(item)
    local fresh, rotten = item:getOffAge(), item:getOffAgeMax()
    local never = rotten >= D.NEVER_ROTS
    return {
        freshDays = (not never) and ISE.scaledDays(fresh) or nil,
        rottenDays = (not never) and ISE.scaledDays(rotten) or nil,
        calories = item:getCalories(),
        carbs = item:getCarbohydrates(),
        proteins = item:getProteins(),
        fat = item:getLipids(),
    }
end

K.registerGroup(D.GROUP, function(script)
    return ItemType and script:getItemType() == ItemType.FOOD
end, D.values)

local function range(id) return K.range(D.GROUP, id) end

-- Days left until the food goes stale (while fresh) or rots (while stale), or nil if it never rots / already has.
function D.remaining(age, fresh, rotten)
    if rotten >= D.NEVER_ROTS then return nil, nil end
    if age < fresh then return (fresh - age), "fresh" end
    if age < rotten then return (rotten - age), "stale" end
    return nil, nil
end

-- Whether the exact nutrition is already known, the way vanilla's tooltip decides (Food.DoTooltip, build 27379912).
function D.nutritionKnown(item, player)
    local known = false
    pcall(function() known = player:isRecipeActuallyKnown("Nutritionist") end)
    if known then return true end
    local ok, readable = pcall(function()
        if not item:isPackaged() then return false end
        if player:hasTrait(CharacterTrait.ILLITERATE) then return false end
        if player:tooDarkToRead() then return false end
        if item:getModData().NoLabel ~= nil then return false end
        return true
    end)
    return ok and readable or false
end

--[[
    Poison text key, or nil to show nothing. Never says "not poisonous" unless the player could tell:
    - vanilla's isKnownPoison (Herbalist for wild plants, Cooking 10 - detection level, the one who poisoned it);
    - wild plants (a herbalist type): Foraging >= PoisonHerbalForaging tells what the plant is;
    - Cooking >= PoisonNaturalCooking tells whether the food is poisonous by nature;
    - Cooking >= PoisonAddedCooking also spots poison someone added.
    k = { foraging, cooking, vanillaKnown, poisoned, natural, herbal }
]]
function D.poisonText(k)
    if k.vanillaKnown and k.poisoned then return "UI_ItemStatsExpanded_Poison_Yes" end
    local naturalLevel = tonumber(ISE.sandbox("PoisonNaturalCooking")) or 5
    local addedLevel = tonumber(ISE.sandbox("PoisonAddedCooking")) or 9
    local herbalLevel = tonumber(ISE.sandbox("PoisonHerbalForaging")) or 5
    local knowsNature
    if k.herbal then
        knowsNature = k.foraging >= herbalLevel
    else
        knowsNature = k.cooking >= naturalLevel
    end
    local knowsAdded = k.cooking >= addedLevel
    if k.natural and knowsNature then return "UI_ItemStatsExpanded_Poison_Yes" end
    if k.poisoned and not k.natural and knowsAdded then return "UI_ItemStatsExpanded_Poison_Yes" end
    if not k.poisoned and knowsNature and knowsAdded then return "UI_ItemStatsExpanded_Poison_No" end
    if not k.natural and knowsNature then return "UI_ItemStatsExpanded_Poison_NotNatural" end
    return nil
end

local function poisonFacts(item, player)
    local k = { foraging = ISE.perkLevel(player, "PlantScavenging"), cooking = ISE.perkLevel(player, "Cooking") }
    if k.foraging == 0 then k.foraging = ISE.perkLevel(player, "Foraging") end
    pcall(function() k.vanillaKnown = player:isKnownPoison(item) end)
    k.poisoned = (item:getPoisonPower() or 0) > 0
    local script = item:getScriptItem()
    local natural = false
    pcall(function() natural = script and script:getPoisonPower() > 0 or false end)
    k.natural = natural
    local herbal = item:getHerbalistType()
    k.herbal = herbal ~= nil and herbal ~= ""
    return k
end

function D.rows(item, player)
    local cooking = ISE.perkLevel(player, "Cooking")
    local offset = ISE.offset("Food")
    local v = D.values(item)
    local rows = {}
    local function add(row)
        if row.tier and row.tier > ISE.TIER.HIDDEN then rows[#rows + 1] = row end
    end

    if v.freshDays then
        add({ id = "freshDays", kind = "bar", label = "UI_ItemStatsExpanded_FreshDays", value = v.freshDays,
            unit = "days", decimals = 1, highGood = true, tier = ISE.tierFor(cooking, D.STATS.freshDays, offset),
            range = range("freshDays") })
        add({ id = "rottenDays", kind = "bar", label = "UI_ItemStatsExpanded_RottenDays", value = v.rottenDays,
            unit = "days", decimals = 1, highGood = true, tier = ISE.tierFor(cooking, D.STATS.rottenDays, offset),
            range = range("rottenDays") })
        local left, state = D.remaining(item:getAge(), item:getOffAge(), item:getOffAgeMax())
        if left then
            add({ id = "remaining", kind = "bar", value = ISE.scaledDays(left), unit = "days", decimals = 1,
                label = state == "fresh" and "UI_ItemStatsExpanded_FreshLeft" or "UI_ItemStatsExpanded_RotsIn",
                highGood = true, tier = ISE.tierFor(cooking, D.STATS.remaining, offset),
                range = range(state == "fresh" and "freshDays" or "rottenDays") })
        end
    else
        add({ id = "neverRots", kind = "text", label = "UI_ItemStatsExpanded_Freshness",
            text = getText("UI_ItemStatsExpanded_NeverRots"),
            tier = ISE.tierFor(cooking, D.STATS.freshDays, offset) })
    end

    local nTier
    if D.nutritionKnown(item, player) then
        nTier = ISE.TIER.EXACT
    else
        nTier = ISE.tierFor(cooking, D.STATS.nutrition, offset)
    end
    local nutrients = {
        { id = "calories", label = "UI_ItemStatsExpanded_Calories", value = v.calories },
        { id = "carbs", label = "UI_ItemStatsExpanded_Carbs", value = v.carbs },
        { id = "proteins", label = "UI_ItemStatsExpanded_Proteins", value = v.proteins },
        { id = "fat", label = "UI_ItemStatsExpanded_Fat", value = v.fat },
    }
    for _, n in ipairs(nutrients) do
        add({ id = n.id, kind = "bar", label = n.label, value = n.value, decimals = 0, highGood = true,
            neutral = true, tier = nTier, range = range(n.id) })
    end

    local key = D.poisonText(poisonFacts(item, player))
    if key then
        add({ id = "poison", kind = "text", label = "UI_ItemStatsExpanded_Poison", text = getText(key),
            bad = key == "UI_ItemStatsExpanded_Poison_Yes", tier = ISE.TIER.EXACT })
    end
    return rows, cooking
end

return D
