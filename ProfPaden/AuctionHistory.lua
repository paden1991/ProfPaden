local _,P=...
local H={DAY=86400};P.AuctionHistory=H
local function valid(n) return type(n)=="number" and n==n and n>0 and n<1e13 end
H.Valid=valid
local function call(fn,...)
    if type(fn)~="function" then return end
    local ok,v=pcall(fn,...)
    if ok and not (issecretvalue and issecretvalue(v)) then return v end
end
function H:Now() return GetServerTime and GetServerTime() or time() end
function H:Realm()
    local realm=call(GetRealmName) or ""
    if realm=="" or call(RegionalUniqueNamesEnabled)==true then
        local e=Enum and Enum.GameRule;local fn=C_GameRules and C_GameRules.IsGameRuleActive
        if not e then return end
        local pvp,rp,hc=call(fn,e.PvPRuleset),call(fn,e.RPRuleset),call(fn,e.HardcoreRuleset)
        if type(pvp)~="boolean" or type(rp)~="boolean" or type(hc)~="boolean" then return end
        realm=hc and "HC" or pvp and (rp and "RPPvP" or "PvP") or rp and "RP" or "PvE"
    end
    return realm
end
function H:Init()
    if not P.db then return end
    local realm,faction=self:Realm(),call(UnitFactionGroup,"player")
    if not realm or realm=="" or not faction then return end
    P.db.auctionHistory=P.db.auctionHistory or {version=1,markets={},options={}}
    local db=P.db.auctionHistory;if db.version~=1 then return end
    self.db=db;db.markets=db.markets or {};db.options=db.options or {}
    self.cacheMarket=realm.." "..faction
    local market="forever:"..tostring(call(GetCurrentRegion) or 0)..":"..realm..":"..faction
    local changed=self.market~=market
    if changed then self.market=market;self.lastSeen={};self.imported=nil;self.quoteCache=nil;self.buyAuctionID=nil end
    db.markets[market]=db.markets[market] or {};self.items=db.markets[market]
    if changed then self:Prune() end
    return true
end
function H:Key(info)
    if type(info)~="table" or not valid(info.itemID) then return end
    if info.isCommodity==true then return tostring(info.itemID) end
    if info.itemKey then return self:AuctionKey(info.itemKey) end
    -- Variant markets must not inherit a base-item price.
    if type(info.itemLink)=="string" then return info.itemLink:match("(item:[^| ]+)") end
    if info.isEquipment==false and not info.isPet then return tostring(info.itemID) end
end
function H:AuctionKey(key)
    if type(key)~="table" or not valid(key.itemID) then return end
    return string.format("auction:%d:%d:%d:%d",key.itemID,key.itemLevel or 0,key.itemSuffix or 0,key.battlePetSpeciesID or 0)
end
function H:Prune()
    if not self.items then return end
    local first=math.floor(self:Now()/self.DAY)-13
    for key,item in pairs(self.items) do
        for day in pairs(item.days or {}) do if tonumber(day)<first then item.days[day]=nil end end
        for day in pairs(item.archive or {}) do if tonumber(day)<first then item.archive[day]=nil end end
        if not next(item.days or {}) and not next(item.archive or {}) then self.items[key]=nil end
    end
