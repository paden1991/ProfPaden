local _,P=...
local D,L=P.Darkmoon,P.L
local w
local function label(parent,font,x,y,width)
    local t=parent:CreateFontString(nil,"OVERLAY",font)
    t:SetPoint("TOPLEFT",x,y); t:SetWidth(width); t:SetJustifyH("LEFT"); t:SetWordWrap(false)
    return t
end
local function money(n) return GetMoneyString(math.floor((n or 0)+.5),true) end
local function quote(plan)
    return (plan.estimatedRows and plan.estimatedRows>0 and "~ " or "")..money(plan.estimate)
end
local function itemName(id,fallback) return C_Item.GetItemNameByID(id) or fallback or tostring(id) end
local function rule(parent,y)
    local t=parent:CreateTexture(nil,"ARTWORK"); t:SetColorTexture(.62,.46,.17,.7)
    t:SetPoint("TOPLEFT",20,y); t:SetSize(600,1)
end
local function tip(frame,heading,body)
    frame:SetScript("OnEnter",function(self)
        GameTooltip:SetOwner(self,"ANCHOR_RIGHT"); GameTooltip:AddLine(heading,1,.82,.34)
        GameTooltip:AddLine(body,1,1,1,true); GameTooltip:Show()
    end)
    frame:SetScript("OnLeave",function() GameTooltip:Hide() end)
end
local function button(parent,name,x,y,width,title,fn)
    local b=CreateFrame("Button",name,parent,"UIPanelButtonTemplate")
    b:SetPoint("TOPLEFT",x,y); b:SetSize(width,26); b:SetText(title); b:SetScript("OnClick",fn)
    return b
end
local function changed()
    D.notice=nil; D.selected=nil
    if w then w.scroll:SetVerticalScroll(0) end
    D.Refresh()
