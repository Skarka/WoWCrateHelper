
local addonName = ...

local WCH = _G.CrateScout or {}
_G.CrateScout = WCH

-- SavedVariables version
local DB_VERSION = 1

-- Default database structure
local function CreateDefaultDatabase()
    return {
        version = DB_VERSION,
        crates = {},
        ui = {
            windowWidth = 680,
            windowHeight = 440,
        },
    }
end

-- Initialize database
function WCH:InitializeDatabase()
    if type(CrateScoutDB) ~= "table" then
        CrateScoutDB = CreateDefaultDatabase()
    end

    local db = CrateScoutDB

    if type(db.version) ~= "number" then
        db.version = DB_VERSION
    end

    if type(db.crates) ~= "table" then
        db.crates = {}
    end

    if type(db.ui) ~= "table" then
        db.ui = {}
    end
    db.ui.windowWidth = tonumber(db.ui.windowWidth) or 680
    db.ui.windowHeight = tonumber(db.ui.windowHeight) or 440
    db.ui.windowWidth = math.max(620, math.min(1400, db.ui.windowWidth))
    db.ui.windowHeight = math.max(440, math.min(1000, db.ui.windowHeight))

    self.DB = db
    self:ApplyLanguage(db.ui.language)
end

function WCH:GetUISettings()
    return self.DB and self.DB.ui or {}
end

function WCH:GetWindowSize()
    local ui = self:GetUISettings()
    return ui.windowWidth or 680, ui.windowHeight or 440
end

function WCH:SaveWindowSize(width, height)
    if not self.DB then return end
    self.DB.ui = self.DB.ui or {}
    self.DB.ui.windowWidth = math.max(620, math.min(1400, math.floor(width + 0.5)))
    self.DB.ui.windowHeight = math.max(440, math.min(1000, math.floor(height + 0.5)))
end

-- Get saved information about a crate
function WCH:GetCrateData(crateName)
    if not self.DB or not crateName then
        return nil
    end

    return self.DB.crates[crateName]
end

-- Save successful auction scan results
function WCH:SaveCrateScan(crateName, prices, offers)
    if not self.DB or not crateName then
        return false
    end

    if type(prices) ~= "table" then
        return false
    end

    local savedPrices = {}

    for itemID, price in pairs(prices) do
        if type(itemID) == "number"
            and type(price) == "number"
            and price > 0
            and price == price then

            savedPrices[itemID] = price
        end
    end

    -- Keep the last known price for reagents that had no current listing.
    local previous = self.DB.crates[crateName]
    if type(previous) == "table" and type(previous.prices) == "table" then
        for itemID, price in pairs(previous.prices) do
            if type(itemID) == "number"
                and type(price) == "number"
                and price > 0
                and price == price
                and savedPrices[itemID] == nil then
                savedPrices[itemID] = price
            end
        end
    end

    self.DB.crates[crateName] = {
        prices = savedPrices,
        offers = type(offers) == "table" and offers or {},
        scannedAt = time(),
    }

    return true
end

function WCH:GetSavedPurchaseOffer(crateName, itemID, quantity)
    local data = self:GetCrateData(crateName)
    local itemOffers = data and data.offers and data.offers[itemID]
    return itemOffers and itemOffers[quantity] or nil
end

function WCH:InvalidatePurchaseOffers(crateName)
    local data = self:GetCrateData(crateName)
    if data then data.offers = {} end
end

-- Get last scan timestamp
function WCH:GetLastScanTime(crateName)
    local data = self:GetCrateData(crateName)

    if data then
        return data.scannedAt
    end

    return nil
end

-- Get saved reagent price
function WCH:GetSavedPrice(crateName, itemID)
    local data = self:GetCrateData(crateName)

    if not data or not data.prices then
        return nil
    end

    return data.prices[itemID]
end

-- Check if a crate has saved scan results
function WCH:HasSavedPrices(crateName)
    local data = self:GetCrateData(crateName)

    return data ~= nil
        and type(data.prices) == "table"
        and next(data.prices) ~= nil
end

-- Initialize SavedVariables after addon loading
local eventFrame = CreateFrame("Frame")

eventFrame:RegisterEvent("ADDON_LOADED")

eventFrame:SetScript("OnEvent", function(self, event, loadedAddon)

    if loadedAddon == addonName then

        WCH:InitializeDatabase()

        print("|cff00ff00" .. WCH:L("Crate Scout") .. ":|r " .. WCH:L("Database initialized."))

        self:UnregisterEvent("ADDON_LOADED")
    end

end)