end
-- Every completed capture is retained, including unchanged prices. The age
-- supplied by Auctionator determines the price day; reading a cache is not a scan.
function H:Record(key,price,at,kind,observedAt)
    if not self.items or type(key)~="string" or not valid(price) or not valid(at) or at>self:Now() then return end
    local day=math.floor(at/self.DAY);if day<math.floor(self:Now()/self.DAY)-13 then return end
    local item=self.items[key] or {days={},archive={}};self.items[key]=item
    item.days=item.days or {};item.archive=item.archive or {}
    local d=item.days[day] or {};item.days[day]=d
    d[#d+1]={price=price,at=at,kind=kind or "scan",observedAt=observedAt or at}
    self.revision=(self.revision or 0)+1
end
function H:Model(key)
    local today=math.floor(self:Now()/self.DAY)
    local out={first=today-13,last=today,days={},count=0,samples=0,archives=0}
    local item=self.items and key and self.items[key];if not item then return out end
    local total,oldWeek,newWeek,oldN,newN=0,0,0,0,0
    for day=out.first,today do
        local rows=item.days and item.days[day];local sum,n,low,high=0,0
        local exact=false
        for _,q in ipairs(rows or {}) do if q.kind=="scan" then exact=true end end
        for _,q in ipairs(rows or {}) do
            -- Prefer observed search/scan results over cache reads on that day.
            if valid(q.price) and q.at<=self:Now() and (not exact or q.kind=="scan") then
                sum=sum+q.price;n=n+1;low=math.min(low or q.price,q.price);high=math.max(high or q.price,q.price)
                if not out.latest or q.at>=out.latest.at then out.latest=q end
            end
        end
        if n>0 then
            local mean=sum/n;out.days[#out.days+1]={day=day,price=mean,low=low,high=high,n=n}
            total=total+mean;out.count=out.count+1;out.samples=out.samples+n
            out.low=math.min(out.low or low,low);out.high=math.max(out.high or high,high)
            if day<today-6 then oldWeek=oldWeek+mean;oldN=oldN+1 else newWeek=newWeek+mean;newN=newN+1 end
        elseif item.archive and item.archive[day] then
            local a=item.archive[day];out.days[#out.days+1]={day=day,price=a.low,low=a.low,high=a.high,archive=true};out.archives=out.archives+1
        end
    end
    if out.count>0 then out.average=total/out.count end
    if newN>0 then out.weekAverage=newWeek/newN end
    if oldN>=3 and newN>=3 then out.weekChange=(newWeek/newN/(oldWeek/oldN)-1)*100 end
    if out.count>=2 then
        local first,last
        for _,d in ipairs(out.days) do if not d.archive then first=first or d;last=d end end
        out.growth=(last.price/first.price-1)*100
    end
    if out.latest and out.average then out.deviation=(out.latest.price/out.average-1)*100 end
    return out
end
function H:RawCache()
    local db=AUCTIONATOR_PRICE_DATABASE
    if type(db)~="table" or db.__dbversion~=8 then return end
    local raw=db[self.cacheMarket]
    if type(raw)=="string" and #raw<32000000 then raw=call(C_EncodingUtil and C_EncodingUtil.DeserializeCBOR,raw) end
    if type(raw)=="table" and raw.version==2 then return raw end
end
function H:CaptureCache(fresh)
    if not self.items then return end
    if self.job then self.again=self.again or fresh or "cached";return end
    local api=Auctionator and Auctionator.API and Auctionator.API.v1;local raw=self:RawCache()
    if not api or not raw then return end
    local keys={};for key,r in pairs(raw) do if type(key)=="string" and key:match("^%d+$") and type(r)=="table" then keys[#keys+1]=key end end
    local now=self:Now();local today=math.floor(now/self.DAY);local market=self.market
    local pos=1;self.job=true;local votes,offset={},nil
    -- Historical day numbering is calibrated against the public price/age API.
    for i=1,math.min(#keys,300) do
        local key=keys[i];local r=raw[key];local age=call(api.GetAuctionAgeByItemID,"ProfPadenHistory",tonumber(key))
        local price=call(api.GetAuctionPriceByItemID,"ProfPadenHistory",tonumber(key));local last
        if type(r.h)=="table" then for d in pairs(r.h) do local n=tonumber(d);if n then last=math.max(last or n,n) end end end
        if last and price==r.m and type(age)=="number" and age>=0 and age==math.floor(age) then
            local o=today-age-last;votes[o]=(votes[o] or 0)+1;if votes[o]>=3 then offset=o;break end
        end
    end
    local function batch()
        if H.market~=market then H.job=nil;return end
        for i=pos,math.min(#keys,pos+149) do
            local key=keys[i];local r=raw[key]
            local price=call(api.GetAuctionPriceByItemID,"ProfPadenHistory",tonumber(key))
            local age=call(api.GetAuctionAgeByItemID,"ProfPadenHistory",tonumber(key))
            if valid(price) and type(age)=="number" and age>=0 and age<=13 and age==math.floor(age) then
                local day=today-age;local sig=tostring(day)..":"..tostring(price)
                -- Capture all current quotes on each DB update; old untouched
                -- quotes are imported once, with their original day precision.
                local existing=H.items[key] and H.items[key].days and H.items[key].days[day]
                local tail=existing and existing[#existing]
                local sameSaved=tail and tail.price==price
                if fresh and age==0 or H.lastSeen[key]~=sig and not sameSaved then
                    H:Record(key,price,day*H.DAY,"cache",now);H.lastSeen[key]=sig
                end
                local item=H.items[key]
                if item and offset and type(r.h)=="table" then for d,high in pairs(r.h) do
                    local n=tonumber(d);local low=type(r.l)=="table" and r.l[d] or high
                    if n and valid(low) and valid(high) and low<=high and n+offset>=today-13 and n+offset<=today then item.archive[n+offset]={low=low,high=high} end
                end end
            end
        end
        pos=pos+150
        if pos<=#keys then C_Timer.After(.01,batch) else
            H.job=nil;H:Prune();H.revision=(H.revision or 0)+1
            if H.again then local a=H.again;H.again=nil;H:CaptureCache(a==true) end
        end
    end
    batch()
end
function H:ObserveCommodity(id)
    local a=C_AuctionHouse;if not self.items or not a or not a.HasFullCommoditySearchResults or not a.HasFullCommoditySearchResults(id) then return end
    local price
    for i=1,a.GetNumCommoditySearchResults(id) do local r=a.GetCommoditySearchResultInfo(id,i)
        if r and valid(r.unitPrice) and valid(r.quantity) then price=math.min(price or r.unitPrice,r.unitPrice) end
    end
    if price then self:Record(tostring(id),price,self:Now(),"scan") end
end
function H:ObserveItem(key)
    local a=C_AuctionHouse;if not self.items or type(key)~="table" or not a or not a.HasFullItemSearchResults or not a.HasFullItemSearchResults(key) then return end
    local prices={}
    for i=1,a.GetNumItemSearchResults(key) do local r=a.GetItemSearchResultInfo(key,i)
        if r and valid(r.buyoutAmount) and valid(r.quantity) and type(r.itemLink)=="string" then
            local link=r.itemLink:match("(item:[^| ]+)");local price=r.buyoutAmount/r.quantity
            if link then prices[link]=math.min(prices[link] or price,price) end
            local group=self:AuctionKey(r.itemKey or key)
            if group then prices[group]=math.min(prices[group] or price,price) end
        end
    end
    for link,price in pairs(prices) do self:Record(link,price,self:Now(),"scan") end
end
function H:CaptureReplicate()
    local a=C_AuctionHouse
    if not self.items or not a or not a.GetNumReplicateItems or not a.GetReplicateItemInfo or not a.GetReplicateItemLink then return end
    local count=a.GetNumReplicateItems();if type(count)~="number" or count<1 then return end
    local market=self.market;local at=self:Now();local prices={};local pos=0
    local function batch()
        if H.market~=market then return end
        for i=pos,math.min(count-1,pos+299) do
            local _,_,quantity,_,_,_,_,_,_,buyout,_,_,_,_,_,_,id=a.GetReplicateItemInfo(i)
            if valid(id) and valid(quantity) and valid(buyout) then
                local price=buyout/quantity;local key=tostring(id)
                prices[key]=math.min(prices[key] or price,price)
                local link=a.GetReplicateItemLink(i);link=type(link)=="string" and link:match("(item:[^| ]+)")
                if link then prices[link]=math.min(prices[link] or price,price) end
            end
        end
        pos=pos+300
        if pos<count then C_Timer.After(.01,batch) else
            for key,price in pairs(prices) do H:Record(key,price,at,"scan") end
            H:Prune()
        end
    end
    batch()
end
function H:Connect()
    if not self.db then return end
    local a=Auctionator;local api=a and a.API and a.API.v1
    if api and not self.connected and type(api.RegisterForDBUpdate)=="function" then
        self.connected=pcall(api.RegisterForDBUpdate,"ProfPadenHistory",function()H:CaptureCache(true)end)
        self:CaptureCache(false)
    end
    if self.listener or not a or not a.EventBus or not a.EventBus.Register then return end
    local events,kind={},{}
    local function add(system,event,action)
        local e=a[system] and a[system].Events and a[system].Events[event]
        if e then events[#events+1]=e;kind[e]=action end
    end
    add("Buying","ShowCommodityBuy","buy");add("Buying","ShowItemBuy","buy")
    add("Buying","ShowItemConfirmation","selected")
    add("FullScan","ScanComplete","replicate")
    local listener={ReceiveEvent=function(_,e,value,info)
        if kind[e]=="selected" then
            H.buyAuctionID=type(value)=="table" and value.auctionID or nil
            H.quoteRevision=(H.quoteRevision or 0)+1
        elseif kind[e]=="replicate" then H:CaptureReplicate()
        elseif kind[e]=="buy" then
            H.buyInfo=nil;H.buyAuctionID=nil;H.quoteCache=nil
            if type(info)=="table" then
                H.buyInfo={};for k,v in pairs(info) do H.buyInfo[k]=v end
                if not info.isCommodity and type(value)=="table" then H.buyInfo.itemKey=value.itemKey end
            end
            H.revision=(H.revision or 0)+1
        end
    end}
    if #events>0 and pcall(a.EventBus.Register,a.EventBus,listener,events) then self.listener=listener end
end
local f=CreateFrame("Frame");H.events=f
for _,e in ipairs({"PLAYER_LOGIN","ADDON_LOADED","AUCTION_HOUSE_SHOW","AUCTION_HOUSE_CLOSED","PLAYER_ENTERING_WORLD","COMMODITY_SEARCH_RESULTS_UPDATED","COMMODITY_SEARCH_RESULTS_ADDED","ITEM_SEARCH_RESULTS_UPDATED","ITEM_SEARCH_RESULTS_ADDED"}) do f:RegisterEvent(e) end
f:SetScript("OnEvent",function(_,event,value)
    if event=="AUCTION_HOUSE_CLOSED" then H.quoteCache=nil;H.buyInfo=nil;H.buyAuctionID=nil;return end
    if event:find("SEARCH_RESULTS") then
        H.quoteRevision=(H.quoteRevision or 0)+1
        if event:find("COMMODITY") then H:ObserveCommodity(value) else H:ObserveItem(value) end
        return
    end
    if H:Init() then H:Connect();if H.Attach then H:Attach() end end
end)
