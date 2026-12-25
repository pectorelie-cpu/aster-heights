local catalog=require(game.ReplicatedStorage:WaitForChild("Origins"))
local CB
local function getCB()
 if CB then return CB end
 local rs=game.ReplicatedStorage
 local inst=rs and rs.FindFirstChild and rs:FindFirstChild("CapitalBlocks")
 if inst then
  local ok,m=pcall(require,inst)
  if ok and type(m)=="table" and type(m.get)=="function" then CB=m return CB end
 end
 return nil
end
task.spawn(function()
 local ok,m=pcall(function()return require(game.ReplicatedStorage:WaitForChild("CapitalBlocks",10))end)
 if ok and type(m)=="table" and type(m.get)=="function" then CB=m end
end)
local event=Instance.new("RemoteEvent")
event.Name="RegisterCitizen"
event.Parent=game.ReplicatedStorage
local data=game:GetService("DataStoreService")
local studio=game:GetService("RunService"):IsStudio()
local store,clanStore
if game.GameId>0 then
 pcall(function() store=data:GetDataStore(studio and "AsterStudio_v2" or "AsterProfiles_v2") end)
 pcall(function() clanStore=data:GetDataStore(studio and "AsterClansStudio_v1" or "AsterClans_v1") end)
end
local profiles={}
local clans={}
local api={}
local CLAN_CREATE_COST=(catalog.clanConfig and catalog.clanConfig.createCost) or 10000
local CLAN_COLORS=(catalog.clanConfig and catalog.clanConfig.colors) or {"84f5ed","ffb971","66e896","c6a4ff","ff6758","ffd46a"}
local CLAN_COLOR_SET={}
for _,hx in CLAN_COLORS do CLAN_COLOR_SET[hx]=true end
local fields={"Credits","Bank","Plates","Retro","OxygenTanks","FuelTanks","CargoPods","Coffee","Cockpits","Reactors","Gyros","CompanionBots","MiningDrills","Ore","Batteries","Generators","CrewSeats","Roasters","Infusers","Spotlights","Wings","ShieldCaps","ToolTier","SuitTier","RoastedCoffee","GroundCoffee","InfusedCoffee","RefinedAlloy","AlbaRaw","AlbaRoasted","AlbaGround","AlbaInfused","JavaRaw","JavaRoasted","JavaGround","JavaInfused","CryoRaw","CryoRoasted","CryoGround","CryoInfused","PyroRaw","PyroRoasted","PyroGround","PyroInfused","AetherRaw","AetherRoasted","AetherGround","AetherInfused","CyberEspresso","MedGelCoffee","CaramelEnergyBar","NitroColdBrew","CoffeePizza","CoffeeBurger","VoidEspresso","SmugglerStim"}
local STARTER_CAP={[18]=2,[32]=1,[34]=2,[101]=8,[102]=4,[103]=2,[104]=2,[105]=2}
local LEGACY_STARTER={
 Plates=2,Cockpits=1,Reactors=1,Gyros=1,Retro=2,
 OxygenTanks=0,FuelTanks=0,CargoPods=0,MiningDrills=0,
 Batteries=1,Generators=0,CrewSeats=0,Roasters=0,
 Infusers=0,Spotlights=0,Wings=0,ShieldCaps=0
}
local MAX_BLOCK_ID=169
local MAX_CAP_STOCK=9999
local MAX_SLOTS=4
local VAULT_KEYS={"Ore","Coffee","RoastedCoffee","GroundCoffee","InfusedCoffee","RefinedAlloy","AlbaRaw","AlbaRoasted","AlbaGround","AlbaInfused","JavaRaw","JavaRoasted","JavaGround","JavaInfused","CryoRaw","CryoRoasted","CryoGround","CryoInfused","PyroRaw","PyroRoasted","PyroGround","PyroInfused","AetherRaw","AetherRoasted","AetherGround","AetherInfused"}
local VAULT_KEY_SET={}
for _,k in VAULT_KEYS do VAULT_KEY_SET[k]=true end
local GRAM_KEYS={AlbaRaw=true,AlbaRoasted=true,AlbaGround=true,AlbaInfused=true,JavaRaw=true,JavaRoasted=true,JavaGround=true,JavaInfused=true,CryoRaw=true,CryoRoasted=true,CryoGround=true,CryoInfused=true,PyroRaw=true,PyroRoasted=true,PyroGround=true,PyroInfused=true,AetherRaw=true,AetherRoasted=true,AetherGround=true,AetherInfused=true}
local RAW_BEAN_KEYS={AlbaRaw=true,JavaRaw=true,CryoRaw=true,PyroRaw=true,AetherRaw=true}
local PROCESS_ALL_PERSONAL_KEYS={"Coffee","RoastedCoffee","GroundCoffee","AlbaRaw","AlbaRoasted","AlbaGround","JavaRaw","JavaRoasted","JavaGround","CryoRaw","CryoRoasted","CryoGround","PyroRaw","PyroRoasted","PyroGround","AetherRaw","AetherRoasted","AetherGround"}
local EXCHANGE_CENTER=Vector3.new(400,1700,-60)
local EXCHANGE_BONUS=1.25
local bmCfg=catalog.blackMarket or {}
local BM_CENTER=bmCfg.center and Vector3.new(bmCfg.center[1],bmCfg.center[2],bmCfg.center[3]) or Vector3.new(-18500,28500,-135000)
local BM_SAFE_RAD=bmCfg.safeRadius or 240
local BM_BONUS=bmCfg.bonus or 1.65
local PLAYER_CARGO_CAP_KG=tonumber(catalog.PLAYER_CARGO_CAP_KG) or 25
local BM_MAP_COST=tonumber(catalog.BLACK_MARKET_MAP_COST) or 40000
local INFORMANT_CENTER=Vector3.new(-36,1600,-36)
local function playerCargoKg(p)
 if catalog.calcPlayerCargoKg then
  local ok,v=pcall(catalog.calcPlayerCargoKg,p)
  if ok and type(v)=="number" then return v end
 end
 local kg=0
 for _,k in VAULT_KEYS do
  local n=number(p:GetAttribute(k))
  if n>0 then kg+=GRAM_KEYS[k] and (n/1000) or n end
 end
 return kg
end
local function fmtKgShort(kg)
 return string.format("%.2f",math.max(0,kg or 0))
end
local ROAST_STAGES={
 Roast={{"Coffee","RoastedCoffee"},{"AlbaRaw","AlbaRoasted"},{"JavaRaw","JavaRoasted"},{"CryoRaw","CryoRoasted"},{"PyroRaw","PyroRoasted"},{"AetherRaw","AetherRoasted"}},
 Grind={{"RoastedCoffee","GroundCoffee"},{"AlbaRoasted","AlbaGround"},{"JavaRoasted","JavaGround"},{"CryoRoasted","CryoGround"},{"PyroRoasted","PyroGround"},{"AetherRoasted","AetherGround"}},
 Infuse={{"GroundCoffee","InfusedCoffee"},{"AlbaGround","AlbaInfused"},{"JavaGround","JavaInfused"},{"CryoGround","CryoInfused"},{"PyroGround","PyroInfused"},{"AetherGround","AetherInfused"}},
}
local CAPITAL_KIT={
 {18,20},{32,4},{33,2},{34,4},{35,2},{81,2},{82,4},{74,2},{61,2},{43,2},{38,2},
 {59,1},{60,1},{91,1},{94,1},{95,1},{26,10},{24,10},{27,10},{98,2},{97,2},{100,2}
}
local legacyByKind={}
local devByKind={}
for _,item in catalog.products do
 if item[5] then legacyByKind[item[5]]=item end
end
for _,item in catalog.devParts do
 if item[5] then legacyByKind[item[5]]=item devByKind[item[5]]=true end
end
local function cloneLinks(links)
 if type(links)~="table" then return nil end
 local out={}
 for _,l in links do
  if type(l)=="table" and type(l[1])=="number" and type(l[2])=="number" and type(l[3])=="number" then
   table.insert(out,{l[1],l[2],l[3]})
  end
 end
 return out
end
local function valid(n,max)
 return type(n)=="number" and n%1==0 and n>=1 and n<=max
end
local function number(n)
 return valid(n,1000000000) and n or 0
end
local function normalizeSlot(slot)
 if type(slot)=="number" and slot%1==0 then
  return math.clamp(slot,1,MAX_SLOTS)
 end
 return 1
end
local function clonePlan(plan)
 if type(plan)~="table" then return nil end
 return table.clone(plan)
end
local function cleanSlots(raw,legacyPlan,legacyLinks)
 local out={}
 local hasAny=false
 if type(raw)=="table" then
  for s=1,MAX_SLOTS do
   local entry=raw[s] or raw[tostring(s)]
   if type(entry)=="table" and type(entry.plan)=="table" then
    out[s]={plan=clonePlan(entry.plan),links=cloneLinks(entry.links)}
    hasAny=true
   end
  end
 end
 if not hasAny and type(legacyPlan)=="table" then
  out[1]={plan=clonePlan(legacyPlan),links=cloneLinks(legacyLinks)}
 end
 return out
