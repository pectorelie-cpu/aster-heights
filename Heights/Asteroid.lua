local V=Vector3.new
local noise,clamp,sqrt=math.noise,math.clamp,math.sqrt
local m=Enum.Material
local craters={{0,-295,107},{-370,86,67},{401,180,72},{-30,402,83}}
local function sample(x,z)
 local a=x/702 local b=z/606
 local r=sqrt(a*a+b*b)
 local rough=noise(x/174,z/174,1)*.177+noise(x/58,z/58,7)*.043+noise(x/25,z/25,1)*.017
 local edge=1-r+rough
 if edge<=0 then return end
 local strength=clamp((r-.23)*3.1,0,1)
 local rocks=noise(x/135,z/142,4)*92+noise(x/55,z/62,8)*28+noise(x/13,z/15,2)*8
 local ridge=(1-math.abs(noise(x/170,z/170,15)))^5*51
 local ground=-2+strength*(rocks+ridge+7)
 if math.abs(x)<332 and math.abs(z)<325 then ground=math.min(ground,math.max(0,(math.abs(x)-101)*.14)+2) end
 for _,c in craters do
  local q=sqrt((x-c[1])^2+(z-c[2])^2)/c[3]
  if q<1.4 then ground+=c[3]*(.18*math.exp(-((q-1)^2)*38)-.46*math.max(0,1-q*q)) end
 end
 -- Leave a full voxel of clearance under the paved forecourt and transit viaduct.
 local apron=math.max(math.abs(x)-108,math.abs(z+57)-72)
 local rail=math.max(math.abs(x+22)-49,math.abs(z+274)-157)
 local hangar=math.max(math.abs(x-69)-69,math.abs(z+392)-64)
 local sakuraPier=math.max(math.abs(x-115)-26,math.abs(z+46)-32)
 local t2Start=math.max(math.abs(x-90)-56,math.abs(z+128)-40)
 ground=math.min(ground,-5+math.max(0,math.min(apron,rail,hangar,sakuraPier,t2Start))*.75)
 local bottom=-55-211*math.min(1,edge)^.6+rough*115
 local blend=clamp(edge*6,0,1)
 ground=ground*blend-57*(1-blend)
 bottom=bottom*blend-57*(1-blend)
 return bottom,ground,ground>46 and m.Slate or rocks>14 and m.Rock or m.Basalt
end
local function bake(cx,cz)
 local x0,z0=cx*64,cz*64
 local col={} local lo,hi=1000,-1000
 for i=1,16 do
  col[i]={}
  for k=1,16 do
   local low,high,material=sample(x0+i*4-2,z0+k*4-2)
   if low then
    col[i][k]={low,high,material}
    lo=math.min(lo,low) hi=math.max(hi,high)
   end
  end
 end
 if hi<=lo then return end
 lo=4*math.floor(lo/4) hi=4*math.ceil(hi/4)
 local materials,weights={},{}
 for i=1,16 do
  local slice,volume={},{}
  for j=1,(hi-lo)/4 do
   local y=lo+4*j-4
   local mats,w=table.create(16,m.Air),table.create(16,0)
   for k=1,16 do
    local cell=col[i][k]
    if cell then
     local fill=math.min(y+4,cell[2])-math.max(y,cell[1])
     local x,z=x0+i*4-2,z0+k*4-2
     if (x>4 and x<46 and z< -408 and z> -490 and y>=-36) or (math.abs(x)<344 and z< -466 and y>=-76 and y< -24) or (math.abs(x)<328 and z< -430 and z>=-466 and y>=-76 and y< -48) or (math.abs(x-46)<18 and z< -390 and z> -466 and y>=-76) then fill=0 end
     if fill>0 then mats[k]=cell[3] w[k]=fill*.25 end
    end
   end
   slice[j]=mats volume[j]=w
  end
  materials[i]=slice weights[i]=volume
 end
 workspace.Terrain:WriteVoxels(Region3.new(V(x0,1600+lo,z0),V(x0+64,1600+hi,z0+64)),4,materials,weights)
end
return function()
 local count=0
 for r=0,12 do
  for x=-r,r do for z=-r,r do
   if math.max(math.abs(x),math.abs(z))~=r then continue end
   bake(x,z) count+=1
   if count%4==0 then task.wait() end
  end end
 end
end
