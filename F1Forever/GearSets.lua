local _, A = ...
local bagSlots, marked, setNumbers = {}, {}, {}
local function active()
    local cfg = ForeverDB_Config or {}
    return cfg.compareGearSets or cfg.markGearSets
end

function A.ReadGearSets()
    local api = C_EquipmentSet
    if not (api and api.GetEquipmentSetIDs and api.GetEquipmentSetInfo and api.GetItemIDs) then return end
    local ids = api.GetEquipmentSetIDs()
    if type(ids) ~= "table" then return end
    local char = A.CharacterGear()
    local previous = char.equipmentSets or {}
    local sets, locations, numbers = {}, {}, {}
    table.sort(ids)
    for number, id in ipairs(ids) do
        local name = api.GetEquipmentSetInfo(id)
        local items = api.GetItemIDs(id)
        if not name or type(items) ~= "table" then return end
        local where = api.GetItemLocations and api.GetItemLocations(id) or {}
        numbers[name]=number
        local set = {number=number, name=name, items={}, links={}, profile=previous[id] and previous[id].profile}
        for slot, item in pairs(items) do
            if type(item)=="number" and item>1 then
                set.items[slot]=item
                local loc=where[slot]
                local link
                if type(loc)=="number" and loc>1 then
                    -- Forever packs the container and slot into the low two bytes.
                    local flags=math.floor(loc / 1048576)
                    local player, bank, bags=flags%2==1, math.floor(flags/2)%2==1, math.floor(flags/4)%2==1
                    local index, bag=loc%256, math.floor(loc/256)%256
                    if bags and not bank and bag and index then
                        local getID=C_Container and C_Container.GetContainerItemID or GetContainerItemID
                        if getID and getID(bag,index)==item then
                            locations[bag]=locations[bag] or {}
                            local record=locations[bag][index] or {item=item, numbers={}}
                            record.numbers[number]=true
                            locations[bag][index]=record
                            local read=C_Container and C_Container.GetContainerItemLink or GetContainerItemLink
                            link=read and read(bag,index)
                        end
                    elseif player and not bags and not bank and index then
                        link=GetInventoryItemLink("player",index)
                    end
                end
                if type(link)=="string" and tonumber(link:match("item:(%d+)"))==item then set.links[slot]=link end
            end
        end
        sets[id]=set
    end
    char.equipmentSets=sets
    bagSlots,setNumbers=locations,numbers
    return sets
end

local function mark(button)
    local bag=button.GetBagID and button:GetBagID()
    if bag==nil and button:GetParent() then bag=button:GetParent():GetID() end
    local slot=button.GetSlotID and button:GetSlotID() or button:GetID()
    if type(bag)~="number" or type(slot)~="number" or slot<1 then return end
    local record=bagSlots[bag] and bagSlots[bag][slot]
    local getID=C_Container and C_Container.GetContainerItemID or GetContainerItemID
    local native=C_Container and C_Container.GetContainerItemEquipmentSetInfo or GetContainerItemEquipmentSetInfo
    local inSet,names
    if native then inSet,names=native(bag,slot) end
    if record and (not getID or getID(bag,slot)~=record.item) then record=nil end
    if not record and not inSet then return end
    local membership={}
    if record then
        for number in pairs(record.numbers) do membership[number]=true end
    end
    local function include(name)
        local number=setNumbers[name]
        if number then membership[number]=true end
    end
    if inSet and type(names)=="string" then
        if setNumbers[names] then include(names) else
            for name in names:gmatch("[^,]+") do include(name:match("^%s*(.-)%s*$")) end
        end
    elseif inSet and type(names)=="table" then
        for _,name in ipairs(names) do include(name) end
    end
    local numbers={}
    for number in pairs(membership) do numbers[#numbers+1]=number end
    table.sort(numbers)
    local caption=#numbers>0 and table.concat(numbers,"·") or "SET"
    if #numbers>3 then caption=numbers[1].."·"..numbers[2].."+" end
    if not button.f1SetBorder then
        local border=button:CreateTexture(nil,"OVERLAY")
        border:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
        border:SetBlendMode("ADD")
        border:SetVertexColor(.12,1,.8)
        border:SetPoint("TOPLEFT",-10,10)
        border:SetPoint("BOTTOMRIGHT",10,-10)
        button.f1SetBorder=border
        local label=button:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
        label:SetDrawLayer("OVERLAY",7)
        label:SetTextColor(.45,1,.88)
        label:SetPoint("TOPLEFT",button,"TOPLEFT",2,-2)
        local backing=button:CreateTexture(nil,"OVERLAY",nil,6)
        backing:SetColorTexture(.02,.08,.07,.95)
        backing:SetPoint("TOPLEFT",label,"TOPLEFT",-1,1)
        backing:SetPoint("BOTTOMRIGHT",label,"BOTTOMRIGHT",1,-1)
        button.f1SetBadge=label
        button.f1SetBacking=backing
    end
    button.f1SetBorder:Show()
    button.f1SetBadge:SetText(caption)
    button.f1SetBadge:Show()
    button.f1SetBacking:Show()
    marked[button]=true
end
local function drawBorders()
    for button in pairs(marked) do
        button.f1SetBorder:Hide()
        button.f1SetBadge:Hide()
        button.f1SetBacking:Hide()
        marked[button]=nil
    end
    if not (ForeverDB_Config and ForeverDB_Config.markGearSets) then return end
    local function draw(frame)
        if not frame or not frame:IsShown() then return end
        if frame.EnumerateValidItems then
            for entry,button in frame:EnumerateValidItems() do mark(button or entry) end
        elseif frame.Items then
            for _,button in pairs(frame.Items) do mark(button) end
        elseif frame:GetName() then
            for i=1,40 do
                local button=_G[frame:GetName().."Item"..i]
                if not button then break end
                mark(button)
            end
        end
    end
    draw(ContainerFrameCombinedBags)
    for i=1,NUM_CONTAINER_FRAMES or 13 do draw(_G["ContainerFrame"..i]) end
end
local queued
function A.RefreshGearSets()
    if active() then A.ReadGearSets() end
    drawBorders()
end
local function schedule()
    if queued or not active() then return end
    queued=true
    C_Timer.After(0,function() queued=false; A.RefreshGearSets() end)
end
local frame=CreateFrame("Frame")
for _,event in ipairs({"PLAYER_ENTERING_WORLD","EQUIPMENT_SETS_CHANGED","PLAYER_EQUIPMENT_CHANGED","BAG_UPDATE_DELAYED","BANKFRAME_OPENED","BANKFRAME_CLOSED"}) do
    frame:RegisterEvent(event)
end
frame:SetScript("OnEvent",schedule)
if hooksecurefunc then
    if ContainerFrameMixin and ContainerFrameMixin.UpdateItems then hooksecurefunc(ContainerFrameMixin,"UpdateItems",schedule) end
    if ContainerFrame_Update then hooksecurefunc("ContainerFrame_Update",schedule) end
    if ContainerFrameCombinedBags then ContainerFrameCombinedBags:HookScript("OnShow",schedule) end
    if OpenBag then hooksecurefunc("OpenBag",schedule) end
    if OpenAllBags then hooksecurefunc("OpenAllBags",schedule) end
end
