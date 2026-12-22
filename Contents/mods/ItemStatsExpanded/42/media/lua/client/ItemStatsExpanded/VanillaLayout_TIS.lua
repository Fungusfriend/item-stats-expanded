-- NOT licensed under the GPL, unlike the rest of this mod. This file ports Java code from Project Zomboid
-- (zombie.inventory.InventoryItem.DoTooltipEmbedded, HandWeapon.DoTooltip, Food.DoTooltip,
-- AttributeContainer.DoTooltip, WeaponPart.DoBatteryTooltip, ObjectTooltip.checkFont, ObjectTooltip$Layout.render, and
-- ObjectTooltip$LayoutItem.calcSizes and render), which is Copyright (C) The Indie Stone. Lua port: 2026 Fungusfriend.
--
-- Additional permission under GNU GPL version 3 section 7: If you modify this mod, or any covered work, by
-- combining it with this file (or a modified version of it), containing parts covered by the terms of Project
-- Zomboid's licence, the licensors of this mod grant you additional permission to convey the resulting work.

--[[
    Where vanilla draws each bar of a weapon's or food's tooltip, so the mod can put a number beside it.

    Lua can't read the rows vanilla builds (they live in Java), so this rebuilds the same list of rows: which rows
    the game adds, in order, their labels, and whether each has a value or a bar. It ports only what decides a row's
    presence and size, not what's drawn. From that list it works out the layout the way ObjectTooltip$Layout.render
    does: the bar column starts after the widest label of a row that has a value, and each row is one line high per
    line of text.

    The port can be wrong: a game update, another mod's change, or a case it doesn't cover. So the tooltip checks
    the predicted height against the height vanilla measured, and draws no numbers when they differ (see
    Tooltip.lua). A case the port can't predict at all returns nil.

    Checked against build 27379912.
]]

require "ItemStatsExpanded/Core"
local ISE = ItemStatsExpanded

local L = {}
ISE.VanillaLayout = L

local function try(fn, default)
    local ok, v = pcall(fn)
    if ok then return v end
    return default
end

local function text(key) return getText(key) end

local function debugOption(name)
    return try(function() return isDebugEnabled() and getDebugOptions():getBoolean(name) end, false) and true or false
end

local function hasTag(item, tagName)
    return try(function() return ItemTag[tagName] ~= nil and item:hasTag(ItemTag[tagName]) end, false) and true or false
end

local function countLines(s)
    if not s then return 1 end
    local n = 1
    for _ in string.gmatch(s, "\n") do n = n + 1 end
    return n
end

