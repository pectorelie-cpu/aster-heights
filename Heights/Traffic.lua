local V,F,A,C=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromHex
local run=game:GetService("RunService")
local base=V(0,1600,0)
local black,steel,bone,red,ice,amber="172531","516377","d4cbb7","a44429","84deff","ffb468"
local ships={} local beacons={} local beaconState={} local roverRigs={} local engineGlows={} local navStrobes={} local chassisWelds={} local chassisMap={}
local function getChassis(model)
 local ch=chassisMap[model]
 if ch and ch.Parent then return ch end
 ch=model:FindFirstChild("Chassis")
 if ch then
  ch.Anchored=true
  chassisMap[model]=ch
  local cw=ch:FindFirstChild("ChassisWeld")
  if cw then cw.Enabled=false chassisWelds[model]=cw end
 end
 return ch
end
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
  getChassis(m)
  if kind=="Rover" then
   local wheels={}
   for w=1,6 do
    local wp=m:FindFirstChild("Wheel"..w)
    local wj=wp and wp:FindFirstChild("Weld")
    if wj then table.insert(wheels,{weld=wj,baseC0=wj.C0 or F()}) end
   end
   local ant=m:FindFirstChild("Antenna")
   local aw=ant and ant:FindFirstChild("Weld")
   roverRigs[m]={wheels=wheels,antWeld=aw,antC0=(aw and aw.C0) or F(),beacon=m:FindFirstChild("Beacon"),spin=0}
  end
  return m
 end
 local model=Instance.new("Model") model.Name="AX"..serial
 model:SetAttribute("Type",kind)
 model.ModelStreamingMode=Enum.ModelStreamingMode.Persistent
 local function shape(x,y,z,w,h,d,c,style,ry,rz,rx)
  local p=Instance.new((style=="fin" or style=="visor") and "WedgePart" or "Part")
  p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false p.CastShadow=false
  p.Color=C(c) p.Size=V(w,h,d)
  if style=="light" then p.Material=Enum.Material.Neon
  elseif style=="visor" then p.Material=Enum.Material.Glass p.Reflectance=.35 p.Transparency=.14
  else p.Material=Enum.Material.Metal end
  p.CFrame=F(x,y,z)*A(rx or 0,ry or 0,rz or 0)
  if style=="tank" then p.Shape=Enum.PartType.Cylinder p.Size=V(d,h,w) p.CFrame*=A(0,math.pi/2,0) end
  p.Parent=model return p
 end
 local root=shape(0,0,0,2.4,1.9,8,black)
 root.Name="Root" root.Transparency=1
 model.PrimaryPart=root
 local chassis=Instance.new("Part")
 chassis.Name="Chassis" chassis.Size=V(1,1,1) chassis.CFrame=F(0,0,0)
 chassis.Transparency=1 chassis.Anchored=true chassis.Massless=true
 chassis.CanCollide=false chassis.CanTouch=false chassis.CanQuery=false chassis.CastShadow=false
 chassis.Parent=model
 chassisMap[model]=chassis
 local cw=Instance.new("Weld")
 cw.Name="ChassisWeld" cw.Part0=root cw.Part1=chassis cw.C0=F() cw.C1=F() cw.Enabled=false
 cw.Parent=chassis
 chassisWelds[model]=cw
 local articulated={}
 local accent=index%2==1 and amber or ice
 local function engine(x,y,z,r)
  shape(x,y,z,r,r,r*2.7,steel,"tank")
  shape(x,y,z+r,r*1.1,r*1.1,r*.48,black,"tank")
  local g=shape(x,y,z+r*1.36,r*.76,r*.76,.16,accent,"light")
  g.Name="EngineGlow"
 end
 if kind=="Rover" then
  local paint=index%2==0 and red or "bc843c"
  root.Size=V(3.2,1.1,5.6)
  -- Sculpted armored lower belly pan with angled front skid & rear diffuser.
  shape(0,-.16,0,2.25,.42,4.9,black)
  shape(0,-.06,-2.68,2.0,.34,.68,steel,"fin",0,0,math.pi)
  shape(0,-.06,2.66,2.05,.34,.68,steel,"fin",math.pi,0,math.pi)
  -- Sloped pressurized forward cab, curved glass canopy visor & front lightbar.
  shape(0,.36,-.05,2.55,.56,4.55,bone)
  shape(0,.92,-.68,2.42,.72,2.45,bone)
  shape(0,.68,-2.32,2.34,.66,1.05,bone,"fin")
  shape(0,1.38,-.45,2.16,.24,2.15,steel)
  shape(0,1.12,-1.78,2.26,.68,1.12,"1b3341","visor")
  shape(0,.56,-2.86,1.92,.14,.12,ice,"light")
  -- Rear pressurized cargo/battery module, radiator vents, tank & tail lightbar.
  shape(0,.94,1.48,2.48,.96,1.78,paint)
  shape(0,1.50,1.45,2.24,.22,1.62,steel)
  shape(0,.72,2.46,2.16,.16,.12,red,"light")
  shape(0,1.90,1.44,.58,.58,1.24,bone,"tank")
  -- Glowing amber roof beacon & articulated whip antenna.
  local bcn=shape(0,1.64,-.15,.48,.28,.48,amber,"light") bcn.Name="Beacon"
  local ant=shape(.92,2.66,2.08,.09,2.1,.09,steel) ant.Name="Antenna"
  local aw=Instance.new("Weld") aw.Name="Weld" aw.Part0=chassis aw.Part1=ant
  aw.C0=F(.92,1.61,2.08) aw.C1=F(0,-1.05,0) aw.Parent=ant
  ant.Anchored=false ant.Massless=true articulated[ant]=true
  local wi=0
  for _,s in {-1,1} do
   -- Roof spotlight, nose corner lamp, side radiator louver & dual rear thruster stub.
   shape(s*.58,1.54,-1.48,.38,.18,.14,"fff1d2","light")
   shape(s*1.04,.32,-2.86,.34,.18,.12,amber,"light")
   shape(s*1.27,.96,1.46,.12,.56,1.24,black)
   shape(s*.68,.26,2.68,.38,.38,.62,steel,"tank")
   shape(s*.68,.26,2.98,.24,.24,.10,ice,"light")
   for _,wz in {-1.85,0,1.85} do
    -- Flared wheel fender arch & angled suspension wishbone strut.
    shape(s*1.72,.30,wz,.94,.12,1.18,bone)
    shape(s*1.49,-.355,wz,.88,.15,.28,steel,nil,0,-s*.488)
    wi+=1
    local tire=Instance.new("Part")
    tire.Name="Wheel"..wi tire.Shape=Enum.PartType.Cylinder
    tire.Size=V(.68,1.35,1.35) tire.CFrame=F(s*1.86,-.55,wz)
    tire.Color=C(black) tire.Material=Enum.Material.Metal
    tire.Anchored=false tire.Massless=true tire.CanCollide=false tire.CanTouch=false tire.CanQuery=false tire.CastShadow=false
    tire.Parent=model
    local wj=Instance.new("Weld") wj.Name="Weld" wj.Part0=chassis wj.Part1=tire
    wj.C0=F(s*1.86,-.55,wz) wj.C1=F() wj.Parent=tire
    articulated[tire]=true
    local rim=Instance.new("Part")
    rim.Name="Rim"..wi rim.Shape=Enum.PartType.Cylinder
    rim.Size=V(.71,.88,.88) rim.CFrame=F(s*1.88,-.55,wz)
    rim.Color=C(steel) rim.Material=Enum.Material.Metal
    rim.Anchored=false rim.Massless=true rim.CanCollide=false rim.CanTouch=false rim.CanQuery=false rim.CastShadow=false
    rim.Parent=model
    local rj=Instance.new("WeldConstraint") rj.Part0=tire rj.Part1=rim rj.Parent=rim
    articulated[rim]=true
    local hub=Instance.new("Part")
    hub.Name="Hub"..wi
    hub.Size=V(.74,.20,.72) hub.CFrame=F(s*1.90,-.55,wz)
    hub.Color=C(paint) hub.Material=Enum.Material.Metal
    hub.Anchored=false hub.Massless=true hub.CanCollide=false hub.CanTouch=false hub.CanQuery=false hub.CastShadow=false
    hub.Parent=model
    local hj=Instance.new("WeldConstraint") hj.Part0=tire hj.Part1=hub hj.Parent=hub
    articulated[hub]=true
   end
  end
 elseif kind=="Drone" then
  local core=shape(0,0,0,1.38,.93,2.4,black) core.Name="HullCore"
  shape(0,.35,-.67,1.58,.65,1.74,steel)
  shape(0,.35,-1.55,1.24,.26,.12,accent,"light")
  shape(0,-.07,0,3.54,.18,.45,bone)
  for _,s in {-1,1} do
   shape(s*1.57,.04,0,.7,.52,1.84,black)
   shape(s*1.57,.08,.94,.46,.23,.12,accent,"light")
   shape(s*1.57,-.26,0,.58,.11,1.1,accent,"light")
   shape(s*.54,-.54,.1,.18,.36,1.42,steel)
  end
  root.Size=V(1.38,.93,2.4)
 elseif kind=="Patrol" or kind=="Runner" then
  local core=shape(0,0,0,2.4,1.9,8,black) core.Name="HullCore"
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
  local core=shape(0,0,0,2.4,1.9,8,black) core.Name="HullCore"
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
   local st=shape(s*7.68,3.2,12,.56,.45,.5,red,"light")
   st.Name="NavStrobe" st:SetAttribute("StrobeSide",s)
  end
 elseif kind=="Interceptor" then
  local core=shape(0,0,0,2.4,1.9,8,black) core.Name="HullCore"
  shape(0,.05,-4.5,2.7,1.75,8,bone,"fin")
  shape(0,1.02,-2.33,1.66,1.34,4,"385769","fin")
  for _,s in {-1,1} do
   shape(4.23*s,0,1,7.8,.54,3.62,steel,nil,s*.59,s*.14)
   shape(6.7*s,1.42,3,.49,2.9,3.7,red,"fin",0,-s*.44)
   local st=shape(6.81*s,2.66,4.3,.26,.23,.49,accent,"light")
   st.Name="NavStrobe" st:SetAttribute("StrobeSide",s)
   engine(s*1.55,0,2.4,1.46)
  end
 elseif kind=="Liner" then
  local core=shape(0,0,0,2.4,1.9,8,black) core.Name="HullCore"
  shape(0,.2,0,6.6,5.2,28,bone,"tank")
  shape(0,.3,-14,4.45,3.15,5,steel,"fin")
  shape(0,1,-14,4,.34,1,ice,"light")
  for _,s in {-1,1} do
   shape(s*4.2,-1,6,6,.47,8,red,nil,.28*s)
   for n=1,13 do shape(s*3.23,.56,n*1.85-13,.17,.5,1.05,amber,"light") end
   engine(s*5.2,-.55,9,2.3)
   local st=shape(s*7.0,-.8,8.5,.45,.36,.52,s<0 and "ff2e45" or "278aff","light")
   st.Name="NavStrobe" st:SetAttribute("StrobeSide",s)
  end
 else
  local core=shape(0,0,0,2.4,1.9,8,black) core.Name="HullCore"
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
 -- Server updates only PrimaryPart at 4 Hz; client drives anchored Chassis directly at 60/120 FPS (ChassisWeld disabled).
 for _,p in model:GetChildren() do
  if p~=model.PrimaryPart and p~=chassis and not articulated[p] then
   local joint=Instance.new("WeldConstraint")
   joint.Part0=chassis joint.Part1=p joint.Parent=p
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
if not server then
 for i,m in ipairs(ships) do
  for _,p in m:GetChildren() do
   if p.Name=="EngineGlow" then
    table.insert(engineGlows,{p=p,trans=p.Transparency or 0,phase=i*1.37})
   elseif p.Name=="NavStrobe" then
    table.insert(navStrobes,{p=p,side=(p.GetAttribute and p:GetAttribute("StrobeSide")) or 1,trans=p.Transparency or 0,phase=i*1.9})
   end
  end
 end
