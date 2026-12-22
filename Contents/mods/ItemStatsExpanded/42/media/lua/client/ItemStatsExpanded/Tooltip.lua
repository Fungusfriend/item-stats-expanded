-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

--[[
    Draws the mod's part of an item tooltip:
    - a section under vanilla's tooltip, one row per stat: label, a bar placed between the game's lowest and highest
      value for that stat, and the value at the precision the player's skills allow; skill bonuses follow in green;
    - numbers beside vanilla's own bars (condition, damage, thirst, ...), where vanilla shows none.

    ISToolTipInv:render is wrapped. While there's nothing to add (no key held, nothing known, an item the mod doesn't
    cover) it runs the previous render unchanged. Otherwise it runs the previous render with a bigger box (see
    T.renderWith), so other mods' wrappers of render keep working in either load order.
]]

require "ISUI/ISToolTipInv"
require "ItemStatsExpanded/Core"
require "ItemStatsExpanded/Formulas_TIS"
require "ItemStatsExpanded/Options"
require "ItemStatsExpanded/Stats_Melee"
require "ItemStatsExpanded/Stats_Firearm"
require "ItemStatsExpanded/Stats_Food"
require "ItemStatsExpanded/VanillaLayout_TIS"
local ISE = ItemStatsExpanded
local O = ISE.Options

local T = {}
ISE.Tooltip = T

local BAR_W = 80
local LABEL_R, LABEL_G, LABEL_B = 1, 1, 0.8
local NEUTRAL_R, NEUTRAL_G, NEUTRAL_B = 0.6, 0.7, 1.0

-- Food effect numbers (thirst, stress, ...) beside vanilla's bars: Cooking levels for { -, coarse, fine, exact }.
T.FOOD_EFFECT_TIERS = { nil, 2, 4, 6 }

--[[ Formatting ]]

local function unitSuffix(unit)
    if unit == "length" then return " " .. getText("UI_ItemStatsExpanded_Unit_" .. O.units()) end
    if unit == "percent" then return "%" end
    if unit == "days" then return " " .. getText("UI_ItemStatsExpanded_Unit_days") end
    return ""
end

local function convert(v, unit)
    if v == nil then return nil end
    if unit == "length" then return ISE.convertLength(v, O.units()) end
    return v
end

local function rangeFmt(a, b) return getText("UI_ItemStatsExpanded_Range", a, b) end

-- The spread a stat is compared against, in display units.
local function spread(row)
    local lowR, highR = row.rangeLow or row.range, row.range
    local lo = lowR and convert(lowR.min, row.unit) or 0
    local hi = highR and convert(highR.max, row.unit) or 0
    return lo, hi
end

-- Text for a value (and optional second value of a min-max pair) at a tier.
function T.formatRowValue(row, v, v2, tier)
    if v == nil then return nil end
    local lo, hi = spread(row)
    local spec = { min = lo, max = hi, decimals = row.decimals, suffix = unitSuffix(row.unit), rangeFmt = rangeFmt }
    local prefix = row.prefix or ""
    v, v2 = convert(v, row.unit), convert(v2, row.unit)
    if v2 == nil then
        local s = ISE.formatValue(v, tier, spec)
        return s and (prefix .. s) or nil
    end
    if tier < ISE.TIER.COARSE then return nil end
    if tier >= ISE.TIER.EXACT then
        return rangeFmt(ISE.formatNumber(v, row.decimals or 0), ISE.formatNumber(v2, row.decimals or 0)) .. spec.suffix
    end
    local step = ISE.stepFor(tier, lo, hi)
    local d = ISE.decimalsFor(step)
    local a = math.floor(v / step + 1e-9) * step
    local b = math.ceil(v2 / step - 1e-9) * step
    if b <= a then b = a + step end
    return rangeFmt(ISE.formatNumber(a, d), ISE.formatNumber(b, d)) .. spec.suffix
end

function T.barFraction(row)
    local lo, hi = spread(row)
    local v = convert(row.value, row.unit)
    if row.value2 then v = (v + convert(row.value2, row.unit)) / 2 end
    return ISE.barFraction(v, lo, hi)
end

local function barColor(row, f)
    if row.neutral then return NEUTRAL_R, NEUTRAL_G, NEUTRAL_B end
    local goodness = row.highGood == false and (1 - f) or f
    local br, bg, bb = ISE.badColor()
    local gr, gg, gb = ISE.goodColor()
    return ISE.lerp(br, gr, goodness), ISE.lerp(bg, gg, goodness), ISE.lerp(bb, gb, goodness)
