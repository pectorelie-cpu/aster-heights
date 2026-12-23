local V,F,A,C=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromHex
local run=game:GetService("RunService")
local base=V(0,1600,0)
local black,steel,bone,red,ice,amber="172531","516377","d4cbb7","a44429","84deff","ffb468"
local ships={} local beacons={}
local server=run:IsServer()
local sky=server and Instance.new("Folder") or workspace:WaitForChild("Air traffic")
local serial=0
local function clock()return workspace:GetServerTimeNow()-sky:GetAttribute("Epoch") end
if server then
 sky.Name="Air traffic" sky:SetAttribute("Epoch",workspace:GetServerTimeNow())
end
local function vessel(kind,index)
 serial+=1
 if not server then
  local m=sky:WaitForChild("AX"..serial)
  if kind=="Patrol" then for _,s in {-1,1} do beacons[s]=m:WaitForChild("Beacon"..s) end end
  while not m.PrimaryPart do task.wait() end
  return m
 end
 local model=Instance.new("Model") model.Name="AX"..serial
 model:SetAttribute("Type",kind)
 model.ModelStreamingMode=Enum.ModelStreamingMode.Persistent
 local function shape(x,y,z,w,h,d,c,style,ry,rz)
  local p=Instance.new(style=="fin" and "WedgePart" or "Part")
  p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false p.CastShadow=false
  p.Color=C(c) p.Size=V(w,h,d) p.Material=style=="light" and Enum.Material.Neon or Enum.Material.Metal
  p.CFrame=F(x,y,z)*A(0,ry or 0,rz or 0)
  if style=="tank" then p.Shape=Enum.PartType.Cylinder p.Size=V(d,h,w) p.CFrame*=A(0,math.pi/2,0) end
  p.Parent=model return p
 end
 model.PrimaryPart=shape(0,0,0,2.4,1.9,8,black)
 local accent=index%2==1 and amber or ice
 local function engine(x,y,z,r)
  shape(x,y,z,r,r,r*2.7,steel,"tank")
  shape(x,y,z+r,r*1.1,r*1.1,r*.48,black,"tank")
  shape(x,y,z+r*1.36,r*.76,r*.76,.16,accent,"light")
 end
 if kind=="Drone" then
  shape(0,.35,-.67,1.58,.65,1.74,steel)
  shape(0,.35,-1.55,1.24,.26,.12,accent,"light")
  shape(0,-.07,0,3.54,.18,.45,bone)
  for _,s in {-1,1} do
   shape(s*1.57,.04,0,.7,.52,1.84,black)
   shape(s*1.57,.08,.94,.46,.23,.12,accent,"light")
   shape(s*1.57,-.26,0,.58,.11,1.1,accent,"light")
   shape(s*.54,-.54,.1,.18,.36,1.42,steel)
  end
  model.PrimaryPart.Size=V(1.38,.93,2.4)
 elseif kind=="Patrol" or kind=="Runner" then
  local patrol=kind=="Patrol"
  local paint=patrol and bone or "a83729"
  shape(0,0,-3,3.8,2,9,paint,"fin")
  shape(0,1.2,-1,2.52,1.7,4.87,"1b3341","fin")
  for _,s in {-1,1} do
   shape(3.2*s,0,1.5,4.7,.64,3,paint,nil,s*.52)
   shape(4.3*s,.52,3,.27,2.4,2.2,black,"fin",0,-s*.43)
   engine(s*1.65,0,3.45,1.63)
   if patrol then
    beacons[s]=shape(s*.71,2.07,.38,1.3,.54,.85,s<0 and "ff2e45" or "278aff","light")
    beacons[s].Name="Beacon"..s
   end
  end
 elseif kind=="Freighter" then
  shape(0,.1,0,5,4,36,black)
  shape(0,3,-14,8,4,7,bone,"fin")
  shape(0,4.7,-13,7.8,.51,1.6,ice,"light")
  for _,s in {-1,1} do
   for i=-2,2 do
    local z=i*5
    shape(s*4.8,0,z,6,6,4.56,({red,"bc843c","39556a"})[(i+2+index)%3+1])
    for n=-1,1 do shape(7.84*s,0,z+n*1.34,.17,5,.3,steel) end
   end
   shape(s*4,0,14,9,7,3,steel)
   for _,y in {-1.84,1.84} do engine(s*4.5,y,16,2.74) end
   shape(s*7.68,3.2,12,.56,.45,.5,red,"light")
  end
 elseif kind=="Interceptor" then
  shape(0,.05,-4.5,2.7,1.75,8,bone,"fin")
  shape(0,1.02,-2.33,1.66,1.34,4,"385769","fin")
  for _,s in {-1,1} do
   shape(4.23*s,0,1,7.8,.54,3.62,steel,nil,s*.59,s*.14)
   shape(6.7*s,1.42,3,.49,2.9,3.7,red,"fin",0,-s*.44)
   shape(6.81*s,2.66,4.3,.26,.23,.49,accent,"light")
   engine(s*1.55,0,2.4,1.46)
  end
 elseif kind=="Liner" then
  shape(0,.2,0,6.6,5.2,28,bone,"tank")
  shape(0,.3,-14,4.45,3.15,5,steel,"fin")
  shape(0,1,-14,4,.34,1,ice,"light")
  for _,s in {-1,1} do
   shape(s*4.2,-1,6,6,.47,8,red,nil,.28*s)
   for n=1,13 do shape(s*3.23,.56,n*1.85-13,.17,.5,1.05,amber,"light") end
   engine(s*5.2,-.55,9,2.3)
  end
 else
  shape(0,2,-3,4,3.1,4,steel)
  shape(0,2.5,-5.1,3.8,.67,.26,ice,"light")
  for _,s in {-1,1} do
   shape(s*3,0,0,4,.52,3,bone)
   shape(s*4,0,-1,2.66,2.66,10,red,"tank")
   engine(s*4,0,4,2.22)
   if kind=="Courier" then
    shape(s*3,-1.21,.2,.39,1.31,1,steel)
    shape(s*3,-1.86,.2,.65,.25,5,black)
    shape(s*3,-1.36,-.37,.78,.26,.19,amber,"light")
   end
  end
 end
 model:ScaleTo(kind=="Interceptor" and 1.22 or kind=="Courier" and .67 or 1)
 -- Only the root moves over the network, even on the large freighters.
 for _,p in model:GetChildren() do
  if p~=model.PrimaryPart then
   local joint=Instance.new("WeldConstraint")
   joint.Part0=model.PrimaryPart joint.Part1=p joint.Parent=p
   p.Anchored=false p.Massless=true
  end
 end
 model.Parent=sky
 return model
