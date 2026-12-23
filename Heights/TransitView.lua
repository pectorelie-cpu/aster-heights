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
local count=line:GetAttribute("Trains") or 1
local legacy=count==1
local stationCount=legacy and 2 or #T.stations
local boards={}
for i=1,stationCount do
 local board=line:WaitForChild("Route"..i)
 local g=Instance.new("SurfaceGui",board) g.Face=Enum.NormalId.Right g.LightInfluence=.1
 g.CanvasSize=Vector2.new(1140,174) g.MaxDistance=170
 rect(g,14,19,122,136,ice,20)
 text(g,14,19,122,136,62,ink).Text="T1"
 text(g,150,13,425,65,41,white).Text=T.stations[i%stationCount+1]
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
local trains={}
local gates={}
for i=1,stationCount do
 gates[i]={}
 for _,side in {-1,1} do
  local pane=piece(V(.16,4.2,4.96),"355869",Enum.Material.Glass)
  pane.Transparency=.46
  gates[i][side]={pane,piece(V(.18,.12,4.96),amber,Enum.Material.Neon)}
 end
end
-- Standing commuters use the aisle. They never reserve passenger seats or collide with players.
local colors={"cb8d50","6499aa","e5daca","a05770","608075"}
local function passenger(side)
 local a={side=side,parts={}}
 local function add(x,y,z,w,h,d,c,lit)
  local p=piece(V(w,h,d),c,lit and Enum.Material.Neon)
  table.insert(a.parts,{p,F(x,y,z)})
  return p
 end
 a.coat=add(0,2.52,0,1.52,1.83,.91,white)
 add(0,2.3,.57,1.1,1.41,.4,"283346")
 add(0,3.98,0,1.42,1.24,1.31,"354754").Shape=Enum.PartType.Ball
 add(0,4,-.54,1.18,.38,.32,ink)
 add(0,4,-.71,.83,.09,.04,ice,true)
 a.limbs={}
 for _,k in {-1,1} do
  a.limbs[k]={piece(V(.46,1.64,.52),"32495b"),piece(V(.38,1.47,.44),"5a6671")}
 end
 return a
