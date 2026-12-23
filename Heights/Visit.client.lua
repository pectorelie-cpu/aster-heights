local pl=game.Players.LocalPlayer
local run=game:GetService("RunService")
local input=game:GetService("UserInputService")
local context=game:GetService("ContextActionService")
local prompts=game:GetService("ProximityPromptService")
local light=game.Lighting
local V,F,C=Vector3.new,CFrame.new,Color3.fromHex
local gui=Instance.new("ScreenGui",pl:WaitForChild("PlayerGui"))
gui.ResetOnSpawn=false gui.Name="Aster" gui.IgnoreGuiInset=true gui.DisplayOrder=10
local halves={}
for i=0,1 do
 local p=Instance.new("Frame",gui) p.BackgroundColor3=C("020509")
 p.BorderSizePixel=0 p.ZIndex=20 p.AnchorPoint=Vector2.new(0,i)
 p.Position=UDim2.fromScale(0,i) p.Size=UDim2.fromScale(1,.51)
 table.insert(halves,p)
end
local function ui(parent,text,x,y,w,h,button)
 local p=Instance.new(button and "TextButton" or "TextLabel")
 p.BackgroundColor3=C(button and "233942" or "101d27") p.BorderSizePixel=0
 p.Font=Enum.Font.GothamMedium p.TextSize=15 p.TextColor3=C("f4ede0") p.Text=text
 p.Size=UDim2.fromOffset(w,h) p.Position=UDim2.fromOffset(x,y)
 if button then p.Activated:Connect(button) end
 p.Parent=parent return p
end
local caption=ui(gui,"",0,0,610,46)
caption.AnchorPoint=Vector2.new(.5,1) caption.TextWrapped=true caption.BackgroundTransparency=.1
caption.BackgroundColor3=C("0b151f") caption.Font=Enum.Font.GothamBold
Instance.new("UICorner",caption).CornerRadius=UDim.new(0,10)
local capStroke=Instance.new("UIStroke",caption) capStroke.Color=C("ffb971") capStroke.Thickness=1.5 capStroke.Transparency=.3
caption.Position=UDim2.fromScale(.5,.925) caption.Visible=false
task.delay(12,function()
 if pl.Character and (gui:GetAttribute("Started") or pl.PlayerGui:FindFirstChild("Immigration")) then return end
 for _,p in halves do p.Size=UDim2.fromScale(1,0) end
 caption.Text="Waiting for hotel check-in… If this persists, check the server Output."
 caption.Visible=true
end)
local serial=0
local function say(txt)
 serial+=1 local ticket=serial
 caption.Text=txt caption.Visible=true
 task.delay(4.5,function()if serial==ticket then caption.Visible=false end end)
end
local signal=game.ReplicatedStorage:WaitForChild("AsterSignal")
local waking,scope,token=true,nil,0
local wrist=require(script.Parent:WaitForChild("Wrist"))
local sky=light:FindFirstChildOfClass("Sky") or Instance.new("Sky",light)
sky.MoonAngularSize=0 sky.SunAngularSize=0 sky.StarCount=4500 sky.CelestialBodiesShown=true
light.ClockTime=0 light.Brightness=1.65 light.Ambient=C("414557") light.OutdoorAmbient=C("65718b")
light.EnvironmentSpecularScale=.6 light.EnvironmentDiffuseScale=.33 light.GlobalShadows=true
local glow=Instance.new("BloomEffect",light) glow.Intensity=.18 glow.Size=19 glow.Threshold=1.42
local grade=Instance.new("ColorCorrectionEffect",light) grade.Contrast=.085 grade.Saturation=-.12
local awake=require(script.Parent:WaitForChild("Awakening")).wake
local body=require(script.Parent:WaitForChild("Body"))
local life=require(script.Parent:WaitForChild("HotelLife"))
local findShip
task.spawn(function()findShip=require(script.Parent:WaitForChild("Traffic"))end)
local function leaveScope()
 if scope then
  scope=nil workspace.CurrentCamera.CameraType=Enum.CameraType.Custom workspace.CurrentCamera.FieldOfView=73
  context:UnbindAction("AsterScope") prompts.Enabled=true caption.Visible=false
 end
end
local function freeze(key)
 context:BindActionAtPriority(key,function()return Enum.ContextActionResult.Sink end,false,4000,unpack(Enum.PlayerActions:GetEnumItems()))
