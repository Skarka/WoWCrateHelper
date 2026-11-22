
local addonName = ...

local WCH = _G.CrateScout or {}
_G.CrateScout = WCH

-- =========================================================
-- Crate Scout
-- Database for WoW Forever 1.60.1
--
-- Each recipe is one alternative bundle.
-- reward is the base payout; the probabilistic Performance Bonus is excluded.
-- Reagent Item IDs are maintained in WCH.ItemIDs and resolved by exact English item name.
-- =========================================================

WCH.GroupOrder = {
    "Apprentice",
    "Journeyman",
    "Expert",
    "Artisan",
}

WCH.GroupNames = {
    Apprentice = "Apprentice",
    Journeyman = "Journeyman",
    Expert = "Expert",
    Artisan = "Artisan",
}

WCH.ItemIDs = {
    ["Arthas' Tears"] = 8836,
    ["Blindweed"] = 8839,
    ["Bolt of Linen Cloth"] = 2996,
    ["Bolt of Mageweave"] = 4339,
    ["Bolt of Runecloth"] = 14048,
    ["Bolt of Silk Cloth"] = 4305,
    ["Bolt of Woolen Cloth"] = 2997,
    ["Briarthorn"] = 2450,
    ["Bronze Bar"] = 2841,
    ["Bronze Framework"] = 4382,
    ["Bronze Tube"] = 4371,
    ["Bruiseweed"] = 2453,
    ["Copper Bar"] = 2840,
    ["Copper Modulator"] = 4363,
    ["Copper Ore"] = 2770,
    ["Copper Tube"] = 4361,
    ["Cured Heavy Hide"] = 4236,
    ["Cured Light Hide"] = 4231,
    ["Cured Medium Hide"] = 4233,
    ["Cured Thick Hide"] = 8172,
    ["Dark Iron Bar"] = 11371,
    ["Dark Iron Ore"] = 11370,
    ["Dream Dust"] = 11176,
    ["Dreamfoil"] = 13463,
    ["Earthroot"] = 2449,
    ["Fadeleaf"] = 3818,
    ["Firebloom"] = 4625,
    ["Ghost Mushroom"] = 8845,
    ["Gold Bar"] = 3577,
    ["Gold Ore"] = 2776,
    ["Gold Power Core"] = 10558,
    ["Golden Sansam"] = 13464,
    ["Goldthorn"] = 3821,
    ["Grave Moss"] = 3369,
    ["Greater Astral Essence"] = 11082,
    ["Greater Magic Essence"] = 10939,
    ["Greater Mystic Essence"] = 11135,
    ["Greater Nether Essence"] = 11175,
    ["Gromsblood"] = 8846,
    ["Handful of Copper Bolts"] = 4359,
    ["Heavy Leather"] = 4234,
    ["Icecap"] = 13467,
    ["Iron Bar"] = 3575,
    ["Iron Ore"] = 2772,
    ["Iron Strut"] = 4387,
    ["Khadgar's Whisker"] = 3358,
    ["Kingsblood"] = 3356,
    ["Large Brilliant Shard"] = 14344,
    ["Large Glimmering Shard"] = 11084,
    ["Large Glowing Shard"] = 11139,
    ["Large Radiant Shard"] = 11178,
    ["Liferoot"] = 3357,
    ["Light Leather"] = 2318,
    ["Linen Cloth"] = 2589,
    ["Mageroyal"] = 785,
    ["Mageweave Cloth"] = 4338,
    ["Medium Leather"] = 2319,
    ["Mithril Bar"] = 3860,
    ["Mithril Casing"] = 10561,
    ["Mithril Ore"] = 3858,
    ["Mithril Tube"] = 10559,
    ["Mountain Silversage"] = 13465,
    ["Peacebloom"] = 2447,
    ["Plaguebloom"] = 13466,
    ["Purple Lotus"] = 8831,
    ["Rugged Leather"] = 8170,
    ["Runecloth"] = 14047,
    ["Silk Cloth"] = 4306,
    ["Silver Bar"] = 2842,
    ["Silver Ore"] = 2775,
    ["Silverleaf"] = 765,
    ["Small Brilliant Shard"] = 14343,
    ["Small Glimmering Shard"] = 10978,
    ["Small Glowing Shard"] = 11138,
    ["Small Radiant Shard"] = 11177,
    ["Soul Dust"] = 11083,
    ["Steel Bar"] = 3859,
    ["Strange Dust"] = 10940,
    ["Stranglekelp"] = 3820,
    ["Sungrass"] = 8838,
    ["Thick Leather"] = 4304,
    ["Thorium Bar"] = 12359,
    ["Thorium Ore"] = 10620,
    ["Thorium Tube"] = 16000,
    ["Thorium Widget"] = 15994,
    ["Tin Bar"] = 3576,
    ["Tin Ore"] = 2771,
    ["Truesilver Bar"] = 6037,
    ["Truesilver Ore"] = 7911,
    ["Truesilver Transformer"] = 18631,
    ["Unstable Trigger"] = 10560,
    ["Vision Dust"] = 11137,
    ["Whirring Bronze Gizmo"] = 4375,
    ["Wild Steelbloom"] = 3355,
    ["Wintersbite"] = 3819,
    ["Wool Cloth"] = 2592,
}

