-- Adapted from 4EVR Simple Inventory 1.0.2 by 4EVR.
local ADDON, A = ...
local db, player, playerKey
local bankOpen, pending = false, false
local mailOpen, mailReady = false, false
local frame = CreateFrame("Frame")
local seen = setmetatable({}, {__mode = "k"})
local hooked = setmetatable({}, {__mode = "k"})

local function Public(value)
    return not (issecretvalue and issecretvalue(value))
end

local function Add(counts, id, count)
    if not Public(id) or not Public(count) then return false end
    if type(id) == "number" and id > 0 and type(count) == "number" and count > 0 then
        counts[id] = (counts[id] or 0) + count
        return true
    end
    return false
end

local function ReadBag(bag, counts, links)
    local size = C_Container.GetContainerNumSlots(bag)
    if not Public(size) or type(size) ~= "number" then return false end
    for slot = 1, size do
        local info = C_Container.GetContainerItemInfo(bag, slot)
        if info then
            if not Add(counts, info.itemID, info.stackCount) then return false end
            if not Public(info.hyperlink) or not info.itemID then return false end
            local link = info.hyperlink or ("item:" .. info.itemID)
            links[link] = (links[link] or 0) + info.stackCount
        end
    end
    return true
end

local function ScanBags()
    local counts, links = {}, {}
    for bag = 0, (NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 5) do
        if not ReadBag(bag, counts, links) then return end
    end
    local keyring = Enum and Enum.BagIndex and Enum.BagIndex.Keyring
    if keyring and not ReadBag(keyring, counts, links) then return end
    player.bags, player.bagsLinks = counts, links
    player.bagsSeen = time()
end

local function ScanEquipment()
    local counts, links = {}, {}
    for slot = 1, (INVSLOT_LAST_EQUIPPED or 19) do
        local id = GetInventoryItemID("player", slot)
        if not Public(id) then return end
        if id then
            if not Add(counts, id, GetInventoryItemCount("player", slot) or 1) then return end
            local link = GetInventoryItemLink("player", slot)
            if not Public(link) or not link then return end
            links[link] = (links[link] or 0) + 1
        end
    end
    player.equipped, player.equippedLinks = counts, links
end

local function ScanBank()
    if not bankOpen then return end
    local bankType = Enum.BankType.Character
    if C_Bank.CanViewBank and not C_Bank.CanViewBank(bankType) then return end
    local tabs = C_Bank.FetchPurchasedBankTabData(bankType)
    if type(tabs) ~= "table" or not next(tabs) then return end
    local counts, links = {}, {}
    for _, tab in pairs(tabs) do
        if not Public(tab.ID) or type(tab.ID) ~= "number" then return end
        if C_Container.GetContainerNumSlots(tab.ID) == 0 or not ReadBag(tab.ID, counts, links) then return end
    end
    player.bank, player.bankLinks = counts, links
    player.bankSeen = time()
end

local function ScanMail()
    if not player or not mailOpen or not mailReady then return end
    local loaded, total = GetInboxNumItems()
    if not Public(loaded) or not Public(total) or type(loaded) ~= "number" then return end
    if loaded == 0 and total and total > 0 then return end
    local counts = {}
    for index = 1, loaded do
        local _, _, _, _, _, _, _, expected = GetInboxHeaderInfo(index)
        if not Public(expected) then return end
        local found = 0
        for attachment = 1, (ATTACHMENTS_MAX_RECEIVE or 16) do
            local _, id, _, count, _, _, currency = GetInboxItem(index, attachment)
            if not Public(id) or not Public(count) or not Public(currency) then return end
            if id then
                found = found + 1
                if not currency then
                    if type(id) ~= "number" or type(count) ~= "number" or count <= 0 then return end
                    Add(counts, id, count)
                end
            end
        end
        -- Keep the previous snapshot if attachment details are still loading.
        if expected and found < expected then return end
    end
    player.mail = counts
    player.mailSeen = time()
    player.mailPartial = total and loaded < total or false
end

local function Refresh()
    pending = false
    if not player or not ForeverDB_Config or ForeverDB_Config.trackInventory == false then return end
    local slots = C_Container.GetContainerNumSlots(0)
    if not Public(slots) or type(slots) ~= "number" or slots <= 0 then return end
    local profile=A.EPProfile and A.EPProfile()
    if profile and profile.class==player.class then player.lastSpec=profile.spec end
    ScanBags()
    ScanEquipment()
    ScanBank()
    ScanMail()
    if A.ResetOwnedScores then A.ResetOwnedScores() end
end

local function QueueRefresh()
    if pending or not player then return end
    pending = true
    C_Timer.After(0.15, Refresh)
end

