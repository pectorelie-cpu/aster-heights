local catalog=require(game.ReplicatedStorage:WaitForChild("Origins"))
local event=Instance.new("RemoteEvent")
event.Name="RegisterCitizen"
event.Parent=game.ReplicatedStorage
local data=game:GetService("DataStoreService")
local studio=game:GetService("RunService"):IsStudio()
local store
if game.GameId>0 then
 pcall(function() store=data:GetDataStore(studio and "AsterStudio_v2" or "AsterProfiles_v2") end)
end
local profiles={}
local api={}
local fields={"Credits","Bank","Plates","Retro","OxygenTanks","FuelTanks","CargoPods","Coffee","Cockpits","Reactors","Gyros","CompanionBots","MiningDrills","Ore","Batteries","Generators","CrewSeats","Roasters","Infusers","Spotlights","Wings","ShieldCaps","ToolTier","RoastedCoffee","GroundCoffee","InfusedCoffee"}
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
local function apply(p,r)
 p:SetAttribute("Suit",r.s or 1)
 p:SetAttribute("GloveColor",r.g and catalog.colors[r.g][2])
 p:SetAttribute("OriginCity",r.f and catalog.houses[r.f][2])
 p:SetAttribute("Faction",r.f)
end
local function restore(p,r,v)
 for _,key in fields do p:SetAttribute(key,number(v[key])) end
 local toolTier=number(v.ToolTier)
 if toolTier<1 then toolTier=1 elseif toolTier>#catalog.handTools then toolTier=#catalog.handTools end
 p:SetAttribute("ToolTier",toolTier)
 r.f=nil r.g=nil r.s=nil r.plan=v.plan r.links=cloneLinks(v.links)
 if valid(v.f,3) and valid(v.g,#catalog.colors) then
  r.f=v.f r.g=v.g r.s=valid(v.s,#catalog.suits) and v.s or 1
 end
 apply(p,r)
 for i,count in {2+p:GetAttribute("Plates"),1+p:GetAttribute("Cockpits"),1+p:GetAttribute("Reactors"),1+p:GetAttribute("Gyros"),2+p:GetAttribute("Retro"),p:GetAttribute("OxygenTanks"),p:GetAttribute("FuelTanks"),p:GetAttribute("CargoPods"),p:GetAttribute("MiningDrills"),1+p:GetAttribute("Batteries"),p:GetAttribute("Generators"),p:GetAttribute("CrewSeats"),p:GetAttribute("Roasters"),p:GetAttribute("Infusers"),p:GetAttribute("Spotlights"),p:GetAttribute("Wings"),p:GetAttribute("ShieldCaps")} do
  p:SetAttribute("Stock"..i,count)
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
  row.f=r.f row.g=r.g row.s=r.s row.plan=r.plan row.links=r.links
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
function api.blueprint(p,plan,links)
 local r=profiles[p]
 if not r or r.reset then return end
 if plan then
  r.plan=table.clone(plan)
  if links~=nil then r.links=cloneLinks(links) end
  return save(p)
 end
 return r.plan,r.links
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
 local r={key="pilot_"..p.UserId,rev=0}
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
local function near(p,name)
 local c=p.Character local root=c and c.PrimaryPart
 if not root or root.Anchored or c:GetAttribute("Flying") then return false end
 local map=workspace:FindFirstChild("Map")
 local city=map and map:FindFirstChild("Exchange")
 local a=city and city:FindFirstChild(name,true)
 if a and a.Position and (root.Position-a.Position).Magnitude<=10 then return true end
 local shop=workspace:FindFirstChild("MiningShop")
 local b=shop and shop:FindFirstChild(name,true)
 if b and b.Position and (root.Position-b.Position).Magnitude<=10 then return true end
 return false
end
event.OnServerEvent:Connect(function(p,action,n,s)
 local r=profiles[p]
 if not r or r.reset or not p:GetAttribute("RegistryReady") then return end
 if type(action)=="number" then
  if r.f or not valid(action,3) or not valid(n,#catalog.colors) or not valid(s or 1,#catalog.suits) then return end
  r.f=action r.g=n r.s=s or 1 apply(p,r) save(p) return
 end
 if not r.f or os.clock()<(r.next or 0) then return end
 r.next=os.clock()+.18
 local cash=p:GetAttribute("Credits")
 local bank=p:GetAttribute("Bank")
 if action=="Deposit" or action=="Withdraw" then
  if not near(p,"BankTerminal") then return end
  local balance=action=="Deposit" and cash or bank
  if n=="All" then n=balance end
  if not valid(n,balance) then tell(p,"Insufficient balance") return end
  local delta=action=="Deposit" and n or -n
  if math.max(cash-delta,bank+delta)>1000000000 then return end
  p:SetAttribute("Credits",cash-delta) p:SetAttribute("Bank",bank+delta)
  tell(p,action.." complete   /   "..n.." SC")
 elseif action=="Buy" or action=="Grant" then
  if not valid(n,#catalog.products+(action=="Grant" and #catalog.devParts or 0)) then return end
  if action=="Grant" then if not r.dev then return end
  elseif not (near(p,"PartsTerminal") or near(p,"MiningTerminal")) then return end
  local item=catalog.products[n] or catalog.devParts[n-#catalog.products]
  if action=="Buy" and item[6] and (p:GetAttribute("ToolTier") or 1)<item[6] then
   tell(p,"Unlock Mk-III Quantum Extractor (Tier 4) first") return
  end
  local price=action=="Buy" and item[2] or 0
  local qty=p:GetAttribute(item[3]) or 0
  if cash<price then tell(p,"Insufficient credits") return end
  if qty>=item[4] then tell(p,"Capacity reached") return end
  p:SetAttribute("Credits",cash-price) p:SetAttribute(item[3],qty+1)
  if item[5] then
   local stock="Stock"..item[5] p:SetAttribute(stock,(p:GetAttribute(stock) or 0)+1)
  end
  tell(p,item[1].." added")
 elseif action=="UpgradeTool" then
  if r.dev and n=="DevMax" then
   p:SetAttribute("ToolTier",#catalog.handTools)
   tell(p,"Mk-III Quantum Extractor unlocked! Ship Mining Drills now available.")
  else
   if not (near(p,"MiningTerminal") or near(p,"PartsTerminal")) then return end
   local cur=math.clamp(number(p:GetAttribute("ToolTier")),1,#catalog.handTools)
   if cur>=#catalog.handTools then tell(p,"Max hand tool tier reached") return end
   local nxt=catalog.handTools[cur+1]
   if cash<nxt.price then tell(p,"Insufficient credits ("..nxt.price.." SC required)") return end
   p:SetAttribute("Credits",cash-nxt.price)
   p:SetAttribute("ToolTier",cur+1)
   if cur+1>=#catalog.handTools then
    tell(p,"Mk-III Quantum Extractor unlocked! Ship Mining Drills now available.")
   else
    tell(p,"Upgraded to "..nxt.name.."!")
   end
  end
 elseif action=="Sell" then
  if not (near(p,"MiningTerminal") or near(p,"PartsTerminal") or near(p,"BankTerminal")) then return end
  local comm
  for _,row in catalog.commodities do
   if row.key==n then comm=row break end
  end
  if not comm then return end
  local have=number(p:GetAttribute(comm.key))
  local qty=s=="All" and have or s
  if not valid(qty,have) then tell(p,"Nothing to sell") return end
  local earned=qty*comm.sell
  p:SetAttribute(comm.key,have-qty)
  p:SetAttribute("Credits",math.min(1000000000,cash+earned))
  tell(p,"Sold "..qty.." kg "..comm.name.."   /   +"..earned.." SC")
 elseif r.dev and action=="DevTool" then
  if n=="MaxTool" or n=="DevMax" then
   p:SetAttribute("ToolTier",#catalog.handTools)
   tell(p,"Tool tier set to T4 Mk-III Quantum Extractor")
  elseif valid(n,#catalog.handTools) then
   p:SetAttribute("ToolTier",n)
   tell(p,"Tool tier set to T"..n.." "..catalog.handTools[n].name)
  elseif n=="Ore" then
   local amt=valid(s,500) and s or 25
   p:SetAttribute("Ore",math.min(1000000000,(p:GetAttribute("Ore") or 0)+amt))
   tell(p,"Added "..amt.." kg Ore")
  elseif n=="Coffee" or n=="RoastedCoffee" or n=="GroundCoffee" or n=="InfusedCoffee" then
   local amt=valid(s,250) and s or 25
   p:SetAttribute(n,math.min(250,(p:GetAttribute(n) or 0)+amt))
   tell(p,"Added "..amt.." kg "..n)
  else return end
 elseif r.dev and action=="Credit" and valid(n,100000) then
  p:SetAttribute("Credits",math.min(1000000000,cash+n)) tell(p,"Added "..n.." SC")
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
