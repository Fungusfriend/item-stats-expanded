-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

-- Every translation key the mod's Lua uses has an English text, every sandbox option has a name and a tooltip,
-- and the translation files are plain "key": "value" lines. Run tests/run-tests.ps1.
local T = dofile(((arg[0]:gsub("\\", "/"):match("^(.*)/[^/]+$")) or ".") .. "/stubs.lua")(arg)
local check = T.check
local root = T.root
local modRoot = root:match("^(.*)/media/lua$")

local function read(path)
    local f = io.open(path, "rb")
    if not f then return nil end
    local s = f:read("*a")
    f:close()
    return s
end

local keys = {}
for _, file in ipairs({ "UI.json", "Sandbox.json" }) do
    local text = read(root .. "/shared/Translate/EN/" .. file)
    check(file .. " found", text ~= nil)
    for k, v in (text or ""):gmatch('"([%w_]+)"%s*:%s*"(.-)"%s*,?%s*\n') do keys[k] = v end
end

local luaFiles = { "Core", "Formulas_TIS", "Knowledge", "Options", "Stats_Melee", "Stats_Firearm", "Stats_Food",
    "VanillaLayout_TIS", "Tooltip" }
local used = {}
for _, name in ipairs(luaFiles) do
    local src = read(root .. "/client/ItemStatsExpanded/" .. name .. ".lua")
    check(name .. ".lua found", src ~= nil)
    -- A literal followed by `..` is a prefix of a key built at run time (listed below), not a key.
    for k, after in (src or ""):gmatch('"(UI_ItemStatsExpanded_[%w_]+)"(%s*%.?%.?)') do
        if not after:find("..", 1, true) then used[k] = true end
    end
end
-- Keys built at run time.
for _, s in ipairs({ "Melee", "Firearm", "Food", "VanillaNumbers" }) do used["UI_ItemStatsExpanded_Always" .. s] = true end
for _, u in ipairs({ "ft", "m", "days" }) do used["UI_ItemStatsExpanded_Unit_" .. u] = true end

for k in pairs(used) do check("translated: " .. k, keys[k] ~= nil) end

local sandbox = read(modRoot .. "/media/sandbox-options.txt")
check("sandbox-options.txt found", sandbox ~= nil)
check("sandbox page named", keys["Sandbox_ItemStatsExpanded"] ~= nil)
for name, tr in (sandbox or ""):gmatch("option ItemStatsExpanded%.(%w+) = {.-translation = ([%w_]+),") do
    check("sandbox " .. name .. ": translation key matches its name", tr == "ItemStatsExpanded_" .. name)
    check("sandbox " .. name .. ": has a name", keys["Sandbox_" .. tr] ~= nil)
    check("sandbox " .. name .. ": has a tooltip", keys["Sandbox_" .. tr .. "_tooltip"] ~= nil)
end

-- Core.lua's defaults list every sandbox option.
require "ItemStatsExpanded/Core"
for name in (sandbox or ""):gmatch("option ItemStatsExpanded%.(%w+) =") do
    check("default for " .. name, ItemStatsExpanded.SANDBOX_DEFAULTS[name] ~= nil)
end

T.done()
