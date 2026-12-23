local catalog=require(game.ReplicatedStorage:WaitForChild("Origins"))
local event=Instance.new("RemoteEvent")
event.Name="RegisterCitizen"
event.Parent=game.ReplicatedStorage
local store
if game.GameId~=0 then
 local ok,result=pcall(function()return game:GetService("DataStoreService"):GetDataStore("AsterIdentity_v1")end)
 if ok then store=result end
end
local function valid(f,g)
 return type(f)=="number" and type(g)=="number" and catalog.houses[f]~=nil and catalog.colors[g]~=nil
end
local function apply(pl,f,g)
 pl:SetAttribute("GloveColor",catalog.colors[g][2])
 pl:SetAttribute("OriginCity",catalog.houses[f][2])
 pl:SetAttribute("Faction",f)
end
local pending={}
local function save(pl,f,g)
 local key="guest_"..pl.UserId
 local ok,err=pcall(function()
  store:UpdateAsync(key,function(old)
   if type(old)=="table" and valid(old.f,old.g) then return old end
   return {f=f,g=g}
  end)
 end)
 if not ok then warn("Identity save unavailable",err) end
 pending[pl]=nil
end
game:BindToClose(function()
 while next(pending) do task.wait(.1) end
end)
event.OnServerEvent:Connect(function(pl,f,g)
 if not pl:GetAttribute("RegistryReady") or pl:GetAttribute("Faction") or not valid(f,g) then return end
 apply(pl,f,g)
 if store and pl:GetAttribute("RegistryOnline") then
  pending[pl]=true
  save(pl,f,g)
 end
end)
return function(pl)
 local complete=false
 local function finish(ok,data)
  if complete or not pl.Parent then return end
  complete=true
  if ok and type(data)=="table" and valid(data.f,data.g) then apply(pl,data.f,data.g) end
  pl:SetAttribute("RegistryOnline",ok)
  pl:SetAttribute("RegistryReady",true)
 end
 if not store or pl.UserId<=0 then finish(false) return end
 task.delay(7,finish,false)
 finish(pcall(function()return store:GetAsync("guest_"..pl.UserId)end))
end
