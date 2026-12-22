-- NOT licensed under the GPL, unlike the rest of this mod. This file ports Java code from Project Zomboid
-- (zombie.CombatManager.getDamage and processMaintenanceCheck, IsoGameCharacter.calculateCombatSpeed, getHittingMod,
-- getWeaponLevel, and getMaintenanceMod, IsoPlayer.calculateCritChance, HandWeapon.getDamageMod and getMaxRange,
-- InventoryItem.damageCheck and headConditionCheck, CombatManager.calculateHitChanceData, Food.getFoodRotSpeed),
-- which is Copyright (C) The Indie Stone. Lua port: 2026 Fungusfriend.
--
-- Additional permission under GNU GPL version 3 section 7: If you modify this mod, or any covered work, by
-- combining it with this file (or a modified version of it), containing parts covered by the terms of Project
-- Zomboid's licence, the licensors of this mod grant you additional permission to convey the resulting work.

--[[
    Checked against build 27379912. Only the parts a tooltip can show are ported: what depends on the target,
    the distance, moodles, injuries, weather, or a random roll is left out, and each function says what it assumes.
    The weapon is assumed to be held the way it's meant to be (a two-handed weapon in both hands).
]]

require "ItemStatsExpanded/Core"
local ISE = ItemStatsExpanded

local F = {}
ISE.Formulas = F

-- Food.getFoodRotSpeed: SandboxOptions.FoodRotSpeed 1..5 -> how much faster food ages.
ISE.ROT_SPEED = { [1] = 1.7, [2] = 1.4, [3] = 1.0, [4] = 0.7, [5] = 0.4 }

-- Weapon categories and the perk each trains, in the order IsoGameCharacter.getWeaponLevel adds them.
F.CATEGORY_PERKS = {
    { cat = "AXE", perk = "Axe" },
    { cat = "SPEAR", perk = "Spear" },
    { cat = "SMALL_BLADE", perk = "SmallBlade" },
    { cat = "LONG_BLADE", perk = "LongBlade" },
    { cat = "BLUNT", perk = "Blunt" },
    { cat = "SMALL_BLUNT", perk = "SmallBlunt" },
}

-- calculateCritChance picks the skill by category in this order; the last match wins, Blunt if none.
F.CRIT_SKILL_ORDER = { "AXE", "LONG_BLADE", "SPEAR", "SMALL_BLADE", "SMALL_BLUNT" }

local function perkFor(cat)
    for _, e in ipairs(F.CATEGORY_PERKS) do
        if e.cat == cat then return e.perk end
    end
    return nil
end

-- cats: a set { AXE = true, ... } of the weapon's categories. level(perkName) -> int.
-- getWeaponLevel: sum of the levels of every category the weapon has, at most 10. The game reads the weapon in the
-- primary hand; the port reads the weapon the tooltip is for.
function F.weaponLevel(cats, level)
    local total, any = 0, false
    for _, e in ipairs(F.CATEGORY_PERKS) do
        if cats[e.cat] then
            total = total + level(e.perk)
            any = true
        end
    end
    if not any then return 0 end
    if total > 10 then total = 10 end
    return total
end

-- getHittingMod: Strength 0 -> 0.75, then 0.05 per level, 5 -> 1.0, 10 -> 1.25.
function F.hittingMod(strength)
    if strength >= 1 and strength <= 10 then return 0.75 + 0.05 * strength end
    return 0.75
end

-- HandWeapon.getDamageMod: Long Blunt, Axe, and Spear weapons do x1.1 damage at levels 3-6 and x1.2 at 7+.
function F.damageMod(cats, level)
    local checks = { { "BLUNT", "Blunt" }, { "AXE", "Axe" }, { "SPEAR", "Spear" } }
    for _, c in ipairs(checks) do
        if cats[c[1]] then
            local lvl = level(c[2])
            if lvl >= 3 and lvl <= 6 then return 1.1 end
            if lvl >= 7 then return 1.2 end
        end
    end
    return 1.0
end