end
local function syncSlotCounts(p,r)
 local slots=r.slots
 for s=1,MAX_SLOTS do
  local entry=slots and slots[s]
  p:SetAttribute("Slot"..s.."Count",(entry and entry.plan and #entry.plan) or 0)
 end
end
local function cleanVault(raw)
 local out={}
 if type(raw)~="table" then return out end
 for _,k in VAULT_KEYS do
  local v=raw[k]
  if type(v)=="number" and v%1==0 and v>0 then
   out[k]=math.min(1000000000,v)
  end
 end
 return out
end
local function titanMultFor(p)
 local active=p:GetAttribute("TitanLeased")==true or p:GetAttribute("Bay")==17
 local mult=(catalog.titanYard and catalog.titanYard.marketBonus) or 1.25
 if not active then return 1,false,0 end
 local pct=math.floor((mult-1)*100+0.5)
 return mult,true,pct
end
local function toolNameFor(tier)
 local t=catalog.handTools and catalog.handTools[tier]
 return t and t.name or ("Tier "..tostring(tier).." tool")
end
local function lineSellValue(key,qty,bonusMult,titanMult)
 if qty<=0 then return 0 end
 local base=0
 for _,row in catalog.commodities or {} do
  if row.key==key then base=qty*row.sell break end
 end
 if base==0 and catalog.coffeeGrades then
  for _,row in catalog.coffeeGrades do
   if row.key==key then base=(qty/1000)*row.sellPerKg break end
  end
 end
 if base<=0 then return 0 end
 local total=base*bonusMult*titanMult
 if GRAM_KEYS[key] and qty<100 then
  return math.max(1,math.floor(total+0.5))
 end
 return math.ceil(total-1e-9)
end
local function spendCoins(p,cost)
 local cash=number(p:GetAttribute("Credits"))
 local bank=number(p:GetAttribute("Bank"))
 if cost<=0 then return true,0 end
 if cash>=cost then
  p:SetAttribute("Credits",cash-cost)
  return true,0
 end
 if cash+bank>=cost then
  local fromBank=cost-cash
  p:SetAttribute("Credits",0)
  p:SetAttribute("Bank",bank-fromBank)
  return true,fromBank
 end
 return false,0
end
local function bankNote(fromBank)
 return fromBank>0 and (" (paid "..fromBank.." from Bank)") or ""
end
local function syncVaultAttrs(p,r)
 local vault=r and r.vault or {}
 local coffeeKg=0
 local oreQty=0
 local estValue=0
 local titanMult=titanMultFor(p)
 for _,k in VAULT_KEYS do
  local qty=number(vault[k])
  p:SetAttribute("Vault_"..k,qty)
  if qty>0 then
   if k=="Ore" or k=="RefinedAlloy" then
    oreQty+=qty
   elseif GRAM_KEYS[k] then
    coffeeKg+=qty/1000
   else
    coffeeKg+=qty
   end
   estValue+=lineSellValue(k,qty,EXCHANGE_BONUS,titanMult)
  end
 end
 p:SetAttribute("VaultCoffeeKg",math.floor(coffeeKg*100+0.5)/100)
 p:SetAttribute("VaultOreQty",oreQty)
 p:SetAttribute("VaultEstValue",estValue)
end
local function cleanCapInv(raw)
 local out={}
 if type(raw)~="table" then return out end
 for k,v in raw do
  local id=tonumber(k)
  if id and id%1==0 and id>=18 and id<=MAX_BLOCK_ID and type(v)=="number" and v%1==0 and v>0 then
   out[tostring(id)]=math.min(MAX_CAP_STOCK,v)
  end
 end
 return out
end
local function syncCapStock(p,r,kind)
 local base=STARTER_CAP[kind] or 0
 p:SetAttribute("Stock"..kind,base+(r.capInv[tostring(kind)] or 0))
end
local function blockInfo(kind)
 local cb=getCB()
 local spec=cb and cb.get(kind)
 local leg=legacyByKind[kind]
 if type(spec)=="table" then
  return {
   name=spec.name or (leg and leg[1]) or ("Block #"..kind),
   price=(type(spec.price)=="number" and spec.price) or (leg and leg[2]) or 0,
   requiresTool=spec.requiresTool or (leg and leg[6]),
   max=spec.max or (leg and leg[4]) or MAX_CAP_STOCK,
   devOnly=(spec.devOnly==true) or (devByKind[kind] and (type(spec.price)~="number" or spec.price<=0)),
   blackMarketOnly=(spec.blackMarketOnly==true),
   leg=leg
  }
 end
 if leg then
  return {
   name=leg[1],
   price=leg[2] or 0,
   requiresTool=leg[6],
   max=leg[4] or MAX_CAP_STOCK,
   devOnly=devByKind[kind]==true,
   leg=leg
  }
 end
 return nil
end
local function apply(p,r)
 p:SetAttribute("Suit",r.s or 1)
 p:SetAttribute("GloveColor",r.g and catalog.colors[r.g][2])
 p:SetAttribute("OriginCity",r.f and catalog.houses[r.f][2])
 p:SetAttribute("Faction",r.f)
end
local function suitSpecFor(tier)
 local list=catalog.suitUpgrades
 if type(list)=="table" and #list>0 then
  return list[math.clamp(math.floor(tonumber(tier) or 1),1,#list)]
 end
 return {tier=1,name="Spacesuit Tier I",price=0,maxO2=100,maxHP=100,drainMult=1.0,refillMult=1.0,walkSpeed=14,sprintSpeed=21}
end
local function applySuitAttrs(p,tier)
 local sp=suitSpecFor(tier)
 p:SetAttribute("SuitTier",sp.tier or math.max(1,tonumber(tier) or 1))
 local ch=p.Character
 if ch and ch.SetAttribute then
  ch:SetAttribute("SuitMaxO2",sp.maxO2 or 100)
  local curO2=ch.GetAttribute and ch:GetAttribute("SuitO2")
  if type(curO2)~="number" or curO2<sp.maxO2 then
   ch:SetAttribute("SuitO2",sp.maxO2 or 100)
  end
  local h=ch.FindFirstChildOfClass and ch:FindFirstChildOfClass("Humanoid")
  if h and h.Health>0 then
   h.MaxHealth=sp.maxHP or 100
   h.Health=h.MaxHealth
   local sprinting=ch.GetAttribute and (ch:GetAttribute("Sprinting")==true or ch:GetAttribute("Stance")=="Sprint")
   h.WalkSpeed=sprinting and (sp.sprintSpeed or sp.walkSpeed or 14) or (sp.walkSpeed or 14)
  end
 end
end
local function applyClanAttrs(p,r)
 if r and r.clanId then
  p:SetAttribute("ClanId",r.clanId)
  p:SetAttribute("ClanName",r.clanName or "")
  p:SetAttribute("ClanTag",r.clanTag or "")
  p:SetAttribute("ClanColor",r.clanColor or "84f5ed")
  p:SetAttribute("ClanRole",r.clanRole or "Member")
 else
  p:SetAttribute("ClanId",nil)
  p:SetAttribute("ClanName",nil)
  p:SetAttribute("ClanTag",nil)
  p:SetAttribute("ClanColor",nil)
  p:SetAttribute("ClanRole",nil)
 end
end
local function sanitizeClanText(raw,minLen,maxLen,upper)
 if type(raw)~="string" then return nil end
 local s=string.gsub(raw,"^%s+","")
 s=string.gsub(s,"%s+$","")
 s=string.gsub(s,"%s+"," ")
 if upper then
  s=string.upper(string.gsub(s,"[^%w]",""))
 else
  s=string.gsub(s,"[%c|]","")
 end
 if #s<minLen or #s>maxLen then return nil end
 return s
end
local function filterClanString(p,txt)
 local out=txt
 pcall(function()
  local ts=game:GetService("TextService")
  if ts and ts.FilterStringAsync then
   local res=ts:FilterStringAsync(txt,p.UserId)
   if res and res.GetNonChatStringForBroadcastAsync then
    local f=res:GetNonChatStringForBroadcastAsync()
    if type(f)=="string" and #f>0 then out=f end
   end
  end
 end)
 return out
end
local function persistClan(clan)
 if not clanStore or not clan or not clan.id then return end
 pcall(function()
  clanStore:UpdateAsync("clan_"..clan.id,function() return clan end)
 end)
end
local function restore(p,r,v)
 for _,key in fields do p:SetAttribute(key,number(v[key])) end
 local toolTier=number(v.ToolTier)
 if toolTier<1 then toolTier=1 elseif toolTier>#catalog.handTools then toolTier=#catalog.handTools end
 p:SetAttribute("ToolTier",toolTier)
 local maxSuit=(type(catalog.suitUpgrades)=="table" and #catalog.suitUpgrades>0) and #catalog.suitUpgrades or 5
 local suitTier=number(v.SuitTier)
 if suitTier<1 then suitTier=1 elseif suitTier>maxSuit then suitTier=maxSuit end
 applySuitAttrs(p,suitTier)
 if type(v.clanId)=="string" and v.clanId~="" then
  r.clanId=v.clanId
  r.clanName=type(v.clanName)=="string" and v.clanName or "Clan"
  r.clanTag=type(v.clanTag)=="string" and v.clanTag or "CLAN"
  r.clanColor=type(v.clanColor)=="string" and v.clanColor or "84f5ed"
  r.clanRole=type(v.clanRole)=="string" and v.clanRole or "Member"
  if not clans[r.clanId] then
   clans[r.clanId]={id=r.clanId,name=r.clanName,tag=r.clanTag,color=r.clanColor,leaderId=r.clanRole=="Leader" and p.UserId or 0}
  end
 else
  r.clanId=nil r.clanName=nil r.clanTag=nil r.clanColor=nil r.clanRole=nil
 end
 applyClanAttrs(p,r)
 local oldInv=r.capInv
 r.f=nil r.g=nil r.s=nil
 r.slots=cleanSlots(v.slots,v.plan,v.links)
 local s1=r.slots[1]
 r.plan=s1 and s1.plan or nil
 r.links=s1 and s1.links or nil
 r.capInv=cleanCapInv(v.capInv)
 r.vault=cleanVault(v.vault)
 if valid(v.f,3) and valid(v.g,#catalog.colors) then
  r.f=v.f r.g=v.g r.s=valid(v.s,#catalog.suits) and v.s or 1
 end
 apply(p,r)
 p:SetAttribute("TitanLeased",v.titanLeased==true or nil)
 p:SetAttribute("BlackMarketMap",v.blackMarketMap==true or nil)
 syncSlotCounts(p,r)
 syncVaultAttrs(p,r)
 for i,count in {2+p:GetAttribute("Plates"),1+p:GetAttribute("Cockpits"),1+p:GetAttribute("Reactors"),1+p:GetAttribute("Gyros"),2+p:GetAttribute("Retro"),p:GetAttribute("OxygenTanks"),p:GetAttribute("FuelTanks"),p:GetAttribute("CargoPods"),p:GetAttribute("MiningDrills"),1+p:GetAttribute("Batteries"),p:GetAttribute("Generators"),p:GetAttribute("CrewSeats"),p:GetAttribute("Roasters"),p:GetAttribute("Infusers"),p:GetAttribute("Spotlights"),p:GetAttribute("Wings"),p:GetAttribute("ShieldCaps")} do
  p:SetAttribute("Stock"..i,count)
 end
 if oldInv then
  for k in oldInv do
   local id=tonumber(k)
   if id and id>=18 and id<=MAX_BLOCK_ID and not STARTER_CAP[id] then
    p:SetAttribute("Stock"..id,0)
   end
  end
 end
 for k,count in r.capInv do
  local id=tonumber(k)
  if id and id>=18 and id<=MAX_BLOCK_ID then
   p:SetAttribute("Stock"..id,count)
  end
 end
 for id,base in STARTER_CAP do
  p:SetAttribute("Stock"..id,base+(r.capInv[tostring(id)] or 0))
 end
end
local function save(p,reset)
 local r=profiles[p]
 if not r or not r.online then return false end
 while r.writing do task.wait(.1) end
 if profiles[p]~=r or not r.online then return false end
 r.writing=true
 local row={schema=2,revision=r.rev+1,token=game:GetService("HttpService"):GenerateGUID(false)}
 if not reset then
  row.f=r.f row.g=r.g row.s=r.s
  local s1=r.slots and r.slots[1]
  row.plan=(s1 and s1.plan) or r.plan
  row.links=(s1 and s1.links) or r.links
  local slotsOut={}
  for s=1,MAX_SLOTS do
   local entry=r.slots and r.slots[s]
   if entry and entry.plan then
    slotsOut[tostring(s)]={plan=entry.plan,links=entry.links}
   end
  end
  if next(slotsOut) then row.slots=slotsOut end
  local inv={}
  for k,v in r.capInv or {} do if type(v)=="number" and v>0 then inv[k]=v end end
  row.capInv=inv
  local vaultOut={}
  for _,k in VAULT_KEYS do
   local amt=r.vault and r.vault[k]
   if type(amt)=="number" and amt%1==0 and amt>0 then vaultOut[k]=math.min(1000000000,amt) end
  end
  row.vault=vaultOut
  row.titanLeased=p:GetAttribute("TitanLeased")==true or nil
  row.blackMarketMap=p:GetAttribute("BlackMarketMap")==true or nil
  if r.clanId then
   row.clanId=r.clanId row.clanName=r.clanName row.clanTag=r.clanTag row.clanColor=r.clanColor row.clanRole=r.clanRole
  end
  for _,key in fields do row[key]=number(p:GetAttribute(key)) end
 end
 local ok,value
 for attempt=1,3 do
  ok,value=pcall(function()
   return store:UpdateAsync(r.key,function(old)
    if old and old.token==row.token then return old end
    if (old and old.revision or 0)~=r.rev then return nil end
    return row
   end)
  end)
  if ok then break end
  if attempt<3 then task.wait(attempt) end
 end
 local success=ok and value and value.token==row.token
 if success then r.rev=row.revision
 elseif ok then r.online=false p:SetAttribute("RegistryOnline",false) end
 r.writing=false
 if not success then warn("Profile write deferred for",p.UserId) end
 p:SetAttribute("SaveFailed",not success)
 return success==true
end
local function queueSave(p,r)
 if r and r.online and not r.queued then
  r.queued=true
  task.delay(6,function()
   r.queued=nil
   if profiles[p]==r and not r.reset then save(p) end
  end)
 end
end
function api.depositToVault(p,itemsTable)
 local r=profiles[p]
 if not r or type(itemsTable)~="table" then return 0,0 end
 r.vault=r.vault or {}
 local totalCoffeeKg=0
 local totalOre=0
 for k,amt in itemsTable do
  if VAULT_KEY_SET[k] and type(amt)=="number" and amt%1==0 and amt>0 then
   local cur=r.vault[k] or 0
   local add=math.min(amt,1000000000-cur)
   if add>0 then
    r.vault[k]=cur+add
    if k=="Ore" or k=="RefinedAlloy" then
     totalOre+=add
    elseif GRAM_KEYS[k] then
     totalCoffeeKg+=add/1000
    else
     totalCoffeeKg+=add
    end
   end
  end
 end
 syncVaultAttrs(p,r)
 if totalCoffeeKg>0 or totalOre>0 then queueSave(p,r) end
 return math.floor(totalCoffeeKg*100+0.5)/100,totalOre
end
local function sellVaultWithBonus(p,mode,bonusMult,label)
 local r=profiles[p]
 if not r then return 0,"Profile unavailable" end
 r.vault=r.vault or {}
 mode=(mode=="Vault" or mode=="Personal" or mode=="All") and mode or "Vault"
 local sellVaultFlag=(mode=="Vault" or mode=="All")
 local sellPersonalFlag=(mode=="Personal" or mode=="All")
 local titanMult,titanBonus,titanPct=titanMultFor(p)
 local earnedSC=0
 local soldCoffeeKg=0
 local soldOre=0
 for _,k in VAULT_KEYS do
  local move=0
  if sellVaultFlag then
   local have=number(r.vault[k])
   if have>0 then
    move+=have
    r.vault[k]=0
   end
  end
  if sellPersonalFlag then
   local have=number(p:GetAttribute(k))
   if have>0 then
    move+=have
    p:SetAttribute(k,0)
   end
  end
  if move>0 then
   earnedSC+=lineSellValue(k,move,bonusMult,titanMult)
   if k=="Ore" or k=="RefinedAlloy" then
    soldOre+=move
   elseif GRAM_KEYS[k] then
    soldCoffeeKg+=move/1000
   else
    soldCoffeeKg+=move
   end
  end
 end
 syncVaultAttrs(p,r)
 if earnedSC<=0 then
  return 0,"Nothing to sell ("..mode..")"
 end
 local cash=number(p:GetAttribute("Credits"))
 p:SetAttribute("Credits",math.min(1000000000,cash+earnedSC))
 if r.online then save(p) end
 local pct=math.floor((bonusMult-1)*100+0.5)
 local summary=string.format("Sold everything%s for +%d Space Credits! (+%d%% %s!%s)",label=="Black Market" and " at Black Market" or "",earnedSC,pct,label,titanBonus and (" +"..titanPct.."% Titan!") or "")
 return earnedSC,summary
end
function api.sellVault(p,mode)
 return sellVaultWithBonus(p,mode,EXCHANGE_BONUS,"Coffee Shop Bonus")
end
function api.sellBlackMarketAll(p)
 return sellVaultWithBonus(p,"All",BM_BONUS,"Black Market")
end
local FRIENDLY_VAULT_NAMES={
 Ore="Space Ore",
 RefinedAlloy="Metal Bars",
 Coffee="Raw Coffee",
 RoastedCoffee="Roasted Coffee",
 GroundCoffee="Ground Espresso",
 InfusedCoffee="Super Coffee",
 AlbaRaw="Alba Raw Beans",
 AlbaRoasted="Alba Roasted",
 AlbaGround="Alba Ground",
 AlbaInfused="Alba Super Coffee",
 JavaRaw="Java Raw Beans",
 JavaRoasted="Java Roasted",
 JavaGround="Java Ground",
 JavaInfused="Java Super Coffee",
 CryoRaw="Cryo Raw Beans",
 CryoRoasted="Cryo Roasted",
 CryoGround="Cryo Ground",
 CryoInfused="Cryo Super Coffee",
 PyroRaw="Pyro Raw Beans",
 PyroRoasted="Pyro Roasted",
 PyroGround="Pyro Ground",
 PyroInfused="Pyro Super Coffee",
 AetherRaw="Aether Raw Beans",
 AetherRoasted="Aether Roasted",
 AetherGround="Aether Ground",
 AetherInfused="Aether Super Coffee",
}
local function sellItemWithBonus(p,key,amountOrAll,bonusMult,isBlackMarket)
 local r=profiles[p]
 if not r then return 0,"Profile unavailable" end
 if type(key)~="string" or not FRIENDLY_VAULT_NAMES[key] then
  return 0,"Unknown item"
 end
 r.vault=r.vault or {}
 local vHave=number(r.vault[key])
 local pHave=number(p:GetAttribute(key))
 local totalHave=vHave+pHave
 if totalHave<=0 then
  return 0,"You don't have any "..FRIENDLY_VAULT_NAMES[key].." to sell!"
 end
 local want=totalHave
 if amountOrAll~="All" and amountOrAll~=nil then
  if not valid(amountOrAll,totalHave) then
   return 0,"Invalid amount"
  end
  want=amountOrAll
  if GRAM_KEYS[key] and want<100 and want<totalHave then
   return 0,"Sell at least 100g (or tap SELL ALL)!"
  end
 end
 local fromVault=math.min(vHave,want)
 local fromBag=want-fromVault
 if fromVault>0 then r.vault[key]=vHave-fromVault end
 if fromBag>0 then p:SetAttribute(key,pHave-fromBag) end
 local titanMult,titanBonus,titanPct=titanMultFor(p)
 local earnedSC=lineSellValue(key,want,bonusMult,titanMult)
 syncVaultAttrs(p,r)
 if earnedSC<=0 then return 0,"Nothing to sell" end
 local cash=number(p:GetAttribute("Credits"))
 p:SetAttribute("Credits",math.min(1000000000,cash+earnedSC))
 if r.online then save(p) end
 local titanNote=titanBonus and (" +"..titanPct.."% Titan!") or ""
 local pct=math.floor((bonusMult-1)*100+0.5)
 local summary
 if isBlackMarket then
  summary=string.format("Sold %s at Black Market for +%d Space Credits! (+%d%% Bonus!%s)",FRIENDLY_VAULT_NAMES[key],earnedSC,pct,titanNote)
 else
  summary=string.format("Sold %s for +%d Space Credits! (+%d%% Bonus!%s)",FRIENDLY_VAULT_NAMES[key],earnedSC,pct,titanNote)
 end
 return earnedSC,summary
end
function api.sellExchangeItem(p,key,amountOrAll)
 return sellItemWithBonus(p,key,amountOrAll,EXCHANGE_BONUS,false)
end
function api.sellBlackMarketItem(p,key,amountOrAll)
 return sellItemWithBonus(p,key,amountOrAll,BM_BONUS,true)
end
function api.roastVault(p,stage)
 return 0,"Coffee can only be roasted, ground & infused aboard your ship (use Roaster / Infuser blocks)!"
end
function api.onPlayerDeath(p)
 local r=profiles[p]
 if not r or r.reset or p:GetAttribute("Resetting")==true then return 0,0,0 end
 local cash=number(p:GetAttribute("Credits"))
 local keep=math.floor(cash/2)
 local lostSC=cash-keep
 p:SetAttribute("Credits",keep)
 local lostBagKg=0
 for _,k in VAULT_KEYS do
  local have=number(p:GetAttribute(k))
  if have>0 then
   lostBagKg+=GRAM_KEYS[k] and (have/1000) or have
   p:SetAttribute(k,0)
  end
 end
 local lostShipKg=0
 if api.clearShipCargo then
  local okC,v=pcall(api.clearShipCargo,p)
  if okC and type(v)=="number" then lostShipKg=v end
 end
 if r.online then save(p) end
 local parts={}
 if lostSC>0 then table.insert(parts,"-"..lostSC.." SC") end
 if lostBagKg>0 then table.insert(parts,fmtKgShort(lostBagKg).." kg bag cargo") end
 if lostShipKg>0 then table.insert(parts,fmtKgShort(lostShipKg).." kg ship cargo") end
 local summary=#parts>0 and ("YOU DIED! Lost "..table.concat(parts,", ")..". Tools, Bank & Coffee Vault are safe!") or "YOU DIED! Tools, Bank & Coffee Vault are safe!"
 if event and event.FireClient then event:FireClient(p,summary) end
 return lostSC,lostBagKg,lostShipKg
end
function api.blueprint(p,plan,links,slot)
 local r=profiles[p]
 if not r or r.reset then return end
 local idx=normalizeSlot(slot)
 r.slots=r.slots or {}
 if plan then
  local clonedPlan=table.clone(plan)
  local clonedLinks=links~=nil and cloneLinks(links) or (r.slots[idx] and r.slots[idx].links) or nil
  r.slots[idx]={plan=clonedPlan,links=clonedLinks}
  if idx==1 then
   r.plan=clonedPlan
   r.links=clonedLinks
  end
  syncSlotCounts(p,r)
  return save(p)
 end
 local entry=r.slots[idx]
 if not entry and idx==1 and r.plan then
  return r.plan,r.links
 end
 if entry then return entry.plan,entry.links end
 return nil,nil
end
local function access(p)
 if game.CreatorType==Enum.CreatorType.User then return game.CreatorId==p.UserId end
 if game.CreatorId~=7300278 then return false end
 local g=game:GetService("GroupService")
 local ok,info=pcall(function() return g:GetGroupInfoAsync(game.CreatorId) end)
 if ok and info.Owner and info.Owner.Id==p.UserId then return true end
 local result=g:GetRolesInGroupAsync(p.UserId,game.CreatorId)
 for _,role in result.Roles do
  if role.Rank==255 or (role.Rank==254 and role.Name=="Développeur") then return true end
 end
 return false
end
local function load(p)
 local r={key="pilot_"..p.UserId,rev=0,capInv={},slots={},vault={}}
 profiles[p]=r
 local ok,v=false,nil
 if store and p.UserId>0 then
  for attempt=1,3 do
   ok,v=pcall(function()
    local row=store:GetAsync(r.key)
    if row then assert(row.schema==2) return row end
    if studio then return {} end
    local old=data:GetDataStore("AsterIdentity_v1"):GetAsync("guest_"..p.UserId) or {}
    return {f=old.f,g=old.g,plan=data:GetDataStore("AsterHull1"):GetAsync("p"..p.UserId)}
   end)
   if ok then break end
   if attempt<3 then task.wait(attempt) end
  end
 end
 if not p.Parent or profiles[p]~=r then return end
 if not ok then v={} end
 r.online=ok r.rev=v.revision or 0
 restore(p,r,v)
 p:SetAttribute("RegistryOnline",ok)
 p:SetAttribute("RegistryReady",true)
 task.spawn(function()
  local good,allowed=pcall(access,p)
  if good and allowed and p.Parent then r.dev=true p:SetAttribute("Developer",true) end
 end)
end
local function tell(p,text) event:FireClient(p,text) end
local function dist(a,b)
 local d=a-b
 return math.sqrt(d.X*d.X+d.Y*d.Y+d.Z*d.Z)
end
local KIOSK_NAMES={"PartsTerminal","MiningTerminal","CapitalFoundry","ArmoryTerminal","SelfOrderKiosk","VendingTerminal","PizzaTablet","BurgerTablet","BlackMarketTerminal","BlackMarketFence"}
local KIOSK_SET={}
for _,kName in KIOSK_NAMES do KIOSK_SET[kName]=true end
local function instPos(inst)
 if not inst then return nil end
 if type(inst.IsA)=="function" then
  if inst:IsA("BasePart") then return inst.Position end
  if inst:IsA("Model") and inst.PrimaryPart then return inst.PrimaryPart.Position end
  return nil
 end
 return inst.Position
end
local function checkContainer(container,nameSet,pos)
 if not container then return false end
 if type(container.GetDescendants)=="function" then
  for _,inst in container:GetDescendants() do
   if nameSet[inst.Name] then
    local p=instPos(inst)
    if p and dist(pos,p)<=14 then return true end
   end
  end
 elseif type(container.FindFirstChild)=="function" then
  for name in nameSet do
   local inst=container:FindFirstChild(name,true)
   local p=instPos(inst)
   if p and dist(pos,p)<=14 then return true end
  end
 end
 return false
end
local function nearSet(p,nameSet)
 local c=p.Character local root=c and c.PrimaryPart
 if not root or root.Anchored or c:GetAttribute("Flying") then return false end
 local pos=root.Position
 local map=workspace:FindFirstChild("Map")
 if map then
  if checkContainer(map:FindFirstChild("Exchange"),nameSet,pos) then return true end
  if checkContainer(map:FindFirstChild("Aster Coffee Exchange"),nameSet,pos) then return true end
  if checkContainer(map:FindFirstChild("Aster Valley"),nameSet,pos) then return true end
  if checkContainer(map:FindFirstChild("Aster Hotel"),nameSet,pos) then return true end
  if checkContainer(map:FindFirstChild("Black Market Meteor"),nameSet,pos) then return true end
 end
 if checkContainer(workspace:FindFirstChild("Black Market Meteor"),nameSet,pos) then return true end
 if checkContainer(workspace:FindFirstChild("MiningShop"),nameSet,pos) then return true end
 if checkContainer(workspace:FindFirstChild("OrbitalStation"),nameSet,pos) then return true end
 return false
end
local function near(p,name)
 return nearSet(p,{[name]=true})
end
local function nearBlackMarket(p)
 local c=p.Character
 local root=c and c.PrimaryPart
 if not root or c:GetAttribute("Flying") then return false end
 if dist(root.Position,BM_CENTER)<=math.max(260,BM_SAFE_RAD) then return true end
 if near(p,"BlackMarketTerminal") or near(p,"BlackMarketFence") then return true end
 return false
end
local function nearExchange(p)
 local c=p.Character
 local root=c and c.PrimaryPart
 if not root then return studio end
 if c:GetAttribute("Flying") then return false end
 return dist(root.Position,EXCHANGE_CENTER)<=150
end
local function nearInformant(p)
 local c=p.Character
 local root=c and c.PrimaryPart
 if not root then return studio end
 if c:GetAttribute("Flying") then return false end
 local npc=workspace:FindFirstChild("Informant_BlackMarket",true)
 local pos=INFORMANT_CENTER
 if npc and npc.Position then pos=npc.Position
 elseif npc and npc.GetPivot then
  local okP,pv=pcall(function() return npc:GetPivot().Position end)
  if okP and pv then pos=pv end
 end
 return dist(root.Position,pos)<=26 or dist(root.Position,INFORMANT_CENTER)<=26
end
local PARTS_SHOP_SET={PartsTerminal=true,CapitalFoundry=true,ArmoryTerminal=true,BlackMarketTerminal=true}
local function nearPartsShop(p)
 return nearSet(p,PARTS_SHOP_SET)
end
local function isDecorBlock(kind)
 local cb=getCB()
 local spec=cb and cb.get(kind)
 return spec~=nil and spec.isDecor==true
end
local function nearAnyKiosk(p)
 return nearSet(p,KIOSK_SET)
end
event.OnServerEvent:Connect(function(p,action,n,s,colOrExtra)
 local r=profiles[p]
 if not r or r.reset or not p:GetAttribute("RegistryReady") then return end
 if type(action)=="number" then
  if r.f or not valid(action,3) or not valid(n,#catalog.colors) or not valid(s or 1,#catalog.suits) then return end
  r.f=action r.g=n r.s=s or 1 apply(p,r) save(p) return
 end
 if not r.f or os.clock()<(r.next or 0) then return end
 r.next=os.clock()+.18
 local cash=number(p:GetAttribute("Credits"))
 local bank=number(p:GetAttribute("Bank"))
 if action=="Deposit" or action=="Withdraw" then
  if not near(p,"BankTerminal") then return end
  local balance=action=="Deposit" and cash or bank
  if n=="All" then n=balance end
  if not valid(n,balance) then tell(p,"Not enough Space Credits!") return end
  local delta=action=="Deposit" and n or -n
  if math.max(cash-delta,bank+delta)>1000000000 then return end
  p:SetAttribute("Credits",cash-delta) p:SetAttribute("Bank",bank+delta)
  tell(p,action.." complete   /   "..n.." Space Credits")
 elseif action=="Buy" or action=="Grant" then
  if not valid(n,#catalog.products+(action=="Grant" and #catalog.devParts or 0)) then return end
  local item=catalog.products[n] or catalog.devParts[n-#catalog.products]
  if action=="Grant" then if not r.dev then return end
  elseif item[5]~=nil then
   if not nearPartsShop(p) then
    if near(p,"MiningTerminal") then
     tell(p,"Buy ship parts at Parts Shop (Vector Parts) or Capital Foundry!")
    end
    return
   end
  elseif not nearAnyKiosk(p) then return end
  if action=="Buy" and item[6] and (p:GetAttribute("ToolTier") or 1)<item[6] then
   tell(p,"Unlock "..toolNameFor(item[6]).." (Tier "..item[6]..") first") return
  end
  local price=action=="Buy" and item[2] or 0
  local qty=p:GetAttribute(item[3]) or 0
  if qty>=item[4] then tell(p,"Capacity reached") return end
  if item[3]=="Coffee" and playerCargoKg(p)+1>PLAYER_CARGO_CAP_KG+1e-6 then
   tell(p,"Backpack full ("..fmtKgShort(playerCargoKg(p)).." / "..PLAYER_CARGO_CAP_KG.." kg max)! Store cargo in Ship Hold or Coffee Vault.") return
  end
  local fromBank=0
  if action=="Buy" then
   local okPaid
   okPaid,fromBank=spendCoins(p,price)
   if not okPaid then tell(p,"Not enough Space Credits (need "..price.." Space Credits)") return end
  end
  p:SetAttribute(item[3],qty+1)
  if item[5] then
   local stock="Stock"..item[5] p:SetAttribute(stock,(p:GetAttribute(stock) or 0)+1)
  end
  tell(p,item[1].." added"..bankNote(fromBank))
 elseif action=="BuyBlock" or action=="GrantBlock" then
  if not valid(n,MAX_BLOCK_ID) then return end
  local isGrant=action=="GrantBlock"
  if isGrant then
   if not r.dev then return end
  else
   local decorOk=isDecorBlock(n) and near(p,"SelfOrderKiosk")
   if not (nearPartsShop(p) or decorOk) then
    if near(p,"MiningTerminal") then
     tell(p,"Ship parts are sold at Parts Shop (Vector Parts)!")
    end
    return
   end
  end
  local info=blockInfo(n)
  if not info then
   if not isGrant or n<18 then tell(p,"Block unavailable") return end
   info={name="Block #"..n,price=0,max=MAX_CAP_STOCK}
  end
  if not isGrant then
   if info.devOnly and not r.dev then return end
   if info.blackMarketOnly and not nearBlackMarket(p) then
    tell(p,"Black Market exclusive! Fly to Obsidian Rift.") return
   end
   if info.requiresTool and (p:GetAttribute("ToolTier") or 1)<info.requiresTool then
    tell(p,"Unlock "..toolNameFor(info.requiresTool).." (Tier "..info.requiresTool..") first") return
   end
  end
  local qty=1
  if isGrant then
   qty=(type(s)=="number" and s%1==0) and math.clamp(s,1,50) or 1
  elseif s~=nil then
   if not valid(s,25) then tell(p,"Choose 1 to 25 blocks at a time") return end
   qty=s
  end
  if n<=17 and info.leg then
   local attr=info.leg[3]
   local cur=number(p:GetAttribute(attr))
   local add=isGrant and math.min(qty,info.max-cur) or qty
   if add<=0 or cur+add>info.max then tell(p,"Capacity reached") return end
   local fromBank=0
   if not isGrant then
    local cost=info.price*add
    local okPaid
    okPaid,fromBank=spendCoins(p,cost)
    if not okPaid then tell(p,"Not enough Space Credits (need "..cost.." Space Credits)") return end
   end
   p:SetAttribute(attr,cur+add)
   local stock="Stock"..n p:SetAttribute(stock,(p:GetAttribute(stock) or 0)+add)
   tell(p,info.name.." added"..(add>1 and (" (x"..add..")") or "")..bankNote(fromBank))
  else
   local key=tostring(n)
   local cur=r.capInv[key] or 0
   local maxCap=math.min(MAX_CAP_STOCK,info.max)
   local add=isGrant and math.min(qty,maxCap-cur) or qty
   if add<=0 or cur+add>maxCap then tell(p,"Capacity reached") return end
   local fromBank=0
   if not isGrant then
    local cost=info.price*add
    local okPaid
    okPaid,fromBank=spendCoins(p,cost)
    if not okPaid then tell(p,"Not enough Space Credits (need "..cost.." Space Credits)") return end
   end
   r.capInv[key]=cur+add
   syncCapStock(p,r,n)
   tell(p,info.name.." added"..(add>1 and (" (x"..add..")") or "")..bankNote(fromBank))
  end
 elseif action=="BuyItem" then
  if not nearAnyKiosk(p) then return end
  local item=type(n)=="string" and catalog.consumableByKey and catalog.consumableByKey[n]
  if not item then return end
  if item.blackMarketOnly and not nearBlackMarket(p) then
   tell(p,"Black Market exclusive! Fly to Obsidian Rift.") return
  end
  local qty=s==nil and 1 or s
  if not valid(qty,20) then return end
  local cur=number(p:GetAttribute(n))
  if cur+qty>item.max then tell(p,"Capacity reached") return end
  local cost=item.price*qty
  local okPaid,fromBank=spendCoins(p,cost)
  if not okPaid then tell(p,"Not enough Space Credits (need "..cost.." Space Credits)") return end
  p:SetAttribute(n,cur+qty)
  tell(p,item.name.." ×"..qty.." added   •   -"..cost.." Space Credits"..bankNote(fromBank))
 elseif action=="BuyCart" then
  if not nearAnyKiosk(p) then return end
  if type(n)~="table" or #n<1 or #n>30 then tell(p,"Invalid order") return end
  local blockReq={}
  local itemReq={}
  for i=1,#n do
   local entry=n[i]
   if type(entry)~="table" or not valid(entry.qty,99) then
    tell(p,"Invalid order item") return
   end
   if entry.type=="block" then
    if not valid(entry.id,MAX_BLOCK_ID) then tell(p,"Invalid order item") return end
    local curReq=blockReq[entry.id] or 0
    if curReq+entry.qty>MAX_CAP_STOCK then tell(p,"Capacity reached") return end
    blockReq[entry.id]=curReq+entry.qty
   elseif entry.type=="item" then
    if type(entry.id)~="string" or not (catalog.consumableByKey and catalog.consumableByKey[entry.id]) then
     tell(p,"Invalid order item") return
    end
    local curReq=itemReq[entry.id] or 0
    if curReq+entry.qty>MAX_CAP_STOCK then tell(p,"Capacity reached") return end
    itemReq[entry.id]=curReq+entry.qty
   else
    tell(p,"Invalid order item") return
   end
  end
  local toolTier=p:GetAttribute("ToolTier") or 1
  local totalCost=0
  local totalCount=0
  local blockPlan={}
  for id,qty in blockReq do
   local decorOk=isDecorBlock(id) and near(p,"SelfOrderKiosk")
   if not (nearPartsShop(p) or decorOk) then
    if near(p,"MiningTerminal") then
     tell(p,"Ship parts are sold at Parts Shop (Vector Parts)!")
    else
     tell(p,"Buy ship parts at Parts Shop (Vector Parts) or Capital Foundry!")
    end
    return
   end
   local info=blockInfo(id)
   if not info or info.devOnly or type(info.price)~="number" or info.price<0 then
    tell(p,"Invalid order item") return
   end
   if info.blackMarketOnly and not nearBlackMarket(p) then
    tell(p,"Black Market exclusive! Fly to Obsidian Rift.") return
   end
   if info.requiresTool and toolTier<info.requiresTool then
    tell(p,"Unlock "..toolNameFor(info.requiresTool).." (Tier "..info.requiresTool..") first") return
   end
   if id<=17 and info.leg then
    local cur=p:GetAttribute(info.leg[3]) or 0
    if cur+qty>info.max then tell(p,info.name.." capacity reached") return end
   else
    local cur=r.capInv[tostring(id)] or 0
    local maxCap=math.min(MAX_CAP_STOCK,info.max)
    if cur+qty>maxCap then tell(p,info.name.." capacity reached") return end
   end
   table.insert(blockPlan,{id=id,qty=qty,info=info})
   totalCost+=info.price*qty
   totalCount+=qty
  end
  for key,qty in itemReq do
   local item=catalog.consumableByKey[key]
   if item.blackMarketOnly and not nearBlackMarket(p) then
    tell(p,"Black Market exclusive! Fly to Obsidian Rift.") return
   end
   local cur=number(p:GetAttribute(key))
   if cur+qty>item.max then tell(p,item.name.." capacity reached") return end
   totalCost+=item.price*qty
   totalCount+=qty
  end
  if totalCost<0 then tell(p,"Invalid order") return end
  local okPaid,fromBank=spendCoins(p,totalCost)
  if not okPaid then
   tell(p,"Not enough Space Credits (need "..totalCost.." Space Credits)") return
  end
  for _,b in blockPlan do
   local id,qty,info=b.id,b.qty,b.info
   if id<=17 and info.leg then
    local attr=info.leg[3]
    local cur=p:GetAttribute(attr) or 0
    p:SetAttribute(attr,cur+qty)
    local stock="Stock"..id
    p:SetAttribute(stock,(p:GetAttribute(stock) or 0)+qty)
   else
    local key=tostring(id)
    local cur=r.capInv[key] or 0
    r.capInv[key]=cur+qty
    syncCapStock(p,r,id)
   end
  end
  for key,qty in itemReq do
   p:SetAttribute(key,number(p:GetAttribute(key))+qty)
  end
  tell(p,"Order complete   /   "..totalCount.." items   •   -"..totalCost.." Space Credits"..bankNote(fromBank))
 elseif action=="UpgradeSuit" then
  local list=catalog.suitUpgrades
  if type(list)~="table" or #list<2 then return end
  local cur=math.clamp(number(p:GetAttribute("SuitTier")),1,#list)
  local wantTier5=(n=="Tier5") or (cur==4 and nearBlackMarket(p))
  if wantTier5 then
   if not nearBlackMarket(p) then
    tell(p,"Tier V is Black Market exclusive! Fly to Obsidian Rift.") return
   end
   if cur>=5 then tell(p,"Max spacesuit tier reached!") return end
   local nxt=list[5]
   local okPaid,fromBank=spendCoins(p,nxt.price)
   if not okPaid then tell(p,"Not enough Space Credits (need "..nxt.price.." SC)") return end
   applySuitAttrs(p,5)
   tell(p,"Upgraded to "..nxt.name.."! (Max O2: "..nxt.maxO2..", HP: "..nxt.maxHP..")"..bankNote(fromBank))
  else
   if not (near(p,"MiningTerminal") or near(p,"PartsTerminal")) then return end
   if cur>=4 then
    tell(p,"Tier V is Black Market exclusive! Fly to Obsidian Rift.") return
   end
   local nxt=list[cur+1]
   local okPaid,fromBank=spendCoins(p,nxt.price)
   if not okPaid then tell(p,"Not enough Space Credits (need "..nxt.price.." SC)") return end
   applySuitAttrs(p,cur+1)
   tell(p,"Upgraded to "..nxt.name.."! (Max O2: "..nxt.maxO2..", HP: "..nxt.maxHP..")"..bankNote(fromBank))
  end
 elseif action=="CreateClan" then
  if r.clanId then tell(p,"Leave your current clan first.") return end
  local cleanName=sanitizeClanText(n,3,18,false)
  local cleanTag=sanitizeClanText(s,2,4,true)
  local colorHex=(type(colOrExtra)=="string" and CLAN_COLOR_SET[colOrExtra]) and colOrExtra or CLAN_COLORS[1]
  if not cleanName then tell(p,"Clan name must be 3 to 18 characters.") return end
  if not cleanTag then tell(p,"Clan tag must be 2 to 4 letters/numbers.") return end
  for _,existing in clans do
   if string.upper(existing.tag or "")==cleanTag then
    tell(p,"Tag ["..cleanTag.."] is already taken!") return
   end
  end
  cleanName=filterClanString(p,cleanName)
  local okPaid,fromBank=spendCoins(p,CLAN_CREATE_COST)
  if not okPaid then tell(p,"Need "..CLAN_CREATE_COST.." Space Credits to create a clan!") return end
  local newId="c_"..tostring(p.UserId).."_"..tostring(math.floor(os.clock()*1000))
  pcall(function() newId=tostring(game:GetService("HttpService"):GenerateGUID(false)) end)
  local clan={id=newId,name=cleanName,tag=cleanTag,color=colorHex,leaderId=p.UserId}
  clans[newId]=clan
  persistClan(clan)
  r.clanId=newId r.clanName=cleanName r.clanTag=cleanTag r.clanColor=colorHex r.clanRole="Leader"
  applyClanAttrs(p,r)
  p:SetAttribute("ClanInvite",nil)
  tell(p,"Clan ["..cleanTag.."] "..cleanName.." created!"..bankNote(fromBank))
 elseif action=="InviteClan" then
  if not r.clanId or r.clanRole~="Leader" then tell(p,"Only the clan leader can invite players.") return end
  local targetId=tonumber(n)
  if not targetId or targetId==p.UserId then return end
  local targetPl
  for pl,tr in profiles do
   if pl.UserId==targetId and not tr.clanId then targetPl=pl break end
  end
  if not targetPl then tell(p,"Player not found or already in a clan.") return end
  local payload=r.clanId.."|"..r.clanTag.."|"..r.clanName.."|"..r.clanColor.."|"..(p.DisplayName or p.Name or "Leader")
  targetPl:SetAttribute("ClanInvite",payload)
  tell(p,"Invited "..(targetPl.DisplayName or targetPl.Name or "player").." to ["..r.clanTag.."]!")
  tell(targetPl,"Clan invite from ["..r.clanTag.."] "..r.clanName.." — open Wrist OS [K]!")
 elseif action=="AcceptClanInvite" then
  if r.clanId then tell(p,"Leave your current clan first.") return end
  local inv=p:GetAttribute("ClanInvite")
  if type(inv)~="string" or inv=="" then return end
  local cid,ctag,cname,ccol=string.match(inv,"^([^|]+)|([^|]+)|([^|]+)|([^|]+)")
  if not cid or not ctag then p:SetAttribute("ClanInvite",nil) return end
  if not clans[cid] then
   clans[cid]={id=cid,name=cname or "Clan",tag=ctag,color=ccol or "84f5ed",leaderId=0}
  end
  r.clanId=cid r.clanName=cname or "Clan" r.clanTag=ctag r.clanColor=ccol or "84f5ed" r.clanRole="Member"
  applyClanAttrs(p,r)
  p:SetAttribute("ClanInvite",nil)
  tell(p,"Joined clan ["..ctag.."] "..r.clanName.."!")
 elseif action=="DeclineClanInvite" then
  p:SetAttribute("ClanInvite",nil)
  tell(p,"Clan invite declined.")
 elseif action=="LeaveClan" then
  if not r.clanId then return end
  local oldId,oldTag,wasLeader=r.clanId,r.clanTag,r.clanRole=="Leader"
  r.clanId=nil r.clanName=nil r.clanTag=nil r.clanColor=nil r.clanRole=nil
  applyClanAttrs(p,r)
  if wasLeader then
   local nextPl,nextRec
   for op,or2 in profiles do
    if op~=p and or2.clanId==oldId then nextPl=op nextRec=or2 break end
   end
   if nextPl and nextRec then
    nextRec.clanRole="Leader"
    applyClanAttrs(nextPl,nextRec)
    if clans[oldId] then clans[oldId].leaderId=nextPl.UserId persistClan(clans[oldId]) end
    tell(nextPl,"You are now leader of ["..tostring(oldTag).."]!")
   else
    clans[oldId]=nil
   end
  end
  tell(p,"Left clan ["..tostring(oldTag).."].")
 elseif action=="KickClan" then
  if not r.clanId or r.clanRole~="Leader" then return end
  local targetId=tonumber(n)
  if not targetId or targetId==p.UserId then return end
  for op,or2 in profiles do
   if op.UserId==targetId and or2.clanId==r.clanId then
    or2.clanId=nil or2.clanName=nil or2.clanTag=nil or2.clanColor=nil or2.clanRole=nil
    applyClanAttrs(op,or2)
    tell(op,"You were removed from ["..r.clanTag.."].")
    tell(p,"Removed "..(op.DisplayName or op.Name or "member").." from clan.")
    break
   end
  end
 elseif action=="UpgradeTool" then
  if r.dev and n=="DevMax" then
   p:SetAttribute("ToolTier",#catalog.handTools)
   applySuitAttrs(p,(type(catalog.suitUpgrades)=="table" and #catalog.suitUpgrades) or 5)
   tell(p,toolNameFor(#catalog.handTools).." unlocked! Ship Mining Drills now available.")
  else
   local cur=math.clamp(number(p:GetAttribute("ToolTier")),1,#catalog.handTools)
   local wantTier5=(n=="Tier5") or (cur==4 and nearBlackMarket(p))
   if wantTier5 then
    if not nearBlackMarket(p) then
     tell(p,"Tier V is Black Market exclusive! Fly to Obsidian Rift.") return
    end
    if cur>=5 then tell(p,"Max hand tool tier reached") return end
    local nxt=catalog.handTools[5]
    local okPaid,fromBank=spendCoins(p,nxt.price)
    if not okPaid then tell(p,"Not enough Space Credits (need "..nxt.price.." Space Credits)") return end
    p:SetAttribute("ToolTier",5)
    tell(p,nxt.name.." unlocked! Ship Mining Drills now available."..bankNote(fromBank))
   else
    if not (near(p,"MiningTerminal") or near(p,"PartsTerminal")) then return end
    if cur>=4 then
     tell(p,"Tier V is Black Market exclusive! Fly to Obsidian Rift.") return
    end
    local nxt=catalog.handTools[cur+1]
    local okPaid,fromBank=spendCoins(p,nxt.price)
    if not okPaid then tell(p,"Not enough Space Credits (need "..nxt.price.." Space Credits)") return end
    p:SetAttribute("ToolTier",cur+1)
    if cur+1>=4 then
     tell(p,nxt.name.." unlocked! Ship Mining Drills now available."..bankNote(fromBank))
    else
     tell(p,"Upgraded to "..nxt.name.."!"..bankNote(fromBank))
    end
   end
  end
 elseif action=="Sell" then
  local atOrbital=near(p,"OrbitalExchange")
  if not (atOrbital or near(p,"MiningTerminal") or near(p,"PartsTerminal") or near(p,"BankTerminal")) then return end
  local comm
  for _,row in catalog.commodities do
   if row.key==n then comm=row break end
  end
  local bonus=atOrbital and (catalog.station and catalog.station.bonus or 1.15) or 1
  local titanMult,titanBonus,titanPct=titanMultFor(p)
  local bonusNote=(atOrbital and " (+15% ORBITAL BONUS)" or "")..(titanBonus and (" (TITAN +"..titanPct.."%)") or "")
  if comm then
   local have=number(p:GetAttribute(comm.key))
   local qty=s=="All" and have or s
   if not valid(qty,have) then tell(p,"Nothing to sell") return end
   local earned=math.ceil(qty*comm.sell*bonus*titanMult-1e-9)
   p:SetAttribute(comm.key,have-qty)
   p:SetAttribute("Credits",math.min(1000000000,cash+earned))
   tell(p,"Sold "..qty.." kg "..comm.name.."   /   +"..earned.." Space Credits"..bonusNote)
  else
   local grade
   if catalog.coffeeGrades then
    for _,row in catalog.coffeeGrades do
     if row.key==n then grade=row break end
    end
   end
   if not grade then return end
   local have=number(p:GetAttribute(grade.key))
   local isAll=(s=="All")
   local qty=isAll and have or s
   if not valid(qty,have) then tell(p,"Nothing to sell") return end
   if not isAll and qty<100 and qty<have then
    tell(p,"Sell at least 100g (or tap SELL ALL)!") return
   end
   local total=(qty/1000)*grade.sellPerKg*bonus*titanMult
   local earned=qty<100 and math.max(1,math.floor(total+0.5)) or math.ceil(total-1e-9)
   p:SetAttribute(grade.key,have-qty)
   p:SetAttribute("Credits",math.min(1000000000,cash+earned))
   tell(p,"Sold "..qty.." g "..grade.name.."   /   +"..earned.." Space Credits"..bonusNote)
  end
 elseif action=="SellAll" then
  local atOrbital=near(p,"OrbitalExchange")
  if not (atOrbital or near(p,"MiningTerminal") or near(p,"PartsTerminal") or near(p,"BankTerminal")) then return end
  local bonus=atOrbital and (catalog.station and catalog.station.bonus or 1.15) or 1
  local titanMult,titanBonus,titanPct=titanMultFor(p)
  local totalEarned=0
  for _,row in catalog.commodities or {} do
   local have=number(p:GetAttribute(row.key))
   if have>0 then
    totalEarned+=lineSellValue(row.key,have,bonus,titanMult)
    p:SetAttribute(row.key,0)
   end
  end
  for _,row in catalog.coffeeGrades or {} do
   local have=number(p:GetAttribute(row.key))
   if have>0 then
    totalEarned+=lineSellValue(row.key,have,bonus,titanMult)
    p:SetAttribute(row.key,0)
   end
  end
  if totalEarned<=0 then tell(p,"Nothing to sell") return end
  p:SetAttribute("Credits",math.min(1000000000,cash+totalEarned))
  local bonusNote=(atOrbital and " (+15% Orbital!)" or "")..(titanBonus and (" (+"..titanPct.."% Titan!)") or "")
  tell(p,string.format("Sold all cargo for +%d Space Credits!%s",totalEarned,bonusNote))
 elseif action=="SellExchangeVault" then
  if not nearExchange(p) then
   tell(p,"Visit Aster Coffee Exchange (Line T2 East) to sell at +25%!") return
  end
  local mode=(n=="Vault" or n=="Personal" or n=="All") and n or "Vault"
  local _,summary=api.sellVault(p,mode)
  tell(p,summary)
  return
 elseif action=="SellExchangeItem" then
  if not nearExchange(p) then
   tell(p,"Visit Aster Coffee Exchange (Line T2 East) to sell at +25%!") return
  end
  local _,summary=api.sellExchangeItem(p,n,s)
  tell(p,summary)
  return
 elseif action=="RoastExchangeVault" then
  tell(p,"Coffee can only be roasted, ground & infused aboard your ship (use Roaster / Infuser blocks)!")
  return
 elseif action=="VaultDepositAll" then
  if not nearExchange(p) then
   tell(p,"Visit Aster Coffee Exchange (Line T2 East) to access the Coffee Vault!") return
  end
  r.vault=r.vault or {}
  local movedKg=0
  for _,k in VAULT_KEYS do
   local have=number(p:GetAttribute(k))
   if have>0 then
    local cur=number(r.vault[k])
    local add=math.min(have,1000000000-cur)
    if add>0 then
     r.vault[k]=cur+add
     p:SetAttribute(k,have-add)
     movedKg+=GRAM_KEYS[k] and (add/1000) or add
    end
   end
  end
  syncVaultAttrs(p,r)
  if movedKg>0 then
   queueSave(p,r)
   tell(p,"Stored "..fmtKgShort(movedKg).." kg safely in Coffee Vault!")
  else
   tell(p,"Your backpack has no coffee or ore to store.")
  end
  return
 elseif action=="VaultDepositItem" then
  if not nearExchange(p) then
   tell(p,"Visit Aster Coffee Exchange (Line T2 East) to access the Coffee Vault!") return
  end
  if type(n)~="string" or not VAULT_KEY_SET[n] then return end
  local have=number(p:GetAttribute(n))
  if have<=0 then tell(p,"You don't have any "..(FRIENDLY_VAULT_NAMES[n] or n).." in your bag.") return end
  local want=(s=="All" or s==nil) and have or (valid(s,have) and s or nil)
  if not want then tell(p,"Invalid amount") return end
  r.vault=r.vault or {}
  local cur=number(r.vault[n])
  local add=math.min(want,1000000000-cur)
  if add<=0 then return end
  r.vault[n]=cur+add
  p:SetAttribute(n,have-add)
  syncVaultAttrs(p,r)
  queueSave(p,r)
  local unitTxt=GRAM_KEYS[n] and (add.."g ") or (add.." kg ")
  tell(p,"Stored "..unitTxt..(FRIENDLY_VAULT_NAMES[n] or n).." safely in Coffee Vault!")
  return
 elseif action=="VaultWithdrawItem" then
  if not nearExchange(p) then
   tell(p,"Visit Aster Coffee Exchange (Line T2 East) to access the Coffee Vault!") return
  end
  if type(n)~="string" or not VAULT_KEY_SET[n] then return end
  r.vault=r.vault or {}
  local vHave=number(r.vault[n])
  if vHave<=0 then tell(p,"No "..(FRIENDLY_VAULT_NAMES[n] or n).." in Coffee Vault.") return end
  local freeKg=math.max(0,PLAYER_CARGO_CAP_KG-playerCargoKg(p))
  local maxUnits=GRAM_KEYS[n] and math.floor(freeKg*1000+1e-6) or math.floor(freeKg+1e-9)
  local want=(s=="All" or s==nil) and vHave or (valid(s,vHave) and s or nil)
  if not want then tell(p,"Invalid amount") return end
  local move=math.min(want,math.max(0,maxUnits))
  if move<=0 then
   tell(p,"Backpack full ("..fmtKgShort(playerCargoKg(p)).." / "..PLAYER_CARGO_CAP_KG.." kg max)!") return
  end
  r.vault[n]=vHave-move
  p:SetAttribute(n,number(p:GetAttribute(n))+move)
  syncVaultAttrs(p,r)
  queueSave(p,r)
  local unitTxt=GRAM_KEYS[n] and (move.."g ") or (move.." kg ")
  tell(p,"Took "..unitTxt..(FRIENDLY_VAULT_NAMES[n] or n).." into your bag!")
  return
 elseif action=="VaultWithdrawAll" then
  if not nearExchange(p) then
   tell(p,"Visit Aster Coffee Exchange (Line T2 East) to access the Coffee Vault!") return
  end
  r.vault=r.vault or {}
  local usedKg=playerCargoKg(p)
  local movedKg=0
  local leftSome=false
  for _,k in VAULT_KEYS do
   local vHave=number(r.vault[k])
   if vHave>0 then
    local freeKg=math.max(0,PLAYER_CARGO_CAP_KG-usedKg)
    local maxUnits=GRAM_KEYS[k] and math.floor(freeKg*1000+1e-6) or math.floor(freeKg+1e-9)
    local move=math.min(vHave,math.max(0,maxUnits))
    if move>0 then
     r.vault[k]=vHave-move
     p:SetAttribute(k,number(p:GetAttribute(k))+move)
     local deltaKg=GRAM_KEYS[k] and (move/1000) or move
     usedKg+=deltaKg
     movedKg+=deltaKg
    end
    if r.vault[k]>0 then leftSome=true end
   end
  end
  syncVaultAttrs(p,r)
  if movedKg>0 then
   queueSave(p,r)
   local extra=leftSome and (" (bag full at "..PLAYER_CARGO_CAP_KG.." kg, rest kept safe in Vault)") or ""
   tell(p,"Took "..fmtKgShort(movedKg).." kg into your bag!"..extra)
  else
   tell(p,leftSome and ("Backpack full ("..fmtKgShort(usedKg).." / "..PLAYER_CARGO_CAP_KG.." kg max)!") or "Coffee Vault is empty.")
  end
  return
 elseif action=="BuyBlackMarketMap" then
  if not nearInformant(p) then
   tell(p,"Speak with Riven in the Aster Hotel Courtyard!") return
  end
  if p:GetAttribute("BlackMarketMap")==true then
   tell(p,"OBSIDIAN RIFT is already on your [M] Star Map!") return
  end
  local okPaid,fromBank=spendCoins(p,BM_MAP_COST)
  if not okPaid then
   tell(p,"Need "..BM_MAP_COST.." Space Credits for Obsidian Rift coordinates!") return
  end
  p:SetAttribute("BlackMarketMap",true)
  if r.online then save(p) end
  tell(p,"OBSIDIAN RIFT decrypted! Press [M] to view the Black Market on your Star Map."..bankNote(fromBank))
  return
 elseif action=="SellBlackMarketItem" then
  if not nearBlackMarket(p) then
   tell(p,"Black Market exclusive! Fly to Obsidian Rift.") return
  end
  local _,summary=api.sellBlackMarketItem(p,n,s)
  tell(p,summary)
  return
 elseif action=="SellBlackMarketAll" then
  if not nearBlackMarket(p) then
   tell(p,"Black Market exclusive! Fly to Obsidian Rift.") return
  end
  local _,summary=api.sellBlackMarketAll(p)
  tell(p,summary)
  return
 elseif action=="RoastBlackMarket" then
  tell(p,"Coffee can only be roasted, ground & infused aboard your ship (use Roaster / Infuser blocks)!")
  return
 elseif r.dev and action=="DevTool" then
  if n=="MaxTool" or n=="DevMax" then
   p:SetAttribute("ToolTier",#catalog.handTools)
   applySuitAttrs(p,(type(catalog.suitUpgrades)=="table" and #catalog.suitUpgrades) or 5)
   tell(p,"Tool tier set to T"..#catalog.handTools.." "..toolNameFor(#catalog.handTools))
  elseif valid(n,#catalog.handTools) then
   p:SetAttribute("ToolTier",n)
   tell(p,"Tool tier set to T"..n.." "..catalog.handTools[n].name)
  elseif n=="Ore" or n=="RefinedAlloy" then
   local amt=valid(s,500) and s or 25
   p:SetAttribute(n,math.min(1000000000,(p:GetAttribute(n) or 0)+amt))
   tell(p,"Added "..amt.." kg "..n)
  elseif n=="Coffee" or n=="RoastedCoffee" or n=="GroundCoffee" or n=="InfusedCoffee" then
   local amt=valid(s,250) and s or 25
   p:SetAttribute(n,math.min(250,(p:GetAttribute(n) or 0)+amt))
   tell(p,"Added "..amt.." kg "..n)
  elseif n=="CapitalKit" then
   for _,entry in CAPITAL_KIT do
    local id,amt=entry[1],entry[2]
    local key=tostring(id)
    r.capInv[key]=math.min(MAX_CAP_STOCK,(r.capInv[key] or 0)+amt)
    syncCapStock(p,r,id)
   end
   tell(p,"Capital Kit granted! (22 block types added)")
  elseif n=="AllBlocks9999" then
   p:SetAttribute("ToolTier",5)
   applySuitAttrs(p,5)
   for _,item in catalog.products do
    if item[5] then
     local attr=item[3]
     p:SetAttribute(attr,MAX_CAP_STOCK-(LEGACY_STARTER[attr] or 0))
     p:SetAttribute("Stock"..item[5],MAX_CAP_STOCK)
    end
   end
   for _,item in catalog.devParts do
    if item[5] then
     local attr=item[3]
     p:SetAttribute(attr,MAX_CAP_STOCK-(LEGACY_STARTER[attr] or 0))
     p:SetAttribute("Stock"..item[5],MAX_CAP_STOCK)
    end
   end
   for k=18,MAX_BLOCK_ID do
    r.capInv[tostring(k)]=MAX_CAP_STOCK-(STARTER_CAP[k] or 0)
    syncCapStock(p,r,k)
   end
   if catalog.consumables then
    for _,item in catalog.consumables do
     p:SetAttribute(item.key,math.max(number(p:GetAttribute(item.key)),10))
    end
   end
   tell(p,"All "..MAX_BLOCK_ID.." blocks set to 9999! Tool Tier 5, Suit Tier 5 & 10x consumables unlocked.")
  elseif n=="CoffeePack" then
   p:SetAttribute("AlbaRaw",math.min(1000000000,(p:GetAttribute("AlbaRaw") or 0)+2000))
   p:SetAttribute("JavaRaw",math.min(1000000000,(p:GetAttribute("JavaRaw") or 0)+2000))
   p:SetAttribute("CryoRaw",math.min(1000000000,(p:GetAttribute("CryoRaw") or 0)+2000))
   p:SetAttribute("PyroRaw",math.min(1000000000,(p:GetAttribute("PyroRaw") or 0)+2000))
   p:SetAttribute("AetherRaw",math.min(1000000000,(p:GetAttribute("AetherRaw") or 0)+2000))
   p:SetAttribute("Ore",math.min(1000000000,(p:GetAttribute("Ore") or 0)+50))
   tell(p,"Added +2kg Alba, Java, Cryo, Pyro & Aether Raw Beans + 50 kg Ore.")
  else return end
 elseif r.dev and action=="Credit" and valid(n,100000) then
  p:SetAttribute("Credits",math.min(1000000000,cash+n)) tell(p,"Added "..n.." Space Credits")
 elseif r.dev and action=="Reset" then
  if not r.confirm or os.clock()>r.confirm then
   r.confirm=os.clock()+6 tell(p,"Press RESET again within 6s to erase this profile") return
  end
  r.confirm=nil
  local c=p.Character
  if not c or not c.PrimaryPart or c.PrimaryPart.Anchored or c:GetAttribute("Piloting") or c:GetAttribute("TransitOffset") then tell(p,"Leave the vehicle first") return end
  r.reset=true p:SetAttribute("Resetting",true)
  if r.online and not save(p,true) then
   r.reset=false p:SetAttribute("Resetting",nil) tell(p,"Save failed. Reset cancelled.") return
  end
  if api.release then api.release(p) end
  restore(p,r,{})
  p:SetAttribute("TitanLeased",nil)
  p:SetAttribute("BlackMarketMap",nil)
  p:SetAttribute("ClanInvite",nil)
  r.reset=false p:SetAttribute("Resetting",nil)
  if p.Parent then p:LoadCharacterAsync() end
  return
 elseif action=="Style" and valid(n,#catalog.colors) and valid(s,#catalog.suits) then
  r.s=s r.g=n apply(p,r) tell(p,"Suit updated")
 else return end
 if r.online and not r.queued then
  r.queued=true task.delay(6,function()
   r.queued=nil if profiles[p]==r and not r.reset then save(p) end
  end)
 end
end)
local function close(p)
 local r=profiles[p]
 if not r then return end
 if r.closing then while profiles[p] do task.wait(.1) end return end
 r.closing=true
 while r.reset do task.wait(.1) end
 save(p) profiles[p]=nil
end
game.Players.PlayerRemoving:Connect(close)
game:BindToClose(function()
 for p in profiles do task.spawn(close,p) end
 while next(profiles) do task.wait(.1) end
end)
task.spawn(function()
 while task.wait(60) do for p,r in profiles do if r.online and not r.reset and not r.closing then task.spawn(save,p) end end end
end)
return setmetatable(api,{__call=function(_,p)load(p)end})