local function Initialize()
    F1Forever_Inventory = F1Forever_Inventory or FourEVRInventoryDB or {version = 1, characters = {}}
    db = F1Forever_Inventory
    db.characters = db.characters or {}
    local first, surname = UnitFullName("player")
    if not first then return end
    -- Forever returns a surname, not a realm, as the second name component.
    local name = first .. (surname and surname ~= "" and (" " .. surname) or "")
    playerKey = name .. "@forever"
    player = db.characters[playerKey] or {bags = {}, bank = {}, equipped = {}}
    db.characters[playerKey] = player
    player.name, player.realm = name, "forever"
    player.class = select(2, UnitClass("player"))
    player.level = UnitLevel and UnitLevel("player") or player.level
end

local function AddTooltip(tip, data)
    if not db or not ForeverDB_Config or ForeverDB_Config.trackInventory == false or ForeverDB_Config.inventoryCounts == false or (tip.IsForbidden and tip:IsForbidden()) then return end
    local id = data and data.id
    if not Public(id) then return end
    if type(id) ~= "number" then
        local _, link
        if tip.GetItem then _, link = tip:GetItem()
        elseif TooltipUtil and TooltipUtil.GetDisplayedItem then _, link = TooltipUtil.GetDisplayedItem(tip) end
        if not Public(link) or type(link) ~= "string" then return end
        id = tonumber(link:match("item:(%d+)"))
    end
    if not id or seen[tip] == id then return end
    if not hooked[tip] then
        tip:HookScript("OnTooltipCleared", function(self) seen[self] = nil end)
        hooked[tip] = true
    end
    local rows, total = {}, 0
    for key, character in pairs(db.characters) do
        local bags = character.bags and character.bags[id] or 0
        local bank = character.bank and character.bank[id] or 0
        local equipped = character.equipped and character.equipped[id] or 0
        local mail = character.mail and character.mail[id] or 0
        local sum = bags + bank + equipped + mail
        if sum > 0 then
            local parts = {}
            if bags > 0 then parts[#parts + 1] = "Bags " .. bags end
            if bank > 0 then parts[#parts + 1] = "Bank " .. bank end
            if equipped > 0 then parts[#parts + 1] = "Equipped " .. equipped end
            if mail > 0 then parts[#parts + 1] = (character.mailPartial and "Mail* " or "Mail ") .. mail end
            rows[#rows + 1] = {key = key, character = character, text = table.concat(parts, "  |  ")}
            total = total + sum
        end
    end
    if #rows == 0 then return end
    table.sort(rows, function(a, b)
        if a.key == playerKey then return b.key ~= playerKey end
        if b.key == playerKey then return false end
        return a.key < b.key
    end)
    seen[tip] = id
    tip:AddLine(" ")
    tip:AddDoubleLine(A.L("F1-Forever Inventory"), A.L(A.L("Total ") .. total), 0.25, 0.85, 0.9, 1, 1, 1)
    for _, row in ipairs(rows) do
        local c = row.character
        local color = RAID_CLASS_COLORS and RAID_CLASS_COLORS[c.class]
        local name = c.name or row.key
        if row.key == playerKey then name = name .. " (you)" end
        tip:AddDoubleLine(A.L(name), A.L(row.text), color and color.r or 1, color and color.g or 1,
            color and color.b or 1, 0.85, 0.85, 0.85)
    end
end

frame:SetScript("OnEvent", function(_, event, arg)
    if event == "ADDON_LOADED" then
        if arg ~= ADDON or not C_Container or not UnitFullName then return end
        frame:UnregisterEvent("ADDON_LOADED")
        Initialize()
        TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, AddTooltip)
    elseif event == "BANKFRAME_OPENED" then
        bankOpen = true
        QueueRefresh()
    elseif event == "BANKFRAME_CLOSED" then
        -- Bank containers can already be inaccessible here. Retain the last scan.
        bankOpen = false
    elseif event == "MAIL_SHOW" then
        mailOpen, mailReady = true, false
    elseif event == "MAIL_INBOX_UPDATE" then
        if mailOpen and ForeverDB_Config and ForeverDB_Config.trackInventory ~= false then
            mailReady = true
            ScanMail()
            QueueRefresh()
        end
    elseif event == "MAIL_CLOSED" then
        mailOpen, mailReady = false, false
    elseif event == "PLAYER_LOGOUT" then
        mailOpen, mailReady = false, false
        -- Inventory APIs may already be empty during logout. Keep the last live snapshot.
        player = nil
    elseif event=="PLAYER_ENTERING_WORLD" then
        Initialize();QueueRefresh()
    else
        QueueRefresh()
    end
end)

for _, event in ipairs({"ADDON_LOADED", "PLAYER_ENTERING_WORLD", "BAG_UPDATE_DELAYED",
    "PLAYER_EQUIPMENT_CHANGED", "BANKFRAME_OPENED", "BANKFRAME_CLOSED",
    "PLAYERBANKSLOTS_CHANGED", "BANK_TABS_CHANGED", "PLAYER_LOGOUT",
    "MAIL_SHOW", "MAIL_INBOX_UPDATE", "MAIL_CLOSED"}) do
    frame:RegisterEvent(event)
end

A.RefreshOwnedInventory = QueueRefresh
function A.OwnedInventory() return player end