end
local tablet=require(script.Parent:WaitForChild("Tablet"))(signal,life,freeze,function()
 return not waking and not scope and not wrist.active()
end)
signal.OnClientEvent:Connect(function(txt,key,data)
 if waking then return end
 if key=="Transfer" or key=="Flight" or key=="DockStatus" then return end
 if key=="Bays" then tablet.open(key,data)
 elseif key=="Floors" or key=="Room" then
  if not scope then
   caption.Visible=false
   tablet.open(key,data)
  end
 elseif key=="Scope" and findShip then
  local vessel,kind=findShip()
  scope=vessel freeze("AsterScope") prompts.Enabled=false
  say(kind.."   /   Press E or Space to exit")
 else
  if key=="Door" then tablet.close(true) end
  say(txt) life.sound(key,data) if key=="Cup" then life.cup() end
 end
end)
local account=game.ReplicatedStorage:WaitForChild("RegisterCitizen")
local catalog=require(game.ReplicatedStorage:WaitForChild("Origins"))
local menu
local function closeMenu()
 if not menu then return end
 menu:Destroy() menu=nil
 context:UnbindAction("ProfilePanel")
 prompts.Enabled=not waking
 pl.CameraMode=Enum.CameraMode.LockFirstPerson input.MouseIconEnabled=false
