-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

--[[
    Firearm stats, known from Aiming (and the skills that craft the firearm, if any recipe makes one).
    Thresholds are { bar, coarse, fine, exact } (see Core.lua).
    Accuracy, critical chance, and range are shown at the best distance, standing still, with no moodles: the game
    lowers them with distance, aiming time, movement, weather, and moodles.
]]

require "ItemStatsExpanded/Core"
require "ItemStatsExpanded/Formulas_TIS"
require "ItemStatsExpanded/Knowledge"
local ISE = ItemStatsExpanded
local F = ISE.Formulas
local K = ISE.Knowledge

local G = {}
ISE.Firearm = G

G.GROUP = "firearm"

G.STATS = {
    damage     = { 1, 3, 5, 7 },
    rangeMin   = { 1, 2, 4, 6 },
    rangeMax   = { 1, 3, 5, 7 },
    accuracy   = { 2, 4, 6, 9 },
    critChance = { 3, 5, 8, 10 },
    noise      = { 1, 3, 5, 7 },
    knockback  = { 2, 5, 8, 10 },
}

function G.isFirearm(item)
    return item and instanceof(item, "HandWeapon") and item:isRanged()
end

function G.values(item)
    return {
        damageMin = item:getMinDamage(),
        damageMax = item:getMaxDamage(),
        rangeMin = item:getMinRangeRanged(),
        rangeMax = F.firearmMaxRange(item:getMaxRange(), item:getAimingPerkRangeModifier(), 0),
        accuracy = F.firearmHitChance(item:getHitChance(), item:getAimingPerkHitChanceModifier(), 0),
        critChance = F.firearmCritChance(item:getCriticalChance(), item:getAimingPerkCritModifier(), 0, false),
        noise = item:getSoundRadius(),
        knockback = item:getPushBackMod(),
    }
end

K.registerGroup(G.GROUP, function(script)
    return ItemType and script:getItemType() == ItemType.WEAPON and script:isRanged()
end, G.values)

local function range(id) return K.range(G.GROUP, id) end

function G.knowledge(item, player)
    local skills = { "Aiming" }
    for _, id in ipairs(K.craftPerks(item:getFullType())) do skills[#skills + 1] = id end
    return ISE.bestLevel(player, skills)
end

function G.rows(item, player)
    local know = G.knowledge(item, player)
    local offset = ISE.offset("Firearm")
    local v = G.values(item)
    local aiming = ISE.perkLevel(player, "Aiming")
    local marksman = false
    pcall(function() marksman = player:hasTrait(CharacterTrait.MARKSMAN) end)
    local rows = {}
    local function add(row)
        row.tier = ISE.tierFor(know, G.STATS[row.id], offset)
        if row.tier > ISE.TIER.HIDDEN then rows[#rows + 1] = row end
    end

    add({ id = "damage", kind = "bar", label = "UI_ItemStatsExpanded_Damage", value = v.damageMin,
        value2 = v.damageMax, decimals = 2, highGood = true, range = range("damageMax"), rangeLow = range("damageMin") })
    add({ id = "rangeMin", kind = "bar", label = "UI_ItemStatsExpanded_RangeMin", value = v.rangeMin,
        unit = "length", decimals = 1, highGood = false, range = range("rangeMin") })
    add({ id = "rangeMax", kind = "bar", label = "UI_ItemStatsExpanded_RangeMax", value = v.rangeMax,
        mod = F.firearmMaxRange(item:getMaxRange(), item:getAimingPerkRangeModifier(), aiming),
        unit = "length", decimals = 1, highGood = true, range = range("rangeMax") })
    add({ id = "accuracy", kind = "bar", label = "UI_ItemStatsExpanded_Accuracy", value = v.accuracy,
        mod = F.firearmHitChance(item:getHitChance(), item:getAimingPerkHitChanceModifier(), aiming),
        unit = "percent", decimals = 0, highGood = true, range = range("accuracy") })
    add({ id = "critChance", kind = "bar", label = "UI_ItemStatsExpanded_CritChance", value = v.critChance,
        mod = F.firearmCritChance(item:getCriticalChance(), item:getAimingPerkCritModifier(), aiming, marksman),
        unit = "percent", decimals = 0, highGood = true, range = range("critChance") })
    add({ id = "noise", kind = "bar", label = "UI_ItemStatsExpanded_Noise", value = v.noise, unit = "length",
        decimals = 0, highGood = false, range = range("noise") })
    add({ id = "knockback", kind = "bar", label = "UI_ItemStatsExpanded_Knockback", value = v.knockback,
        decimals = 2, highGood = true, range = range("knockback") })
    return rows, know
end

return G
