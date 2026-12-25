local A={}
local CB
local MAX_BLOCK_ID=169
local FALLBACK_SIZE={
 [2]={1,2,1},[59]={1,2,1},[60]={2,2,2},
 [27]={1,2,1},[28]={1,1,2},[29]={1,2,1},[32]={1,2,1},[33]={3,2,1},[35]={1,2,1},
 [43]={2,2,2},[44]={2,2,2},[49]={2,2,2},[50]={1,1,2},[51]={2,2,2},[57]={2,2,2},[58]={2,2,1},
 [64]={1,1,2},[66]={2,1,2},[71]={1,1,3},[72]={1,1,2},[73]={1,1,2},[75]={2,1,2},
 [76]={2,2,2},[80]={2,2,2},[89]={2,1,2},[90]={2,2,2},[93]={2,2,2},
 [45]={3,3,3},[52]={3,3,3},
 [38]={2,1,1},[39]={2,2,1},[40]={2,1,1},[54]={2,1,1},[56]={2,1,1},
 [63]={2,1,1},[85]={2,2,1},[87]={2,2,1},[91]={2,2,1},[94]={2,2,1},[95]={2,2,1},
 [111]={2,1,2},[112]={2,1,2},[113]={2,2,2},[114]={2,1,2},[115]={2,1,2},
 [118]={2,1,2},[119]={2,2,2},[120]={3,2,3},[125]={2,1,2},[127]={2,1,2},
 [131]={2,1,2},[132]={2,2,2},[134]={2,1,2},[136]={2,1,2},[140]={2,1,2},
 [141]={2,2,1},[142]={3,2,1},
 [143]={1,1,2},[144]={2,1,2},[145]={1,1,3},[146]={2,2,2},[147]={2,2,3},
 [148]={2,2,2},[149]={3,3,3},
 [150]={2,2,2},[151]={3,2,3},[152]={2,2,3},[153]={3,2,3},[154]={2,2,2},[155]={2,2,3},
 [156]={2,2,1},[157]={2,2,2},[158]={2,2,2},[159]={2,2,1},[160]={2,2,2},[161]={2,2,2},[162]={2,2,2},
 [163]={2,2,1},[164]={2,2,2},[165]={2,2,1},[166]={2,2,2},[167]={2,2,2},[168]={2,2,2},[169]={2,2,2}
}
local HELM={[2]=true,[59]=true,[60]=true}
local ENCLOSED_HELM={[2]=true,[60]=true}
local PROPULSION={[3]=true,[47]=true,[48]=true,[49]=true,[50]=true,[51]=true,[52]=true,[148]=true,[149]=true,[150]=true,[151]=true}
local GYRO={[4]=true,[55]=true,[56]=true,[57]=true}
local RETRO={[5]=true,[53]=true,[54]=true}
local FORWARD={{0,-1},{-1,0},{0,1},{1,0}}
local function getCB()
 if CB then return CB end
 local ok,m=pcall(function()
  local rs=game:GetService("ReplicatedStorage")
  local inst=rs and rs.FindFirstChild and rs:FindFirstChild("CapitalBlocks")
  return inst and require(inst)
 end)
 if ok and type(m)=="table" and (type(m.get)=="function" or type(m.size)=="function") then CB=m end
 return CB
end
local function forwardDir(rot)
 local r=type(rot)=="number" and (math.floor(rot)%4) or 0
 local f=FORWARD[r+1]
 return f[1],f[2]
end
local function baseSize(kind)
 local cb=getCB()
 if cb then
  if type(cb.size)=="function" then
   local a,b,c=cb.size(kind)
   if type(a)=="table" and #a>=3 then return a[1],a[2],a[3] end
   if type(a)=="number" and type(b)=="number" and type(c)=="number" then return a,b,c end
  end
  if type(cb.get)=="function" then
   local spec=cb.get(kind)
   if type(spec)=="table" then
    if type(spec.sx)=="number" and type(spec.sy)=="number" and type(spec.sz)=="number" then
     return spec.sx,spec.sy,spec.sz
    end
    local sz=spec.size
    if type(sz)=="table" and #sz>=3 then return sz[1],sz[2],sz[3] end
    if typeof and typeof(sz)=="Vector3" then return sz.X,sz.Y,sz.Z end
   end
  end
 end
 local f=FALLBACK_SIZE[kind]
 if f then return f[1],f[2],f[3] end
 return 1,1,1
