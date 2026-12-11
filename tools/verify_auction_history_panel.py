from pathlib import Path
import json,sys
ROOT=Path(__file__).resolve().parents[1]/'ProfPaden'
sys.path.insert(0,str(ROOT/'.tools'))
from lupa.lua51 import LuaRuntime
lua=LuaRuntime(unpack_returned_tuples=True)
lua.execute('''
results={}; function check(name,value) assert(value,name);results[#results+1]=name end
combat=false;function InCombatLockdown()return combat end
function GetServerTime()return 20000*86400 end
function date()return '10 Dec' end
P={AuctionHistory={db={options={}},revision=1},Money=function(_,v)return tostring(v)end}
H=P.AuctionHistory;function H:Now()return GetServerTime()end
function H:Key(info)return info and tostring(info.itemID)end
function H:Model()return {days={},count=0,samples=0,archives=0}end
local methods={}
function methods:GetNumPoints()return #self.points end
function methods:GetPoint(i)return unpack(self.points[i])end
function methods:SetPoint(a,b,c,x,y)
 for i,p in ipairs(self.points)do if p[1]==a then self.points[i]={a,b,c,x,y};return end end
 self.points[#self.points+1]={a,b,c,x,y}
end
function methods:ClearAllPoints()self.points={}end
function methods:SetParent(p)self.parent=p end
function methods:GetChildren()return unpack(self.children)end
function methods:IsVisible()return self.shown and (not self.parent or self.parent:IsVisible())end
function methods:IsShown()return self.shown end
function methods:Show()self.shown=true end
function methods:Hide()self.shown=false end
function methods:SetShown(v)self.shown=not not v end
function methods:IsProtected()return false end
function methods:SetScript(k,v)self.scripts[k]=v end
function methods:SetEnabled(v)self.enabled=v end
function methods:SetSize(w,h)self.w=w;self.h=h end
function methods:SetHeight(h)self.h=h end
function methods:SetWidth(w)self.w=w end
function methods:GetWidth()return self.w or 520 end
function methods:GetHeight()return self.h or 300 end
function methods:SetText(t)self.text=t end
function methods:CreateFontString()return CreateFrame()end
function methods:CreateTexture()return CreateFrame()end
function methods:CreateLine()return CreateFrame()end
for _,n in ipairs({'SetBackdrop','SetBackdropColor','SetBackdropBorderColor','SetJustifyH','SetTextColor','SetThickness','SetColorTexture','SetStartPoint','SetEndPoint'})do methods[n]=function()end end
function CreateFrame(_,name,parent)
 local f=setmetatable({points={},scripts={},children={},parent=parent,shown=true},{__index=methods})
 if parent then parent.children[#parent.children+1]=f end
 return f
end
GameTooltip={Hide=function()end}
function selling(parent)
 local s=CreateFrame('Frame',nil,parent);s.SaleItemFrame={itemInfo={itemID=123,itemName='Test item',isCommodity=true}}
 s.CurrentPricesListing=CreateFrame('Frame',nil,s);s.CurrentPricesListing:SetPoint('TOPLEFT',s,'TOPLEFT',0,-50);s.CurrentPricesListing:SetPoint('BOTTOMRIGHT',s,'BOTTOMRIGHT',-20,5)
 s.PricesTabsContainer=CreateFrame('Frame',nil,s);s.PricesTabsContainer:SetPoint('TOPLEFT',s,'BOTTOMLEFT',0,0)
 return s
end
function buying(parent,commodity)
 local b=CreateFrame('Frame',nil,parent);b.ResultsListing=CreateFrame('Frame',nil,b)
 b.ResultsListing:SetPoint('TOPLEFT',b,'TOPLEFT',0,-30);b.ResultsListing:SetPoint('BOTTOMRIGHT',b,'BOTTOMRIGHT',-20,40)
 b.IconAndName={};b.BackButton={};if commodity then b.DetailsContainer={} else b.BuyDialog={} end
 return b
end
''')
source=Path(sys.argv[1]) if len(sys.argv)>1 else ROOT/'AuctionHistoryPanel.lua'
lua.eval('loadstring')(source.read_text(encoding='utf-8-sig'))('ProfPaden',lua.globals().P)
lua.execute('''
H:Attach();check('driver exists before the auction house loads',H.driver~=nil)
local driver=H.driver;local tick=function()driver.scripts.OnUpdate(driver,.3)end
tick();check('unloaded auction house waits safely',H.panel==nil)
AuctionHouseFrame=CreateFrame();tick();check('missing Auctionator frames are retried',H.panel==nil)
AuctionHouseFrame.AuctionatorSellingFrame=selling(AuctionHouseFrame)
tick();local p=H.panel;local s=AuctionHouseFrame.AuctionatorSellingFrame
check('late parent-key-only selling frame attaches without another event',p~=nil and p.target==s and p:IsVisible())
check('selling selection resolves without a global frame',select(3,H:Selection())==s and p.key=='123')
local function bottom(list)local _,_,_,_,y=list:GetPoint(list:GetNumPoints());return y end
check('listing reserves expanded graph space',bottom(s.CurrentPricesListing)==155)
tick();tick();check('repeated ticks do not shrink the list repeatedly',bottom(s.CurrentPricesListing)==155 and H.driver==driver)
H.db.options.collapsed=true;tick();check('collapse reserves compact height',p.h==26 and bottom(s.CurrentPricesListing)==35)
H.db.options.enabled=false;tick();check('disable restores native layout',not p:IsShown() and bottom(s.CurrentPricesListing)==5)
H.db.options.enabled=true;H.db.options.collapsed=false;tick();check('reenable shows history',p:IsShown() and bottom(s.CurrentPricesListing)==155)
AuctionHouseFrame:Hide();tick();check('closed auction house hides panel through its parent',not p:IsVisible())
AuctionHouseFrame:Show();tick();check('reopened auction house recovers panel',p:IsVisible())
s:Hide();AuctionHouseFrame.AuctionatorShoppingTabFrame=CreateFrame('Frame',nil,AuctionHouseFrame)
local shopping=AuctionHouseFrame.AuctionatorShoppingTabFrame
local c=buying(shopping,true);local i=buying(shopping,false);i:Hide()
H.buyInfo={itemID=456,itemName='Commodity',isCommodity=true};tick()
check('unnamed commodity pane resolves through shopping children',p.target==c and p.key=='456')
check('leaving sell restores selling anchors',bottom(s.CurrentPricesListing)==5)
c:Hide();i:Show();H.buyInfo={itemID=789,itemName='Equipment'};tick()
check('unnamed equipment pane resolves through shopping children',p.target==i and p.key=='789')
check('leaving commodity restores buying anchors',bottom(c.ResultsListing)==40)
local before=bottom(i.ResultsListing);combat=true;H.db.options.collapsed=true;tick()
check('combat defers layout and disables toggle',bottom(i.ResultsListing)==before and p.toggle.enabled==false)
combat=false;tick();check('leaving combat applies pending layout',bottom(i.ResultsListing)==70 and p.toggle.enabled==true)
i:Hide();tick();check('unselected tabs restore listing and hide graph',not p:IsShown() and bottom(i.ResultsListing)==40)
AuctionatorSellingFrame=s;AuctionHouseFrame.AuctionatorSellingFrame=nil;s:Show();tick()
check('older global selling frame remains compatible',p.target==s and p:IsVisible())
PadenMarket={db={options={sellingPanel=true}},LayoutSellingPanel=function(self)self.lastEnabled=self.db.options.sellingPanel end}
H:Attach();check('late optional PadenMarket coordinates after panel creation',H.legacyMarket==PadenMarket and PadenMarket.lastEnabled==false)
check('optional companion saved preference is preserved',PadenMarket.db.options.sellingPanel==true)
H.db.options.enabled=false;tick();check('disabling history restores optional companion',PadenMarket.lastEnabled==true)
''')
checks=list(lua.globals().results.values());result={'passed':len(checks),'checks':checks}
(ROOT.parent/'docs/auction-history-fix-2026-12-10/panel-results.json').write_text(json.dumps(result,indent=2)+'\n')
print(json.dumps(result,indent=2))
