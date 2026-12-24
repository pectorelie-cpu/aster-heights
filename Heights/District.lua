local V,F,C=Vector3.new,CFrame.new,Color3.fromHex
local mat=Enum.Material
local base=V(0,1600,0)
local model=Instance.new("Model",workspace) model.Name="Aster Valley"
local navy,slate,bone,bronze,gold,ice,glass="15232e","354652","c3c4b8","956747","ffc17b","93d6e5","28516a"
local function p(x,y,z,w,h,d,c,m,solid)
 local a=Instance.new("Part") a.Anchored=true a.Position=base+V(x,y,z) a.Size=V(w,h,d)
 a.Material=m or mat.Metal a.Color=C(c) a.CanCollide=solid or false a.CanTouch=false
 if m==mat.Glass then a.Transparency=.58 a.CastShadow=false end
 if m==mat.Neon then a.CastShadow=false end
 a.Parent=model return a
end
local function lit(...)local a=p(...) a.Material=mat.Neon a.CastShadow=false return a end
local function sign(x,y,z,w,h,str,c)
 local a=p(x,y,z,w,h,.28,navy)
 local g=Instance.new("SurfaceGui",a) g.Face=Enum.NormalId.Front g.CanvasSize=Vector2.new(w*38,h*38) g.LightInfluence=.07
 local t=Instance.new("TextLabel",g) t.Size=UDim2.fromScale(.91,.74) t.Position=UDim2.fromScale(.045,.13)
 t.BackgroundTransparency=1 t.TextColor3=C(c) t.TextScaled=true t.Font=Enum.Font.GothamMedium t.Text=str
end
local function lamp(x,y,z)
 p(x,y+3,z,.29,6,.29,bronze,nil,true)
 local source=lit(x,y+6.46,z,.6,.93,.6,gold)
 p(x,y+7,z,.84,.19,.84,navy)
 local l=Instance.new("PointLight",source) l.Range=18 l.Brightness=1.6 l.Color=C("ffd5a1")
