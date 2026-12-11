local addonName = ...
local WCH = _G.CrateScout

local Auction = {
    isScanning = false,
    currentCrate = nil,
    currentRecipeIndex = 1,
    results = {},
    items = {},
    generation = 0,
    retryCount = 0,
    queryTimeout = 6,
    retryLimit = 1,
    queryDelay = 0.25,
    purchaseFlow = nil,
    purchaseMaxAge = 10,
    purchaseConfirmationTimeout = 30,
    sessionScans = {},
    browseKeys = {},
    purchaseNotices = {},
}

WCH.Auction = Auction

local function GetItemDisplayName(item)
    return WCH:ColorItemName(item.itemID, WCH:GetLocalizedItemName(item.itemID, item.name))
end

local GetPurchaseOffer
local FindExactLotCombination

function Auction:IsAuctionHouseOpen()
    if self.auctionHouseOpen ~= nil then
        return self.auctionHouseOpen
    end

    return AuctionHouseFrame and AuctionHouseFrame.IsShown
        and AuctionHouseFrame:IsShown() or false
end

function Auction:IsAPIAvailable()
    return C_AuctionHouse
        and C_AuctionHouse.MakeItemKey
        and C_AuctionHouse.SendSearchQuery
        and C_AuctionHouse.GetNumItemSearchResults
        and C_AuctionHouse.GetItemSearchResultInfo
        and C_AuctionHouse.GetNumCommoditySearchResults
        and C_AuctionHouse.GetCommoditySearchResultInfo
        and Enum
        and Enum.AuctionHouseSortOrder
        and Enum.AuctionHouseSortOrder.Price
end

local function WritPurchaseMessage(flow, message)
    if flow and flow.writID and type(message) == "table" and message.key:find("^Crate purchased%.") then
        return WCH:Message((message.key:gsub("^Crate purchased%.", "Scroll purchased."):gsub("reagents?", "goods")))
    end
    return message
end

function Auction:RefreshUI(message, pricesUpdated)
    message = WritPurchaseMessage(self.purchaseFlow, message)
    if self.purchaseFlow and self.purchaseFlow.writID and message then self.writStatus = message end
    if self.writScan and message then
        self.writStatus = message
        if WCH.Interface and WCH.Interface.SummaryHeader then WCH.Interface:RefreshBatchScanControls() end
        return
    end
    if self.batchScan and message then
        self.batchStatus = message
        if WCH.Interface and WCH.Interface.RefreshBatchScanControls then
            WCH.Interface:RefreshBatchScanControls()
        end
        return
    end
    if WCH.Interface then
        if message and WCH.Interface.SetScanStatus then
            WCH.Interface:SetScanStatus(message)
        end
        if WCH.Interface.Refresh then
            WCH.Interface:Refresh(pricesUpdated)
        elseif WCH.Interface.RefreshDetails then
            WCH.Interface:RefreshDetails()
        end
    end
end

local function MissingQuantity(itemID, quantity)
    local count = C_Item and C_Item.GetItemCount or GetItemCount
    return math.max(0, quantity - (count and count(itemID, false) or 0))
end

