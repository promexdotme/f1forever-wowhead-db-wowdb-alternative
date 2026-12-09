local _, A = ...
local frame = CreateFrame("Frame")
local open, scan, status
local function marketKey()
    return table.concat({GetCurrentRegion and GetCurrentRegion() or 0, GetRealmName(), UnitFactionGroup("player") or "Neutral"}, ":")
end
function A.PriceProvider()
    return ForeverDB_Config and ForeverDB_Config.cratePriceSource or "Auctionator"
end
function A.CrateUnitPrice(id)
    if A.PriceProvider()=="Auctionator" then
        local api=Auctionator and Auctionator.API and Auctionator.API.v1
        if api and api.GetAuctionPriceByItemID then
            local ok,v=pcall(api.GetAuctionPriceByItemID,"F1Forever",id)
            if ok and A.Safe(v) and type(v)=="number" and v>0 then return v end
        end
    elseif F1Forever_Market then
        local market=F1Forever_Market[marketKey()]
        return market and market.prices[id]
    end
end
function A.CrateHoldings(id)
    local owner=A.OwnedInventory and A.OwnedInventory()
    local read=(C_Item and C_Item.GetItemCount) or GetItemCount
    local bags=read and read(id,false)
    if not A.Safe(bags) or type(bags)~="number" then
        bags=owner and owner.bagsSeen and owner.bags and owner.bags[id]
    end
    local bank=owner and owner.bankSeen and owner.bank and owner.bank[id] or 0
    if ForeverDB_Config and ForeverDB_Config.trackInventory==false then bank=0 end
    return bags or 0,bank
end
function A.CrateOptions(id)
    local options={}
    for _,bundle in ipairs(A.Data.CrateBundles[id] or {}) do
        local item,need=bundle[1],bundle[2]
        local bags,bank=A.CrateHoldings(item)
        local missing=math.max(0,need-bags-bank)
        local unit=A.CrateUnitPrice(item)
        options[#options+1]={item=item,need=need,bags=bags,bank=bank,missing=missing,unit=unit,
            cost=missing==0 and 0 or unit and math.ceil(unit*missing)}
    end
    table.sort(options,function(a,b)
        if a.cost~=b.cost then return (a.cost or math.huge)<(b.cost or math.huge) end
        return a.item<b.item
    end)
    return options
end

-- Base repeatable payouts by rank and quality. Artisan Favor is player-reported on Wowhead Forever currency 3402.
local favorByRank={Apprentice={5,10},Journeyman={10,20},Expert={15,30},Artisan={20,40}}
function A.CrateEstimate(id,options)
    local bags,bank=A.CrateHoldings(id)
    local owned=bags+bank
    local crateCost=A.CrateUnitPrice(id)
    local item=A.Data.Items[id]
    local rank=item.name:match("(%a+) [%a]+$")
    local rewards=favorByRank[rank]
    local favor=rewards and rewards[item.quality]
    local materials
    for _,option in ipairs(options or {}) do
        if option.unit then
            local fullCost=math.ceil(option.need*option.unit)
            materials=math.min(materials or fullCost,fullCost)
        end
    end
    local spend=crateCost and materials and math.ceil(crateCost)+materials
    local cash=rank~="Artisan" and favor and favor*50 or nil -- copper per Favor from the regular turn-in
    return {owned=owned,crate=crateCost,materials=materials,spend=spend,favor=favor,cash=cash,
        reported=rank=="Artisan",perFavor=spend and favor and spend/favor,net=spend and cash and (spend-cash)/favor}
end

function A.WritEstimate(id,requested,quantity)
    local bags,bank=A.CrateHoldings(id)
    local goodsBags,goodsBank=A.CrateHoldings(requested)
    local writPrice=A.CrateUnitPrice(id)
    local unitPrice=A.CrateUnitPrice(requested)
    local empty=writPrice and math.ceil(writPrice)
    local materials=unitPrice and math.ceil(unitPrice*quantity)
    return {owned=bags+bank,goodsBags=goodsBags,goodsBank=goodsBank,ready=goodsBags+goodsBank>=quantity,
        empty=empty,materials=materials,full=empty and materials and empty+materials}
