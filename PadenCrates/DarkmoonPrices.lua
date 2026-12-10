local _,P=...
P.DarkmoonPrices={books={},MAX_AGE=60}
local Q=P.DarkmoonPrices
local function number(n) return type(n)=="number" and n==n and n>=0 and n<math.huge end
local function integer(n) return number(n) and n==math.floor(n) end
-- Read-only price ladder: the player's own listings cannot supply their purchase.
function Q.Total(rows,quantity)
    if not integer(quantity) then return nil,"invalid" end
    local levels,available={},0
    for _,r in ipairs(rows) do
        if not integer(r.quantity) or not number(r.unitPrice) or r.unitPrice<=0 or
            not integer(r.numOwnerItems or 0) or (r.numOwnerItems or 0)>r.quantity then return nil,"invalid" end
        local amount=r.quantity-(r.numOwnerItems or 0)
        levels[#levels+1]={price=r.unitPrice,quantity=amount}; available=available+amount
    end
    if available<quantity then return nil,"short",available end
    table.sort(levels,function(a,b) return a.price<b.price end)
    local left,total=quantity,0
    for _,r in ipairs(levels) do
        local take=math.min(left,r.quantity); total=total+take*r.price; left=left-take
        if left==0 then break end
    end
    return total,"live",available
end
function Q.Capture(itemID)
    if not integer(itemID) then return end
    Q.books[itemID]=nil
    local a=C_AuctionHouse
    if not a or not a.HasFullCommoditySearchResults or not a.GetNumCommoditySearchResults or not a.GetCommoditySearchResultInfo then return end
    local ok,book=pcall(function()
        if not a.HasFullCommoditySearchResults(itemID) then return end
        local n=a.GetNumCommoditySearchResults(itemID)
        if not integer(n) or n>10000 then return end
        local rows={}
        for i=1,n do
            local r=a.GetCommoditySearchResultInfo(itemID,i)
            if not r or r.itemID~=itemID then return end
            rows[#rows+1]={quantity=r.quantity,unitPrice=r.unitPrice,numOwnerItems=r.numOwnerItems}
        end
        local _,status=Q.Total(rows,0)
        if status=="invalid" then return end
        return {rows=rows,time=GetTime()}
    end)
    if ok then Q.books[itemID]=book end
end
function Q.Expire()
    local changed=false
    local now=GetTime()
    for id,book in pairs(Q.books) do
        if now<book.time or now-book.time>Q.MAX_AGE then Q.books[id]=nil; changed=true end
    end
    return changed
end
function Q.Quote(id,quantity)
    if not P.Shopping.IsAuctionOpen() then return nil end
    local b=Q.books[id]
    if not b or GetTime()<b.time or GetTime()-b.time>Q.MAX_AGE then return nil end
    return Q.Total(b.rows,quantity)
end
function Q.OnEvent(event,id)
    if event=="COMMODITY_SEARCH_RESULTS_UPDATED" or event=="COMMODITY_SEARCH_RESULTS_ADDED" then Q.Capture(id)
    elseif event=="AUCTION_HOUSE_SHOW" or event=="AUCTION_HOUSE_CLOSED" or event=="COMMODITY_PURCHASE_SUCCEEDED" or
        event=="COMMODITY_PURCHASE_FAILED" or event=="COMMODITY_PURCHASED" then Q.books={} end
end