end
local function profileMenu(dev)
 if menu then closeMenu() return end
 if dev and not pl:GetAttribute("Developer") then return end
 menu=Instance.new("Frame",gui) menu.Name="Outfitter" menu.Size=UDim2.fromOffset(604,520)
 menu.AnchorPoint=Vector2.new(.5,.5) menu.Position=UDim2.fromScale(.5,.5)
 menu.BackgroundColor3=C("0d1924") menu.BorderSizePixel=0
 local scale=Instance.new("UIScale",menu)
 local size=workspace.CurrentCamera.ViewportSize scale.Scale=math.min(1.2,size.X/644,size.Y/570)
 local head=ui(menu,dev and "ASTER   /   DEVELOPER     ·     OWN PROFILE" or "ASTER   /   SUIT LOCKER",24,20,486,44)
 head.TextColor3=C("8cebd9")
 local exit=ui(menu,"X",524,20,56,44,closeMenu) exit.Modal=true
 local status=ui(menu,"",24,454,556,46)
 local function refresh()
  status.Text=string.format("%s    /    %d SC    /    Bank %d SC",pl:GetAttribute("RegistryOnline") and "ONLINE" or "SESSION ONLY",pl:GetAttribute("Credits") or 0,pl:GetAttribute("Bank") or 0)
 end
 refresh()
 local hook=account.OnClientEvent:Connect(function(msg)status.Text=msg end)
 menu.Destroying:Connect(function()hook:Disconnect()end)
 if dev then
  for i,n in {100,1000,10000} do
   ui(menu,"+ "..n.." SC",24+(i-1)*188,84,180,60,function()account:FireServer("Credit",n)end)
  end
  local order={}
  for i,v in catalog.products do order[v[5] or 9]=i end
  for i,v in catalog.devParts do order[v[5]]=#catalog.products+i end
  local hooks={}
  for slot,index in order do
   local item=catalog.products[index] or catalog.devParts[index-#catalog.products]
   local b=ui(menu,"",24+(slot-1)%3*188,158+math.floor((slot-1)/3)*72,180,62,function()account:FireServer("Grant",index)end)
   local attr=item[5] and "Stock"..slot or "Coffee"
   local function stock() b.Text="+ "..item[1].."\n"..(pl:GetAttribute(attr) or 0).." available" end
   stock()
   table.insert(hooks,pl:GetAttributeChangedSignal(attr):Connect(stock))
  end
  menu.Destroying:Connect(function()for _,hook in hooks do hook:Disconnect() end end)
  local reset=ui(menu,"RESET MY DATA   /   double confirmation",24,385,556,55,function()account:FireServer("Reset")end)
  reset.BackgroundColor3=C("743b40")
 else
  local suit=pl:GetAttribute("Suit") or 1
  local glove=1
  for i,g in catalog.colors do if g[2]==pl:GetAttribute("GloveColor") then glove=i end end
  local function show() status.Text=catalog.suits[suit][1].."    /    "..catalog.colors[glove][1] end
  for i,v in catalog.suits do
   local b=ui(menu,v[1],24+(i-1)%2*282,95+math.floor((i-1)/2)*86,274,72,function()suit=i show()end)
   b.BackgroundColor3=C(v[2]) b.TextColor3=C(i<=2 and "0d1924" or "ffffff")
  end
  for i,v in catalog.colors do
   local b=ui(menu,v[1],24+(i-1)*94,282,86,59,function()glove=i show()end)
   b.BackgroundColor3=C(v[2]) b.TextColor3=C((i==2 or i==3) and "0d1924" or "ffffff")
  end
  ui(menu,"Apply suit and gloves",24,371,556,60,function()account:FireServer("Style",glove,suit)end)
  show()
 end
 prompts.Enabled=false freeze("ProfilePanel")
 pl.CameraMode=Enum.CameraMode.Classic input.MouseBehavior=Enum.MouseBehavior.Default input.MouseIconEnabled=true
end
pl.CharacterRemoving:Connect(closeMenu)
pl:GetAttributeChangedSignal("SaveFailed"):Connect(function()if pl:GetAttribute("SaveFailed") then say("Profile save delayed. Check your connection.") end end)
local target
local hint=ui(gui,"",0,0,286,38)
hint.Position=UDim2.fromScale(.5,.615) hint.AnchorPoint=Vector2.new(.5,.5)
hint.BackgroundColor3=C("0b151f") hint.Font=Enum.Font.GothamBold hint.TextSize=14
hint.TextColor3=C("84f5ed") hint.BackgroundTransparency=.12 hint.Visible=false
Instance.new("UICorner",hint).CornerRadius=UDim.new(0,8)
local hintStroke=Instance.new("UIStroke",hint) hintStroke.Color=C("84f5ed") hintStroke.Thickness=2 hintStroke.Transparency=.2
local reticle=Instance.new("Frame",gui)
reticle.Size=UDim2.fromOffset(6,6) reticle.Position=UDim2.fromScale(.5,.5) reticle.AnchorPoint=Vector2.new(.5,.5)
reticle.BackgroundColor3=C("84f5ed") reticle.BorderSizePixel=0 reticle.Visible=false
Instance.new("UICorner",reticle).CornerRadius=UDim.new(1,0)
local params=RaycastParams.new()
params.FilterType=Enum.RaycastFilterType.Exclude
local function available()
 local char=pl.Character
 return char and not menu and not char:GetAttribute("Flying") and not pl:GetAttribute("Editing") and not waking and not scope and not tablet.active()
end
run:BindToRenderStep("AsterGaze",Enum.RenderPriority.Camera.Value+22,function()
 target=nil hint.Visible=false reticle.Visible=false
 if not available() or not prompts.Enabled or wrist.active() then return end
 local cam=workspace.CurrentCamera
 if cam.CameraType==Enum.CameraType.Scriptable then return end
 params.FilterDescendantsInstances={pl.Character}
 local hit=workspace:Raycast(cam.CFrame.Position,cam.CFrame.LookVector*9,params)
 if not hit then return end
 local a=hit.Instance
 local accent="84f5ed"
 if a:GetAttribute("Commerce") then hint.Text="[ F ]   ACCESS   •   "..a:GetAttribute("Dock") accent="ffb971"
 elseif a.Name=="Suite access" and a:GetAttribute("RoomKey")==pl:GetAttribute("Suite") then
  local isOpen=a:GetAttribute("Open")
  hint.Text=isOpen and "[ F ]   CYCLE DOOR   •   SEAL" or "[ F ]   CYCLE DOOR   •   OPEN"
  accent=isOpen and "66e896" or "ffb971"
 elseif a.Name=="Suite terminal "..(pl:GetAttribute("Suite") or "") then hint.Text="[ F ]   SUITE CONTROLS"
 elseif a.Name=="AsterLiftPad" then hint.Text="[ F ]   SELECT FLOOR"
 elseif a.Name=="Call terminal" then hint.Text="[ F ]   CALL ELEVATOR"
 else return end
 hint.TextColor3=C(accent) hintStroke.Color=C(accent) reticle.BackgroundColor3=C(accent)
 target=a hint.Visible=true reticle.Visible=true
end)
input.InputBegan:Connect(function(k,used)
 if menu then
  if k.KeyCode==Enum.KeyCode.X or k.KeyCode==Enum.KeyCode.J or k.KeyCode==Enum.KeyCode.P then closeMenu() end
  return
 end
 if not used and (k.KeyCode==Enum.KeyCode.P or k.KeyCode==Enum.KeyCode.J) and available() and prompts.Enabled and not wrist.active() and workspace.CurrentCamera.CameraType==Enum.CameraType.Custom then
  profileMenu(k.KeyCode==Enum.KeyCode.P) return
 end
 if not used and k.KeyCode==Enum.KeyCode.K and (wrist.active() or (available() and not life.drinking())) then
  wrist.toggle(signal,freeze) life.sound("Chime") return
 end
 if wrist.active() then return end
 if not used and k.KeyCode==Enum.KeyCode.F and target and available() and prompts.Enabled then
  if target:GetAttribute("Commerce") then tablet.open("Commerce",target)
  elseif target.Name=="Suite access" then signal:FireServer("Door",target:GetAttribute("RoomKey"))
  elseif target.Name=="AsterLiftPad" then signal:FireServer("Pad")
  elseif target.Name=="Call terminal" then tablet.open("Call",target)
  else signal:FireServer("SuitePanel",pl:GetAttribute("Suite")) end
  return
 end
 if k.KeyCode==Enum.KeyCode.E or k.KeyCode==Enum.KeyCode.Space then
  if scope then leaveScope() prompts.Enabled=false task.delay(.32,function()if not scope and not waking then prompts.Enabled=true end end)end
 end
 if tablet.active() and not used then tablet.key(k.KeyCode) end
end)
run:BindToRenderStep("Observatory",Enum.RenderPriority.Camera.Value+10,function()
 if scope then
  local cam=workspace.CurrentCamera cam.CameraType=Enum.CameraType.Scriptable cam.FieldOfView=26
  local pos=scope:GetPivot().Position
  local view=pos+V(47,22,61)
  cam.CFrame=F(view,pos) cam.Focus=F(pos)
 end
end)
local last
local function spawnGuest(char)
 if last==char then return end
 last=char token+=1 local generation=token
 while generation==token and not char.Parent do task.wait() end
 if generation~=token or pl.Character~=char then return end
 local function valid()return generation==token and char.Parent~=nil and char==pl.Character end
 wrist.close() leaveScope() tablet.close(true) life.ready(false)
 waking=true prompts.Enabled=false caption.Visible=false
 for _,p in halves do p.Size=UDim2.fromScale(1,.51) end
 context:UnbindAction("AsterWakeInput") freeze("AsterWakeInput")
 local registered,problem=pcall(function()require(script.Parent:WaitForChild("Passport"))(valid)end)
 if not registered then
  warn(problem)
  local broken=pl.PlayerGui:FindFirstChild("Immigration")
  if broken then broken:Destroy() end
 end
 if not valid() then return end
 pl.CameraMode=Enum.CameraMode.LockFirstPerson
 gui:SetAttribute("Started",true)
 local complete=false
 local function finish()
  if not valid() or complete then return end
  complete=true waking=false
  for _,p in halves do p.Size=UDim2.fromScale(1,0) end
  context:UnbindAction("AsterWakeInput")
  workspace.CurrentCamera.CameraType=Enum.CameraType.Custom
  prompts.Enabled=true life.ready(true)
  say("SUITE "..(pl:GetAttribute("Suite") or "").."    /    Look at the door and press F. Lift to the right. K for wrist link.")
 end
 task.delay(14,finish)
 local hum=char:WaitForChild("Humanoid",8)
 if not hum or not valid() then return end
 workspace.CurrentCamera.CameraSubject=hum
 body(char,function()return valid() and not waking and not scope and not tablet.active() and not char:GetAttribute("Flying") end,life.drinking,wrist.active)
 local start=os.clock()
 while valid() and not char:GetAttribute("CheckedIn") and os.clock()-start<5 do task.wait() end
 if not valid() or complete then return end
 local ok,err=pcall(awake,halves,life.sound,finish,char,valid)
 if not ok then warn(err) finish() end
end
pl.CharacterAdded:Connect(spawnGuest)
if pl.Character then task.spawn(spawnGuest,pl.Character) end
life.init(say) life.active(true)
task.spawn(function()require(script.Parent:WaitForChild("CityView"))end)
task.spawn(function()require(script.Parent:WaitForChild("TransitView"))end)