-- Helper to create one reagent alternative.
local function Recipe(name, quantity)
    return {
        name = name,
        itemName = name,
        itemID = WCH.ItemIDs[name],
        quantity = quantity,
    }
end

-- Helper to create a crate record.
local function Crate(group, name, itemID, reward, recipes)
    return {
        group = group,
        name = name,
        itemID = itemID,
        reward = reward,
        recipes = recipes or {},
    }
end

WCH.Crates = {

    -- =====================================================
    -- APPRENTICE
    -- =====================================================

    Crate("Apprentice", "Apprentice Herbs",
        248682, 5, {
            Recipe("Peacebloom", 20),
            Recipe("Silverleaf", 20),
            Recipe("Earthroot", 10),
            Recipe("Mageroyal", 10),
            Recipe("Briarthorn", 10),
        }),

    Crate("Apprentice", "Apprentice Ore",
        248683, 5, {
            Recipe("Copper Ore", 20),
            Recipe("Tin Ore", 20),
        }),

    Crate("Apprentice", "Apprentice Textiles",
        248684, 5, {
            Recipe("Linen Cloth", 40),
            Recipe("Light Leather", 20),
        }),

    Crate("Apprentice", "Apprentice Curiosities",
        248685, 5, {
            Recipe("Strange Dust", 20),
            Recipe("Greater Magic Essence", 4),
            Recipe("Small Glimmering Shard", 6),
            Recipe("Large Glimmering Shard", 2),
        }),

    Crate("Apprentice", "Apprentice Fabrics",
        248702, 10, {
            Recipe("Cured Light Hide", 2),
            Recipe("Bolt of Linen Cloth", 20),
        }),

    Crate("Apprentice", "Apprentice Ingots",
        248703, 10, {
            Recipe("Copper Bar", 20),
            Recipe("Tin Bar", 20),
            Recipe("Bronze Bar", 10),
        }),

    Crate("Apprentice", "Apprentice Parts",
        248704, 10, {
            Recipe("Handful of Copper Bolts", 16),
            Recipe("Copper Tube", 16),
            Recipe("Copper Modulator", 4),
        }),

    -- =====================================================
    -- JOURNEYMAN
    -- =====================================================

    Crate("Journeyman", "Journeyman Herbs",
        248686, 10, {
            Recipe("Stranglekelp", 10),
            Recipe("Bruiseweed", 10),
            Recipe("Wild Steelbloom", 10),
            Recipe("Grave Moss", 10),
            Recipe("Kingsblood", 10),
        }),

    Crate("Journeyman", "Journeyman Ore",
        248687, 10, {
            Recipe("Silver Ore", 10),
            Recipe("Iron Ore", 20),
        }),

    Crate("Journeyman", "Journeyman Textiles",
        248688, 10, {
            Recipe("Wool Cloth", 20),
            Recipe("Silk Cloth", 40),
            Recipe("Medium Leather", 20),
        }),

    Crate("Journeyman", "Journeyman Curiosities",
        248689, 10, {
            Recipe("Soul Dust", 20),
            Recipe("Greater Astral Essence", 4),
            Recipe("Small Glowing Shard", 6),
            Recipe("Large Glowing Shard", 2),
        }),

    Crate("Journeyman", "Journeyman Fabrics",
        248705, 20, {
            Recipe("Bolt of Woolen Cloth", 6),
            Recipe("Bolt of Silk Cloth", 10),
            Recipe("Cured Medium Hide", 2),
        }),

    Crate("Journeyman", "Journeyman Ingots",
        248706, 20, {
            Recipe("Silver Bar", 10),
            Recipe("Iron Bar", 20),
        }),

    Crate("Journeyman", "Journeyman Parts",
        248707, 20, {
            Recipe("Bronze Tube", 8),
            Recipe("Whirring Bronze Gizmo", 7),
            Recipe("Bronze Framework", 4),
            Recipe("Gold Power Core", 45),
        }),

    -- =====================================================
    -- EXPERT
    -- =====================================================

    Crate("Expert", "Earthly Expert Herbs",
        248690, 15, {
            Recipe("Liferoot", 20),
            Recipe("Fadeleaf", 10),
            Recipe("Goldthorn", 10),
            Recipe("Khadgar's Whisker", 10),
        }),

    Crate("Expert", "Flowering Expert Herbs",
        248691, 15, {
            Recipe("Wintersbite", 10),
            Recipe("Firebloom", 10),
            Recipe("Purple Lotus", 20),
            Recipe("Arthas' Tears", 10),
        }),

    Crate("Expert", "Expert Ore",
        248692, 15, {
            Recipe("Gold Ore", 10),
            Recipe("Mithril Ore", 20),
        }),

    Crate("Expert", "Expert Textiles",
        248693, 15, {
            Recipe("Mageweave Cloth", 40),
            Recipe("Heavy Leather", 20),
        }),

    Crate("Expert", "Expert Curiosities",
        248694, 15, {
            Recipe("Vision Dust", 20),
            Recipe("Greater Mystic Essence", 4),
            Recipe("Small Radiant Shard", 6),
            Recipe("Large Radiant Shard", 2),
        }),

    Crate("Expert", "Expert Fabrics",
        248708, 30, {
            Recipe("Bolt of Mageweave", 8),
            Recipe("Cured Heavy Hide", 2),
        }),

    Crate("Expert", "Expert Ingots",
        248709, 30, {
            Recipe("Mithril Bar", 20),
            Recipe("Steel Bar", 15),
            Recipe("Gold Bar", 10),
        }),

    Crate("Expert", "Expert Parts",
        248710, 30, {
            Recipe("Iron Strut", 8),
            Recipe("Mithril Tube", 5),
            Recipe("Unstable Trigger", 12),
            Recipe("Mithril Casing", 5),
        }),

    -- =====================================================
    -- ARTISAN
    -- =====================================================

    Crate("Artisan", "Earthly Artisan Herbs",
        248695, 20, {
            Recipe("Golden Sansam", 10),
            Recipe("Sungrass", 20),
            Recipe("Blindweed", 10),
            Recipe("Ghost Mushroom", 10),
            Recipe("Gromsblood", 10),
        }),

    Crate("Artisan", "Flowering Artisan Herbs",
        248696, 20, {
            Recipe("Dreamfoil", 20),
            Recipe("Mountain Silversage", 20),
            Recipe("Plaguebloom", 20),
            Recipe("Icecap", 20),
        }),

    Crate("Artisan", "Artisan Ore",
        248697, 20, {
            Recipe("Truesilver Ore", 10),
            Recipe("Thorium Ore", 20),
            Recipe("Dark Iron Ore", 20),
        }),

    Crate("Artisan", "Artisan Textiles",
        248698, 20, {
            Recipe("Runecloth", 40),
            Recipe("Thick Leather", 20),
            Recipe("Rugged Leather", 20),
        }),

    Crate("Artisan", "Artisan Curiosities",
        248699, 20, {
            Recipe("Dream Dust", 20),
            Recipe("Greater Nether Essence", 4),
            Recipe("Small Brilliant Shard", 6),
            Recipe("Large Brilliant Shard", 2),
        }),

    Crate("Artisan", "Artisan Fabrics",
        248711, 40, {
            Recipe("Bolt of Runecloth", 8),
            Recipe("Cured Thick Hide", 2),
        }),

    Crate("Artisan", "Artisan Ingots",
        248712, 40, {
            Recipe("Dark Iron Bar", 2),
            Recipe("Truesilver Bar", 10),
            Recipe("Thorium Bar", 20),
        }),

    Crate("Artisan", "Artisan Parts",
        248713, 40, {
            Recipe("Thorium Widget", 5),
            Recipe("Truesilver Transformer", 5),
            Recipe("Thorium Tube", 2),
        }),
}

-- =========================================================
-- LOOKUP HELPERS
-- =========================================================

function WCH:GetCrateByName(crateName)
    if not crateName then
        return nil
    end

    for _, crate in ipairs(self.Crates) do
        if crate.name == crateName then
            return crate
        end
    end

    return nil
end

function WCH:GetCrateByItemID(itemID)
    if not itemID then
        return nil
    end

    for _, crate in ipairs(self.Crates) do
        if crate.itemID == itemID then
            return crate
        end
    end

    return nil
end

function WCH:GetCratesByGroup(groupName)
    local result = {}

    for _, crate in ipairs(self.Crates) do
        if crate.group == groupName then
            table.insert(result, crate)
        end
    end

    return result
end

function WCH:GetCrateCount()
    return #self.Crates
end

-- =========================================================
-- DATABASE CHECK
-- =========================================================

function WCH:CheckDatabase()
    local crateCount = #self.Crates
    local recipeCount = 0

    for _, crate in ipairs(self.Crates) do
        recipeCount = recipeCount + #crate.recipes
    end

    return crateCount, recipeCount
end
