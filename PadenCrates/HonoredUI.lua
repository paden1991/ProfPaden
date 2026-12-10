local _,P=...
local H,L=P.Honored,P.L
local window
local function text(parent,font,x,y,width)
    local t=parent:CreateFontString(nil,"OVERLAY",font)
    t:SetPoint("TOPLEFT",x,y); t:SetWidth(width); t:SetJustifyH("LEFT"); t:SetWordWrap(true)
    return t
end
local function name(id) return (C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)) or (P.Catalog[id] and P.Catalog[id].name) or tostring(id) end
local function money(n) return GetMoneyString(math.floor(n+.5),true) end

function H.Refresh()
    if not window or not window:IsShown() then return end
    local input,plan=H.Input(),H.Plan()
    window.progress:SetText(input and string.format(L.HONORED_PROGRESS,input.name or "",input.remaining,input.favor) or L.HONORED_UNAVAILABLE)
    window.stage1:SetText(""); window.stage2:SetText(""); window.stage3:SetText(""); window.credit:SetText(""); window.total:SetText("")
    local status=plan.error and L[plan.error]
    for _,heading in ipairs(window.headings) do heading:SetShown(not plan.error) end
    if plan.error then window.stage1:SetText(L[plan.error]) end
    if not plan.error then
        window.stage1:SetText(plan.fillCount>0 and string.format(L.HONORED_FILL,plan.fillCount,name(plan.fillID),
            plan.fill.quantity*plan.fillCount,plan.fill.name,plan.fillCount*plan.fillFavor,plan.fillFavor) or L.HONORED_NO_FILL)
        window.stage2:SetText(string.format(L.HONORED_BUY_RECEIPTS,plan.receiptsToBuy,plan.receiptsToBuy*H.RECEIPT_COST,plan.ownedReceipts))
        window.stage3:SetText(string.format(L.HONORED_CONVERT,plan.notarizeCount,plan.repEach,plan.completed))
        window.credit:SetText(string.format(L.HONORED_CREDIT,plan.sealedCount,plan.sealedFavor,plan.favorAfter))
        window.total:SetText(L.HONORED_TOTAL..money(plan.estimate))
        status=L.HONORED_SCOPE
        if plan.excluded>0 then status=status.." "..string.format(L.HONORED_EXCLUDED,plan.excluded) end
        if plan.units==0 then status=L.HONORED_OWNED
        elseif P.Shopping.sentSignature=="honored:"..plan.signature then status=L.SHOP_ALREADY_SENT
        elseif not P.Shopping.IsAuctionOpen() then status=L.SHOP_OPEN_AH end
    end
    for i,row in ipairs(plan.rows) do
        local view=window.rows[i]
        if not view then
            view=CreateFrame("Frame",nil,window.content); view:SetSize(520,36); view:SetPoint("TOPLEFT",0,-(i-1)*36)
            view.name=text(view,"GameFontHighlightSmall",0,0,320)
            view.quantity=text(view,"GameFontHighlightSmall",325,0,55)
            view.cost=text(view,"GameFontHighlightSmall",385,0,130); view.cost:SetJustifyH("RIGHT")
            view.have=text(view,"GameFontDisableSmall",0,-16,510); window.rows[i]=view
        end
        view.name:SetText(name(row.itemID)); view.quantity:SetText(tostring(row.missing))
        view.cost:SetText(row.missing==0 and L.SHOP_READY or money(row.cost))
        view.have:SetText(string.format(L.SHOP_ROW_COUNTS,row.needed,row.have)); view:Show()
    end
    for i=#plan.rows+1,#window.rows do window.rows[i]:Hide() end
    window.content:SetHeight(math.max(1,#plan.rows*36))
    local api=Auctionator and Auctionator.API and Auctionator.API.v1
    local enabled=not plan.error and plan.units>0 and P.Shopping.IsAuctionOpen() and not InCombatLockdown() and
        api and type(api.MultiSearchAdvanced)=="function" and P.Shopping.sentSignature~="honored:"..plan.signature
    window.export:SetEnabled(not not enabled)
    if not plan.error and plan.units>0 then
        if not api or type(api.MultiSearchAdvanced)~="function" then status=L.SHOP_PROVIDER
        elseif InCombatLockdown() then status=L.SHOP_COMBAT end
    end
    window.status:SetText(H.notice or status or "")
end

function H.Toggle()
    if not window then
        window=CreateFrame("Frame","PadenCratesHonoredFrame",UIParent,"BasicFrameTemplateWithInset")
        window:SetSize(580,620); window:SetPoint("CENTER"); window:SetFrameStrata("DIALOG")
        window:SetClampedToScreen(true); window:SetMovable(true); window:EnableMouse(true)
        window:RegisterForDrag("LeftButton")
        window:SetScript("OnDragStart",function(self) self:StartMoving() end)
        window:SetScript("OnDragStop",function(self) self:StopMovingOrSizing() end)
        window.TitleText:SetText(L.HONORED_TITLE)
        window.progress=text(window,"GameFontHighlight",18,-36,540)
        text(window,"GameFontNormalSmall",18,-78,190):SetText(L.HONORED_REP_LABEL)
        window.rate=CreateFrame("EditBox",nil,window,"InputBoxTemplate")
        window.rate:SetSize(54,24); window.rate:SetPoint("TOPLEFT",214,-71); window.rate:SetAutoFocus(false)
        window.rate:SetNumeric(true); window.rate:SetMaxLetters(4); window.rate:SetText(tostring(P.charDB.receiptRep))
        window.rate:SetScript("OnTextChanged",function(self,user)
            if user then P.charDB.receiptRep=tonumber(self:GetText()) or false; H.notice=nil; H.Refresh() end
        end)
        window.rate:SetScript("OnEnterPressed",function(self) self:ClearFocus() end)
        window.rate:SetScript("OnEscapePressed",function(self) self:ClearFocus(); window:Hide() end)
        text(window,"GameFontDisableSmall",287,-77,270):SetText(L.HONORED_REP_HELP)
        window.headings={}
        local function heading(label,y)
            local h=text(window,"GameFontNormal",18,y,540); h:SetText(label)
            window.headings[#window.headings+1]=h
        end
        heading(L.HONORED_STAGE1,-113)
        window.stage1=text(window,"GameFontHighlightSmall",18,-134,540)
        heading(L.HONORED_STAGE2,-184)
        window.stage2=text(window,"GameFontHighlightSmall",18,-205,540)
        heading(L.HONORED_STAGE3,-240)
        window.stage3=text(window,"GameFontHighlightSmall",18,-261,540)
        window.credit=text(window,"GameFontDisableSmall",18,-297,540)
        window.total=text(window,"GameFontNormal",18,-325,540)
        text(window,"GameFontDisableSmall",18,-351,320):SetText(L.HONORED_SHOPPING)
        text(window,"GameFontDisableSmall",343,-351,55):SetText(L.SHOP_BUY)
        local cost=text(window,"GameFontDisableSmall",403,-351,130); cost:SetText(L.SHOP_COST); cost:SetJustifyH("RIGHT")
        local scroll=CreateFrame("ScrollFrame",nil,window,"UIPanelScrollFrameTemplate")
        scroll:SetPoint("TOPLEFT",18,-374); scroll:SetPoint("BOTTOMRIGHT",-36,105)
        window.content=CreateFrame("Frame",nil,scroll); window.content:SetSize(520,1); scroll:SetScrollChild(window.content); window.rows={}
        window.status=text(window,"GameFontHighlightSmall",18,-525,540)
        local function button(label,width,x,fn)
            local b=CreateFrame("Button",nil,window,"UIPanelButtonTemplate")
            b:SetSize(width,26); b:SetPoint("BOTTOMLEFT",x,16); b:SetText(label); b:SetScript("OnClick",fn); return b
        end
        button(CLOSE,80,18,function() window:Hide() end)
        button(L.SHOP_REFRESH,100,112,function() H.notice=nil; H.Refresh() end)
        window.export=button(L.HONORED_EXPORT,230,332,function()
            local ok,key=P.Shopping.Send(H.Plan,"honored:")
            H.notice=ok and L.HONORED_SENT or L[key]; H.Refresh()
            if ok then print(L.HONORED_SENT) end
        end)
        UISpecialFrames[#UISpecialFrames+1]="PadenCratesHonoredFrame"
        window:Hide()
    end
    if window:IsShown() then window:Hide() else H.notice=nil; window:Show(); H.Refresh() end
end
