local pl=game.Players.LocalPlayer
local rs=game.ReplicatedStorage
local data=require(rs:WaitForChild("Origins"))
local event=rs:WaitForChild("RegisterCitizen")
local C,V,F=Color3.fromHex,Vector3.new,CFrame.new
local mouse=game:GetService("UserInputService")
return function(valid)
 while valid() and not pl:GetAttribute("RegistryReady") do task.wait(.05) end
 if not valid() or pl:GetAttribute("Faction") then return end
 local gui=Instance.new("ScreenGui")
 gui.Name="Immigration" gui.DisplayOrder=45 gui.IgnoreGuiInset=true gui.ResetOnSpawn=false
 gui.Parent=pl.PlayerGui
 local function panel(parent,x,y,w,h,color,class)
  local a=Instance.new(class or "Frame")
  a.Size=UDim2.fromOffset(w,h) a.Position=UDim2.fromOffset(x,y)
  a.BorderSizePixel=0 a.BackgroundColor3=C(color) a.Parent=parent return a
 end
 local deck=panel(gui,0,0,902,546,"101b23")
 deck.AnchorPoint=Vector2.new(.5,.5) deck.Position=UDim2.fromScale(.5,.5)
 local scale=Instance.new("UIScale",deck)
 local function text(x,y,w,h,str,size,color,button)
  local a=panel(deck,x,y,w,h,"1d303b",button and "TextButton" or "TextLabel")
  a.BackgroundTransparency=button and 0 or 1
  a.TextColor3=C(color or "edf1eb") a.Font=size>=18 and Enum.Font.GothamMedium or Enum.Font.Gotham
  a.TextSize=size a.Text=str a.TextWrapped=true
  a.TextXAlignment=Enum.TextXAlignment.Left return a
 end
 text(32,22,510,24,"A S T E R     /     CIVIL REGISTRY                                      01   -   03",14,"9abac4")
 text(32,57,500,40,"Where do you come from?",30)
 text(32,101,496,40,"Your origin sets your home city and insignia. All arrivals currently check in at Aster Heights. No faction grants a gameplay bonus.",15,"afc4ce")
 local lore=text(32,336,478,88,"",17,"c9d6d8")
 local state=text(32,465,470,40,pl:GetAttribute("RegistryOnline") and "Your identity will be saved to this account." or "Offline registry    /    This choice lasts for this session.",14,"a2b9bf")
 panel(deck,531,26,1,494,"324550")
 local view=panel(deck,556,24,320,286,"172730","ViewportFrame")
 view.Ambient=C("aab6c6") view.LightColor=C("fff2d6") view.LightDirection=V(-1,-1,-1)
 local cam=Instance.new("Camera",view) cam.FieldOfView=34 view.CurrentCamera=cam
 local parts,trim={},{}
 local function block(x,y,z,w,h,d,hex,group,angle)
  local p=Instance.new("Part") p.Size=V(w,h,d) p.Color=C(hex)
  p.CFrame=F(x,y,z)*CFrame.Angles(0,0,angle or 0) p.Anchored=true p.Parent=view
  if group then table.insert(group,p) end
 end
 block(0,-1.47,0,1.66,1.26,1.21,"222e38")
 block(0,-1.14,0,1.73,.16,1.28,"ffffff",trim)
 block(0,-.8,0,1.76,.36,1.32,"435260")
 block(0,-.78,.7,.84,.27,.15,"111d25")
 block(0,-.78,.78,.62,.07,.04,"ffffff",trim)
 block(0,0,0,1.69,1.31,.86,"ffffff",parts)
 block(0,.1,.47,1.4,.8,.18,"202a32")
 for i=1,3 do block(0,.38-i*.15,.58,1.12,.06,.05,"617079") end
 for i=1,4 do
  local x=(i-2.5)*.422 local h=({1.21,1.38,1.27,1.03})[i]
  block(x,.57+h/2,0,.37,h,.55,"151e25")
  for k=0,2 do block(x,.57+h*(k+.5)/3,.06,.39,h/3-.055,.63,"ffffff",parts) end
  block(x,.57,.41,.37,.31,.2,"47535b")
 end
 block(-1.07,.08,0,.48,1.18,.65,"ffffff",parts,.55)
 block(-1.4,.7,0,.44,.55,.59,"ffffff",parts,.3)
 local name=text(558,316,320,32,"",16)
 local f,g=1,1
 local homes,swatches={},{}
 local confirm=text(556,454,320,58,"     Confirm arrival                      >",19,"0d1822",true)
 confirm.Modal=true
 local function selectStyle()
  local accent=C(data.houses[f][3])
  for i,b in homes do
   b.BackgroundColor3=i==f and accent or C("1b2c37")
   b.TextColor3=i==f and C("101b23") or C("ccdade")
  end
  confirm.BackgroundColor3=accent lore.Text=data.houses[f][4]
  for _,p in trim do p.Color=accent end
  for _,p in parts do p.Color=C(data.colors[g][2]) end
  for i,b in swatches do b.Text=i==g and "+" or "" end
  name.Text="GLOVE FINISH     /     "..data.colors[g][1]
 end
 for i,row in data.houses do
  local b=text(32,158+58*(i-1),472,50,"    0"..i.."     "..row[1].."     /     "..row[2],17,nil,true)
  homes[i]=b b.Activated:Connect(function()f=i selectStyle()end)
 end
 for i,row in data.colors do
  local b=text(556+(i-1)*55,360,45,46,"",26,i==2 and "162630" or "ffffff",true)
  b.TextXAlignment=Enum.TextXAlignment.Center b.BackgroundColor3=C(row[2])
  swatches[i]=b b.Activated:Connect(function()g=i selectStyle()end)
 end
 selectStyle()
 confirm.Activated:Connect(function()
  event:FireServer(f,g) confirm.Text="     Registering..."
 end)
 pl.CameraMode=Enum.CameraMode.Classic
 mouse.MouseIconEnabled=true
 while valid() and not pl:GetAttribute("Faction") do
  local s=workspace.CurrentCamera.ViewportSize
  scale.Scale=math.min(s.X/950,s.Y/600,1.4)
  mouse.MouseBehavior=Enum.MouseBehavior.Default
  local a=.36+math.sin(os.clock()*.85)*.31
  cam.CFrame=F(V(math.sin(a)*8.8,1.4,math.cos(a)*8.8),V())
  game:GetService("RunService").RenderStepped:Wait()
 end
 gui:Destroy()
end
