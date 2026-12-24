-- Meridian trains share one loop and one station clock. Integer u marks a stop.
local T={period=18,dwell=9,fleet=4,origin=-155,finish=-393}
T.stations={"ASTER HOTEL","DRY DOCKS","BANK","REALTY","SHIP PARTS"}
local V,F=Vector3.new,CFrame.new
-- Hermite knots with tangent vectors. Flat ends keep the train on each platform.
local north=V(0,0,-1)
local south=-north
local curves={
 [1]={
  {V(-9,1600,-393),north*28},
  {V(-9,1600,-421),north*28},
  {V(-9,1603,-430),V(0,9,-16)},
  {V(-41,1646,-468),V(-64,52,-29)},
  {V(-191,1698,-479),V(-165,17,13)},
  {V(-312,1700,-420),V(-71,0,85)},
  {V(-340,1700,-312),south*72},
  {V(-340,1700,-256),south*52}
 },
 [4]={
  {V(-340,1700,136),south*44},
  {V(-340,1700,180),south*44},
  {V(-299,1735,240),V(96,36,29)},
  {V(-176,1758,237),V(116,0,-37)},
  {V(-110,1745,142),V(0,-10,-155)},
  {V(-110,1693,0),V(1,-76,-118)},
  {V(-97,1642,-54),V(38,-42,-38)},
  {V(-40,1625,-77),V(60,-22,-20)},
  {V(-9,1600,-118),north*44},
  {V(-9,1600,-155),north*37}
 }
}
local function spline(a,b,t)
 local s=1-t
 return a[1]*(s*s*(1+2*t))+b[1]*(t*t*(3-2*t))+a[2]*(t*s*s)-b[2]*(s*t*t)
