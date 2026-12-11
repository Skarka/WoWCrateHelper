
local addonName = ...
local WCH = _G.CrateScout

WCH.Interface = WCH.Interface or {}

local UI = WCH.Interface

local function MatchesCrateGroup(crate, group)
    if group == "My crates" then
        local count = C_Item and C_Item.GetItemCount or GetItemCount
        return count and (count(crate.itemID, false) or 0) > 0
    end
    return crate.group == group
end

UI.SelectedGroup = "Apprentice"
UI.SelectedCrate = nil
UI.ScanMessage = nil
UI.Page = "Summary"
UI.TabButtons = {}

local THEME = {
    canvas = { 0.09, 0.067, 0.052 },
    sidebar = { 0.075, 0.055, 0.042 },
    surface = { 0.12, 0.087, 0.064 },
    raised = { 0.15, 0.105, 0.075 },
    selected = { 0.24, 0.155, 0.09 },
    action = { 0.2, 0.135, 0.095 },
    border = { 0.25, 0.18, 0.12 },
    text = { 0.92, 0.87, 0.76 },
    muted = { 0.68, 0.61, 0.5 },
    orange = { 0.96, 0.52, 0.2 },
    green = { 0.57, 0.72, 0.4 },
}

-- The detail page needs enough width for the title, aligned crate facts,
-- and the scan/cancel buttons to stay together in the upper-right corner.
local MIN_WINDOW_WIDTH = 955
local MIN_WINDOW_HEIGHT = 440
local SIDEBAR_WIDTH = 185
local SECTION_BUTTON_HEIGHT = 28
local SECTION_BUTTON_GAP = 5
local SECTIONS_HEIGHT = 5 * SECTION_BUTTON_HEIGHT + 4 * SECTION_BUTTON_GAP + 15
local SUMMARY_ACTION_WIDTH = 236
local SUMMARY_SIDE_INSET = 8
local DEFAULT_SUMMARY_SORT_COLUMN = "UnitReward"
local DEFAULT_REWARD_SORT_COLUMN = "Price"
local DEFAULT_REAGENT_SORT_COLUMN = 6 -- Price per reward.
local MEDIA_PATH = "Interface/AddOns/" .. addonName .. "/Media/"
local ADDON_ICON_TEXTURE = MEDIA_PATH .. "AddonIcon.tga"
local DEFAULT_MINIMAP_ANGLE = 155

local levelIconItems = {
    Apprentice = "Copper Bar",
    Journeyman = "Iron Bar",
    Expert = "Mithril Bar",
    Artisan = "Thorium Bar",
}

local GAME_LOCALE = GetLocale and GetLocale() or "enUS"
local BUNDLED_TEXT_FONT = MEDIA_PATH .. "NotoSansCJKsc-Regular.otf"
local interfaceFonts = setmetatable({}, { __mode = "k" })

local function SetInterfaceFont(font, size, flags, locale)
    locale = locale or WCH.Locale
    local needsBundledFont = locale == "zhCN" or (locale == "ruRU" and GAME_LOCALE ~= "ruRU")
    local path = needsBundledFont and BUNDLED_TEXT_FONT or STANDARD_TEXT_FONT
    if not font:SetFont(path, size, flags or "") then
        font:SetFont(needsBundledFont and STANDARD_TEXT_FONT or BUNDLED_TEXT_FONT, size, flags or "")
    end
end

local function ApplyInterfaceFont(font, locale)
    if not font or not font.GetFont then return end
    local _, size, flags = font:GetFont()
    SetInterfaceFont(font, size or 12, flags, locale)
end

local function CreateText(parent, text, size)
    local font = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    size = size or 12
    interfaceFonts[font] = size
    SetInterfaceFont(font, size)
    font:SetText(text or "")
    font:SetTextColor(THEME.text[1], THEME.text[2], THEME.text[3])
    return font
end

local function StylePanel(panel, r, g, b, alpha)
    if panel.SetBackdrop then
        panel:SetBackdrop({
            bgFile = "Interface/Buttons/WHITE8X8",
            edgeFile = "Interface/Buttons/WHITE8X8",
            tile = false,
            edgeSize = 1,
            insets = { left = 1, right = 1, top = 1, bottom = 1 },
        })
        panel:SetBackdropColor(r, g, b, alpha)
        panel:SetBackdropBorderColor(THEME.border[1], THEME.border[2], THEME.border[3], 0.95)
    else
        local background = panel.WCHBackground
        if not background then
            background = panel:CreateTexture(nil, "BACKGROUND")
            background:SetAllPoints(panel)
            panel.WCHBackground = background
        end
        background:SetColorTexture(r, g, b, alpha)
    end
end

local function CreateFlatButton(parent, width, height, text, role, markerSide, name)
    local button = CreateFrame("Button", name, parent, "BackdropTemplate")
    button:SetSize(width, height)
    button.WCHRole = role or "normal"
    button.WCHMarkerSide = markerSide or "LEFT"
    button.WCHText = CreateText(button, text or "", 12)
    button.WCHText:SetPoint("CENTER", button, "CENTER", 0, 0)
    button.WCHText:SetWidth(math.max(20, width - 12))
    button.WCHText:SetJustifyH("CENTER")
    button.WCHSelected = false
    button.WCHHovered = false

    function button:SetText(value)
        self.WCHText:SetText(value or "")
    end
    function button:GetFontString()
        return self.WCHText
    end
    function button:SetWCHSelected(selected)
        self.WCHSelected = selected and true or false
        self.WCHAccent:ClearAllPoints()
        if self.WCHSelected then
            if self.WCHMarkerSide == "BOTTOM" then
                self.WCHAccent:SetSize(self:GetWidth() - 4, 2)
                self.WCHAccent:SetPoint("BOTTOM", self, "BOTTOM", 0, 1)
            else
                self.WCHAccent:SetSize(2, self:GetHeight() - 4)
                self.WCHAccent:SetPoint("LEFT", self, "LEFT", 1, 0)
            end
            self.WCHAccent:Show()
        else
            self.WCHAccent:Hide()
        end
        self:RefreshWCHStyle()
    end
    function button:RefreshWCHStyle()
        local disabled = not self:IsEnabled()
        local fill = THEME.surface
        if self.WCHRole == "accent" then fill = THEME.action end
        if self.WCHSelected then fill = THEME.selected end
        if self.WCHHovered and not disabled then fill = THEME.raised end
        if self.WCHPressed and not disabled then fill = THEME.selected end
        if disabled then fill = THEME.sidebar end
        StylePanel(self, fill[1], fill[2], fill[3], 1)
        if disabled then
            self.WCHText:SetTextColor(THEME.muted[1], THEME.muted[2], THEME.muted[3])
        elseif self.WCHRole == "accent" and not self.WCHSelected then
            self.WCHText:SetTextColor(THEME.text[1], THEME.text[2], THEME.text[3])
        elseif self.WCHSelected then
            self.WCHText:SetTextColor(THEME.orange[1], THEME.orange[2], THEME.orange[3])
        else
            self.WCHText:SetTextColor(THEME.text[1], THEME.text[2], THEME.text[3])
        end
    end
    button.WCHAccent = button:CreateTexture(nil, "OVERLAY")
    button.WCHAccent:SetColorTexture(THEME.orange[1], THEME.orange[2], THEME.orange[3], 1)
    button.WCHAccent:Hide()
    if button.WCHRole == "accent" then
        button.WCHAccent:SetSize(2, height - 4)
        button.WCHAccent:SetPoint("LEFT", button, "LEFT", 1, 0)
        button.WCHAccent:Show()
    end
    button:SetScript("OnMouseDown", function(self)
        self.WCHPressed = true
        self:RefreshWCHStyle()
    end)
    button:SetScript("OnMouseUp", function(self)
        self.WCHPressed = false
        self:RefreshWCHStyle()
    end)
    button:SetScript("OnEnter", function(self)
        self.WCHHovered = true
        self:RefreshWCHStyle()
    end)
    button:SetScript("OnLeave", function(self)
        self.WCHHovered = false
        self:RefreshWCHStyle()
    end)
    button:SetScript("OnEnable", function(self) self:RefreshWCHStyle() end)
    button:SetScript("OnDisable", function(self) self:RefreshWCHStyle() end)
    button:RefreshWCHStyle()
    return button
end

local localizedWidgets = {}

local function CreateLocalizedText(parent, key, size)
    local font = CreateText(parent, WCH:L(key), size)
    localizedWidgets[font] = key
    return font
end

local function CreateLocalizedButton(parent, width, height, key, role, markerSide)
    local button = CreateFlatButton(parent, width, height, WCH:L(key), role, markerSide)
    localizedWidgets[button] = key
    return button
end

local LayoutReagentTable

local function UpdateScrollBarVisibility(scroll, content)
    if not scroll or not content or not scroll.GetName then return end
    local name = scroll:GetName()
    local scrollBar = name and _G[name .. "ScrollBar"]
    if not scrollBar then return end

    if content:GetHeight() > scroll:GetHeight() + 1 then
        scrollBar:Show()
    else
        scroll:SetVerticalScroll(0)
        scrollBar:Hide()
    end
end

local function GetItemLink(itemID, fallbackName)
    if not itemID then return nil end
    local _, link = GetItemInfo(itemID)
    if link then return link end
    local name = WCH:GetLocalizedItemName(itemID, fallbackName)
    return string.format("|Hitem:%d|h[%s]|h", itemID, name)
end

local function GetCurrencyLink(currencyID)
    local name
    if C_CurrencyInfo and C_CurrencyInfo.GetCurrencyInfo then
        local info = C_CurrencyInfo.GetCurrencyInfo(currencyID)
        name = info and info.name
    elseif GetCurrencyInfo then
        name = GetCurrencyInfo(currencyID)
    end
    name = name or WCH:L("Currency")
    return string.format("|Hcurrency:%d|h[%s]|h", currencyID, name)
end

local customTooltip

local function OpenCustomTooltip(owner, anchor)
    if not customTooltip then
        customTooltip = CreateFrame("GameTooltip", "WCH_InterfaceTooltip", UIParent, "GameTooltipTemplate")
    end
    customTooltip:SetOwner(owner, anchor)
    return customTooltip
end

local function ShowCustomTooltip(tooltip)
    for index = 1, tooltip:NumLines() do
        ApplyInterfaceFont(_G[tooltip:GetName() .. "TextLeft" .. index])
    end
    tooltip:Show()
end

local function HideCustomTooltip(owner)
    if customTooltip and customTooltip:IsOwned(owner) then customTooltip:Hide() end
end

