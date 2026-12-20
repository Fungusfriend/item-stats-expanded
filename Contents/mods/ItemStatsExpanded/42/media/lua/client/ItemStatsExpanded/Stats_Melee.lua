-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

--[[
    Melee weapon stats. What you can tell about a weapon comes from two kinds of knowledge:
    - using it: the best of the weapon's own skills (Long Blunt for a bat) and the skills that craft it (Carving);
    - keeping it in shape: the best of Maintenance and the crafting skills.
    Each stat lists the level that unlocks each tier, { bar, coarse, fine, exact } (see Core.lua). Obscure values
    need more.
]]

require "ItemStatsExpanded/Core"
require "ItemStatsExpanded/Formulas_TIS"
require "ItemStatsExpanded/Knowledge"
local ISE = ItemStatsExpanded
local F = ISE.Formulas
local K = ISE.Knowledge

local M = {}
ISE.Melee = M

M.GROUP = "melee"

-- statId -> { knowledge ("use" / "care" / "any"), thresholds }
M.STATS = {
    category    = { know = "any",  t = { nil, nil, nil, 0 } },
    slot        = { know = "any",  t = { nil, nil, nil, 0 } },
    damage      = { know = "use",  t = { 1, 3, 5, 8 } },
    reachMin    = { know = "use",  t = { 1, 2, 4, 6 } },
    reachMax    = { know = "use",  t = { 1, 2, 4, 6 } },
    animation   = { know = "use",  t = { nil, nil, nil, 2 } },
    speed       = { know = "use",  t = { 2, 4, 6, 9 } },
    stamina     = { know = "use",  t = { 2, 4, 6, 8 } },
    critChance  = { know = "use",  t = { 3, 5, 7, 10 } },
    critMult    = { know = "use",  t = { 4, 6, 9, 10 } },
    knockback   = { know = "use",  t = { 2, 4, 7, 10 } },
    condMax     = { know = "care", t = { 1, 2, 4, 6 } },
    condLoss    = { know = "care", t = { 2, 4, 6, 9 } },
    headMax     = { know = "care", t = { 2, 3, 5, 7 } },
    headLoss    = { know = "care", t = { 3, 5, 7, 10 } },
}

-- Short descriptor for each SwingAnim the game's weapons use.
M.ANIMATIONS = {
    Bat = { one = "UI_ItemStatsExpanded_Anim_OneHandSwing", two = "UI_ItemStatsExpanded_Anim_TwoHandSwing" },
    Heavy = "UI_ItemStatsExpanded_Anim_Overhead",
    Stab = "UI_ItemStatsExpanded_Anim_KnifeStab",
    Spear = "UI_ItemStatsExpanded_Anim_SpearStab",
    Throw = "UI_ItemStatsExpanded_Anim_Throw",
    Stone = "UI_ItemStatsExpanded_Anim_Smash",
    Shove = "UI_ItemStatsExpanded_Anim_Shove",
}

function M.isMelee(item)
    return item and instanceof(item, "HandWeapon") and not item:isRanged()
end

-- The weapon's categories as a set { AXE = true, ... }.
function M.categories(item)
    local cats = {}
    if not WeaponCategory then return cats end
    for _, e in ipairs(F.CATEGORY_PERKS) do
        local wc = WeaponCategory[e.cat]
        if wc and item:isOfWeaponCategory(wc) then cats[e.cat] = true end
    end
    return cats
end

-- Raw values, no player. Lengths in tiles, chances in percent.
function M.values(item)
    return {
        damageMin = item:getMinDamage(),
        damageMax = item:getMaxDamage(),
        reachMin = item:getMinRange(),
        reachMax = item:getMaxRange(),
        speed = F.attackSpeed(item:getBaseSpeed(), 0, 0),
        stamina = item:getEnduranceMod(),
        critChance = F.meleeCritChance(item:getCriticalChance(), nil),
        critMult = item:getCriticalDamageMultiplier(),
        knockback = item:getPushBackMod(),
        condMax = item:getConditionMax(),
        condLoss = F.conditionLossPercent(item:getConditionLowerChance(), 0),
        headMax = item:hasHeadCondition() and item:getHeadConditionMax() or nil,
        headLoss = item:hasHeadCondition() and F.conditionLossPercent(item:getHeadConditionLowerChance(), 0) or nil,
    }
end

K.registerGroup(M.GROUP, function(script)
    return ItemType and script:getItemType() == ItemType.WEAPON and not script:isRanged()
end, M.values)