end
local routes={
 {"Runner",151,93,105,22},{"Patrol",151,93,105,-16},
 {"Freighter",291,232,12,0},{"Interceptor",173,52,-36,64},{"Interceptor",184,76,-36,86},
 {"Liner",239,174,16,-75},{"Tug",157,28,10,-127},{"Liner",-178,134,-16,48},
 {"Freighter",-281,201,12,175},{"Interceptor",-88,162,46,-114},{"Tug",-109,187,-14,12},
 {"Interceptor",-88,162,46,-194},{"Freighter",339,263,-9,-140},{"Tug",157,28,10,233}}
for i,r in ipairs(routes) do ships[i]=vessel(r[1],i) end
if not server then task.spawn(function()
 local mix=require(script.Parent:WaitForChild("Acoustics"))
 for i,ship in ships do
  local kind=routes[i][1]
  mix.voice(ship.PrimaryPart,"air",kind=="Patrol" and .26 or .155,kind=="Runner" and 1.44 or .47+i%4*.12,nil,169)
 end
end) end
-- Locate the highest wide slab of each editable tower; avoid the central aerial.
local map=workspace:GetAttribute("AsterMap") and workspace:WaitForChild("Map") or workspace
local roofs={}
if server then
local skyline=map:WaitForChild("Aster Valley")
for _,tower in skyline:GetChildren() do
 local id=tonumber(tower.Name:match("^Tower (%d+)$"))
 if not id then continue end
 local roof
 for _,a in tower:GetChildren() do
  if a:IsA("BasePart") and a.Size.X>20 and (not roof or a.Position.Y+a.Size.Y*.5>roof.Position.Y+roof.Size.Y*.5) then roof=a end
 end
 if roof then
  local surface=roof.Position+V(0,roof.Size.Y*.5,0)
  roofs[id]={center=surface,size=roof.Size,
   pad=surface+V(.23*roof.Size.X,.72,-.2*roof.Size.Z),
   landing=surface+V(-.16*roof.Size.X,1.33,-.21*roof.Size.Z)}
  sky:SetAttribute("Roof"..id,surface)
  sky:SetAttribute("Extent"..id,roof.Size)
 end
