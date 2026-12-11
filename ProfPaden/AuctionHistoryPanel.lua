local _,P=...
local H=P.AuctionHistory
-- English fallback for all locales; kept separate from data and calculations.
local L={title="ProfPaden • 14-day prices",select="Select an item to see its price history",empty="No history yet — scan this item in Auctionator.",
    source="Auctionator asking prices / item",latest="LATEST",average="14-DAY AVERAGE",growth="Change",week="Week / week",unknown="—",
    archive="Historical low / high only",coverage="%d / 14 days · %d observations",archiveCoverage=" · %d range days",
    help="Daily points average recorded minimum asking prices. The gold line averages covered days equally. Dashed links connect across missing days or range-only dates; no observations are invented. Muted range points are Auctionator's historical low / high, excluded from averages and growth. These are listing prices, not completed sales or a profit forecast.",
    buyWarnings="Highlight high buying prices",buyHelp="High: 10%+ above prior-day average; red at 25%+.\nRequires 3 prior observed days, one within 3 days. Today and range-only dates are excluded.\nCommodity estimates include the full quantity; equipment uses the selected offer, or lowest until selected.\nDashed lines bridge gaps. Confirm the final purchase price.",
    high="HIGH  +%.0f%%",low="BELOW  %.0f%%",normal="NEAR AVERAGE",history="LOW HISTORY",stale="OLD HISTORY",loading="LOADING OFFERS",quantity="ENTER QUANTITY",short="NOT ENOUGH STOCK",gone="OFFER UNAVAILABLE",offers="NO BUYOUT QUOTE",
    estimate="EST. BUY / ITEM",selected="SELECTED / ITEM",lowest="LOWEST / ITEM",prior="PRIOR-DAY AVERAGE",total="Total",comparison="Prior-day average: %s (%d days)",
    settings="ProfPaden - Auction history",enabled="Show 14-day auction price history",collapsed="Start with the price panel collapsed",
    settingsHelp="ProfPaden records Auctionator updates and auction-house searches. History is saved per region, ruleset / realm and faction for 14 calendar days. Works in Buy, Auctionator Shopping and Selling; PadenMarket is not required. Hiding the panel does not stop collection.",
    expand="Expand price history",collapse="Collapse price history",range="Range",observed="Observed",cached="Cached price date",point="%s\nDaily average: %s\nLow: %s  High: %s\n%d observations",rangePoint="%s\nHistorical low: %s\nHistorical high: %s\nExcluded from averages and growth."}
H.L=L
local gold={.86,.70,.37};local muted={.65,.67,.64};local cream={.94,.90,.78};local green={.38,.85,.65}
local function text(parent,value,x,y,width,font,color)
    local s=parent:CreateFontString(nil,"OVERLAY",font or "GameFontHighlightSmall");s:SetPoint("TOPLEFT",x,-y);s:SetWidth(width);s:SetJustifyH("LEFT");s:SetText(value);s:SetTextColor(unpack(color or cream));return s
end
local function tip(b,value)
    GameTooltip:SetOwner(b,"ANCHOR_TOP");GameTooltip:SetText(value,1,1,1,1,true);GameTooltip:Show()
end
function H:AuctionParent()
    return AuctionHouseFrame or AuctionFrame
end
function H:Frames()
    local parent=self:AuctionParent()
    -- parentKey frames need not have a global name in the game client.
    local sell=parent and parent.AuctionatorSellingFrame or AuctionatorSellingFrame
    local shopping=parent and parent.AuctionatorShoppingTabFrame or AuctionatorShoppingFrame
    local commodity,item=AuctionatorBuyCommodityFrame,AuctionatorBuyItemFrame
    if shopping and shopping.GetChildren and (not commodity or not item) then
        for _,child in ipairs({shopping:GetChildren()}) do
            if child.ResultsListing and child.IconAndName and child.BackButton then
                if child.DetailsContainer then commodity=child
                elseif child.BuyDialog then item=child end
            end
        end
    end
    return sell,commodity,item
end
function H:Selection()
    local s,commodity,item=self:Frames()
    if s and s:IsVisible() and s.SaleItemFrame then return s.SaleItemFrame.itemInfo,"sell",s end
    for _,f in ipairs({commodity or false,item or false}) do
        if f and f:IsVisible() then return self.buyInfo,"buy",f end
    end
    if self.NativeSelection then return self:NativeSelection() end
