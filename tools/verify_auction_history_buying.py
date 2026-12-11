from pathlib import Path
import sys,json
ROOT=Path(__file__).resolve().parents[1]/'ProfPaden'
sys.path.insert(0,str(ROOT/'.tools'))
from lupa.lua51 import LuaRuntime
lua=LuaRuntime(unpack_returned_tuples=True)
lua.execute('''
now=20000*86400+40000
function GetServerTime()return now end
function GetRealmName()return 'PvE' end
function UnitFactionGroup()return 'Horde' end
function GetCurrentRegion()return 1 end
function CreateFrame()return {events={},RegisterEvent=function(s,e)s.events[e]=true end,SetScript=function(s,k,v)s[k]=v end}end
P={db={}};results={}
function check(n,v)assert(v,n);results[#results+1]=n end
C_Timer={After=function(_,f)f()end}
''')
for name in ['AuctionHistory.lua','AuctionHistoryBuying.lua']:
 lua.eval('loadstring')((ROOT/name).read_text())('ProfPaden',lua.globals().P)
lua.execute('''
H=P.AuctionHistory;H:Init()
for d=1,3 do H:Record('1',10000,now-d*86400)end
H:Record('1',1000000,now)
local model=H:Model('1');local base,_,n=H:BuyBaseline(model)
check('current price cannot dilute prior baseline',base==10000 and n==3)
check('10 percent high boundary',H:BuyAssessment(model,{unit=11000})=='high')
check('below high boundary stays neutral',H:BuyAssessment(model,{unit=10999})=='normal')
check('10 percent below boundary',H:BuyAssessment(model,{unit=9000})=='low')
check('quote failure overrides historical signal',H:BuyAssessment(model,{state='short'})=='short')
check('no observed history gives no recommendation',H:BuyAssessment(H:Model('missing'),{unit=100})=='history')
H:Record('2',10000,now-86400);H:Record('2',10000,now-2*86400)
check('two historical days insufficient',H:BuyAssessment(H:Model('2'),{unit=100000})=='history')
H.items['2'].archive[19997]={low=1,high=100000}
check('range-only points do not count as daily averages',H:BuyAssessment(H:Model('2'),{unit=100000})=='history')
for d=4,6 do H:Record('3',10000,now-d*86400)end
check('stale baseline not used',H:BuyAssessment(H:Model('3'),{unit=100000})=='stale')
rows={{unitPrice=200,quantity=5,numOwnerItems=0},{unitPrice=100,quantity=12,numOwnerItems=2},{unitPrice=1,quantity=50,numOwnerItems=50}}
ready=true;reads=0
C_AuctionHouse={HasFullCommoditySearchResults=function()return ready end,GetNumCommoditySearchResults=function()return #rows end,GetCommoditySearchResultInfo=function(_,i)reads=reads+1;return rows[i]end}
local q=H:CommodityQuote(1,12)
check('quantity-aware sorted depth includes higher listings',q.total==1400 and q.unit==1400/12 and q.quantity==12)
q=H:CommodityQuote(1,10);check('own listings excluded',q.total==1000)
check('insufficient supply is not a cheap partial quote',H:CommodityQuote(1,16).state=='short')
check('zero quantity not priced',H:CommodityQuote(1,0).state=='quantity')
check('fractional quantity not priced',H:CommodityQuote(1,1.5).state=='quantity')
check('missing quantity not priced',H:CommodityQuote(1,nil).state=='quantity')
ready=false;check('partial results do not yield a quote',H:CommodityQuote(1,1).state=='loading');ready=true
local qty=1;local target={DetailsContainer={Quantity={GetNumber=function()return qty end}}}
local info={itemID=1,isCommodity=true};H:BuyQuote(info,target,'buy');local before=reads
H:BuyQuote(info,target,'buy');check('unchanged quotes reuse cache',reads==before)
qty=12;q=H:BuyQuote(info,target,'buy');check('editing quantity updates quote without a new scan',q.total==1400)
rows[1].unitPrice=300;H.quoteRevision=1;q=H:BuyQuote(info,target,'buy');check('new results invalidate cached quote',q.total==1600)
itemRows={{auctionID=1,quantity=2,buyoutAmount=20000,itemLink='item:9:0:1'},{auctionID=2,quantity=1,buyoutAmount=50000,itemLink='item:9:0:1'},{auctionID=3,quantity=1,buyoutAmount=1,containsOwnerItem=true},{auctionID=4,quantity=1,buyoutAmount=1,containsAccountItem=true},{auctionID=5,quantity=1,bidAmount=2}}
C_AuctionHouse.HasFullItemSearchResults=function()return true end
C_AuctionHouse.GetNumItemSearchResults=function()return #itemRows end
C_AuctionHouse.GetItemSearchResultInfo=function(_,i)return itemRows[i]end
local key={itemID=9,itemLevel=51,itemSuffix=1}
q=H:ItemQuote(key);check('lowest equipment quote is per item and excludes own/bid-only offers',q.unit==10000 and q.kind=='lowest')
q=H:ItemQuote(key,2);check('selected costly offer replaces cheapest quote',q.unit==50000 and q.kind=='selected')
check('vanished selected offer does not silently use cheapest',H:ItemQuote(key,99).state=='gone')
local selected=2;target={ItemList={GetSelectedEntry=function()return {auctionID=selected}end}}
q=H:BuyQuote({itemID=9,itemKey=key},target,'nativeBuy');check('native equipment selection uses exact auction',q.auctionID==2)
selected=1;q=H:BuyQuote({itemID=9,itemKey=key},target,'nativeBuy');check('native selection change refreshes quote',q.auctionID==1 and q.quantity==2)
target={BuyDisplay={GetQuantitySelected=function()return 12 end}}
q=H:BuyQuote(info,target,'nativeBuy');check('native commodity quantity uses depth',q.total==1600)
check('native result events registered without Auctionator',H.events.events.COMMODITY_SEARCH_RESULTS_UPDATED and H.events.events.ITEM_SEARCH_RESULTS_UPDATED)
local revision=H.quoteRevision;H.events.OnEvent(nil,'COMMODITY_SEARCH_RESULTS_UPDATED',20)
check('native result event refreshes quote and records history',H.quoteRevision==revision+1 and H:Model('20').samples==1)
H.events.OnEvent(nil,'ITEM_SEARCH_RESULTS_UPDATED',key)
check('native equipment results record exact auction group',H:Model(H:AuctionKey(key)).count==1)
H.events.OnEvent(nil,'AUCTION_HOUSE_CLOSED');check('closing auction house clears stale selection and quote',H.quoteCache==nil and H.buyAuctionID==nil and H.buyInfo==nil)
''')
checks=list(lua.globals().results.values());result={'passed':len(checks),'checks':checks}
(ROOT.parent/'docs/auction-buy-warning-2026-12-10'/'buying-results.json').write_text(json.dumps(result,indent=2)+'\n');print(json.dumps(result,indent=2))