end
local function pose(a,cf,moving,phase,index)
 if a.index~=index then
  a.index=index
  a.coat.Color=C(colors[1+(index+a.side)%#colors])
 end
 local stride=math.sin(phase*9+a.side)*moving
 cf=cf*F(0,.1*math.abs(stride),0)
 for _,r in a.parts do r[1].CFrame=cf*r[2] end
 for k,p in a.limbs do
  p[1].CFrame=cf*F(k*.37,1.66,0)*A(k*stride*.48,0,0)*F(0,-.8,0)
  p[2].CFrame=cf*F(k*.92,3.14,0)*A(-k*stride*.37,0,k*.08)*F(0,-.7,0)
 end
end
local function commute(a,platform,progress,inbound,t,index)
 local sign=a.side
 local u=math.clamp(progress,0,1)
 local angle=inbound and 1.57-math.pi*math.clamp((t%T.period-22)/2,0,1) or -1.57
 local x=1.95+17*u
 local z=sign*(2+(inbound and 4 or 8)*math.max(0,(u-.6)/.4))
 local motion=math.clamp(math.min(u,1-u)*12,0,1)
 pose(a,platform*F(x,0,z)*A(0,angle,0),motion,t,index)
end
for j,b in boards do
 b.platform=T.frame(j-1)
 b.guests={passenger(-1),passenger(1)}
end
for id=1,count do
 local doors={}
 local body=id==1 and car or line:WaitForChild("Meridian "..id)
 while not body.PrimaryPart do task.wait() end
 local placards={}
 trains[id]={body=body,doors=doors,ramp=piece(V(3.1,.16,9.78),"586573",Enum.Material.DiamondPlate),guests={passenger(-1),passenger(1)},placards=placards}
 for _,side in {-1,1} do
  local glass=piece(V(.16,7.23,4.96),"436575",Enum.Material.Glass)
  glass.Transparency=.46
  doors[side]={glass, piece(V(.24,7.23,.14),amber,Enum.Material.Neon),piece(V(3.1,.04,.14),ice,Enum.Material.Neon)}
  local panel=piece(V(9.4,1.42,.15),ink)
  local gui=Instance.new("SurfaceGui",panel)
  gui.Face=side<0 and Enum.NormalId.Back or Enum.NormalId.Front
  gui.CanvasSize=Vector2.new(900,136) gui.LightInfluence=.1 gui.MaxDistance=85
  local status=text(gui,18,4,864,71,42,ice)
  rect(gui,52,93,796,3,"466877")
  local dots={}
  for k=1,stationCount do
   local x=52+(k-1)*796/(stationCount-1)
   dots[k]=rect(gui,x-8,86,16,16,white,8)
   text(gui,x-40,103,80,27,19,white).Text="0"..k
  end
  placards[side]={panel=panel,status=status,dots=dots}
 end
end
local screen=Instance.new("ScreenGui",me:WaitForChild("PlayerGui"))
screen.ResetOnSpawn=false
local key=text(screen,0,0,330,38,16,white)
key.AnchorPoint=Vector2.new(.5,.5) key.Position=UDim2.fromScale(.5,.78)
key.BackgroundColor3=C(ink) key.BackgroundTransparency=.15 key.Visible=false
local nearest,nearestId
input.InputBegan:Connect(function(k,used)
 if not used and k.KeyCode==Enum.KeyCode.F and nearest then seats:FireServer(nearest,nearestId) end
end)
local wasSeat
run:BindToRenderStep("Meridian",Enum.RenderPriority.Camera.Value-3,function()
 local t=workspace:GetServerTimeNow()-epoch
 local i,s,_,open,progress=T.travel(t,1,legacy)
 local stop=T.dwell-1.1
 local step=math.floor(t/T.period)
 local boarding=s>=1.1 and s<stop
 local camera=workspace.CurrentCamera
 for id,train in trains do
  local j,_,u=T.travel(t,id,legacy)
  local cf=T.trainFrame(u)
  train.cf=cf
  train.body:PivotTo(cf*F(0,-.47,0))
  local at=s<stop and j or j%stationCount+1
  for side,sign in train.placards do
   sign.panel.CFrame=cf*F(0,7.18,side*18.7)
   if train.stop~=at or train.arrived~=(s<stop) then
    sign.status.Text=string.format("T1.%02d   /   %s   %s",id,s<stop and "NOW" or "NEXT",T.stations[at])
    for n,dot in sign.dots do dot.BackgroundColor3=C(n==at and amber or ice) end
   end
  end
  train.stop=at train.arrived=s<stop
  local hinge=cf*F(5.43,.09,0)*A(0,0,(1-open)*math.pi*.5)*F(1.55,0,0)
  train.ramp.CFrame=hinge
  for side,row in train.doors do
   row[1].CFrame=cf*F(5.58,3.8,side*(2.5+5*open))
   row[2].CFrame=cf*F(5.45,3.8,side*(.08+5*open))
   row[3].CFrame=hinge*F(0,.1,side*4.74)
  end
  -- Arriving passengers leave first, then the pair waiting on the platform boards.
  local ridingOut=s<5.5
  for _,a in train.guests do
   local delay=a.side*.24
   local walk=ridingOut and (s-1.4-delay)/3.3 or 1-(s-6.1-delay)/3.3
   commute(a,cf,walk,not ridingOut,t,step-2*j+(ridingOut and 0 or 1))
  end
 end
 for j,b in boards do
  local here=not legacy or i==j
  for side,parts in gates[j] do
   local z=side*(2.5+(here and open or 0)*5.5)
   parts[1].CFrame=b.platform*F(8.54,2.1,z)
   parts[2].CFrame=b.platform*F(8.54,4.25,z)
  end
  for _,a in b.guests do
   local wait=here and s<5.5
   local walk=wait and 1 or math.clamp((s-12)/5,0,1)
   local angle=wait and 1.57 or -1.57+math.pi*math.clamp((s-8)/4,0,1)
   local position=b.platform*F(18.95,0,a.side*(10-4*walk))*A(0,angle,0)
   pose(a,position,math.clamp(math.min(walk,1-walk)*8,0,1),t,step-2*j+(wait and 1 or 0))
  end
  local transit=here and s<T.dwell
  b.train.Position=UDim2.fromOffset(190+math.floor(492*(transit and 1 or progress)),83)
  b.state.Text=boarding and here and "BOARD NOW" or transit and (s<1.1 and "OPENING" or "CLOSING") or "NEXT TRAIN"
  local eta=transit and (boarding and stop-s or s<1.1 and 1.1-s or T.dwell-s) or T.period-s
  b.eta.Text=string.format("00:%02d",math.ceil(eta))
 end
 for _,pl in players:GetPlayers() do
  local char=pl.Character
  local offset=char and char:GetAttribute("TransitOffset")
  local root=offset and char:FindFirstChild("HumanoidRootPart")
  local train=char and trains[char:GetAttribute("TransitTrain") or 0]
  if root and root.Anchored and train then root.CFrame=train.cf*offset end
 end
 nearest=nil nearestId=nil key.Visible=false
 local char=me.Character
 local root=char and char:FindFirstChild("HumanoidRootPart")
 if not root or camera.CameraType==Enum.CameraType.Scriptable then return end
 local seated=char:GetAttribute("TransitSeat")
 local riding=char:GetAttribute("TransitTrain")
 for id,train in trains do
  if riding and riding~=id then continue end
  local cf=train.cf
  local v=cf:PointToObjectSpace(root.Position)
  if math.abs(v.X)>5.9 or v.Y<0 or v.Y>8 or math.abs(v.Z)>19 then continue end
  if seated and seated~=wasSeat then camera.CFrame=cf*T.seat(seated)*F(0,1.5,0) end
  wasSeat=seated
  local distance=5.8
  for n=1,8 do
   local d=(v-T.seat(n).Position).Magnitude
   if d<distance then nearest=n distance=d end
  end
  local at=T.travel(t,id,legacy)
  nearest=seated or nearest nearestId=id
  key.Visible=true
  key.Text=seated and "F     /     Stand up" or nearest and "F     /     Sit by the window" or boarding and "T1     /     Exit at "..T.stations[at] or "T1     /     Next   "..T.stations[at%stationCount+1]
  return
 end
 wasSeat=nil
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
