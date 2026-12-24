local pl=game.Players.LocalPlayer
local rs=game.ReplicatedStorage
local data=require(rs:WaitForChild("Origins"))
local event=rs:WaitForChild("RegisterCitizen")
local C,V,F=Color3.fromHex,Vector3.new,CFrame.new
local mouse=game:GetService("UserInputService")
return function(valid)
 local waitStart=os.clock()
 while valid() and not pl:GetAttribute("RegistryReady") and os.clock()-waitStart<8 do task.wait(.05) end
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
 text(32,22,510,24,"ASTER HEIGHTS   •   TEAM & SUIT PICKER",14,"9abac4")
 text(32,57,500,40,"Pick your team!",30)
 text(32,101,496,40,"Your team picks your home city and suit trim color. Everyone starts at Aster Heights and all teams play the same!",15,"afc4ce")
 local lore=text(32,336,478,88,"",17,"c9d6d8")
 local state=text(32,465,470,40,pl:GetAttribute("RegistryOnline") and "Your choice will be saved to your account." or "Offline mode — saved for this visit.",14,"a2b9bf")
 panel(deck,531,26,1,494,"324550")
 local view=panel(deck,556,24,320,286,"172730","ViewportFrame")
 view.Ambient=C("aab6c6") view.LightColor=C("fff2d6") view.LightDirection=V(-1,-1,-1)
 local cam=Instance.new("Camera",view) cam.FieldOfView=34 view.CurrentCamera=cam
 local tailor=require(script.Parent:WaitForChild("Awakening")).suit
 local f,g,kind=1,1,1
 local style={}
 function style:GetAttribute(k)
  if k=="Faction" then return f end
  if k=="GloveColor" then return data.colors[g][2] end
  if k=="Suit" then return kind end
 end
 local avatar=Instance.new("Model",view)
 local name=text(558,362,320,24,"",15)
 local suitLabel=text(604,314,224,43,"",17)
 suitLabel.TextXAlignment=Enum.TextXAlignment.Center
 local prev=text(556,314,42,43,"<",22,"ffffff",true)
 local nextStyle=text(834,314,42,43,">",22,"ffffff",true)
 prev.TextXAlignment=Enum.TextXAlignment.Center nextStyle.TextXAlignment=Enum.TextXAlignment.Center
 local homes,swatches={},{}
 local confirm=text(556,454,320,58,"     Start Adventure                      >",19,"0d1822",true)
 confirm.Modal=true
 local function selectStyle()
  local accent=C(data.houses[f][3])
  for i,b in homes do
   b.BackgroundColor3=i==f and accent or C("1b2c37")
   b.TextColor3=i==f and C("101b23") or C("ccdade")
  end
  confirm.BackgroundColor3=accent lore.Text=data.houses[f][4]
  avatar:ClearAllChildren()
  local kit=tailor(avatar,style)
  kit.outside(F(),0,0,false,false)
  suitLabel.Text=string.format("%02d   /   %s",kind,string.upper(data.suits[kind][1]))
  suitLabel.TextColor3=accent
  for i,b in swatches do b.Text=i==g and "+" or "" end
  name.Text="GLOVE COLOR   /   "..data.colors[g][1]
 end
 prev.Activated:Connect(function()kind=(kind-2)%#data.suits+1 selectStyle()end)
 nextStyle.Activated:Connect(function()kind=kind%#data.suits+1 selectStyle()end)
 for i,row in data.houses do
  local b=text(32,158+58*(i-1),472,50,"    0"..i.."     "..row[1].."     /     "..row[2],17,nil,true)
  homes[i]=b b.Activated:Connect(function()f=i selectStyle()end)
 end
 for i,row in data.colors do
  local b=text(556+(i-1)*55,394,45,43,"",26,i==2 and "162630" or "ffffff",true)
  b.TextXAlignment=Enum.TextXAlignment.Center b.BackgroundColor3=C(row[2])
  swatches[i]=b b.Activated:Connect(function()g=i selectStyle()end)
 end
 selectStyle()
 local submitting=false
 local function submit()
  if submitting or not valid() then return end
  submitting=true
  confirm.Text="     Joining Aster Heights..."
  confirm.AutoButtonColor=false
  event:FireServer(f,g,kind)
  task.delay(5,function()
   if valid() and not pl:GetAttribute("Faction") then
    submitting=false
    confirm.Text="     Start Adventure                      >"
    confirm.AutoButtonColor=true
   end
  end)
 end
 confirm.Activated:Connect(submit)
 local enterConn=mouse.InputBegan:Connect(function(inp,processed)
  if processed or mouse:GetFocusedTextBox() then return end
  if inp.KeyCode==Enum.KeyCode.Return or inp.KeyCode==Enum.KeyCode.KeypadEnter then
   submit()
  end
 end)
 pl.CameraMode=Enum.CameraMode.Classic
 mouse.MouseIconEnabled=true
 while valid() and not pl:GetAttribute("Faction") do
  local curCam=workspace.CurrentCamera
  if curCam then
   local s=curCam.ViewportSize
   scale.Scale=math.min(s.X/950,s.Y/600,1.4)
  end
  mouse.MouseBehavior=Enum.MouseBehavior.Default
  local a=.16+math.sin(os.clock()*.85)*.56
  cam.CFrame=F(V(math.sin(a)*10.7,.73,-math.cos(a)*10.7),V(0,.15,0))
  game:GetService("RunService").RenderStepped:Wait()
 end
 enterConn:Disconnect()
 gui:Destroy()
 mouse.MouseIconEnabled=false
end
