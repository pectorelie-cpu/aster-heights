local D={}
local pl=game.Players.LocalPlayer
local run=game:GetService("RunService")
local input=game:GetService("UserInputService")
local prompts=game:GetService("ProximityPromptService")
local V,F,C=Vector3.new,CFrame.new,Color3.fromHex
local ice,white,gold="84f5ed","eef1e8","ffb967"
local edit,travel=false,false
function D.panel(s,part,tile,tablet,signal)
 local index=part:GetAttribute("Index")
 local function send(action,n) signal:FireServer("Dock",action,n) end
 local function btn(y,str,fn) return tile(s,32,y,536,72,str,30,white,"233b47",fn) end
 local function depart(a)
  tablet.close(true) send(a,index)
 end
 if index==0 then
  local header=tile(s,16,104,568,75,"SELECT A FREE BAY",33,ice)
  local cells={}
  for n=1,12 do
   cells[n]=tile(s,28+((n-1)%3)*184,185+math.floor((n-1)/3)*80,174,70,"",26,white,"233b47",function()
    if part:GetAttribute("Bay"..n) then tablet.close(true) send("Visit",n)
    elseif not pl:GetAttribute("Bay") then send("Claim",n) end
   end)
  end
  local go=btn(518,"",function() if pl:GetAttribute("Bay") then depart("Go") end end)
  local release
  local armed=false
  release=btn(602,"Release bay",function()
   if armed then send("Release") armed=false else
    armed=true release.Text="Confirm release & discard draft"
    task.delay(4,function() armed=false if release.Parent then release.Text="Release bay" end end)
   end
  end)
  local function refresh()
   local mine=pl:GetAttribute("Bay")
   header.Text=mine and string.format("ASSIGNED    /    BAY %02d",mine) or "SELECT A FREE BAY"
   for n,b in cells do
    local used=part:GetAttribute("Bay"..n)
    b.Text=string.format("%02d   %s",n,n==mine and "YOURS" or used and "VISIT" or "FREE")
    b.TextColor3=C(n==mine and gold or used and "8698a1" or ice)
   end
   go.Text=mine and "T2    /    Transfer to bay "..mine or "Select a bay above"
   release.Visible=mine~=nil
  end
  refresh()
  local a=part.AttributeChanged:Connect(refresh)
  local b=pl:GetAttributeChangedSignal("Bay"):Connect(refresh)
  s.Destroying:Connect(function()a:Disconnect() b:Disconnect()end)
 else
  if index~=pl:GetAttribute("Bay") then
   tile(s,16,110,568,66,"VISITOR   /   READ ONLY",26,ice)
   btn(310,"T2    /    Return to registry",function()depart("Return")end)
   return
  end
  local status=tile(s,16,102,568,56,"",26,ice)
  local armed
  local assemble
  local function refreshLock()
   local locked=pl:GetAttribute("Assembled")
   status.Text=locked and "LOCKED    /    F  BOARD    +    O  LAUNCH" or "DRAFT    /    B  BUILD"
   assemble.Text=locked and "Assembled    /    Close to board" or "Assemble"
   assemble.TextColor3=C(locked and ice or gold)
  end
  assemble=btn(162,"Assemble",function()
   if pl:GetAttribute("Assembled") then tablet.close(false) else send("Assemble") end
  end)
  refreshLock()
  local link=pl:GetAttributeChangedSignal("Assembled"):Connect(refreshLock)
  s.Destroying:Connect(function()link:Disconnect()end)
  for i,row in {{"Save","Save blueprint"},{"Load","Load blueprint"},{"Example","Install sample skiff"},{"Clear","Clear deck + recover all"},{"Purchase","Find parts   /   T1 Exchange"},{"Return","T2    /    Return to registry"}} do
   local b
   b=btn(241+(i-1)*74,row[2],function()
    if row[1]=="Return" then depart("Return") return end
    if armed==i then armed=nil send(row[1]) b.Text=row[2] return end
    armed=i b.Text="Confirm   /   "..row[2]
    task.delay(3,function()if armed==i then armed=nil end if b.Parent then b.Text=row[2] end end)
   end)
   b.Size=UDim2.fromOffset(536,65)
  end
 end
