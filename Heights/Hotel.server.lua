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
signal.OnServerEvent:Connect(function(pl,key,on)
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
players.PlayerRemoving:Connect(function(pl)active[pl]=nil Hotel.release(pl)end)
for _,pl in players:GetPlayers() do join(pl) end
task.spawn(function()require(script.Parent.Bays)(signal)end)
while task.wait(.5) do
 for pl in pairs(active) do
  local char=pl.Character local root=char and char.PrimaryPart
  if root and char:GetAttribute("CheckedIn") and not char:GetAttribute("Flying") and root.Position.Y<1460 then
   root.AssemblyLinearVelocity=Vector3.zero char:PivotTo(Hotel.start(pl))
   Hotel.message(pl,"Rescue beacon active. You are back in your suite.","Chime")
  end
 end
end
