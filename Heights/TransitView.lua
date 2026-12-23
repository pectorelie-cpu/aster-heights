local V,F,A,C=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromHex
local run=game:GetService("RunService")
local players=game:GetService("Players")
local line=(workspace:GetAttribute("AsterMap") and workspace:WaitForChild("Map") or workspace):WaitForChild("Aster T1")
local car=line:WaitForChild("Meridian")
while not car.PrimaryPart or not line:GetAttribute("Epoch") do task.wait() end
local epoch=line:GetAttribute("Epoch")
local T=require(game.ReplicatedStorage:WaitForChild("LineT1"))
local input=game:GetService("UserInputService")
local me=players.LocalPlayer
local seats=line:WaitForChild("CabinSeat")
local function rect(parent,x,y,w,h,hex,r)
 local a=Instance.new("Frame",parent)
 a.Position=UDim2.fromOffset(x,y) a.Size=UDim2.fromOffset(w,h)
 a.BackgroundColor3=C(hex) a.BorderSizePixel=0
 if r then Instance.new("UICorner",a).CornerRadius=UDim.new(0,r) end
 return a
end
local function text(parent,x,y,w,h,size,hex)
 local a=Instance.new("TextLabel",parent)
 a.Position=UDim2.fromOffset(x,y) a.Size=UDim2.fromOffset(w,h)
 a.BackgroundTransparency=1 a.Font=Enum.Font.GothamBold a.TextColor3=C(hex) a.TextSize=size
 return a
end
local white,amber,ice,ink="eee9dd","ffbb72","90efed","10202d"
local boards={}
for i=1,2 do
 local board=line:WaitForChild("Route"..i)
 local g=Instance.new("SurfaceGui",board) g.Face=Enum.NormalId.Right g.LightInfluence=.1
 g.CanvasSize=Vector2.new(1140,174) g.MaxDistance=170
 rect(g,14,19,122,136,ice,20)
 text(g,14,19,122,136,62,ink).Text="T1"
 text(g,150,13,425,65,41,white).Text=i==1 and "DRY DOCKS" or "ASTER HEIGHTS"
 local eta=text(g,845,21,278,132,54,amber)
 local state=text(g,534,16,283,60,27,ice)
 rect(g,177,120,628,7,"41627a",3)
 for _,x in {174,796} do rect(g,x,114,19,19,white,10) end
 local train=rect(g,196,83,106,35,ice,12)
 for k=0,3 do rect(train,9+23*k,6,17,14,ink,4) end
 rect(train,8,25,90,3,ink)
 boards[i]={eta=eta,state=state,train=train}
end
local function piece(size,color,m)
 local p=Instance.new("Part") p.Size=size p.Color=C(color) p.Anchored=true
 p.CanCollide=false p.CanTouch=false p.CanQuery=false p.Material=m or Enum.Material.Metal
 p.Parent=line return p
end
local ramp=piece(V(3.1,.16,9.78),"586573",Enum.Material.DiamondPlate)
local gates={}
for i=1,2 do
 gates[i]={}
 for _,side in {-1,1} do
  local pane=piece(V(.16,4.2,4.96),"355869",Enum.Material.Glass)
  pane.Transparency=.46
  gates[i][side]={pane,piece(V(.18,.12,4.96),amber,Enum.Material.Neon)}
 end
end
local doors={}
for _,side in {-1,1} do
 local glass=piece(V(.16,7.23,4.96),"436575",Enum.Material.Glass)
 glass.Transparency=.46
 doors[side]={glass, piece(V(.24,7.23,.14),amber,Enum.Material.Neon),piece(V(3.1,.04,.14),ice,Enum.Material.Neon)}