local function CreateIconButton(parent, size, kind, id, fallbackName)
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(size, size)
    button.IconTexture = button:CreateTexture(nil, "ARTWORK")
    button.IconTexture:SetAllPoints(button)
    button.kind = kind
    button.itemID = kind == "item" and id or nil
    button.currencyID = kind == "currency" and id or nil
    button.fallbackName = fallbackName

    button:SetScript("OnEnter", function(self)
        if self.kind == "faction" and self.fallbackName then
            local tooltip = OpenCustomTooltip(self, "ANCHOR_RIGHT")
            tooltip:SetText(WCH:L(self.fallbackName))
            ShowCustomTooltip(tooltip)
            return
        end
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if self.kind == "currency" and GameTooltip.SetCurrencyByID then
            GameTooltip:SetCurrencyByID(self.currencyID)
        elseif self.kind == "currency" and GameTooltip.SetHyperlink then
            GameTooltip:SetHyperlink("currency:" .. tostring(self.currencyID))
        elseif self.itemID then
            GameTooltip:SetItemByID(self.itemID)
        elseif self.fallbackName then
            GameTooltip:AddLine(self.fallbackName)
        end
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function(self)
        HideCustomTooltip(self)
        if GameTooltip and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    button:SetScript("OnClick", function(self)
        if not IsModifiedClick or not IsModifiedClick("CHATLINK") then return end
        local link
        if self.itemID then
            link = GetItemLink(self.itemID, self.fallbackName)
        elseif self.currencyID then
            link = GetCurrencyLink(self.currencyID)
        end
        if link and ChatEdit_InsertLink then
            ChatEdit_InsertLink(link)
        elseif link and HandleModifiedItemClick then
            HandleModifiedItemClick(link)
        end
    end)
    return button
end

-- Render standard WoW coin icons inline, without client-specific helpers.
local function FormatCopper(copper, compact)
    copper = math.max(0, math.floor(tonumber(copper) or 0))

    local gold = math.floor(copper / 10000)
    local silver = math.floor((copper % 10000) / 100)
    local remainder = copper % 100
    local goldIcon = "|TInterface\\MoneyFrame\\UI-GoldIcon:0|t"
    local silverIcon = "|TInterface\\MoneyFrame\\UI-SilverIcon:0|t"
    local copperIcon = "|TInterface\\MoneyFrame\\UI-CopperIcon:0|t"

    if compact then
        local parts = {}
        if gold > 0 then parts[#parts+1] = gold .. goldIcon end
        if silver > 0 then parts[#parts+1] = silver .. silverIcon end
        if remainder > 0 or #parts == 0 then parts[#parts+1] = remainder .. copperIcon end
        return table.concat(parts, " ")
    end

    if gold > 0 then
        return string.format("%d%s %02d%s %02d%s", gold, goldIcon, silver, silverIcon, remainder, copperIcon)
    elseif silver > 0 then
        return string.format("%d%s %02d%s", silver, silverIcon, remainder, copperIcon)
    end

    return string.format("%d%s", remainder, copperIcon)
end

-- Create main window
function UI:CreateWindow()

    if self.Frame then
        return
    end

    local frame = CreateFrame("Frame", "WCH_MainFrame", UIParent, "BackdropTemplate")

    local savedWidth, savedHeight = WCH:GetWindowSize()
    frame:SetSize(math.max(MIN_WINDOW_WIDTH, savedWidth), math.max(MIN_WINDOW_HEIGHT, savedHeight))
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("DIALOG")
    frame:Hide()

    if frame.SetBackdrop then
        frame:SetBackdrop({
            bgFile = "Interface/Buttons/WHITE8X8",
            edgeFile = "Interface/Buttons/WHITE8X8",
            tile = false,
            edgeSize = 1,
            insets = { left = 1, right = 1, top = 1, bottom = 1 },
        })
        frame:SetBackdropColor(THEME.canvas[1], THEME.canvas[2], THEME.canvas[3], 0.98)
        frame:SetBackdropBorderColor(THEME.border[1], THEME.border[2], THEME.border[3], 1)
    else
        -- Fallback for clients without BackdropTemplate support.
        local background = frame:CreateTexture(nil, "BACKGROUND")
        background:SetAllPoints(frame)
        background:SetColorTexture(THEME.canvas[1], THEME.canvas[2], THEME.canvas[3], 0.98)
        self.Background = background
    end

    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")

    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)

    self.Frame = frame

    local addonIcon = frame:CreateTexture(nil, "ARTWORK")
    addonIcon:SetSize(26, 26)
    addonIcon:SetPoint("TOPLEFT", frame, "TOPLEFT", 15, -7)
    addonIcon:SetTexture(ADDON_ICON_TEXTURE)

    -- Title
    local title = CreateLocalizedText(frame, "Crate Scout", 16)
    title:SetPoint("LEFT", addonIcon, "RIGHT", 8, 0)
    title:SetHeight(34)
    title:SetWidth(630)
    title:SetJustifyH("LEFT")
    title:SetJustifyV("MIDDLE")
    self.WindowTitle = title

    -- Close button
    local close = CreateFrame("Button", nil, frame)
    close:SetSize(28, 28)
    close:SetPoint("TOPRIGHT", -8, -8)
    close.Label = CreateText(close, "×", 24)
    close.Label:SetPoint("CENTER", close, "CENTER", 0, 1)
    close:SetScript("OnEnter", function() close.Label:SetTextColor(THEME.orange[1], THEME.orange[2], THEME.orange[3]) end)
    close:SetScript("OnLeave", function() close.Label:SetTextColor(THEME.text[1], THEME.text[2], THEME.text[3]) end)
    close:SetScript("OnClick", function() UI:Hide() end)
    self.CloseButton = close

    local sections = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    sections:SetSize(SIDEBAR_WIDTH, SECTIONS_HEIGHT)
    sections:SetPoint("TOPLEFT", 15, -40)
    StylePanel(sections, THEME.sidebar[1], THEME.sidebar[2], THEME.sidebar[3], 1)
    self.SectionsPanel = sections

    local function AddNavigationIcon(button, fallback)
        local icon = button:CreateTexture(nil, "ARTWORK")
        icon:SetSize(17, 17)
        icon:SetPoint("LEFT", button, "LEFT", 8, 0)
        icon:SetTexture(fallback)
        button.NavigationIcon = icon
        local label = button:GetFontString()
        label:ClearAllPoints()
        label:SetWidth(0)
        label:SetPoint("LEFT", icon, "RIGHT", 7, 0)
        label:SetPoint("RIGHT", button, "RIGHT", -6, 0)
        label:SetJustifyH("LEFT")
    end

    local function AddSubmenu(button, page)
        local arrow = button:CreateTexture(nil, "ARTWORK")
        arrow:SetTexture(MEDIA_PATH .. "DisclosureTriangle.tga")
        arrow:SetVertexColor(unpack(THEME.muted))
        arrow:SetSize(12, 12)
        arrow:SetPoint("RIGHT", -5, 0)
        button.SubmenuArrow = arrow
        button:SetScript("OnClick", function()
            if UI.Page == page then
                UI.submenuCollapsed = not UI.submenuCollapsed
                UI:LayoutPanels(frame:GetWidth(), frame:GetHeight())
            elseif page == "Details" then
                UI:SetSelectedGroup(UI.SelectedGroup)
            else
                UI:SetPage(page)
            end
        end)
    end

    local summarySection = CreateLocalizedButton(sections, SIDEBAR_WIDTH - 12, SECTION_BUTTON_HEIGHT, "Statistics")
    summarySection:SetPoint("TOPLEFT", 6, -7)
    AddNavigationIcon(summarySection, "Interface/Icons/INV_Misc_Book_09")
    AddSubmenu(summarySection, "Summary")
    self.SummarySectionButton = summarySection

    local cratesSection = CreateLocalizedButton(sections, SIDEBAR_WIDTH - 12, SECTION_BUTTON_HEIGHT, "Crates")
    cratesSection:SetPoint("TOPLEFT", summarySection, "BOTTOMLEFT", 0, -SECTION_BUTTON_GAP)
    AddNavigationIcon(cratesSection, "Interface/Icons/INV_Crate_01")
    AddSubmenu(cratesSection, "Details")
    self.CratesSectionButton = cratesSection

    local rewardsSection = CreateLocalizedButton(sections, SIDEBAR_WIDTH - 12, SECTION_BUTTON_HEIGHT, "Rewards")
    AddNavigationIcon(rewardsSection, "Interface/Icons/INV_Misc_Gift_01")
    AddSubmenu(rewardsSection, "Rewards")
    self.RewardsSectionButton = rewardsSection
    local reputationSection = CreateLocalizedButton(sections, SIDEBAR_WIDTH - 12, SECTION_BUTTON_HEIGHT, "Reputation")
    AddNavigationIcon(reputationSection, "Interface/Icons/INV_Misc_Note_01")
    reputationSection:SetScript("OnClick", function() UI:SetPage("Reputation") end)
    self.ReputationSectionButton = reputationSection
    local orders = CreateLocalizedButton(sections, SIDEBAR_WIDTH - 12, SECTION_BUTTON_HEIGHT, "Orders")
    AddNavigationIcon(orders, "Interface/Icons/INV_Scroll_03")
    AddSubmenu(orders, "Orders")
    self.OrdersSectionButton = orders
    local settingsSection = CreateLocalizedButton(frame, SIDEBAR_WIDTH - 12, SECTION_BUTTON_HEIGHT, "Settings")
    AddNavigationIcon(settingsSection, "Interface/Icons/INV_Misc_Gear_01")
    settingsSection:SetScript("OnClick", function() UI:SetPage("Settings") end)
    self.SettingsSectionButton = settingsSection
    self:CreateRewardsPanel(frame, sections, AddNavigationIcon)
    self:CreateSettingsPanel(frame, sections)
    self:CreateReputationPanel(frame, sections)
    self:CreateOrdersPanel(frame, sections, AddNavigationIcon)

    -- Levels are local to the crate section.
    local left = CreateFrame("Frame", nil, sections)
    left:SetPoint("TOPLEFT", cratesSection, "BOTTOMLEFT", 10, -2)
    self.LeftPanel = left
    for index = 1, #WCH.GroupOrder + 1 do
        local group = WCH.GroupOrder[index] or "My crates"
        local tab = CreateLocalizedButton(left, SIDEBAR_WIDTH-24, 23, WCH.GroupNames[group] or group, "normal", "LEFT")
        AddNavigationIcon(tab, group == "My crates" and "Interface/Icons/INV_Misc_Bag_08" or "Interface/Icons/INV_Misc_QuestionMark")
        tab:SetPoint("TOPLEFT", 0, -(index-1)*25)
        tab:SetScript("OnClick", function() UI:SetSelectedGroup(group) end)
        self.TabButtons[group] = tab
    end

    -- Right panel
    local right = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    right:SetSize(485, 335)
    right:SetPoint("TOPLEFT", sections, "TOPRIGHT", 10, 0)
    StylePanel(right, THEME.surface[1], THEME.surface[2], THEME.surface[3], 1)

    self.RightPanel = right
    CreateLocalizedText(right, "Crates", 21):SetPoint("TOPLEFT", 12, -10)

    local summaryPanel = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    summaryPanel:SetSize(650, 335)
    summaryPanel:SetPoint("TOPLEFT", sections, "TOPRIGHT", 10, 0)
    StylePanel(summaryPanel, THEME.surface[1], THEME.surface[2], THEME.surface[3], 1)
    self.SummaryPanel = summaryPanel
    -- All right panels share this bottom edge. The 16-unit gap includes the sidebar inset.
    settingsSection:SetPoint("BOTTOMRIGHT", summaryPanel, "BOTTOMLEFT", -16, 0)

    local summaryHeader = CreateFrame("Frame", nil, summaryPanel)
    summaryHeader:SetSize(620, 34)
    summaryHeader:SetPoint("TOPLEFT", 6, -5)
    self.SummaryHeader = summaryHeader
    local summaryTitle = CreateLocalizedText(summaryHeader, "Statistics", 21)
    summaryTitle:SetPoint("LEFT", summaryHeader, "LEFT", SUMMARY_SIDE_INSET, 0)
    summaryTitle:SetJustifyH("LEFT")
    self.SummaryTitle = summaryTitle
    self.StatsTabs = {}
    for i, key in ipairs({"Crates", "Orders"}) do
        local tab = CreateLocalizedButton(sections, SIDEBAR_WIDTH-24, 23, key, "normal", "LEFT")
        tab:SetPoint("TOPLEFT", summarySection, "BOTTOMLEFT", 10, -2-(i-1)*25)
        AddNavigationIcon(tab, key == "Orders" and "Interface/Icons/INV_Scroll_03" or "Interface/Icons/INV_Crate_01")
        tab:SetScript("OnClick", function()
            self.ShowWritPrices = key == "Orders"
            self:Refresh()
        end)
        self.StatsTabs[key] = tab
    end
    self.SummaryScanAllButton = CreateLocalizedButton(summaryHeader, SUMMARY_ACTION_WIDTH, 25, "Scan all prices", "accent")
    self.SummaryScanAllButton:SetPoint("TOPRIGHT", summaryHeader, "TOPRIGHT", -SUMMARY_SIDE_INSET, -5)
    self.SummaryScanAllButton:SetScript("OnClick", function()
        local auction = WCH.Auction
        if not auction or not auction:IsAuctionHouseOpen() then return end
        if self.ShowWritPrices then
            if auction.writScan then auction:CancelScan()
            elseif not auction.isScanning then auction:StartWritScan() end
        elseif auction.batchScan and not auction.writScan then
            auction:CancelScan()
        else
            auction:StartBatchScan()
        end
    end)
    self.SummaryActionStatus = CreateText(summaryHeader, "", 12)
    self.SummaryActionStatus:SetPoint("TOPLEFT", summaryHeader, "TOPLEFT", SUMMARY_SIDE_INSET, -37)
    self.SummaryActionStatus:SetJustifyH("LEFT")
    self.SummaryActionStatus:SetWordWrap(true)
    self.SummaryActionStatus:SetTextColor(unpack(THEME.muted))
    self.SummaryBatchStatus = CreateText(summaryHeader, "", 12)
    self.SummaryBatchStatus:SetPoint("TOPRIGHT", self.SummaryScanAllButton, "BOTTOMRIGHT", 0, -7)
    self.SummaryBatchStatus:SetWidth(296)
    self.SummaryBatchStatus:SetJustifyH("RIGHT")
    self.SummaryBatchStatus:SetWordWrap(true)
    self.SummaryEmptyText = CreateLocalizedText(summaryPanel, "No saved scans yet.", 16)
    self.SummaryEmptyText:SetPoint("TOP", summaryHeader, "BOTTOM", 0, -47)
    self.SummaryEmptyText:SetJustifyH("CENTER")

    self.SummaryPriceNote = CreateLocalizedText(summaryPanel, "Estimates use saved unit prices. Lot-based totals cover the crate and the required reagents at the time of the scan.", 12)
    self.SummaryPriceNote:SetPoint("BOTTOM", summaryPanel, "BOTTOM", 0, 8)
    self.SummaryPriceNote:SetJustifyH("LEFT")
    self.SummaryPriceNote:SetWordWrap(true)
    self.SummaryPriceNote:SetTextColor(THEME.muted[1], THEME.muted[2], THEME.muted[3])

    local summaryTableHeader = CreateFrame("Frame", nil, summaryPanel, "BackdropTemplate")
    summaryTableHeader:SetPoint("TOPLEFT", summaryPanel, "TOPLEFT", 6, -65)
    summaryTableHeader:SetHeight(27)
    StylePanel(summaryTableHeader, THEME.sidebar[1], THEME.sidebar[2], THEME.sidebar[3], 1)
    self.SummaryTableHeader = summaryTableHeader
    self.SummarySort = { key = DEFAULT_SUMMARY_SORT_COLUMN, descending = false }

    local summaryScroll = CreateFrame("ScrollFrame", "WCH_SummaryScroll", summaryPanel, "UIPanelScrollFrameTemplate")
    summaryScroll:SetPoint("TOPLEFT", summaryTableHeader, "BOTTOMLEFT", 0, -4)
    summaryScroll:SetPoint("BOTTOMRIGHT", -24, 42)
    local summaryContent = CreateFrame("Frame", nil, summaryScroll)
    summaryContent:SetSize(620, 1)
    summaryScroll:SetScrollChild(summaryContent)
    self.SummaryScroll = summaryScroll
    self.SummaryContent = summaryContent
    self.SummaryRows = {}
    self:CreateWritPrices(summaryPanel)
    local inventoryEvents = CreateFrame("Frame", nil, frame)
    inventoryEvents:RegisterEvent("BAG_UPDATE_DELAYED")
    inventoryEvents:RegisterEvent("QUEST_LOG_UPDATE")
    inventoryEvents:RegisterEvent("QUEST_TURNED_IN")
    inventoryEvents:SetScript("OnEvent", function(owner)
        if owner.pending or not frame:IsShown() then return end
        owner.pending = true
        C_Timer.After(0, function()
            owner.pending = nil
            if not frame:IsShown() then return end
            if self.Page == "Orders" then
                self:RefreshOrders()
            elseif self.Page == "Details" then
                self:RefreshDetails()
            elseif self.Page == "Summary" then
                self:RefreshSummary()
            end
        end)
    end)

    local scan = CreateLocalizedButton(right, 200, 24, "Scan all prices", "accent")
    scan:SetPoint("TOPRIGHT", -24, -5)
    self.ScanButton = scan
    scan:SetScript("OnClick", function()
        local auction = WCH.Auction
        if auction.batchScan and auction.isScanning then auction:CancelScan(); return end
        local crates = {}
        for _, crate in ipairs(WCH.Crates) do
            if MatchesCrateGroup(crate, self.SelectedGroup) then crates[#crates+1] = crate end
        end
        if #crates > 0 then auction:StartPriceScan(crates, true) end
    end)
    self.ScanStatus = CreateText(right, "", 12)
    self.ScanStatus:SetPoint("TOPRIGHT", scan, "BOTTOMRIGHT", 0, -4)
    self.ScanStatus:SetJustifyH("RIGHT")
    self.ReagentScroll = CreateFrame("ScrollFrame", "WCH_ReagentScroll", right, "UIPanelScrollFrameTemplate")
    self.ReagentScroll:SetPoint("TOPLEFT", 6, -97)
    self.ReagentScroll:SetPoint("BOTTOMRIGHT", -24, 5)
    self.ReagentContent = CreateFrame("Frame", nil, self.ReagentScroll)
    self.ReagentContent:SetSize(445, 1)
    self.ReagentScroll:SetScrollChild(self.ReagentContent)
    self.ReagentRows = {}
    self.expandedCrates = {}
    self.autoExpandReady = {}
    self.ReagentSort = { key = DEFAULT_REAGENT_SORT_COLUMN, descending = false }

    if frame.SetResizable then frame:SetResizable(true) end
    if frame.SetResizeBounds then
        frame:SetResizeBounds(MIN_WINDOW_WIDTH, MIN_WINDOW_HEIGHT, 1400, 1000)
    else
        if frame.SetMinResize then frame:SetMinResize(MIN_WINDOW_WIDTH, MIN_WINDOW_HEIGHT) end
        if frame.SetMaxResize then frame:SetMaxResize(1400, 1000) end
    end
    frame:SetClampedToScreen(true)
    frame:SetScript("OnSizeChanged", function(_, width, height)
        WCH:SaveWindowSize(width, height)
        UI:LayoutPanels(width, height)
    end)

    local resize = CreateFrame("Button", nil, frame)
    resize:SetSize(16, 16)
    resize:SetPoint("BOTTOMRIGHT", -3, 3)
    resize:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    resize:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
    resize:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
    resize:SetScript("OnMouseDown", function(_, mouseButton)
        if mouseButton == "LeftButton" then frame:StartSizing("BOTTOMRIGHT") end
    end)
    resize:SetScript("OnMouseUp", function()
        frame:StopMovingOrSizing()
    end)
    self.ResizeButton = resize

    table.insert(UISpecialFrames, frame:GetName())
    frame:SetScript("OnHide", function()
        self:ResetSummarySort()
        self.WritPrices.sort.key = "rate"
        self.WritPrices.sort.descending = false
        self.RewardSort.key = DEFAULT_REWARD_SORT_COLUMN
        self.OrderSort.key = "Writ"
        self.OrderSort.descending = false
        self.RewardSort.descending = false
        self.ReagentSort.key = DEFAULT_REAGENT_SORT_COLUMN
        self.ReagentSort.descending = false
        self.RewardScroll:SetVerticalScroll(0)
        self.ReagentScroll:SetVerticalScroll(0)
    end)

    self:LayoutPanels(frame:GetWidth(), frame:GetHeight())
    self:Refresh()
end

function UI:LayoutPanels(width, height)
    if not (self.LeftPanel and self.RightPanel and self.SummaryPanel) then return end
    local leftWidth = SIDEBAR_WIDTH
    local showingRewards = self.Page == "Rewards"
    local rightWidth = math.max(405, width - leftWidth - 40)
    local panelHeight = math.max(285, height - 105)
    local summaryWidth = rightWidth

    self.SectionsPanel:SetWidth(leftWidth)
    self.SummarySectionButton:SetWidth(leftWidth - 12)
    self.CratesSectionButton:SetWidth(leftWidth - 12)
    self.RewardsSectionButton:SetWidth(leftWidth - 12)
    self.ReputationSectionButton:SetWidth(leftWidth - 12)
    self.OrdersSectionButton:SetWidth(leftWidth - 12)
    self.SettingsSectionButton:SetWidth(leftWidth - 12)
    if self.submenuPage ~= self.Page then
        self.submenuPage = self.Page
        self.submenuCollapsed = false
    end
    local cratesOpen = self.Page == "Details" and not self.submenuCollapsed
    local rewardsOpen = showingRewards and not self.submenuCollapsed
    local limit = math.max(24, height - SECTIONS_HEIGHT - 118)
    local crateHeight = math.min(limit, (#WCH.GroupOrder+1)*25)
    local rewardHeight = math.min(limit, #WCH.FavorRewardGroups*24-2)
    self.LeftPanel:SetSize(leftWidth-22, crateHeight)
    self.RewardCategoriesPanel:SetSize(SIDEBAR_WIDTH-22, rewardHeight)
    local crateGap = cratesOpen and crateHeight+2 or 0
    local rewardGap = rewardsOpen and rewardHeight+2 or 0
    local statsOpen = self.Page == "Summary" and not self.submenuCollapsed
    local statsGap = statsOpen and 52 or 0
    for _, tab in pairs(self.StatsTabs) do tab:SetShown(statsOpen) end
    self.SummarySectionButton.SubmenuArrow:SetRotation(statsOpen and -math.pi/2 or 0)
    self.CratesSectionButton:SetPoint("TOPLEFT",self.SummarySectionButton,"BOTTOMLEFT",0,-SECTION_BUTTON_GAP-statsGap)
    local ordersOpen = self.Page == "Orders" and not self.submenuCollapsed
    local ordersGap = ordersOpen and (#self.OrdersPanel.tabs*25+2) or 0
    for _, tab in ipairs(self.OrdersPanel.tabs) do tab:SetShown(ordersOpen) end
    self.OrdersSectionButton.SubmenuArrow:SetRotation(ordersOpen and -math.pi/2 or 0)
    self.SectionsPanel:SetHeight(SECTIONS_HEIGHT+statsGap+crateGap+rewardGap+ordersGap)
    self.OrdersSectionButton:SetPoint("TOPLEFT",self.CratesSectionButton,"BOTTOMLEFT",0,-SECTION_BUTTON_GAP-crateGap)
    self.ReputationSectionButton:SetPoint("TOPLEFT",self.OrdersSectionButton,"BOTTOMLEFT",0,-SECTION_BUTTON_GAP-ordersGap)
    self.RewardsSectionButton:SetPoint("TOPLEFT",self.ReputationSectionButton,"BOTTOMLEFT",0,-SECTION_BUTTON_GAP)
    self.CratesSectionButton.SubmenuArrow:SetRotation(cratesOpen and -math.pi/2 or 0)
    self.RewardsSectionButton.SubmenuArrow:SetRotation(rewardsOpen and -math.pi/2 or 0)
    self.RightPanel:SetSize(rightWidth, panelHeight + 42)
    self.SummaryPanel:SetSize(summaryWidth, panelHeight + 42)
    self.ReputationPanel:SetSize(rightWidth, panelHeight + 42)
    self.OrdersPanel:SetSize(rightWidth, panelHeight + 42)
    self.SettingsPanel:SetSize(rightWidth, panelHeight + 42)
    self.RewardsPanel:SetSize(rightWidth, panelHeight + 42)
    self:LayoutRewards(rightWidth)
    self.ReagentContent:SetWidth(rightWidth-30)
    self.ScanStatus:SetWidth(rightWidth-30)
    local summaryContentWidth = summaryWidth - 30
    self.SummaryContent:SetWidth(summaryContentWidth)
    self.SummaryHeader:SetWidth(summaryContentWidth)
    local scanWidth = SUMMARY_ACTION_WIDTH
    if self.ShowWritPrices then
        local tabRight = SUMMARY_SIDE_INSET + self.SummaryTitle:GetStringWidth()
        local controlsWidth = 21 + 2 + self.WritPrices.rewardLabel:GetStringWidth() + 3 + self.WritPrices.rewardIcon:GetWidth() + 8 + 94 + 6
        scanWidth = math.min(scanWidth, math.max(100, summaryContentWidth - tabRight - controlsWidth - SUMMARY_SIDE_INSET - 8))
    end
    self.SummaryScanAllButton:SetWidth(scanWidth)
    self.SummaryActionStatus:SetWidth(summaryContentWidth - self.SummaryBatchStatus:GetWidth() - 2 * SUMMARY_SIDE_INSET - 12)
    self.SummaryPriceNote:SetWidth(summaryContentWidth - 16)
    self.SummaryTableHeader:SetWidth(summaryContentWidth)
    self.WindowTitle:SetWidth(width - 90)

    if self.ReagentColumns then LayoutReagentTable(self) end
    UpdateScrollBarVisibility(self.ReagentScroll, self.ReagentContent)
    UpdateScrollBarVisibility(self.SummaryScroll, self.SummaryContent)

    local showingCrates = self.Page == "Details"
    self.SummaryPanel:SetShown(self.Page == "Summary")
    self.RewardsPanel:SetShown(showingRewards)
    self.ReputationPanel:SetShown(self.Page == "Reputation")
    self.OrdersPanel:SetShown(self.Page == "Orders")
    self.SettingsPanel:SetShown(self.Page == "Settings")
    self.RewardCategoriesPanel:SetShown(rewardsOpen)
    self.LeftPanel:SetShown(cratesOpen)
    self.RightPanel:SetShown(showingCrates)
end

local REP_RANKS = { "Hated", "Hostile", "Unfriendly", "Neutral", "Friendly", "Honored", "Revered", "Exalted" }
local CRATE_REPUTATION_NOTE = "Filled crates award Merchant's Favor. Ordinary crate turn-ins grant no reputation."

local function GetTextWidth(fontString)
    if fontString.GetUnboundedStringWidth then
        return fontString:GetUnboundedStringWidth()
    end
    return fontString:GetStringWidth()
end

local REP_COLUMN_GAP, REP_ROW_INSET = 10, 8

local function CreateCompletionIcon(cell)
    local icon = CreateFrame("Frame", nil, cell)
    icon:SetSize(20, 20)
    icon:SetPoint("CENTER")
    icon:EnableMouse(true)
    icon.circle = icon:CreateTexture(nil, "BACKGROUND")
    icon.circle:SetAllPoints()
    icon.circle:SetTexture("Interface/CharacterFrame/TempPortraitAlphaMask")
    icon.mark = icon:CreateTexture(nil, "ARTWORK")
    icon.mark:SetSize(16, 16)
    icon.mark:SetPoint("CENTER")
    icon:SetScript("OnEnter", function(owner)
        GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
        GameTooltip:SetText(WCH:L(owner.completed and "Completed" or "Not completed"))
        GameTooltip:Show()
    end)
    icon:SetScript("OnLeave", function(owner)
        if GameTooltip:IsOwned(owner) then GameTooltip:Hide() end
    end)
    return icon
end

local function SetCompletionIcon(icon, completed)
    icon.completed = completed
    if completed then
        icon.circle:SetVertexColor(0.12, 0.42, 0.14)
        icon.mark:SetTexture("Interface/RaidFrame/ReadyCheck-Ready")
    else
        icon.circle:SetVertexColor(0.48, 0.10, 0.10)
        icon.mark:SetTexture("Interface/RaidFrame/ReadyCheck-NotReady")
    end
    if GameTooltip:IsOwned(icon) then icon:GetScript("OnEnter")(icon) end
end

local function LayoutReputationTable(panel)
    local width = panel.TableScroll:GetWidth()
    if width < 1 then return end
    panel.TableContent:SetWidth(width)
    local methodWidth = math.min(220, math.max(156, math.floor(width * 0.23)))
    local pointsWidth = 0
    for _, row in ipairs(panel.Rows) do
        pointsWidth = math.max(pointsWidth, GetTextWidth(row.Points))
    end
    pointsWidth = math.ceil(pointsWidth) + 4
    local hintWidth = math.max(1, width - 2 * REP_ROW_INSET - 3 * REP_COLUMN_GAP - 20 - methodWidth - pointsWidth)
    local height = 0
    for _, row in ipairs(panel.Rows) do
        row:SetWidth(width)
        row.Method:SetWidth(methodWidth)
        row.Points:SetWidth(pointsWidth)
        row.Hint:SetWidth(hintWidth)
        local linesHeight = math.max(row.Method:GetStringHeight(), row.Points:GetStringHeight(), row.Hint:GetStringHeight())
        local rowHeight = math.max(row.MinHeight, math.ceil(linesHeight) + 10)
        row:SetHeight(rowHeight)
        height = height + rowHeight + 2
    end
    panel.Note:SetWidth(width)
    panel.TableContent:SetHeight(height - 2 + 9 + math.ceil(panel.Note:GetStringHeight()) + 2)
    UpdateScrollBarVisibility(panel.TableScroll, panel.TableContent)
end

local function GetFavorInfo()
    if C_CurrencyInfo and C_CurrencyInfo.GetCurrencyInfo then
        local info = C_CurrencyInfo.GetCurrencyInfo(3402)
        if info then return info.iconFileID, info.quantity end
    end
    if GetCurrencyInfo then
        local _, quantity, icon = GetCurrencyInfo(3402)
        return icon, quantity
    end
end

local function GetReputationItemLink(itemID, key)
    local name = WCH:L(key)
    local link = GetItemLink(itemID, name)
    if GAME_LOCALE == WCH.Locale then return link end
    -- Keep the game's item payload and quality color when replacing its caption.
    return (link:gsub("|h%[.-%]|h", function() return "|h[" .. name .. "]|h" end, 1))
end

local function GetReceiptVendorName(camp, inPurchaseText)
    if WCH.Locale == "ruRU" then
        return inPurchaseText and camp.vendorRuGenitive or camp.vendorRu
    end
    return WCH:L(camp.vendor)
end

local originalStrata
local hookedMap
local function OpenWaypointMap(frame, mapID)
    if C_Map.OpenWorldMap then
        C_Map.OpenWorldMap(mapID)
    elseif OpenWorldMap then
        OpenWorldMap(mapID)
    elseif ShowWorldMap and WorldMapFrame and WorldMapFrame.SetMapID then
        ShowWorldMap()
        WorldMapFrame:SetMapID(mapID)
    end

    if WorldMapFrame and WorldMapFrame:IsShown() then
        if hookedMap ~= WorldMapFrame then
            hookedMap = WorldMapFrame
            hookedMap:HookScript("OnHide", function()
                if originalStrata then
                    frame:SetFrameStrata(originalStrata)
                    originalStrata = nil
                end
            end)
        end
        originalStrata = originalStrata or frame:GetFrameStrata()
        frame:SetFrameStrata("LOW")
    end
end

function UI:CreateReputationPanel(frame, sections)
    local panel = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    panel:SetPoint("TOPLEFT", sections, "TOPRIGHT", 10, 0)
    StylePanel(panel, THEME.surface[1], THEME.surface[2], THEME.surface[3], 1)
    self.ReputationPanel = panel

    local title = CreateLocalizedText(panel, "Reputation", 21)
    title:SetPoint("TOPLEFT", 12, -10)
    panel.Emblem = panel:CreateTexture(nil, "ARTWORK")
    panel.Emblem:SetSize(20, 20)
    panel.Emblem:SetTexCoord(0, 0.65, 0, 0.65)
    panel.Emblem:SetPoint("TOPLEFT", 12, -38)
    panel.Camp = CreateText(panel, "", 16)
    panel.Camp:SetPoint("LEFT", panel.Emblem, "RIGHT", 4, 0)
    panel.Rank = CreateText(panel, "", 14)
    panel.Rank:SetPoint("TOPLEFT", 12, -67)
    panel.Points = CreateText(panel, "", 14)
    panel.Points:SetPoint("TOPRIGHT", -12, -67)

    panel.Bar = CreateFrame("StatusBar", nil, panel)
    panel.Bar:SetPoint("TOPLEFT", 12, -88)
    panel.Bar:SetPoint("TOPRIGHT", -12, -88)
    panel.Bar:SetHeight(6)
    panel.Bar:SetStatusBarTexture("Interface/Buttons/WHITE8X8")
    panel.Bar:SetStatusBarColor(unpack(THEME.green))
    local track = panel.Bar:CreateTexture(nil, "BACKGROUND")
    track:SetAllPoints()
    track:SetColorTexture(unpack(THEME.border))
    panel.Remaining = CreateText(panel, "", 12)
    panel.Remaining:SetPoint("TOPLEFT", panel.Bar, "BOTTOMLEFT", 0, -6)
    panel.Gain = CreateText(panel, "", 12)
    panel.Gain:SetPoint("TOPRIGHT", panel.Bar, "BOTTOMRIGHT", 0, -6)
    panel.Remaining:SetTextColor(unpack(THEME.muted))
    panel.Gain:SetTextColor(unpack(THEME.muted))

    local heading = CreateLocalizedText(panel, "How to earn reputation", 15)
    heading:SetPoint("TOPLEFT", 12, -129)
    local scroll = CreateFrame("ScrollFrame", "WCH_ReputationScroll", panel, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 12, -153)
    scroll:SetPoint("BOTTOMRIGHT", -26, 8)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(1, 1)
    scroll:SetScrollChild(content)
    panel.TableScroll, panel.TableContent = scroll, content
    panel.Rows = {}

    local function Row(previous, height, color, method, points, hint)
        local row = CreateFrame("Frame", nil, content, "BackdropTemplate")
        if previous then
            row:SetPoint("TOPLEFT", previous, "BOTTOMLEFT", 0, -2)
        else
            row:SetPoint("TOPLEFT", content, "TOPLEFT")
        end
        row.MinHeight = height
        StylePanel(row, color[1], color[2], color[3], 1)
        local function Cell(key, preceding)
            local text = CreateLocalizedText(row, key, 13)
            if preceding then
                text:SetPoint("LEFT", preceding, "RIGHT", REP_COLUMN_GAP, 0)
            else
                text:SetPoint("LEFT", row, "LEFT", REP_ROW_INSET + 20 + REP_COLUMN_GAP, 0)
            end
            text:SetJustifyH("LEFT")
            text:SetWordWrap(true)
            text:SetMaxLines(0)
            return text
        end
        row.Method = Cell(method)
        row.Points = Cell(points, row.Method)
        row.Hint = Cell(hint, row.Points)
        panel.Rows[#panel.Rows + 1] = row
        return row
    end
    local header = Row(nil, 25, THEME.sidebar, "Method", "Reputation points", "What to do")
    local statusHeader = CreateText(header, "|TInterface/RaidFrame/ReadyCheck-Ready:16:16|t", 12)
    statusHeader:SetWidth(20)
    statusHeader:SetJustifyH("CENTER")
    statusHeader:SetPoint("LEFT", header, "LEFT", REP_ROW_INSET, 0)
    local pointsHeader = CreateFrame("Frame", nil, header)
    pointsHeader:SetAllPoints(header.Points)
    pointsHeader:EnableMouse(true)
    pointsHeader:SetScript("OnEnter", function(owner)
        GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
        GameTooltip:SetText(WCH:L("Rewards are shown before character bonuses."))
        GameTooltip:Show()
    end)
    pointsHeader:SetScript("OnLeave", function(owner)
        if GameTooltip:IsOwned(owner) then GameTooltip:Hide() end
    end)
    panel.LabelRow = Row(header, 42, THEME.raised, "First crate’s shipping label", "+2 000", "")
    panel.HiredRow = Row(panel.LabelRow, 42, THEME.surface, "You're Hired!", "+3 000", "After Shipping Label, turn in 3 more stocked Waylaid Crates. Also awards 25 Merchant's Favor and a Sealed Journeyman's Writ.")
    panel.DeliveriesRow = Row(panel.HiredRow, 42, THEME.raised, "Special Deliveries", "+4 000", "After You're Hired!, fulfill 3 Craftsman's Writs. Also awards 30 Merchant's Favor and a choice of a Journeyman, Expert, or Artisan writ.")
    panel.WritRow = Row(panel.DeliveriesRow, 42, THEME.surface, "Craftsman's writs", "+175 / 225 / 300", "")
    panel.ReturnRow = Row(panel.WritRow, 42, THEME.raised, "Empty crate with a receipt", "+50", "")
    for _, row in ipairs({panel.LabelRow, panel.HiredRow, panel.DeliveriesRow}) do
        row.completion = CreateCompletionIcon(row)
        row.completion:ClearAllPoints()
        row.completion:SetPoint("LEFT", row, "LEFT", REP_ROW_INSET, 0)
    end
    for _, row in ipairs({panel.LabelRow, panel.WritRow, panel.ReturnRow}) do
        row:SetHyperlinksEnabled(true)
        row:SetScript("OnHyperlinkClick", function(owner, link, text, button)
            if link:match("^item:") or link == "currency:3402" then
                SetItemRef(link, text, button)
            elseif (link == "cratescout:vendor" or link == "cratescout:recipient") and button == "LeftButton" then
                local camp = panel.CampData
                if not camp then return end
                local name, x, y
                if link == "cratescout:recipient" then
                    name, x, y = WCH:L(camp.recipient), camp.recipientX, camp.recipientY
                else
                    name, x, y = GetReceiptVendorName(camp), camp.x, camp.y
                end
                if C_Map.CanSetUserWaypointOnMap(camp.map) then
                    local point = UiMapPoint.CreateFromCoordinates(camp.map, x, y)
                    if C_Map.SetUserWaypoint(point) ~= false then
                        if C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then
                            C_SuperTrack.SetSuperTrackedUserWaypoint(true)
                        end
                        OpenWaypointMap(frame, camp.map)
                        return
                    end
                end
                WCH:Print(WCH:L("Waypoint unavailable (%s, %.1f, %.1f).", name, x * 100, y * 100))
            end
        end)
        row:SetScript("OnHyperlinkEnter", function(owner, link)
            GameTooltip:SetOwner(owner, "ANCHOR_CURSOR")
            if link == "cratescout:vendor" then
                GameTooltip:SetText(WCH:L("Click to open the map at the vendor."))
            elseif link == "cratescout:recipient" then
                GameTooltip:SetText(WCH:L("Click to open the map at the turn-in location."))
            else
                GameTooltip:SetHyperlink(link)
            end
            GameTooltip:Show()
        end)
        row:SetScript("OnHyperlinkLeave", function(owner)
            if GameTooltip:IsOwned(owner) then GameTooltip:Hide() end
        end)
    end
    local note = CreateLocalizedText(content, CRATE_REPUTATION_NOTE, 12)
    panel.Note = note
    note:SetPoint("TOPLEFT", panel.ReturnRow, "BOTTOMLEFT", 0, -9)
    note:SetJustifyH("LEFT")
    note:SetWordWrap(true)
    note:SetTextColor(unpack(THEME.muted))
    scroll:HookScript("OnSizeChanged", function() LayoutReputationTable(panel) end)
    panel:SetScript("OnShow", function() LayoutReputationTable(panel) end)
end

function UI:RefreshReputation()
    local panel = self.ReputationPanel
    local camp, side, data, gain = WCH:GetTradeReputation()
    panel.Emblem:SetTexture(side and ("Interface/TargetingFrame/UI-PVP-" .. side))
    panel.Camp:SetText(camp and WCH:L(camp.name) or "")
    panel.Rank:SetText(data and WCH:L(REP_RANKS[data.reaction]) or WCH:L("Reputation unavailable"))
    panel.Gain:SetText(gain and WCH:L("This session: %+d", gain) or "")
    local points, span = 0, 1
    local progress, remaining = "", ""
    if data then
        if data.reaction == 8 then
            points, remaining = 1, WCH:L("Highest rank reached")
        else
            span = math.max(1, data.nextReactionThreshold - data.currentReactionThreshold)
            points = math.max(0, math.min(span, data.currentStanding - data.currentReactionThreshold))
            progress = string.format("%d / %d", points, span)
            remaining = WCH:L("Next rank: %s (%d remaining)", WCH:L(REP_RANKS[data.reaction + 1]), span - points)
        end
    end
    panel.Bar:SetMinMaxValues(0, span)
    panel.Bar:SetValue(points)
    panel.Points:SetText(progress)
    panel.Remaining:SetText(remaining)
    panel.CampData = camp
    for _, row in ipairs({panel.LabelRow, panel.HiredRow, panel.DeliveriesRow}) do
        row.completion:SetShown(camp ~= nil)
    end
    local labelHint, hint = "—", "—"
    if camp then
        local label = GetReputationItemLink(camp.labelItem, "Shipping Label")
        labelHint = WCH:L("Your first filled crate gives you %s. Use it to start the one-time reputation quest.", label)
        local deliveriesDone = C_QuestLog.IsQuestFlaggedCompleted(camp.deliveriesQuest)
        local hiredDone = deliveriesDone or C_QuestLog.IsQuestFlaggedCompleted(camp.hiredQuest)
            or C_QuestLog.IsOnQuest(camp.deliveriesQuest)
        local done = hiredDone or C_QuestLog.IsQuestFlaggedCompleted(camp.labelQuest)
            or C_QuestLog.IsOnQuest(camp.hiredQuest)
        SetCompletionIcon(panel.LabelRow.completion, done)
        SetCompletionIcon(panel.HiredRow.completion, hiredDone)
        SetCompletionIcon(panel.DeliveriesRow.completion, deliveriesDone)
        local recipient = "|cffffb347|Hcratescout:recipient|h[" .. WCH:L(camp.recipient) .. "]|h|r"
        labelHint = labelHint .. " " .. (done and WCH:L("Quest already completed.") or WCH:L("Deliver the label to %s.", recipient))
        local vendor = "|cffffb347|Hcratescout:vendor|h[" .. GetReceiptVendorName(camp, true) .. "]|h|r"
        local icon = GetFavorInfo() or "Interface/Icons/INV_Misc_Coin_01"
        local favor = string.format("|Hcurrency:3402|h|T%s:14:14|t|h", tostring(icon))
        hint = WCH:L("Once you reach Friendly, buy a forged receipt from %s for 15 %s. Attach it to an empty crate and take the crate to %s.", vendor, favor, recipient)
    end
    panel.LabelRow.Hint:SetText(labelHint)
    panel.WritRow.Hint:SetText(WCH:L("Open %s, %s or %s to receive a random crafting order of that tier. Complete the order to earn reputation.",
        GetReputationItemLink(262888, "Sealed Journeyman's Writ"),
        GetReputationItemLink(262889, "Sealed Expert's Writ"),
        GetReputationItemLink(262890, "Sealed Artisan's Writ")))
    if data and data.reaction >= 5 then
        local cheapest, price
        for _, crate in ipairs(WCH.Crates) do
            local cost = WCH:GetSavedPrice(crate.name, crate.itemID)
            if type(cost) == "number" and cost > 0 and (not price or cost < price) then
                cheapest, price = crate, cost
            end
        end
        if cheapest then
            local name = WCH:L(cheapest.name)
            if GAME_LOCALE == WCH.Locale then name = WCH:GetLocalizedItemName(cheapest.itemID, name) end
            hint = hint .. "\n" .. WCH:L("Lowest saved price: %s — %s", WCH:ColorItemName(cheapest.itemID, name), FormatCopper(price))
        end
    end
    panel.ReturnRow.Hint:SetText(hint)
    LayoutReputationTable(panel)
end

local START_PAGES = {
    { key = "Last", label = "Last opened", width = 154 },
    { key = "Summary", label = "Statistics", width = 100 },
    { key = "Details", label = "Crates", width = 86 },
    { key = "Rewards", label = "Rewards", width = 92 },
    { key = "Reputation", label = "Reputation", width = 102 },
    { key = "Orders", label = "Orders", width = 80 },
}

local LANGUAGE_CHOICES = { "auto", "ruRU", "enUS", "zhCN" }
local LANGUAGE_LABELS = { auto = "Game language", ruRU = "Русский", enUS = "English", zhCN = "简体中文" }

function UI:CreateSettingsPanel(frame, sections)
    local panel = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    panel:SetPoint("TOPLEFT", sections, "TOPRIGHT", 10, 0)
    StylePanel(panel, THEME.surface[1], THEME.surface[2], THEME.surface[3], 1)
    self.SettingsPanel = panel

    local version = CreateText(panel, "", 12)
    version:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -12, 9)
    version:SetJustifyH("RIGHT")
    version:SetTextColor(unpack(THEME.muted))
    self.SettingsVersion = version

    local function Label(text, size, offset)
        local label = CreateLocalizedText(panel, text, size)
        label:SetPoint("TOPLEFT", panel, "TOPLEFT", 12, -offset)
    end

    Label("Settings", 21, 10)
    local languageLabel = CreateLocalizedText(panel, "Interface language", 14)
    languageLabel:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -12, -48)
    local language = CreateFrame("DropdownButton", nil, panel, "WowStyle1DropdownTemplate")
    language:SetSize(190, 25)
    language:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -12, -68)
    local function SelectLanguage(value)
        WCH:GetUISettings().language = value
        WCH:ApplyLanguage(value)
        for font, size in pairs(interfaceFonts) do
            SetInterfaceFont(font, size)
        end
        for widget, key in pairs(localizedWidgets) do
            widget:SetText(WCH:L(key))
        end
        if self.AuctionButton then
            ApplyInterfaceFont(self.AuctionButton:GetFontString())
            self.AuctionButton:SetText(WCH:L("Crates"))
        end
        self:RefreshSettings()
    end
    language:SetupMenu(function(_, root)
        for _, value in ipairs(LANGUAGE_CHOICES) do
            root:CreateRadio(WCH:L(LANGUAGE_LABELS[value]), function(choice)
                return WCH.Language == choice
            end, SelectLanguage, value)
        end
    end)
    self.SettingsLanguage = language
    local languageNote = CreateLocalizedText(panel, "Item names and game tooltips use the game language.", 12)
    languageNote:SetPoint("TOPRIGHT", language, "BOTTOMRIGHT", 0, -7)
    languageNote:SetWidth(210)
    languageNote:SetJustifyH("RIGHT")
    languageNote:SetWordWrap(true)
    languageNote:SetTextColor(unpack(THEME.muted))

    Label("Minimap button", 14, 48)
    local minimap = CreateFlatButton(panel, 154, 25, "")
    minimap:SetPoint("TOPLEFT", 12, -68)
    minimap:SetScript("OnClick", function()
        local settings = WCH:GetUISettings()
        settings.minimapHidden = not settings.minimapHidden
        self:RefreshMinimapButton()
        self:RefreshSettings()
    end)
    self.SettingsMinimap = minimap

    Label("Page on first open", 14, 109)
    self.SettingsStartButtons = {}
    local x = 12
    for _, option in ipairs(START_PAGES) do
        local key = option.key
        local button = CreateLocalizedButton(panel, option.width, 25, option.label)
        button:SetPoint("TOPLEFT", x, -129)
        button:SetScript("OnClick", function()
            WCH:GetUISettings().startPage = key
            self:RefreshSettings()
        end)
        self.SettingsStartButtons[key] = button
        x = x + option.width + 6
    end

    Label("Table density", 14, 170)
    local regular = CreateLocalizedButton(panel, 110, 25, "Regular density")
    regular:SetPoint("TOPLEFT", 12, -190)
    local compact = CreateLocalizedButton(panel, 110, 25, "Compact density")
    compact:SetPoint("LEFT", regular, "RIGHT", 6, 0)
    self.SettingsRegularDensity = regular
    self.SettingsCompactDensity = compact
    local function SetDensity(isCompact)
        WCH:GetUISettings().compactTables = isCompact
        self.SummaryScroll:SetVerticalScroll(0)
        self.RewardScroll:SetVerticalScroll(0)
        self.ReagentScroll:SetVerticalScroll(0)
        self:RefreshSettings()
    end
    regular:SetScript("OnClick", function() SetDensity(false) end)
    compact:SetScript("OnClick", function() SetDensity(true) end)

    local reset = CreateLocalizedButton(panel, 242, 25, "Reset window size and position")
    reset:SetPoint("TOPLEFT", 12, -232)
    reset:SetScript("OnClick", function()
        if frame.SetUserPlaced then frame:SetUserPlaced(false) end
        frame:ClearAllPoints()
        frame:SetPoint("CENTER", UIParent, "CENTER")
        frame:SetSize(MIN_WINDOW_WIDTH, MIN_WINDOW_HEIGHT)
        WCH:SaveWindowSize(MIN_WINDOW_WIDTH, MIN_WINDOW_HEIGHT)
    end)
end

function UI:RefreshSettings()
    local settings = WCH:GetUISettings()
    self.SettingsVersion:SetText(WCH:L("Version %s", WCH.Version))
    ApplyInterfaceFont(self.SettingsLanguage.Text or self.SettingsLanguage:GetFontString())
    self.SettingsLanguage:OverrideText(WCH:L(LANGUAGE_LABELS[WCH.Language]))
    self.SettingsMinimap:SetText(WCH:L(settings.minimapHidden and "Show minimap button" or "Hide minimap button"))
    local startPage = settings.startPage or "Last"
    for key, button in pairs(self.SettingsStartButtons) do
        button:SetWCHSelected(key == startPage)
    end
    self.SettingsRegularDensity:SetWCHSelected(not settings.compactTables)
    self.SettingsCompactDensity:SetWCHSelected(settings.compactTables)
end

local function GetItemIcon(itemID)
    if C_Item and C_Item.GetItemIconByID then
        local icon = C_Item.GetItemIconByID(itemID)
        if icon then return icon end
    end
    if _G.GetItemIcon then
        local icon = _G.GetItemIcon(itemID)
        if icon then return icon end
    end
    local _, _, _, _, _, _, _, _, _, icon = GetItemInfo(itemID)
    return icon
end

local REWARD_ROW_HEIGHT = 40
local REWARD_TABLE_LEFT_INSET = 8
local REWARD_TABLE_RIGHT_INSET = 26
local REWARD_COLUMNS = {
    { key = "Price", label = "Price", width = 70, justify = "RIGHT" },
    { key = "Skill", label = "Skill", width = 63 },
    { key = "Reputation", label = "Reputation", width = 114 },
    { key = "Faction", label = "Faction", width = 66 },
}
local REWARD_STANDINGS = { [4] = "Neutral", [5] = "Friendly", [6] = "Honored", [7] = "Revered", [8] = "Exalted" }
local REWARD_FACTION_ORDER = { Alliance = 1, Horde = 2 }
local REWARD_SORT_VALUES = {
    Item = function(reward)
        return WCH:GetLocalizedItemName(reward[1], "")
    end,
    Faction = function(reward) return REWARD_FACTION_ORDER[reward[5]] or 3 end,
    Reputation = function(reward) return reward[4] end,
    Skill = function(reward) return reward[3] end,
    Price = function(reward) return reward[2] end,
}
local TABLE_SORT_ARROW_UP = "Interface/Buttons/UI-ScrollBar-ScrollUpButton-Up"
local TABLE_SORT_ARROW_DOWN = "Interface/Buttons/UI-ScrollBar-ScrollDownButton-Up"
local TABLE_SORT_ARROW_SIZE = 12
local TABLE_SORT_ARROW_GAP = 3

local function PlaceRewardColumns(owner)
    local right = 10
    for _, column in ipairs(REWARD_COLUMNS) do
        if column.key ~= "Faction" then
            local cell = CreateText(owner, "", 13)
            cell:SetPoint("RIGHT", owner, "RIGHT", -right, 0)
            cell:SetWidth(column.width)
            cell:SetJustifyH(column.justify or "CENTER")
            owner[column.key] = cell
        else
            owner.Faction = CreateFrame("Frame", nil, owner)
            owner.Faction:SetSize(column.width, 26)
            owner.Faction:SetPoint("RIGHT", owner, "RIGHT", -right, 0)
            for _, side in ipairs({ "Alliance", "Horde" }) do
                local badge = CreateIconButton(owner.Faction, 22, "faction", nil, side)
                badge.IconTexture:SetTexture("Interface/TargetingFrame/UI-PVP-" .. side)
                owner.Faction[side] = badge
            end
        end
        right = right + column.width
    end
    owner.ItemName = CreateText(owner, "", 14)
    owner.ItemName:SetPoint("RIGHT", owner, "RIGHT", -right - 8, 0)
    owner.ItemName:SetJustifyH("LEFT")
    owner.ItemName:SetPoint("LEFT", owner.Icon, "RIGHT", 8, 0)
    owner.ItemName:SetWordWrap(true)
    owner.ItemName:SetHeight(38)
end

local function CreateTableSortButton(header, key, label, justify, sort, refresh, fontSize)
    local button = CreateFrame("Button", nil, header)
    button:SetHeight(header:GetHeight())
    if key == "Completed" then
        button.Label = CreateText(button, "|TInterface/RaidFrame/ReadyCheck-Ready:16:16|t", fontSize)
        button:HookScript("OnEnter", function(owner)
            GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
            GameTooltip:SetText(WCH:L(label))
            GameTooltip:Show()
        end)
        button:HookScript("OnLeave", function(owner)
            if GameTooltip:IsOwned(owner) then GameTooltip:Hide() end
        end)
    else
        button.Label = CreateLocalizedText(button, label, fontSize)
    end
    button.Label:SetTextColor(unpack(THEME.muted))
    button.Arrow = button:CreateTexture(nil, "ARTWORK")
    button.Arrow:SetSize(TABLE_SORT_ARROW_SIZE, TABLE_SORT_ARROW_SIZE)
    button.Arrow:SetTexCoord(0.20, 0.80, 0.25, 0.75)
    button.Arrow:Hide()
    if justify == "RIGHT" then
        button.Arrow:SetPoint("RIGHT", button, "RIGHT")
        button.Label:SetPoint("RIGHT", button.Arrow, "LEFT", -TABLE_SORT_ARROW_GAP, 0)
    else
        local offset = (justify == "LEFT" or key == "Completed") and 0 or -5
        button.Label:SetPoint(justify, button, justify, offset, 0)
        button.Arrow:SetPoint("LEFT", button.Label, "RIGHT", TABLE_SORT_ARROW_GAP, 0)
    end
    button:SetScript("OnEnter", function()
        button.Label:SetTextColor(unpack(THEME.text))
    end)
    button:SetScript("OnLeave", function()
        local color = sort.key == key and THEME.text or THEME.muted
        button.Label:SetTextColor(unpack(color))
    end)
    button:SetScript("OnClick", function()
        sort.descending = sort.key == key and not sort.descending
        sort.key = key
        refresh()
    end)
    return button
end

local function RefreshTableSortButtons(buttons, sort)
    for key, button in pairs(buttons) do
        local selected = sort.key == key
        local color = selected and THEME.text or THEME.muted
        button.Label:SetTextColor(unpack(color))
        if key == "Completed" then
            button.Label:SetShown(not selected)
            button.Arrow:ClearAllPoints()
            button.Arrow:SetPoint("CENTER")
        end
        button.Arrow:SetShown(selected)
        if selected then
            button.Arrow:SetTexture(sort.descending and TABLE_SORT_ARROW_DOWN or TABLE_SORT_ARROW_UP)
        end
    end
end

function UI:CreateRewardsPanel(frame, sections, addNavigationIcon)
    local panel = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    panel:SetPoint("TOPLEFT", sections, "TOPRIGHT", 10, 0)
    StylePanel(panel, THEME.surface[1], THEME.surface[2], THEME.surface[3], 1)
    self.RewardsPanel = panel

    local title = CreateLocalizedText(panel, "Rewards for Merchant's Favor", 20)
    title:SetPoint("TOPLEFT", panel, "TOPLEFT", 12, -10)

    local balance = CreateText(panel, "", 14)
    balance:SetPoint("RIGHT", panel, "TOPRIGHT", -12, -22)
    local function UpdateBalance()
        local icon, quantity = GetFavorInfo()
        balance:SetText(WCH:L("Available: %s", tostring(quantity or "—")) ..
            " |T" .. (icon or "Interface/Icons/INV_Misc_Coin_01") .. ":16:16|t")
    end
    panel:HookScript("OnShow", UpdateBalance)
    panel:RegisterEvent("CURRENCY_DISPLAY_UPDATE")
    panel:SetScript("OnEvent", function(owner)
        if owner:IsVisible() then UpdateBalance() end
    end)
    UpdateBalance()

    local categories = CreateFrame("Frame", nil, sections)
    categories:SetPoint("TOPLEFT", self.RewardsSectionButton, "BOTTOMLEFT", 10, -2)
    self.RewardCategoriesPanel = categories
    local categoryScroll = CreateFrame("ScrollFrame", nil, categories)
    categoryScroll:SetAllPoints()
    local categoryList = CreateFrame("Frame", nil, categoryScroll)
    categoryList:SetSize(SIDEBAR_WIDTH - 22, #WCH.FavorRewardGroups * 24 - 2)
    categoryScroll:SetScrollChild(categoryList)
    categoryScroll:EnableMouseWheel(true)
    categoryScroll:SetScript("OnMouseWheel", function(scroll, delta)
        scroll:SetVerticalScroll(math.max(0, math.min(scroll:GetVerticalScrollRange(), scroll:GetVerticalScroll() - delta * 24)))
    end)
    self.RewardCategoryButtons = {}
    self.SelectedRewardGroup = 1

    for index, group in ipairs(WCH.FavorRewardGroups) do
        local groupIndex = index
        local button = CreateLocalizedButton(categoryList, SIDEBAR_WIDTH - 22, 22, group.name)
        button:SetPoint("TOPLEFT", categoryList, "TOPLEFT", 0, -(index - 1) * 24)
        addNavigationIcon(button, "Interface/Icons/" .. group.icon)
        button:SetScript("OnClick", function()
            if self.SelectedRewardGroup == groupIndex then return end
            self.SelectedRewardGroup = groupIndex
            self.RewardScroll:SetVerticalScroll(0)
            self:RefreshRewards()
        end)
        self.RewardCategoryButtons[index] = button
    end

    local header = CreateFrame("Frame", nil, panel, "BackdropTemplate")
    header:SetPoint("TOPLEFT", panel, "TOPLEFT", REWARD_TABLE_LEFT_INSET, -42)
    header:SetHeight(28)
    StylePanel(header, THEME.sidebar[1], THEME.sidebar[2], THEME.sidebar[3], 1)
    self.RewardHeader = header
    self.RewardSortButtons = {}
    self.RewardSort = { key = DEFAULT_REWARD_SORT_COLUMN, descending = false }
    local function RefreshSortedRewards()
        self.RewardScroll:SetVerticalScroll(0)
        self:RefreshRewards()
    end
    local right = 10
    for _, column in ipairs(REWARD_COLUMNS) do
        local button = CreateTableSortButton(header, column.key, column.label, column.justify or "CENTER",
            self.RewardSort, RefreshSortedRewards, 13)
        button:SetPoint("RIGHT", header, "RIGHT", -right, 0)
        button:SetWidth(column.width)
        self.RewardSortButtons[column.key] = button
        right = right + column.width
    end
    local itemButton = CreateTableSortButton(header, "Item", "Item", "LEFT", self.RewardSort, RefreshSortedRewards, 13)
    itemButton:SetPoint("LEFT", header, "LEFT", 10, 0)
    itemButton:SetPoint("RIGHT", header, "RIGHT", -right - 8, 0)
    self.RewardSortButtons.Item = itemButton

    local scroll = CreateFrame("ScrollFrame", "WCH_RewardScroll", panel, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, -4)
    scroll:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -REWARD_TABLE_RIGHT_INSET, 8)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(1, 1)
    scroll:SetScrollChild(content)
    self.RewardScroll = scroll
    self.RewardContent = content
    self.RewardRows = {}
    self.RewardRowsByItem = {}
end

function UI:LayoutRewards(panelWidth)
    local tableWidth = panelWidth - REWARD_TABLE_LEFT_INSET - REWARD_TABLE_RIGHT_INSET
    self.RewardHeader:SetWidth(tableWidth)
    self.RewardContent:SetWidth(tableWidth)
    UpdateScrollBarVisibility(self.RewardScroll, self.RewardContent)
end

local function CreateRewardRow(content, index)
    local row = CreateFrame("Frame", nil, content, "BackdropTemplate")
    local color = index % 2 == 1 and THEME.raised or THEME.surface
    StylePanel(row, color[1], color[2], color[3], 1)
    row.Icon = CreateIconButton(row, 26, "item")
    row.Icon:SetPoint("LEFT", row, "LEFT", 10, 0)
    PlaceRewardColumns(row)
    return row
end

local function UpdateRewardItem(row, itemID)
    row.ItemName:SetText(WCH:ColorItemName(itemID, WCH:GetLocalizedItemName(itemID)))
    row.Icon.IconTexture:SetTexture(GetItemIcon(itemID) or "Interface/Icons/INV_Misc_QuestionMark")
end

function UI:RefreshRewardItem(itemID)
    local row = self.RewardRowsByItem and self.RewardRowsByItem[itemID]
    if not row then return end
    UpdateRewardItem(row, itemID)
    if self.RewardSort.key == "Item" and not self.RewardNameSortQueued then
        self.RewardNameSortQueued = true
        C_Timer.After(0, function()
            self.RewardNameSortQueued = nil
            if self.Page == "Rewards" and self.RewardSort.key == "Item" then
                self:RefreshRewards()
            end
        end)
    end
end

local function SortTableRows(items, sortValue, descending)
    if not sortValue then return items end
    local ordered = {}
    local values = {}
    local catalogOrder = {}
    for index, item in ipairs(items) do
        ordered[index] = item
        values[item] = sortValue(item)
        catalogOrder[item] = index
    end
    table.sort(ordered, function(a, b)
        local left, right = values[a], values[b]
        local leftMissing = left == nil or left == 0 or left == ""
        local rightMissing = right == nil or right == 0 or right == ""
        if leftMissing ~= rightMissing then return not leftMissing end
        if leftMissing then return catalogOrder[a] < catalogOrder[b] end
        if type(left) == "string" and strcmputf8i then
            local comparison = strcmputf8i(left, right)
            if comparison ~= 0 then
                if descending then return comparison > 0 end
                return comparison < 0
            end
        elseif left ~= right then
            if descending then return left > right end
            return left < right
        end
        return catalogOrder[a] < catalogOrder[b]
    end)
    return ordered
end

function UI:RefreshRewards()
    local group = WCH.FavorRewardGroups[self.SelectedRewardGroup]
    local rowHeight = WCH:GetUISettings().compactTables and 33 or REWARD_ROW_HEIGHT
    local rowStep = rowHeight + 3
    local sort = self.RewardSort
    local items = SortTableRows(group.items, REWARD_SORT_VALUES[sort.key], sort.descending)
    for index, button in ipairs(self.RewardCategoryButtons) do
        button:SetWCHSelected(index == self.SelectedRewardGroup)
    end
    RefreshTableSortButtons(self.RewardSortButtons, sort)
    wipe(self.RewardRowsByItem)
    local currencyIcon = GetFavorInfo() or "Interface/Icons/INV_Misc_Coin_01"
    for index, reward in ipairs(items) do
        local row = self.RewardRows[index]
        if not row then
            row = CreateRewardRow(self.RewardContent, index)
            self.RewardRows[index] = row
        end
        local offset = -(index - 1) * rowStep
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", self.RewardContent, "TOPLEFT", 0, offset)
        row:SetPoint("TOPRIGHT", self.RewardContent, "TOPRIGHT", 0, offset)
        row:SetHeight(rowHeight)
        row.ItemName:SetHeight(rowHeight - 2)
        local itemID, price, skill, standing, side = unpack(reward)
        self.RewardRowsByItem[itemID] = row
        row.Icon.itemID = itemID
        UpdateRewardItem(row, itemID)
        row.Price:SetText(string.format("%d |T%s:14:14|t", price, tostring(currencyIcon)))
        row.Skill:SetText(skill > 0 and tostring(skill) or "—")
        row.Reputation:SetText(WCH:L(REWARD_STANDINGS[standing] or "Unconfirmed"))
        local alliance, horde = row.Faction.Alliance, row.Faction.Horde
        alliance:ClearAllPoints()
        horde:ClearAllPoints()
        alliance:SetPoint("CENTER", row.Faction, "CENTER", side and 0 or -12, 0)
        horde:SetPoint("CENTER", row.Faction, "CENTER", side and 0 or 12, 0)
        alliance:SetShown(not side or side == "Alliance")
        horde:SetShown(not side or side == "Horde")
        row:Show()
    end
    for index = #items + 1, #self.RewardRows do
        self.RewardRows[index]:Hide()
    end
    self.RewardContent:SetHeight(math.max(1, #items * rowStep - 3))
    UpdateScrollBarVisibility(self.RewardScroll, self.RewardContent)
end

local orderMenuIcons = {
    Journeyman = "Interface/Icons/INV_Misc_Note_01",
    Expert = "Interface/Icons/INV_Letter_15",
    Artisan = "Interface/Icons/INV_Scroll_03",
    ["My writs"] = "Interface/Icons/INV_Misc_Book_09",
}
local orderTiers = {"Journeyman", "Expert", "Artisan", "My writs"}
local orderColumns = {
    {key = "Completed", label = "Completion", width = 28},
    {key = "Writ", label = "Quest item", share = 0.32}, {key = "Item", label = "Deliver", share = 0.19},
    {key = "Profession", label = "Profession", share = 0.12}, {key = "Destination", label = "Turn in at", share = 0.15},
    {key = "Rep", label = "Reputation", share = 0.09},
    {key = "Pouch", label = "Reward", share = 0.13},
}

local function SetOrderWaypoint(button)
    local p = button.location
    if not p then return end
    if C_Map.CanSetUserWaypointOnMap(p.map) then
        local point = UiMapPoint.CreateFromCoordinates(p.map, p.x, p.y)
        if C_Map.SetUserWaypoint(point) ~= false then
            if C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then
                C_SuperTrack.SetSuperTrackedUserWaypoint(true)
            end
            OpenWaypointMap(UI.Frame, p.map)
            return
        end
    end
    WCH:Print(WCH:L("Waypoint unavailable (%s, %.1f, %.1f).", button.name, p.x * 100, p.y * 100))
end

function UI:CreateOrdersPanel(frame, sections, AddNavigationIcon)
    local p = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    self.OrdersPanel = p
    StylePanel(p, unpack(THEME.surface))
    p:SetPoint("TOPLEFT", sections, "TOPRIGHT", 10, 0)
    CreateLocalizedText(p, "Craftsman's writs", 21):SetPoint("TOPLEFT", 12, -10)
    p.tabs, p.rows, p.buttons = {}, {}, {}
    self.OrderSort = {key = "Writ", descending = false}
    p.tier = orderTiers[1]
    for i, tier in ipairs(orderTiers) do
        local tab = CreateLocalizedButton(sections, SIDEBAR_WIDTH-24, 23, tier, "normal", "LEFT")
        tab:SetPoint("TOPLEFT", self.OrdersSectionButton, "BOTTOMLEFT", 10, -2-(i-1)*25)
        AddNavigationIcon(tab, orderMenuIcons[tier])
        p.tabs[i] = tab
        tab:SetScript("OnClick", function()
            p.focusedWrit = nil
            p.tier = tier
            p.scroll:SetVerticalScroll(0)
            self:RefreshOrders()
        end)
    end
    local subtitle = CreateFrame("Frame", nil, p)
    subtitle:SetPoint("TOPLEFT", 12, -38)
    subtitle:SetPoint("TOPRIGHT", -12, -38)
    subtitle:SetHeight(22)
    subtitle:SetHyperlinksEnabled(true)
    p.source = CreateText(subtitle, "", 12)
    p.source:SetPoint("LEFT")
    p.source:SetTextColor(unpack(THEME.muted))
    subtitle:SetScript("OnHyperlinkClick", function(_, link, text, button)
        SetItemRef(link, text, button)
    end)
    subtitle:SetScript("OnHyperlinkEnter", function(owner, link)
        GameTooltip:SetOwner(owner, "ANCHOR_CURSOR")
        GameTooltip:SetHyperlink(link)
        GameTooltip:Show()
    end)
    subtitle:SetScript("OnHyperlinkLeave", function(owner)
        if GameTooltip:IsOwned(owner) then GameTooltip:Hide() end
    end)
    p.header = CreateFrame("Frame", nil, p, "BackdropTemplate")
    p.header:SetPoint("TOPLEFT", 8, -64)
    p.header:SetHeight(26)
    StylePanel(p.header, unpack(THEME.sidebar))
    for _, col in ipairs(orderColumns) do
        p.buttons[col.key] = CreateTableSortButton(p.header, col.key, col.label, col.key == "Completed" and "CENTER" or "LEFT", self.OrderSort, function()
            p.scroll:SetVerticalScroll(0)
            self:RefreshOrders()
        end, 12)
    end
    p.scroll = CreateFrame("ScrollFrame", "CrateScoutOrdersScroll", p, "UIPanelScrollFrameTemplate")
    p.scroll:SetPoint("TOPLEFT", 8, -93)
    p.scroll:SetPoint("BOTTOMRIGHT", -26, 8)
    p.content = CreateFrame("Frame", nil, p.scroll)
    p.content:SetSize(1, 1)
    p.scroll:SetScrollChild(p.content)
    p:SetScript("OnSizeChanged", function(_, width)
        local w = math.max(1, width - 34)
        p.header:SetWidth(w)
        p.content:SetWidth(w)
        local x = 0
        for _, col in ipairs(orderColumns) do
            local columnWidth = col.width or (w - orderColumns[1].width) * col.share
            local b = p.buttons[col.key]
            b:SetPoint("LEFT", p.header, "LEFT", x+7, 0)
            b:SetWidth(math.max(1, columnWidth-8))
            x = x+columnWidth
        end
    end)
end

local function InventoryMark(owned)
    return owned and " |TInterface/RaidFrame/ReadyCheck-Ready:13:13|t" or " |TInterface/RaidFrame/ReadyCheck-NotReady:13:13|t"
end

local function GetInventoryMarkers(row, index, recipe, owned)
    local count = C_Item and C_Item.GetItemCount or GetItemCount
    local hasGoods = recipe and recipe.itemID and count and (count(recipe.itemID, false) or 0) >= (recipe.quantity or 1)
    if owned and hasGoods then
        row:SetBackdropColor(0.15, 0.23, 0.12, 1)
    elseif owned or hasGoods then
        row:SetBackdropColor(0.23, 0.12, 0.27, 1)
    else
        row:SetBackdropColor(unpack(index % 2 == 1 and THEME.raised or THEME.surface))
    end
    return InventoryMark(owned), recipe and InventoryMark(hasGoods) or ""
end

local function CreateGoodsIcon(row)
    local icon = CreateIconButton(row, 23, "item")
    icon:HookScript("OnClick", function(button, mouseButton)
        if mouseButton == "LeftButton" and not IsModifiedClick() and button.itemID then
            SetItemRef("item:" .. button.itemID, GetItemLink(button.itemID, button.fallbackName), mouseButton)
        end
    end)
    return icon
end

local function CreateOrderRow(p, index)
    local row = CreateFrame("Frame", nil, p.content, "BackdropTemplate")
    StylePanel(row, unpack(index % 2 == 1 and THEME.raised or THEME.surface))
    row.focusBar = row:CreateTexture(nil, "OVERLAY")
    row.focusBar:SetPoint("TOPLEFT", 1, -1)
    row.focusBar:SetPoint("BOTTOMLEFT", 1, 1)
    row.focusBar:SetWidth(4)
    row.focusBar:SetColorTexture(unpack(THEME.orange))
    for _, col in ipairs(orderColumns) do
        local cell = CreateFrame("Frame", nil, row)
        cell:SetHeight(32)
        if col.key == "Completed" then cell.icon = CreateCompletionIcon(cell) end
        cell.text = CreateText(cell, "", 12)
        if col.key == "Item" or col.key == "Writ" then
            cell.icon = CreateIconButton(cell, 23, "item")
            cell.icon:SetPoint("LEFT")
            cell.text:SetPoint("LEFT", cell.icon, "RIGHT", 5, 0)
        else
            cell.text:SetPoint("LEFT")
        end
        if col.key == "Pouch" then
            cell.icon = CreateIconButton(cell, 23, "item")
            cell.icon:SetSize(16, 16)
            cell.icon:SetPoint("LEFT", cell.text, "RIGHT", 3, 0)
        else
            cell.text:SetPoint("RIGHT", -3, 0)
        end
        cell.text:SetJustifyH("LEFT")
        cell.text:SetWordWrap(true)
        row[col.key] = cell
    end
    row:SetScript("OnSizeChanged", function(_, w, h)
        local x = 0
        for _, col in ipairs(orderColumns) do
            local cell = row[col.key]
            local columnWidth = col.width or (w - orderColumns[1].width) * col.share
            cell:SetPoint("LEFT", row, "LEFT", x+7, 0)
            cell:SetWidth(math.max(1, columnWidth-8))
            cell:SetHeight(h)
            x = x+columnWidth
        end
    end)
    row.Destination:SetHyperlinksEnabled(true)
    row.Destination:SetScript("OnHyperlinkClick", function(cell, link, _, mouseButton)
        if link == "cratescout:turnin" and mouseButton == "LeftButton" then SetOrderWaypoint(cell) end
    end)
    row.Destination:SetScript("OnHyperlinkEnter", function(button, link)
        if link ~= "cratescout:turnin" or not button.location then return end
        GameTooltip:SetOwner(button, "ANCHOR_CURSOR")
        GameTooltip:SetText(WCH:L("Click to open the map at the turn-in location."))
        GameTooltip:Show()
    end)
    row.Destination:SetScript("OnHyperlinkLeave", function(button)
        if GameTooltip:IsOwned(button) then GameTooltip:Hide() end
    end)
    return row
end

-- Use a single naming source while the client fills its item cache.
local function GetWritSortKey(entries, key)
    local byWrit = key == "Writ" or key == "name"
    if byWrit or key == "Item" or key == "goodsName" then
        for _, entry in ipairs(entries) do
            local id = byWrit and entry.id or WCH.Writs[entry.id].itemID
            if (WCH.PendingItemInfo and WCH.PendingItemInfo[id])
                or (WCH.FailedItemInfo and WCH.FailedItemInfo[id]) then
                return "catalogName"
            end
        end
    end
    return key
end

local function GetTurnInLocation(target)
    return target and WCH.WritLocations[target.type .. "/" .. target.id]
end

function UI:RefreshOrders()
    local p, sort = self.OrdersPanel, self.OrderSort
    local side = UnitFactionGroup("player")
    local entries = {}
    for id, writ in pairs(WCH.Writs) do
        local owned = WCH:HasWrit(id)
        if (owned or not side or not writ.faction or writ.faction == side) and (p.tier == writ.tier or (p.tier == "My writs" and owned)) then
            local target = writ.turnIn
            local loc = GetTurnInLocation(target)
            local zone = loc and C_Map.GetMapInfo(loc.map)
            local name = target and target.name or WCH:L("Unconfirmed")
            if loc and WCH.Locale == "ruRU" and loc.ru ~= "" then name = loc.ru end
            local rep = WCH.WritTiers[writ.tier].reputation
            entries[#entries+1] = {id=id, catalogName=writ.name, owned=owned, Completed=WCH:IsWritCompleted(writ.questID) and 1 or 0, writ=writ, location=loc, turnInName=name, Destination=zone and zone.name, Rep=rep, Pouch=WCH.WritTiers[writ.tier].estimatedPouchCopper,
                Writ=WCH:GetLocalizedItemName(id),
                Item=WCH:GetLocalizedItemName(writ.itemID, writ.name), Profession=WCH:L(writ.profession)}
        end
    end
    local key = GetWritSortKey(entries, sort.key)
    table.sort(entries, function(a,b)
        local x,y = a[key],b[key]
        if x == y then return a.id < b.id end
        if x == nil then return false end
        if y == nil then return true end
        if sort.descending then return x > y end
        return x < y
    end)
    for i,tier in ipairs(orderTiers) do p.tabs[i]:SetWCHSelected(p.tier == tier) end
    local labels = {Journeyman="Sealed Journeyman's Writ", Expert="Sealed Expert's Writ", Artisan="Sealed Artisan's Writ"}
    if p.tier == "My writs" then
        local reputation = 0
        for _, entry in ipairs(entries) do
            if entry.Completed == 0 then
                reputation = reputation + entry.Rep
            end
        end
        p.source:SetText(WCH:L("My orders: %d. Reputation for all turn-ins: %d", #entries, reputation))
    else
        local envelopeID = WCH.WritTiers[p.tier].envelopeID
        local icon = GetItemIcon(envelopeID) or "Interface/Icons/INV_Misc_QuestionMark"
        local link = GetReputationItemLink(envelopeID, labels[p.tier])
        link = link:gsub("|h%[(.-)%]|h", function(name)
            return string.format("|h|T%s:18:18|t %s|h", icon, name)
        end, 1)
        p.source:SetText(WCH:L("Orders from %s: %d", link, #entries))
    end
    RefreshTableSortButtons(p.buttons, sort)
    local height = WCH:GetUISettings().compactTables and 33 or 40
    for i,e in ipairs(entries) do
        local row = p.rows[i] or CreateOrderRow(p, i)
        p.rows[i] = row
        row:SetPoint("TOPLEFT", 0, -(i-1)*(height+3))
        row:SetPoint("TOPRIGHT", p.content, "TOPRIGHT", 0, -(i-1)*(height+3))
        row:SetHeight(height)
        local writMark, goodsMark = GetInventoryMarkers(row, i, WCH.Writs[e.id], e.owned)
        local focused = e.id == p.focusedWrit
        row.focusBar:SetShown(focused)
        row:SetBackdropBorderColor(unpack(focused and THEME.orange or THEME.border))
        row.Writ.icon.itemID = e.id
        row.Writ.icon.IconTexture:SetTexture(GetItemIcon(e.id) or "Interface/Icons/INV_Misc_QuestionMark")
        SetCompletionIcon(row.Completed.icon, e.Completed == 1)
        row.Writ.text:SetText(WCH:ColorItemName(e.id, e.Writ) .. writMark)
        row.Item.icon.itemID = e.writ.itemID
        row.Item.icon.IconTexture:SetTexture(GetItemIcon(e.writ.itemID) or "Interface/Icons/INV_Misc_QuestionMark")
        row.Item.text:SetText(WCH:ColorItemName(e.writ.itemID, e.Item) .. (e.writ.quantity > 1 and " ×" .. e.writ.quantity or "") .. goodsMark)
        row.Profession.text:SetText(e.Profession)
        local zone = e.Destination
        local destination = e.turnInName
        if e.location then
            destination = "|cffffb347|Hcratescout:turnin|h" .. destination .. "|h|r"
        end
        row.Destination.location = e.location
        row.Destination.name = e.turnInName
        row.Destination.text:SetTextColor(unpack(THEME.muted))
        row.Destination.text:SetText(zone and (destination .. "\n" .. zone) or destination)
        row.Rep.text:SetText("+" .. e.Rep)
        local pouchID = WCH.WritTiers[e.writ.tier].pouchID
        row.Pouch.text:SetText(WCH:L("~%s from", FormatCopper(e.Pouch, true)))
        row.Pouch.icon.itemID = pouchID
        row.Pouch.icon.IconTexture:SetTexture(GetItemIcon(pouchID) or "Interface/Icons/INV_Misc_Bag_10_Black")
        row:Show()
    end
    for i=#entries+1,#p.rows do p.rows[i]:Hide() end
    p.content:SetHeight(math.max(1,#entries*(height+3)-3))
    UpdateScrollBarVisibility(p.scroll,p.content)
end

local SUMMARY_ROW_HEIGHT = 39
local SUMMARY_COLUMNS = {
    { key = "Actions", label = "Actions", width = 158, justify = "CENTER" },
    { key = "PriceSource", label = "Prices", width = 76, justify = "CENTER" },
    { key = "Total", label = "Total cost", width = 103, justify = "RIGHT" },
    { key = "Reward", label = "Reward", width = 77, justify = "RIGHT" },
    { key = "UnitReward", label = "Per 1 %s", width = 104, justify = "RIGHT" },
}
local writColumns = {
    {key="Completed", label="Completion", sort="Completed", justify="CENTER", width=20},
    {key="Name", label="Writ", sort="name", justify="LEFT"},
    {key="GoodsName", label="Delivery item", sort="goodsName", justify="LEFT", optional=true},
    {key="Scroll", label="Scroll price", sort="scroll", justify="RIGHT", width=93, optional=true},
    {key="GoodsPrice", label="Goods price", sort="goods", justify="RIGHT", width=93, optional=true},
}
local writSortKeys = {UnitReward="rate", Reward="rep", Total="total", PriceSource="source"}
for i = #SUMMARY_COLUMNS, 1, -1 do
    local col = SUMMARY_COLUMNS[i]
    if col.key == "PriceSource" then
        writColumns[#writColumns+1] = {key="Zone", label="Location", sort="zone", justify="CENTER", width=108, optional=true}
    end
    writColumns[#writColumns+1] = {key=col.key, label=col.key=="UnitReward" and "Per 100 rep" or col.label,
        sort=writSortKeys[col.key], justify=col.justify, width=col.width}
end

local crateColumns = {
    {key="Name", label="Crate", justify="LEFT"},
    {key="GoodsName", label="Reagent", justify="LEFT", optional=true},
    {key="CratePrice", label="Crate price", justify="RIGHT", width=93, optional=true},
    {key="GoodsPrice", label="Reagent cost", justify="RIGHT", width=93, optional=true},
}
for i = #SUMMARY_COLUMNS, 1, -1 do
    crateColumns[#crateColumns+1] = SUMMARY_COLUMNS[i]
end
crateColumns.preference = "crateColumns"
writColumns.preference = "writColumns"

local function ColumnVisible(col, columns)
    local prefs = WCH:GetUISettings()[(columns or writColumns).preference]
    if prefs and prefs[col.key] ~= nil then return prefs[col.key] end
    return not col.optional
end

local function LayoutStatColumns(panel, parent, cells, isRow, columns)
    columns = columns or writColumns
    local fixed, flexible, count = 0, 0, 0
    for _, col in ipairs(columns) do
        if ColumnVisible(col, columns) then
            count = count + 1
            if col.width then fixed = fixed + col.width else flexible = flexible + 1 end
        end
    end
    local available = math.max(1, panel:GetWidth()-2*SUMMARY_SIDE_INSET-4*(count-1))
    local scale = math.min(1, available/math.max(1, fixed+flexible*105))
    local free = (available-fixed*scale)/math.max(1,flexible)
    local x = SUMMARY_SIDE_INSET
    for _, col in ipairs(columns) do
        local cell = cells[col.key]
        local visible = ColumnVisible(col, columns)
        cell:SetShown(visible)
        local icon
        if isRow then
            if col.key == "Name" then icon = cells.icon or cells.Icon end
            if col.key == "GoodsName" then icon = cells.goodsIcon end
        end
        if icon then
            icon:SetShown(visible)
            if visible then icon:SetPoint("LEFT", parent, "LEFT", x, 0) end
        end
        if visible then
            local width = col.width and col.width*scale or free
            local reserveIconSpace = isRow and (col.key == "Name" or col.key == "GoodsName")
            local inset = reserveIconSpace and 31 or 0
            if not isRow and cell.Label then
                cell.Label:ClearAllPoints()
                cell.Arrow:ClearAllPoints()
                local align = col.key == "Total" and "CENTER" or col.justify
                cell.Label:SetPoint(align, cell, align, 0, 0)
                cell.Label:SetJustifyH(align)
                if col.justify == "RIGHT" then
                    cell.Arrow:SetPoint("RIGHT", cell.Label, "LEFT", -TABLE_SORT_ARROW_GAP, 0)
                else
                    cell.Arrow:SetPoint("LEFT", cell.Label, "RIGHT", TABLE_SORT_ARROW_GAP, 0)
                end
            end
            cell:ClearAllPoints()
            cell:SetPoint("LEFT",parent,"LEFT",x+inset,0)
            cell:SetWidth(math.max(1,width-inset))
            if isRow and col.key=="Actions" then
                (cells.buy or cells.PurchaseButton):SetWidth(width*0.36)
                cells.ScanButton:SetWidth(width*0.64-5)
            end
            x = x+width+4
        end
    end
end

local function AddWritZoneOptions(group, col, refresh)
    local names, ids = {}, {}
    local side = UnitFactionGroup("player")
    for id, writ in pairs(WCH.Writs) do
        if not writ.faction or writ.faction == side or WCH:HasWrit(id) then
            local location = GetTurnInLocation(writ.turnIn)
            local mapID = location and location.map or 0
            if not names[mapID] then
                local info = location and C_Map.GetMapInfo(mapID)
                names[mapID] = info and info.name or WCH:L("Unconfirmed")
                ids[#ids+1] = mapID
            end
        end
    end
    table.sort(ids, function(a,b)
        if names[a] == names[b] then return a < b end
        return names[a] < names[b]
    end)
    local settings = WCH:GetUISettings()
    local function selected(id)
        if settings.writZoneSelection then return settings.writZoneSelection[id] == true end
        return ColumnVisible(col, writColumns)
    end
    for _, mapID in ipairs(ids) do
        group:CreateCheckbox(names[mapID], selected, function(id)
            local selection = {}
            for _, zone in ipairs(ids) do selection[zone] = selected(zone) end
            selection[id] = not selection[id]
            settings.writZoneSelection = selection
            settings.writColumns = settings.writColumns or {}
            settings.writColumns.Zone = true
            refresh()
        end, mapID)
    end
end

local function CreateColumnsButton(parent, anchor, columns, refresh)
    local columnsButton = CreateLocalizedButton(parent, 94, 24, "Columns")
    columnsButton:SetPoint("RIGHT", anchor, "LEFT", -6, 0)
    columnsButton:SetScript("OnClick", function(button)
        MenuUtil.CreateContextMenu(button, function(_, root)
            local visibleCount = 0
            for _, col in ipairs(columns) do
                if ColumnVisible(col, columns) then visibleCount = visibleCount + 1 end
            end
            for _, col in ipairs(columns) do
                local check = root:CreateCheckbox(WCH:L(col.label, WCH:L("reward")), function(choice) return ColumnVisible(choice, columns) end, function(choice)
                    local settings = WCH:GetUISettings()
                    settings[columns.preference] = settings[columns.preference] or {}
                    settings[columns.preference][choice.key] = not ColumnVisible(choice, columns)
                    if columns == writColumns and choice.key == "Zone" then
                        if settings.writColumns.Zone then
                            settings.writZoneSelection = nil
                        else
                            settings.writZoneSelection = {}
                        end
                    end
                    refresh()
                end, col)
                if columns == writColumns and col.key == "Zone" then
                    AddWritZoneOptions(check, col, refresh)
                end
                check:SetEnabled(visibleCount > 1 or not ColumnVisible(col, columns))
            end
        end)
    end)
    return columnsButton
end

function UI:CreateWritPrices(parent)
    local p = CreateFrame("Frame", nil, parent)
    self.WritPrices = p
    p:SetPoint("TOPLEFT", 8, -65)
    p:SetPoint("BOTTOMRIGHT", -26, 8)
    p.rows, p.headers = {}, {}
    local prefs = WCH:GetUISettings().writColumns
    if prefs and prefs.Pouch ~= nil then
        prefs.Pouch = nil
        local anyVisible = false
        for _, col in ipairs(writColumns) do
            if ColumnVisible(col) then anyVisible = true; break end
        end
        if not anyVisible then prefs.Name = true end
    end
    p.sort = {key = "rate", descending = false}
    p.sortButtons = {}
    local head = CreateFrame("Frame", nil, p, "BackdropTemplate")
    head:SetPoint("TOPLEFT")
    head:SetPoint("TOPRIGHT")
    head:SetHeight(26)
    StylePanel(head, unpack(THEME.sidebar))
    local function addSort(key, label, justify)
        local button = CreateTableSortButton(head, key, label, justify, p.sort, function()
            self:RefreshWritPrices(true)
        end, 12)
        p.sortButtons[key] = button
        return button
    end
    local headers = p.headers
    for _, col in ipairs(writColumns) do
        if col.sort then
            headers[col.key] = addSort(col.sort, col.label, col.justify)
        else
            headers[col.key] = CreateLocalizedText(head, col.label, 12)
            headers[col.key]:SetTextColor(unpack(THEME.muted))
            headers[col.key]:SetJustifyH(col.justify)
        end
    end
    local columns = CreateColumnsButton(p, self.SummaryScanAllButton, writColumns, function() self:RefreshWritPrices() end)
    local check = CreateFrame("CheckButton", nil, p, "UICheckButtonTemplate")
    check:SetSize(21, 21)
    local pouch = CreateIconButton(p, 15, "item")
    pouch:SetPoint("RIGHT", columns, "LEFT", -8, 0)
    pouch.itemID = WCH.WritTiers.Journeyman.pouchID
    p.rewardIcon = pouch
    local label = CreateLocalizedText(p, "Include gold from", 12)
    label:SetPoint("RIGHT", pouch, "LEFT", -3, 0)
    check:SetPoint("RIGHT", label, "LEFT", -2, 0)
    p.rewardLabel = label
    check:SetScript("OnClick", function()
        WCH:GetUISettings().includeWritReward = check:GetChecked() == true
        self:RefreshWritPrices(true)
    end)
    p.includeReward = check
    p.note = CreateLocalizedText(p, "Bulk prices are estimates. Scan a row to check the required lots.", 12)
    p.note:SetPoint("BOTTOMLEFT")
    p.note:SetTextColor(unpack(THEME.muted))
    p.scroll = CreateFrame("ScrollFrame", "CrateScoutWritPriceScroll", p, "UIPanelScrollFrameTemplate")
    p.scroll:SetPoint("TOPLEFT", head, "BOTTOMLEFT", 0, -3)
    p.scroll:SetPoint("BOTTOMRIGHT", 0, 22)
    p.content = CreateFrame("Frame", nil, p.scroll)
    p.content:SetSize(1,1)
    p.scroll:SetScrollChild(p.content)
    p:SetScript("OnSizeChanged", function(_,w)
        p.content:SetWidth(math.max(1,w))
        LayoutStatColumns(p,head,headers,false)
        for _, row in ipairs(p.rows) do LayoutStatColumns(p,row,row,true) end
    end)
    p.header = head
end



local function CreateWritPriceRow(p,index)
    local row = CreateFrame("Button",nil,p.content,"BackdropTemplate")
    StylePanel(row, unpack(index%2==1 and THEME.raised or THEME.surface))
    row.goodsIcon = CreateGoodsIcon(row)
    row.icon = CreateIconButton(row, 23, "item")
    row.icon:SetPoint("LEFT", SUMMARY_SIDE_INSET, 0)
    row.Name = CreateText(row, "", 13)
    row.Name:SetJustifyH("LEFT")
    row.Name:SetPoint("LEFT", row.icon, "RIGHT", 8, 0)
    row.Actions = CreateFrame("Frame", nil, row)
    row.Actions:SetHeight(24)
    for _, column in ipairs(writColumns) do
        if column.key == "Completed" then
            row.Completed = CreateFrame("Frame", nil, row)
            row.Completed:SetHeight(24)
            row.Completed.icon = CreateCompletionIcon(row.Completed)
        elseif column.key ~= "Actions" and column.key ~= "Name" then
            local cell = CreateText(row, "", column.key == "UnitReward" and 15 or 13)
            cell:SetJustifyH(column.justify)
            row[column.key] = cell
        end
    end
    row.PriceSource:SetTextColor(unpack(THEME.muted))
    row.buy = CreateLocalizedButton(row.Actions, 57, 24, "Buy")
    row.buy:SetPoint("RIGHT")
    row.buy:SetScript("OnClick", function() WCH.Auction:BuyWrit(row.id) end)
    row.ScanButton = CreateFlatButton(row.Actions, 95, 24, "", "accent")
    row.ScanButton:SetPoint("LEFT")
    row.ScanButton:SetScript("OnClick",function()
        local auction = WCH.Auction
        if auction.purchaseFlow and auction.purchaseFlow.writID == row.id then
            auction:CancelPurchase()
        else
            auction:StartWritScan(row.id)
        end
    end)
    row:SetScript("OnClick",function()
        if WCH.Auction.isScanning or WCH.Auction.purchaseFlow then return end
        UI.OrdersPanel.focusedWrit = row.id
        UI.OrdersPanel.tier = WCH.Writs[row.id].tier
        UI:SetPage("Orders")
        for _,r in ipairs(UI.OrdersPanel.rows) do
            if r:IsShown() and r.Writ.icon.itemID == row.id then
                local _,_,_,_,y = r:GetPoint(1)
                local scroll = UI.OrdersPanel.scroll
                local offset = -y - (scroll:GetHeight() - r:GetHeight()) / 2
                local maximum = math.max(0, UI.OrdersPanel.content:GetHeight() - scroll:GetHeight())
                scroll:SetVerticalScroll(math.max(0, math.min(offset, maximum)))
                break
            end
        end
    end)
    return row
end

local function FormatSignedCopper(value)
    if not value then return "—" end
    local amount = FormatCopper(math.floor(math.abs(value) + 0.5))
    return value < 0 and "-" .. amount or amount
end

function UI:RefreshWritPrices(reset)
    local p = self.WritPrices
    local includeReward = WCH:GetUISettings().includeWritReward == true
    p.includeReward:SetChecked(includeReward)
    p.rewardIcon.IconTexture:SetTexture(GetItemIcon(p.rewardIcon.itemID) or "Interface/Icons/INV_Misc_Bag_10_Black")
    p.includeReward:SetHitRectInsets(0, -p.rewardLabel:GetStringWidth()-2, 0, 0)
    LayoutStatColumns(p,p.header,p.headers,false)
    local sortVisible, fallback
    for _, col in ipairs(writColumns) do
        if col.sort and ColumnVisible(col) then
            if col.sort == p.sort.key then sortVisible = true end
            if not fallback or col.sort == "rate" then fallback = col.sort end
        end
    end
    if not sortVisible then p.sort.key, p.sort.descending = fallback or "rate", false end
    local side = UnitFactionGroup("player")
    local entries = {}
    local zones = WCH:GetUISettings().writZoneSelection
    for id,w in pairs(WCH.Writs) do
        local owned = WCH:HasWrit(id)
        local location = GetTurnInLocation(w.turnIn)
        if (owned or not w.faction or w.faction==side) and (not zones or zones[location and location.map or 0]) then
            local saved = WCH.DB.writPrices and WCH.DB.writPrices[id]
            local scroll = saved and saved.scroll
            local goods = saved and saved.goods
            local zone = location and C_Map.GetMapInfo(location.map)
            local tier = WCH.WritTiers[w.tier]
            local rep = tier.reputation
            local total = goods and scroll and (goods + scroll)
            if total and includeReward then total = total - tier.estimatedPouchCopper end
            entries[#entries+1]={id=id,catalogName=w.name,name=WCH:GetLocalizedItemName(id),goodsName=WCH:GetLocalizedItemName(w.itemID,w.name),Completed=WCH:IsWritCompleted(w.questID) and 1 or 0,owned=owned,scroll=scroll,goods=goods,total=total,rep=rep,
                zone=zone and zone.name, rate=total and total*100/rep, source=saved and saved.unconfirmed and WCH:L("Unconfirmed") or saved and saved.missingLots and WCH:L("No exact lots") or total and WCH:L(saved.exact and "By lots" or "Estimate")}
        end
    end
    local key = GetWritSortKey(entries, p.sort.key)
    table.sort(entries,function(a,b)
        local x,y=a[key],b[key]
        if x==y then return a.id<b.id end
        if x==nil then return false end
        if y==nil then return true end
        if p.sort.descending then return x>y end
        return x<y
    end)
    RefreshTableSortButtons(p.sortButtons, p.sort)
    local height = WCH:GetUISettings().compactTables and 33 or SUMMARY_ROW_HEIGHT
    local auction = WCH.Auction
    local canScan = auction:IsAuctionHouseOpen() and not auction.isScanning and not auction.purchaseFlow
    for i,e in ipairs(entries) do
        local row=p.rows[i] or CreateWritPriceRow(p,i)
        p.rows[i]=row
        LayoutStatColumns(p,row,row,true)
        row.id=e.id
        row:SetPoint("TOPLEFT",0,-(i-1)*(height+2))
        row:SetPoint("TOPRIGHT",0,-(i-1)*(height+2))
        row:SetHeight(height)
        local writMark, goodsMark = GetInventoryMarkers(row, i, WCH.Writs[e.id], e.owned)
        row.icon.itemID = e.id
        row.icon.IconTexture:SetTexture(GetItemIcon(e.id) or "Interface/Icons/INV_Misc_QuestionMark")
        local writ = WCH.Writs[e.id]
        SetCompletionIcon(row.Completed.icon, e.Completed == 1)
        row.Name:SetText(WCH:ColorItemName(e.id,e.name) .. writMark .. (row.GoodsName:IsShown() and "" or goodsMark))
        local quantity = writ.quantity > 1 and (" ×"..writ.quantity) or ""
        row.goodsIcon.itemID = writ.itemID
        row.goodsIcon.fallbackName = e.goodsName
        row.goodsIcon.IconTexture:SetTexture(GetItemIcon(writ.itemID) or "Interface/Icons/INV_Misc_QuestionMark")
        row.GoodsName:SetText(WCH:ColorItemName(writ.itemID,e.goodsName)..quantity..goodsMark)
        row.Scroll:SetText(e.scroll and FormatCopper(e.scroll) or "—")
        row.GoodsPrice:SetText(e.goods and FormatCopper(e.goods) or "—")

        row.Reward:SetText("+"..e.rep)
        row.Total:SetText(FormatSignedCopper(e.total))
        row.UnitReward:SetText(FormatSignedCopper(e.rate))
        row.UnitReward:SetTextColor(unpack(e.rate and THEME.green or THEME.muted))
        row.Zone:SetText(e.zone or "—")
        row.PriceSource:SetText(e.source or WCH:L("No prices"))
        local flow = auction.purchaseFlow
        local buying = flow and flow.writID == e.id
        row.ScanButton:SetText(WCH:L(buying and "Cancel" or "Scan"))
        row.ScanButton:SetEnabled(canScan or buying)
        row.buy:SetEnabled((canScan and auction:CanBuyWrit(e.id)) or (buying and flow.phase == "offer"))
        row:Show()
    end
    for i=#entries+1,#p.rows do p.rows[i]:Hide() end
    p.content:SetHeight(math.max(1,#entries*(height+2)-2))
    UpdateScrollBarVisibility(p.scroll,p.content)
    if reset then p.scroll:SetVerticalScroll(0) end
end

local function GetReagentCostData(crate, recipe)
    local itemID = recipe.itemID
    if not itemID then return end

    local quantity = recipe.quantity or 1
    local unitPrice = WCH:GetSavedPrice(crate.name, itemID)
    if type(unitPrice) ~= "number" or unitPrice <= 0 then unitPrice = nil end

    local offer = WCH:GetSavedPurchaseOffer(crate.name, itemID, quantity)
    local lotCost = offer and tonumber(offer.totalPrice)
    if lotCost and lotCost > 0 then return unitPrice, lotCost, true end

    -- Saved unit prices can still provide an estimate after purchase lots are cleared.
    return unitPrice, unitPrice and unitPrice * quantity
end

local function GetCrateCostData(crate)
    local cratePrice = crate.itemID and WCH:GetSavedPrice(crate.name, crate.itemID)
    local crateOffer = crate.itemID and WCH:GetSavedPurchaseOffer(crate.name, crate.itemID, 1)
    local crateLotCost = crateOffer and tonumber(crateOffer.totalPrice)
    if crateLotCost and crateLotCost > 0 then cratePrice = crateLotCost end
    local bestRecipe, bestMaterialCost, bestUsesLots
    for _, recipe in ipairs(crate.recipes or {}) do
        local _, cost, usesLots = GetReagentCostData(crate, recipe)
        if cost and cost > 0 then
            if not bestMaterialCost or cost < bestMaterialCost then
                bestRecipe = recipe
                bestMaterialCost = cost
                bestUsesLots = usesLots
            end
        end
    end
    local totalCost = bestMaterialCost and cratePrice and (bestMaterialCost + cratePrice) or nil
    local totalUsesLots = bestUsesLots and crateLotCost and crateLotCost > 0
    return cratePrice, bestRecipe, bestMaterialCost, totalCost, totalUsesLots
end

local crateTableLabels = {"Item name", "Price per item", "Quantity", "Total cost", "Reward", "Per 1 %s"}

LayoutReagentTable = function(self)
    local width = self.ReagentContent:GetWidth()
    local header = self.ReagentColumns
    local count = self.VisibleReagentCount or 0
    local gap, nameX = 10, 46
    local widths = {}
    for col, button in ipairs(header.Buttons) do
        widths[col] = math.ceil(GetTextWidth(button.Label)) + TABLE_SORT_ARROW_SIZE + TABLE_SORT_ARROW_GAP
    end
    local scanWidth, buyWidth = 50, 40
    for i = 1, count do
        local row = self.ReagentRows[i]
        for col = 2,#widths do
            widths[col] = math.max(widths[col], math.ceil(GetTextWidth(row.Cells[col])) + 2)
        end
        if row.isCrate then
            scanWidth = math.max(scanWidth, math.ceil(GetTextWidth(row.scan:GetFontString()))+20)
            buyWidth = math.max(buyWidth, math.ceil(GetTextWidth(row.buy:GetFontString()))+16)
        end
    end
    local actionsWidth = scanWidth+3+buyWidth
    local reserved = 12+actionsWidth+#widths*gap
    for col = 2,#widths do reserved = reserved+widths[col] end
    widths[1] = math.max(nameX+1,width-reserved)
    local function place(parent,cells,nameInset)
        local x = 6
        for col,w in ipairs(widths) do
            local inset = col == 1 and nameInset or 0
            cells[col]:SetPoint("LEFT",parent,"LEFT",x+inset,0)
            cells[col]:SetWidth(w-inset)
            x = x+w+gap
        end
        return x
    end
    header:SetWidth(width)
    local actionsX = place(header,header.Buttons,0)
    header.actions:SetWidth(actionsWidth)
    header.actions:SetPoint("LEFT",header,"LEFT",actionsX,0)
    local y = 0
    for i = 1,count do
        local row = self.ReagentRows[i]
        row.Icon:SetPoint("LEFT",18,0)
        place(row,row.Cells,nameX-6)
        row.scan:SetWidth(scanWidth)
        row.buy:SetWidth(buyWidth)
        row.scan:SetPoint("LEFT",row,"LEFT",actionsX,0)
        local nextRow = i<count and self.ReagentRows[i+1]
        row.branchDown:SetShown(not row.isCrate and nextRow and not nextRow.isCrate or false)
        if not row.isCrate then
            local continues = i > 1 and not self.ReagentRows[i-1].isCrate
            row.branchUp:SetPoint("TOPLEFT",row,"TOPLEFT",9,continues and 2 or 0)
        end
        row.branchUp:SetShown(not row.isCrate)
        row.branchArm:SetShown(not row.isCrate)
        local h = math.max(WCH:GetUISettings().compactTables and 30 or 36, row.Cells[1]:GetStringHeight()+8)
        row:SetSize(width,h)
        row:SetPoint("TOPLEFT",0,-y)
        y = y+h+2
    end
    self.ReagentContent:SetHeight(math.max(1,y-2))
    UpdateScrollBarVisibility(self.ReagentScroll,self.ReagentContent)
end

-- Create group and crate buttons
function UI:RefreshTabs()
    local showingCrates = self.Page == "Details"
    self.SummarySectionButton:SetWCHSelected(self.Page == "Summary")
    self.CratesSectionButton:SetWCHSelected(showingCrates)
    self.RewardsSectionButton:SetWCHSelected(self.Page == "Rewards")
    self.ReputationSectionButton:SetWCHSelected(self.Page == "Reputation")
    self.OrdersSectionButton:SetWCHSelected(self.Page == "Orders")
    self.SettingsSectionButton:SetWCHSelected(self.Page == "Settings")
    if self.Frame:IsShown() then
        WCH:GetUISettings().lastPage = self.Page
    end
    local firstCrate = WCH.Crates[1]
    local crateIcon = firstCrate and GetItemIcon(firstCrate.itemID)
    if crateIcon then self.CratesSectionButton.NavigationIcon:SetTexture(crateIcon) end

    for groupName, button in pairs(self.TabButtons) do
        local itemID = WCH.ItemIDs[levelIconItems[groupName]]
        local icon = itemID and GetItemIcon(itemID)
        if icon then button.NavigationIcon:SetTexture(icon) end
        button:SetWCHSelected(showingCrates and groupName == self.SelectedGroup)
    end
end

local function SelectCrateForGroup(self, groupName)
    if self.SelectedCrate and MatchesCrateGroup(self.SelectedCrate, groupName) then return end
    self.SelectedCrate = nil
    for _, crate in ipairs(WCH.Crates) do
        if MatchesCrateGroup(crate, groupName) then
            self.SelectedCrate = crate
            break
        end
    end
end

function UI:SetSelectedGroup(groupName)
    if WCH.Auction and (WCH.Auction.isScanning or WCH.Auction.purchaseFlow) then
        return
    end
    if self.SelectedGroup == groupName and self.Page == "Details" then
        return
    end

    self.ReagentScroll:SetVerticalScroll(0)
    self.SelectedGroup = groupName
    self.Page = "Details"
    self.ScanMessage = nil
    SelectCrateForGroup(self, groupName)
    self:RefreshTabs()
    self:RefreshDetails()
    self:LayoutPanels(self.Frame:GetWidth(), self.Frame:GetHeight())
end

function UI:SetPage(page)
    if WCH.Auction and (WCH.Auction.isScanning or WCH.Auction.purchaseFlow) then return end
    if self.Page == "Orders" and page ~= "Orders" then self.OrdersPanel.focusedWrit = nil end
    self.Page = page
    self:Refresh()
end

local RUSSIAN_UPPERCASE = {
    ["а"] = "А", ["б"] = "Б", ["в"] = "В", ["г"] = "Г", ["д"] = "Д", ["е"] = "Е", ["ё"] = "Ё",
    ["ж"] = "Ж", ["з"] = "З", ["и"] = "И", ["й"] = "Й", ["к"] = "К", ["л"] = "Л", ["м"] = "М",
    ["н"] = "Н", ["о"] = "О", ["п"] = "П", ["р"] = "Р", ["с"] = "С", ["т"] = "Т", ["у"] = "У",
    ["ф"] = "Ф", ["х"] = "Х", ["ц"] = "Ц", ["ч"] = "Ч", ["ш"] = "Ш", ["щ"] = "Щ", ["ъ"] = "Ъ",
    ["ы"] = "Ы", ["ь"] = "Ь", ["э"] = "Э", ["ю"] = "Ю", ["я"] = "Я",
}

local function GetSummaryCrateName(fullName)
    local name = fullName:gsub("^Waylaid Crate:%s*", ""):gsub("^Перехваченный ящик:%s*", "")
    -- Cyrillic letters in Russian use two bytes in UTF-8.
    local uppercase = RUSSIAN_UPPERCASE[name:sub(1, 2)]
    if uppercase then
        return uppercase .. name:sub(3)
    end
    return (name:gsub("^[a-z]", string.upper))
end

local function GetIdlePurchaseState(auction, crate)
    if not auction or not auction:IsAuctionHouseOpen() then
        return false, WCH:L("Open the Auction House before buying.")
    end
    if not auction:HasCurrentSessionScan(crate) then
        return false, WCH:L("Purchase scan required")
    end
    if not auction:IsPurchaseScanFresh(crate) then
        return false, WCH:L("Scan is stale; scan again before buying."), true
    end
    if not auction:GetPurchaseSteps(crate) then
        return false, WCH:L("Scan did not find exact purchase quantities; scan prices again.")
    end
    return true, WCH:L("Purchase scan ready")
end

local function EnsureSummarySortButtons(self)
    if self.SummarySortButtons then return self.SummarySortButtons end

    local header = self.SummaryTableHeader
    local buttons = {}
    local function RefreshSortedSummary()
        self:RefreshSummary(true)
    end
    local actions = CreateLocalizedText(header, "Actions", 12)
    actions:SetTextColor(unpack(THEME.muted))
    actions:SetJustifyH("CENTER")
    buttons.Actions = actions
    for _, column in ipairs(crateColumns) do
        if column.key ~= "Actions" and column.key ~= "Name" then
            buttons[column.key] = CreateTableSortButton(header, column.key, column.label,
                column.justify, self.SummarySort, RefreshSortedSummary, 12)
        end
    end
    buttons.Name = CreateTableSortButton(header, "Name", "Crate", "LEFT",
        self.SummarySort, RefreshSortedSummary, 12)
    buttons.Name:SetPoint("LEFT", header, "LEFT", SUMMARY_SIDE_INSET, 0)
    self.CrateHeaderCells = {}
    for key, cell in pairs(buttons) do self.CrateHeaderCells[key] = cell end
    self.CrateColumnsButton = CreateColumnsButton(header, self.SummaryScanAllButton, crateColumns, RefreshSortedSummary)
    header:HookScript("OnSizeChanged", function()
        LayoutStatColumns(header,header,self.CrateHeaderCells,false,crateColumns)
        for _, row in ipairs(self.SummaryRows) do
            LayoutStatColumns(header,row,row,true,crateColumns)
            row.goodsIcon:SetShown(row.GoodsName:IsShown() and row.goodsIcon.itemID ~= nil)
        end
    end)
    buttons.Actions = nil
    self.SummarySortButtons = buttons
    return buttons
end

local function EnsureSummaryRow(self, index)
    local row = self.SummaryRows[index]
    if row then return row end

    row = CreateFrame("Button", nil, self.SummaryContent, "BackdropTemplate")
    local fill = index % 2 == 0 and THEME.surface or THEME.raised
    StylePanel(row, fill[1], fill[2], fill[3], 1)
    row.Icon = CreateIconButton(row, 24, "item")
    row.Icon:SetPoint("LEFT", row, "LEFT", SUMMARY_SIDE_INSET, 0)
    row.Name = CreateText(row, "", 13)
    row.Name:SetPoint("LEFT", row.Icon, "RIGHT", 8, 0)
    row.Name:SetJustifyH("LEFT")
    row.Name:SetJustifyV("MIDDLE")
    row.Name:SetWordWrap(true)
    row.Actions = CreateFrame("Frame", nil, row)
    row.ScanButton = CreateFlatButton(row.Actions, 95, 24, "", "accent")
    row.ScanButton:SetPoint("LEFT", row.Actions, "LEFT", 0, 0)
    row.PurchaseButton = CreateLocalizedButton(row.Actions, 57, 24, "Buy", "normal")
    row.PurchaseButton:SetPoint("RIGHT", row.Actions, "RIGHT", 0, 0)
    row.PurchaseButton:SetScript("OnClick", function()
        local auction = WCH.Auction
        local crate = row.crate
        if not auction or not crate or auction.isScanning or not auction:IsAuctionHouseOpen() then return end
        if auction.purchaseFlow and auction.purchaseFlow.crate ~= crate then return end
        UI.SelectedGroup = crate.group
        UI.SelectedCrate = crate
        auction:ConfirmPurchaseStep(crate)
    end)
    row.ScanButton:SetScript("OnClick", function(button)
        local auction = WCH.Auction
        local crate = button.crate
        if not auction or not crate or not auction:IsAuctionHouseOpen() then return end
        if auction.isScanning then
            if auction.currentCrate == crate then auction:CancelScan() end
            return
        end
        local flow = auction.purchaseFlow
        if flow then
            if flow.crate == crate then auction:CancelPurchase() end
            return
        end
        UI.SelectedGroup = crate.group
        UI.SelectedCrate = crate
        UI.ScanMessage = nil
        auction:StartScan(crate)
    end)
    for _, column in ipairs(crateColumns) do
        if column.key ~= "Actions" and column.key ~= "Name" then
            local cell = CreateText(row, "", column.key == "UnitReward" and 15 or 13)
            cell:SetJustifyH(column.justify)
            row[column.key] = cell
        end
    end
    row.goodsIcon = CreateGoodsIcon(row)

    local function ShowSummaryTooltip(owner)
        if not row.crate then return end
        local tooltip = OpenCustomTooltip(owner, "ANCHOR_RIGHT")
        tooltip:SetText(row.FullName)
        tooltip:AddLine(row.LastScanText, 1, 1, 1)
        if row.BestOptionText then tooltip:AddLine(row.BestOptionText, 1, 1, 1, true) end
        if owner == row.PurchaseButton and row.PurchaseHint then
            tooltip:AddLine(row.PurchaseHint, 1, 0.82, 0.55, true)
        elseif owner == row.ScanButton and not (WCH.Auction and WCH.Auction:IsAuctionHouseOpen()) then
            tooltip:AddLine(WCH:L("Open the Auction House before scanning."), 1, 0.82, 0.55, true)
        end
        ShowCustomTooltip(tooltip)
    end
    for _, owner in ipairs({ row, row.ScanButton, row.PurchaseButton }) do
        if owner.SetMotionScriptsWhileDisabled then owner:SetMotionScriptsWhileDisabled(true) end
        owner:HookScript("OnEnter", ShowSummaryTooltip)
        owner:HookScript("OnLeave", HideCustomTooltip)
    end
    row:SetScript("OnClick", function(button)
        if WCH.Auction and (WCH.Auction.isScanning or WCH.Auction.purchaseFlow) then return end
        local crate = button.crate
        if not crate then return end
        UI.SelectedGroup = crate.group
        UI.SelectedCrate = crate
        UI.expandedCrates[crate.name] = true
        UI.focusCrate = crate
        UI.Page = "Details"
        UI.ScanMessage = nil
        UI:RefreshTabs()
        UI:RefreshDetails()
        UI:LayoutPanels(UI.Frame:GetWidth(), UI.Frame:GetHeight())
    end)
    self.SummaryRows[index] = row
    return row
end

function UI:RefreshBatchScanControls()
    if not self.SummaryScanAllButton then return end
    local auction = WCH.Auction
    local batch = auction and auction.batchScan
    local auctionOpen = auction and auction:IsAuctionHouseOpen()
    batch = self.ShowWritPrices and auction and auction.writScan or (not self.ShowWritPrices and batch and not auction.writScan)
    self.SummaryScanAllButton:SetText(WCH:L(batch and "Cancel scan all" or "Scan all prices"))
    if auctionOpen and (batch or (not auction.isScanning and not auction.purchaseFlow)) then
        self.SummaryScanAllButton:Enable()
    else
        self.SummaryScanAllButton:Disable()
    end
    local message = auction and auction.batchStatus
    if self.ShowWritPrices then message = auction and auction.writStatus end
    local status = auctionOpen and (WCH:FormatMessage(message) or "")
        or WCH:L("Open the Auction House before scanning.")
    self.SummaryBatchStatus:SetText(status)
    local color = auctionOpen and batch and THEME.orange or THEME.muted
    self.SummaryBatchStatus:SetTextColor(color[1], color[2], color[3])
end

function UI:RefreshSummary(resetScroll)
    if not self.SummaryContent then return end
    self:RefreshBatchScanControls()
    local orders = self.ShowWritPrices == true
    self.StatsTabs.Crates:SetWCHSelected(not orders)
    self.StatsTabs.Orders:SetWCHSelected(orders)
    self.WritPrices:SetShown(orders)
    for _, widget in ipairs({self.SummaryActionStatus, self.SummaryTableHeader, self.SummaryScroll, self.SummaryPriceNote}) do
        widget:SetShown(not orders)
    end
    if orders then
        self.SummaryEmptyText:Hide()
        self:RefreshWritPrices(resetScroll)
        return
    end
    local previousScroll = resetScroll and 0 or self.SummaryScroll:GetVerticalScroll()
    local previousSelectedTop
    local scrollHeight = self.SummaryScroll:GetHeight()
    local rowHeight = WCH:GetUISettings().compactTables and 33 or SUMMARY_ROW_HEIGHT
    local rowStep = rowHeight + 3
    local auction = WCH.Auction
    local flow = auction and auction.purchaseFlow
    local scanning = auction and auction.isScanning
    local auctionOpen = auction and auction:IsAuctionHouseOpen()
    local scanMessage = WCH:FormatMessage(self.ScanMessage)
    local favorIcon = GetFavorInfo()
    local favorTexture = favorIcon and string.format("|T%s:14:14|t", tostring(favorIcon))
    local buttons = EnsureSummarySortButtons(self)
    LayoutStatColumns(self.SummaryTableHeader,self.SummaryTableHeader,self.CrateHeaderCells,false,crateColumns)
    local fallback, sortVisible
    for _, col in ipairs(crateColumns) do
        if col.key ~= "Actions" and ColumnVisible(col, crateColumns) then
            if col.key == self.SummarySort.key then sortVisible = true end
            if not fallback or col.key == "UnitReward" then fallback = col.key end
        end
    end
    if not sortVisible then self.SummarySort.key, self.SummarySort.descending = fallback or "UnitReward", false end
    buttons.UnitReward.Label:SetText(WCH:L("Per 1 %s", favorTexture or WCH:L("reward")))
    RefreshTableSortButtons(buttons, self.SummarySort)
    self.SummaryActionStatus:SetText("")

    for index, row in ipairs(self.SummaryRows) do
        local top = (index - 1) * rowStep
        if not resetScroll and row:IsShown() and row.crate == self.SelectedCrate
            and top + rowHeight > previousScroll and top < previousScroll + scrollHeight then
            previousSelectedTop = top
        end
    end

    local entries = {}
    for _, crate in ipairs(WCH.Crates) do
        local scannedAt = WCH:GetLastScanTime(crate.name)
        local cratePrice, bestRecipe, goodsPrice, totalCost, totalUsesLots = GetCrateCostData(crate)
        local fullName = WCH:GetLocalizedItemName(crate.itemID, WCH:L(crate.name))
        entries[#entries + 1] = {
            crate = crate,
            bestRecipe = bestRecipe,
            CratePrice = cratePrice,
            GoodsPrice = goodsPrice,
            GoodsName = bestRecipe and WCH:GetLocalizedItemName(bestRecipe.itemID, bestRecipe.name),
            Name = GetSummaryCrateName(fullName),
            fullName = fullName,
            Total = totalCost,
            Reward = crate.reward,
            UnitReward = totalCost and (totalCost / math.max(1, crate.reward)),
            PriceSource = totalCost and WCH:L(totalUsesLots and "By lots" or "Estimate"),
            scanned = scannedAt ~= nil or WCH:HasSavedPrices(crate.name),
            scannedAt = scannedAt,
        }
    end

    local sort = self.SummarySort
    entries = SortTableRows(entries, function(entry) return entry[sort.key] end, sort.descending)
    self.SummaryTableHeader:SetShown(#entries > 0)
    self.SummaryEmptyText:SetShown(#entries == 0)

    local nextScroll = previousScroll
    for index, entry in ipairs(entries) do
        local row = EnsureSummaryRow(self, index)
        local crate = entry.crate
        local top = (index - 1) * rowStep
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", self.SummaryContent, "TOPLEFT", 0, -top)
        row:SetPoint("TOPRIGHT", self.SummaryContent, "TOPRIGHT", 0, -top)
        row:SetHeight(rowHeight)
        row.Name:SetHeight(rowHeight - 4)
        row.Actions:SetHeight(rowHeight)
        if previousSelectedTop and crate == self.SelectedCrate then
            nextScroll = previousScroll + top - previousSelectedTop
        end
        row.crate = crate
        row.Icon.itemID = crate.itemID
        row.Icon.fallbackName = entry.fullName
        row.Icon.IconTexture:SetTexture(GetItemIcon(crate.itemID) or "Interface/Icons/INV_Misc_QuestionMark")
        row.FullName = WCH:ColorItemName(crate.itemID, entry.fullName)
        LayoutStatColumns(self.SummaryTableHeader,row,row,true,crateColumns)
        local count = C_Item and C_Item.GetItemCount or GetItemCount
        local owned = count and crate.itemID and (count(crate.itemID,false) or 0)>0
        local recipe = entry.bestRecipe
        local crateMark, goodsMark = GetInventoryMarkers(row,index,recipe,owned)
        row.Name:SetText(WCH:ColorItemName(crate.itemID,entry.Name)..crateMark..(row.GoodsName:IsShown() and "" or goodsMark))
        row.goodsIcon:SetShown(row.GoodsName:IsShown() and recipe ~= nil)
        row.goodsIcon.itemID = recipe and recipe.itemID
        row.goodsIcon.fallbackName = entry.GoodsName
        row.goodsIcon.IconTexture:SetTexture(recipe and GetItemIcon(recipe.itemID) or "Interface/Icons/INV_Misc_QuestionMark")
        row.GoodsName:SetText(recipe and (WCH:ColorItemName(recipe.itemID,entry.GoodsName).." ×"..(recipe.quantity or 1)..goodsMark) or "—")
        row.CratePrice:SetText(entry.CratePrice and FormatCopper(entry.CratePrice) or "—")
        row.GoodsPrice:SetText(entry.GoodsPrice and FormatCopper(entry.GoodsPrice) or "—")
        row.UnitReward:SetText(entry.UnitReward and FormatCopper(entry.UnitReward) or "—")
        row.UnitReward:SetTextColor(unpack(entry.UnitReward and THEME.green or THEME.muted))
        row.Total:SetText(entry.Total and FormatCopper(entry.Total) or "—")
        row.Total:SetTextColor(unpack(entry.Total and THEME.text or THEME.muted))
        row.Reward:SetText(favorTexture and (entry.Reward .. " " .. favorTexture) or tostring(entry.Reward))
        row.PriceSource:SetText(entry.PriceSource or WCH:L("No prices"))
        row.PriceSource:SetTextColor(unpack(THEME.muted))

        row.ScanButton.crate = crate
        local scanningThisCrate = scanning and auction.currentCrate == crate
        local buyingThisCrate = flow and flow.crate == crate
        row.ScanButton:SetText(WCH:L((buyingThisCrate or scanningThisCrate) and "Cancel" or "Scan"))
        if not auctionOpen or (scanning and not scanningThisCrate) or (flow and not buyingThisCrate) then
            row.ScanButton:Disable()
        else
            row.ScanButton:Enable()
        end

        local canBuy, purchaseHint, stale, notice
        if buyingThisCrate then
            canBuy = flow.phase == "offer"
            purchaseHint = scanMessage
        elseif scanningThisCrate then
            purchaseHint = scanMessage
        else
            canBuy, purchaseHint, stale = GetIdlePurchaseState(auction, crate)
            notice = auction and WCH:FormatMessage(auction.purchaseNotices[crate.name])
            if notice then purchaseHint, stale = notice, false end
        end
        if auctionOpen and canBuy and not scanning and (not flow or buyingThisCrate) then
            row.PurchaseButton:Enable()
        else
            row.PurchaseButton:Disable()
        end
        row.PurchaseHint = purchaseHint
        if crate == self.SelectedCrate and auctionOpen
            and (scanningThisCrate or buyingThisCrate or notice or auction:HasCurrentSessionScan(crate)) then
            local color = (buyingThisCrate or scanningThisCrate) and THEME.orange or THEME.muted
            self.SummaryActionStatus:SetText(purchaseHint or "")
            if stale then
                self.SummaryActionStatus:SetTextColor(1, 0.18, 0.12)
            else
                self.SummaryActionStatus:SetTextColor(unpack(color))
            end
        end

        if entry.scannedAt then
            row.LastScanText = WCH:L("Last scan: %s", date("%d.%m.%Y %H:%M", entry.scannedAt))
        elseif entry.scanned then
            row.LastScanText = WCH:L("Scan date unavailable")
        else
            row.LastScanText = WCH:L("Not scanned yet")
        end
        local best = entry.bestRecipe
        row.BestOptionText = best and (WCH:L("Best option:") .. " "
            .. WCH:ColorItemName(best.itemID, WCH:GetLocalizedItemName(best.itemID, best.name)) .. " ×" .. (best.quantity or 1))
        row:Show()
    end
    for index = #entries + 1, #self.SummaryRows do
        self.SummaryRows[index]:Hide()
    end
    local contentHeight = math.max(1, #entries * rowStep - 3)
    self.SummaryContent:SetHeight(contentHeight)
    self.SummaryScroll:SetVerticalScroll(math.max(0, math.min(nextScroll, contentHeight - scrollHeight)))
end

local function CreateCrateTreeRow(self)
    local row = CreateFrame("Button", nil, self.ReagentContent, "BackdropTemplate")
    StylePanel(row, unpack(THEME.surface))
    row.Icon = CreateIconButton(row, 21, "item")
    row.minus = row:CreateTexture(nil, "ARTWORK")
    row.minus:SetColorTexture(unpack(THEME.text))
    row.minus:SetSize(10, 2)
    row.minus:SetPoint("LEFT", 4, 0)
    row.plusStem = row:CreateTexture(nil, "ARTWORK")
    row.plusStem:SetColorTexture(unpack(THEME.text))
    row.plusStem:SetSize(2, 10)
    row.plusStem:SetPoint("CENTER", row.minus)
    local function branch()
        local line = row:CreateTexture(nil,"ARTWORK")
        line:SetColorTexture(unpack(THEME.muted))
        return line
    end
    row.branchUp = branch()
    row.branchUp:SetWidth(1)
    row.branchUp:SetPoint("TOPLEFT",row,"TOPLEFT",9,2)
    row.branchUp:SetPoint("BOTTOMLEFT",row,"LEFT",9,0)
    row.branchDown = branch()
    row.branchDown:SetWidth(1)
    row.branchDown:SetPoint("TOPLEFT",row,"LEFT",9,0)
    row.branchDown:SetPoint("BOTTOMLEFT",row,"BOTTOMLEFT",9,0)
    row.branchArm = branch()
    row.branchArm:SetSize(9,1)
    row.branchArm:SetPoint("LEFT",9,0)
    row.Cells = {}
    for i = 1, #crateTableLabels do
        local cell = CreateText(row, "", 12)
        cell:SetJustifyH(i == 1 and "LEFT" or "RIGHT")
        cell:SetWordWrap(i == 1)
        row.Cells[i] = cell
    end
    local total = row.Cells[4]
    row.totalHover = CreateFrame("Frame", nil, row)
    row.totalHover:SetAllPoints(total)
    row.totalHover:SetMouseMotionEnabled(true)
    row.totalHover:SetScript("OnEnter", function(owner)
        local group = row.priceGroup
        if not group then return end
        local best = group.recipes[1]
        local tooltip = OpenCustomTooltip(owner, "ANCHOR_RIGHT")
        tooltip:SetText(WCH:L("Total cost"))
        tooltip:AddDoubleLine(WCH:L("Crate"), FormatCopper(group.values[2]))
        tooltip:AddDoubleLine(best.values[1].." ×"..best.values[3], FormatCopper(best.cost))
        tooltip:AddDoubleLine(WCH:L("Total cost"), FormatCopper(group.values[4]))
        ShowCustomTooltip(tooltip)
    end)
    row.totalHover:SetScript("OnLeave", HideCustomTooltip)
    row.buy = CreateLocalizedButton(row, 52, 23, "Buy")
    row.scan = CreateLocalizedButton(row, 86, 23, "Scan", "accent")
    row.buy:SetPoint("LEFT",row.scan,"RIGHT",3,0)
    row:SetScript("OnClick", function()
        local name = row.crate.name
        self.expandedCrates[name] = not self.expandedCrates[name]
        self:RefreshDetails()
    end)
    row.scan:SetScript("OnClick", function()
        local auction = WCH.Auction
        if auction.isScanning then auction:CancelScan()
        elseif auction.purchaseFlow then auction:CancelPurchase()
        else
            self.SelectedCrate = row.crate
            auction:StartScan(row.crate)
        end
    end)
    -- Revisit stale-scan highlighting for grouped rows. Keep the last scan accessible.
    row:HookScript("OnEnter", function()
        if not row.isCrate then return end
        local last = WCH:GetLastScanTime(row.crate.name)
        local tooltip = OpenCustomTooltip(row, "ANCHOR_RIGHT")
        tooltip:SetText(last and WCH:L("Last scan: %s", date("%d.%m.%Y %H:%M", last)) or WCH:L("Not scanned yet"))
        ShowCustomTooltip(tooltip)
    end)
    row:HookScript("OnLeave", HideCustomTooltip)
    row.buy:SetScript("OnClick", function()
        self.SelectedCrate = row.crate
        WCH.Auction:ConfirmPurchaseStep(row.crate)
    end)
    return row
end

function UI:RefreshDetails()
    if not self.ReagentContent then return end
    local header = self.ReagentColumns
    if not header then
        header = CreateFrame("Frame", nil, self.RightPanel, "BackdropTemplate")
        header:SetPoint("TOPLEFT",6,-66)
        header:SetHeight(27)
        StylePanel(header, unpack(THEME.sidebar))
        header.Buttons = {}
        for i,label in ipairs(crateTableLabels) do
            header.Buttons[i] = CreateTableSortButton(header,i,label,i==1 and "LEFT" or "RIGHT",self.ReagentSort,function()
                self.ReagentScroll:SetVerticalScroll(0)
                self:RefreshDetails()
            end,12)
        end
        for i=2,#crateTableLabels do
            local button = header.Buttons[i]
            button.Label:ClearAllPoints()
            button.Label:SetPoint("RIGHT")
            button.Arrow:ClearAllPoints()
            button.Arrow:SetPoint("RIGHT", button.Label, "LEFT", -3, 0)
        end
        local actions = CreateLocalizedText(header,"Actions",12)
        actions:SetWidth(141)
        actions:SetJustifyH("CENTER")
        header.actions = actions
        self.ReagentColumns = header
    end
    local icon = GetFavorInfo()
    local token = icon and ("|T"..icon..":14:14|t") or WCH:L("reward")
    header.Buttons[6].Label:SetText(WCH:L("Per 1 %s",token))
    RefreshTableSortButtons(header.Buttons,self.ReagentSort)
    local groups = {}
    local count = C_Item and C_Item.GetItemCount or GetItemCount
    for _,crate in ipairs(WCH.Crates) do
        if MatchesCrateGroup(crate, self.SelectedGroup) then
            local cratePrice = GetCrateCostData(crate)
            local recipes = {}
            local owned = count and (count(crate.itemID,false) or 0) > 0
            local anyReady = false
            for _,recipe in ipairs(crate.recipes or {}) do
                local unit,cost = GetReagentCostData(crate,recipe)
                local ready = count and (count(recipe.itemID,false) or 0) >= (recipe.quantity or 1)
                anyReady = anyReady or ready
                recipes[#recipes+1] = {item=recipe, cost=cost, owned=ready, values={
                    WCH:GetLocalizedItemName(recipe.itemID,recipe.name), unit, recipe.quantity or 1}}
            end
            -- Within one crate reward and crate price are constant. Material cost
            -- therefore gives the same ranking even before the crate has a quote.
            recipes = SortTableRows(recipes,function(r) return r.cost end,false)
            local cost = recipes[1] and recipes[1].cost
            local total = cost and cratePrice and cost + cratePrice
            local reveal = false
            if owned then
                for i=2,#recipes do
                    if recipes[i].owned then reveal = true; break end
                end
            end
            if reveal and not self.autoExpandReady[crate.name] then self.expandedCrates[crate.name] = true end
            self.autoExpandReady[crate.name] = reveal
            groups[#groups+1] = {item=crate, recipes=recipes, owned=owned, ready=anyReady, values={
                WCH:GetLocalizedItemName(crate.itemID,WCH:L(crate.name)),cratePrice,1,total,crate.reward,total and total/crate.reward}}
        end
    end
    local sort = self.ReagentSort
    groups = SortTableRows(groups,function(g) return g.values[sort.key] end,sort.descending)
    local auction = WCH.Auction
    local open = auction:IsAuctionHouseOpen()
    local busy = auction.isScanning or auction.purchaseFlow
    self.ScanButton:SetEnabled(open and ((#groups > 0 and not busy) or auction.batchScan ~= nil))
    self.ScanButton:SetText(WCH:L(auction.batchScan and "Cancel scan all" or "Scan all prices"))
    local message = auction.batchScan and auction.batchStatus or self.ScanMessage
    if self.SelectedGroup == "My crates" and #groups == 0 and not busy then
        self.ScanStatus:SetText(WCH:L("No crates in your bags."))
    else
        self.ScanStatus:SetText(open and (WCH:FormatMessage(message) or "") or WCH:L("Open the Auction House before scanning."))
    end
    local n = 0
    local focusRow
    local function render(group,entry)
        n = n+1
        local row = self.ReagentRows[n] or CreateCrateTreeRow(self)
        self.ReagentRows[n] = row
        local crate = group.item
        local parent = entry == group
        row.crate, row.isCrate = crate,parent
        row.priceGroup = parent and group.values[4] and group or nil
        row.totalHover:SetShown(row.priceGroup ~= nil)
        if group.owned and (parent and group.ready or not parent and entry.owned) then
            row:SetBackdropColor(0.15,0.23,0.12,1)
        elseif entry.owned or (parent and group.ready) then
            row:SetBackdropColor(0.23,0.12,0.27,1)
        else
            row:SetBackdropColor(unpack(parent and THEME.raised or THEME.surface))
        end
        local expandable = parent and #group.recipes > 1
        row.minus:SetShown(expandable)
        row.plusStem:SetShown(expandable and not self.expandedCrates[crate.name])
        row.Icon.itemID = entry.item.itemID
        row.Icon.fallbackName = entry.values[1]
        row.Icon.IconTexture:SetTexture(GetItemIcon(entry.item.itemID) or "Interface/Icons/INV_Misc_QuestionMark")
        row.Cells[1]:SetText(WCH:ColorItemName(entry.item.itemID,entry.values[1]) .. InventoryMark(entry.owned))
        row.Cells[6]:SetTextColor(unpack(entry.values[6] and THEME.green or THEME.muted))
        for i=2,#crateTableLabels do
            local v = entry.values[i]
            local display = "—"
            if v then
                if i==3 then display=tostring(v)
                elseif i==5 then display=v.." "..token
                else display=FormatCopper(v) end
            end
            row.Cells[i]:SetText(display)
        end
        row.scan:SetShown(parent)
        row.buy:SetShown(parent)
        if parent then
            local flow = auction.purchaseFlow
            local ownFlow = flow and flow.crate == crate
            local cancel = ownFlow or (auction.isScanning and auction.currentCrate == crate and not auction.batchScan)
            row.scan:SetText(WCH:L(cancel and "Cancel" or "Scan"))
            row.scan:SetEnabled(open and (not busy or cancel))
            row.buy:SetEnabled(open and (ownFlow and flow.phase=="offer" or not busy and GetIdlePurchaseState(auction,crate)))
            if self.focusCrate == crate then focusRow = row end
        end
        row:Show()
    end
    for _,group in ipairs(groups) do
        render(group,group)
        for i,entry in ipairs(group.recipes) do
            if i>1 and not self.expandedCrates[group.item.name] then break end
            render(group,entry)
        end
    end
    for i=n+1,#self.ReagentRows do self.ReagentRows[i]:Hide() end
    self.VisibleReagentCount = n
    LayoutReagentTable(self)
    if focusRow then
        local _,_,_,_,y = focusRow:GetPoint()
        self.ReagentScroll:SetVerticalScroll(math.min(-y,math.max(0,self.ReagentContent:GetHeight()-self.ReagentScroll:GetHeight())))
        self.focusCrate = nil
    end
end

function UI:SetScanStatus(message)
    self.ScanMessage = message
    if self.ScanStatus and self.SelectedCrate then
        self.ScanStatus:SetText(WCH:FormatMessage(message) or "")
    end
end

function UI:ResetSummarySort()
    self.SummarySort.key = DEFAULT_SUMMARY_SORT_COLUMN
    self.SummarySort.descending = false
    local scrollBar = _G[self.SummaryScroll:GetName() .. "ScrollBar"]
    if scrollBar then scrollBar:SetValue(0) end
    self.SummaryScroll:SetVerticalScroll(0)
end

-- Refresh entire interface
function UI:Refresh(pricesUpdated)
    if not self.Frame then return end
    if pricesUpdated then self:ResetSummarySort() end
    self:RefreshTabs()
    if self.Page == "Summary" then
        self:RefreshSummary(pricesUpdated)
    elseif self.Page == "Rewards" then
        self:RefreshRewards()
    elseif self.Page == "Reputation" then
        self:RefreshReputation()
    elseif self.Page == "Orders" then
        self:RefreshOrders()
    elseif self.Page == "Settings" then
        self:RefreshSettings()
    else
        self:RefreshDetails()
    end
    self:LayoutPanels(self.Frame:GetWidth(), self.Frame:GetHeight())
end

-- Show interface
function UI:Show()

    if not self.Frame then
        self:CreateWindow()
    end

    local auction = WCH.Auction
    if not self.hasOpened and not (auction and (auction.isScanning or auction.purchaseFlow)) then
        local settings = WCH:GetUISettings()
        local page = settings.startPage or "Last"
        if page == "Last" then page = settings.lastPage or "Summary" end
        self.Page = (page == "Settings" or (page ~= "Last" and self.SettingsStartButtons[page])) and page or "Summary"
        if self.Page == "Details" then
            SelectCrateForGroup(self, self.SelectedGroup)
        end
    end
    self.hasOpened = true
    self.Frame:Show()
    self:Refresh()
end

-- Hide interface
function UI:Hide()
    if not self.Frame then return end

    self.Frame:Hide()
end

-- Toggle interface
function UI:Toggle()

    if self.Frame and self.Frame:IsShown() then
        self:Hide()
    else
        self:Show()
    end
end

-- Permanent fallback button; native Auction House tab integration is deferred.
function UI:AttachAuctionButton()
    local auctionFrame = _G.AuctionHouseFrame or _G.AuctionFrame
    if not auctionFrame then
        return
    end

    local button = _G.WCH_AuctionButton
    if not button then
        button = CreateFrame("Button", "WCH_AuctionButton", auctionFrame, "UIPanelButtonTemplate")
    end
    if self.AuctionButton and self.AuctionButton ~= button then
        self.AuctionButton:Hide()
    end

    button:ClearAllPoints()
    button:SetSize(100, 24)
    ApplyInterfaceFont(button:GetFontString())
    button:SetText(WCH:L("Crates"))
    button:SetPoint("BOTTOMLEFT", auctionFrame, "BOTTOMLEFT", 490, 8)
    button:SetScript("OnClick", function()
        UI:Toggle()
    end)
    button:Show()

    self.AuctionButton = button
end

function UI:OnAuctionHouseShown()
    self:AttachAuctionButton()
    if self.Frame and self.Frame:IsShown() then
        self:Refresh()
    end
end

function UI:CreateMinimapButton()
    local minimap = _G.Minimap
    if self.MinimapButton or not minimap then return end

    local settings = WCH:GetUISettings()
    local angle = tonumber(settings.minimapAngle)
    if not (angle and angle >= 0 and angle < 360) then
        angle = DEFAULT_MINIMAP_ANGLE
    end

    local button = CreateFrame("Button", "CrateScoutMinimapButton", minimap)
    self.MinimapButton = button
    button:SetSize(31, 31)
    button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel(8)
    button:SetHighlightTexture("Interface/Minimap/UI-Minimap-ZoomButton-Highlight")
    button:RegisterForClicks("LeftButtonUp")
    button:RegisterForDrag("LeftButton")

    local background = button:CreateTexture(nil, "BACKGROUND")
    background:SetSize(24, 24)
    background:SetPoint("CENTER", 0, 1)
    background:SetTexture("Interface/Minimap/UI-Minimap-Background")

    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetSize(18, 18)
    icon:SetPoint("CENTER", 0, 1)
    icon:SetTexture(ADDON_ICON_TEXTURE)

    local border = button:CreateTexture(nil, "OVERLAY")
    border:SetSize(50, 50)
    border:SetPoint("TOPLEFT")
    border:SetTexture("Interface/Minimap/MiniMap-TrackingBorder")

    local function PlaceButton()
        local radians = math.rad(angle)
        local radiusX = minimap:GetWidth() / 2 + 5
        local radiusY = minimap:GetHeight() / 2 + 5
        local x, y = math.cos(radians), math.sin(radians)
        if type(GetMinimapShape) == "function" and GetMinimapShape() == "SQUARE" then
            local edge = math.max(math.abs(x), math.abs(y))
            x, y = x / edge, y / edge
        end
        button:ClearAllPoints()
        button:SetPoint("CENTER", minimap, "CENTER", x * radiusX, y * radiusY)
    end

    button:SetScript("OnClick", function() self:Toggle() end)
    button:SetScript("OnEnter", function(owner)
        local tooltip = OpenCustomTooltip(owner, "ANCHOR_LEFT")
        tooltip:SetText(WCH:L("Crate Scout"))
        tooltip:AddLine(WCH:L("Left-click to open or close the window."))
        tooltip:AddLine(WCH:L("Drag to move around the minimap."))
        ShowCustomTooltip(tooltip)
    end)
    button:SetScript("OnLeave", HideCustomTooltip)
    button:SetScript("OnDragStart", function(owner)
        HideCustomTooltip(owner)
        owner:SetScript("OnUpdate", function()
            local centerX, centerY = minimap:GetCenter()
            if not centerX or not centerY then return end
            local cursorX, cursorY = GetCursorPosition()
            local scale = minimap:GetEffectiveScale()
            angle = math.deg(math.atan2(cursorY / scale - centerY, cursorX / scale - centerX)) % 360
            PlaceButton()
        end)
    end)
    button:SetScript("OnDragStop", function(owner)
        owner:SetScript("OnUpdate", nil)
        settings.minimapAngle = angle
    end)

    minimap:HookScript("OnSizeChanged", PlaceButton)
    PlaceButton()
end

function UI:RefreshMinimapButton()
    self:CreateMinimapButton()
    if self.MinimapButton then
        self.MinimapButton:SetShown(not WCH:GetUISettings().minimapHidden)
    end
end

-- Initialize interface
function UI:Initialize()

    self:CreateWindow()
    self:Refresh()
    if _G.WCH_AuctionTab then
        _G.WCH_AuctionTab:Hide()
    end
    self:AttachAuctionButton()
    self:RefreshMinimapButton()

    print("|cff00ff00WCH:|r " .. WCH:L("Interface initialized."))
end

-- Slash command for testing
SLASH_WCH1 = "/wch"

SlashCmdList["WCH"] = function()
    UI:Toggle()
end