end
else
 for id=1,15 do
  local surface=sky:GetAttribute("Roof"..id)
  local size=sky:GetAttribute("Extent"..id)
  if surface and size then
   roofs[id]={center=surface,size=size,pad=surface+V(.23*size.X,.72,-.2*size.Z),landing=surface+V(-.16*size.X,1.33,-.21*size.Z)}
  end
 end
end
local deliveries={}
for lane,ids in {{1,2,7,6,3},{8,9,10,13,12},{4,5,15,14,11}} do
 local pads={}
 for _,id in ids do if roofs[id] then table.insert(pads,roofs[id].landing) end end
 if #pads>=2 then
  local craft=vessel("Courier",lane)
  table.insert(deliveries,{model=craft,pads=pads,lane=lane})
 end
end
local drones={}
local function dispatch(roof,sector)
 local id=#drones+1
 drones[id]={model=vessel("Drone",id),roof=roof,sector=sector}
end
for i=1,15 do if roofs[i] then dispatch(roofs[i]) end end
for i=1,9 do dispatch() end
for _,z in {-256,-60,136} do for s=-1,1,2 do dispatch(nil,{z=z,side=s}) end end
local function ease(x)
 x=math.clamp(x,0,1)
 return x*x*(3-2*x)
end
local function deliveryPose(route,t)
 -- Staggered vertical lanes keep the shuttles clear of masts and each other.
 local cycle=t/32+route.lane*.37
 local i=math.floor(cycle)%#route.pads+1
 local phase=(cycle%1)*32
 local a,b=route.pads[i],route.pads[i%#route.pads+1]
 local altitude=1812+route.lane*16
 local lift=ease((phase-5)/7)
 local cross=ease((phase-12)/13)
 local lower=ease((phase-25)/7)
 local delta=b-a
 local pos=a+delta*cross
 local y=a.Y+(altitude-a.Y)*lift+(b.Y-altitude)*lower
 local yaw=math.atan2(-delta.X,-delta.Z)*ease((phase-9)/3)*(1-ease((phase-25)/3))
 return F(pos.X,y,pos.Z)*A(0,yaw,0)*A(-.11*math.sin(math.pi*cross),0,0)
end
local function dronePose(d,i,t)
 local u=t+i*13.19
 local origin,heading
 if d.roof then
  local roof=d.roof
  -- Inspect the facade on a rounded rectangular path, then return to the pad.
  local phase=u%42
  local up=ease((phase-5)/3)*(1-ease((phase-39)/3))
  local out=ease((phase-8)/4)*(1-ease((phase-35)/4))
  local a=ease((phase-12)/23)*math.pi*2
  local s,c=math.sin(a),math.cos(a)
  local scale=(s^6+c^6)^(-1/6)
  local rim=V((roof.size.X*.64+5)*s*scale,0,-(roof.size.Z*.67+7)*c*scale)
  local travel=roof.center+rim-roof.pad
  local sweep=math.clamp(roof.center.Y-1690,15,46)
  local alt=13*up-sweep*math.sin(a*.5)^2
  origin=roof.pad+V(travel.X*out,alt,travel.Z*out)
  heading=a
 elseif d.sector then
  local a=u*.23 local side=d.sector.side
  origin=V(-315+11*math.sin(a),1730+side*7+3*math.sin(2*a),d.sector.z+side*46*math.cos(a))
  heading=math.atan2(-11*math.cos(a),side*46*math.sin(a))
 else
  local a=u*(.14+i%4*.024)
  local r=30+6*(i%5)
  origin=base+V(18+r*math.sin(a),52+(i%9)*5+2.3*math.cos(a*2),-66+20*math.cos(a))
  heading=math.atan2(-r*math.cos(a),20*math.sin(a))
 end
 return F(origin)*A(0,heading,0)
end
local center=base+V(14,21,32)
local rings={} local sat,satB,board
local campus=map:WaitForChild("Aster Hotel")
local function register(p)
 if p.Name=="OrbitBand" then
  table.insert(rings,{p,p:GetAttribute("Tilt") or 0,p.CFrame-center})
 elseif p.Name=="Satellite" then sat=p
 elseif p.Name=="SatelliteB" then satB=p
 elseif p.Name=="TrafficBoard" then board=p end
end
campus.DescendantAdded:Connect(register)
for _,p in campus:GetDescendants() do register(p) end
local f=0 local nextBoard=0
local elapsed=0
local function path(r,t)
 -- The inner traffic lanes curve around the hotel in the clear gap between towers.
 local speed=r[4]
 -- Above the western rail loop, the sky lane rises past the returning trains.
 local function lane(x,y,z)return base+V(x,y+134*ease((40-x)/138),z) end
 local function position(time)
  if r[1]=="Runner" or r[1]=="Patrol" then
   local a=(time*speed+r[5])/122
   return lane(105*math.sin(a),105+3*math.sin(3*a),19+151*math.cos(a))
  end
  if math.abs(r[2])>230 then
   local a=(time*speed+r[5])/475
   return base+V(529*math.sin(a),r[3]+3*math.sin(3*a),math.sign(r[2])*427*math.cos(a))
  end
  local a=(time*speed+r[5])/158
  local radius=109+(r[3]%7)*1.6
  return lane(radius*math.sin(a),r[3]+1.7*math.sin(2*a),26+math.sign(r[2])*(118+math.abs(r[2])*.235)*math.cos(a))
 end
 local pos=position(t)
 return F(pos,position(t+.05))*A(0,0,-.12*math.sign(speed))
end
local function place(model,pose)
 -- Before the fleet enters Workspace, constraints are inactive. Move the entire hull once.
 if server and not sky.Parent then model:PivotTo(pose) else model.PrimaryPart.CFrame=pose end
end
local function render(dt)
 local t=clock()
 for k,a in beacons do a.Transparency=math.sin(t*23)*k>0 and 0 or .76 end
 local eye=server and base or workspace.CurrentCamera.CFrame.Position
 elapsed+=dt
 for _,r in deliveries do place(r.model,deliveryPose(r,t)) end
 for i,d in drones do
  if server or not d.nextTick or elapsed>=d.nextTick then
   local pose=dronePose(d,i,t)
   place(d.model,pose)
   local dist=(pose.Position-eye).Magnitude
   d.nextTick=elapsed+(dist>800 and .18 or dist>320 and .05 or 0)
  end
 end
 local nearest,dist=1,1e9
 for i,r in ipairs(routes) do
  local cf=path(r,t)
  place(ships[i],cf)
  local d=(cf.Position-(base+V(45,16,13))).Magnitude
  if cf.Z<0 and d<dist then nearest=i dist=d end
 end
 if server then return end
 if board and t>nextBoard then
  nextBoard=t+.6
  board.Text=string.upper(routes[nearest][1]).."   /   AX-"..(400+nearest).."    •    "..math.round(dist).." STUDS"
 end
 f+=dt
 if (eye-center).Magnitude<130 and f>1/40 then
  f=0
  local cf=F(center)
  for _,r in ipairs(rings) do
   r[1].CFrame=cf*A(0,t*(.12+r[2]*.085),0)*r[3]
  end
  if sat then sat.CFrame=cf*A(0,t*.14635,0)*A(.31,0,.38)*A(0,t*.49,0)*F(0,0,5) end
  if satB then satB.CFrame=cf*A(0,t*.0605,0)*A(-.7,0,.46)*A(0,-t*.31,0)*F(0,0,6.4) end
 end
end
if server then
 render(0)
 sky.Parent=workspace
 local budget=0
 run.Heartbeat:Connect(function(dt)
  budget+=dt
  if budget<.125 then return end
  render(budget) budget=0
 end)
 return true
end
-- Smooth the server-owned anchored roots to the shared route clock between snapshots.
run.RenderStepped:Connect(render)
return function()
 local t=clock()
 local best,dist
 for i,r in ipairs(routes) do
  local cf=path(r,t)
  if not dist or math.abs(cf.X)<dist then best=i dist=math.abs(cf.X) end
 end
 return ships[best],routes[best][1]
end