end
local function points(frame)
    local out={};for i=1,frame:GetNumPoints() do out[i]={frame:GetPoint(i)} end;return out
end
local function restore(frame,saved)
    frame:ClearAllPoints();for _,a in ipairs(saved) do frame:SetPoint(unpack(a)) end
end
function H:Layout(target,mode,enabled,collapsed)
    local p=self.panel
    if p.target==target and p.layoutEnabled==enabled and p.layoutCollapsed==collapsed then return end
    if p.list then restore(p.list,p.listPoints);if p.tabs then restore(p.tabs,p.tabPoints) end end
    p.target=nil;p.list=nil;p.tabs=nil;p.layoutEnabled=enabled;p.layoutCollapsed=collapsed
    if not target or not enabled then p:Hide();return end
    local native=mode=="nativeBuy"
    local list=mode=="sell" and target.CurrentPricesListing or native and target.ItemList or target.ResultsListing
    if not list or list:IsProtected() then return end
    local saved=points(list);local bottom
    for _,a in ipairs(saved) do
        if native and a[1]:find("^BOTTOM") or a[1]=="BOTTOMRIGHT" and a[2]==target and a[3]=="BOTTOMRIGHT" then bottom=a;break end
    end
    if not bottom then return end
    p.target=target;p.list=list;p.listPoints=saved
    local height=collapsed and 26 or native and 110 or 146
    p.expandedHeight=native and 110 or 146;p.compact=native
    p:SetParent(target);p:ClearAllPoints()
    p:SetFrameLevel(math.max(target:GetFrameLevel(),list:GetFrameLevel())+5)
    if native then
        p:SetPoint("BOTTOMLEFT",target,"BOTTOMLEFT",0,list:GetBottom()-target:GetBottom())
        p:SetPoint("RIGHT",target,"RIGHT",-24,0)
    else
        p:SetPoint("BOTTOMRIGHT",target,"BOTTOMRIGHT",bottom[4],bottom[5])
        if mode=="sell" then p:SetPoint("LEFT",list,"LEFT",0,0) else p:SetPoint("LEFT",target,"LEFT",0,0) end
    end
    p:SetHeight(height)
    list:SetPoint(bottom[1],bottom[2],bottom[3],bottom[4],bottom[5]+height+4)
    if mode=="sell" and target.PricesTabsContainer then
        p.tabs=target.PricesTabsContainer;p.tabPoints=points(p.tabs);p.tabs:ClearAllPoints()
        p.tabs:SetPoint("TOPLEFT",p,"BOTTOMLEFT",-3,2);p.tabs:SetPoint("RIGHT",p,"BOTTOMRIGHT",0,-18)
    end
    p.title:SetWidth(p:GetWidth()-44);p.revision=nil
