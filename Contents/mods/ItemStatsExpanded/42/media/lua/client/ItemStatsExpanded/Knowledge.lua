-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

--[[
    What the mod learns from the game's scripts once per session:
    - which skills craft each item (from craft recipes: their required skills and the skills they give XP in), so a
      wooden bat's stats are known to a good carver, and a stone mace's to a good mason;
    - each stat's lowest and highest value across the game's items, which sets where a bar sits.
    Both are built on the first tooltip that needs them, and include other mods' items.
]]

require "ItemStatsExpanded/Core"
local ISE = ItemStatsExpanded

local K = {}
ISE.Knowledge = K

local craftPerks = nil -- fullType -> { perkId, ... }
local ranges = {}      -- group -> { statId -> { min, max } }
local collectors = {}  -- group -> { accepts(scriptItem), values(item) -> { statId -> number } }

local function addPerk(list, seen, perk)
    if not perk then return end
    local ok, id = pcall(function() return perk:getId() end)
    if ok and id and not seen[id] then
        seen[id] = true
        list[#list + 1] = id
    end
end

local function buildCraftPerks()
    craftPerks = {}
    local sm = getScriptManager and getScriptManager()
    if not sm then return end
    local ok, recipes = pcall(function() return sm:getAllCraftRecipes() end)
    if not ok or not recipes then return end
    for i = 0, recipes:size() - 1 do
        local recipe = recipes:get(i)
        local perks, seen = {}, {}
        pcall(function()
            for j = 0, recipe:getRequiredSkillCount() - 1 do addPerk(perks, seen, recipe:getRequiredSkill(j):getPerk()) end
        end)
        pcall(function()
            for j = 0, recipe:getXPAwardCount() - 1 do addPerk(perks, seen, recipe:getXPAward(j):getPerk()) end
        end)
        if #perks > 0 then
            pcall(function()
                local outputs = recipe:getOutputs()
                for j = 0, outputs:size() - 1 do
                    local results = outputs:get(j):getPossibleResultItems()
                    if results then
                        for k = 0, results:size() - 1 do
                            local fullType = results:get(k):getFullName()
                            local list = craftPerks[fullType] or {}
                            local listSeen = {}
                            for _, id in ipairs(list) do listSeen[id] = true end
                            for _, id in ipairs(perks) do
                                if not listSeen[id] then list[#list + 1] = id; listSeen[id] = true end
                            end
                            craftPerks[fullType] = list
                        end
                    end
                end
            end)
        end
    end
end

-- Perk ids ("Carving", "Masonry", ...) of the recipes that make this item type, or an empty list.
function K.craftPerks(fullType)
    if not craftPerks then buildCraftPerks() end
    return craftPerks and craftPerks[fullType] or {}
end

-- Registers how to collect a group's stats: accepts(scriptItem) picks the items, values(item) reads them.
function K.registerGroup(group, accepts, values)
    collectors[group] = { accepts = accepts, values = values }
    ranges[group] = nil
end

local function widen(r, id, v)
    if type(v) ~= "number" or v ~= v then return end -- skip nil and NaN
    local e = r[id]
    if not e then
        r[id] = { min = v, max = v }
    else
        if v < e.min then e.min = v end
        if v > e.max then e.max = v end
    end
end

-- Items are made once each to read their values. Items with a Lua OnCreate function are skipped, since that
-- function could change the game; obsolete and hidden items are skipped too.
local function buildRanges(group)
    local c = collectors[group]
    local r = {}
    ranges[group] = r
    if not c then return r end
    local sm = getScriptManager and getScriptManager()
    if not sm then return r end
    local items = sm:getAllItems()
    for i = 0, items:size() - 1 do
        local script = items:get(i)
        local ok, take = pcall(function()
            if script:getObsolete() or script:isHidden() then return false end
            local create = script:getLuaCreate()
            if create and create ~= "" then return false end
            return c.accepts(script)
        end)
        if ok and take then
            pcall(function()
                local item = instanceItem(script:getFullName())
                if item then
                    local values = c.values(item)
                    for id, v in pairs(values) do widen(r, id, v) end
                end
            end)
        end
    end
    return r
end

-- { min, max } of a stat across the game's items, or nil.
function K.range(group, statId)
    local r = ranges[group] or buildRanges(group)
    return r[statId]
end

-- For tests: replace the cached data.
function K._set(group, data) ranges[group] = data end
function K._setCraftPerks(data) craftPerks = data end

return K