end
function D.init(signal,freeze,canResume)
 local gui=Instance.new("ScreenGui",pl:WaitForChild("PlayerGui"))
 gui.ResetOnSpawn=false gui.IgnoreGuiInset=true gui.DisplayOrder=14
 local function styleGlass(a,strokeColor,alpha)
  a.BackgroundColor3=C("060d14") a.BackgroundTransparency=alpha or .18 a.BorderSizePixel=0
  local corner=Instance.new("UICorner",a) corner.CornerRadius=UDim.new(0,2)
  local stroke=Instance.new("UIStroke",a) stroke.Thickness=1 stroke.Color=C(strokeColor or ice) stroke.Transparency=.72
  return stroke
 end
 local function label(y,w,h,plain)
  local a=Instance.new("TextLabel",gui)
  a.AnchorPoint=Vector2.new(.5,.5) a.Position=UDim2.fromScale(.5,y)
  a.Size=UDim2.fromScale(w,h) a.TextColor3=C(ice) a.BackgroundColor3=C("060d14")
  a.Font=Enum.Font.GothamMedium a.TextScaled=true a.BorderSizePixel=0 a.Visible=false
  if not plain then styleGlass(a,ice,.2) end
  local limit=Instance.new("UITextSizeConstraint",a) limit.MaxTextSize=18
  return a
 end
 local hud=label(.09,.78,.055)
 local hint=label(.92,.86,.055)
 local fade=label(.5,1,1,true) fade.Text="" fade.ZIndex=4
 local ghost=Instance.new("Part")
 ghost.Anchored=true ghost.CanCollide=false ghost.CanTouch=false ghost.CanQuery=false
 ghost.Size=V(2.94,2.94,2.94) ghost.Transparency=.52 ghost.Material=Enum.Material.ForceField
 local kind,cell,angle,camHeight,camDist=2,nil,0,16,20
 local moveUp,moveDown=false,false
 local modules={1,2,3,4,0,5,6,7,8,9}
 local names={"Hull","Cockpit","Reactor","Gyro","Remove","Retro","O2 tank","Fuel tank","Cargo pod","Drill"}
 local keys={"One","Two","Three","Four","Five","Six","Seven","Eight","Nine","Zero"}
 local oldFov,oldIcon
 local tools=Instance.new("Frame",gui)
 tools.BackgroundTransparency=1 tools.Size=UDim2.fromScale(.18,.68) tools.Position=UDim2.fromScale(.022,.16) tools.Visible=false
 local choices,strokes={},{}
 local function refresh()
  for i,b in choices do
   local count=pl:GetAttribute("Stock"..modules[i]) or 0
   local tag=i==10 and "0" or tostring(i)
   local active=kind==i
   b.Text="   "..tag.."    "..names[i]..(i==5 and "" or "   x"..count)
   b.BackgroundColor3=C(active and "7ee5d5" or "060d14")
   b.BackgroundTransparency=active and .08 or .22
   b.TextColor3=C(active and "08131a" or count==0 and i~=5 and "6f828e" or white)
   strokes[i].Color=C(active and ice or "b8d8e6")
   strokes[i].Transparency=active and .18 or .72
  end
 end
 for i=1,10 do
  local b=Instance.new("TextButton",tools)
  b.TextScaled=true b.Font=Enum.Font.GothamMedium b.Modal=true b.AutoButtonColor=false
  b.Size=UDim2.fromScale(1,.089) b.Position=UDim2.fromScale(0,(i-1)*.099)
  strokes[i]=styleGlass(b,"b8d8e6",.22)
  Instance.new("UITextSizeConstraint",b).MaxTextSize=17
  b.Activated:Connect(function()kind=i refresh()end)
  if modules[i]>0 then pl:GetAttributeChangedSignal("Stock"..modules[i]):Connect(refresh) end
  choices[i]=b
 end
 local elev=Instance.new("Frame",gui)
 elev.BackgroundTransparency=1 elev.Size=UDim2.fromScale(.075,.145) elev.Position=UDim2.fromScale(.905,.425) elev.Visible=false
 local function elevBtn(y,txt,setFn)
  local b=Instance.new("TextButton",elev)
  b.Text=txt b.TextScaled=true b.Font=Enum.Font.GothamBold b.TextColor3=C(ice) b.Modal=true b.AutoButtonColor=false
  b.Size=UDim2.fromScale(1,.44) b.Position=UDim2.fromScale(0,y)
  local st=styleGlass(b,ice,.2)
  Instance.new("UITextSizeConstraint",b).MaxTextSize=15
  local function set(on)
   setFn(on)
   b.BackgroundColor3=C(on and "173642" or "060d14")
   st.Transparency=on and .18 or .72
  end
  b.MouseButton1Down:Connect(function()set(true)end)
  b.MouseButton1Up:Connect(function()set(false)end)
  b.MouseLeave:Connect(function()set(false)end)
  return set
 end
 local setUp=elevBtn(0,"▲ UP",function(on)moveUp=on end)
 local setDown=elevBtn(.56,"▼ DOWN",function(on)moveDown=on end)
 local function stop()
  if edit then
   local cam=workspace.CurrentCamera
   cam.CameraType=Enum.CameraType.Custom cam.FieldOfView=oldFov
   pl.CameraMode=Enum.CameraMode.LockFirstPerson input.MouseIconEnabled=oldIcon
   game:GetService("ContextActionService"):UnbindAction("BayEdit")
  end
  setUp(false) setDown(false)
  edit=false tools.Visible=false elev.Visible=false pl:SetAttribute("Editing",nil)
  ghost.Parent=nil hud.Visible=false hint.Visible=false
  prompts.Enabled=canResume()
 end
 local function nearby()
  local i=pl:GetAttribute("Bay")
  local r=pl.Character and pl.Character.PrimaryPart
  if pl:GetAttribute("Assembled") or not i or not r or r.Anchored then return end
  local x=(i-6.5)*56
  if math.abs(r.Position.X-x)<24 and math.abs(r.Position.Y-1532)<28 and math.abs(r.Position.Z+521)<39 then return x end
 end
 input.InputBegan:Connect(function(k,used)
  if used or travel or not canResume() then return end
  if k.KeyCode==Enum.KeyCode.B then
   if edit then stop() elseif prompts.Enabled and nearby() then
    local cam=workspace.CurrentCamera
    oldFov=cam.FieldOfView oldIcon=input.MouseIconEnabled
    freeze("BayEdit") pl.CameraMode=Enum.CameraMode.Classic
    cam.CameraType=Enum.CameraType.Scriptable cam.FieldOfView=72
    input.MouseIconEnabled=true
    edit=true pl:SetAttribute("Editing",true) prompts.Enabled=false hud.Visible=true hint.Visible=true
    tools.Visible=true elev.Visible=true refresh()
    hint.Text="Click deck/face  •  A/D Orbit  •  W/S or Space/Ctrl Up/Down  •  Scroll Zoom  •  0 Drill  •  5 Remove  •  B Exit"
    hud.Text="Cockpit + gyro + reactor  •  6 Retro ahead of cockpit (-Z) for S braking  •  0 Mining drill  •  Assemble at terminal"
   end
  elseif edit then
   local n=table.find(keys,k.KeyCode.Name)
   if n then kind=n refresh() end
   if cell and k.UserInputType==Enum.UserInputType.MouseButton1 then
    signal:FireServer("Dock","Edit",0,{cell.X,cell.Y,cell.Z,modules[kind]})
   end
  end
 end)
 input.InputChanged:Connect(function(k,used)
  if not edit or used then return end
  if k.UserInputType==Enum.UserInputType.MouseWheel then
   camDist=math.clamp(camDist-k.Position.Z*2.2,13,34)
  end
 end)
 run.RenderStepped:Connect(function(dt)
  if not edit then return end
  local x=nearby()
  if not x or not canResume() then stop() return end
  local hDir=((input:IsKeyDown(Enum.KeyCode.Q) or input:IsKeyDown(Enum.KeyCode.A)) and 1 or 0)-((input:IsKeyDown(Enum.KeyCode.E) or input:IsKeyDown(Enum.KeyCode.D)) and 1 or 0)
  local vDir=((moveUp or input:IsKeyDown(Enum.KeyCode.Space) or input:IsKeyDown(Enum.KeyCode.R) or input:IsKeyDown(Enum.KeyCode.W)) and 1 or 0)-((moveDown or input:IsKeyDown(Enum.KeyCode.LeftControl) or input:IsKeyDown(Enum.KeyCode.F) or input:IsKeyDown(Enum.KeyCode.S)) and 1 or 0)
  angle+=dt*1.7*hDir
  camHeight=math.clamp(camHeight+dt*18*vDir,3,34)
  local cam=workspace.CurrentCamera
  local center=V(x,1533.9,-521)
  cam.CFrame=F(center+V(camDist*math.sin(angle),camHeight,camDist*math.cos(angle)),center+V(0,math.clamp(camHeight*.48,2,16),0))
  cam.Focus=F(center)
  input.MouseBehavior=Enum.MouseBehavior.Default
  local mouse=input:GetMouseLocation()
  local pointer=cam:ViewportPointToRay(mouse.X,mouse.Y)
  cell=nil ghost.Parent=nil
  local fleet=workspace:FindFirstChild("Ships")
  local frame=fleet and fleet:FindFirstChild("Ship "..pl.UserId)
  local hit
  if frame then
   local params=RaycastParams.new() params.FilterType=Enum.RaycastFilterType.Include params.FilterDescendantsInstances={frame}
   hit=workspace:Raycast(pointer.Origin,pointer.Direction*90,params)
  end
  if hit then
   local at=hit.Instance:GetAttribute("Cell")
   if not at then return end
   local n=hit.Normal
   local side=math.abs(n.X)>math.max(math.abs(n.Y),math.abs(n.Z)) and V(math.sign(n.X),0,0) or math.abs(n.Y)>math.abs(n.Z) and V(0,math.sign(n.Y),0) or V(0,0,math.sign(n.Z))
   cell=kind==5 and at or at+side
   if kind==2 and side.Y<0 then cell-=V(0,1,0) end
  elseif kind~=5 and pointer.Direction.Y<-.01 then
   local t=(1532.4-pointer.Origin.Y)/pointer.Direction.Y
   local pos=(pointer.Origin+pointer.Direction*t-center)/3
   cell=V(math.round(pos.X),0,math.round(pos.Z))
  end
  if not cell or math.abs(cell.X)>4 or math.abs(cell.Z)>5 or cell.Y<0 or cell.Y>8 then cell=nil return end
  ghost.Position=center+cell*3+V(0,kind==2 and 1.5 or 0,0)
  ghost.Size=kind==5 and V(3.08,3.08,3.08) or V(2.94,kind==2 and 5.94 or 2.94,2.94)
  ghost.Color=C((kind==5 or (pl:GetAttribute("Stock"..modules[kind]) or 0)==0) and "ff6758" or ice)
  ghost.Parent=workspace
 end)
 signal.OnClientEvent:Connect(function(_,key,data)
  if key~="Transfer" or travel then return end
  stop() travel=true prompts.Enabled=false freeze("T2")
  local cam=workspace.CurrentCamera
  local char=pl.Character
  local cab=Instance.new("Model",workspace)
  local function panel(x,y,z,w,h,d,c,lit)
   local a=Instance.new("Part")
   a.Size=V(w,h,d) a.Anchored=true a.CanCollide=false a.CanTouch=false a.CanQuery=false
   a.CastShadow=false a.Color=C(c) a.Material=lit and Enum.Material.Neon or Enum.Material.Metal
   a.CFrame=F(x,y,z) a.Parent=cab
  end
  for _,s in {-1,1} do
   panel(0,s*4,-4,20,2.35,.8,"182632")
   panel(0,s*2.88,-3.48,18,.1,.23,"aa774a")
   panel(0,s*2.71,-3.7,18,.05,.16,ice,true)
   panel(s*5,0,-4,1.45,7,.8,"263e4d")
   panel(s*4.32,0,-3.5,.1,6,.22,gold,true)
   for i=-3,3 do panel(s*4.68,i*.72,-3.51,.18,.18,.18,"7a9095") end
  end
  panel(0,-2.14,-3.42,12,.14,.16,"a8b8ba")
  cab.WorldPivot=F()
  cam.CameraType=Enum.CameraType.Scriptable
  fade.Visible=true hud.Visible=true hint.Visible=true
  hud.Text=data[3] and "T2    /    ARRIVALS" or string.format("T2    /    BAY %02d",data[2])
  local function ease(t) t=math.clamp(t,0,1) return t*t*(3-2*t) end
  repeat
   local t=workspace:GetServerTimeNow()-data[4]
   local u=data[3] and 5-t or t
   local x=46+(data[1]-46)*ease((u-1.25)/3.2)
   local y=1537+53*(1-ease((u-.35)/1.1))
   cam.CFrame=F(x,y,-451)
   cam.Focus=F(x,y,-467)
   cab:PivotTo(cam.CFrame)
   hint.Text=u<1.3 and "VERTICAL SHAFT    /    D 06" or "CROSS LINE    /    "..math.floor(math.abs(x-46)).." SU"
   fade.BackgroundTransparency=math.min(ease((t-.05)/.45),ease((4.98-t)/.52))
   run.RenderStepped:Wait()
  until t>=5.12 or char~=pl.Character
  cab:Destroy()
  cam.CameraType=Enum.CameraType.Custom
  game:GetService("ContextActionService"):UnbindAction("T2")
  hud.Visible=false hint.Visible=false fade.Visible=false travel=false prompts.Enabled=canResume()
 end)
end
return D