end
local function terrace()
 p(0,5,57,132,12,100,slate,nil,true)
 for i=1,24 do
  local z=7-(i-.5)*1.25 local y=12-i*.5
  p(0,y-.31,z,14,.62,1.26,bone,mat.Slate,true)
  for _,s in {-1,1} do
   p(7*s,y+1.6,z,.36,3.55,1.26,navy,nil,true)
   lit(7*s,y+3.46,z,.38,.085,1.25,gold)
   if i%3==0 then lit(0,y-.19,z-.64,13,.065,.04,gold) end
  end
 end
 p(0,-1,-64,192,2,114,slate,mat.Slate,true)
 p(0,-1,-16,206,2,46,slate,mat.Slate,true)
 for i=-6,6 do
  p(i*15,.024,-64,.056,.04,114,navy)
  p(0,.026,-67+i*8,190,.05,.06,navy)
 end
 for _,s in {-1,1} do
  p(s*54,4,-4,88,9,22,navy,nil,true)
  p(s*54,8.52,-4,88,.23,22,bronze)
  for k=0,10 do p(s*(13+k*7.7),4,-15.08,1.1,8.5,.51,bronze) end
  lit(s*54,7.7,-15.4,86,.18,.21,gold)
  for n=1,5 do lamp(s*13,0,-12-n*19) end
  for n=1,4 do
   local x=(22+n*14)*s
   p(x,1.4,-61,9,2.8,43,navy,mat.Slate,true)
   p(x,2.86,-61,9.1,.18,43.2,bronze)
   p(x,2.98,-61,8.5,.15,42.4,"365444",mat.Grass)
   for i=1,3 do
    local z=-88+i*13
    local h=6+math.sin(i*n*7)*1.6
    p(x,3+h*.5,z,.68,h,.68,"493933",mat.Wood)
    for k=1,5 do
     local a=k*2.39+n
     local v=V(math.cos(a),0,math.sin(a))
     local branch=p(x+v.X,3+h-1.6,z+v.Z,.34,4,.34,"635140",mat.Wood)
     branch.CFrame=F(branch.Position,branch.Position+v)*CFrame.Angles(-.6,0,0)
     local leaf=p(x+v.X*2,h+2.7+.66*k,z+v.Z*2,5.6,3.8,5.3,({"315549","3f7064","557657","73956d","8eaa76"})[k],mat.Grass)
     leaf.Shape=Enum.PartType.Ball
    end
   end
  end
  for i=1,5 do
   local x=s*(23+i*12)
   p(x,1.51,-96,8,.46,2.45,bronze,mat.Wood,true)
   p(x,2.53,-97.26,8,2.3,.24,slate,mat.Fabric,true)
   for _,side in {-1,1} do p(x+side*3,.65,-96,.55,1.3,2,navy,nil,true) end
   lit(x,1.26,-94.89,7.8,.07,.07,ice)
  end
  -- Arrivals canopy and buttresses
  p(29*s,10,5,2.4,22,3.6,bronze,nil,true)
  p(s*19,15,-4,1.6,16,2.1,bone).Orientation=V(-37,0,0)
  p(s*40,24,3,1.35,20,2,bone).Orientation=V(24,0,0)
  for n=1,5 do p(s*(10+n*9),14,-1,.6,1,16,bronze) end
 end
 p(0,21,0,64,1.5,17,navy,nil,true)
 lit(0,20.18,-7,63,.18,.18,gold)
 sign(0,24.7,-8.32,38,7,"A S T E R",gold)
 for _,x in {-1,1} do
  if x<0 then
   p(-93,3,-61,1,6,118,ice,mat.Glass,true)
   lit(-93,6,-61,.28,.16,118,ice)
  else
   for _,span in {{-120,-55},{-37,-2}} do
    local cz,len=(span[1]+span[2])*.5,span[2]-span[1]
    p(93,3,cz,1,6,len,ice,mat.Glass,true)
    lit(93,6,cz,.28,.16,len,ice)
   end
  end
 end
 for _,span in {{-93,0},{18,93}} do
  local x,w=(span[1]+span[2])*.5,span[2]-span[1]
  p(x,3,-120,w,6,.7,ice,mat.Glass,true) lit(x,6,-120,w,.14,.45,ice)
 end
end
local function tower()
 -- Terraced facade and suspended guest wing.
 local levels=workspace:GetAttribute("SuiteLevels") or 5
 local rise=14*(levels-5)
 for n=0,levels-1 do
  local y=12+n*14
  p(0,y-.46,107.8,135,1.08,4.2,navy)
  lit(0,y-.1,109.96,132,.09,.11,gold)
  for _,s in {-1,1} do
   p(67*s,y-.5,87.6,2.7,.98,39,navy)
   lit(68.4*s,y-.24,88,.11,.11,38,ice)
  end
  if n>=2 then
   p(0,y,56.2,132,1.18,2,navy)
   for k=-5,5 do
    p(11.6*k,y+6.7,56.16,10.9,11.44,.24,glass,mat.SmoothPlastic)
    p(11.6*k,y+6.2,55.91,.54,11,.58,bronze)
    lit(11.6*k,y+1.52,55.92,9.6,.1,.17,(n+k)%3==0 and gold or ice)
   end
  end
 end
 for k=0,5 do
  p(-60+k*24,47+rise/2,107,1.45,72+rise,3.1,bronze)
  lit(-60+k*24,47+rise/2,108.61,.14,68+rise,.08,ice)
 end
 for _,s in {-1,1} do
  p(66.9*s,46.6+rise/2,103,2.4,74+rise,7,bone)
  for i=1,8 do
   p(s*(66.88+i*.13),47+rise/2,70+i*3.1,2.1,71+rise,1.33,i%2==1 and bronze or navy)
  end
  p(64*s,45+rise/2,54,4,81+rise,4,bone)
  lit(64*s,46+rise/2,51.9,.26,74+rise,.16,gold)
 end
 p(0,34.41,31,139,1.3,53,navy)
 lit(0,34.07,4.43,136,.18,.14,ice)
 local roofStart=#model:GetChildren()
 p(0,81.49,82,132,1,50,slate,mat.Slate,true)
 for _,s in {-1,1} do
  p(66*s,84,86,1,4,42,ice,mat.Glass,true)
  if s<0 then p(-66,84,61,1,4,10,ice,mat.Glass,true) end
  p(0,84,82+24.8*s,132,4,.5,ice,mat.Glass,true)
  lit(0,86,82+24.8*s,132,.11,.28,gold)
  for k=0,3 do
   local x=s*(9+k*14)
   p(x,83.5,91,11,3,6,navy,nil,true)
   for j=1,7 do
    local a=p(x-5+j*1.3,85.4,91,2.3,3+math.sin(j)*1.8,4,"44694e",mat.Grass)
    a.Shape=Enum.PartType.Ball
   end
   if k>=2 then
    lamp(x,82,67)
    p(x,83,78,10,2,3,bronze,mat.WoodPlanks,true)
    p(x,84.6,79.48,10,2.3,.32,slate,mat.Fabric,true)
   end
  end
 end
 if rise>0 then
  for i,node in model:GetChildren() do if i>roofStart then node.Position+=V(0,rise,0) end end
 end
 sign(0,60,54.64,55,9,"A S T E R    /    0 7",bone)
