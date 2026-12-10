local _,P=...
P.Darkmoon={CURRENCY_ID=515,FACTION_ID=909,REP_CAP=8999}
local D=P.Darkmoon
-- Independent factual catalog. Sources and cap conventions: research/darkmoon-sources.md.
local tiers={{1,1,500},{4,10,1100},{8,20,1700},{12,30,2500},{20,40,8999}}
D.Catalog={}
local function add(t,id,qty,name,npc)
    local tier=tiers[t]
    D.Catalog[#D.Catalog+1]={itemID=id,quantity=qty,name=name,tickets=tier[1],level=tier[2],cap=tier[3],tier=t,npc=npc}
end
add(1,2309,3,"Embossed Leather Boots","Chronos")
add(2,2314,3,"Toughened Leather Armor","Chronos")
add(3,5739,3,"Barbaric Harness","Chronos")
add(4,8185,1,"Turtle Scale Leggings","Chronos")
add(5,15564,8,"Rugged Armor Kit","Chronos")
add(1,3240,10,"Coarse Weightstone","Kerri Hicks")
add(2,3486,7,"Heavy Grinding Stone","Kerri Hicks")
add(3,3835,3,"Green Iron Bracers","Kerri Hicks")
add(4,7945,1,"Big Black Mace","Kerri Hicks")
add(5,12644,8,"Dense Grinding Stone","Kerri Hicks")
add(1,4363,5,"Copper Modulator","Rinling")
add(2,4375,7,"Whirring Bronze Gizmo","Rinling")
add(3,9313,36,"Green Firework","Rinling")
add(4,11590,6,"Mechanical Repair Kit","Rinling")
add(5,15994,6,"Thorium Widget","Rinling")
add(1,5134,5,"Small Furry Paw","Yebb Neblegear")
add(2,11407,5,"Torn Bear Pelt","Yebb Neblegear")
add(3,11408,5,"Soft Bushy Tail","Yebb Neblegear")
add(4,4582,5,"Vibrant Plume","Yebb Neblegear")
add(5,11404,10,"Evil Bat Eye","Yebb Neblegear")
add(5,19933,10,"Glowing Scorpid Blood","Yebb Neblegear")
-- Opt-in materials mode: arrange a crafter; no assumption that this character knows recipes.
D.Recipes={
 [12644]={skill=250,profession="Blacksmithing",output=1,mats={{12365,4,"Dense Stone"}}},
 [15994]={skill=260,profession="Engineering",output=1,mats={{12359,3,"Thorium Bar"},{14047,1,"Runecloth"}}},
 [15564]={skill=250,profession="Leatherworking",output=1,mats={{8170,5,"Rugged Leather"}}},
}
local function valid(n) return type(n)=="number" and n==n and n<math.huge and n>=0 end
local function integer(n) return valid(n) and n==math.floor(n) end
local function fresh(p,a) return valid(p) and p>0 and valid(a) and a<=3 end
local function fail(key) return {error=key,rows={},routes={},blocked={},units=0,estimate=0,signature=""} end
function D.Defaults()
    local db=P.charDB
    if D.defaultsDB==db and type(db.darkmoon)=="table" then return db.darkmoon end
    D.defaultsDB=db
    if type(db.darkmoon)~="table" then db.darkmoon={} end
    local s=db.darkmoon
    if s.mode~="tickets" and s.mode~="reputation" then s.mode="tickets" end
    if not integer(s.tickets) or s.tickets>10000 then s.tickets=1200 end
    if not integer(s.reputation) or s.reputation>42000 then s.reputation=1000 end
    if not integer(s.repEach) or s.repEach<1 or s.repEach>1000 then s.repEach=100 end
    return s
end
function D.Build(input,stock,getPrice,catalog,getBulkPrice)
    if not input or not valid(input.standing) or not integer(input.ownedTickets) or not integer(input.level) then return fail("DM_UNAVAILABLE") end
    if (input.mode~="tickets" and input.mode~="reputation") or not integer(input.target) or input.target>(input.mode=="tickets" and 10000 or 42000) or
        not integer(input.repEach) or input.repEach<1 or input.repEach>1000 then return fail("DM_BAD_INPUT") end
    local need=input.mode=="tickets" and math.max(0,input.target-input.ownedTickets) or input.target
    if need==0 then return fail("DM_DONE") end
    if input.mode=="reputation" and input.standing+need>D.REP_CAP then return fail("DM_CAP") end
    local routes,excluded={},0
    local short=0
    local quotes={}
    local function price(id)
        if not quotes[id] then local p,a=getPrice(id); quotes[id]={p,a} end
        return quotes[id][1],quotes[id][2]
    end
    local function have(id) return input.useOwned~=false and (stock[id] or 0) or 0 end
    for _,entry in ipairs(catalog or D.Catalog) do
        local count=math.ceil(need/(input.mode=="tickets" and entry.tickets or input.repEach))
        local available=math.max(0,math.ceil((entry.cap-input.standing)/input.repEach))
        if input.level>=entry.level and (input.mode=="tickets" and entry.tier==5 or count<=available) and
            (input.mode~="reputation" or input.standing+need<=entry.cap) then
            local total=count*entry.quantity
            local recipe=input.crafting and D.Recipes[entry.itemID]
            for variant=1,(recipe and 2 or 1) do
                local r={entry=entry,count=count,rows={},blocked={},estimate=0,units=0,unknown=0,stale=0,age=0,liveRows=0,estimatedRows=0,
                    tickets=count*entry.tickets,repGain=math.min(count,available)*input.repEach,crafting=variant==2,
                    key=entry.itemID..":"..variant,needed=total,have=have(entry.itemID)}
                r.repGain=math.max(0,math.min(r.repGain,entry.cap-input.standing))
                local function row(id,n,name)
                    local owned=have(id); local missing=math.max(0,n-owned); local p,a=price(id)
                    local known=fresh(p,a)
                    local bulk,kind,available
                    if missing>0 and getBulkPrice then bulk,kind,available=getBulkPrice(id,missing) end
                    if kind=="live" and (not valid(bulk) or bulk<=0) then kind=nil end
                    if missing>0 and (kind=="short" or (kind~="live" and not known)) then
                        r.unknown=r.unknown+1
                        r.blocked[#r.blocked+1]={itemID=id,reason=kind=="short" and "stock" or "prices"}
                        if kind=="short" then r.short=true end
                    end
                    local cost=missing==0 and 0 or (kind=="live" and bulk or (kind~="short" and known and missing*p or nil))
                    r.rows[#r.rows+1]={itemID=id,name=name,needed=n,have=owned,missing=missing,cost=cost,unit=known and p or nil,priceKind=kind=="live" and "live" or "estimate",available=available}
                    r.units=r.units+missing; r.estimate=r.estimate+(cost or 0)
                    if missing>0 then
                        if kind=="live" then r.liveRows=r.liveRows+1
                        else r.estimatedRows=r.estimatedRows+1; if known then r.age=math.max(r.age,a) end end
                    end
                end
                if r.crafting then
                    r.recipe=recipe; r.crafts=math.ceil(math.max(0,total-r.have)/recipe.output)
                    for _,mat in ipairs(recipe.mats) do row(mat[1],r.crafts*mat[2],mat[3]) end
                else row(entry.itemID,total,entry.name) end
                if r.unknown==0 then
                    -- Export identity is the missing shopping list, not its changing quote.
                    local sig={r.key}
                    for _,v in ipairs(r.rows) do sig[#sig+1]=v.itemID..":"..v.missing end
                    r.signature=table.concat(sig,";"); routes[#routes+1]=r
                else excluded=excluded+1; if r.short then short=short+1 end end
            end
        end
    end
    table.sort(routes,function(a,b)
        if a.estimate~=b.estimate then return a.estimate<b.estimate end
        if a.count~=b.count then return a.count<b.count end
        return a.key<b.key
    end)
    if #routes==0 then return fail(short>0 and "DM_SHORT" or "DM_PRICES") end
    local chosen=routes[1]
    for _,r in ipairs(routes) do if r.key==input.selected then chosen=r; break end end
    -- Shallow copy: avoid making the first route recursively own its own route list.
    local result={}
    for k,v in pairs(chosen) do result[k]=v end
    result.routes=routes; result.excluded=excluded; result.best=chosen==routes[1]; result.need=need; result.short=short
    result.ticketAfter=input.ownedTickets+chosen.tickets
    result.standingAfter=input.standing+chosen.repGain
    return result
end
function D.Input()
    local s=D.Defaults()
    local rep=C_Reputation and C_Reputation.GetFactionDataByID(D.FACTION_ID)
    local tickets=C_CurrencyInfo and C_CurrencyInfo.GetCurrencyInfo(D.CURRENCY_ID)
    if not rep or not tickets then return nil end
    return {mode=s.mode,target=s[s.mode],repEach=s.repEach,standing=rep.currentStanding,
        ownedTickets=tickets.quantity,level=UnitLevel("player"),useOwned=P.db.darkmoonUseOwned,
        crafting=P.db.darkmoonCrafting,selected=D.selected}
end
function D.Plan()
    local _,stock=P.Shopping.Snapshot()
    return D.Build(D.Input(),stock,P.Adapter.Price,nil,P.DarkmoonPrices and P.DarkmoonPrices.Quote)
end
function D.ExportState(plan)
    if plan.error then return false,plan.error end
    if plan.units==0 then return false,"SHOP_NOTHING" end
    if InCombatLockdown() then return false,"SHOP_COMBAT" end
    local api=Auctionator and Auctionator.API and Auctionator.API.v1
    if not api or not api.MultiSearchAdvanced then return false,"SHOP_PROVIDER" end
    if not P.Shopping.IsAuctionOpen() then return false,"SHOP_OPEN_AH" end
    if P.Shopping.PurchaseDialogOpen() then return false,"SHOP_FINISH_PURCHASE" end
    if P.Shopping.sentSignature=="darkmoon:"..plan.signature then return false,"SHOP_ALREADY_SENT" end
    return true,"SHOP_REVIEW"
end
