-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

-- Shared setup for the offline tests: a check() counter and stubs for the parts of the game API the mod calls.
-- The stubs return what the tests set; they show what the mod does with the game's answers, not that the game
-- gives them (TESTING.md covers that). Load with: local T = dofile(<tests dir> .. "/stubs.lua")(arg)

return function(argv)
    local root = argv[1]
    local testsDir = (argv[0]:gsub("\\", "/"):match("^(.*)/[^/]+$")) or "."
    package.path = root .. "/client/?.lua;" .. root .. "/shared/?.lua;" .. package.path

    local T = { root = root, testsDir = testsDir, repo = testsDir:match("^(.*)/tests$") or ".." }
    local count, fails = 0, 0
    function T.check(name, ok)
        count = count + 1
        if ok then print("ok   " .. name) else fails = fails + 1; print("FAIL " .. name) end
    end
    function T.near(a, b, eps) return type(a) == "number" and math.abs(a - b) < (eps or 1e-6) end
    function T.done()
        print(string.format("%d/%d passed", count - fails, count))
        os.exit(fails == 0 and 0 or 1)
    end

    SandboxVars = { ItemStatsExpanded = {}, FoodRotSpeed = 3, ZombieLore = { Toughness = 2 } }
    getText = function(key, ...)
        local args = { ... }
        if #args == 0 then return key end
        local s = key
        for i, a in ipairs(args) do s = s .. "|" .. tostring(a) end
        return s
    end
    instanceof = function(o, cls) return type(o) == "table" and o._class ~= nil and o._class[cls] == true end
    Events = setmetatable({}, { __index = function(t, k)
        local e = { Add = function() end }
        rawset(t, k, e)
        return e
    end })
    Keyboard = { KEY_LSHIFT = 42, KEY_LMENU = 56 }
    T.keysDown = {}
    isKeyDown = function(k) return T.keysDown[k] == true end

    -- Perks: Perks.Name is a perk object whose getId() is Name.
    Perks = setmetatable({}, { __index = function(t, k)
        local p = { _id = k, getId = function(self) return self._id end, getName = function(self) return self._id end }
        rawset(t, k, p)
        return p
    end })
    WeaponCategory = { AXE = "AXE", BLUNT = "BLUNT", LONG_BLADE = "LONG_BLADE", SMALL_BLADE = "SMALL_BLADE",
        SMALL_BLUNT = "SMALL_BLUNT", SPEAR = "SPEAR" }
    ItemType = { WEAPON = "WEAPON", FOOD = "FOOD" }
    CharacterTrait = { MARKSMAN = "MARKSMAN", ILLITERATE = "ILLITERATE" }
    ItemTag = {}

    -- A player with perk levels { Name = level }, traits { TRAIT = true }, and known recipes.
    function T.player(levels, traits, recipes)
        return {
            getPerkLevel = function(self, perk) return levels[perk._id] or 0 end,
            hasTrait = function(self, t) return traits and traits[t] or false end,
            isRecipeActuallyKnown = function(self, r) return recipes and recipes[r] or false end,
            getCharacterTraits = function(self)
                return { getTraitDamageDealtReductionModifier = function() return 1 end }
            end,
            tooDarkToRead = function() return false end,
            isKnownPoison = function() return false end,
            hasReadMap = function() return false end,
        }
    end

    -- An object whose getX() methods return fields, e.g. T.obj({ MinDamage = 1 }) gives getMinDamage() == 1.
    -- Fields named isX / hasX are used as-is.
    -- Field value for a getter that exists but returns nil.
    T.NIL = setmetatable({}, { __tostring = function() return "T.NIL" end })

    function T.obj(fields, classes)
        local o = { _class = {} }
        for _, c in ipairs(classes or {}) do o._class[c] = true end
        setmetatable(o, { __index = function(t, k)
            if type(k) ~= "string" then return nil end
            local name = k:match("^get(.+)$")
            if name and fields[name] ~= nil then
                local v = fields[name]
                if v == T.NIL then return function() return nil end end
                return function() return v end
            end
            if fields[k] ~= nil then
                local v = fields[k]
                if v == T.NIL then return function() return nil end end
                if type(v) == "function" then return v end
                return function() return v end
            end
            return nil
        end })
        return o
    end

    return T
end
