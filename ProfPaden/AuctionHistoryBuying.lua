local _,P=...
local H=P.AuctionHistory
local valid=H.Valid
local function invoke(object,method,...)
    if object and type(object[method])=="function" then return object[method](object,...) end
end
function H:NativeSelection()
    local parent=self:AuctionParent();if not parent then return end
    local c=parent.CommoditiesBuyFrame
    if c and c:IsVisible() then
        local id=invoke(c,"GetItemID")
        if valid(id) then return {itemID=id,isCommodity=true},"nativeBuy",c end
    end
    local f=parent.ItemBuyFrame
    if f and f:IsVisible() then
        local key=f.itemKey or (f.ItemDisplay and f.ItemDisplay.itemKey)
        if type(key)=="table" and valid(key.itemID) then return {itemID=key.itemID,itemKey=key},"nativeBuy",f end
    end
end
-- Compare against completed prior calendar days, so the purchase under review
-- cannot pull its own reference upward. Range-only dates do not prove a mean.
function H:BuyBaseline(model)
    local total,count,last=0,0,nil
    for _,d in ipairs(model.days) do
        if not d.archive and d.day<model.last then total=total+d.price;count=count+1;last=d.day end
    end
    if count<3 then return nil,"history",count end
    if model.last-last>3 then return nil,"stale",count end
    return total/count,nil,count
end
function H:CommodityQuote(id,quantity)
    local a=C_AuctionHouse
    if not valid(quantity) or quantity~=math.floor(quantity) then return {state="quantity"} end
    if not a or not a.HasFullCommoditySearchResults or not a.HasFullCommoditySearchResults(id) then return {state="loading"} end
    local rows={}
    for i=1,a.GetNumCommoditySearchResults(id) do
        local r=a.GetCommoditySearchResultInfo(id,i)
        if r and valid(r.unitPrice) and valid(r.quantity) then
            local available=math.max(0,r.quantity-(r.numOwnerItems or 0))
            if available>0 then rows[#rows+1]={price=r.unitPrice,quantity=available} end
        end
    end
    table.sort(rows,function(a,b)return a.price<b.price end)
    local left,total=quantity,0
    for _,r in ipairs(rows) do local n=math.min(left,r.quantity);total=total+n*r.price;left=left-n;if left==0 then break end end
    if left>0 then return {state="short",quantity=quantity} end
    return {unit=total/quantity,total=total,quantity=quantity,kind="estimate"}
end
function H:ItemQuote(key,auctionID)
    local a=C_AuctionHouse
    if not a or not a.HasFullItemSearchResults or not a.HasFullItemSearchResults(key) then return {state="loading"} end
    local best
    for i=1,a.GetNumItemSearchResults(key) do
        local r=a.GetItemSearchResultInfo(key,i)
        if r and not r.containsOwnerItem and not r.containsAccountItem and valid(r.buyoutAmount) and valid(r.quantity) then
            if (not auctionID or r.auctionID==auctionID) and (not best or r.buyoutAmount/r.quantity<best.unit) then
                best={unit=r.buyoutAmount/r.quantity,total=r.buyoutAmount,quantity=r.quantity,kind=auctionID and "selected" or "lowest",auctionID=r.auctionID}
            end
        end
    end
    return best or {state=auctionID and "gone" or "offers"}
end
function H:BuyQuote(info,target,mode)
    if not info or not target then return {state="offers"} end
    local quantity,auctionID
    if info.isCommodity then
        if mode=="nativeBuy" then quantity=invoke(target.BuyDisplay,"GetQuantitySelected")
        else quantity=invoke(target.DetailsContainer and target.DetailsContainer.Quantity,"GetNumber") end
    elseif mode=="nativeBuy" then
        local entry=invoke(target.ItemList,"GetSelectedEntry");auctionID=entry and entry.auctionID
    else auctionID=self.buyAuctionID end
    local key=self:Key(info)
    local cache=self.quoteCache
    if cache and cache.key==key and cache.target==target and cache.quantity==quantity and cache.auctionID==auctionID and cache.revision==self.quoteRevision then return cache.quote end
    local quote
    if info.isCommodity then quote=self:CommodityQuote(info.itemID,quantity)
    elseif info.itemKey then quote=self:ItemQuote(info.itemKey,auctionID)
    else quote={state="offers"} end
    self.quoteCache={key=key,target=target,quantity=quantity,auctionID=auctionID,revision=self.quoteRevision,quote=quote}
    return quote
end
function H:BuyAssessment(model,quote)
    if quote.state then return quote.state end
    local average,state,count=self:BuyBaseline(model)
    if not average then return state,nil,nil,count end
    local delta=(quote.unit/average-1)*100
    return delta>=10-1e-8 and "high" or delta<=-10+1e-8 and "low" or "normal",delta,average,count
end