end
if not server then task.spawn(function()
 local mix=require(script.Parent:WaitForChild("Acoustics"))
 for i,ship in ships do
  local kind=routes[i][1]
  mix.voice(getChassis(ship) or ship.PrimaryPart,"air",kind=="Patrol" and .26 or .155,kind=="Runner" and 1.44 or .47+i%4*.12,nil,169)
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
-- Server-synchronized surface rovers patrolling the asteroid terrain around the station.
local roverDefs={
 {122,-95,158,-15,.085,0},{122,18,122,95,.075,1.2},
 {-125,-92,-125,-15,.08,2.4},{-152,22,-128,102,.072,3.6},
 {-78,132,72,136,.062,4.8},{-118,-152,-32,-162,.078,1.9},
 {42,-162,124,-142,.082,5.3},{170,-68,176,48,.068,3.1},
}
local SAMPLES=17
local rovers={}
local function sampleGround(x,z)
 local y=1602.4
 pcall(function()
  local params=RaycastParams.new()
  params.FilterType=Enum.RaycastFilterType.Include
  params.FilterDescendantsInstances={workspace.Terrain}
  local hit=workspace:Raycast(V(x,1900,z),V(0,-600,0),params)
  y=hit and (hit.Position.Y+1.25) or 1600.8
 end)
 return y
end
local function parseHeights(s)
 if type(s)~="string" or s=="" then return nil end
 local hs={}
 for num in s:gmatch("[^,]+") do
  local v=tonumber(num)
  if v then table.insert(hs,v) end
 end
 return #hs>=2 and hs or nil
end
local function sampleHeight(hs,u)
 local n=#hs
 if n<2 then return hs[1] or 1602.4 end
 local f=math.clamp(u,0,1)*(n-1)
 local i=math.min(n-1,math.floor(f)+1)
 local s=f-(i-1)
 local h0,h1=hs[i],hs[i+1]
 local d=h1-h0
 if n==2 then return h0+d*s end
 local m0=i>1 and (h1-hs[i-1])*.5 or d
 local m1=i+1<n and (hs[i+2]-h0)*.5 or d
 if m0*d<=0 then m0=0 elseif math.abs(m0)>math.abs(d)*3 then m0=d*3 end
 if m1*d<=0 then m1=0 elseif math.abs(m1)>math.abs(d)*3 then m1=d*3 end
 local s2,s3=s*s,s*s*s
 return (2*s3-3*s2+1)*h0+(s3-2*s2+s)*m0+(-2*s3+3*s2)*h1+(s3-s2)*m1
end
for i,rd in ipairs(roverDefs) do
 local hs
 if server then
  hs={}
  for s=0,SAMPLES-1 do
   local frac=s/(SAMPLES-1)
   hs[s+1]=sampleGround(rd[1]+(rd[3]-rd[1])*frac,rd[2]+(rd[4]-rd[2])*frac)
  end
  local enc={}
  for k,v in ipairs(hs) do enc[k]=string.format("%.2f",v) end
  sky:SetAttribute("RoverH"..i,table.concat(enc,","))
  sky:SetAttribute("RoverYA"..i,hs[1]) sky:SetAttribute("RoverYB"..i,hs[#hs])
 else
  hs=parseHeights(sky:GetAttribute("RoverH"..i))
  if not hs then
   local ya=sky:GetAttribute("RoverYA"..i) or 1602.4
   local yb=sky:GetAttribute("RoverYB"..i) or 1602.4
   hs={ya,yb}
  end
 end
 rovers[i]={model=vessel("Rover",i),a=V(rd[1],hs[1],rd[2]),b=V(rd[3],hs[#hs],rd[4]),heights=hs,speed=rd[5],phase=rd[6]}
end
local function roverPose(rv,t)
 local ph=t*rv.speed+rv.phase
 local u=.5-.5*math.cos(ph)
 local sx=rv.b.X-rv.a.X
 local sz=rv.b.Z-rv.a.Z
 local flatLen=math.sqrt(sx*sx+sz*sz)
 local hs=rv.heights
 local y=sampleHeight(hs,u)
 local sv=math.sin(ph)
 local dirSign=sv>=0 and 1 or -1
 local speedFrac=math.abs(sv)
 local du=flatLen>1e-3 and math.min(.08,2.2/flatLen) or .02
 local u1=math.clamp(u-dirSign*du,0,1)
 local u2=math.clamp(u+dirSign*du,0,1)
 local y1=sampleHeight(hs,u1)
 local y2=sampleHeight(hs,u2)
 local runLen=math.max(1e-3,math.abs(u2-u1)*flatLen)
 local slope=math.clamp(math.atan2(y2-y1,runLen),-.45,.45)
 local dySeg=rv.b.Y-rv.a.Y
 local segLen=math.sqrt(sx*sx+dySeg*dySeg+sz*sz)
 local linSpeed=.5*rv.speed*segLen*speedFrac
 local pos=V(rv.a.X+sx*u,(y1+y2+y)/3,rv.a.Z+sz*u)
 local pitch=slope+(.022*math.sin(t*7.4+rv.phase)+.01*math.sin(t*13.1+rv.phase*1.7))*speedFrac
 local roll=(.028*math.sin(t*5.2+rv.phase*1.3)+.012*math.cos(t*11.7+rv.phase))*speedFrac
 local bounce=(.035+.035*speedFrac)*math.sin(t*9+rv.phase)
 local ahead=pos+V(sx*dirSign,0,sz*dirSign)
 return F(pos+V(0,bounce,0),ahead)*A(pitch,0,roll),linSpeed,speedFrac
end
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
local holoCore,holoR1,holoR2
if not server then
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
end
if not server then
 local valley=map:FindFirstChild("Aster Valley")
 if valley then
  holoCore=valley:FindFirstChild("HoloStatueCore",true)
  holoR1=valley:FindFirstChild("HoloRing1",true)
  holoR2=valley:FindFirstChild("HoloRing2",true)
 end
end
local animCull={DisplaySpin=140*140,Turbine=450*450,Dish=500*500,TugDrone=850*850,Strobe=700*700,Pulse=150*150,SpinSlow=450*450}
local animItems={}
if not server and map and map.GetDescendants then
 local ok,list=pcall(function()return map:GetDescendants()end)
 if ok and type(list)=="table" then
  for _,inst in list do
   local tag=inst.GetAttribute and inst:GetAttribute("AnimTag")
   local cullSq=tag and animCull[tag]
   if cullSq then
    local isModel=inst.IsA and inst:IsA("Model")
    local isPart=inst.IsA and inst:IsA("BasePart")
    local primary=isModel and inst.PrimaryPart or nil
    local origin=inst:GetAttribute("AnimOrigin")
    if not origin then
     origin=isModel and inst:GetPivot() or inst.CFrame
    end
    local pos=origin and origin.Position
    if pos then
     table.insert(animItems,{
      inst=inst,tag=tag,isModel=isModel,isPart=isPart,primary=primary,cullSq=cullSq,
      origin=origin,pos=pos,
      trans=isPart and (inst.Transparency or 0) or 0,
      speed=tonumber(inst:GetAttribute("AnimSpeed")) or 1,
      phase=tonumber(inst:GetAttribute("AnimPhase")) or (#animItems*.73),
      amp=tonumber(inst:GetAttribute("AnimAmp")) or 1,
      axis=inst:GetAttribute("AnimAxis"),
     })
    end
   end
  end
 end
end
local function axisAngle(axis,ang)
 if axis=="X" then return A(ang,0,0) elseif axis=="Z" then return A(0,0,ang) end
 return A(0,ang,0)
end
local function setAnimCF(it,cf)
 if it.isModel then
  if it.primary then it.primary.CFrame=cf else it.inst:PivotTo(cf) end
 else
  it.inst.CFrame=cf
 end
end
local nextBoard=0
local elapsed=0
local frameNum=0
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
 local bank=-.12*math.sign(speed)+.038*math.sin(t*.85+r[5]*.1)+.016*math.sin(t*2.1+r[5])
 local pitch=.018*math.sin(t*1.1+r[5]*.2)
 return F(pos,position(t+.05))*A(pitch,0,bank)
end
local function place(model,pose)
 if server then
  -- Before the fleet enters Workspace, constraints are inactive. Move the entire hull once.
  if not sky.Parent then model:PivotTo(pose) else model.PrimaryPart.CFrame=pose end
 else
  -- Keep server-owned PrimaryPart untouched on client; drive anchored Chassis directly for zero-jitter 60/120 FPS motion.
  local ch=getChassis(model)
  if ch then ch.CFrame=pose end
 end
end
local function render(dt)
 local t=clock()
 if not server then
  for k,a in beacons do
   local on=math.sin(t*23)*k>0
   if on~=beaconState[k] then
    beaconState[k]=on
    a.Transparency=on and 0 or .76
   end
  end
 end
 local eye=server and base or workspace.CurrentCamera.CFrame.Position
 elapsed+=dt
 for _,r in deliveries do place(r.model,deliveryPose(r,t)) end
 for _,rv in rovers do
  local rPose,linSpeed,speedFrac=roverPose(rv,t)
  place(rv.model,rPose)
  if not server then
   local rig=roverRigs[rv.model]
   if rig then
    rig.spin=(rig.spin or 0)+(linSpeed/.675)*dt
    for _,w in rig.wheels do w.weld.C0=w.baseC0*A(-rig.spin,0,0) end
    if rig.antWeld then
     rig.antWeld.C0=rig.antC0*A((.06+.16*speedFrac)*math.sin(t*4.6+rv.phase),0,(.05+.11*speedFrac)*math.cos(t*3.7+rv.phase*1.3))
    end
    if rig.beacon then
     local on=math.sin(t*5.5+rv.phase)>.15
     if on~=rig.beaconOn then
      rig.beaconOn=on
      rig.beacon.Transparency=on and 0 or .78
     end
    end
   end
  end
 end
 for i,d in drones do
  if server or not d.nextTick or elapsed>=d.nextTick then
   local pose=dronePose(d,i,t)
   place(d.model,pose)
   local dist=(pose.Position-eye).Magnitude
   d.nextTick=elapsed+(dist>750 and .10 or 0)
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
 frameNum+=1
 for _,g in engineGlows do
  if g.p.Parent then
   local gp=g.p.Position
   local dx,dy,dz=gp.X-eye.X,gp.Y-eye.Y,gp.Z-eye.Z
   if dx*dx+dy*dy+dz*dz>=450*450 then continue end
   local b=.5+.5*math.sin(t*7.5+g.phase)
   local tr=math.clamp(g.trans+.24*(1-b),0,.95)
   if math.abs(tr-(g.lastTr or -1))>.03 then
    g.lastTr=tr
    g.p.Transparency=tr
   end
  end
 end
 for _,st in navStrobes do
  if st.p.Parent then
   local sp=st.p.Position
   local dx,dy,dz=sp.X-eye.X,sp.Y-eye.Y,sp.Z-eye.Z
   if dx*dx+dy*dy+dz*dz>=650*650 then continue end
   local cyc=(t*1.6+st.phase+(st.side<0 and 0 or .5))%1
   local on=(cyc<.08 or (cyc>.16 and cyc<.23))
   if on~=st.lastOn then
    st.lastOn=on
    st.p.Transparency=on and 0 or .86
   end
  end
 end
 if board and t>nextBoard then
  nextBoard=t+.6
  board.Text=string.upper(routes[nearest][1]).."   /   AX-"..(400+nearest).."    •    "..math.round(dist).." STUDS"
 end
 if (eye-center).Magnitude<180 then
  local cf=F(center)
  for _,r in ipairs(rings) do
   r[1].CFrame=cf*A(0,t*(.12+r[2]*.085),0)*r[3]
  end
  if sat then sat.CFrame=cf*A(0,t*.14635,0)*A(.31,0,.38)*A(0,t*.49,0)*F(0,0,5) end
  if satB then satB.CFrame=cf*A(0,t*.0605,0)*A(-.7,0,.46)*A(0,-t*.31,0)*F(0,0,6.4) end
 end
 if holoCore and holoCore.Parent then
  local o=holoCore:GetAttribute("HoloOrigin") or holoCore.Position
  local bob=V(math.sin(t*.7)*.14,math.sin(t*1.15)*.28,math.cos(t*.6)*.14)
  holoCore.CFrame=F(o+bob)*A(math.sin(t*.45)*.26,t*.38,math.cos(t*.52)*.22)
  if holoR1 and holoR1.Parent then holoR1.CFrame=F(o+bob*.5)*A(.32+math.sin(t*.4)*.15,t*.65,.22) end
  if holoR2 and holoR2.Parent then holoR2.CFrame=F(o+bob*.5)*A(-.28,-t*.52,-.34+math.cos(t*.38)*.15) end
 end
 for idx,it in ipairs(animItems) do
  if not it.inst.Parent then continue end
  local dx,dy,dz=it.pos.X-eye.X,it.pos.Y-eye.Y,it.pos.Z-eye.Z
  if dx*dx+dy*dy+dz*dz>=it.cullSq then continue end
  local tag=it.tag
  if tag=="Pulse" and (idx+frameNum)%4~=0 then continue end
  local u=t*it.speed+it.phase
  if tag=="TugDrone" then
   local sway=F(math.sin(u*.45)*2.6*it.amp,math.sin(u*.95)*.75*it.amp,math.cos(u*.45)*1.6*it.amp)
   setAnimCF(it,it.origin*sway*A(math.sin(u*.7)*.05,math.sin(u*.45)*.22,math.cos(u*.55)*.06))
  elseif tag=="Turbine" then
   setAnimCF(it,it.origin*axisAngle(it.axis or "X",u*2.8))
  elseif tag=="Dish" then
   setAnimCF(it,it.origin*A(math.sin(u*.35)*.1*it.amp,math.sin(u*.2)*.42*it.amp,0))
  elseif tag=="DisplaySpin" then
   setAnimCF(it,it.origin*F(0,math.sin(u*1.1)*.18*it.amp,0)*axisAngle(it.axis or "Y",u*.85))
  elseif tag=="SpinSlow" then
   setAnimCF(it,it.origin*axisAngle(it.axis or "Y",t*math.rad(28)*it.speed+it.phase))
  elseif tag=="Pulse" then
   if it.isPart and it.trans<.99 then
    local b=.5+.5*math.sin(u*2.8)
    local tr=math.clamp(it.trans+.32*(1-b)*it.amp,0,.95)
    if math.abs(tr-(it.lastTr or -1))>.03 then
     it.lastTr=tr
     it.inst.Transparency=tr
    end
   end
  elseif tag=="Strobe" then
   if it.isPart then
    local cyc=(u*.9)%1
    local on=(cyc<.08 or (cyc>.16 and cyc<.23))
    if on~=it.lastOn then
     it.lastOn=on
     it.inst.Transparency=on and it.trans or math.min(.92,it.trans+.78)
    end
   end
  end
 end
end
if server then
 render(0)
 sky.Parent=workspace
 local budget=0
 run.Heartbeat:Connect(function(dt)
  budget+=dt
  if budget<.25 then return end
  render(budget) budget=0
 end)
 return true
end
-- Drive client-side anchored Chassis directly on RenderStepped for smooth motion decoupled from server snapshots.
run.RenderStepped:Connect(render)
return function()
 local t=clock()
 local best,dist
 for i,r in ipairs(routes) do
  local cf=path(r,t)
  if not dist or math.abs(cf.X)<dist then best=i dist=math.abs(cf.X) end
 end
 return getChassis(ships[best]) or ships[best],routes[best][1]
end