--[[
    Row list: { label = string, valued = bool, lines = n, bar = id | nil }. bar names which overlay number the row
    gets (see Tooltip.lua); nil = none. A row without a value or bar doesn't move the bar column.
]]
local function newRows()
    local rows = {}
    function rows:label(s) self[#self + 1] = { label = s, valued = false, lines = countLines(s) } end
    function rows:value(s, valueText)
        self[#self + 1] = { label = s, valued = true, lines = math.max(countLines(s), countLines(valueText)) }
    end
    function rows:bar(s, id) self[#self + 1] = { label = s, valued = true, lines = countLines(s), bar = id } end
    return rows
end

-- HandWeapon.DoTooltip
local function weaponRows(item, rows)
    if item:hasSharpness() then rows:bar(text("Tooltip_weapon_Sharpness") .. ":", "sharpness") end
    local condKey = item:hasHeadCondition() and "Tooltip_weapon_HandleCondition" or "Tooltip_weapon_Condition"
    rows:bar(text(condKey) .. ":", "condition")
    if item:hasHeadCondition() then rows:bar(text("Tooltip_weapon_HeadCondition") .. ":", "headCondition") end
    if item:getMaxDamage() > 0 then rows:bar(text("Tooltip_weapon_Damage") .. ":", "damage") end
    if item:getBloodLevel() ~= 0 then rows:bar(text("Tooltip_clothing_bloody") .. ":", "blood") end
    if hasTag(item, "FISHING_ROD") then
        rows:bar(text("Tooltip_fishing_line_Condition") .. ":", "lineCondition")
        rows:value(text("Tooltip_fishing_line") .. ":")
        rows:value(text("Tooltip_fishing_hook") .. ":")
        rows:value(text("Tooltip_fishing_bait") .. ":")
    end
    if item:isRanged() then rows:bar(text("Tooltip_weapon_Range") .. ":", "range") end
    if item:isTwoHandWeapon() and not item:isRequiresEquippedBothHands() then
        rows:label(text("Tooltip_item_TwoHandWeapon"))
    end
    local fireMode = item:getFireMode()
    if fireMode and fireMode ~= "" then rows:value(text("Tooltip_item_FireMode") .. ":") end
    if item:isCantAttackWithLowestEndurance() then rows:label(text("Tooltip_weapon_Unusable_at_max_exertion")) end
    if item:getMaxAmmo() > 0 then
        -- The label is the magazine's or the ammo's name, which vanilla caches on the weapon.
        local name = try(function()
            local mag = item:getMagazineType()
            if mag and mag ~= "" then return instanceItem(mag):getDisplayName() end
            return nil
        end, nil)
        if not name then
            name = try(function() return instanceItem(item:getAmmoType():getItemKey()):getDisplayName() end, nil)
        end
        if not name then return false end
        rows:value(name .. ":")
    end
    if item:isJammed() then
        rows:label(text("Tooltip_weapon_Jammed"))
    elseif item:haveChamber() and not item:isRoundChambered() and item:getCurrentAmmoCount() > 0 then
        rows:label(text(item:isSpentRoundChambered() and "Tooltip_weapon_SpentRoundChambered"
            or "Tooltip_weapon_NoRoundChambered"))
    elseif item:getSpentRoundCount() > 0 then
        rows:value(text("Tooltip_weapon_SpentRounds") .. ":")
    end
    local mag = item:getMagazineType()
    if mag and mag ~= "" then
        rows:label(text(item:isContainsClip() and "Tooltip_weapon_ContainsClip" or "Tooltip_weapon_NoClip"))
    end
    local parts = item:getAllWeaponParts()
    if parts then
        for i = 0, parts:size() - 1 do
            local part = parts:get(i)
            rows:value(text("Tooltip_weapon_" .. part:getPartType()) .. ":")
            if hasTag(part, "USES_BATTERY") and not hasTag(part, "HIDE_REMAINING") then
                rows:bar(text("IGUI_invpanel_Remaining") .. ": ", nil)
            end
        end
    end
    if hasTag(item, "NO_MAINTENANCE_XP") then rows:label(text("Tooltip_weapon_NoMaintenanceXp")) end
    return true
end

-- Food.DoTooltip
local function foodRows(item, rows, player)
    if item:getHungerChange() ~= 0 and not hasTag(item, "HIDE_HUNGER_CHANGE") then
        rows:value(text("Tooltip_food_Hunger") .. ":")
    end
    if item:getThirstChange() ~= 0 then rows:bar(text("Tooltip_food_Thirst") .. ":", "thirst") end
    if item:getEnduranceChange() ~= 0 then rows:bar(text("Tooltip_food_Endurance") .. ":", "endurance") end
    if item:getStressChange() ~= 0 then rows:bar(text("Tooltip_food_Stress") .. ":", "stress") end
    if item:getBoredomChange() ~= 0 then rows:bar(text("Tooltip_food_Boredom") .. ":", "boredom") end
    if item:getUnhappyChange() ~= 0 then rows:bar(text("Tooltip_food_Unhappiness") .. ":", "unhappiness") end
    if item:isIsCookable() and not item:isFrozen() and not item:isBurnt() and item:getHeat() > 1.6 then
        local burning = item:getCookingTime() > item:getMinutesToCook()
        rows:bar(text(burning and "IGUI_invpanel_Burning" or "IGUI_invpanel_Cooking") .. ": ", "cooking")
    end
    local ft = item:getFreezingTime()
    if ft < 100 and ft > 0 then rows:bar(text("IGUI_invpanel_FreezingTime") .. ": ", "freezing") end
    -- Eggs: the fertilized line depends on fields Lua can't read; leave it to the height check.
    if item:isFertilized() then return false end

    local illiterate = player and try(function() return player:hasTrait(CharacterTrait.ILLITERATE) end, false)
    local tooDark = player and try(function() return player:tooDarkToRead() end, false)
    local noLabel = item:getModData().NoLabel ~= nil
    local canReadPackage = item:isPackaged() and player ~= nil and not illiterate and not tooDark and not noLabel
    local proCook = player ~= nil and ISE.perkLevel(player, "Cooking") > 4
    if proCook and item:isIsCookable() then rows:value(text("Tooltip_food_MinutesToCook") .. ":") end
    local nutritionist = player and try(function() return player:isRecipeActuallyKnown("Nutritionist") end, false)
    if debugOption("Tooltip.Info") or canReadPackage or nutritionist then
        rows:label(text("Tooltip_food_Nutrition") .. ":")
        rows:value(text("Tooltip_food_Calories") .. ":")
        rows:value(text("Tooltip_food_Carbs") .. ":")
        rows:value(text("Tooltip_food_Prots") .. ":")
        rows:value(text("Tooltip_food_Fat") .. ":")
    elseif item:isPackaged() and illiterate then
        rows:label(text("Tooltip_food_Nutrition") .. ":")
        rows:label(text("ContextMenu_Illiterate"))
    elseif item:isPackaged() and tooDark then
        rows:label(text("Tooltip_food_Nutrition") .. ":")
        rows:label(text("ContextMenu_TooDark"))
    end
    if item:isbDangerousUncooked() and not item:isCooked() and not item:isBurnt() then
        rows:label(text(hasTag(item, "EGG") and "Tooltip_food_SlightDanger_uncooked" or "Tooltip_food_Dangerous_uncooked"))
    end
    -- Item.removeUnhappinessWhenCooked has no getter: such food gets a row the port can't see, and the height check
    -- then skips the numbers.
    if (item:isGoodHot() or item:isBadCold()) and item:getHeat() < 1.3 then
        rows:label(text("Tooltip_food_BetterHot"))
    end
    if item:isCookedInMicrowave() then rows:label(text("Tooltip_food_CookedInMicrowave")) end
    local milk = item:getMilkType()
    if milk and milk ~= "" then rows:value(text("Tooltip_food_MilkType") .. ": ") end
    if debugOption("Tooltip.Info") then return false end
    return true
end

-- AttributeContainer.DoTooltip: one row per attribute not hidden from the UI.
local function attributeRows(item, rows)
    local attrs = item:getAttributes()
    if not attrs then return true end
    if debugOption("Tooltip.Attributes") then return false end
    local list = {}
    for i = 0, attrs:size() - 1 do
        local a = attrs:getAttribute(i)
        if not a:isHiddenUI() then list[#list + 1] = a:getNameUI() end
    end
    table.sort(list)
    for _, name in ipairs(list) do rows:value(name .. ":") end
    return true
end

--[[
    InventoryItem.DoTooltipEmbedded for a HandWeapon or Food. Returns { header = number of header lines, rows } or
    nil when the item isn't one the port covers, or something can't be predicted.
]]
function L.predict(item, tooltip, player)
    local isWeapon = instanceof(item, "HandWeapon")
    local isFood = instanceof(item, "Food")
    if not isWeapon and not isFood then return nil end
    if debugOption("Tooltip.Info") then return nil end

    L.lastError = nil
    local ok, result = pcall(function()
        local header = 1
        local extra = item:getExtraItems()
        if extra and not extra:isEmpty() then header = header + 1 end
        if isFood and item:hasSpices() then header = header + 1 end

        local rows = newRows()
        local script = item:getScriptItem()
        local unstable = try(function() return getSandboxOptions():isUnstableScriptNameSpam() end, false)
        if unstable or isDebugEnabled() then rows:label("ID: " .. item:getFullType()) end
        if player and script then
            local research = script:getResearchableRecipes(player)
            if research and not research:isEmpty() then
                rows:label(text(research:size() == 1 and "Tooltip_item_CanResearch" or "Tooltip_item_CanResearchPlural"))
            end
            if script:isFavouriteRecipeInput(player) then rows:label(text("Tooltip_item_IsFavouriteInput")) end
        end
        if player and item:isNoRecipes(player) then rows:label(text("Tooltip_NoRecipes_More")) end
        if player and item:isUnwanted(player) then rows:label(text("Tooltip_Unwanted_More")) end
        rows:value(text("Tooltip_item_Weight") .. ":")
        if tooltip:getWeightOfStack() > 0 then rows:value(text("Tooltip_item_StackWeight") .. ":") end
        if item:getMaxAmmo() > 0 and not isWeapon then rows:value(text("Tooltip_weapon_AmmoCount") .. ":") end
        if not isWeapon and item:getAmmoType() ~= nil then rows:value(text("ContextMenu_AmmoType") .. ":") end
        if item:getGunType() ~= nil then rows:value(text("ContextMenu_GunType") .. ":") end
        if isAdmin() then rows:value("Loot Category:") end
        if isFood and item:isTainted() and SandboxVars.EnableTaintedWaterText then
            rows:label(text(item:hasMetal() and "Tooltip_item_TaintedWater_Plastic" or "Tooltip_item_TaintedWater"))
        end
        local focus = script and script:getForageFocusCategories()
        if focus and not focus:isEmpty() then
            for _ = 1, focus:size() do rows:value(text("UI_search_mode_item_focus") .. ":") end
        end
        if item:getFatigueChange() ~= 0 then rows:bar(text("Tooltip_item_Fatigue") .. ": ", "fatigue") end

        local ok
        if isWeapon then ok = weaponRows(item, rows) else ok = foodRows(item, rows, player) end
        if not ok then return nil end

        if item:getRemoteControlID() ~= -1 then rows:value(text("Tooltip_TrapControllerID")) end
        if item:getHaveBeenRepaired() > 0 then
            rows:value(text(item:hasTimesHeadRepaired() and "Tooltip_handle_Repaired" or "Tooltip_weapon_Repaired") .. ":")
        end
        if item:hasTimesHeadRepaired() and item:getTimesHeadRepaired() > 0 then
            rows:value(text("Tooltip_head_Repaired") .. ":")
        end
        if item:isEquippedNoSprint() then rows:label(text("Tooltip_CantSprintEquipped")) end
        if item:isWet() then rows:bar(text("Tooltip_Wetness") .. ": ", nil) end
        if item:getMaxCapacity() > 0 then rows:value(text("Tooltip_container_Capacity") .. ":") end
        if not isWeapon and item:hasSharpness() then rows:bar(text("Tooltip_weapon_Sharpness") .. ":", nil) end
        if not isWeapon and item:getConditionMax() > 0
            and (item:getMechanicType() > 0 or hasTag(item, "SHOW_CONDITION"))
            and item:getConditionMax() > item:getCondition() then
            rows:bar(text(item:hasHeadCondition() and "Tooltip_weapon_HandleCondition" or "Tooltip_weapon_Condition") .. ":", nil)
        end
        if player and player:hasReadMap(item) then rows:label(text("Tooltip_literature_HasBeenRead")) end
        if item:isRecordedMedia() then return nil end
        if hasTag(item, "COMPASS") and item:isInPlayerInventory() then return nil end
        if item:isFishingLure() then rows:label(text("Tooltip_IsFishingLure")) end
        if not attributeRows(item, rows) then return nil end
        if item:getFluidContainer() ~= nil then return nil end
        local world = item:getWorldItem()
        if world and world:getFluidContainer() ~= nil then return nil end
        if item:getDurabilityComponent() ~= nil then return nil end
        if item:getVisionModifier() ~= 1 then rows:bar(text("Tooltip_item_VisionImpariment") .. ": ", nil) end
        if item:getHearingModifier() ~= 1 then rows:bar(text("Tooltip_item_HearingImpariment") .. ": ", nil) end
        if item:getDiscomfortModifier() ~= 0 then rows:bar(text("Tooltip_item_Discomfort") .. ": ", nil) end
        if getCore():getOptionShowItemModInfo() and not item:isVanilla() then
            rows:label("Mod: " .. tostring(item:getModName()))
            -- "This item overrides" lines can follow; they only add height, which the height check catches.
        end
        local tip = item:getTooltip()
        if tip ~= nil then rows:label(getText(tip)) end
        return { header = header, rows = rows }
    end)
    if not ok then
        L.lastError = result -- why the last prediction failed, for debugging
        return nil
    end
    return result
end

-- ObjectTooltip.checkFont: padding is the width of "0"; top and bottom are half of it.
function L.padding(font)
    local w = getTextManager():MeasureStringX(font, "0")
    return w, math.floor(w / 2)
end

-- Bar height by tooltip font size (ObjectTooltip$LayoutItem.render).
function L.barHeight()
    local size = getCore():getOptionTooltipFont()
    if size == "Large" then return 7 end
    if size == "Medium" then return 6 end
    return 5
end

--[[
    Geometry, as ObjectTooltip$Layout.render with minLabelWidth = minValueWidth = 80. Returns
    { height = whole tooltip, bars = { { id, x, y, w, h, rowY } } } in tooltip coordinates.
]]
function L.geometry(prediction, tooltip)
    local font = tooltip:getFont()
    local ls = tooltip:getLineSpacing()
    local tm = getTextManager()
    local padX, padY = L.padding(font)
    local gap = math.max(tm:MeasureStringX(font, "W"), 8)
    local mid = 0
    for _, row in ipairs(prediction.rows) do
        if row.valued then
            local w = math.max(tm:MeasureStringX(font, row.label), 80) + gap
            if w > mid then mid = w end
        end
    end
    local y = padY + prediction.header * (ls + 5)
    local bars = {}
    local h = L.barHeight()
    for _, row in ipairs(prediction.rows) do
        if row.bar then
            bars[#bars + 1] = { id = row.bar, x = padX + mid, y = y + math.floor(ls / 2) - 1, w = 80, h = h, rowY = y }
        end
        y = y + row.lines * ls
    end
    return { height = y + padY, bars = bars, padX = padX }
end

return L