end
local function rotatedSize(kind,rot)
 local sx,sy,sz=baseSize(kind)
 local r=type(rot)=="number" and (math.floor(rot)%4) or 0
 if r==1 or r==3 then return sz,sy,sx end
 return sx,sy,sz
end
A.forward=forwardDir
A.size=rotatedSize
function A.bounds(v)
 local sx,sy,sz=rotatedSize(v[4],v[5])
 local x,y,z=v[1],v[2],v[3]
 return x,x+sx-1,y,y+sy-1,z,z+sz-1
end
function A.top(v)
 local _,_,_,maxY=A.bounds(v)
 return maxY
end
function A.distance(a,b)
 local ax0,ax1,ay0,ay1,az0,az1=A.bounds(a)
 local bx0,bx1,by0,by1,bz0,bz1=A.bounds(b)
 local gx=math.max(0,ax0-bx1,bx0-ax1)
 local gy=math.max(0,ay0-by1,by0-ay1)
 local gz=math.max(0,az0-bz1,bz0-az1)
 return gx+gy+gz
end
local function blockedForward(x0,x1,y0,y1,z0,z1,dx,dz,ax0,ax1,ay0,ay1,az0,az1)
 if ay0>y1 or ay1<y0 then return false end
 if dx==0 and dz==-1 then return ax0<=x1 and ax1>=x0 and az1<z0 end
 if dx==0 and dz==1 then return ax0<=x1 and ax1>=x0 and az0>z1 end
 if dx==1 and dz==0 then return az0<=z1 and az1>=z0 and ax0>x1 end
 if dx==-1 and dz==0 then return az0<=z1 and az1>=z0 and ax1<x0 end
 return false
end
function A.validate(blocks)
 local helmCount=0
 local pilot
 for i,v in blocks do
  if type(v)~="table" or type(v[1])~="number" or type(v[2])~="number" or type(v[3])~="number" then
   return nil,"Invalid block position."
  end
  local kind=v[4]
  local rot=v[5]
  if type(kind)~="number" or kind%1~=0 or kind<1 or kind>MAX_BLOCK_ID then return nil,"Invalid module type." end
  if rot~=nil and (type(rot)~="number" or rot%1~=0 or rot<0 or rot>3) then return nil,"Invalid module rotation." end
  if HELM[kind] then
   helmCount+=1
   if not pilot then pilot=i end
  end
  for j=1,i-1 do
   if A.distance(v,blocks[j])==0 then return nil,"Overlapping parts. Check multi-cell clearances." end
  end
 end
 if not pilot or helmCount<1 then
  return nil,"Fit at least one cockpit or helm (Cockpit, Bridge Chair, or Armored Cockpit)."
 end
 return pilot