end
local screen=Instance.new("ScreenGui",me:WaitForChild("PlayerGui"))
screen.ResetOnSpawn=false
local key=text(screen,0,0,330,38,16,white)
key.AnchorPoint=Vector2.new(.5,.5) key.Position=UDim2.fromScale(.5,.78)
key.BackgroundColor3=C(ink) key.BackgroundTransparency=.15 key.Visible=false
local nearest
input.InputBegan:Connect(function(k,used)
 if not used and k.KeyCode==Enum.KeyCode.F and nearest then seats:FireServer(nearest) end
end)
local wasSeat
run:BindToRenderStep("Meridian",Enum.RenderPriority.Camera.Value-3,function()
 local t=(workspace:GetServerTimeNow()-epoch)%64
 local i,s,u,open=T.travel(t)
 local cf=T.frame(u)
 car:PivotTo(cf*F(0,-.47,0))
 local hinge=cf*F(5.43,.09,0)*A(0,0,(1-open)*math.pi*.5)*F(1.55,0,0)
 ramp.CFrame=hinge
 for side,row in doors do
  row[1].CFrame=cf*F(5.58,3.8,side*(2.5+5*open))
  row[2].CFrame=cf*F(5.45,3.8,side*(.08+5*open))
  row[3].CFrame=hinge*F(0,.1,side*4.74)
 end
 for j,b in boards do
  for side,parts in gates[j] do
   local z=(j==1 and T.origin or T.finish)+side*(2.5+(i==j and open or 0)*5.5)
   parts[1].CFrame=F(-.46,1602.1,z)
   parts[2].CFrame=F(-.46,1604.25,z)
  end
  local boarding=i==j and s<14.9 and s>=1.1
  local transit=i==j and s<16
  b.train.Position=UDim2.fromOffset(190+math.floor(492*(j==1 and u or 1-u)),83)
  b.state.Text=boarding and "BOARD NOW" or transit and (s<1.1 and "OPENING" or "CLOSING") or "NEXT TRAIN"
  b.eta.Text=string.format("00:%02d",math.ceil(boarding and 14.9-s or transit and (s<1.1 and 1.1-s or 16-s) or ((j-1)*32-t)%64))
 end
 for _,pl in players:GetPlayers() do
  local char=pl.Character
  local offset=char and char:GetAttribute("TransitOffset")
  local root=offset and char:FindFirstChild("HumanoidRootPart")
  if root and root.Anchored then root.CFrame=cf*offset end
 end
 nearest=nil key.Visible=false
 local char=me.Character
 local root=char and char:FindFirstChild("HumanoidRootPart")
 if not root or workspace.CurrentCamera.CameraType==Enum.CameraType.Scriptable then return end
 local seated=char:GetAttribute("TransitSeat")
 if seated and seated~=wasSeat then workspace.CurrentCamera.CFrame=cf*T.seat(seated)*F(0,1.5,0) end
 wasSeat=seated
 local v=cf:PointToObjectSpace(root.Position)
 if math.abs(v.X)>5.9 or v.Y<0 or v.Y>8 or math.abs(v.Z)>19 then return end
 local distance=5.8
 for n=1,8 do
  local d=(v-T.seat(n).Position).Magnitude
  if d<distance then nearest=n distance=d end
 end
 nearest=seated or nearest
 key.Visible=true
 key.Text=seated and "F     /     Stand up" or nearest and "F     /     Sit by the window" or "T1     /     Walk out when doors open"
end)

if workspace:GetAttribute("AsterMap") then return true end
-- Cubic quarter-ellipses let the field read against the stars from inside.
-- No enclosing opaque sphere, collision surface or full-screen tint.
local field=Instance.new("Part")
field.Name="Aster  •  Atmospheric shield"
field.Size=V(1,1,1) field.Transparency=1 field.Anchored=true field.CanCollide=false
field.CanTouch=false field.CanQuery=false field.CastShadow=false
field.Position=V(0,1588,0) field.Parent=workspace
local function pin(pos,axis)
 local a=Instance.new("Attachment")
 a.Position=pos a.Axis=axis.Unit a.Parent=field return a
end
local function arc(a,b,r0,r1,width,opacity,color)
 local beam=Instance.new("Beam")
 beam.Attachment0=a beam.Attachment1=b beam.FaceCamera=true beam.Segments=24
 beam.LightEmission=.67 beam.LightInfluence=0 beam.Color=ColorSequence.new(C(color))
 beam.Transparency=NumberSequence.new(1-opacity) beam.Width0=width beam.Width1=width
 beam.CurveSize0=r0 beam.CurveSize1=r1 beam.Parent=field
end
local radius,height=540,379
local blue,white="438dcc","a3e9fa"
local function circle(angle)return V(math.cos(angle),0,math.sin(angle)) end
for i=0,15 do
 local dir=circle(i*math.pi/8)
 local bottom=pin(dir*radius,V(0,1,0))
 local top=pin(V(0,height,0),-dir)
 arc(bottom,top,height*.552285,radius*.552285,1.05,.44,white)
 arc(bottom,top,height*.552285,radius*.552285,4.7,.045,blue)
 local mast=Instance.new("Part")
 mast.Size=V(4,86,4) mast.Position=field.Position+dir*radius
 mast.Color=C("30475d") mast.Material=Enum.Material.Metal mast.Anchored=true mast.Parent=field
 local lamp=mast:Clone() lamp.Position+=V(0,44,0) lamp.Size=V(4,2,4)
 lamp.Color=C(white) lamp.Material=Enum.Material.Neon lamp.Parent=field
end
for j=0,16 do
 local phi=j*math.pi/34
 local y,r=height*math.sin(phi),radius*math.cos(phi)
 local function point(k)
  return pin(circle(k*math.pi*.5)*r+V(0,y,0),circle((k+1)*math.pi*.5))
 end
 local a=point(0)
 for k=1,4 do
  local b=point(k)
  if j==0 then
   arc(a,b,r*.552285,r*.552285,2.4,.74,white)
   arc(a,b,r*.552285,r*.552285,9,.21,blue)
  elseif j%3==1 then arc(a,b,r*.552285,r*.552285,1.05,.4,white) end
  arc(a,b,r*.552285,r*.552285,48,.078-j*.0038,blue)
  a=b
 end
end
return true
