from pathlib import Path
import sys,json
ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'.tools'))
from lupa.lua51 import LuaRuntime
lua=LuaRuntime(unpack_returned_tuples=True)
lua.execute('''
now=20000*86400+40000
function GetServerTime()return now end
function GetRealmName()return 'PvE' end
function UnitFactionGroup()return 'Horde' end
function GetCurrentRegion()return 1 end
function CreateFrame()return {RegisterEvent=function()end,SetScript=function()end}end
timers={};C_Timer={After=function(_,fn)timers[#timers+1]=fn end}
function drain()while #timers>0 do table.remove(timers,1)()end end
P={db={}}; results={}
function check(name,value)assert(value,name);results[#results+1]=name end
''')
lua.eval('loadstring')((ROOT/'ProfPaden/AuctionHistory.lua').read_text())('ProfPaden',lua.globals().P)
lua.execute('''
H=P.AuctionHistory;check('initializes without PadenMarket',H:Init())
check('region/faction isolation key',H.market=='forever:1:PvE:Horde')
check('commodity key',H:Key({itemID=123,isCommodity=true})=='123')
check('unknown equipment not merged',H:Key({itemID=123,isEquipment=true})==nil)
check('variant key',H:Key({itemID=123,itemLink='|Hitem:123:0:1|h[A]|h'})=='item:123:0:1')
H:Record('1',100,now,'scan');H:Record('1',300,now+1,'scan')
check('future excluded',H:Model('1').samples==1)
now=now+1;H:Record('1',300,now,'scan');H:Record('1',1000,math.floor(now/86400)*86400,'cache')
local m=H:Model('1');check('actual scans preferred to cache',m.samples==2 and m.average==200)
H:Record('1',400,now-86400,'scan');m=H:Model('1')
check('days equally weighted',m.average==300)
check('per-day average change',m.growth==-50)
check('range stats',m.low==100 and m.high==400)
H:Record('1',100,now-14*86400,'scan');check('14 calendar day retention',H:Model('1').count==2)
H.items['1'].archive[19998]={low=500,high=600};m=H:Model('1')
check('historical ranges do not contaminate stats',m.average==300 and m.archives==1)
check('missing days remain missing',#m.days==3)
check('weekly requires coverage',m.weekChange==nil)
for i=0,13 do H:Record('2',i<7 and 200 or 100,now-i*86400,'scan')end
m=H:Model('2');check('14-day mean',m.average==150 and m.count==14)
check('week-on-week growth',m.weekChange==100 and m.weekAverage==200)
H:Record('3',0,now);H:Record('3',0/0,now);H:Record('3',math.huge,now)
check('invalid prices excluded',H.items['3']==nil)
H:Record('stable',77,now);H:Record('stable',77,now)
check('unchanged scans retained',H:Model('stable').samples==2)
H:Record('item:1:0:1',600,now);check('variants isolated',H:Model('item:1:0:1').average==600 and H:Model('1').average==300)
function UnitFactionGroup()return 'Alliance' end;H:Init();check('different faction empty',H:Model('1').count==0)
function UnitFactionGroup()return 'Horde' end;H:Init();check('return to existing market',H:Model('1').count==2)
now=now+15*86400;H:Prune();check('expired items pruned',next(H.items)==nil)
now=20000*86400+40000
prices={['10']=100,['11']=200,['12']=300};ages={['10']=0,['11']=0,['12']=2}
AUCTIONATOR_PRICE_DATABASE={__dbversion=8,['PvE Horde']={version=2}}
local raw=AUCTIONATOR_PRICE_DATABASE['PvE Horde']
for k,v in pairs(prices)do raw[k]={m=v,h={[1000-ages[k]]=v,[997]=v+50},l={[1000-ages[k]]=v,[997]=v-20}}end
Auctionator={API={v1={GetAuctionPriceByItemID=function(_,id)return prices[tostring(id)]end,GetAuctionAgeByItemID=function(_,id)return ages[tostring(id)]end,RegisterForDBUpdate=function(_,fn)callback=fn end}}}
H:Connect();drain();check('all cached items captured',H.items['10'] and H.items['11'] and H.items['12'])
check('cache keeps original quote date',H:Model('12').latest.at==19998*86400)
check('calibrated history imported',H.items['10'].archive[19997].low==80)
local before=H:Model('10').samples;H.lastSeen={};H:CaptureCache(false);drain()
check('reload does not add an observation',H:Model('10').samples==before)
callback();drain();check('DB callback captures unchanged fresh quotes',H:Model('10').samples==before+1)
check('DB callback does not refresh stale quotes',H:Model('12').samples==1)
raw.version=99;callback();drain();check('unknown database fails safely',H:Model('10').samples==before+1);raw.version=2
C_AuctionHouse={HasFullCommoditySearchResults=function()return true end,GetNumCommoditySearchResults=function()return 3 end,GetCommoditySearchResultInfo=function(_,i)return ({ {unitPrice=500,quantity=4},{unitPrice=400,quantity=2},{unitPrice=1,quantity=0} })[i]end}
H:ObserveCommodity(20);check('minimum eligible unit asking price',H:Model('20').latest.price==400)
C_AuctionHouse.HasFullCommoditySearchResults=function()return false end;H:ObserveCommodity(21);check('partial results ignored',H.items['21']==nil)
C_AuctionHouse.HasFullItemSearchResults=function()return true end
C_AuctionHouse.GetNumItemSearchResults=function()return 2 end
C_AuctionHouse.GetItemSearchResultInfo=function(_,i)return ({ {itemLink='item:30:0:1',buyoutAmount=1000,quantity=5},{itemLink='item:30:0:2',buyoutAmount=900,quantity=1} })[i]end
H:ObserveItem({itemID=30});check('equipment stack normalized',H:Model('item:30:0:1').latest.price==200)
check('equipment variants separate',H:Model('item:30:0:2').latest.price==900)
check('buy equipment uses precise AH group',H:Key({itemID=30,isEquipment=true,itemKey={itemID=30,itemLevel=51,itemSuffix=3}})=='auction:30:51:3:0')
check('group prices are unit prices',H:Model('auction:30:0:0:0').latest.price==200)
C_AuctionHouse.GetNumReplicateItems=function()return 3 end
C_AuctionHouse.GetReplicateItemInfo=function(i)return 'Ore',0,i==0 and 20 or 2,1,true,1,'',0,0,i==0 and 20000 or i==1 and 1800 or 0,0,nil,nil,nil,nil,0,90,true end
C_AuctionHouse.GetReplicateItemLink=function()return 'item:90:0:0' end
H:CaptureReplicate();drain()
check('full scan minimum normalized per item',H:Model('90').latest.price==900)
check('full scan preserves exact item links',H:Model('item:90:0:0').latest.price==900)
H:CaptureReplicate();drain();check('repeated identical full scan retained',H:Model('90').samples==2)
local oldCache=H.cacheMarket;H.cacheMarket='PvP Horde';check('foreign cache unavailable safely',H:RawCache()==nil);H.cacheMarket=oldCache
''')
checks=list(lua.globals().results.values())
out={'passed':len(checks),'checks':checks}
(ROOT/'docs/auction-history-2026-12-09/functional-results.json').write_text(json.dumps(out,indent=2))
print(json.dumps(out,indent=2))
