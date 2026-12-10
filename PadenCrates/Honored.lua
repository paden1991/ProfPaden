local _,P=...
P.Honored={FAVOR_ID=3402,RECEIPT_COST=15}
local H=P.Honored
-- Recorded base rewards, checked against the Forever currency/faction records on 2026-12-05.
-- Random Performance Bonus procs are intentionally excluded from a sufficient-supplies plan.
H.Rewards={
 [248682]=5,[248683]=5,[248684]=5,[248685]=5,
 [248686]=10,[248687]=10,[248688]=10,[248689]=10,
 [248690]=15,[248691]=15,[248692]=15,[248693]=15,[248694]=15,
 [248695]=20,[248696]=20,[248697]=20,[248698]=20,[248699]=20,
 [248702]=10,[248703]=10,[248704]=10,[248705]=20,[248706]=20,[248707]=20,
 [248708]=30,[248709]=30,[248710]=30,[248711]=40,[248712]=40,[248713]=40,
}
H.SealedRewards={[248765]=5,[248766]=10,[248767]=15,[248768]=20,
 [248770]=10,[248771]=20,[248772]=30,[248773]=40}
local function number(n) return type(n)=="number" and n==n and n>=0 and n<math.huge end
local function fresh(price,age) return number(price) and price>0 and number(age) and age<=3 end
local function failed(key) return {error=key,rows={},blocked={},units=0,signature="",estimate=0} end

