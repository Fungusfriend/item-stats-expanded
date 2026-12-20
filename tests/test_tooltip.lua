-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

-- Tooltip.lua: value text for rows (pairs, units, bonuses), numbers beside vanilla's bars, the keys, and that the
-- render falls back to the previous one when there's nothing to add. Run tests/run-tests.ps1.
local T = dofile(((arg[0]:gsub("\\", "/"):match("^(.*)/[^/]+$")) or ".") .. "/stubs.lua")(arg)
local check, near = T.check, T.near

-- ISToolTipInv stub: the render the mod wraps.
local previousCalls = 0
ISToolTipInv = { render = function(self) previousCalls = previousCalls + 1 end }
package.preload["ISUI/ISToolTipInv"] = function() return ISToolTipInv end
getCore = function()
    return {
        getGoodHighlitedColor = function() return nil end, getBadHighlitedColor = function() return nil end,
        getOptionTooltipFont = function() return "Small" end, getOptionShowItemModInfo = function() return false end,
        getScreenWidth = function() return 1000 end, getScreenHeight = function() return 800 end,
    }
end

require "ItemStatsExpanded/Tooltip"
local ISE = ItemStatsExpanded
local Tt = ISE.Tooltip
local TIER = ISE.TIER

-- Pairs
local dmg = { decimals = 2, range = { min = 0, max = 4 }, rangeLow = { min = 0, max = 4 } }
check("pair exact", Tt.formatRowValue(dmg, 0.8, 1.5, TIER.EXACT) == "UI_ItemStatsExpanded_Range|0.8|1.5")
check("pair coarse widens outward to steps of 1", Tt.formatRowValue(dmg, 0.8, 1.5, TIER.COARSE) == "UI_ItemStatsExpanded_Range|0|2")
check("pair fine: steps of 0.2", Tt.formatRowValue(dmg, 0.8, 1.5, TIER.FINE) == "UI_ItemStatsExpanded_Range|0.8|1.6")
check("pair at bar tier: no text", Tt.formatRowValue(dmg, 0.8, 1.5, TIER.BAR) == nil)

-- Lengths follow the units option (feet by default).
local reach = { unit = "length", decimals = 1, range = { min = 0, max = 3 } }
check("length exact in feet", Tt.formatRowValue(reach, 1, nil, TIER.EXACT) == "3.3 UI_ItemStatsExpanded_Unit_ft")
check("speed prefix", Tt.formatRowValue({ decimals = 2, prefix = "x", range = { min = 0.8, max = 1.6 } }, 1.04, nil,
    TIER.EXACT) == "x1.04")
check("bar fraction of a pair uses its middle", near(Tt.barFraction({ value = 1, value2 = 3, range = { min = 0, max = 4 },
    rangeLow = { min = 0, max = 4 } }), 0.5))

-- Keys
T.keysDown = {}
check("no key: sections hidden", not ISE.Options.sectionVisible("Melee"))
T.keysDown[42] = true
check("Shift shows them", ISE.Options.sectionVisible("Melee"))
check("Shift keeps bonuses", ISE.Options.showBonuses())
T.keysDown = { [56] = true }
check("Alt alone shows them", ISE.Options.sectionVisible("Melee"))
check("Alt hides bonuses", not ISE.Options.showBonuses())
T.keysDown = {}

-- Render falls back when there's nothing to add.
previousCalls = 0
getPlayer = function() return T.player({}) end
ISToolTipInv.render({ item = nil, tooltip = nil })
check("no item: previous render runs", previousCalls == 1)
local plain = T.obj({}, { "Clothing" })
ISToolTipInv.render({ item = plain, tooltip = { getCharacter = function() return T.player({}) end } })
check("an item the mod doesn't cover: previous render runs", previousCalls == 2)

-- renderWith: the previous render runs with a bigger box, in either load order.
local PanelClass = {}
PanelClass.__index = PanelClass
function PanelClass:setX(x) self.x = x end
function PanelClass:setY(y) self.y = y end
function PanelClass:getX() return self.x end
function PanelClass:getY() return self.y end
function PanelClass:setWidth(w) self.width = w end
function PanelClass:setHeight(h) self.height = h end
local function newPanel()
    local tip = { x = 0, y = 0 }
    function tip:getWidth() return 200 end
    function tip:getHeight() return 100 end
    function tip:setX(x) self.x = x end
    function tip:setY(y) self.y = y end
    function tip:getX() return self.x end
    function tip:getY() return self.y end
    return setmetatable({ x = 0, y = 0, width = 0, height = 0, tooltip = tip }, PanelClass)
end
-- What vanilla's render does with the box: place it, size it, then draw with self.width and self.height.
local function vanillaLike(x, y)
    return function(self)
        self.tooltip:setX(x); self.tooltip:setY(y)
        self:setX(x); self:setY(y)
        self:setWidth(self.tooltip:getWidth())
        self:setHeight(self.tooltip:getHeight())
        self.drawnW, self.drawnH = self.width, self.height
    end
end
local function newCtx(extraW, extraH)
    local ctx = { measured = nil, drawnAt = nil }
    function ctx.measure(tw, th) ctx.measured = { tw, th } return extraW, extraH end
    function ctx.draw(_, vanillaHeight) ctx.drawnAt = vanillaHeight end
    return ctx
