local _, P = ...
P.Notarize = { RECEIPT_ID = 262902, RESULT_ID = 262917 }
local N = P.Notarize

-- Value each empty crate at its cheapest COMPLETE fill, then take the highest.
-- Stack size and owned materials do not change the value of one conversion.
function N.Select(crates, getQuote)
    local result = { count=0, missing=0, stale=0 }
    local quotes = {}
    for _, crate in ipairs(crates) do
        local entry = P.Catalog[crate.itemID]
        if entry and entry.kind == "crate" then
            result.count = result.count + 1
            local quote = quotes[crate.itemID]
            if not quote then quote = getQuote(entry) or {}; quotes[crate.itemID] = quote end
            if not quote.complete or not quote.best then result.missing = result.missing + 1
            elseif quote.stale ~= 0 then result.stale = result.stale + 1
            else
                local best = result.best
                local cost = quote.best.cost
                local locked = not not crate.isLocked
                if not best or cost > best.cost or (cost == best.cost and
                    ((best.isLocked and not locked) or (best.isLocked == locked and
                    (crate.itemID < best.itemID or (crate.itemID == best.itemID and
                    (crate.bag < best.bag or (crate.bag == best.bag and crate.slot < best.slot))))))) then
                    result.best = {itemID=crate.itemID, name=entry.name, bag=crate.bag, slot=crate.slot,
                        isLocked=locked, cost=cost}
                end
            end
        end
    end
    if result.count == 0 then result.reason = "empty"
    elseif result.missing > 0 then result.reason = "prices"
    elseif result.stale > 0 then result.reason = "stale"
    elseif not result.best or result.best.isLocked then result.reason = "locked"
    else result.target = result.best end
    return result
end

function N.Quote()
    local crates = {}
    for _, bag in ipairs(P.Adapter.Bags()) do
        for slot=1,C_Container.GetContainerNumSlots(bag) do
            local info = C_Container.GetContainerItemInfo(bag,slot)
            local entry = info and P.Catalog[info.itemID]
            if entry and entry.kind == "crate" then
                crates[#crates+1] = {itemID=info.itemID,bag=bag,slot=slot,isLocked=info.isLocked}
            end
        end
    end
    return N.Select(crates, function(entry)
        return P.Engine.Compare(entry,P.Adapter.Price,function() return 0,nil end,3)
    end)
end

function N.Plan(receipt, quote, context)
    if not receipt or receipt.itemID ~= N.RECEIPT_ID or receipt.isLocked then return nil end
    if not context.enabled or not context.autoNotarize or context.combat or context.modifier or
        context.cursor or context.targeting or context.service then return nil end
    local target = quote and quote.target
    if not target then return nil end
    -- crate* is the existing secure-use source contract; here the source is the receipt.
    return {crateBag=receipt.bag,crateSlot=receipt.slot,crateID=N.RECEIPT_ID,
        targetBag=target.bag,targetSlot=target.slot,targetID=target.itemID,quantity=1,cost=target.cost}
end