end
-- Use arc length rather than knot number to avoid jolts at the short straights.
local paths={}
for index,nodes in curves do
 local path={{0,nodes[1][1]}}
 for i=2,#nodes do
  for k=1,28 do
   local p=spline(nodes[i-1],nodes[i],k/28)
   local last=path[#path]
   path[#path+1]={last[1]+(p-last[2]).Magnitude,p}
  end
 end
 paths[index]=path
end
-- Parameterise the hotel bend by travelled distance as well.
paths[0]={{0,V(-9,1600,-155)}}
for k=1,160 do
 local u=k/160
 local a=math.clamp((u-.155)/.69,0,1)
 local bow=math.sin(math.pi*a)^2
 local p=V(-9-40*bow,1600+14*bow,-155-238*u)
 local last=paths[0][k]
 paths[0][k+1]={last[1]+(p-last[2]).Magnitude,p}
end
function T.point(u)
 u=u%5
 local section=math.floor(u)
 if section==2 or section==3 then return V(-340,1700,-256+196*(u-2)) end
 local path=paths[section]
 local lo,hi=1,#path
 local d=(u-section)*path[hi][1]
 while hi-lo>1 do
  local mid=math.floor((lo+hi)/2)
  if path[mid][1]<=d then lo=mid else hi=mid end
 end
 local a,b=path[lo],path[hi]
 return a[2]+(b[2]-a[2])*((d-a[1])/(b[1]-a[1]))
end
function T.frame(u)
 local a=T.point(u)
 local tangent=T.point(u+.003)-T.point(u-.003)
 return F(a,a+tangent)
end
-- On the steep climb after Dry Docks, span both bogies so the rear clears the platform.
function T.trainFrame(u)
 local rail=T.frame(u)
 if u<1.025 or u>=1.2 then return rail end
 local front,back=T.point(u+.03),T.point(u-.03)
 local mid=rail.Position
 local center=mid+V(0,math.max(0,(front.Y+back.Y)*.5-mid.Y),0)
 local w=math.clamp(math.min((u-1.025)/.017,(1.2-u)/.06),0,1)
 return rail:Lerp(F(center,center+(front-back)),w*w*(3-2*w))
end
T.headway=T.period*#T.stations/T.fleet
-- Quintuple stop loop. Only the two-station map generator uses shuttle mode.
function T.travel(elapsed,train,legacy)
 elapsed+=legacy and 0 or ((train or 1)-1)*T.headway
 local step=math.floor(elapsed/T.period)
 local s=elapsed%T.period
 local i=step%(legacy and 2 or 5)
 local progress=.5-.5*math.cos(math.clamp((s-T.dwell)/(T.period-T.dwell),0,1)*math.pi)
 local u=legacy and i==1 and 1-progress or i+progress
 local open=math.clamp(math.min(s,T.dwell-s)/1.1,0,1)
 return i+1,s,u,open*open*(3-2*open),progress
end
function T.arrival(t,j,legacy)
 local interval=legacy and 2*T.period or T.headway
 local s=(t-(j-1)*T.period)%interval
 local open=math.clamp(math.min(s,T.dwell-s)/1.1,0,1)
 return s,open*open*(3-2*open),interval
end
function T.seat(n)
 local side=n<=4 and -1 or 1
 local z=({-15,-9,9,15})[(n-1)%4+1]
 return F(side*3.82,4.1,z)*CFrame.Angles(0,side*math.pi/2,0)
end

-- At every stop two travellers step out and the waiting pair takes their place.
-- Keep the permutation for each arrival, including on clients that join mid-trip.
local swaps={}
local tickLength=T.period/T.fleet
local initial=table.create(T.fleet+#T.stations)
for i=1,T.fleet+#T.stations do initial[i]=i end
local slots=initial
repeat
 for n=0,#T.stations*T.fleet-1 do
  local id=(-n)%T.fleet+1
  local station=T.travel(n*tickLength,id)
  local j=station+T.fleet
  slots=table.clone(slots)
  slots[id],slots[j]=slots[j],slots[id]
  table.insert(swaps,slots)
 end
until table.concat(slots,",")==table.concat(initial,",")
local C,A=Color3.fromHex,CFrame.Angles
local amber,ice,ink="ffbb72","90efed","10202d"
local colors={"cb8d50","6499aa","e5daca","a05770","608075"}
local function pose(a,cf,moving,phase)
 local stride=math.sin(phase*9+a.side)*moving
 cf=cf*F(0,.1*stride*stride,0)
 for _,r in a.parts do r[1].CFrame=cf*r[2] end
 for k,p in a.limbs do
  p[1].CFrame=cf*F(k*.37,1.66,0)*A(k*stride*.48,0,0)*F(0,-.8,0)
  p[2].CFrame=cf*F(k*.92,3.14,0)*A(-k*stride*.37,0,k*.08)*F(0,-.7,0)
 end
end

-- One server-created set of parts. Clients only smooth the replicated poses.
function T.bind(line,count,server,visuals)
 local legacy=count==1
 local nstops=legacy and 2 or #T.stations
 local function object(class,name,parent)
  if not server then return parent:WaitForChild(name) end
  local a=Instance.new(class) a.Name=name a.Parent=parent return a
 end
 local ensemble=object("Model","T1 moving parts",line)
 if server then ensemble.ModelStreamingMode=Enum.ModelStreamingMode.Persistent end
 local serial=0
 local function piece(size,color,m,parent)
  serial+=1
  local p=object("Part","Detail "..serial,parent or ensemble)
  if server then
   p.Size=size p.Color=C(color) p.Anchored=true
   p.CanCollide=false p.CanTouch=false p.CanQuery=false p.Material=m or Enum.Material.Metal
   if m==Enum.Material.Glass then p.Transparency=.46 end
  end
  return p
 end
 local function passenger(side,id)
  local actor=object("Model","Commuter "..id.." "..side,ensemble)
  local a={side=side,parts={}}
  local function add(x,y,z,w,h,d,c,lit,rx,ry,rz)
   local p=piece(V(w,h,d),c,lit and Enum.Material.Neon,actor)
   table.insert(a.parts,{p,F(x,y,z)*A(rx or 0,ry or 0,rz or 0)})
   return p
  end
  local visor=((id+side)%2==0) and ice or amber
  local altVisor=visor==ice and amber or ice
  local coatHex=colors[1+(id+side)%#colors]
  local tiDark,tiMid,tiTrim="1b2733","354754","6f8496"
  -- Pelvis & utility waist belt
  add(0,1.78,0,1.18,.38,.72,tiDark)
  add(0,2.02,0,1.32,.18,.80,tiMid)
  add(0,2.02,-.41,.42,.14,.06,visor,true)
  -- Layered armored chestplate, glowing core strip & collar gorget
  a.coat=add(0,2.66,0,1.48,1.18,.86,coatHex)
  add(0,2.74,-.34,1.24,.76,.30,coatHex,false,.08,0,0)
  add(0,2.94,-.49,.86,.16,.08,tiTrim)
  add(0,2.68,-.49,.18,.46,.06,visor,true)
  add(0,2.52,-.48,.68,.07,.05,visor,true)
  add(0,3.28,0,1.06,.24,.72,tiDark)
  add(0,3.34,-.32,.72,.10,.16,tiTrim,false,.22,0,0)
  -- Sloped shoulder pauldrons with trim accents
  for _,s in {-1,1} do
   add(s*.86,3.12,0,.54,.38,.76,coatHex,false,0,0,-s*.32)
   add(s*.90,3.28,0,.48,.10,.66,tiTrim,false,0,0,-s*.32)
   add(s*1.00,3.12,-.32,.08,.20,.06,visor,true,0,0,-s*.32)
  end
  -- Sleek commuter thruster backpack with dual nozzles & cyan power cell
  add(0,2.74,.58,1.08,1.12,.42,tiDark)
  add(0,2.78,.74,.82,.78,.18,tiMid)
  add(0,2.76,.84,.14,.62,.05,ice,true)
  for _,s in {-1,1} do
   add(s*.34,2.22,.62,.26,.30,.28,tiDark)
   add(s*.34,2.06,.62,.18,.06,.18,ice,true)
  end
  -- Sculpted armored droid helmet, brow ridge, dual-tone visor, ear-comm pods & antenna
  local head=add(0,4.0,0,1.28,1.16,1.24,tiMid)
  if server then head.Shape=Enum.PartType.Ball end
  add(0,4.24,-.22,1.08,.26,.86,coatHex,false,.14,0,0)
  add(0,4.18,-.58,1.10,.14,.22,tiTrim,false,.16,0,0)
  add(0,3.92,-.52,1.04,.44,.28,ink)
  add(0,3.98,-.66,.88,.11,.05,visor,true)
  add(0,3.84,-.65,.44,.05,.04,altVisor,true)
  add(0,3.68,-.44,.62,.24,.34,tiDark,false,-.18,0,0)
  for _,s in {-1,1} do
   add(s*.68,3.98,.02,.22,.42,.42,tiDark)
   add(s*.78,3.98,.02,.06,.20,.20,visor,true)
  end
  add(.68,4.52,.12,.07,.72,.07,tiTrim,false,-.08,0,-.06)
  add(.70,4.90,.15,.11,.11,.11,visor,true)
  a.limbs={}
  for _,k in {-1,1} do
   a.limbs[k]={piece(V(.44,1.62,.50),tiDark,nil,actor),piece(V(.36,1.44,.42),tiMid,nil,actor)}
  end
  return a
 end

 local guests,platforms,cars={},{},{}
 for i=1,count+nstops do guests[i]={passenger(-1,i),passenger(1,i)} end
 for i=1,nstops do
  local b={platform=T.frame(i-1),gates={}}
  for _,side in {-1,1} do
   b.gates[side]={piece(V(.16,4.2,4.96),"355869",Enum.Material.Glass),piece(V(.18,.12,4.96),amber,Enum.Material.Neon)}
  end
  platforms[i]=b
 end
 for id=1,count do
  local body=line:WaitForChild(id==1 and "Meridian" or "Meridian "..id)
  while not body.PrimaryPart do task.wait() end
  local train={body=body,visual=visuals and visuals[id] or body,doors={},ramp=piece(V(3.1,.16,9.78),"586573",Enum.Material.DiamondPlate)}
  for _,side in {-1,1} do
   train.doors[side]={piece(V(.16,7.23,4.96),"436575",Enum.Material.Glass),piece(V(.24,7.23,.14),amber,Enum.Material.Neon),piece(V(3.1,.04,.14),ice,Enum.Material.Neon)}
  end
  cars[id]=train
 end
 return function(t,serverTick)
  if serverTick then
   for id,train in cars do
    local _,_,u=T.travel(t,id,legacy)
    local cf=T.trainFrame(u)
    train.cf=cf
    train.body.PrimaryPart.CFrame=cf*F(0,-.47,0)
   end
   return cars
  end
  local assignment=legacy and initial or swaps[math.floor((t-T.dwell/2)/tickLength)%#swaps+1]
  for id,train in cars do
   local _,s,u,open=T.travel(t,id,legacy)
   local cf=T.trainFrame(u)
   train.cf=cf
   local visual=train.visual or train.body
   if visual~=train.body and visual.PrimaryPart then
    visual.PrimaryPart.CFrame=cf*F(0,-.47,0)
   else
    visual:PivotTo(cf*F(0,-.47,0))
   end
   local hinge=cf*F(5.43,.09,0)*A(0,0,(1-open)*math.pi*.5)*F(1.55,0,0)
   train.ramp.CFrame=hinge
   for side,row in train.doors do
    row[1].CFrame=cf*F(5.58,3.8,side*(2.5+5*open))
    row[2].CFrame=cf*F(5.45,3.8,side*(.08+5*open))
    row[3].CFrame=hinge*F(0,.1,side*4.74)
   end

   local leaving=s<T.dwell/2
   for _,a in guests[assignment[id]] do
    local raw=math.clamp(((leaving and s or T.dwell-s)-1.4-.18*a.side)/2.75,0,1)
    local walk=raw*raw*(3-2*raw)
    local tr=leaving and 0 or math.clamp((s-T.dwell)/3,0,1)
    local turn=tr*tr*(3-2*tr)
    local angle=leaving and -1.57 or 1.57-math.pi*turn
    local sideStep=math.clamp((walk-.55)/.45,0,1)
    local z=a.side*(2+(leaving and 8 or 4)*(sideStep*sideStep*(3-2*sideStep)))
    pose(a,cf*F(1.95+17*walk,0,z)*A(0,angle,0),math.sin(math.pi*raw),t)
   end
  end
  for j,b in platforms do
   local s,open=T.arrival(t,j,legacy)
   for side,parts in b.gates do
    local z=side*(2.5+open*5.5)
    parts[1].CFrame=b.platform*F(8.54,2.1,z)
    parts[2].CFrame=b.platform*F(8.54,4.25,z)
   end
   local raw=s<T.dwell/2 and 1 or math.clamp((s-10)/5,0,1)
   local walk=raw*raw*(3-2*raw)
   for _,a in guests[assignment[count+j]] do
    local angle=-1.57+math.pi*walk
    pose(a,b.platform*F(18.95,0,a.side*(10-4*walk))*A(0,angle,0),math.sin(math.pi*raw),t)
   end
  end
  return cars
 end
end
-- Line T2: Hotel East <-> Aster Coffee Exchange (completely separate from T1).
do
 local function vecLen(d)
  return math.sqrt(d.X*d.X+d.Y*d.Y+d.Z*d.Z)
 end
 local knots={
  {V(34,1606,-155),V(60,0,0)},
  {V(115,1628,-98),V(70,22,18)},
  {V(240,1678,-98),V(75,22,12)},
  {V(342,1706,-60),V(60,0,0)},
 }
 local nSeg=#knots-1
 local function basePoint(s)
  s=math.clamp(s,0,1)
  local scaled=s*nSeg
  local idx=math.min(nSeg,math.floor(scaled)+1)
  local u=scaled-(idx-1)
  local p0,t0=knots[idx][1],knots[idx][2]
  local p1,t1=knots[idx+1][1],knots[idx+1][2]
  local r=1-u
  local h00=r*r*(1+2*u)
  local h10=u*r*r
  local h01=u*u*(3-2*u)
  local h11=-r*u*u
  return p0*h00+p1*h01+t0*h10+t1*h11
 end
 local arc={{0,knots[1][1]}}
 local samples=96
 for k=1,samples do
  local pt=basePoint(k/samples)
  local last=arc[#arc]
  arc[#arc+1]={last[1]+vecLen(pt-last[2]),pt}
 end
 local totalLen=arc[#arc][1]
 local T2={
  stations={"HOTEL EAST","COFFEE EXCHANGE"},
  cycle=56,
  dwell=8,
  trains=2,
  knots=knots,
 }
 -- Station T2-02 Coffee Exchange platform sits at X=328 (track ends at X=342),
 -- so dock the arriving tram centered beside the platform at s=0.96 (~X=328).
 local DOCK_END_S=0.96
 local function pointByS(s)
  s=math.clamp(s,0,1)
  local d=s*totalLen
  local lo,hi=1,#arc
  while hi-lo>1 do
   local mid=math.floor((lo+hi)/2)
   if arc[mid][1]<=d then lo=mid else hi=mid end
  end
  local a,b=arc[lo],arc[hi]
  local span=b[1]-a[1]
  if span<=1e-6 then return a[2] end
  return a[2]+(b[2]-a[2])*((d-a[1])/span)
 end
 function T2.point(u)
  u=u%2
  local s=(u<=1) and (u*DOCK_END_S) or ((2-u)*DOCK_END_S)
  return pointByS(s)
 end
 function T2.frame(u)
  u=u%2
  local s=(u<=1) and (u*DOCK_END_S) or ((2-u)*DOCK_END_S)
  local eps=0.004
  local s0=math.max(0,s-eps)
  local s1=math.min(1,s+eps)
  local a=pointByS(s)
  local tangent=pointByS(s1)-pointByS(s0)
  if vecLen(tangent)<1e-5 then tangent=V(60,0,0) end
  return F(a,a+tangent)
 end
 function T2.seat(n)
  local side=(n%2==1) and -1 or 1
  local row=math.ceil(n/2)
  local z=({-6,6,-2,2})[((row-1)%4)+1]
  return F(side*2.8,2.8,z)*A(0,side*math.pi/2,0)
 end
 function T2.schedule(t,id,total)
  local nTrains=total or T2.trains
  local half=T2.cycle*0.5
  local travelDur=half-T2.dwell
  local elapsed=(t or 0)+((id or 1)-1)*(T2.cycle/nTrains)
  local phase=elapsed%T2.cycle
  local leg=(phase<half) and 0 or 1
  local localT=phase%half
  if localT<T2.dwell then
   local stIdx=leg+1
   local nxtIdx=(leg==0) and 2 or 1
   local raw=math.clamp(math.min(localT,T2.dwell-localT)/1.0,0,1)
   local dwellFrac=raw*raw*(3-2*raw)
   local state=(localT<1.0 and "OPENING") or (localT>T2.dwell-1.0 and "CLOSING") or "BOARDING"
   return {
    pos=T2.point(leg),
    u=leg,
    station=T2.stations[stIdx],
    stationIndex=stIdx,
    nextStation=T2.stations[nxtIdx],
    nextIndex=nxtIdx,
    eta=math.max(0,T2.dwell-localT),
    state=state,
    dwellFrac=dwellFrac,
    dir=(leg==0) and 1 or -1,
    localT=localT,
   }
  else
   local f=math.clamp((localT-T2.dwell)/travelDur,0,1)
   local eased=0.5-0.5*math.cos(f*math.pi)
   local u=(leg==0) and eased or (1+eased)
   local nxtIdx=(leg==0) and 2 or 1
   return {
    pos=T2.point(u),
    u=u,
    station=T2.stations[nxtIdx],
    stationIndex=nxtIdx,
    nextStation=T2.stations[nxtIdx],
    nextIndex=nxtIdx,
    eta=math.max(0,half-localT),
    state="IN_TRANSIT",
    dwellFrac=0,
    dir=(leg==0) and 1 or -1,
    localT=localT,
   }
  end
 end
 function T2.arrival(t,stationIdx,total)
  local nTrains=total or T2.trains
  local half=T2.cycle*0.5
  local bestEta=T2.cycle
  local bestState="IN_TRANSIT"
  local bestLocal=0
  local targetLeg=(stationIdx==2) and 1 or 0
  for id=1,nTrains do
   local elapsed=(t or 0)+(id-1)*(T2.cycle/nTrains)
   local phase=elapsed%T2.cycle
   local leg=(phase<half) and 0 or 1
   local localT=phase%half
   if leg==targetLeg and localT<T2.dwell then
    local st=(localT<1.0 and "OPENING") or (localT>T2.dwell-1.0 and "CLOSING") or "BOARDING"
    return math.max(0,T2.dwell-localT),true,st,localT
   end
   local arrivePhase=targetLeg*half
   local waitTime=(arrivePhase-phase)%T2.cycle
   if waitTime<bestEta then
    bestEta=waitTime
    bestLocal=localT
    bestState=(waitTime<=5) and "APPROACHING" or "NEXT TRAIN"
   end
  end
  return bestEta,false,bestState,bestLocal
 end
 T.t2=T2
end
return T
