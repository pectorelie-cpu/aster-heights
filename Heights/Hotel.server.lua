local players=game:GetService("Players")
players.CharacterAutoLoads=false
local map=workspace:FindFirstChild("Map")
local levels=map and map:GetAttribute("SuiteLevels") or math.max(5,math.ceil(players.MaxPlayers/5))
workspace:SetAttribute("SuiteLevels",levels)
local signal=Instance.new("RemoteEvent",game.ReplicatedStorage)
signal.Name="AsterSignal"
local Hotel=require(script.Parent.Suites)
function Hotel.message(pl,...)
 if pl.Parent then
  if select(2,...)=="Cup" and pl.Character then pl.Character:SetAttribute("CoffeeAt",workspace:GetServerTimeNow()) end
  signal:FireClient(pl,...)
 end
end
signal.OnServerEvent:Connect(Hotel.controlSuite)
local lastDig={}
signal.OnServerEvent:Connect(function(pl,key,on)
 if key=="EVAState" then
  local c=pl.Character
  if c then c:SetAttribute("ZeroGEVA",on==true or nil) end
  return
 end
 if key=="Dig" then
  local now=os.clock()
  if (lastDig[pl] or 0)+.25>now then return end
  if typeof(on)~="Vector3" then return end
  local c=pl.Character local root=c and c.PrimaryPart local h=c and c:FindFirstChild("Humanoid")
  if not root or not h or h.Health<=0 or c:GetAttribute("Piloting") then return end
  if not ((on-root.Position).Magnitude<=24) then return end
  local onNova=(on-Vector3.new(0,2200,-10000)).Magnitude<=720
  local onOuterAster=on.X*on.X+on.Z*on.Z>460*460 or on.Y<1515
  if not onNova and not onOuterAster then return end
  lastDig[pl]=now
  workspace.Terrain:FillBall(on,5.2,Enum.Material.Air)
  local yield=math.random(1,3)
  local total=(pl:GetAttribute("Ore") or 0)+yield
  pl:SetAttribute("Ore",total)
  signal:FireClient(pl,"","DigHit",{on,yield,total})
  return
 end
 if key~="Cuff" or type(on)~="boolean" then return end
 local c=pl.Character
 if not c or not c:GetAttribute("CheckedIn") then return end
 if on and (c:GetAttribute("Piloting") or not c.PrimaryPart or c.PrimaryPart.Anchored) then return end
 c:SetAttribute("ReadingCuff",on)
end)
if not map then
 require(script.Parent.District)
 task.spawn(function()require(script.Parent.City)end)
 task.spawn(require(script.Parent.Asteroid))
end
task.spawn(function()require(script.Parent.Transit)end)
-- The same mapped modules run on the server for ownership and on clients for presentation.
local packages=game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts")
for _,name in {"HotelLife","Traffic","CityView"} do
 task.spawn(function() require(packages:WaitForChild(name)) end)
end
require(script.Parent.Lift)(signal)
local register=require(script.Parent.Registry)
local active={}
local function join(pl)
 if active[pl] then return end
 active[pl]=true
 pl:SetAttribute("Credits",0)
 for i,v in {2,1,1,1,2} do pl:SetAttribute("Stock"..i,v) end
 pl:SetAttribute("Stock9",1)
 pl:SetAttribute("Ore",0)
 Hotel.assign(pl)
 task.spawn(function()register(pl)end)
 pl.CharacterAdded:Connect(function(char)
  local h=char:WaitForChild("Humanoid",10)
  local root=char:WaitForChild("HumanoidRootPart",10)
  if not h or not root or not active[pl] or pl.Character~=char then return end
  h.WalkSpeed=14 h.JumpHeight=3.4 h.JumpPower=31
  root.AssemblyLinearVelocity=Vector3.zero
  char:PivotTo(Hotel.start(pl))
  char:SetAttribute("CheckedIn",true)
  h.Died:Connect(function()
   task.delay(2.4,function()
    if active[pl] and (not pl.Character or pl.Character==char) then pl:LoadCharacterAsync() end
   end)
  end)
 end)
 task.spawn(function()if active[pl] then pl:LoadCharacterAsync() end end)
end
players.PlayerAdded:Connect(join)
players.PlayerRemoving:Connect(function(pl)active[pl]=nil lastDig[pl]=nil Hotel.release(pl)end)
for _,pl in players:GetPlayers() do join(pl) end
task.spawn(function()require(script.Parent.Bays)(signal)end)
while task.wait(.5) do
 for pl in pairs(active) do
  local char=pl.Character local root=char and char.PrimaryPart
  if root and char:GetAttribute("CheckedIn") and not char:GetAttribute("Flying") and not char:GetAttribute("Piloting") and not char:GetAttribute("PlanetLanded") and not char:GetAttribute("ZeroGEVA") and root.Position.X*root.Position.X+root.Position.Z*root.Position.Z<950*950 and root.Position.Y<1460 then
   root.AssemblyLinearVelocity=Vector3.zero char:PivotTo(Hotel.start(pl))
   Hotel.message(pl,"Rescue beacon active. You are back in your suite.","Chime")
  end
 end
end
