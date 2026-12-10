local WCH = _G.CrateScout

local camps = {
    Alliance = { factionID = 2586, labelQuest = 98247, hiredQuest = 100360, deliveriesQuest = 100362, labelItem = 280179, name = "Azeroth Commerce Authority",
        recipient = "Marcy Baker in Redridge Mountains", recipientX = 0.096, recipientY = 0.710, vendor = "Dianne Softstep", vendorRu = "Дианна Мягкий Шаг", vendorRuGenitive = "Дианны Мягкий Шаг", map = 1433, x = 0.091, y = 0.767 },
    Horde = { factionID = 2587, labelQuest = 98248, hiredQuest = 100361, deliveriesQuest = 100363, labelItem = 280180, name = "Durotar Supply and Logistics",
        recipient = "Dokimi near the Crossroads", recipientX = 0.500, recipientY = 0.292, vendor = "Kurvelk Shadowhoof", vendorRu = "Курвелк Призрачное Копыто", vendorRuGenitive = "Курвелка Призрачное Копыто", map = 1413, x = 0.498, y = 0.302 },
}

local sessionStarted = false

local function ReadFaction(id)
    if C_Reputation and C_Reputation.GetFactionDataByID then
        return C_Reputation.GetFactionDataByID(id)
    elseif GetFactionInfoByID then
        local name, _, rank, low, high, current = GetFactionInfoByID(id)
        if name then
            return { reaction = rank, currentReactionThreshold = low, nextReactionThreshold = high, currentStanding = current }
        end
    end
end

function WCH:GetTradeReputation()
    local side = UnitFactionGroup("player")
    local camp = camps[side]
    if not camp then return end

    local data = ReadFaction(camp.factionID)
    if data and not (data.reaction and data.reaction >= 1 and data.reaction <= 8
        and data.currentStanding and data.currentReactionThreshold and data.nextReactionThreshold) then
        data = nil
    end
    local gain
    if data and sessionStarted then
        if type(CrateScoutRepSession) ~= "table" or CrateScoutRepSession.faction ~= camp.factionID
            or type(CrateScoutRepSession.start) ~= "number" then
            CrateScoutRepSession = { faction = camp.factionID, start = data.currentStanding }
        end
        gain = data.currentStanding - CrateScoutRepSession.start
    end
    return camp, side, data, gain
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("UPDATE_FACTION")
events:RegisterEvent("QUEST_LOG_UPDATE")
events:SetScript("OnEvent", function(frame, event, isLogin, isReload)
    if event == "PLAYER_ENTERING_WORLD" and not sessionStarted then
        if not isReload then CrateScoutRepSession = nil end
        sessionStarted = true
    end
    local ui = WCH.Interface
    if ui and ui.Page == "Reputation" and ui.Frame and ui.Frame:IsShown() then
        ui:RefreshReputation()
    elseif sessionStarted and event ~= "QUEST_LOG_UPDATE" then
        -- Capture the baseline even if the player never opens the addon before a turn-in.
        WCH:GetTradeReputation()
    end
end)