end

local function collectListing(job,...)
    local qty,buyout,id=select(3,...),select(10,...),select(17,...)
    if not A.Safe(buyout) or type(buyout)~="number" then return false end
    if buyout==0 then return true end
    if not A.Safe(qty) or not A.Safe(id) or type(qty)~="number" or qty<=0
        or type(id)~="number" or id<=0 then return false end
    local unit=buyout/qty
    if not job.prices[id] or unit<job.prices[id] then job.prices[id]=unit end
    return true
end

local function stop(message)
    if scan then frame:UnregisterEvent(scan.event) end
    scan=nil
    status=message
end
function A.MarketStatus()
    if scan then return "Scanning auction listings…" end
    if status then return status end
    local snapshot=F1Forever_Market and F1Forever_Market[marketKey()]
    return snapshot and ("Last scan: "..date("%b %d, %H:%M",snapshot.at)) or "Visit the auction house to scan prices."
end
function A.StartPriceScan()
    if scan then return end
    if not open and not (AuctionFrame and AuctionFrame:IsShown()) and not (AuctionHouseFrame and AuctionHouseFrame:IsShown()) then
        status="Open the auction house, then scan.";return
    end
    local modern=C_AuctionHouse and C_AuctionHouse.ReplicateItems and not (AuctionFrame and AuctionFrame:IsShown())
    if modern then
        if F1Forever_Market and F1Forever_Market[marketKey()] and time()-F1Forever_Market[marketKey()].at<900 then
            status="Full scan is on cooldown.";return
        end
    elseif QueryAuctionItems and CanSendAuctionQuery then
        local ready,all=CanSendAuctionQuery()
        if not ready or not all then status="Full scan is on cooldown.";return end
    else status="Auction scan API unavailable.";return end
    scan={event=modern and "REPLICATE_ITEM_LIST_UPDATE" or "AUCTION_ITEM_LIST_UPDATE",modern=modern,key=marketKey(),prices={}}
    local job=scan
    frame:RegisterEvent(job.event)
    local ok
    if modern then ok=pcall(C_AuctionHouse.ReplicateItems)
    else ok=pcall(QueryAuctionItems,"",nil,nil,0,nil,nil,true,false,nil) end
    if not ok then stop("Scan could not start.");return end
    C_Timer.After(60,function() if scan==job and not job.processing then stop("No complete auction list received. Retry at the auction house.") end end)
end
frame:RegisterEvent("AUCTION_HOUSE_SHOW")
frame:RegisterEvent("AUCTION_HOUSE_CLOSED")
frame:SetScript("OnEvent",function(_,event)
    if event=="AUCTION_HOUSE_SHOW" then open=true;return end
    if event=="AUCTION_HOUSE_CLOSED" then
        open=false
        if scan then stop("Scan interrupted; previous prices retained.") end
        return
    end
    local job=scan
    if not job or event~=job.event or job.processing then return end
    local count,total
    if job.modern then count=C_AuctionHouse.GetNumReplicateItems()
    else count,total=GetNumAuctionItems("list") end
    if not count or count==0 or (total and count~=total) then return end
    job.processing=true
    local i=0
    local function batch()
        if scan~=job then return end
        for _=1,200 do
            if i>=count then
                if not next(job.prices) then stop("No priced listings returned; previous prices retained.");return end
                F1Forever_Market=F1Forever_Market or {}
                F1Forever_Market[job.key]={at=time(),prices=job.prices}
                stop("Scan saved at "..date("%H:%M")..".")
                if A.window and A.window:IsShown() then A.Refresh() end
                return
            end
            local complete
            if job.modern then
                complete=collectListing(job,C_AuctionHouse.GetReplicateItemInfo(i))
            else
                complete=collectListing(job,GetAuctionItemInfo("list",i+1))
            end
            if not complete then
                stop("Incomplete auction data. Previous prices retained.")
                return
            end
            i=i+1
        end
        C_Timer.After(0,batch)
    end
    batch()
end)

