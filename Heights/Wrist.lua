local pl=game.Players.LocalPlayer
local run=game:GetService("RunService")
local input=game:GetService("UserInputService")
local prompts=game:GetService("ProximityPromptService")
local C,F=Color3.fromHex,CFrame.new
local session
local W={}
local signal
local function read(k,d) return pl:GetAttribute(k) or d end
function W.active() return session~=nil end
function W.close()
 if not session then return end
 local s=session session=nil
 run:UnbindFromRenderStep("AsterCuff")
 game:GetService("ContextActionService"):UnbindAction("CuffControls")
 local cam=workspace.CurrentCamera
 cam.CameraType=s.kind cam.FieldOfView=s.fov cam.CFrame=s.start
 pl.CameraMode=s.mode
 input.MouseBehavior=s.behavior input.MouseIconEnabled=s.icon
 prompts.Enabled=s.enabled
end
function W.toggle(remote,freeze)
 if session then W.close() return end
 local cam=workspace.CurrentCamera
 local root=pl.Character and pl.Character.PrimaryPart
 if not root or root.Anchored or not prompts.Enabled or cam.CameraType==Enum.CameraType.Scriptable then return end
 signal=remote
 local s={start=cam.CFrame,kind=cam.CameraType,fov=cam.FieldOfView,mode=pl.CameraMode,enabled=prompts.Enabled,
  icon=input.MouseIconEnabled,behavior=input.MouseBehavior,root=root.Position,t=0}
 session=s
 freeze("CuffControls")
 prompts.Enabled=false cam.CameraType=Enum.CameraType.Scriptable pl.CameraMode=Enum.CameraMode.Classic
 local heading=cam.CFrame.LookVector*Vector3.new(1,0,1)
 if heading.Magnitude<.001 then heading=root.CFrame.LookVector end
 local target=F(s.start.Position,s.start.Position+heading.Unit+Vector3.new(0,-.18,0))
 input.MouseIconEnabled=true
 run:BindToRenderStep("AsterCuff",Enum.RenderPriority.Camera.Value+3,function(dt)
  if not root.Parent or root.Anchored or (root.Position-s.root).Magnitude>1.5 then W.close() return end
  s.t=math.min(1,s.t+dt*3.2)
  local t=s.t*s.t*(3-2*s.t)
  cam.CFrame=s.start:Lerp(target,t) cam.FieldOfView=s.fov+(47-s.fov)*t
  input.MouseBehavior=Enum.MouseBehavior.Default input.MouseIconEnabled=true
 end)
end
function W.mount(watch)
 local g=Instance.new("SurfaceGui") g.ResetOnSpawn=false
 g.Name="Suit OS" g.Adornee=watch g.Face=Enum.NormalId.Back g.LightInfluence=0
 g.AlwaysOnTop=true g.Active=true g.CanvasSize=Vector2.new(920,520) g.Enabled=false
 g.Parent=pl:WaitForChild("PlayerGui")
 local function label(x,y,w,h,txt,size,color,bg,fn)
  local p=Instance.new(fn and "TextButton" or "TextLabel")
  p.Size=UDim2.fromOffset(w,h) p.Position=UDim2.fromOffset(x,y)
  p.BorderSizePixel=0 p.BackgroundTransparency=bg and 0 or 1
  if bg then p.BackgroundColor3=C(bg) end
  p.Font=Enum.Font.GothamMedium p.Text=txt p.TextSize=size p.TextColor3=C(color)
  if fn then p.Modal=true p.Activated:Connect(fn) end
  p.Parent=g return p
 end
 local white,mint,gold="eaf1ed","85ece0","ffc184"
 label(0,0,920,520,"",10,white,"101e28")
 label(24,18,310,49,"ASTER   /   WRIST LINK",24,mint)
 local wallet=label(400,18,315,49,"",27,gold)
 label(746,18,151,49,"K   CLOSE",21,white,"2a404b",W.close)
 local title=label(30,90,860,68,"",40,white)
 local details=label(40,159,840,58,"",26,mint)
 local stock={}
 for i,name in {"HULL","COCKPIT","ENGINE","GYRO","RETRO"} do
  local x=28+174*(i-1)
  label(x,235,166,54,name,22,white,"1b3341")
  stock[i]=label(x,289,166,78,"",45,mint,"1b3341")
 end
 label(28,396,861,95,"FAST TRAVEL      /      BAY REGISTRY     >",30,"122536",gold,function()
  if not session then return end
  W.close() signal:FireServer("RegistryTP")
 end)
 local function refresh()
  if not g.Enabled then return end
  wallet.Text=string.format("%d   SC",read("Credits",0))
  title.Text="ASTER HEIGHTS    /    SUITE "..read("Suite","--")
  details.Text="HOME   "..read("OriginCity","Aster Heights").."       /       BAY   "..read("Bay","NOT ASSIGNED")
  for i,t in stock do t.Text=tostring(read("Stock"..i,0)) end
 end
 for _,attr in {"Bay","Credits","Stock1","Stock2","Stock3","Stock4","Stock5","Suite","OriginCity"} do
  pl:GetAttributeChangedSignal(attr):Connect(refresh)
 end
 g:GetPropertyChangedSignal("Enabled"):Connect(refresh)
 return g
end
return W