end

local p1, c1 = newPanel(), newCtx(30, 50)
Tt.renderWith(p1, vanillaLike(100, 100), c1)
check("renderWith: measured vanilla's size", c1.measured[1] == 200 and c1.measured[2] == 100)
check("renderWith: vanilla draws the enlarged box", p1.drawnW == 230 and p1.drawnH == 150)
check("renderWith: rows drawn below vanilla's height", c1.drawnAt == 100)
check("renderWith: shadows removed afterwards", rawget(p1, "setWidth") == nil and rawget(p1, "setHeight") == nil)

-- A mod loaded earlier wraps vanilla; it sees the enlarged box when vanilla returns.
local p2, c2 = newPanel(), newCtx(0, 50)
local seenH
local function earlierWrapper(self) vanillaLike(100, 100)(self) seenH = self.height end
Tt.renderWith(p2, earlierWrapper, c2)
check("renderWith: an earlier wrapper sees the enlarged height", seenH == 150 and c2.drawnAt == 100)

-- A mod loaded earlier resizes the box again after vanilla returns: the extra room is added once.
local p2b, c2b = newPanel(), newCtx(30, 50)
Tt.renderWith(p2b, function(self)
    vanillaLike(100, 100)(self)
    self:setWidth(self.width + 10)
    self:setHeight(self.height + 20)
end, c2b)
check("renderWith: a later resize isn't enlarged again", p2b.width == 240 and p2b.height == 170)
check("renderWith: rows still drawn at vanilla's height", c2b.drawnAt == 100)

local p3, c3 = newPanel(), newCtx(30, 50)
Tt.renderWith(p3, vanillaLike(900, 700), c3)
check("renderWith: pushed back inside the right edge", p3.x == 1000 - 230 - 1 and p3.tooltip.x == p3.x)
check("renderWith: pushed back inside the bottom edge", p3.y == 800 - 150 - 1 and p3.tooltip.y == p3.y)

local p4, c4 = newPanel(), newCtx(30, 50)
Tt.renderWith(p4, function() end, c4)
check("renderWith: nothing drawn when the box was never sized", c4.drawnAt == nil)

local p5, c5 = newPanel(), newCtx(30, 50)
local okErr = pcall(Tt.renderWith, p5, function(self) self:setWidth(1) error("boom") end, c5)
check("renderWith: an error is passed on", not okErr)
check("renderWith: shadows removed after an error", rawget(p5, "setWidth") == nil and rawget(p5, "setHeight") == nil)

-- Numbers beside vanilla's bars.
ISE.Knowledge._setCraftPerks({})
ISE.Knowledge._set("melee", { damageMin = { min = 0, max = 4 }, damageMax = { min = 0, max = 4 } })
local bat = T.obj({ BloodLevel = 0.43, Sharpness = 0.5, Condition = 7, ConditionMax = 10, MinDamage = 0.8, MaxDamage = 1.5,
    isRanged = false, FullType = "Base.BaseballBat", ModData = {}, isOfWeaponCategory = function(self, c) return c == "BLUNT" end },
    { "HandWeapon" })
check("blood shown to 5%", Tt.vanillaBarText("blood", bat, T.player({})) == "UI_ItemStatsExpanded_Range|40|45%")
check("condition hidden without Maintenance", Tt.vanillaBarText("condition", bat, T.player({})) == nil)
check("condition exact at Maintenance 6", Tt.vanillaBarText("condition", bat, T.player({ Maintenance = 6 })) == "7 / 10")
check("condition coarse at Maintenance 2", Tt.vanillaBarText("condition", bat, T.player({ Maintenance = 2 }))
    == "UI_ItemStatsExpanded_Range|60|80%")
check("damage exact at Long Blunt 8", Tt.vanillaBarText("damage", bat, T.player({ Blunt = 8 }))
    == "UI_ItemStatsExpanded_Range|0.8|1.5")
local soda = T.obj({ ThirstChange = -0.3, StressChange = 0, BoredomChange = 0, UnhappyChange = 0, EnduranceChange = 0,
    FatigueChange = 0 }, { "Food" })
check("thirst hidden at Cooking 0", Tt.vanillaBarText("thirst", soda, T.player({})) == nil)
check("thirst exact at Cooking 6", Tt.vanillaBarText("thirst", soda, T.player({ Cooking = 6 })) == "-30")
local candy = T.obj({ BoredomChange = 0, UnhappyChange = -10, ThirstChange = 0, StressChange = 0, EnduranceChange = 0,
    FatigueChange = 0 }, { "Food" })
check("negative unhappiness has no plus", Tt.vanillaBarText("unhappiness", candy, T.player({ Cooking = 6 })) == "-10")
local salty = T.obj({ ThirstChange = 0.1, StressChange = 0, BoredomChange = 0, UnhappyChange = 0, EnduranceChange = 0,
    FatigueChange = 0 }, { "Food" })
check("positive thirst gets a plus", Tt.vanillaBarText("thirst", salty, T.player({ Cooking = 6 })) == "+10")

T.done()