end
function A.analyze(blocks)
 local cb=getCB()
 local helmCount,propCount,gyroCount,retroCount=0,0,0,0
 local totalMass,totalThrust,maxSpeed=0,0,0
 local pilot
 for i,v in blocks do
  local kind=v[4]
  local spec=(cb and type(cb.get)=="function") and cb.get(kind) or nil
  local m
  if cb and type(cb.mass)=="function" then
   m=cb.mass(kind)
  elseif spec and type(spec.mass)=="number" and spec.mass>0 then
   m=spec.mass
  else
   local sx,sy,sz=baseSize(kind)
   m=(sx*sy*sz)*1.8
  end
  totalMass+=m
  if HELM[kind] then
   helmCount+=1
   if not pilot then pilot=i end
  end
  if PROPULSION[kind] or (spec and spec.role=="engine") then
   propCount+=1
   local th=(spec and type(spec.thrust)=="number") and spec.thrust or 47
   totalThrust+=th
   local spd=(cb and type(cb.maxSpeed)=="function") and cb.maxSpeed(kind) or ((spec and type(spec.maxSpeed)=="number") and spec.maxSpeed or 300)
   if spd>maxSpeed then maxSpeed=spd end
  end
  if GYRO[kind] then gyroCount+=1 end
  if RETRO[kind] then retroCount+=1 end
 end
 if propCount==0 then maxSpeed=65 end
 local massMult=math.clamp(26.5/(totalMass+14),0.15,1.15)
 local engineThrustRatio=math.min(24,totalThrust/47)
 local accelPreview=47*engineThrustRatio*massMult
 local pipeGraph=(cb and type(cb.computeConveyorGraph)=="function") and cb.computeConveyorGraph(blocks) or nil
 local unconnected={}
 local unconnectedCount=0
 if pilot then
  local reached={[pilot]=true}
  local queue={pilot}
  local head=1
  while head<=#queue do
   local a=blocks[queue[head]] head+=1
   for j,b in blocks do
    if not reached[j] and A.distance(a,b)==1 then reached[j]=true table.insert(queue,j) end
   end
  end
  for i=1,#blocks do
   if not reached[i] then
    unconnected[i]=true
    unconnectedCount+=1
   end
  end
 end
 local blockedEngines={}
 local blockedEngineCount=0
 for i,eng in blocks do
  if PROPULSION[eng[4]] then
   local ex0,ex1,ey0,ey1,ez0,ez1=A.bounds(eng)
   local dx,dz=forwardDir(eng[5])
   for j,a in blocks do
    if j~=i then
     local ax0,ax1,ay0,ay1,az0,az1=A.bounds(a)
     if blockedForward(ex0,ex1,ey0,ey1,ez0,ez1,-dx,-dz,ax0,ax1,ay0,ay1,az0,az1) then
      blockedEngines[i]=true
      blockedEngineCount+=1
      break
     end
    end
   end
  end
 end
 local blockedRetros={}
 local blockedRetroCount=0
 for i,nozzle in blocks do
  if RETRO[nozzle[4]] then
   local nx0,nx1,ny0,ny1,nz0,nz1=A.bounds(nozzle)
   local dx,dz=forwardDir(nozzle[5])
   for j,a in blocks do
    if j~=i then
     local ax0,ax1,ay0,ay1,az0,az1=A.bounds(a)
     if blockedForward(nx0,nx1,ny0,ny1,nz0,nz1,dx,dz,ax0,ax1,ay0,ay1,az0,az1) then
      blockedRetros[i]=true
      blockedRetroCount+=1
      break
     end
    end
   end
  end
 end
 local obstructedHelm=false
 for i,c in blocks do
  if ENCLOSED_HELM[c[4]] then
   local cx0,cx1,cy0,cy1,cz0,cz1=A.bounds(c)
   local dx,dz=forwardDir(c[5])
   local wy0=math.min(cy1,cy0+1)
   for j,v in blocks do
    if j~=i then
     local ax0,ax1,ay0,ay1,az0,az1=A.bounds(v)
     if blockedForward(cx0,cx1,wy0,cy1,cz0,cz1,dx,dz,ax0,ax1,ay0,ay1,az0,az1) then
      obstructedHelm=true
      break
     end
    end
   end
  end
  if obstructedHelm then break end
 end
 local warnings={}
 if propCount==0 then
  table.insert(warnings,"No engine — emergency thrusters only (65 SU/s max)")
 end
 if gyroCount==0 then
  table.insert(warnings,"No gyroscope — sluggish steering")
 end
 if unconnectedCount>0 then
  table.insert(warnings,unconnectedCount.." loose block(s) — 55% hull strength")
 end
 if blockedEngineCount>0 then
  table.insert(warnings,blockedEngineCount.." blocked engine exhaust(s) — -50% thrust, +35% fuel")
 end
 if blockedRetroCount>0 then
  table.insert(warnings,blockedRetroCount.." blocked retro thruster(s) — -60% braking")
 end
 if obstructedHelm then
  table.insert(warnings,"Obstructed windscreen — -15% turn rate")
 end
 return {
  pilot=pilot,
  helmCount=helmCount,
  propCount=propCount,
  gyroCount=gyroCount,
  retroCount=retroCount,
  totalMass=totalMass,
  totalThrust=totalThrust,
  maxSpeed=maxSpeed,
  accelPreview=accelPreview,
  pipeGraph=pipeGraph,
  unconnected=unconnected,
  unconnectedCount=unconnectedCount,
  blockedEngines=blockedEngines,
  blockedEngineCount=blockedEngineCount,
  blockedRetros=blockedRetros,
  blockedRetroCount=blockedRetroCount,
  obstructedHelm=obstructedHelm,
  warnings=warnings,
 }
end
return A