local function AddScanItem(items, byItemID, itemID, name, quantity, crateScan)
    local item = byItemID[itemID]
    if not item then
        item = { itemID = itemID, name = name, purchaseQuantities = {}, quantitiesSeen = {}, crateScans = {} }
        byItemID[itemID] = item
        items[#items + 1] = item
    end
    if not item.quantitiesSeen[quantity] then
        item.quantitiesSeen[quantity] = true
        item.purchaseQuantities[#item.purchaseQuantities + 1] = quantity
    end
    local missing = MissingQuantity(itemID, quantity)
    if missing > 0 and missing < quantity and not item.quantitiesSeen[missing] then
        item.quantitiesSeen[missing] = true
        item.purchaseQuantities[#item.purchaseQuantities + 1] = missing
    end
    if crateScan and not crateScan.items[itemID] then
        crateScan.items[itemID] = true
        crateScan.remaining = crateScan.remaining + 1
        item.crateScans[#item.crateScans + 1] = crateScan
    end
end

function Auction:StartScan(crate)
    return self:StartPriceScan({ crate }, false)
end

function Auction:StartBatchScan()
    return self:StartPriceScan(WCH.Crates, true)
end

function Auction:StartWritScan(id, tier)
    local ids = {}
    local faction = UnitFactionGroup("player")
    for writID, writ in pairs(WCH.Writs) do
        if (not id or writID == id) and (not tier or writ.tier == tier or (tier == "My writs" and WCH:HasWrit(writID)))
            and (not writ.faction or writ.faction == faction or WCH:HasWrit(writID)) then
            ids[#ids + 1] = writID
        end
    end
    if #ids == 0 then return false end
    return self:StartPriceScan({}, not id, ids)
end

function Auction:StartPriceScan(crates, isBatch, writIDs)
    if self.purchaseFlow then
        WCH:Print(WCH:L("Finish or cancel the purchase sequence first."))
        return false
    end
    if self.isScanning then
        WCH:Print(WCH:L("A scan is already in progress."))
        return false
    end
    if not self:IsAuctionHouseOpen() then
        WCH:Print(WCH:L("Open the Auction House before scanning."))
        return false
    end
    if not self:IsAPIAvailable() then
        WCH:Print(WCH:L("The Auction House search API is unavailable in this client."))
        return false
    end
    if #crates == 0 and (not writIDs or #writIDs == 0) then
        WCH:Print(WCH:L("This crate has no reagent options to scan."))
        return false
    end

    local items, byItemID = {}, {}
    for _, crate in ipairs(crates) do
        if type(crate.recipes) ~= "table" or #crate.recipes == 0 then
            WCH:Print(WCH:L("This crate has no reagent options to scan."))
            return false
        end
        if type(crate.itemID) ~= "number" or crate.itemID <= 0 then
            WCH:Print(WCH:L("Missing crate Item ID; scan stopped."))
            return false
        end
        local crateScan = { crate = crate, remaining = 0, items = {} }
        AddScanItem(items, byItemID, crate.itemID, crate.name, 1, crateScan)
        for _, recipe in ipairs(crate.recipes) do
            if type(recipe.itemID) ~= "number" or recipe.itemID <= 0 then
                WCH:Print(WCH:L("Missing Item ID for %s; scan stopped.", recipe.name))
                return false
            end
            AddScanItem(items, byItemID, recipe.itemID, recipe.name, recipe.quantity or 1, crateScan)
        end
    end

    self.writOffer = nil
    if writIDs then
        for _, id in ipairs(writIDs) do
            local writ = WCH.Writs[id]
            AddScanItem(items, byItemID, id, writ.name, 1)
            AddScanItem(items, byItemID, writ.itemID, writ.name, writ.quantity)
        end
        self.writScan = {ids = writIDs, stock = {}, detailed = {}, trace = {}}
        self.writStatus = nil
    end
    self.batchScan = isBatch and { updated = 0, total = #crates } or nil
    self.batchStatus = nil
    local crate = not isBatch and crates[1] or nil

    self.generation = self.generation + 1
    self.isScanning = true
    self.currentCrate = crate
    if crate then self.purchaseNotices[crate.name] = nil end
    self.currentRecipeIndex = 1
    self.items = items
    self.results = {}
    self.offerResults = {}
    self.awaitingItemID = nil
    self.retryCount = 0
    self.throttleWaitStarted = nil

    local generation = self.generation
    if isBatch or writIDs then self:RefreshUI() end
    self:RefreshUI(WCH:Message("Preparing scan…"))
    if isBatch and C_AuctionHouse.SearchForItemKeys and C_AuctionHouse.GetBrowseResults then
        self:RequestBatchBrowse(generation)
        return true
    end
    -- Yield once so the status and disabled button paint before calling client AH APIs.
    C_Timer.After(0.1, function()
        if Auction.isScanning and Auction.generation == generation then
            Auction:RefreshUI(WCH:Message("Checking Auction House…"))
            local ok, err = pcall(Auction.RequestCurrentItem, Auction, generation)
            if not ok then
                WCH:Debug(WCH:L("Scan preparation failed: %s", tostring(err)))
                Auction:CancelScan(WCH:Message("Scan stopped while preparing. Check Lua errors."))
            end
        end
    end)
    return true
end

local BROWSE_GROUP_SIZE = 40

function Auction:RequestBatchBrowse(generation)
    local batch = self.batchScan
    if not batch or self.generation ~= generation then return end
    local first = self.currentRecipeIndex
    if first > #self.items then
        if batch.recheck and #batch.recheck > 0 then
            self.items = batch.recheck
            self.currentRecipeIndex = 1
            batch.recheck = nil
            self:RequestCurrentItem(generation)
        else
            self:FinishScan(generation)
        end
        return
    end

    local last = math.min(first + BROWSE_GROUP_SIZE - 1, #self.items)
    local request = { first = first, last = last, wanted = {}, prices = {} }
    batch.browse = request
    self:RefreshUI(WCH:Message("Checking prices in groups: %d–%d of %d", first, last, #self.items))

    local function Fallback()
        if self.batchScan ~= batch or batch.browse ~= request then return end
        batch.browse = nil
        if batch.recheck then
            for _, item in ipairs(batch.recheck) do self.items[#self.items+1] = item end
            batch.recheck = nil
        end
        self:RefreshUI(WCH:Message("Bulk search unavailable. Checking items individually…"))
        C_Timer.After(self.queryDelay, function() self:RequestCurrentItem(generation) end)
    end
    request.fallback = Fallback
    C_Timer.After(math.max(10, self.queryTimeout), Fallback)

    local function Send()
        if self.batchScan ~= batch or batch.browse ~= request then return end
        if C_AuctionHouse.IsThrottledMessageSystemReady
            and not C_AuctionHouse.IsThrottledMessageSystemReady() then
            C_Timer.After(0.5, Send)
            return
        end
        local ok = pcall(function()
            local keys = {}
            for index = first, last do
                local id = self.items[index].itemID
                keys[#keys + 1] = C_AuctionHouse.MakeItemKey(id)
                request.wanted[id] = true
            end
            request.sent = true
            C_AuctionHouse.SearchForItemKeys(keys, {
                { sortOrder = Enum.AuctionHouseSortOrder.Price, reverseSort = false },
            })
        end)
        if not ok then Fallback() end
    end
    C_Timer.After(self.queryDelay, Send)
end

function Auction:OnBatchBrowseResults(isUpdate)
    local batch = self.batchScan
    local request = batch and batch.browse
    if not request or not request.sent or (not request.receivedUpdate and not isUpdate) then return end

    local ok, rows = pcall(C_AuctionHouse.GetBrowseResults)
    if not ok or type(rows) ~= "table" then
        request.fallback()
        return
    end

    local found = {}
    if self.writScan then for id in pairs(request.wanted) do self.writScan.stock[id] = nil end end
    local hasUnrelatedRows = false
    for _, result in ipairs(rows) do
        local id = result.itemKey and result.itemKey.itemID
        if request.wanted[id] then
            found[id] = true
            if self.writScan and result.totalQuantity then
                self.writScan.stock[id] = (self.writScan.stock[id] or 0) + result.totalQuantity
            end
            local price = tonumber(result.minPrice)
            if price and price > 0 and (not request.prices[id] or price < request.prices[id]) then
                request.prices[id] = price
                self.browseKeys[id] = result.itemKey
            end
        else
            hasUnrelatedRows = true
        end
    end
    -- Browse events are shared with the native UI. Ignore nonempty, unrelated results.
    if #rows > 0 and not next(found) then return end
    request.receivedUpdate = true
    local hasFull = not hasUnrelatedRows
        and C_AuctionHouse.HasFullBrowseResults and C_AuctionHouse.HasFullBrowseResults()
    if not hasFull then
        for id in pairs(request.wanted) do
            if not request.prices[id] then return end
        end
    end

    for index = request.first, request.last do
        local item = self.items[index]
        local price = request.prices[item.itemID]
        if self.writScan and (not price or self.writScan.stock[item.itemID] == 0) then
            batch.recheck = batch.recheck or {}
            batch.recheck[#batch.recheck+1] = item
        else
            self:RecordScanResult(item, price)
        end
    end
    batch.browse = nil
    self.currentRecipeIndex = request.last + 1
    self:RequestBatchBrowse(self.generation)
end

local function GetBestRecipe(crate)
    local best, bestCost
    for _, recipe in ipairs(crate and crate.recipes or {}) do
        local offer = recipe.itemID and WCH:GetSavedPurchaseOffer(crate.name, recipe.itemID, recipe.quantity or 1)
        local cost = offer and tonumber(offer.totalPrice)
        if not cost and recipe.itemID then
            local unit = WCH:GetSavedPrice(crate.name, recipe.itemID)
            cost = unit and unit * (recipe.quantity or 1)
        end
        if cost and cost > 0 then
            if not bestCost or cost < bestCost then best, bestCost = recipe, cost end
        end
    end
    return best or (crate and #crate.recipes == 1 and crate.recipes[1])
end

function Auction:IsPurchaseScanFresh(crate)
    local scannedAt = crate and WCH:GetLastScanTime(crate.name)
    return self:HasCurrentSessionScan(crate) and time() - scannedAt < self.purchaseMaxAge, scannedAt
end

function Auction:HasCurrentSessionScan(crate)
    local scannedAt = crate and WCH:GetLastScanTime(crate.name)
    return scannedAt ~= nil and self.sessionScans[crate.name] == scannedAt
end

function Auction:GetBestPurchaseRecipe(crate)
    return GetBestRecipe(crate)
end

GetPurchaseOffer = function(itemID, wanted, resultType, resultKey)
    if resultType == "commodity" then
        local count = C_AuctionHouse.GetNumCommoditySearchResults(itemID) or 0
        local rows = {}
        for i = 1, count do
            local result = C_AuctionHouse.GetCommoditySearchResultInfo(itemID, i)
            if result and tonumber(result.unitPrice) and tonumber(result.quantity) then rows[#rows + 1] = result end
        end
        table.sort(rows, function(a, b) return a.unitPrice < b.unitPrice end)
        local remaining, maxUnitPrice, lotCost = wanted, 0, 0
        for _, row in ipairs(rows) do
            local take = math.min(remaining, row.quantity)
            maxUnitPrice = math.max(maxUnitPrice, row.unitPrice)
            lotCost = lotCost + take * row.unitPrice
            remaining = remaining - take
            if remaining <= 0 then break end
        end
        if remaining > 0 then return nil end
        return { kind = "commodity", unitPrice = maxUnitPrice, totalPrice = maxUnitPrice * wanted, lotCost = lotCost }
    end
    local key = resultKey or C_AuctionHouse.MakeItemKey(itemID)
    local exact = FindExactLotCombination(key, wanted)
    return exact and { kind = "item", lots = exact.lots, totalPrice = exact.cost } or nil
end

function Auction:GetPurchaseSteps(crate, id)
    local writ = id and WCH.Writs[id]
    if writ and WCH:IsWritCompleted(writ.questID) then return end
    local material = writ or GetBestRecipe(crate)
    if not material then return end
    local steps = {}
    local function append(itemID, required, name)
        local quantity = MissingQuantity(itemID, required)
        if quantity == 0 then return true end
        local offer
        if crate then
            offer = WCH:GetSavedPurchaseOffer(crate.name, itemID, quantity)
        else
            local offers = self.writOffer.offers[itemID]
            offer = offers and offers[quantity]
        end
        if not offer then return false end
        steps[#steps + 1] = {itemID=itemID, required=required, quantity=quantity,
            name=WCH:GetLocalizedItemName(itemID, name), offer=offer}
        return true
    end
    if not (writ and WCH:HasWrit(id)) and not append(id or crate.itemID, 1, crate and WCH:L(crate.name)) then return end
    if append(material.itemID, material.quantity or 1, material.name) and #steps > 0 then return steps end
end

function Auction:StartPurchaseSequence(crate)
    if self.isScanning or self.purchaseFlow then return false end
    if not self:IsAuctionHouseOpen() then
        WCH:Print(WCH:L("Open the Auction House before buying.")); return false
    end
    if not self:IsAPIAvailable() then
        WCH:Print(WCH:L("The Auction House search API is unavailable in this client.")); return false
    end
    local fresh = self:IsPurchaseScanFresh(crate)
    if not fresh then
        self:RefreshUI(WCH:Message("Scan is stale; scan again before buying."))
        return false
    end
    local steps = self:GetPurchaseSteps(crate)
    if not steps then
        self:RefreshUI(WCH:Message("Scan did not find exact purchase quantities; scan prices again."))
        return false
    end
    self.purchaseFlow = {
        crate = crate,
        steps = steps,
        stepIndex = 1,
        phase = "offer",
    }
    self.purchaseNotices[crate.name] = nil
    self.purchaseFlow.step = self.purchaseFlow.steps[1]
    self.purchaseFlow.offer = self.purchaseFlow.step.offer
    self.purchaseFlow.lotIndex = 1
    self:RefreshUI(WCH:Message("Purchase data ready. Confirm each purchase in the Auction House."))
    return true
end

FindExactLotCombination = function(itemKey, wanted)
    local n = C_AuctionHouse.GetNumItemSearchResults(itemKey) or 0
    local dp = { [0] = { cost = 0, lots = {} } }
    for index = 1, n do
        local lot = C_AuctionHouse.GetItemSearchResultInfo(itemKey, index)
        local qty, cost = lot and tonumber(lot.quantity or 1), lot and tonumber(lot.buyoutAmount)
        if lot and lot.auctionID and qty and qty > 0 and cost and cost > 0 then
            -- Item searches group equal-price auctions. The returned auctionID
            -- buys one item; quantity is the supply at this price.
            if wanted == 1 then qty = 1 end
            for have = wanted, qty, -1 do
                local prev = dp[have - qty]
                if prev then
                    local total = prev.cost + cost
                    if not dp[have] or total < dp[have].cost then
                        local lots = {}
                        for _, savedLot in ipairs(prev.lots) do lots[#lots + 1] = savedLot end
                        lots[#lots + 1] = { auctionID = lot.auctionID, buyoutAmount = cost }
                        dp[have] = { cost = total, lots = lots }
                    end
                end
            end
        end
    end
    return dp[wanted]
end

function Auction:CanBuyWrit(id)
    local offer = self.writOffer
    return offer and offer.id == id and GetTime() < offer.expires and self:GetPurchaseSteps(nil, id) ~= nil
end

function Auction:BuyWrit(id)
    if not self:IsAuctionHouseOpen() or self.isScanning then return false end
    if self.purchaseFlow then
        if self.purchaseFlow.writID ~= id then return false end
    else
        if not self:CanBuyWrit(id) then return false end
        local cached = self.writOffer
        local steps = self:GetPurchaseSteps(nil, id)
        self.writOffer = nil
        self.purchaseFlow = {writID=id, steps=steps, step=steps[1], stepIndex=1,
            phase="offer", offer=steps[1].offer, offerExpiresAt=cached.expires, lotIndex=1}
    end
    return self:ConfirmPurchaseStep()
end

local function InvalidateFlowOffers(flow)
    if flow.crate then WCH:InvalidatePurchaseOffers(flow.crate.name) end
end

local movedBuyDialog

local function RestoreBuyDialog(dialog)
    local saved = movedBuyDialog
    if not saved or saved.dialog ~= dialog then return end
    movedBuyDialog = nil
    dialog:ClearAllPoints()
    for _, point in ipairs(saved.points) do dialog:SetPoint(unpack(point, 1, 5)) end
    dialog:SetFrameStrata(saved.strata)
    dialog:SetFrameLevel(saved.level)
end

local function PositionBuyDialog(dialog)
    if not dialog or not dialog:IsShown() or movedBuyDialog then return end
    local saved = {dialog=dialog, points={}, strata=dialog:GetFrameStrata(), level=dialog:GetFrameLevel()}
    for i = 1, dialog:GetNumPoints() do saved.points[i] = {dialog:GetPoint(i)} end
    if not dialog.CrateScoutRestoreHook then
        dialog:HookScript("OnHide", RestoreBuyDialog)
        dialog.CrateScoutRestoreHook = true
    end
    movedBuyDialog = saved
    dialog:ClearAllPoints()
    dialog:SetPoint("TOP", UIParent, "TOP", 0, -64)
    dialog:SetFrameStrata("FULLSCREEN_DIALOG")
end

function Auction:ConfirmPurchaseStep(crate)
    local flow = self.purchaseFlow
    if not flow then
        crate = crate or (WCH.Interface and WCH.Interface.SelectedCrate)
        if not self:StartPurchaseSequence(crate) then return false end
        flow = self.purchaseFlow
    end
    if crate and flow.crate ~= crate then return false end
    if flow.phase ~= "offer" then return false end
    if (flow.stepIndex == 1 and flow.crate and not self:IsPurchaseScanFresh(flow.crate))
        or (flow.offerExpiresAt and GetTime() >= flow.offerExpiresAt) then
        local message = flow.stepIndex == 1 and "Scan is stale; scan again before buying."
            or "Crate purchased. The reagent offer expired."
        return self:CancelPurchase(WCH:Message(message))
    end
    if not self:IsAuctionHouseOpen() then
        self:CancelPurchase(WCH:Message("Open the Auction House before buying."))
        return false
    end
    local step, offer = flow.step, flow.offer
    if MissingQuantity(step.itemID, step.required) ~= step.quantity
        or (flow.writID and (WCH:IsWritCompleted(WCH.Writs[flow.writID].questID)
            or (step.itemID == flow.writID and WCH:HasWrit(flow.writID)))) then
        return self:CancelPurchase(WCH:Message("Scan is stale; scan again before buying."))
    end
    flow.phase = "confirming"
    if offer.kind == "commodity" then
        local frame = AuctionHouseFrame
        if not (frame and frame.StartCommoditiesPurchase) then
            return self:CancelPurchase(WCH:Message("The Auction House purchase window is unavailable."))
        end
        local ok = pcall(frame.StartCommoditiesPurchase, frame, step.itemID, step.quantity, offer.unitPrice, offer.totalPrice)
        if ok then PositionBuyDialog(frame.BuyDialog) end
        if not ok then
            InvalidateFlowOffers(flow)
            return self:CancelPurchase(WCH:Message("Auction offer expired; scan prices again."))
        end
    else
        local lot = offer.lots[flow.lotIndex]
        local frame = AuctionHouseFrame
        if not (frame and frame.StartItemBuyout and lot and lot.auctionID and lot.buyoutAmount) then
            return self:CancelPurchase(WCH:Message("The Auction House purchase window is unavailable."))
        end
        flow.awaitingAuctionID = lot.auctionID
        local ok = pcall(frame.StartItemBuyout, frame, lot.auctionID, lot.buyoutAmount)
        if not ok then
            InvalidateFlowOffers(flow)
            return self:CancelPurchase(WCH:Message("Auction offer expired; scan prices again."))
        end
    end
    if self.purchaseFlow ~= flow or flow.phase ~= "confirming" then return true end
    local lotIndex = flow.lotIndex
    C_Timer.After(self.purchaseConfirmationTimeout, function()
        if Auction.purchaseFlow == flow and flow.phase == "confirming"
            and flow.step == step and flow.lotIndex == lotIndex then
            InvalidateFlowOffers(flow)
            Auction:CancelPurchase(WCH:Message("Purchase confirmation was not received. Check the auction before trying again."))
        end
    end)
    self:RefreshUI(WCH:Message("Confirm the purchase in the Auction House."))
    return true
end

function Auction:PrepareReagentPurchase(flow)
    flow.phase = "searching"
    flow.stepIndex = 2
    flow.step = flow.steps[2]
    flow.offer = nil
    flow.lotIndex = 1
    flow.awaitingAuctionID = nil
    self:RefreshUI(WCH:Message("Crate purchased. Looking up reagent lots…"))
    local function Search()
        if Auction.purchaseFlow ~= flow or flow.phase ~= "searching" then return end
        if C_AuctionHouse.IsThrottledMessageSystemReady
            and not C_AuctionHouse.IsThrottledMessageSystemReady() then
            C_Timer.After(Auction.queryDelay, Search)
            return
        end
        local ok = pcall(function()
            local key = self.browseKeys[flow.step.itemID] or C_AuctionHouse.MakeItemKey(flow.step.itemID)
            flow.searchSent = true
            C_AuctionHouse.SendSearchQuery(key,
                {{ sortOrder = Enum.AuctionHouseSortOrder.Price, reverseSort = false }}, false)
        end)
        if not ok then Auction:CancelPurchase(WCH:Message("Crate purchased. Could not refresh reagent lots.")) end
    end
    C_Timer.After(self.queryDelay, Search)
    C_Timer.After(self.queryTimeout, function()
        if Auction.purchaseFlow == flow and flow.phase == "searching" then
            Auction:CancelPurchase(WCH:Message("Crate purchased. Could not refresh reagent lots."))
        end
    end)
end

function Auction:OnPurchaseSucceeded(auctionID, isCommodity)
    local flow = self.purchaseFlow
    if not flow or flow.phase ~= "confirming" then return end
    if (flow.offer.kind == "commodity") ~= isCommodity then return end
    if flow.offer.kind == "item" then
        if not auctionID or tonumber(auctionID) ~= tonumber(flow.awaitingAuctionID) then return end
        flow.lotIndex = flow.lotIndex + 1
        if flow.lotIndex <= #flow.offer.lots then
            if flow.stepIndex > 1 and GetTime() >= flow.offerExpiresAt then
                return self:CancelPurchase(WCH:Message("Some reagents were purchased. The remaining offers expired."))
            end
            flow.phase = "offer"
            flow.awaitingAuctionID = nil
            self:RefreshUI(WCH:Message("Next lot for %s is ready. Confirm each lot in the Auction House.", WCH:ColorItemName(flow.step.itemID, flow.step.name)))
            return
        end
    end
    InvalidateFlowOffers(flow)
    if flow.steps[flow.stepIndex + 1] then
        self:PrepareReagentPurchase(flow)
        return
    end
    self:CancelPurchase(WCH:Message("Purchase sequence complete."))
end

function Auction:CancelPurchase(message)
    local flow = self.purchaseFlow
    if not flow then return end
    message = message or WCH:Message("Purchase sequence cancelled.")
    message = WritPurchaseMessage(flow, message)
    if flow.writID then self.writStatus = message else self.purchaseNotices[flow.crate.name] = message end
    self.purchaseFlow = nil
    self:RefreshUI(message)
    return false
end

function Auction:RequestCurrentItem(generation)
    if not self.isScanning or generation ~= self.generation then
        return
    end

    if not self:IsAuctionHouseOpen() then
        self:CancelScan(WCH:Message("Auction House closed; scan cancelled."))
        return
    end

    local item = self.items[self.currentRecipeIndex]
    if not item then
        self:FinishScan(generation)
        return
    end

    self:RefreshUI(WCH:Message(
        "Checking Auction House %d/%d: %s",
        self.currentRecipeIndex,
        #self.items,
        GetItemDisplayName(item)
    ))

    local canSend = true
    if C_AuctionHouse.IsThrottledMessageSystemReady then
        local ok, ready = pcall(C_AuctionHouse.IsThrottledMessageSystemReady)
        canSend = ok and ready ~= false
    end

    if not canSend then
        if self.batchScan then
            self.throttleWaitStarted = self.throttleWaitStarted or GetTime()
            if GetTime() - self.throttleWaitStarted >= 20 then
                self:CancelScan(WCH:Message("Auction House did not become ready."))
                return
            end
        end
        self:RefreshUI(WCH:Message(
            "Waiting for Auction House… (%d/%d)",
            self.currentRecipeIndex,
            #self.items
        ))
        C_Timer.After(0.5, function()
            Auction:RequestCurrentItem(generation)
        end)
        return
    end
    self.throttleWaitStarted = nil

    self:RefreshUI(WCH:Message(
        "Preparing query %d/%d: %s",
        self.currentRecipeIndex,
        #self.items,
        GetItemDisplayName(item)
    ))

    local ok, itemKey = pcall(function() return self.browseKeys[item.itemID] or C_AuctionHouse.MakeItemKey(item.itemID) end)
    if not ok or not itemKey then
        self:CompleteCurrentItem(nil, generation)
        return
    end

    item.requestingMore = false
    self.awaitingItemID = item.itemID
    self:RefreshUI(WCH:Message(
        "Scanning %d/%d: %s",
        self.currentRecipeIndex,
        #self.items,
        GetItemDisplayName(item)
    ))

    C_Timer.After(self.queryTimeout, function()
        if not Auction.isScanning
            or Auction.generation ~= generation
            or Auction.awaitingItemID ~= item.itemID then
            return
        end

        if Auction.retryCount < Auction.retryLimit then
            Auction.retryCount = Auction.retryCount + 1
            Auction.awaitingItemID = nil
            Auction:RefreshUI(WCH:Message(
                "No response; retrying %d/%d: %s",
                Auction.currentRecipeIndex,
                #Auction.items,
                GetItemDisplayName(item)
            ))
            Auction:RequestCurrentItem(generation)
        else
            Auction:CompleteCurrentItem(nil, generation)
        end
    end)

    local sent, err = pcall(
        C_AuctionHouse.SendSearchQuery,
        itemKey,
        {{ sortOrder = Enum.AuctionHouseSortOrder.Price, reverseSort = false }},
        false
    )

    if not sent then
        WCH:Debug(WCH:L("Auction query failed: %s", tostring(err)))
        self.awaitingItemID = nil
        self:CompleteCurrentItem(nil, generation)
    end
end

function Auction:FindCommodityPrice(itemID)
    local count = C_AuctionHouse.GetNumCommoditySearchResults(itemID) or 0
    local minimum

    for index = 1, count do
        local result = C_AuctionHouse.GetCommoditySearchResultInfo(itemID, index)
        local price = result and tonumber(result.unitPrice)
        if price and price > 0 and (not minimum or price < minimum) then
            minimum = price
        end
    end

    return minimum
end

function Auction:FindItemPrice(itemID, resultKey)
    local itemKey = resultKey or C_AuctionHouse.MakeItemKey(itemID)
    if not itemKey then
        return nil
    end

    local count = C_AuctionHouse.GetNumItemSearchResults(itemKey) or 0
    local minimum

    for index = 1, count do
        local result = C_AuctionHouse.GetItemSearchResultInfo(itemKey, index)
        local price = result and tonumber(result.buyoutAmount)
        if price and price > 0 and (not minimum or price < minimum) then
            minimum = price
        end
    end

    return minimum
end

function Auction:OnSearchResults(itemID, resultType, resultKey)
    local flow = self.purchaseFlow
    if flow and flow.phase == "searching" and flow.searchSent and itemID == flow.step.itemID then
        local ok, offer = pcall(GetPurchaseOffer, itemID, flow.step.quantity, resultType, resultKey)
        if not ok or not offer then
            return self:CancelPurchase(WCH:Message("Crate purchased. No reagent lots for the required quantity."))
        end
        flow.offer = offer
        flow.phase = "offer"
        flow.offerExpiresAt = GetTime() + self.purchaseMaxAge
        C_Timer.After(self.purchaseMaxAge, function()
            if Auction.purchaseFlow == flow and flow.phase == "offer" then
                Auction:CancelPurchase(WCH:Message("Crate purchased. The reagent offer expired."))
            end
        end)
        self:RefreshUI(WCH:Message("Crate purchased. Click Buy to confirm the reagents."))
        return
    end
    if not self.isScanning or not itemID or itemID ~= self.awaitingItemID then
        return
    end

    local item = self.items[self.currentRecipeIndex]
    local trace
    if self.writScan and not self.batchScan then
        local commodity = resultType == "commodity"
        local key = commodity and itemID or resultKey
        local getCount = commodity and C_AuctionHouse.GetNumCommoditySearchResults or C_AuctionHouse.GetNumItemSearchResults
        local getRow = commodity and C_AuctionHouse.GetCommoditySearchResultInfo or C_AuctionHouse.GetItemSearchResultInfo
        trace = {kind=resultType, key=key, attempt=self.retryCount+1, wanted=item.purchaseQuantities[1], rows=0, buyouts=0, samples={}}
        self.writScan.trace[itemID] = trace
        local captured, err = pcall(function()
            trace.rows = getCount(key) or 0
            for i=1,trace.rows do
                local lot = getRow(key,i)
                if lot then
                    local price = tonumber(lot.buyoutAmount or lot.unitPrice)
                    if price and price>0 then trace.buyouts = trace.buyouts+1 end
                    if i<=5 then
                        trace.samples[i]={id=lot.auctionID,qty=lot.quantity,buyout=lot.buyoutAmount,unit=lot.unitPrice,bid=lot.minBid,owners=lot.totalNumberOfOwners}
                    end
                end
            end
        end)
        if not captured then trace.error=tostring(err) end
    end
    if self.writScan and not self.batchScan then
        local commodity = resultType == "commodity"
        local full, more, key
        if commodity then
            full, more, key = C_AuctionHouse.HasFullCommoditySearchResults, C_AuctionHouse.RequestMoreCommoditySearchResults, itemID
        else
            full, more, key = C_AuctionHouse.HasFullItemSearchResults, C_AuctionHouse.RequestMoreItemSearchResults, resultKey
        end
        if full and key and not full(key) then
            if more and not item.requestingMore then
                item.requestingMore = true
                more(key)
            end
            return
        end
    end
    local ok, price = pcall(function()
        if resultType == "commodity" then
            return Auction:FindCommodityPrice(itemID)
        end
        return Auction:FindItemPrice(itemID, resultKey)
    end)

    if not ok then
        WCH:Debug(WCH:L("Could not read auction results: %s", tostring(price)))
        price = nil
    end

    local offers = {}
    if item and item.purchaseQuantities then
        for _, quantity in ipairs(item.purchaseQuantities) do
            local offerOK, offer = pcall(GetPurchaseOffer, itemID, quantity, resultType, resultKey)
            if trace then
                trace.matched = offerOK and offer ~= nil
                if not offerOK then trace.error=tostring(offer) end
            end
            if not offerOK then
                WCH:Debug(WCH:L("Could not read auction results: %s", tostring(offer)))
                if self.writScan and not self.batchScan then return end
            elseif offer then
                offers[quantity] = offer
            end
        end
    end
    if self.writScan and not self.batchScan and not next(offers) then
        -- An empty first update can precede the actual lots. Let the query timer retry it.
        if not ok or self.retryCount < self.retryLimit then return end
    end
    self:CompleteCurrentItem(price, self.generation, offers)
end

function Auction:RecordScanResult(item, price, offers)
    if item and price and price > 0 then
        self.results[item.itemID] = price
    end
    if item and offers and next(offers) then
        self.offerResults[item.itemID] = offers
    end
    if self.writScan then
        self.writScan.detailed[item.itemID] = offers ~= nil
        return
    end
    if item and self.batchScan then
        for _, crateScan in ipairs(item.crateScans) do
            crateScan.remaining = crateScan.remaining - 1
            if crateScan.remaining == 0 then
                local cratePrices, crateOffers = {}, {}
                for itemID in pairs(crateScan.items) do
                    cratePrices[itemID] = self.results[itemID]
                    crateOffers[itemID] = self.offerResults[itemID]
                end
                local name = crateScan.crate.name
                if next(cratePrices) and WCH:SaveCrateScan(name, cratePrices, crateOffers) then
                    self.batchScan.updated = self.batchScan.updated + 1
                    self.sessionScans[name] = nil
                    self.purchaseNotices[name] = nil
                end
            end
        end
    end
end

function Auction:CompleteCurrentItem(price, generation, offers)
    if not self.isScanning or generation ~= self.generation then return end
    self:RecordScanResult(self.items[self.currentRecipeIndex], price, offers)

    self.awaitingItemID = nil
    self.retryCount = 0
    self.currentRecipeIndex = self.currentRecipeIndex + 1

    local delay = self.batchScan and math.max(0.5, self.queryDelay) or self.queryDelay
    C_Timer.After(delay, function()
        Auction:RequestCurrentItem(generation)
    end)
end

function Auction:FinishScan(generation)
    if not self.isScanning or generation ~= self.generation then
        return
    end

    if self.writScan then
        local scan = self.writScan
        local saved = WCH.DB.writPrices or {}
        WCH.DB.writPrices = saved
        local function cost(id, qty)
            if scan.detailed[id] then
                local offer = self.offerResults[id] and self.offerResults[id][qty]
                return offer and (offer.lotCost or offer.totalPrice)
            end
            if scan.stock[id] and scan.stock[id] < qty then return nil end
            return self.results[id] and self.results[id] * qty
        end
        for _, id in ipairs(scan.ids) do
            local w = WCH.Writs[id]
            local scroll, goods = cost(id, 1), cost(w.itemID, w.quantity)
            local exact = scan.detailed[id] and scan.detailed[w.itemID] and scroll and goods
            local missing = not self.batchScan and (not scroll or not goods)
            if missing then
                WCH.DB.writScanDiagnostics = WCH.DB.writScanDiagnostics or {}
                WCH.DB.writScanDiagnostics[id] = {time=time(),scroll=scan.trace[id] or "no result event",
                    goods=scan.trace[w.itemID] or "no result event"}
            end
            local previous = saved[id]
            if missing and previous then
                scroll = scroll or previous.scroll
                goods = goods or previous.goods
            end
            saved[id] = {scroll=scroll, goods=goods, exact=not not exact, missingLots=missing and scan.detailed[id] and scan.detailed[w.itemID],
                unconfirmed=missing and (not scan.detailed[id] or not scan.detailed[w.itemID]), scannedAt=time()}
        end
        if #scan.ids == 1 then
            local id = scan.ids[1]
            if not self.batchScan then
                local cached = {id=id, offers=self.offerResults, expires=GetTime()+self.purchaseMaxAge}
                self.writOffer = cached
                C_Timer.After(self.purchaseMaxAge, function()
                    if Auction.writOffer == cached then
                        Auction.writOffer = nil
                        Auction:RefreshUI()
                    end
                end)
            end
        end
        self.isScanning, self.writScan, self.batchScan = false, nil, nil
        self.items, self.results, self.offerResults = {}, {}, {}
        self.awaitingItemID = nil
        self.writStatus = WCH:Message("Orders checked: %d", #scan.ids)
        self:RefreshUI(nil, true)
        return
    end
    local crate = self.currentCrate
    local saved = crate and WCH:SaveCrateScan(crate.name, self.results, self.offerResults)
    local totalItems = #self.items
    local resultCount = 0
    for _ in pairs(self.results) do
        resultCount = resultCount + 1
    end

    self.isScanning = false
    self.currentCrate = nil
    self.awaitingItemID = nil
    self.items = {}
    self.offerResults = {}

    local batch = self.batchScan
    if batch then
        self.batchScan = nil
        self.batchStatus = WCH:Message("%s\nUpdated crates: %d/%d.", WCH:Message("Scan all complete."), batch.updated, batch.total)
        WCH:Print((WCH:FormatMessage(self.batchStatus):gsub("\n", " ")))
        self:RefreshUI(nil, batch.updated > 0)
        return
    end

    local status
    if saved then
        status = WCH:Message("Scan complete: prices found for %d/%d items.", resultCount, totalItems)
    else
        status = WCH:Message("Scan complete; no auction prices were found.")
    end

    WCH:Print(status)
    if saved and crate then
        self.sessionScans[crate.name] = WCH:GetLastScanTime(crate.name)
    end
    self:RefreshUI(status, saved)
    if saved then
        local scannedAt = WCH:GetLastScanTime(crate.name)
        C_Timer.After(self.purchaseMaxAge, function()
            if WCH:GetLastScanTime(crate.name) == scannedAt then
                local remaining = Auction.purchaseMaxAge - (time() - scannedAt)
                if remaining > 0 then
                    C_Timer.After(remaining, function()
                        if WCH:GetLastScanTime(crate.name) == scannedAt then
                            Auction:RefreshUI()
                        end
                    end)
                else
                    Auction:RefreshUI()
                end
            end
        end)
    end
end

function Auction:CancelScan(message)
    if not self.isScanning then
        return
    end

    local writScan = self.writScan
    self.writScan = nil
    local batch = self.batchScan
    self.batchScan = nil
    self.generation = self.generation + 1
    self.isScanning = false
    self.currentCrate = nil
    self.awaitingItemID = nil
    self.items = {}
    self.results = {}
    self.offerResults = {}
    self.currentRecipeIndex = 1
    self.retryCount = 0

    message = message or WCH:Message("Scan cancelled.")
    if writScan then
        self.writStatus = message
    elseif batch then
        self.batchStatus = WCH:Message("%s\nUpdated crates: %d/%d.", message, batch.updated, batch.total)
        message = self.batchStatus
    end
    WCH:Print((WCH:FormatMessage(message):gsub("\n", " ")))
    self:RefreshUI(not writScan and message or nil, not writScan and batch and batch.updated > 0)
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("AUCTION_HOUSE_SHOW")
eventFrame:RegisterEvent("AUCTION_HOUSE_CLOSED")
eventFrame:RegisterEvent("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED")
eventFrame:RegisterEvent("AUCTION_HOUSE_BROWSE_RESULTS_ADDED")
eventFrame:RegisterEvent("ITEM_SEARCH_RESULTS_UPDATED")
eventFrame:RegisterEvent("COMMODITY_SEARCH_RESULTS_UPDATED")
for _, event in ipairs({"ITEM_SEARCH_RESULTS_ADDED", "COMMODITY_SEARCH_RESULTS_ADDED"}) do
    if not C_EventUtils or not C_EventUtils.IsEventValid or C_EventUtils.IsEventValid(event) then
        pcall(eventFrame.RegisterEvent, eventFrame, event)
    end
end
eventFrame:RegisterEvent("AUCTION_HOUSE_PURCHASE_COMPLETED")
eventFrame:RegisterEvent("AUCTION_HOUSE_SHOW_FORMATTED_NOTIFICATION")
eventFrame:RegisterEvent("COMMODITY_PURCHASE_SUCCEEDED")
eventFrame:RegisterEvent("COMMODITY_PURCHASE_FAILED")
eventFrame:RegisterEvent("AUCTION_HOUSE_SHOW_ERROR")

eventFrame:SetScript("OnEvent", function(_, event, argument, notificationText, auctionID)
    if event == "AUCTION_HOUSE_SHOW" then
        Auction.auctionHouseOpen = true
        if WCH.Interface and WCH.Interface.OnAuctionHouseShown then
            WCH.Interface:OnAuctionHouseShown()
        end
    elseif event == "AUCTION_HOUSE_CLOSED" then
        Auction.browseKeys = {}
        Auction.writOffer = nil
        Auction.auctionHouseOpen = false
        Auction:CancelScan(WCH:Message("Auction House closed; scan cancelled."))
        Auction:CancelPurchase(WCH:Message("Auction House closed; purchase sequence cancelled."))
        if WCH.Interface and WCH.Interface.Hide then
            WCH.Interface:Hide()
        end
    elseif event == "AUCTION_HOUSE_BROWSE_RESULTS_UPDATED" then
        Auction:OnBatchBrowseResults(true)
    elseif event == "AUCTION_HOUSE_BROWSE_RESULTS_ADDED" then
        Auction:OnBatchBrowseResults(false)
    elseif event == "ITEM_SEARCH_RESULTS_UPDATED" or event == "ITEM_SEARCH_RESULTS_ADDED" then
        if Auction.items and Auction.items[Auction.currentRecipeIndex] and event == "ITEM_SEARCH_RESULTS_ADDED" then Auction.items[Auction.currentRecipeIndex].requestingMore = false end
        local itemID = argument and argument.itemID
        Auction:OnSearchResults(itemID, "item", argument)
    elseif event == "COMMODITY_SEARCH_RESULTS_UPDATED" or event == "COMMODITY_SEARCH_RESULTS_ADDED" then
        if Auction.items and Auction.items[Auction.currentRecipeIndex] and event == "COMMODITY_SEARCH_RESULTS_ADDED" then Auction.items[Auction.currentRecipeIndex].requestingMore = false end
        Auction:OnSearchResults(argument, "commodity")
    elseif event == "AUCTION_HOUSE_PURCHASE_COMPLETED" then
        Auction:OnPurchaseSucceeded(argument, false)
    elseif event == "AUCTION_HOUSE_SHOW_FORMATTED_NOTIFICATION" then
        if Enum.AuctionHouseNotification and argument == Enum.AuctionHouseNotification.AuctionWon then
            Auction:OnPurchaseSucceeded(auctionID, false)
        end
    elseif event == "COMMODITY_PURCHASE_SUCCEEDED" then
        Auction:OnPurchaseSucceeded(nil, true)
    elseif event == "COMMODITY_PURCHASE_FAILED" or event == "AUCTION_HOUSE_SHOW_ERROR" then
        local flow = Auction.purchaseFlow
        if flow and flow.phase == "confirming" then
            InvalidateFlowOffers(flow)
            Auction:CancelPurchase(WCH:Message("Auction offer expired; scan prices again."))
        end
    end
end)