end
local function city()
 local rnd=Random.new(771)
 local function spire(x,z,r,h,index)
  local color=({gold,ice,"d99166","88b5cc"})[index%4+1]
  p(x,h/2-9,z,r,h+18,r*.82,navy,nil,true)
  local stories=math.floor(h/10)
  for k=1,stories do
   local y=k*10
   local w=r*(1.025+.08*math.sin(k*.61))
   p(x,y-5.3,z,w,8.55,w*.87,glass,mat.SmoothPlastic)
   p(x,y-.82,z,w+1,1.34,w*.87+1,k%4==0 and bone or slate)
   for _,side in {-1,1} do
    local span=rnd:NextNumber(.16,.76)*w
    lit(x+(w-span)*rnd:NextNumber(-.44,.44),y-2.1,z+side*(w*.435+.13),span,.32,.23,color).Name="Office"
    if k%3==0 then lit(x+side*(w*.5+.09),y-3,z,.22,.38,w*.67,color) end
   end
  end
  for _,s in {-1,1} do
   p(x+r*.36*s,h*.5,z,r*.103,h+6,r*1.02,index%2==0 and bone or bronze)
  end
  local antenna=8+rnd:NextNumber()*22
  p(x,h+antenna/2,z,1.16,antenna,1.16,slate)
  lit(x,h+antenna,z,1.28,1.58,1.28,"ff6040")
 end
 for i,v in ipairs({{-160,-47,43,110},{-220,-108,53,175},{-255,-12,45,94},{-169,119,63,148},{-259,178,53,190},{-116,-191,38,71},{-191,-248,76,138},{183,-153,67,180},{265,-233,44,138},{225,-57,37,85},{155,81,44,138},{218,143,54,178},{301,121,68,99},{96,261,40,74},{-180,299,48,85}}) do
  spire(v[1],v[2],v[3],v[4],i)
 end
 for _,v in {{-160,-47,-220,-108,62},{-169,119,-259,178,83},{183,-153,265,-233,89},{155,81,218,143,63},{218,143,301,121,48}} do
  local a=base+V(v[1],v[5],v[2]) local b=base+V(v[3],v[5],v[4])
  for k=-1,1 do
   local beam=p(0,0,0,11,k==0 and 5 or .36,(a-b).Magnitude,k==0 and glass or ice,k==0 and mat.Metal or mat.Neon)
   beam.CFrame=F((a+b)*.5,b)*F(0,k*2.7,0)
  end
 end
end
terrace() tower() city()
return model