function H.Build(input,stock,getPrice,catalog,rewards)
    catalog,rewards=catalog or P.Catalog,rewards or H.Rewards
    if not input or not number(input.remaining) or not number(input.favor) or not number(input.reaction) then return failed("HONORED_UNAVAILABLE") end
    if not number(input.repEach) or input.repEach<1 or input.repEach>1000 or input.repEach~=math.floor(input.repEach) then return failed("HONORED_BAD_REP") end
    if input.remaining==0 then return failed("HONORED_DONE") end
    if input.reaction<5 then return failed("HONORED_FRIENDLY") end
    local needed=math.ceil(input.remaining/input.repEach)
    local completed=math.min(needed,stock[262917] or 0)
    local notarize=needed-completed
    local receipts=math.max(0,notarize-(stock[262902] or 0))
    local sealedCount,sealedFavor=0,0
    for id,pay in pairs(H.SealedRewards) do
        sealedCount=sealedCount+(stock[id] or 0); sealedFavor=sealedFavor+(stock[id] or 0)*pay
    end
    local favorGap=math.max(0,receipts*H.RECEIPT_COST-input.favor-sealedFavor)
    local ids,quotes,prices,ages={},{},{},{}
    local function price(id)
        if prices[id]==nil then
            local p,a=getPrice(id); prices[id]=p or false; ages[id]=a
        end
        return prices[id] or nil,ages[id]
    end
    local excluded=0
    for id,entry in pairs(catalog) do
        if entry.kind=="crate" then
            ids[#ids+1]=id
            local q=P.Engine.Compare(entry,price,function() return 0,nil end,3)
            if q and q.complete and q.stale==0 then quotes[id]=q else excluded=excluded+1 end
        end
    end
    table.sort(ids)
    local fillIDs={false}
    if favorGap>0 then
        fillIDs={}
        for _,id in ipairs(ids) do if quotes[id] and rewards[id] then fillIDs[#fillIDs+1]=id end end
    end
    local best
    for _,fillID in ipairs(fillIDs) do
        local count=fillID and math.ceil(favorGap/rewards[fillID]) or 0
        local fill=fillID and quotes[fillID].best
        local obligations,names={},{}
        if fillID then
            obligations[fillID]=count; names[fillID]=catalog[fillID].name
            obligations[fill.itemID]=count*fill.quantity; names[fill.itemID]=fill.name
        end
        -- Reserve the fill crates FIRST. All other owned empty crates can supply receipts.
        local useOwned,remaining={},notarize
        local ownedIDs={}
        for _,id in ipairs(ids) do if (stock[id] or 0)>(obligations[id] or 0) then ownedIDs[#ownedIDs+1]=id end end
        table.sort(ownedIDs,function(a,b)
            local ca=quotes[a] and quotes[a].best.cost or -1
            local cb=quotes[b] and quotes[b].best.cost or -1
            if ca==cb then return a<b end
            return ca>cb
        end)
        for _,id in ipairs(ownedIDs) do
            local take=math.min(remaining,(stock[id] or 0)-(obligations[id] or 0))
            if take>0 then
                useOwned[#useOwned+1]={itemID=id,count=take,name=catalog[id].name}
                obligations[id]=(obligations[id] or 0)+take; names[id]=catalog[id].name; remaining=remaining-take
            end
        end
        local buyID,buyPrice
        if remaining>0 then
            for _,id in ipairs(ids) do
                local p,a=price(id)
                if fresh(p,a) and (not buyPrice or p<buyPrice) then buyID,buyPrice=id,p end
            end
            if buyID then obligations[buyID]=(obligations[buyID] or 0)+remaining; names[buyID]=catalog[buyID].name end
        end
        local valid=remaining==0 or buyID~=nil
        local rows,estimate,units={},0,0
        for id,total in pairs(obligations) do
            local have=stock[id] or 0
            local missing=math.max(0,total-have)
            local p,a=price(id)
            if missing>0 and not fresh(p,a) then valid=false end
            local cost=missing==0 and 0 or (fresh(p,a) and missing*p or nil)
            rows[#rows+1]={itemID=id,name=names[id],needed=total,have=have,missing=missing,cost=cost}
            units=units+missing; estimate=estimate+(cost or 0)
        end
        table.sort(rows,function(a,b) return a.itemID<b.itemID end)
        if valid and (not best or estimate<best.estimate or (estimate==best.estimate and count<best.fillCount)) then
            best={rows=rows,blocked={},units=units,estimate=estimate,unknown=0,stale=0,
                fillID=fillID,fillCount=count,fill=fill,fillFavor=fillID and rewards[fillID] or 0,
                notarizeCount=notarize,ownedNotarize=useOwned,buyCrateID=buyID,buyCrateCount=remaining,
                completed=completed,receiptsToBuy=receipts,ownedReceipts=stock[262902] or 0,
                sealedCount=sealedCount,sealedFavor=sealedFavor,favorGap=favorGap,
                favorAfter=input.favor+sealedFavor+(fillID and count*rewards[fillID] or 0)-receipts*H.RECEIPT_COST,
                remaining=input.remaining,repEach=input.repEach,excluded=excluded}
        end
    end
    if not best then return failed("HONORED_PRICES") end
    local signature={input.remaining,input.favor,input.repEach,best.fillID or 0,best.fillCount,notarize,receipts,completed,sealedFavor}
    for _,row in ipairs(best.rows) do signature[#signature+1]=row.itemID..":"..row.needed..":"..row.have end
    best.signature=table.concat(signature,";")
    return best
end

function H.Input()
    local faction=UnitFactionGroup("player")
    local id=faction=="Horde" and 2587 or (faction=="Alliance" and 2586)
    local rep=id and C_Reputation and C_Reputation.GetFactionDataByID(id)
    local favor=C_CurrencyInfo and C_CurrencyInfo.GetCurrencyInfo(H.FAVOR_ID)
    if not rep or not favor or not number(rep.currentStanding) or not number(favor.quantity) then return nil end
    local repEach=50
    if P.charDB then repEach=P.charDB.receiptRep end
    return {remaining=math.max(0,9000-rep.currentStanding),reaction=rep.reaction,favor=favor.quantity,
        name=rep.name,repEach=repEach}
end

function H.Plan()
    local _,stock=P.Shopping.Snapshot()
    return H.Build(H.Input(),stock,P.Adapter.Price)
end
