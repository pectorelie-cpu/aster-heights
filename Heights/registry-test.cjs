const fs=require("fs"),cp=require("child_process")
const load=n=>fs.readFileSync("Heights/"+n+".lua","utf8").replace(/^\uFEFF/,"")
const code=`
local catalog=(function()
${load("Origins")}
end)()
local function require(_)return catalog end
local handler
local Enum={CreatorType={User="User"}}
local now=0 local os={clock=function()now+=.25 return now end}
local Vector3={new=vector.create}
local close
local location=vector.create(0,0,0)
local workspace={FindFirstChild=function(self,name) if name=="BankTerminal" or name=="PartsTerminal" or name=="MiningTerminal" or name=="CapitalFoundry" or name=="ArmoryTerminal" or name=="OrbitalExchange" then return {Position=location} elseif name=="BlackMarketTerminal" or name=="BlackMarketFence" then return {Position=vector.create(-18500,28500,-135000)} elseif name=="Informant_BlackMarket" then return {Position=vector.create(-36,1600,-36)} end return self end}
local Instance={new=function()return {FireClient=function(_,p,msg)p.msg=msg end,OnServerEvent={Connect=function(_,f)handler=f end}}end}
local saved={}
local store={}
function store:GetAsync(k)return saved[k]end
function store:UpdateAsync(k,fn)local value=fn(saved[k]) if value then saved[k]=value end return value end
local CB=(function()
${load("CapitalBlocks")}
end)()
local game={GameId=1,CreatorId=7300278,Players={PlayerRemoving={Connect=function(_,fn)close=fn end}},ReplicatedStorage={WaitForChild=function(_,n) if n=="CapitalBlocks" then return CB end end,FindFirstChild=function(_,n) if n=="CapitalBlocks" then return CB end end}}
local _origRequire=require
local function require(m) if m==CB then return CB end return _origRequire(m) end
function game:BindToClose()end
local token=0
function game:GetService()return {GetDataStore=function()return store end,IsStudio=function()return false end,
 GenerateGUID=function()token+=1 return token end,GetGroupInfoAsync=function()return {Owner={Id=7}}end,
 GetRolesInGroupAsync=function(_,id)return {Roles={{Name="Développeur",Rank=id==8 and 254 or 1}}} end}end
local task={delay=function()end,spawn=function(fn,...)fn(...)end,wait=function()return nil end}
local register=(function()
${load("Registry").replace("(root.Position-a.Position).Magnitude","vector.magnitude(root.Position-a.Position)").replace("(root.Position-b.Position).Magnitude","vector.magnitude(root.Position-b.Position)")}
end)()
local function guest(id)
 return {Character={PrimaryPart={Position=location},GetAttribute=function()end},LoadCharacterAsync=function(self)self.respawn=true end,Parent=true,UserId=id,SetAttribute=function(self,k,v) self[k]=v end,GetAttribute=function(self,k)return self[k]end}
end
for f=1,3 do for g=1,6 do
 local id=f*10+g
 local p=guest(id)
 handler(p,1,1) assert(not p.Faction)
 register(p)
 handler(p,0,g) handler(p,f,9) handler(p,{},2) handler(p,f,1.5)
 assert(not p.Faction)
 handler(p,f,g) handler(p,1,1)
 local q=guest(id) register(q)
 assert(q.Faction==f and q.GloveColor==catalog.colors[g][2] and q.OriginCity==catalog.houses[f][2])
end end
local dev=guest(8) register(dev) assert(dev.Developer)
assert(dev.ToolTier==1 and dev.Stock9==0 and dev.Stock10==1 and dev.Stock18==2 and dev.Stock32==1 and dev.Stock34==2 and dev.Stock101==8 and dev.Stock102==4 and dev.Stock103==2 and dev.Stock104==2 and dev.Ore==0)
handler(dev,2,4,3) handler(dev,"Credit",100000) handler(dev,"Deposit",1200)
assert(dev.Credits==98800 and dev.Bank==1200)
handler(dev,"Withdraw",-7) handler(dev,"Withdraw",0/0) assert(dev.Bank==1200)
handler(dev,"Withdraw",200) handler(dev,"Buy",3) handler(dev,"Grant",5)
assert(dev.Bank==1000 and dev.Credits==96900 and dev.Stock6==1 and dev.Stock8==1)
handler(dev,"Buy",7) assert(dev.Credits==92400 and dev.CompanionBots==1)
-- Mining drill (product 8) MUST be blocked until ToolTier >= 4
handler(dev,"Buy",8) assert(dev.MiningDrills==0 and dev.Stock9==0 and dev.Credits==92400)
-- Upgrade hand tool 1->2->3->4 (2500 + 9500 + 28000 = 40000 SC)
handler(dev,"UpgradeTool") assert(dev.ToolTier==2 and dev.Credits==89900)
handler(dev,"UpgradeTool") assert(dev.ToolTier==3 and dev.Credits==80400)
handler(dev,"UpgradeTool") assert(dev.ToolTier==4 and dev.Credits==52400)
-- Now Mining drill purchase succeeds (5500 SC)!
handler(dev,"Buy",8) assert(dev.Credits==46900 and dev.MiningDrills==1 and dev.Stock9==1)
-- Buy all 8 new ship blocks (products 9..16 -> Stock10..Stock17)
local expectedSpend=0
for i=9,16 do
 local prod=catalog.products[i]
 expectedSpend+=prod[2]
 handler(dev,"Buy",i)
 assert(dev[prod[3]]==1,"expected "..prod[3].."==1")
 assert(dev["Stock"..prod[5]]==(prod[5]==10 and 2 or 1),"expected Stock"..prod[5])
end
assert(dev.Credits==46900-expectedSpend)
-- Grant & Buy devParts (indices 17..19)
for i=17,19 do handler(dev,"Buy",i) assert(dev["Stock"..(i-15)]==1) handler(dev,"Grant",i) assert(dev["Stock"..(i-15)]==2) end
-- Test Sell Market for Ore + Coffee grades (base rates before approaching OrbitalExchange)
local atOrbital=false
local _origFFC=workspace.FindFirstChild
workspace.FindFirstChild=function(self,name)
 if name=="OrbitalExchange" then return atOrbital and {Position=location} or nil end
 return _origFFC(self,name)
end
local cBefore=dev.Credits
dev:SetAttribute("Ore",10) dev:SetAttribute("RoastedCoffee",2) dev:SetAttribute("GroundCoffee",1) dev:SetAttribute("InfusedCoffee",1)
handler(dev,"Sell","Ore",4) assert(dev.Ore==6 and dev.Credits==cBefore+4*5,"sell ore "..tostring(dev.Credits-cBefore))
handler(dev,"Sell","RoastedCoffee","All") assert(dev.RoastedCoffee==0 and dev.Credits==cBefore+20+24,"sell roasted")
handler(dev,"Sell","GroundCoffee",1) assert(dev.GroundCoffee==0 and dev.Credits==cBefore+20+24+24,"sell ground")
handler(dev,"Sell","InfusedCoffee",1) assert(dev.InfusedCoffee==0 and dev.Credits==cBefore+20+24+24+52,"sell infused")
-- Test BuyBlock / GrantBlock for capital blocks (18..100) + CapitalKit + Orbital +15% bonus
handler(dev,"BuyBlock",32) assert(dev.Stock32==2,"expected BuyBlock Airlock Door -> Stock32==2")
handler(dev,"GrantBlock",74,2) assert(dev.Stock74==2,"expected GrantBlock Turret -> Stock74==2")
handler(dev,"DevTool","RefinedAlloy",4) assert(dev.RefinedAlloy==4,"dev alloy")
handler(dev,"DevTool","CapitalKit") assert((dev.Stock18 or 0)>=22 and (dev.Stock81 or 0)>=2 and (dev.Stock59 or 0)>=1,"capital kit")
atOrbital=true
local cbBefore=dev.Credits
handler(dev,"Sell","RefinedAlloy",2) assert(dev.RefinedAlloy==2 and dev.Credits==cbBefore+math.ceil(2*20*1.15),"expected +15% orbital bonus sell")
atOrbital=false
local savedCredits=dev.Credits
dev:SetAttribute("Ore",42) dev:SetAttribute("InfusedCoffee",3)
dev.Character.PrimaryPart.Position=vector.create(99,0,0)
handler(dev,"Deposit","All") assert(dev.Bank==1000,"deposit blocked")
register.blueprint(dev,{{1,2,3,6,2}},{{1,2,2}},1)
register.blueprint(dev,{{0,0,0,2},{0,0,1,3}},{},2)
assert(dev.Slot1Count==1 and dev.Slot2Count==2,"expected Slot1Count==1 and Slot2Count==2")
close(dev)
local back=guest(8) register(back)
assert(back.ToolTier==4 and back.Stock2==2 and back.Stock3==2 and back.Stock4==2 and back.Stock9==1 and back.Stock10==2 and back.Stock17==1 and back.Stock32==6 and back.Stock74==4 and back.RefinedAlloy==2,"back stocks")
assert(back.MiningDrills==1 and back.Batteries==1 and back.ShieldCaps==1 and back.Ore==42 and back.InfusedCoffee==3 and back.CompanionBots==1,"back attrs")
assert(back.Bank==1000 and back.Credits==savedCredits and back.Suit==3 and back.GloveColor==catalog.colors[4][2],"back bank/credits")
local bp,links=register.blueprint(back,nil,nil,1)
local bp2=register.blueprint(back,nil,nil,2)
assert(bp[1][4]==6 and bp[1][5]==2 and links and links[1][1]==1 and links[1][2]==2 and links[1][3]==2,"back bp/links")
assert(bp2 and #bp2==2 and bp2[1][4]==2,"expected Slot 2 persisted across reconnect")
-- Test CoffeePack (all 5 planets), gram-accurate Alba/Java/Cryo/Pyro/Aether sell & AllBlocks9999 dev cheat
handler(back,"DevTool","CoffeePack")
assert(back.AlbaRaw==2000 and back.JavaRaw==2000 and back.CryoRaw==2000 and back.PyroRaw==2000 and back.AetherRaw==2000,"CoffeePack failed")
back:SetAttribute("JavaRoasted",100)
local jb=back.Credits
atOrbital=true
handler(back,"Sell","JavaRoasted",100)
assert(back.JavaRoasted==0 and back.Credits==jb+math.ceil(0.1*155*1.15),"JavaRoasted 100g orbital sell failed")
atOrbital=false
handler(back,"DevTool","AllBlocks9999")
assert(back.Stock1==9999 and back.Stock9==9999 and back.Stock18==9999 and back.Stock101==9999 and back.Stock105==9999 and back.Stock106==9999 and back.Stock115==9999 and back.Stock116==9999 and back.Stock140==9999 and back.Stock141==9999 and back.Stock142==9999 and back.Stock143==9999 and back.Stock149==9999 and back.Stock150==9999 and back.Stock155==9999 and back.Stock156==9999 and back.Stock169==9999 and back.ToolTier==5 and back.SuitTier==5,"AllBlocks9999 failed")
-- Test ExchangeVault safe deposit/withdraw (25 kg bag cap), NO off-ship roasting, +25% sale & death penalty
do
 local vp=guest(123) register(vp)
 handler(vp,1,1,1)
 vp.Character.PrimaryPart.Position=vector.create(400,1700,-60)
 local cKg,oQty=register.depositToVault(vp,{Coffee=2,AlbaRoasted=100,JavaRoasted=50,Ore=4})
 assert(math.abs(cKg-2.15)<0.01 and oQty==4,"depositToVault counts mismatch")
 assert(math.abs((vp.VaultCoffeeKg or 0)-2.15)<0.01 and vp.VaultOreQty==4,"vault attrs mismatch")
 assert((vp.VaultEstValue or 0)>0,"VaultEstValue must be positive")
 -- Verify persistence across reconnect
 close(vp)
 local vp2=guest(123) register(vp2)
 assert(vp2.Vault_Coffee==2 and vp2.Vault_AlbaRoasted==100 and vp2.Vault_JavaRoasted==50 and vp2.Vault_Ore==4,"vault persistence failed")
 vp2.Character.PrimaryPart.Position=vector.create(400,1700,-60)
 -- Verify off-ship roasting is DISABLED at Coffee Exchange
 vp2:SetAttribute("AlbaRaw",1000)
 handler(vp2,"RoastExchangeVault","ProcessAll")
 assert(vp2.AlbaRaw==1000 and (vp2.Vault_AlbaRaw or 0)==0,"RoastExchangeVault must NOT process coffee off-ship")
 -- Verify VaultDepositItem & VaultWithdrawItem (clamped to 25 kg bag cap)
 vp2:SetAttribute("Ore",30)
 handler(vp2,"VaultDepositItem","Ore","All")
 assert(vp2.Ore==0 and vp2.Vault_Ore==34,"VaultDepositItem failed")
 vp2:SetAttribute("AlbaRaw",0)
 handler(vp2,"VaultWithdrawItem","Ore","All")
 assert(vp2.Ore==25 and vp2.Vault_Ore==9,"VaultWithdrawItem must clamp to 25 kg player backpack cap")
 -- Store Ore back safely via VaultDepositAll
 handler(vp2,"VaultDepositAll")
 assert(vp2.Ore==0 and vp2.Vault_Ore==34,"VaultDepositAll failed")
 -- Sell ONLY JavaRoasted via SellExchangeItem (+25% bonus) while leaving AlbaRoasted, Coffee & Ore untouched!
 local preSpecCred=vp2.Credits or 0
 handler(vp2,"SellExchangeItem","JavaRoasted","All")
 local expectedJava=math.ceil(0.05*155*1.25)
 assert((vp2.Vault_JavaRoasted or 0)==0,"JavaRoasted should be sold out")
 assert((vp2.Credits or 0)==preSpecCred+expectedJava,"SellExchangeItem JavaRoasted payout mismatch: got "..tostring((vp2.Credits or 0)-preSpecCred).." expected "..tostring(expectedJava))
 assert(vp2.Vault_AlbaRoasted==100 and vp2.Vault_Coffee==2 and vp2.Vault_Ore==34,"SellExchangeItem must NOT sell other coffees or ore")
 -- Sell all remaining vault items at +25% bonus
 local preCred=vp2.Credits or 0
 handler(vp2,"SellExchangeVault","Vault")
 assert((vp2.VaultCoffeeKg or 0)==0 and (vp2.VaultOreQty or 0)==0,"vault should be empty after SellExchangeVault")
 assert((vp2.Credits or 0)>preCred,"SellExchangeVault must credit +25% bonus SC")
 -- Verify proximity gate blocks distant vault sale
 vp2.Character.PrimaryPart.Position=vector.create(0,1600,0)
 register.depositToVault(vp2,{Coffee=1})
 local lockedCred=vp2.Credits
 handler(vp2,"SellExchangeVault","Vault")
 assert(vp2.Credits==lockedCred and vp2.Vault_Coffee==1,"distant SellExchangeVault must be blocked")
 -- Verify Death Penalty: halve wallet Credits, keep Bank/Vault/Tools, wipe bag cargo & call clearShipCargo
 local clearedShip=false
 register.clearShipCargo=function(p) if p==vp2 then clearedShip=true return 12.5 end return 0 end
 vp2:SetAttribute("Credits",1001)
 vp2:SetAttribute("Bank",5000)
 vp2:SetAttribute("Ore",10)
 vp2:SetAttribute("AlbaRaw",500)
 vp2:SetAttribute("ToolTier",3)
 register.onPlayerDeath(vp2)
 assert(vp2.Credits==500,"death must halve wallet Credits (floor)")
 assert(vp2.Bank==5000,"death must NOT take Bank")
 assert(vp2.Ore==0 and vp2.AlbaRaw==0,"death must wipe personal coffee/ore cargo")
 assert(vp2.Vault_Coffee==1,"death must NOT wipe safe Coffee Vault")
 assert(vp2.ToolTier==3,"death must NOT wipe tools")
 assert(clearedShip,"death must call clearShipCargo")
 register.clearShipCargo=nil
end
assert((back.CyberEspresso or 0)>=10 and (back.CoffeePizza or 0)>=10 and (back.CoffeeBurger or 0)>=10 and (back.VoidEspresso or 0)>=10 and (back.SmugglerStim or 0)>=10,"AllBlocks9999 consumables failed")
-- Test blackMarketOnly gate, NO off-ship BM roasting, +65% Fence, and Riven 40k Black Market Map unlock
do
 local sm=guest(777) register(sm)
 handler(sm,1,1,1)
 sm:SetAttribute("Credits",500000)
 sm.Character.PrimaryPart.Position=vector.create(0,1600,0)
 handler(sm,"BuyBlock",150,1)
 handler(sm,"BuyItem","VoidEspresso",1)
 assert((sm.Stock150 or 0)==0 and (sm.VoidEspresso or 0)==0,"blackMarketOnly items must be blocked away from Black Market Meteor")
 -- Distant BuyBlackMarketMap blocked
 handler(sm,"BuyBlackMarketMap")
 assert(not sm.BlackMarketMap,"BuyBlackMarketMap must require proximity to Riven")
 -- Move to Riven in Hotel Courtyard & buy coordinates (40,000 SC)
 sm.Character.PrimaryPart.Position=vector.create(-36,1600,-36)
 handler(sm,"BuyBlackMarketMap")
 assert(sm.BlackMarketMap==true and sm.Credits==500000-40000,"BuyBlackMarketMap failed")
 -- Move right to Obsidian Rift BlackMarketTerminal
 sm.Character.PrimaryPart.Position=vector.create(-18500,28500,-135000)
 handler(sm,"BuyBlock",150,1)
 handler(sm,"BuyItem","VoidEspresso",1)
 assert(sm.Stock150==1 and sm.VoidEspresso==1 and sm.Credits==500000-40000-95000-150,"Black Market purchase at meteor failed")
 -- Verify RoastBlackMarket is DISABLED & SellBlackMarketItem (+65%) works on ship-processed beans
 sm:SetAttribute("AetherRaw",1000)
 handler(sm,"RoastBlackMarket")
 assert(sm.AetherRaw==1000 and (sm.Vault_AetherInfused or 0)==0,"RoastBlackMarket must NOT process coffee off-ship")
 sm:SetAttribute("AetherRaw",0)
 sm:SetAttribute("AetherInfused",100)
 local preBM=sm.Credits
 handler(sm,"SellBlackMarketItem","AetherInfused","All")
 local expectBM=math.ceil(0.1*3800*1.65)
 assert((sm.AetherInfused or 0)==0 and sm.Credits==preBM+expectBM,"SellBlackMarketItem +65% payout mismatch: "..tostring(sm.Credits-preBM).." vs "..tostring(expectBM))
 -- Persistence of BlackMarketMap across reconnect
 close(sm)
 local sm2=guest(777) register(sm2)
 assert(sm2.BlackMarketMap==true,"BlackMarketMap must persist in DataStore")
end
-- Test BuyItem, atomic BuyCart (decor + new storage/bath/plant 120/122/123/128), and Titan +25% sell bonus
local buyer=guest(88) register(buyer)
handler(buyer,1,2,1)
buyer:SetAttribute("Credits",500)
local _origFFC2=workspace.FindFirstChild
workspace.FindFirstChild=function(self,name)
 if name=="SelfOrderKiosk" or name=="PizzaTablet" or name=="BurgerTablet" or name=="VendingTerminal" then return {Position=location} end
 return _origFFC2(self,name)
end
-- Single BuyItem
handler(buyer,"BuyItem","CyberEspresso",2)
assert(buyer.CyberEspresso==2 and buyer.Credits==500-2*20,"BuyItem failed")
-- Atomic BuyCart rollback on insufficient credits (cost: 530 + 2450 + 45 = 3025 > 460)
local beforeCred=buyer.Credits
handler(buyer,"BuyCart",{
 {type="block",id=106,qty=1},
 {type="block",id=111,qty=1},
 {type="item",id="CoffeePizza",qty=1},
})
assert(buyer.Credits==beforeCred and (buyer.Stock106 or 0)==0 and (buyer.Stock111 or 0)==0 and (buyer.CoffeePizza or 0)==0,"BuyCart should roll back atomically when underfunded")
-- Fund and commit BuyCart (decor + food at SelfOrderKiosk; Cargo Hold Tier IV #120 requires PartsTerminal)
buyer:SetAttribute("Credits",buyer.Credits+70000)
local preCartCred=buyer.Credits
handler(buyer,"BuyCart",{
 {type="block",id=106,qty=1},
 {type="block",id=111,qty=1},
 {type="block",id=122,qty=1},
 {type="block",id=123,qty=1},
 {type="block",id=128,qty=1},
 {type="item",id="CoffeePizza",qty=2},
 {type="item",id="CyberEspresso",qty=1},
})
local expectedCost=530+2450+900+720+570+2*45+20
assert(buyer.Credits==preCartCred-expectedCost and buyer.Stock106==1 and buyer.Stock111==1 and buyer.Stock122==1 and buyer.Stock123==1 and buyer.Stock128==1 and buyer.CoffeePizza==2 and buyer.CyberEspresso==3,"BuyCart atomic commit failed")
-- Titan +25% Sell Market bonus + TitanLeased persistence across reconnect
buyer:SetAttribute("TitanLeased",true)
buyer:SetAttribute("Ore",10)
local tb=buyer.Credits
handler(buyer,"Sell","Ore",10)
assert(buyer.Ore==0 and buyer.Credits==tb+math.ceil(10*5*1.25),"Titan +25% sell bonus failed")
-- Test Shop Separation: ship parts blocked at MiningTerminal, allowed at PartsTerminal
do
 local _origFFC3=workspace.FindFirstChild
 local onlyMining=true
 workspace.FindFirstChild=function(self,name)
  if name=="MiningTerminal" then return {Position=location} end
  if name=="PartsTerminal" or name=="CapitalFoundry" or name=="ArmoryTerminal" or name=="SelfOrderKiosk" then
   return (not onlyMining) and {Position=location} or nil
  end
  return _origFFC3(self,name)
 end
 local sp=guest(444) register(sp) handler(sp,1,1,1)
 sp:SetAttribute("Credits",20000)
 local preStock=sp.Stock32 or 0
 handler(sp,"BuyBlock",32,1)
 assert((sp.Stock32 or 0)==preStock,"BuyBlock must be blocked at MiningTerminal")
 onlyMining=false
 handler(sp,"BuyBlock",32,1)
 assert((sp.Stock32 or 0)==preStock+1,"BuyBlock must succeed at PartsTerminal")
 workspace.FindFirstChild=_origFFC3
end
-- Test Tier V Black Market equipment (UpgradeTool/UpgradeSuit Tier5)
do
 local bm5=guest(445) register(bm5) handler(bm5,1,1,1)
 bm5:SetAttribute("Credits",500000)
 bm5.Character.PrimaryPart.Position=location
 handler(bm5,"UpgradeTool","Tier5")
 handler(bm5,"UpgradeSuit","Tier5")
 assert(bm5.ToolTier==1 and bm5.SuitTier==1,"Tier V upgrades must be blocked away from Black Market")
 bm5.Character.PrimaryPart.Position=vector.create(-18500,28500,-135000)
 handler(bm5,"UpgradeTool","Tier5")
 handler(bm5,"UpgradeSuit","Tier5")
 assert(bm5.ToolTier==5 and bm5.SuitTier==5 and bm5.Credits==500000-165000-190000,"Tier V Black Market upgrades failed")
end
-- Test SuitUpgrades (T1->T4) + persistence
do
 local su=guest(555) register(su)
 handler(su,1,1,1)
 assert(su.SuitTier==1,"new player should start with SuitTier==1")
 su:SetAttribute("Credits",60000)
 handler(su,"UpgradeSuit") assert(su.SuitTier==2 and su.Credits==60000-3500,"UpgradeSuit T2 failed")
 handler(su,"UpgradeSuit") assert(su.SuitTier==3 and su.Credits==60000-3500-12000,"UpgradeSuit T3 failed")
 handler(su,"UpgradeSuit") assert(su.SuitTier==4 and su.Credits==60000-3500-12000-34000,"UpgradeSuit T4 failed")
 handler(su,"UpgradeSuit") assert(su.SuitTier==4,"UpgradeSuit beyond T4 must stay 4 outside Black Market")
 close(su)
 local suBack=guest(555) register(suBack)
 assert(suBack.SuitTier==4,"SuitTier must persist across reconnect")
end
-- Test Clans (CreateClan 10,000 SC, Invite, Accept, Kick, Leave, persistence)
do
 local ld=guest(601) register(ld) handler(ld,1,1,1)
 local mb=guest(602) register(mb) handler(mb,1,2,1)
 ld:SetAttribute("Credits",9999)
 handler(ld,"CreateClan","Star Brewers","STAR","84f5ed")
 assert(not ld.ClanId,"CreateClan must require 10,000 SC")
 ld:SetAttribute("Credits",15000)
 handler(ld,"CreateClan","Star Brewers","STAR","84f5ed")
 assert(ld.ClanId and ld.ClanTag=="STAR" and ld.ClanRole=="Leader" and ld.Credits==5000,"CreateClan failed")
 handler(ld,"InviteClan",602)
 assert(mb.ClanInvite and string.find(mb.ClanInvite,"STAR"),"InviteClan did not set ClanInvite")
 handler(mb,"AcceptClanInvite")
 assert(mb.ClanId==ld.ClanId and mb.ClanTag=="STAR" and mb.ClanRole=="Member" and not mb.ClanInvite,"AcceptClanInvite failed")
 handler(ld,"KickClan",602)
 assert(not mb.ClanId and not mb.ClanTag,"KickClan failed")
 handler(ld,"InviteClan",602)
 handler(mb,"AcceptClanInvite")
 close(ld)
 local ldBack=guest(601) register(ldBack)
 assert(ldBack.ClanId and ldBack.ClanTag=="STAR" and ldBack.ClanRole=="Leader","Clan must persist across reconnect")
 handler(ldBack,"LeaveClan")
 assert(not ldBack.ClanId and mb.ClanRole=="Leader","LeaveClan should promote remaining online member")
 handler(mb,"LeaveClan")
 assert(not mb.ClanId,"final LeaveClan failed")
end
-- Verify Coffee / 1 kg arbitrage fix & Stock105 starter cap
assert(catalog.products[6][2]==95,"Coffee / 1 kg must be 95 Space Credits to prevent arbitrage")
assert(buyer.Stock105==2,"new profile must start with Stock105==2")
-- Verify <100g partial gram sale rejection & atomic SellAll
buyer:SetAttribute("AlbaRaw",500)
buyer:SetAttribute("JavaRaw",300)
local pre1g=buyer.Credits
handler(buyer,"Sell","AlbaRaw",1)
assert(buyer.AlbaRaw==500 and buyer.Credits==pre1g,"partial <100g gram sale must be rejected")
handler(buyer,"SellAll")
assert(buyer.AlbaRaw==0 and buyer.JavaRaw==0 and buyer.Credits>pre1g,"atomic SellAll must sell all commodities & coffee grades")
-- Verify BuyBlock quantity (1..25) and Bank auto-spend shortfall
buyer:SetAttribute("Credits",100)
buyer:SetAttribute("Bank",2000)
handler(buyer,"BuyBlock",106,3)
assert(buyer.Stock106==4 and buyer.Credits==0 and buyer.Bank==510,"BuyBlock qty=3 with Bank auto-spend failed")
-- Verify TitanLeased survives reconnect
close(buyer)
local buyerBack=guest(88) register(buyerBack)
assert(buyerBack.TitanLeased==true,"TitanLeased must persist across reconnect")
workspace.FindFirstChild=_origFFC2
handler(back,"Reset") assert(not back.respawn) handler(back,"Reset") assert(back.respawn and not back.Faction)
close(back)
local clean=guest(8) register(clean)
assert(clean.ToolTier==1 and clean.Bank==0 and clean.Stock6==0 and clean.Stock9==0 and clean.Stock10==1 and clean.Ore==0 and clean.RoastedCoffee==0 and clean.GroundCoffee==0 and clean.InfusedCoffee==0 and clean.CompanionBots==0 and not clean.Faction and not register.blueprint(clean))
saved.guest_99={f=1,g=4}
local normal=guest(99) register(normal) assert(normal.Faction==1 and normal.ToolTier==1 and normal.Stock9==0 and normal.Stock10==1 and normal.Ore==0)
handler(normal,"Grant",17) assert(normal.Stock2==1)
handler(normal,"DevTool","MaxTool") assert(normal.ToolTier==1)
handler(normal,"Credit",10000) handler(normal,"Grant",4) handler(normal,"Reset") handler(normal,"Reset")
assert(normal.Credits==0 and normal.Stock7==0 and normal.Stock9==0 and normal.Stock10==1 and normal.Ore==0 and normal.Faction==1)
local owner=guest(7) register(owner) assert(owner.Developer)
print("Bank, mining tool T1-T4 gate, 16-block shop, sell market, coffee grades, wiring blueprint persistence, access control, reset and reconnect OK")
local offline=guest(-1) register(offline) handler(offline,2,4)
assert(offline.Faction==2 and not offline.RegistryOnline)
print("Registry: 18 persisted combinations, invalid requests, offline fallback passed")
`
let tmp="Heights/registry.tmp.luau"
fs.writeFileSync(tmp,code)
try{cp.execFileSync("tools/luau.exe",[tmp],{stdio:"inherit"})}finally{fs.unlinkSync(tmp)}