end

--[[ Rows for an item ]]

local function sectionRows(item, player)
    if ISE.Melee.isMelee(item) then
        if not ISE.sandbox("EnableMelee") or not O.sectionVisible("Melee") then return nil end
        return (ISE.Melee.rows(item, player))
    end
    if ISE.Firearm.isFirearm(item) then
        if not ISE.sandbox("EnableFirearm") or not O.sectionVisible("Firearm") then return nil end
        return (ISE.Firearm.rows(item, player))
    end
    if ISE.Food.isFood(item) then
        if not ISE.sandbox("EnableFood") or not O.sectionVisible("Food") then return nil end
        return (ISE.Food.rows(item, player))
    end
    return nil
end

-- Builds each row's text: { label, text, bonus (green), fraction, color }.
local function layoutRows(rows, showBonus)
    local out = {}
    for _, row in ipairs(rows) do
        local r = { label = getText(row.label) .. ":" }
        if row.kind == "text" then
            r.text = row.text
            if row.bad then r.textColor = { ISE.badColor() } end
        else
            r.fraction = T.barFraction(row)
            r.text = T.formatRowValue(row, row.value, row.value2, row.tier)
            if showBonus and row.mod ~= nil and r.text then
                local bonus = T.formatRowValue(row, row.mod, row.mod2, row.tier)
                if bonus and bonus ~= r.text then r.bonus = "(" .. bonus .. ")" end
            end
            if r.fraction then r.color = { barColor(row, r.fraction) } end
        end
        if r.text or r.fraction then out[#out + 1] = r end
    end
    return out
end

--[[ Numbers beside vanilla's bars ]]

local function percentText(f, tier)
    if f == nil then return nil end
    return ISE.formatValue(f * 100, tier, { min = 0, max = 100, decimals = 0, suffix = "%", rangeFmt = rangeFmt })
end

local function signed(s, v)
    if s and v > 0 and s:sub(1, 1) ~= "+" then return "+" .. s end
    return s
end

local function meleeTiers(item, player)
    local know = ISE.Melee.knowledge(item, player)
    local offset = ISE.offset("Melee")
    local S = ISE.Melee.STATS
    return {
        care = ISE.tierFor(know.care, S.condMax.t, offset),
        head = ISE.tierFor(know.care, S.headMax.t, offset),
        damage = ISE.tierFor(know.use, S.damage.t, offset),
    }
end

-- Text for one of vanilla's bars, or nil.
function T.vanillaBarText(id, item, player)
    local FINE = ISE.TIER.FINE
    if id == "blood" then return percentText(item:getBloodLevel(), FINE) end
    if id == "lineCondition" then
        local v = tonumber(item:getModData().fishing_LineCondition)
        return v and percentText(v, FINE) or nil
    end
    if id == "cooking" then
        local ct, mtc, mtb = item:getCookingTime(), item:getMinutesToCook(), item:getMinutesToBurn()
        local f = ct > mtc and (ct - mtc) / (mtb - mtc) or ct / mtc
        return percentText(f, FINE)
    end
    if id == "freezing" then return percentText(item:getFreezingTime() / 100, FINE) end

    if instanceof(item, "HandWeapon") then
        if item:isRanged() then
            local know = ISE.Firearm.knowledge(item, player)
            local offset = ISE.offset("Firearm")
            if id == "damage" then
                local row = { decimals = 2, range = ISE.Knowledge.range("firearm", "damageMax"),
                    rangeLow = ISE.Knowledge.range("firearm", "damageMin") }
                return T.formatRowValue(row, item:getMinDamage(), item:getMaxDamage(),
                    ISE.tierFor(know, ISE.Firearm.STATS.damage, offset))
            end
            if id == "range" then
                local aiming = ISE.perkLevel(player, "Aiming")
                local v = ISE.Formulas.firearmMaxRange(item:getMaxRange(), item:getAimingPerkRangeModifier(), aiming)
                local row = { unit = "length", decimals = 1, range = ISE.Knowledge.range("firearm", "rangeMax") }
                return T.formatRowValue(row, v, nil, ISE.tierFor(know, ISE.Firearm.STATS.rangeMax, offset))
            end
        end
        local tiers = meleeTiers(item, player)
        if id == "sharpness" then return percentText(item:getSharpness(), tiers.care) end
        if id == "condition" or id == "headCondition" then
            local head = id == "headCondition"
            local tier = head and tiers.head or tiers.care
            local cur = head and item:getHeadCondition() or item:getCondition()
            local max = head and item:getHeadConditionMax() or item:getConditionMax()
            if tier >= ISE.TIER.EXACT then return tostring(cur) .. " / " .. tostring(max) end
            if max <= 0 then return nil end
            return percentText(cur / max, tier)
        end
        if id == "damage" then
            local row = { decimals = 2, range = ISE.Knowledge.range("melee", "damageMax"),
                rangeLow = ISE.Knowledge.range("melee", "damageMin") }
            return T.formatRowValue(row, item:getMinDamage(), item:getMaxDamage(), tiers.damage)
        end
        return nil
    end

    if instanceof(item, "Food") then
        local tier = ISE.tierFor(ISE.perkLevel(player, "Cooking"), T.FOOD_EFFECT_TIERS, ISE.offset("Food"))
        local values = {
            thirst = { item:getThirstChange() * 100, -100, 100 },
            endurance = { item:getEnduranceChange() * 100, -100, 100 },
            stress = { item:getStressChange() * 100, -100, 100 },
            boredom = { item:getBoredomChange(), -100, 100 },
            unhappiness = { item:getUnhappyChange(), -100, 100 },
            fatigue = { item:getFatigueChange() * 100, -100, 100 },
        }
        local e = values[id]
        if not e then return nil end
        local s = ISE.formatValue(e[1], tier, { min = e[2], max = e[3], decimals = 0, rangeFmt = rangeFmt })
        return signed(s, e[1])
    end
    return nil
end

--[[ Measuring and drawing ]]

-- What to add to this tooltip, or nil to leave it to vanilla.
function T.prepare(panel)
    local item = panel.item
    if not item then return nil end
    local player = panel.tooltip and panel.tooltip:getCharacter() or getPlayer()
    if not player then return nil end

    local ok, rows = pcall(sectionRows, item, player)
    if not ok then rows = nil end
    rows = rows and layoutRows(rows, O.showBonuses()) or nil
    if rows and #rows == 0 then rows = nil end

    local overlays = nil
    if ISE.sandbox("EnableVanillaNumbers") and O.sectionVisible("VanillaNumbers") then
        local pred = ISE.VanillaLayout.predict(item, panel.tooltip, player)
        if pred then
            local okGeo, geo = pcall(ISE.VanillaLayout.geometry, pred, panel.tooltip)
            if okGeo and geo then
                local list = {}
                for _, bar in ipairs(geo.bars) do
                    local okText, s = pcall(T.vanillaBarText, bar.id, item, player)
                    if okText and s then list[#list + 1] = { bar = bar, text = s } end
                end
                if #list > 0 then overlays = { height = geo.height, list = list, padX = geo.padX } end
            end
        end
    end

    if not rows and not overlays then return nil end
    return { rows = rows, overlays = overlays }
end

function T.makeContext(panel, data)
    local tooltip = panel.tooltip
    local font = tooltip:getFont()
    local ls = tooltip:getLineSpacing()
    local tm = getTextManager()
    local padX = tm:MeasureStringX(font, "0")
    local padY = math.floor(padX / 2)
    local gap = math.max(tm:MeasureStringX(font, "W"), 8)
    local ctx = {}
    local overlaysOn = false

    function ctx.measure(tw, th)
        local width, extraH = tw, 0
        -- Numbers beside vanilla's bars: only when the predicted layout matches what vanilla measured.
        overlaysOn = data.overlays ~= nil and data.overlays.height == th
        if overlaysOn then
            for _, o in ipairs(data.overlays.list) do
                local right = o.bar.x + o.bar.w + 4 + tm:MeasureStringX(font, o.text) + padX
                if right > width then width = right end
            end
        end
        if data.rows then
            local labelW = 0
            for _, r in ipairs(data.rows) do
                local w = tm:MeasureStringX(font, r.label)
                if w > labelW then labelW = w end
            end
            ctx.labelW = labelW
            for _, r in ipairs(data.rows) do
                local x = padX + labelW + gap
                if r.fraction then x = x + BAR_W + 4 end
                if r.text then x = x + tm:MeasureStringX(font, r.text) end
                if r.bonus then x = x + 4 + tm:MeasureStringX(font, r.bonus) end
                if x + padX > width then width = x + padX end
            end
            extraH = padY + #data.rows * ls + padY
        end
        return width - tw, extraH
    end

    function ctx.draw(self, vanillaHeight)
        local dx = self.tooltip:getX() - self:getX()
        local dy = self.tooltip:getY() - self:getY()
        if overlaysOn then
            for _, o in ipairs(data.overlays.list) do
                self:drawText(o.text, dx + o.bar.x + o.bar.w + 4, dy + o.bar.rowY, 1, 1, 1, 1, font)
            end
        end
        if not data.rows then return end
        local gr, gg, gb = ISE.goodColor()
        local y = dy + vanillaHeight
        self:drawRect(dx + padX, y, self.width - 2 * padX - dx, 1, 0.4, 0.4, 0.4, 0.4)
        y = y + padY
        for _, r in ipairs(data.rows) do
            local x = dx + padX
            self:drawText(r.label, x, y, LABEL_R, LABEL_G, LABEL_B, 1, font)
            x = x + ctx.labelW + gap
            if r.fraction then
                local by = y + math.floor(ls / 2) - 1
                local bh = ISE.VanillaLayout.barHeight()
                self:drawRect(x, by, BAR_W, bh, 0.25, 0.3, 0.3, 0.3)
                local c = r.color or { 1, 1, 1 }
                self:drawRect(x, by, math.max(1, math.floor(BAR_W * r.fraction + 0.5)), bh, 1, c[1], c[2], c[3])
                x = x + BAR_W + 4
            end
            if r.text then
                local c = r.textColor or { 1, 1, 1 }
                self:drawText(r.text, x, y, c[1], c[2], c[3], 1, font)
                x = x + tm:MeasureStringX(font, r.text)
            end
            if r.bonus then
                self:drawText(r.bonus, x + 4, y, gr, gg, gb, 1, font)
            end
            y = y + ls
        end
    end

    return ctx
end

--[[
    Runs the previous render (vanilla's, or another mod's wrapper of it) with room for the mod's rows.

    Vanilla's render measures its tooltip, places the box, then sizes it with self:setWidth and self:setHeight before
    drawing the background with self.width and self.height and the tooltip on top. For this one call, setWidth and
    setHeight are shadowed on the panel itself: the first adds the extra width, the second the extra height, and each
    moves the box back onto the screen if the extra room pushed it off. Each shadow acts once and then removes
    itself, so a wrapper that resizes the box again after vanilla's render (to add its own rows) gets the plain
    setWidth and setHeight, and the extra room isn't added twice. So every wrapper in the chain, loaded before
    or after this mod, sees and draws the enlarged box. The mod draws its rows when the chain returns. If nothing in
    the chain called setWidth and setHeight (a context menu is open, or a mod replaced render outright), it draws
    nothing.
]]
function T.renderWith(panel, previous, ctx)
    local ownW, ownH = rawget(panel, "setWidth"), rawget(panel, "setHeight")
    local classW, classH = panel.setWidth, panel.setHeight
    local vanillaW, vanillaH
    local extraW, extraH = 0, 0
    local sized = false

    local function screen()
        local core = getCore()
        return core:getScreenWidth(), core:getScreenHeight()
    end

    panel.setWidth = function(self, w)
        rawset(self, "setWidth", ownW)
        vanillaW = self.tooltip:getWidth()
        vanillaH = self.tooltip:getHeight()
        extraW, extraH = ctx.measure(vanillaW, vanillaH)
        classW(self, w + extraW)
        local sw = screen()
        local x = self:getX()
        if x + self.width > sw - 1 then
            x = math.max(0, sw - self.width - 1)
            self.tooltip:setX(x)
            self:setX(x)
        end
    end
    panel.setHeight = function(self, h)
        rawset(self, "setHeight", ownH)
        classH(self, h + extraH)
        local _, sh = screen()
        local y = self:getY()
        if y + self.height > sh - 1 then
            y = math.max(0, sh - self.height - 1)
            self.tooltip:setY(y)
            self:setY(y)
        end
        sized = vanillaH ~= nil
    end

    local ok, err = pcall(previous, panel)
    rawset(panel, "setWidth", ownW)
    rawset(panel, "setHeight", ownH)
    if not ok then error(err, 0) end
    if sized then ctx.draw(panel, vanillaH) end
end

local previousRender = ISToolTipInv.render

---@diagnostic disable-next-line: duplicate-set-field
function ISToolTipInv:render()
    local ok, data = pcall(T.prepare, self)
    if not ok or not data then return previousRender(self) end
    return T.renderWith(self, previousRender, T.makeContext(self, data))
end

return T
