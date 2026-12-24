local run=game:GetService("RunService")
local car=(workspace:GetAttribute("AsterMap") and workspace:WaitForChild("Map") or workspace):WaitForChild("East elevator"):WaitForChild("Glass car")
local departure,route
local function readRoute()
 local nextDeparture=car:GetAttribute("Departure")
 if departure and not nextDeparture and route then
  car:PivotTo(CFrame.new(73,route.Y,63))
 end
 route=car:GetAttribute("Route")
 departure=nextDeparture
end
car:GetAttributeChangedSignal("Departure"):Connect(readRoute)
car:GetAttributeChangedSignal("Route"):Connect(readRoute)
readRoute()
run:BindToRenderStep("AsterCabin",Enum.RenderPriority.Camera.Value-3,function()
 if not departure or not route or not car.PrimaryPart then return end
 local t=math.clamp((workspace:GetServerTimeNow()-departure)/route.Z,0,1)
 local y=route.X+(route.Y-route.X)*t*t*(3-2*t)
 if math.abs(car.PrimaryPart.Position.Y-y)>.0001 then car:PivotTo(CFrame.new(73,y,63)) end
 for _,pl in game.Players:GetPlayers() do
  local root=pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
  local offset=root and root:GetAttribute("LiftOffset")
  if offset and root.Anchored then root.CFrame+=Vector3.new(0,y+offset-root.Position.Y,0) end
 end
end)
task.spawn(function()
 local docks=(workspace:GetAttribute("AsterMap") and workspace:WaitForChild("Map") or workspace):WaitForChild("Dry docks",10)
 local lift=docks and (workspace:GetAttribute("AsterMap") and docks:FindFirstChild("L2") or docks:WaitForChild("L2",4))
 if not lift then return end
 run:BindToRenderStep("L2Ride",Enum.RenderPriority.Camera.Value-4,function()
  local start=lift:GetAttribute("Start")
  local from=lift:GetAttribute("From")
  if not start or not from or not lift.PrimaryPart then return end
  local t=math.clamp((workspace:GetServerTimeNow()-start)/4,0,1)
  local y=from+(-68-2*from)*t*t*(3-2*t)
  lift:PivotTo(CFrame.new(16,1599.6+y,-475))
  for _,player in game.Players:GetPlayers() do
   local r=player.Character and player.Character.PrimaryPart
   local h=r and r:GetAttribute("L2Height")
   if h and r.Anchored then r.CFrame+=Vector3.new(0,h+y-r.Position.Y,0) end
  end
 end)
end)