--[[
    CombatManager.getDamage (melee): Rand(min, max) x getDamageMod x getHittingMod x the traits' damage modifier.
    Without modifiers: the script's min and max. Pain in the arms and the two-handed-in-one-hand rule are left out.
    p = { cats, level(perk), strength, traitMod }
]]
function F.meleeDamage(minDmg, maxDmg, p)
    if not p then return minDmg, maxDmg end
    local m = F.damageMod(p.cats, p.level) * F.hittingMod(p.strength or 5) * (p.traitMod or 1)
    return minDmg * m, maxDmg * m
end

--[[
    IsoGameCharacter.calculateCombatSpeed, as a multiplier of the attack animation's speed:
      0.8 x baseSpeed + weaponLevel x 0.03 + Fitness x 0.02, x Rand(1.1, 1.2), clamped to 0.8..1.6.
    The random roll is taken at its middle (1.15). Moodles, injuries, temperature, a bag in the other hand, and the
    heavy two-handed bonus are left out. Without modifiers: skill and Fitness 0.
]]
function F.attackSpeed(baseSpeed, weaponLevel, fitness)
    local s = 0.8 * (baseSpeed or 1) + (weaponLevel or 0) * 0.03 + (fitness or 0) * 0.02
    s = s * 1.15
    if s > 1.6 then s = 1.6 end
    if s < 0.8 then s = 0.8 end
    return s
end

-- Lore toughness changes crit chance against zombies: Tough (1) -6, Fragile (3) +6.
function F.toughnessCritBonus()
    local lore = SandboxVars and SandboxVars.ZombieLore
    local t = lore and tonumber(lore.Toughness)
    if t == 1 then return -6 end
    if t == 3 then return 6 end
    return 0
end

--[[
    IsoPlayer.calculateCritChance, melee against a zombie: the weapon's chance + 3 x the weapon skill, clamped to
    10..90 (percent). The skill is the last of Axe, Long Blade, Spear, Short Blade, Short Blunt the weapon has, else
    Long Blunt. Full charge and no moodles assumed. skillLevel nil = without modifiers.
]]
function F.meleeCritChance(baseChance, skillLevel)
    local c = (baseChance or 0) + (skillLevel or 0) * 3 + F.toughnessCritBonus()
    if c < 10 then c = 10 elseif c > 90 then c = 90 end
    return c
end

function F.critSkillPerk(cats)
    local perk = "Blunt"
    for _, cat in ipairs(F.CRIT_SKILL_ORDER) do
        if cats[cat] then perk = perkFor(cat) or perk end
    end
    return perk
end

--[[
    IsoPlayer.calculateCritChance, firearm: the weapon's chance + AimingPerkCritModifier x Aiming, +10 with
    Marksman. The distance, aiming time, moodle, weather, and movement terms are left out, so this is the chance at
    the best distance while standing still. Not clamped by the game.
]]
function F.firearmCritChance(baseChance, critPerAiming, aiming, marksman)
    local c = (baseChance or 0) + (critPerAiming or 0) * (aiming or 0) + F.toughnessCritBonus()
    if marksman then c = c + 10 end
    return c
end

-- CombatManager.calculateHitChanceData: the weapon's hit chance + AimingPerkHitChanceModifier x Aiming, before
-- distance and other penalties. Shown capped at 100.
function F.firearmHitChance(baseChance, hitPerAiming, aiming)
    local c = (baseChance or 0) + (hitPerAiming or 0) * (aiming or 0)
    if c > 100 then c = 100 end
    return c
end

-- HandWeapon.getMaxRange(owner), firearm: maxRange + AimingPerkRangeModifier x Aiming / 2.
function F.firearmMaxRange(maxRange, rangePerAiming, aiming)
    return (maxRange or 0) + (rangePerAiming or 0) * ((aiming or 0) / 2)
end

-- getMaintenanceMod: Maintenance + weaponLevel / 2 (integer division).
function F.maintenanceMod(maintenance, weaponLevel)
    return (maintenance or 0) + math.floor((weaponLevel or 0) / 2)
end

--[[
    InventoryItem.damageCheck / headConditionCheck from CombatManager.processMaintenanceCheck, a hit on a zombie:
    the condition drops with a 1 in (lowerChance + maintenanceMod) chance. Percent per hit.
]]
function F.conditionLossPercent(lowerChance, maintenanceMod)
    local n = math.floor((lowerChance or 0) + (maintenanceMod or 0))
    if n < 1 then n = 1 end
    return 100 / n
end

return F