end
function D.Refresh()
    if not w or not w:IsShown() then return end
    local s=D.Defaults(); local input=D.Input(); local plan=D.Plan()
    w.plan=plan
    w.tickets:SetEnabled(s.mode~="tickets"); w.reputation:SetEnabled(s.mode~="reputation")
    w.goalLabel:SetText(s.mode=="tickets" and L.DM_TICKET_GOAL or L.DM_REP_GOAL)
    w.held:SetText(input and string.format(L.DM_HELD,input.ownedTickets) or L.DM_WAITING)
    w.bonusLabel:SetShown(s.mode=="reputation"); w.bonus:SetShown(s.mode=="reputation")
    w.owned:SetChecked(P.db.darkmoonUseOwned); w.crafting:SetChecked(P.db.darkmoonCrafting)
    for i,b in ipairs(w.presets) do
        local v=(s.mode=="tickets" and {40,200,1200} or {500,1000,5000})[i]
        b.value=v; b:SetText(tostring(v))
    end
    local valid=not plan.error
    w.recommend:SetText(valid and (plan.best and L.DM_LOWEST or L.DM_SELECTED) or L.DM_TITLE)
    w.item:SetText(valid and itemName(plan.entry.itemID,plan.entry.name) or L[plan.error])
    w.item:SetWordWrap(not valid); w.item:SetWidth(valid and 365 or 560)
    w.cost:SetText(valid and quote(plan) or "")
    w.costLabel:SetText(valid and (plan.estimatedRows>0 and (plan.liveRows>0 and L.DM_MIXED_PRICE or L.DM_FLOOR_PRICE) or (plan.liveRows>0 and L.DM_LIVE_PRICE or L.DM_ADDITIONAL)) or "")
    w.summary:SetText(valid and string.format(L.DM_HANDINS,plan.count,plan.entry.tickets) or "")
    w.icon:SetShown(valid)
    if valid then
        w.icon:SetTexture(C_Item.GetItemIconByID(plan.entry.itemID) or 134400)
        w.item:ClearAllPoints(); w.item:SetPoint("TOPLEFT",w.recommendBox,64,-30)
        w.summary:SetText(w.summary:GetText()..(plan.crafting and L.DM_CRAFT_TAG or ""))
    else w.item:ClearAllPoints(); w.item:SetPoint("TOPLEFT",w.recommendBox,12,-29) end
    for i,r in ipairs(plan.routes) do
        local row=w.comparisons[i]
        if not row then
            row=CreateFrame("Button",nil,w.content); row:SetSize(566,28); row:SetPoint("TOPLEFT",0,-(i-1)*28)
            row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
            row.mark=row:CreateTexture(nil,"ARTWORK"); row.mark:SetColorTexture(1,.78,.2,1)
            row.mark:SetSize(3,23); row.mark:SetPoint("LEFT",0,0)
            row.name=label(row,"GameFontHighlight",9,-6,345)
            row.qty=label(row,"GameFontHighlight",362,-6,60); row.qty:SetJustifyH("RIGHT")
            row.cost=label(row,"GameFontHighlight",430,-6,133); row.cost:SetJustifyH("RIGHT")
            row:SetScript("OnClick",function(self) D.selected=self.route.key; D.notice=nil; D.Refresh() end)
            row:SetScript("OnEnter",function(self)
                local route=self.route
                GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
                GameTooltip:AddLine(itemName(route.entry.itemID,route.entry.name),1,.82,.34)
                GameTooltip:AddLine(string.format(L.DM_ROUTE_DETAIL,route.entry.quantity,route.entry.npc,route.tickets,route.repGain),1,1,1,true)
                GameTooltip:AddLine(string.format(L.DM_AGE,route.age),.7,.7,.7,true)
                GameTooltip:AddLine(route.estimatedRows>0 and L.DM_DEPTH_HELP or L.DM_LIVE_HELP,.8,.8,.8,true)
                if route.crafting then
                    GameTooltip:AddLine(string.format(L.DM_CRAFT_DETAIL,route.crafts,route.recipe.profession,route.recipe.skill),1,.82,.34,true)
                end
                GameTooltip:Show()
            end)
            row:SetScript("OnLeave",function() GameTooltip:Hide() end)
            w.comparisons[i]=row
        end
        row.route=r; row.name:SetText(itemName(r.entry.itemID,r.entry.name)..(r.crafting and L.DM_CRAFT_TAG or ""))
        row.qty:SetText(r.units); row.cost:SetText(quote(r)); row.mark:SetShown(r.key==plan.key); row:Show()
    end
    for i=#plan.routes+1,#w.comparisons do w.comparisons[i]:Hide() end
    w.content:SetHeight(math.max(1,#plan.routes*28))
    for i,row in ipairs(w.shopping) do
        local r=plan.rows[i]
        row.name:SetText(r and itemName(r.itemID,r.name) or "")
        row.qty:SetText(r and tostring(r.missing) or "")
        row.cost:SetText(r and ((r.missing>0 and r.priceKind~="live" and "~ " or "")..money(r.cost)) or "")
        row.detail:SetText(r and string.format(L.DM_MATERIALS,r.needed,r.have) or "")
    end
    w.result:SetText(valid and string.format(L.DM_RESULT,input.ownedTickets,plan.ticketAfter,plan.repGain) or "")
    w.scope:SetText(valid and string.format(L.DM_SCOPE,plan.excluded) or "")
    local enabled,key=D.ExportState(plan)
    w.export:SetEnabled(enabled); w.status:SetText(D.notice or L[key])
end
function D.Toggle()
    if not w then
        D.Defaults()
        w=CreateFrame("Frame","PadenCratesDarkmoonFrame",UIParent,"BackdropTemplate")
        D.window=w
        w:SetSize(640,610); w:SetPoint("CENTER"); w:SetFrameStrata("DIALOG"); w:SetClampedToScreen(true)
        w:SetBackdrop({bgFile="Interface\\DialogFrame\\UI-DialogBox-Background",edgeFile="Interface\\DialogFrame\\UI-DialogBox-Border",tile=true,tileSize=32,edgeSize=24,insets={left=6,right=6,top=6,bottom=6}})
        w:SetBackdropBorderColor(.85,.67,.31,1)
        local opaque=w:CreateTexture(nil,"BACKGROUND",nil,-8)
        opaque:SetColorTexture(.025,.022,.018,1); opaque:SetPoint("TOPLEFT",7,-7); opaque:SetPoint("BOTTOMRIGHT",-7,7)
        w:EnableMouse(true); w:SetMovable(true); w:RegisterForDrag("LeftButton")
        w:SetScript("OnDragStart",function(self) self:StartMoving() end)
        w:SetScript("OnDragStop",function(self) self:StopMovingOrSizing() end)
        label(w,"GameFontNormalLarge",22,-19,578):SetText(L.DM_TITLE)
        local close=CreateFrame("Button",nil,w,"UIPanelCloseButton"); close:SetPoint("TOPRIGHT",-4,-4)
        w.tickets=button(w,nil,20,-50,115,L.DM_TICKETS,function() D.Defaults().mode="tickets"; w.goal:SetText(tostring(D.Defaults().tickets)); changed() end)
        w.reputation=button(w,nil,142,-50,130,L.DM_REPUTATION,function() D.Defaults().mode="reputation"; w.goal:SetText(tostring(D.Defaults().reputation)); changed() end)
        w.tickets:SetDisabledFontObject(GameFontNormal); w.reputation:SetDisabledFontObject(GameFontNormal)
        label(w,"GameFontDisableSmall",425,-59,195):SetText(L.DM_PROVIDER)
        rule(w,-81)
        w.goalLabel=label(w,"GameFontNormal",22,-95,145)
        w.goal=CreateFrame("EditBox","PadenCratesDarkmoonGoal",w,"InputBoxTemplate")
        w.goal:SetSize(100,24); w.goal:SetPoint("TOPLEFT",174,-87); w.goal:SetAutoFocus(false); w.goal:SetNumeric(true); w.goal:SetMaxLetters(5)
        w.goal:SetText(tostring(D.Defaults()[D.Defaults().mode]))
        w.goal:SetScript("OnTextChanged",function(self,user)
            if user then local s=D.Defaults(); s[s.mode]=tonumber(self:GetText()) or false; changed() end
        end)
        w.held=label(w,"GameFontHighlight",300,-95,170)
        w.bonusLabel=label(w,"GameFontNormalSmall",472,-93,85); w.bonusLabel:SetText(L.DM_REP_EACH)
        w.bonus=CreateFrame("EditBox","PadenCratesDarkmoonReward",w,"InputBoxTemplate")
        w.bonus:SetSize(48,24); w.bonus:SetPoint("TOPLEFT",565,-87); w.bonus:SetAutoFocus(false); w.bonus:SetNumeric(true); w.bonus:SetMaxLetters(4)
        w.bonus:SetText(tostring(D.Defaults().repEach))
        w.bonus:SetScript("OnTextChanged",function(self,user) if user then D.Defaults().repEach=tonumber(self:GetText()) or false; changed() end end)
        for _,edit in ipairs({w.goal,w.bonus}) do
            edit:SetScript("OnEnterPressed",function(self) self:ClearFocus(); D.Refresh() end)
            edit:SetScript("OnEscapePressed",function(self) self:ClearFocus(); w:Hide() end)
            edit:SetScript("OnTabPressed",function(self) if w.bonus:IsShown() then (self==w.goal and w.bonus or w.goal):SetFocus() else self:ClearFocus() end end)
        end
        tip(w.bonus,L.DM_REP_EACH,L.DM_BONUS_HELP)
        w.presets={}
        for i=1,3 do w.presets[i]=button(w,nil,174+(i-1)*69,-118,62,"",function(self)
            local s=D.Defaults(); s[s.mode]=self.value; w.goal:SetText(tostring(self.value)); changed()
        end) end
        local function check(name,x,title,key,help)
            local b=CreateFrame("CheckButton",name,w,"UICheckButtonTemplate"); b:SetSize(24,24); b:SetPoint("TOPLEFT",x,-147)
            b.Text:SetText(title); b:SetScript("OnClick",function(self) P.db[key]=not not self:GetChecked(); changed() end)
            tip(b,title,help); return b
        end
        w.owned=check("PadenCratesDarkmoonOwned",20,L.DM_USE_OWNED,"darkmoonUseOwned",L.DM_OWNED_HELP)
        w.crafting=check("PadenCratesDarkmoonCrafting",300,L.DM_CRAFTING,"darkmoonCrafting",L.DM_CRAFT_HELP)
        w.recommendBox=CreateFrame("Frame",nil,w,"BackdropTemplate"); w.recommendBox:SetPoint("TOPLEFT",20,-180); w.recommendBox:SetSize(600,79)
        w.recommendBox:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
        w.recommendBox:SetBackdropColor(.03,.13,.04,.8); w.recommendBox:SetBackdropBorderColor(.3,.55,.23,1)
        w.recommend=label(w.recommendBox,"GameFontNormal",12,-9,570)
        w.icon=w.recommendBox:CreateTexture(nil,"ARTWORK"); w.icon:SetSize(39,39); w.icon:SetPoint("TOPLEFT",13,-29)
        w.item=label(w.recommendBox,"GameFontHighlight",64,-30,365)
        w.summary=label(w.recommendBox,"GameFontHighlightSmall",64,-52,350)
        w.cost=label(w.recommendBox,"GameFontNormalLarge",425,-28,162); w.cost:SetJustifyH("RIGHT")
        w.costLabel=label(w.recommendBox,"GameFontDisableSmall",425,-53,162); w.costLabel:SetJustifyH("RIGHT")
        label(w,"GameFontNormalSmall",29,-272,345):SetText(L.DM_TURNIN)
        label(w,"GameFontNormalSmall",402,-272,60):SetText(L.SHOP_BUY)
        label(w,"GameFontNormalSmall",497,-272,100):SetText(L.SHOP_COST)
        w.scroll=CreateFrame("ScrollFrame",nil,w,"UIPanelScrollFrameTemplate"); w.scroll:SetPoint("TOPLEFT",23,-291); w.scroll:SetSize(570,86)
        w.content=CreateFrame("Frame",nil,w.scroll); w.content:SetSize(566,1); w.scroll:SetScrollChild(w.content); w.comparisons={}
        rule(w,-385); label(w,"GameFontNormal",22,-394,350):SetText(L.DM_SHOPPING)
        w.shopping={}
        for i=1,2 do
            local y=-416-(i-1)*34
            w.shopping[i]={name=label(w,"GameFontHighlight",25,y,355),qty=label(w,"GameFontHighlight",395,y,55),cost=label(w,"GameFontHighlight",475,y,138),detail=label(w,"GameFontDisableSmall",25,y-16,430)}
            w.shopping[i].cost:SetJustifyH("RIGHT")
        end
        rule(w,-486)
        w.result=label(w,"GameFontNormal",23,-496,592)
        w.scope=label(w,"GameFontDisableSmall",23,-515,592)
        w.status=label(w,"GameFontHighlightSmall",23,-535,590); w.status:SetWordWrap(true); w.status:SetHeight(28)
        button(w,nil,22,-573,135,L.DM_REFRESH,function() D.notice=nil; D.Refresh() end)
        w.export=button(w,nil,361,-573,255,L.HONORED_EXPORT,function()
            local ok,key=P.Shopping.Send(D.Plan,"darkmoon:"); D.notice=L[key]; D.Refresh()
            if ok then print(L.SHOP_SENT) end
        end)
        tip(w.recommendBox,L.DM_LOWEST,L.DM_COMPARE_HELP)
        UISpecialFrames[#UISpecialFrames+1]="PadenCratesDarkmoonFrame"
        w:SetScript("OnHide",function() w.goal:ClearFocus(); w.bonus:ClearFocus(); GameTooltip:Hide() end)
        w:SetScript("OnUpdate",function(self,elapsed)
            self.priceElapsed=(self.priceElapsed or 0)+elapsed
            if self.priceElapsed>=1 then
                self.priceElapsed=0
                if P.DarkmoonPrices and P.DarkmoonPrices.Expire() then D.Refresh() end
            end
        end)
        w:Hide()
    end
    if w:IsShown() then w:Hide() else
        for _,entry in ipairs(D.Catalog) do C_Item.RequestLoadItemDataByID(entry.itemID) end
        w:Show(); D.notice=nil; D.Refresh()
    end
end
