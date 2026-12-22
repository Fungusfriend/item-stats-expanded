-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

-- Stats_Melee.lua and Stats_Firearm.lua: which skills reveal a weapon's stats, at what tier, and the skill bonuses.
-- Run tests/run-tests.ps1.
local T = dofile(((arg[0]:gsub("\\", "/"):match("^(.*)/[^/]+$")) or ".") .. "/stubs.lua")(arg)
local check, near = T.check, T.near
require "ItemStatsExpanded/Core"
require "ItemStatsExpanded/Stats_Melee"
require "ItemStatsExpanded/Stats_Firearm"
local ISE = ItemStatsExpanded
local TIER = ISE.TIER
local K = ISE.Knowledge

K._setCraftPerks({ ["Base.BaseballBat"] = { "Carving" }, ["Base.StoneMace"] = { "Masonry" },
    ["Test.TwoSkillClub"] = { "Carving", "Masonry" } })
K._set("melee", {})
K._set("firearm", {})

local function weapon(fields, cats)
    local base = {
        MinDamage = 0.8, MaxDamage = 1.5, MinRange = 0.6, MaxRange = 1.3, BaseSpeed = 1, EnduranceMod = 1,
        CriticalChance = 20, CriticalDamageMultiplier = 2, PushBackMod = 0.5, ConditionMax = 10,
        ConditionLowerChance = 20, hasHeadCondition = false, Perk = Perks.Blunt, AttachmentType = "",
        SwingAnim = "Bat", isTwoHandWeapon = true, FullType = "Base.BaseballBat", isRanged = false,
        isOfWeaponCategory = function(self, c) return cats[c] == true end,
    }
    for k, v in pairs(fields or {}) do base[k] = v end
    return T.obj(base, { "HandWeapon" })
end

local bat = weapon({}, { BLUNT = true })
check("a bat is melee", ISE.Melee.isMelee(bat))

local function rowsFor(w, levels, mod)
    local byId = {}
    local rows, know = ISE.Melee.rows(w, T.player(levels))
    for _, r in ipairs(rows) do byId[r.id] = r end
    return byId, know
end

local r, know = rowsFor(bat, {})
check("no skills: category and slot only", r.category ~= nil and r.damage == nil)
check("no skills: knowledge 0", know.use == 0 and know.care == 0)

r, know = rowsFor(bat, { Carving = 5 })
check("Carving counts for a bat (crafting skill)", know.use == 5)
check("Carving 5: damage fine", r.damage and r.damage.tier == TIER.FINE)
check("Carving counts for upkeep too", know.care == 5)

r, know = rowsFor(bat, { Blunt = 8 })
check("Long Blunt 8: damage exact", r.damage.tier == TIER.EXACT)
check("Long Blunt 8: damage bonus x1.2 at Strength 0 (x0.75)", near(r.damage.mod, 0.8 * 1.2 * 0.75))
check("Long Blunt doesn't help upkeep", know.care == 0 and r.condMax == nil)

r = rowsFor(bat, { Maintenance = 6 })
check("Maintenance 6: max condition exact", r.condMax and r.condMax.tier == TIER.EXACT)
check("Maintenance 6: wear per hit 1 in 20 -> 5%", near(r.condLoss.value, 5))
check("Maintenance 6: wear bonus 1 in 26", near(r.condLoss.mod, 100 / 26))

r = rowsFor(bat, { Blunt = 9 })
check("critical damage fine at 9", r.critMult.tier == TIER.FINE)
check("knockback fine at 9", r.knockback.tier == TIER.FINE)
r = rowsFor(bat, { Blunt = 10 })
check("critical damage exact at 10", r.critMult.tier == TIER.EXACT)
check("knockback exact at 10", r.knockback.tier == TIER.EXACT)
check("animation named", r.animation and r.animation.text == "UI_ItemStatsExpanded_Anim_TwoHandSwing")

SandboxVars.ItemStatsExpanded.MeleeOffset = 3
r = rowsFor(bat, { Blunt = 8 })
check("offset +3: Long Blunt 8 gives damage fine, not exact", r.damage.tier == TIER.FINE)
SandboxVars.ItemStatsExpanded = {}

local mace = weapon({ FullType = "Base.StoneMace", Perk = Perks.SmallBlunt, SwingAnim = "Bat", isTwoHandWeapon = false },
    { SMALL_BLUNT = true })
local _, kMace = rowsFor(mace, { Masonry = 4 })
check("Masonry counts for a stone mace", kMace.use == 4)
_, kMace = rowsFor(mace, { FlintKnapping = 4 })
check("Knapping doesn't count for a stone mace", kMace.use == 0)
-- A made-up item whose recipe uses two skills.
local club = weapon({ FullType = "Test.TwoSkillClub" }, { BLUNT = true })
local _, kClub = rowsFor(club, { Carving = 4 })
check("two crafting skills: the first one alone counts", kClub.use == 4)
_, kClub = rowsFor(club, { Masonry = 4 })
check("two crafting skills: the second one alone counts", kClub.use == 4)
_, kClub = rowsFor(club, { Carving = 2, Masonry = 5 })
check("two crafting skills: the higher one counts", kClub.use == 5)
r = rowsFor(mace, { SmallBlunt = 2 })
check("one-handed swing named", r.animation and r.animation.text == "UI_ItemStatsExpanded_Anim_OneHandSwing")

-- Firearms
local gun = T.obj({
    MinDamage = 1, MaxDamage = 2, MinRangeRanged = 1, MaxRange = 10, AimingPerkRangeModifier = 2, HitChance = 40,
    AimingPerkHitChanceModifier = 5, CriticalChance = 20, AimingPerkCritModifier = 3, SoundRadius = 50,
    PushBackMod = 0.3, FullType = "Base.Pistol", isRanged = true,
}, { "HandWeapon" })
check("a pistol is a firearm", ISE.Firearm.isFirearm(gun) and not ISE.Melee.isMelee(gun))
local function gunRows(levels, traits)
    local byId = {}
    for _, row in ipairs((ISE.Firearm.rows(gun, T.player(levels, traits)))) do byId[row.id] = row end
    return byId
end
local g = gunRows({})
check("Aiming 0: nothing", next(g) == nil)
g = gunRows({ Aiming = 6 })
check("Aiming 6: accuracy fine", g.accuracy.tier == TIER.FINE)
check("Aiming 6: accuracy bonus 40 + 5 x 6", near(g.accuracy.mod, 70))
check("Aiming 6: range bonus 10 + 2 x 3", near(g.rangeMax.mod, 16))
check("critical chance fine at Aiming 9", gunRows({ Aiming = 9 }).critChance.tier == TIER.FINE)
check("critical chance exact at Aiming 10", gunRows({ Aiming = 10 }).critChance.tier == TIER.EXACT)
check("knockback exact at Aiming 10", gunRows({ Aiming = 10 }).knockback.tier == TIER.EXACT)
g = gunRows({ Aiming = 4 }, { MARKSMAN = true })
check("Marksman adds 10 to the crit bonus", near(g.critChance.mod, 20 + 12 + 10))

T.done()
