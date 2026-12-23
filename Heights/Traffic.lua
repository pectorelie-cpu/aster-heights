local V,F,A,C=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromHex
local run=game:GetService("RunService")
local base=V(0,1600,0)
local black,steel,bone,red,ice,amber="172531","516377","d4cbb7","a44429","84deff","ffb468"
local ships={} local beacons={}
local sky=Instance.new("Folder",workspace) sky.Name="Local sky"
local rng=Random.new(576)
local function vessel(kind,index)
 local model=Instance.new("Model") model.Name=kind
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
 if kind=="Patrol" or kind=="Runner" then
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
  end
 end
 model:ScaleTo(kind=="Interceptor" and 1.22 or 1)
 model.Parent=sky
 return model
end
local routes={
 {"Runner",151,93,105,22},{"Patrol",151,93,105,-16},
 {"Freighter",200,77,12,0},{"Interceptor",173,39,-36,64},{"Interceptor",184,49,-36,86},
 {"Liner",239,91,16,-75},{"Tug",157,61,10,-127},{"Liner",-178,123,-16,48},
 {"Freighter",-281,111,12,175},{"Interceptor",-88,138,46,-114},{"Tug",-109,150,-14,12},
 {"Interceptor",-101,162,46,-136},{"Freighter",339,144,-9,-140},{"Tug",131,28,9,72}}
for i,r in ipairs(routes) do ships[i]=vessel(r[1],i) end
task.spawn(function()
 local mix=require(script.Parent:WaitForChild("Acoustics"))
 for i,ship in ships do
  local kind=routes[i][1]
  mix.voice(ship.PrimaryPart,"air",kind=="Patrol" and .26 or .155,kind=="Runner" and 1.44 or .47+i%4*.12,nil,169)
 end
end)
for i=1,1280 do
 local v=V(rng:NextNumber(-1,1),rng:NextNumber(-.44,1),rng:NextNumber(-1,1)).Unit
 local p=Instance.new("Part")
 local d=.4+rng:NextNumber()^6*2.25
 p.Size=V(d,d,d) p.Position=base+v*1130 p.Color=C(i%8==0 and amber or i%3==0 and ice or "cacfd8")
 p.Anchored=true p.CanCollide=false p.CanQuery=false p.CanTouch=false p.CastShadow=false p.Material=Enum.Material.Neon p.Parent=sky
end
local center=base+V(14,21,32)
local rings={} local sat,satB,board
local campus=workspace:WaitForChild("Aster Hotel")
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
local function path(r,t)
 -- The inner traffic lanes curve around the hotel in the clear gap between towers.
 local speed=r[4]
 local function position(time)
  if r[1]=="Runner" or r[1]=="Patrol" then
   local a=(time*speed+r[5])/122
   return base+V(105*math.sin(a),102+9*math.sin(3*a),19+151*math.cos(a))
  end
  if math.abs(r[2])>230 then
   local x=(time*speed+r[5]+640)%1280-640
   return base+V(x,math.max(132,r[3])+9*math.sin(x*.006),math.sign(r[2])*(365+math.abs(r[2])*.19))
  end
  local a=(time*speed+r[5])/158
  local radius=109+(r[3]%7)*1.6
  return base+V(radius*math.sin(a),r[3]+1.7*math.sin(2*a),26+math.sign(r[2])*(118+math.abs(r[2])*.235)*math.cos(a))
 end
 local pos=position(t)
 return F(pos,position(t+.05))*A(0,0,-.12*math.sign(speed))
end
run.RenderStepped:Connect(function(dt)
 local t=workspace:GetServerTimeNow()%100000
 for k,a in beacons do a.Transparency=math.sin(t*23)*k>0 and 0 or .76 end
 local eye=workspace.CurrentCamera.CFrame.Position
 local nearest,dist=1,1e9
 for i,r in ipairs(routes) do
  local cf=path(r,t)
  ships[i]:PivotTo(cf)
  local d=(cf.Position-(base+V(45,16,13))).Magnitude
  if cf.Z<0 and d<dist then nearest=i dist=d end
 end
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
end)
return function()
 local t=workspace:GetServerTimeNow()%100000
 local best,dist
 for i,r in ipairs(routes) do
  local cf=path(r,t)
  if not dist or math.abs(cf.X)<dist then best=i dist=math.abs(cf.X) end
 end
 return ships[best],routes[best][1]
end
