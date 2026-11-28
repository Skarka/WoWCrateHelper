
local addonName = ...
local WCH = _G.CrateScout

WCH.Name = addonName
WCH.Version = C_AddOns.GetAddOnMetadata(addonName, "Version")

-- Debug mode
WCH.DebugMode = false

-- Print addon message
function WCH:Print(message)
    print("|cff00ccff" .. self:L("Crate Scout") .. ":|r " .. tostring(self:FormatMessage(message)))
end

-- Debug message
function WCH:Debug(message)
    if self.DebugMode then
        self:Print(self:L("[Debug]") .. " " .. tostring(message))
    end
end

-- Check addon modules
function WCH:CheckModules()

    local modules = {
        "Crates",
        "Auction",
        "Interface",
        "InitializeDatabase",
    }

    for _, moduleName in ipairs(modules) do

        if not self[moduleName] then
            self:Print(self:L("WARNING: Module not found: %s", moduleName))
        else
            self:Debug(self:L("Module loaded: %s", moduleName))
        end

    end
end

-- Initialize addon
function WCH:Initialize()

    self:Print(self:L("Version %s loaded.", self.Version))

    self:CheckModules()

    if self.Interface and self.Interface.Initialize then
        self.Interface:Initialize()
    end

end

-- Main event handler
local eventFrame = CreateFrame("Frame")

eventFrame:RegisterEvent("PLAYER_LOGIN")

eventFrame:SetScript("OnEvent", function(self, event)

    if event == "PLAYER_LOGIN" then
        WCH:Initialize()
    end

end)