local function slotNames(item)
    local attachType = item:getAttachmentType()
    if not attachType or attachType == "" or not ISHotbarAttachDefinition then return nil end
    local names, seen = {}, {}
    for _, def in ipairs(ISHotbarAttachDefinition) do
        if def.attachments and def.attachments[attachType] then
            local name = getText("IGUI_HotbarAttachment_" .. def.type)
            if not seen[name] then
                seen[name] = true
                names[#names + 1] = name
            end
        end
    end
    if #names == 0 then return nil end
    return table.concat(names, ", ")
end

local function animationName(item)
    local anim = item:getSwingAnim()
    local e = anim and M.ANIMATIONS[anim]
    if type(e) == "table" then
        e = item:isTwoHandWeapon() and e.two or e.one
    end
    if e then return getText(e) end
    return anim
end

local function levelFn(player)
    return function(perk) return ISE.perkLevel(player, perk) end
end

-- Knowledge levels for a weapon: { use, care, any }.
function M.knowledge(item, player)
    local cats = M.categories(item)
    local useSkills, careSkills = {}, { "Maintenance" }
    for _, e in ipairs(F.CATEGORY_PERKS) do
        if cats[e.cat] then useSkills[#useSkills + 1] = e.perk end
    end
    for _, id in ipairs(K.craftPerks(item:getFullType())) do
        useSkills[#useSkills + 1] = id
        careSkills[#careSkills + 1] = id
    end
    local use = ISE.bestLevel(player, useSkills)
    local care = ISE.bestLevel(player, careSkills)
    return { use = use, care = care, any = math.max(use, care) }
end

local function range(id)
    return K.range(M.GROUP, id)
end

--[[
    Rows for the tooltip, in display order. Each row: { id, label, tier, kind = "bar" | "text", text,
    value, value2 (pairs), mod, mod2 (with the player's skills), unit ("length" | "percent" | nil), decimals,
    highGood }. Lengths stay in tiles here; the tooltip converts them.
]]
function M.rows(item, player)
    local know = M.knowledge(item, player)
    local offset = ISE.offset("Melee")
    local v = M.values(item)
    local cats = M.categories(item)
    local level = levelFn(player)
    local rows = {}

    local function tier(id)
        local s = M.STATS[id]
        return ISE.tierFor(know[s.know], s.t, offset)
    end
    local function add(row)
        if row.tier and row.tier > ISE.TIER.HIDDEN then rows[#rows + 1] = row end
    end

    -- With skill bonuses.
    local wl = F.weaponLevel(cats, level)
    local strength = ISE.perkLevel(player, "Strength")
    local traitMod = 1
    pcall(function() traitMod = player:getCharacterTraits():getTraitDamageDealtReductionModifier() end)
    local dMin, dMax = F.meleeDamage(v.damageMin, v.damageMax,
        { cats = cats, level = level, strength = strength, traitMod = traitMod })
    local fitness = ISE.perkLevel(player, "Fitness")
    local critSkill = ISE.perkLevel(player, F.critSkillPerk(cats))
    local maint = F.maintenanceMod(ISE.perkLevel(player, "Maintenance"), wl)

    local perk = item:getPerk()
    add({ id = "category", kind = "text", tier = tier("category"), label = "UI_ItemStatsExpanded_Category",
        text = perk and perk:getName() or nil })
    add({ id = "slot", kind = "text", tier = tier("slot"), label = "UI_ItemStatsExpanded_Slot",
        text = slotNames(item) })
    add({ id = "damage", kind = "bar", tier = tier("damage"), label = "UI_ItemStatsExpanded_Damage",
        value = v.damageMin, value2 = v.damageMax, mod = dMin, mod2 = dMax, decimals = 2, highGood = true,
        range = range("damageMax"), rangeLow = range("damageMin") })
    add({ id = "reachMin", kind = "bar", tier = tier("reachMin"), label = "UI_ItemStatsExpanded_ReachMin",
        value = v.reachMin, unit = "length", decimals = 1, highGood = false, range = range("reachMin") })
    add({ id = "reachMax", kind = "bar", tier = tier("reachMax"), label = "UI_ItemStatsExpanded_ReachMax",
        value = v.reachMax, unit = "length", decimals = 1, highGood = true, range = range("reachMax") })
    add({ id = "animation", kind = "text", tier = tier("animation"), label = "UI_ItemStatsExpanded_Animation",
        text = animationName(item) })
    add({ id = "speed", kind = "bar", tier = tier("speed"), label = "UI_ItemStatsExpanded_Speed",
        value = v.speed, mod = F.attackSpeed(item:getBaseSpeed(), wl, fitness), decimals = 2, prefix = "x",
        highGood = true, range = range("speed") })
    add({ id = "stamina", kind = "bar", tier = tier("stamina"), label = "UI_ItemStatsExpanded_Stamina",
        value = v.stamina, decimals = 2, prefix = "x", highGood = false, range = range("stamina") })
    add({ id = "critChance", kind = "bar", tier = tier("critChance"), label = "UI_ItemStatsExpanded_CritChance",
        value = v.critChance, mod = F.meleeCritChance(item:getCriticalChance(), critSkill), unit = "percent",
        decimals = 0, highGood = true, range = range("critChance") })
    add({ id = "critMult", kind = "bar", tier = tier("critMult"), label = "UI_ItemStatsExpanded_CritMult",
        value = v.critMult, decimals = 1, prefix = "x", highGood = true, range = range("critMult") })
    add({ id = "knockback", kind = "bar", tier = tier("knockback"), label = "UI_ItemStatsExpanded_Knockback",
        value = v.knockback, decimals = 2, highGood = true, range = range("knockback") })
    add({ id = "condMax", kind = "bar", tier = tier("condMax"), label = "UI_ItemStatsExpanded_CondMax",
        value = v.condMax, decimals = 0, highGood = true, range = range("condMax") })
    add({ id = "condLoss", kind = "bar", tier = tier("condLoss"), label = "UI_ItemStatsExpanded_CondLoss",
        value = v.condLoss, mod = F.conditionLossPercent(item:getConditionLowerChance(), maint), unit = "percent",
        decimals = 1, highGood = false, range = range("condLoss") })
    if v.headMax then
        add({ id = "headMax", kind = "bar", tier = tier("headMax"), label = "UI_ItemStatsExpanded_HeadMax",
            value = v.headMax, decimals = 0, highGood = true, range = range("headMax") })
        add({ id = "headLoss", kind = "bar", tier = tier("headLoss"), label = "UI_ItemStatsExpanded_HeadLoss",
            value = v.headLoss, mod = F.conditionLossPercent(item:getHeadConditionLowerChance(), maint),
            unit = "percent", decimals = 1, highGood = false, range = range("headLoss") })
    end
    return rows, know
end

return M