end
function H:Draw(model)
    local c=self.panel.chart;local w=math.max(80,c:GetWidth()-62);local height=math.max(20,c:GetHeight()-28);local left,bottom=52,25
    for _,v in ipairs(c.lines) do v:Hide() end
    for _,v in ipairs(c.dots) do v:Hide() end
    for _,v in ipairs(c.labels) do v:Hide() end
    self.panel.empty:SetShown(#model.days==0);if #model.days==0 then return end
    local low,high
    for _,d in ipairs(model.days) do low=math.min(low or d.low,d.low);high=math.max(high or d.high,d.high) end
    local pad=math.max(1,(high-low)*.12,high*.01);low=math.max(0,low-pad);high=high+pad
    local function x(day)return left+(day-model.first)*w/13 end
    local function y(value)return bottom+(value-low)/(high-low)*height end
    local n=0
    local function line(x1,y1,x2,y2,color,size)
        n=n+1;local l=c.lines[n];if not l then l=c:CreateLine(nil,"ARTWORK");c.lines[n]=l end
        l:SetThickness(size or 1);l:SetColorTexture(unpack(color));l:SetStartPoint("BOTTOMLEFT",c,x1,y1);l:SetEndPoint("BOTTOMLEFT",c,x2,y2);l:Show()
    end
    local function label(i,value,px,py,width)
        local s=c.labels[i];if not s then s=text(c,"",0,0,width,nil,muted);c.labels[i]=s end
        s:ClearAllPoints();s:SetPoint("BOTTOMLEFT",px,py);s:SetWidth(width);s:SetText(value);s:Show()
    end
    local ticks=self.panel.compact and 1 or 2
    for i=0,ticks do
        local v=low+(high-low)*i/ticks;line(left,y(v),left+w,y(v),{.18,.20,.18,.7})
        label(i+1,v>=10000 and string.format("%.1fg",v/10000) or v>=100 and string.format("%.1fs",v/100) or string.format("%.0fc",v),0,y(v)-5,50)
    end
    for i,day in ipairs({model.first,model.first+6,model.last}) do label(3+i,date("!%d %b",day*86400),x(day)-19,6,50) end
    if model.average then for dx=0,w-1,10 do line(left+dx,y(model.average),left+math.min(w,dx+5),y(model.average),gold) end end
    for i,d in ipairs(model.days) do
        local prev=model.days[i-1]
        if prev then
            local x1,y1,x2,y2=x(prev.day),y(prev.price),x(d.day),y(d.price)
            if d.day==prev.day+1 and not d.archive and not prev.archive then line(x1,y1,x2,y2,green,2)
            else
                local length=math.max(1,math.sqrt((x2-x1)^2+(y2-y1)^2))
                local color=(d.archive or prev.archive) and muted or green
                for start=0,length-1,8 do
                    local a,b=start/length,math.min(length,start+5)/length
                    line(x1+(x2-x1)*a,y1+(y2-y1)*a,x1+(x2-x1)*b,y1+(y2-y1)*b,color,2)
                end
            end
        end
        if d.archive then line(x(d.day),y(d.low),x(d.day),y(d.high),muted,2) end
        local dot=c.dots[i]
        if not dot then
            dot=CreateFrame("Button",nil,c);dot:SetSize(14,14);dot.tex=dot:CreateTexture(nil,"OVERLAY");dot.tex:SetSize(4,4);dot.tex:SetPoint("CENTER")
            dot:SetScript("OnEnter",function(b)tip(b,b.tip)end);dot:SetScript("OnClick",function(b)tip(b,b.tip)end);dot:SetScript("OnLeave",function()GameTooltip:Hide()end);c.dots[i]=dot
        end
        dot.tex:SetColorTexture(unpack(d.archive and muted or green));dot:ClearAllPoints();dot:SetPoint("CENTER",c,"BOTTOMLEFT",x(d.day),y(d.price));dot:Show()
        dot.tip=d.archive and string.format(L.rangePoint,date("!%d %b UTC",d.day*86400),P:Money(d.low),P:Money(d.high)) or string.format(L.point,date("!%d %b UTC",d.day*86400),P:Money(d.price),P:Money(d.low),P:Money(d.high),d.n)
    end
end
function H:Refresh()
    local p=self.panel;if not p or not self.db or InCombatLockdown() then return end
    local info,mode,target=self:Selection()
    local shown=mode~=nil and self.db.options.enabled~=false
    local key=self:Key(info);local collapsed=self.db.options.collapsed==true
    if self.legacyMarket and self.legacyEnabled~=(self.db.options.enabled~=false) then
        self:Layout(nil,nil,false,collapsed)
        self.legacyEnabled=self.db.options.enabled~=false
        self.legacyMarket:LayoutSellingPanel()
    end
    self:Layout(target,mode,shown,collapsed)
    p:SetShown(shown and p.target~=nil);if not shown or not p.target then return end
    p:SetHeight(collapsed and 26 or p.expandedHeight);p.body:SetShown(not collapsed);p.toggle:SetText(collapsed and "+" or "−")
    local buying=mode=="buy" or mode=="nativeBuy"
    local quote=buying and self.BuyQuote and self:BuyQuote(info,target,mode) or nil
    if p.key==key and p.revision==self.revision and p.day==math.floor(self:Now()/86400) and p.collapsed==collapsed and p.quote==quote and p.warnEnabled==self.db.options.buyWarnings then return end
    p.quote=quote;p.warnEnabled=self.db.options.buyWarnings
    p.key=key;p.revision=self.revision;p.day=math.floor(self:Now()/86400);p.collapsed=collapsed
    local model=self:Model(key);p.model=model
    local name=info and (info.itemName or P:ItemName(info.itemID))
    p.title:SetWidth(p:GetWidth()-(buying and 204 or 44))
    p.title:SetText(L.title..(not buying and name and " · "..name or ""))
    p.signal:SetText("");p:SetBackdropBorderColor(.65,.49,.22,1)
    p.empty:SetText(key and L.empty or L.select)
    p.empty:ClearAllPoints();p.empty:SetPoint("TOPLEFT",p.chart,"TOPLEFT",8,p.compact and -14 or -30);p.empty:SetHeight(p.compact and 32 or 54)
    p.latest:SetText(model.latest and P:Money(model.latest.price) or L.unknown)
    p.average:SetText(model.average and P:Money(model.average) or L.unknown)
    p.growth:SetText(L.growth.."  "..(model.growth and string.format("%+.1f%%",model.growth) or L.unknown).."\n"..L.week.."  "..(model.weekChange and string.format("%+.1f%%",model.weekChange) or L.unknown))
    p.coverage:SetText(string.format(L.coverage,model.count,model.samples)..(model.archives>0 and string.format(L.archiveCoverage,model.archives) or ""))
    p.age:SetText(model.latest and date(model.latest.kind=="scan" and "!%d %b %H:%M UTC" or "!%d %b UTC (cache)",model.latest.at) or model.archives>0 and L.archive or "")
    p.latestLabel:SetText(L.latest);p.averageLabel:SetText(L.average);p.latest:SetTextColor(unpack(cream));p.help=L.help
    p.growth:SetShown(not p.compact)
    for _,v in ipairs({{p.latest,15,12},{p.averageLabel,39,28},{p.average,54,41}}) do
        v[1]:ClearAllPoints();v[1]:SetPoint("TOPLEFT",0,-(p.compact and v[3] or v[2]))
    end
    if quote then
        local state,delta,reference,count=self:BuyAssessment(model,quote)
        local color=state=="high" and (delta>=25 and {1,.38,.30} or {1,.73,.25}) or state=="low" and green or muted
        if self.db.options.buyWarnings~=false then
            p.signal:SetText(delta and state~="normal" and string.format(L[state],delta) or L[state] or "")
            p.signal:SetTextColor(unpack(color));if state=="high" then p:SetBackdropBorderColor(unpack(color));p.latest:SetTextColor(unpack(color)) end
        end
        p.latestLabel:SetText(L[quote.kind] or L.estimate);p.latest:SetText(quote.unit and P:Money(math.ceil(quote.unit)) or L.unknown)
        p.averageLabel:SetText(L.prior);p.average:SetText(reference and P:Money(reference) or L.unknown)
        p.growth:SetText(quote.total and L.total.."  "..P:Money(quote.total) or "")
        p.help=L.buyHelp..(reference and "\n\n"..string.format(L.comparison,P:Money(reference),count) or "")
    end
    if not collapsed then self:Draw(model) end
end
function H:CoordinateLegacyPanel()
    -- Optional compatibility with our older standalone panel. Never a dependency.
    local m=PadenMarket
    if self.legacyMarket or not m or type(m.LayoutSellingPanel)~="function" or not m.db or not m.db.options then return end
    self.legacyMarket=m
    local original=m.LayoutSellingPanel
    m.LayoutSellingPanel=function(owner,...)
        local suppress=H.db and H.db.options.enabled~=false
        local saved=owner.db.options.sellingPanel
        if suppress then owner.db.options.sellingPanel=false end
        local ok,err=pcall(original,owner,...)
        owner.db.options.sellingPanel=saved
        if not ok then geterrorhandler()(err) end
    end
    m:LayoutSellingPanel()
end
function H:Attach()
    if not self.db then return end
    self:RegisterOptions()
    -- Start independently of Auctionator's frames: its AUCTION_HOUSE_SHOW
    -- handler can create them after ours, without another ADDON_LOADED event.
    -- A hidden auction house does no layout work; opening it retries safely.
    if not self.driver then
        local driver=CreateFrame("Frame");self.driver=driver
        driver:SetScript("OnUpdate",function(_,elapsed)
            H.elapsed=(H.elapsed or 0)+elapsed;if H.elapsed<.25 then return end;H.elapsed=0
            local parent=H:AuctionParent()
            if not parent or not parent:IsVisible() then return end
            if H.panel then H.panel.toggle:SetEnabled(not InCombatLockdown()) end
            if InCombatLockdown() then return end
            if not H.panel then H:Attach() end
            H:Refresh()
        end)
    end
    if InCombatLockdown() then return end
    self:CoordinateLegacyPanel()
    if self.panel then return end
    local parent=self:AuctionParent()
    local sell,commodity,item=self:Frames()
    if not parent or not (sell or commodity or item or parent.CommoditiesBuyFrame or parent.ItemBuyFrame) then return end
    local p=CreateFrame("Frame","ProfPadenAuctionHistoryPanel",parent,"BackdropTemplate");self.panel=p
    p:SetSize(520,158)
    p:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=12,insets={left=3,right=3,top=3,bottom=3}})
    p:SetBackdropColor(.035,.038,.034,.97);p:SetBackdropBorderColor(.65,.49,.22,1)
    p.title=text(p,L.title,12,7,640,"GameFontNormalSmall",gold)
    p.title:SetHeight(16);p.title:SetWordWrap(false)
    p.signal=text(p,"",0,7,164,"GameFontNormalSmall",muted);p.signal:ClearAllPoints();p.signal:SetPoint("TOPRIGHT",-36,-7);p.signal:SetJustifyH("RIGHT");p.signal:SetHeight(16)
    p.toggle=CreateFrame("Button",nil,p,"UIPanelButtonTemplate");p.toggle:SetSize(24,22);p.toggle:SetPoint("TOPRIGHT",-5,-2)
    p.toggle:SetScript("OnClick",function()if not InCombatLockdown() then H.db.options.collapsed=not H.db.options.collapsed;H:Refresh() end end)
    p.toggle:SetScript("OnEnter",function(b)tip(b,H.db.options.collapsed and L.expand or L.collapse)end);p.toggle:SetScript("OnLeave",function()GameTooltip:Hide()end)
    p.body=CreateFrame("Frame",nil,p);p.body:SetPoint("TOPLEFT",10,-28);p.body:SetPoint("BOTTOMRIGHT",-10,8)
    p.chart=CreateFrame("Frame",nil,p.body);p.chart:SetPoint("TOPLEFT");p.chart:SetPoint("BOTTOMRIGHT",p.body,"BOTTOMRIGHT",-165,18);p.chart.lines={};p.chart.dots={};p.chart.labels={}
    p.empty=text(p.chart,L.select,8,30,240,nil,muted);p.empty:SetHeight(54)
    local stats=CreateFrame("Button",nil,p.body);stats:SetWidth(150);stats:SetPoint("TOPRIGHT");stats:SetPoint("BOTTOMRIGHT")
    stats:SetScript("OnEnter",function(b)tip(b,p.help or L.help)end);stats:SetScript("OnClick",function(b)tip(b,p.help or L.help)end);stats:SetScript("OnLeave",function()GameTooltip:Hide()end)
    p.latestLabel=text(stats,L.latest,0,0,145,nil,muted);p.latest=text(stats,L.unknown,0,15,150,"GameFontHighlight")
    p.averageLabel=text(stats,L.average,0,39,150,nil,muted);p.average=text(stats,L.unknown,0,54,150,"GameFontHighlight",gold)
    p.growth=text(stats,"",0,70,150,nil,cream);p.growth:SetHeight(26)
    p.coverage=text(p.body,"",2,0,285,nil,muted);p.coverage:ClearAllPoints();p.coverage:SetPoint("BOTTOMLEFT",2,0)
    p.age=text(p.body,"",0,0,150,nil,muted);p.age:ClearAllPoints();p.age:SetPoint("BOTTOMRIGHT",0,0);p.age:SetJustifyH("RIGHT")
    p:SetScript("OnHide",function()GameTooltip:Hide()end);self:Refresh()
end
function H:RegisterOptions()
    if self.optionsPanel or not Settings or not Settings.RegisterCanvasLayoutCategory then return end
    local f=CreateFrame("Frame");self.optionsPanel=f
    text(f,L.settings,18,18,500,"GameFontNormalLarge",gold);local help=text(f,L.settingsHelp,18,55,510);help:SetHeight(80)
    f.controls={}
    for i,key in ipairs({"enabled","collapsed","buyWarnings"}) do
        local c=CreateFrame("CheckButton",nil,f,"UICheckButtonTemplate");c:SetPoint("TOPLEFT",18,-(140+(i-1)*40));f.controls[key]=c
        text(f,L[key],55,149+(i-1)*40,470)
        c:SetScript("OnClick",function(b)H.db.options[key]=b:GetChecked()==true;H:Refresh()end)
    end
    f:SetScript("OnShow",function()f.controls.enabled:SetChecked(H.db.options.enabled~=false);f.controls.collapsed:SetChecked(H.db.options.collapsed==true);f.controls.buyWarnings:SetChecked(H.db.options.buyWarnings~=false)end)
    self.category=Settings.RegisterCanvasLayoutCategory(f,L.settings);Settings.RegisterAddOnCategory(self.category)
end
