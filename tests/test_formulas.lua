-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

-- Formulas_TIS.lua: the ported combat formulas, checked against values worked out by hand from the game's bytecode
-- (build 27379912). Run tests/run-tests.ps1.
local T = dofile(((arg[0]:gsub("\\", "/"):match("^(.*)/[^/]+$")) or ".") .. "/stubs.lua")(arg)
local check, near = T.check, T.near
require "ItemStatsExpanded/Core"
require "ItemStatsExpanded/Formulas_TIS"
local F = ItemStatsExpanded.Formulas

local function levels(t) return function(perk) return t[perk] or 0 end end

-- getHittingMod
check("Strength 0 -> 0.75", near(F.hittingMod(0), 0.75))
check("Strength 5 -> 1.0", near(F.hittingMod(5), 1.0))
check("Strength 10 -> 1.25", near(F.hittingMod(10), 1.25))

-- getDamageMod
check("Long Blunt 2 -> 1.0", near(F.damageMod({ BLUNT = true }, levels({ Blunt = 2 })), 1.0))
check("Long Blunt 3 -> 1.1", near(F.damageMod({ BLUNT = true }, levels({ Blunt = 3 })), 1.1))
check("Long Blunt 6 -> 1.1", near(F.damageMod({ BLUNT = true }, levels({ Blunt = 6 })), 1.1))
check("Long Blunt 7 -> 1.2", near(F.damageMod({ BLUNT = true }, levels({ Blunt = 7 })), 1.2))
check("Short Blade gets no damage bonus", near(F.damageMod({ SMALL_BLADE = true }, levels({ SmallBlade = 10 })), 1.0))
check("Axe 8 -> 1.2", near(F.damageMod({ AXE = true }, levels({ Axe = 8 })), 1.2))

-- getWeaponLevel
check("weapon level sums categories", F.weaponLevel({ AXE = true, BLUNT = true }, levels({ Axe = 3, Blunt = 4 })) == 7)
check("weapon level is at most 10", F.weaponLevel({ AXE = true, BLUNT = true }, levels({ Axe = 7, Blunt = 6 })) == 10)
check("no category -> 0", F.weaponLevel({}, levels({ Axe = 5 })) == 0)

-- getDamage
local a, b = F.meleeDamage(1, 2, nil)
check("damage without modifiers is the script's", near(a, 1) and near(b, 2))
a, b = F.meleeDamage(1, 2, { cats = { BLUNT = true }, level = levels({ Blunt = 7 }), strength = 10, traitMod = 1 })
check("damage x 1.2 x 1.25", near(a, 1.5) and near(b, 3))

-- calculateCombatSpeed
check("speed: base 1, no skills = 0.8 x 1.15", near(F.attackSpeed(1, 0, 0), 0.92))
check("speed: skills add 0.03 / 0.02 per level before the roll", near(F.attackSpeed(1, 10, 10), (0.8 + 0.3 + 0.2) * 1.15))
check("speed clamped to 1.6", near(F.attackSpeed(3, 10, 10), 1.6))
check("speed clamped to 0.8", near(F.attackSpeed(0.5, 0, 0), 0.8))

-- calculateCritChance (melee)
check("crit: base + 3 per level", near(F.meleeCritChance(20, 5), 35))
check("crit: at least 10", near(F.meleeCritChance(0, nil), 10))
check("crit: at most 90", near(F.meleeCritChance(80, 10), 90))
SandboxVars.ZombieLore.Toughness = 1
check("crit: tough zombies -6", near(F.meleeCritChance(20, 5), 29))
SandboxVars.ZombieLore.Toughness = 3
check("crit: fragile zombies +6", near(F.meleeCritChance(20, 5), 41))
SandboxVars.ZombieLore.Toughness = 2
check("crit skill: Long Blunt when no other category", F.critSkillPerk({ BLUNT = true }) == "Blunt")
check("crit skill: last match wins (Short Blunt after Axe)", F.critSkillPerk({ AXE = true, SMALL_BLUNT = true }) == "SmallBlunt")
check("crit skill: Spear after Long Blade", F.critSkillPerk({ LONG_BLADE = true, SPEAR = true }) == "Spear")

-- Firearms
check("firearm crit: base + per-level x Aiming", near(F.firearmCritChance(20, 3, 4, false), 32))
check("firearm crit: Marksman +10", near(F.firearmCritChance(20, 3, 4, true), 42))
check("hit chance: base + per-level x Aiming", near(F.firearmHitChance(40, 5, 6), 70))
check("hit chance capped at 100", near(F.firearmHitChance(90, 5, 10), 100))
check("max range: + modifier x Aiming / 2", near(F.firearmMaxRange(10, 2, 6), 16))

-- Maintenance
check("maintenance mod: + half the weapon level, rounded down", F.maintenanceMod(3, 5) == 5)
check("condition loss: 1 in (chance + mod)", near(F.conditionLossPercent(10, 0), 10))
check("condition loss with Maintenance", near(F.conditionLossPercent(10, 10), 5))
check("condition loss never above 100%", near(F.conditionLossPercent(0, 0), 100))

T.done()
