local V,F,A,C=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromHex
local run=game:GetService("RunService")
local base=V(0,1600,0)
local deck=12+(workspace:GetAttribute("SuiteLevels") or 5)*14
local ink,bone,copper,ice,rose="10212c","d2d3bb","a26b41","78eee6","ff598d"
local actors,windows,meters={},{},{}
local server=run:IsServer()
local street=server and Instance.new("Folder") or workspace:WaitForChild("Night shift")
if server then street.Name="Night shift" street:SetAttribute("Epoch",workspace:GetServerTimeNow()) end
local function clock()return workspace:GetServerTimeNow()-street:GetAttribute("Epoch") end
local function make(size,c,glow,ball)
 local p=Instance.new("Part")
 p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false p.CastShadow=false
 p.Size=size p.Color=C(c) p.Material=glow and Enum.Material.Neon or Enum.Material.Metal
 if ball then p.Shape=Enum.PartType.Ball end
 return p
end
local function vlen(v) return math.sqrt(v.X*v.X+v.Y*v.Y+v.Z*v.Z) end
local function vunit(v) local m=vlen(v) return m>1e-5 and v/m or V(0,0,1) end
local function actor(role,x,y,z,dx,dz,paint,phase,route)
 local a={role=role,origin=base+V(x,y,z),delta=V(dx,0,dz),phase=phase,parts={},arms={},feet={},water={}}
 if route then
  local pts={}
  for _,p in route.points do table.insert(pts,base+V(p[1],y,p[2])) end
  local segs,total={},0
  local speed=route.speed or 5.5
  local dwell=route.dwell or 3.5
  for i=1,#pts do
   local p0,p1=pts[i],pts[i%#pts+1]
   local moveT=math.max(.5,vlen(p1-p0)/speed)
   table.insert(segs,{p0=p0,p1=p1,moveT=moveT,dwell=dwell,start=total,look=route.look and route.look[i]})
   total+=moveT+dwell
  end
  a.route={segs=segs,total=total}
  a.origin=pts[1]
 end
 local id=role..(#actors+1)
 local m=server and Instance.new("Model") or street:WaitForChild(id)
 if server then
  m.Name=id m.ModelStreamingMode=Enum.ModelStreamingMode.Persistent
  a.root=make(V(.1,.1,.1),ink) a.root.Name="Origin" a.root.Transparency=1
  a.root.Parent=m m.PrimaryPart=a.root m.Parent=street
 else a.root=m:WaitForChild("Origin") end
 local function joint(name,size,c,lit,orb,offset)
  if not server then return m:WaitForChild(name):WaitForChild("Pose") end
  local p=make(size,c,lit,orb) p.Name=name p.Parent=m
  p.Anchored=false p.Massless=true
  local j=Instance.new("Weld") j.Name="Pose" j.C0=offset or F() j.Part0=a.root j.Part1=p j.Parent=p
  return j
 end
 local function piece(x0,y0,z0,w,h,d,c,lit,orb)
  table.insert(a.parts,joint("Shell"..(#a.parts+1),V(w,h,d),c,lit,orb,F(x0,y0,z0)))
 end
 piece(0,2.44,0,1.4,1.62,.92,ink)
 piece(0,2.76,-.07,1.66,1.07,1,paint)
 piece(0,2.8,-.6,.7,.14,.08,phase%2==0 and ice or rose,true)
 piece(0,3.54,0,.47,.54,.53,copper)
 piece(0,4.24,0,1.92,1.48,1.65,paint,false,true)
 piece(0,4.24,-.56,1.78,1.12,.8,ink,false,true)
 for _,s in {-1,1} do
  piece(.34*s,4.29,-.95,.18,.33,.13,role=="inspect" and rose or ice,true,true)
  piece(.94*s,4.17,0,.21,.6,.62,copper)
  a.arms[s]=joint("Arm"..s,V(.45,1.58,.51),paint)
  local servo=s==1 and (role=="walk" or role=="sweep" or role=="garden" or role=="courier" or role=="inspect")
  a.feet[s]=joint(servo and "Servo_"..role or "Foot"..s,V(.53,1.63,.69),ink)
 end
 if role=="courier" or (role=="walk" and phase%2==0) then
  piece(0,2.77,.6,1.28,1.28,.47,copper)
  piece(0,3.1,.88,.84,.16,.11,role=="courier" and "ffb971" or ice,true)
  piece(0,4.76,-.07,1.56,.22,1.59,paint)
 end
 if role=="inspect" then
  piece(0,4.96,0,.18,.42,.18,copper)
  piece(0,5.22,0,.26,.26,.26,rose,true,true)
 end
 if role=="sweep" then a.mop=joint("Mop",V(.12,3,.12),copper) a.pad=joint("Pad",V(1.7,.26,.56),bone)
 elseif role=="garden" then
  piece(0,2.11,-.86,.99,.73,1.37,copper)
  for i=1,7 do a.water[i]=joint("Drop"..i,V(.1,.18,.1),ice,true,true) end
 end
 table.insert(actors,a)
end
local function patrol(role,paint,phase,points,speed,dwell,look)
 actor(role,points[1][1],0,points[1][2],0,1,paint,phase,{points=points,speed=speed,dwell=dwell,look=look})
end
for n=1,8 do
 actor("dance",((n-1)%4)*8-12,deck,66+math.floor((n-1)/4)*8,0,0,({rose,bone,"58aba5",copper})[1+n%4],n)
end
actor("dj",0,deck+.71,84,0,0,"725ab1",0)
-- Asymmetric sakura plaza strollers, commuters, couriers, sweepers, gardeners and inspectors.
-- All waypoints stay clear of lamps, sakura parks, street food, chess terrace, benches and viaduct portal.
local pal={bone,"d8d2bb","ad7243","397578","718295","c98a9b","628ea2","8b6c5c"}
patrol("walk",pal[1],1,{{-11,-86},{-11,-38},{11,-38},{11,-86}},5.4,3.2)
patrol("walk",pal[2],4,{{7,-38},{7,-84},{-7,-84},{-7,-38}},4.9,2.8)
patrol("walk",pal[3],7,{{19,-40},{84,-40},{84,-86},{19,-86}},5.2,3.6)
patrol("walk",pal[4],11,{{84,-86},{84,-40},{20,-40},{20,-86}},4.8,3.0)
patrol("walk",pal[5],14,{{-39,-40},{-39,-88},{-49,-88},{-49,-40}},5.0,3.4)
patrol("walk",pal[6],18,{{-42,-36},{-12,-36},{8,-36},{-12,-37}},4.6,4.2)
patrol("walk",pal[7],21,{{-13,-40},{-13,-68},{-41,-68},{-41,-40}},4.7,3.5)
patrol("walk",pal[8],25,{{-44,-88},{-38,-88},{-38,-37},{13,-37},{13,-88},{83,-88}},5.3,2.5)
patrol("walk",pal[2],29,{{12,-90},{44,-90},{44,-108},{12,-108}},4.5,3.8)
patrol("walk",pal[4],33,{{-38,-88},{-28,-88},{-28,-112},{-38,-112}},4.6,3.8)
patrol("courier",copper,2,{{9,-112},{9,-88},{5,-37},{14,-37},{14,-88}},7.4,2.2)
patrol("courier","ad7243",9,{{6,-112},{6,-88},{-4,-86},{-4,-37},{-42,-36},{-4,-37}},7.1,2.6)
patrol("courier",bone,16,{{-6,-37},{-42,-37},{-42,-86},{-6,-86}},6.8,2.4)
patrol("courier","628ea2",23,{{85,-42},{85,-91},{45,-91},{45,-112},{14,-112},{14,-91}},7.2,2.0)
patrol("sweep",copper,3,{{0,-39},{0,-84},{5,-84},{5,-39}},3.6,2.0)
patrol("sweep","d8d2bb",10,{{-28,-36},{12,-36}},3.4,2.4)
patrol("sweep",copper,17,{{-45,-41},{-45,-80}},3.5,2.2)
patrol("sweep","718295",24,{{84,-46},{84,-78}},3.3,2.5)
patrol("garden","4d8c65",5,{{19,-46},{19,-62}},3.1,6.5,{V(1,0,0),V(1,0,0)})
patrol("garden","58aba5",12,{{26,-86},{46,-86}},3.0,6.2,{V(0,0,1),V(0,0,1)})
patrol("garden","4d8c65",19,{{83,-46},{83,-64}},3.1,6.4,{V(-1,0,0),V(-1,0,0)})
patrol("garden","58aba5",26,{{-49,-42},{-49,-57}},3.0,6.8,{V(-1,0,0),V(-1,0,0)})
patrol("garden","4d8c65",31,{{-14,-44},{-14,-60}},2.9,6.5,{V(-1,0,0),V(-1,0,0)})
patrol("inspect","c98a9b",6,{{18,-52},{18,-72},{34,-86}},4.2,5.0)
patrol("inspect",bone,13,{{-50,-36},{-36,-36},{-36,-44}},4.0,5.2)
patrol("inspect","d8d2bb",20,{{-10,-35},{10,-35}},3.8,4.8)
patrol("inspect","628ea2",27,{{-14,-50},{-14,-66},{-34,-66}},4.1,5.4)
patrol("inspect","c98a9b",34,{{-88,-44},{-88,-62},{-52,-62}},4.2,5.0)
for j,v in {{-160,-47,-220,-108,62},{-169,119,-259,178,83},{183,-153,265,-233,89},{155,81,218,143,63},{218,143,301,121,48}} do
 actor("walk",(v[1]+v[3])/2,v[5]+2.9,(v[2]+v[4])/2,(v[1]-v[3])*.21,(v[2]-v[4])*.21,bone,j)
end
-- Separate paths through the public aisles, clear of the service terminals.
for i,z in {-256,-60,136} do
 actor("walk",-396.5,100,z+4.5,12.5,0,({bone,"628ea2","ad7243"})[i],i*2)
 actor("walk",-396.5,100,z+7.5,-12.5,0,({"477879",copper,"9385ab"})[i],i*2+1)
end
local function animate(a,t)
 local pace=t*.25+a.phase
 local dance=a.role=="dance" or a.role=="dj"
 local gardener=a.role=="garden"
 local watering=gardener and not a.route
 local scanning=false
 local x=dance and math.sin(t*math.pi*2+a.phase)*.38 or 0
 local step=dance and math.sin(t*math.pi*4+a.phase) or math.sin(t*8+a.phase)
 local pos=a.origin+(gardener and V() or a.delta*math.sin(pace))
 local cf
 if dance then
  cf=F(pos+V(x,.21+.2*step,0))*A(.1,math.pi+.55*step+(a.role=="dj" and math.pi or 0),-.4*x)
 elseif a.route then
  local rt=a.route
  local cycle=(t+a.phase*2.3)%rt.total
  local seg=rt.segs[1]
  for _,s in rt.segs do
   if cycle>=s.start and cycle<s.start+s.moveT+s.dwell then seg=s break end
  end
  local localT=cycle-seg.start
  local dir=vunit(seg.p1-seg.p0)
  if localT<seg.moveT then
   local u=localT/seg.moveT
   local ease=u*u*(3-2*u)
   pos=seg.p0+(seg.p1-seg.p0)*ease
   local ramp=math.min(1,math.min(u,1-u)*6)
   step=math.sin(t*(a.role=="courier" and 10.5 or 8)+a.phase)*ramp
  else
   pos=seg.p1
   step=0
   local dwellT=localT-seg.moveT
   if gardener then
    watering=true
    if seg.look then dir=vunit(seg.look) end
   else
    scanning=a.role=="inspect"
    local yaw=math.sin(dwellT*1.3+a.phase)*(scanning and .65 or .32)
    dir=V(dir.X*math.cos(yaw)-dir.Z*math.sin(yaw),0,dir.X*math.sin(yaw)+dir.Z*math.cos(yaw))
   end
  end
  cf=F(pos+V(0,.1*math.abs(step),0),pos+dir)
 else
  local direction=a.delta.Unit
  if not gardener then
   -- Slow the stride at each end and turn on the spot instead of flipping.
   local speed=math.cos(pace)
   local turn=.5*math.pi*(1-math.clamp(speed*5,-1,1))
   direction=direction*math.cos(turn)+V(-direction.Z,0,direction.X)*math.sin(turn)
   step*=math.min(1,math.abs(speed)*2)
  end
  cf=F(pos+V(0,.1*math.abs(step),0),pos+direction)
 end
 a.root.CFrame=cf
 a.placed=true
 for s,p in a.arms do
  local swing=dance and 1.99+step*s*.9 or watering and 1.12 or scanning and .45+math.sin(t*3+s)*.18 or step*s*.55
  if s==1 and a.mop then swing=.7 end
  p.C0=F(s*.97,3.11,0)*A(swing,0,s*.22)*F(0,-.74,0)
  a.feet[s].C0=F(s*.42,1.69,0)*A((watering or scanning) and 0 or -step*s*.37,0,0)*F(0,-.82,0)
 end
 if a.mop then
  a.mop.C0=F(1.13,1.45,-1.7)*A(.36,0,step*.3)
  a.pad.C0=a.mop.C0*F(0,-1.35,0)*A(0,0,-step*.3)
 elseif gardener then
  for i,p in a.water do
   if watering then
    local u=(t*1.7+i/7)%1
    p.C0=F(0,2.24+7*u-6*u*u,-1.47-u*6)
   else
    p.C0=F(0,2.11,-.86)
   end
  end
 end
end
if server then
 for _,a in (workspace:GetAttribute("AsterMap") and workspace:WaitForChild("Map") or workspace):WaitForChild("Aster Valley"):GetDescendants() do if a.Name=="Office" then table.insert(windows,a) end end
 -- Server-owned purchasable Companion Bots following players who bought them with Space Credits.
 local pets=Instance.new("Folder") pets.Name="Companion bots" pets.Parent=workspace
 local owned={}
 local petPaint={bone,rose,copper}
 local function makePet(owner,slot)
  local m=Instance.new("Model") m.Name="Companion_"..owner.UserId.."_"..slot
  m.ModelStreamingMode=Enum.ModelStreamingMode.Persistent
  local root=make(V(1.1,.95,1.2),petPaint[slot] or bone) root.Name="Body" root.Parent=m
  m.PrimaryPart=root
  local function sub(size,c,lit,orb,off)
   local p=make(size,c,lit,orb) p.Anchored=false p.Massless=true p.Parent=m
   local j=Instance.new("Weld") j.C0=off j.Part0=root j.Part1=p j.Parent=p
   return j,p
  end
  local visor=sub(V(.95,.46,.32),ink,false,false,F(0,.05,-.52))
  local eyeL=sub(V(.22,.18,.1),slot==2 and rose or ice,true,true,F(-.22,.06,-.66))
  local eyeR=sub(V(.22,.18,.1),slot==2 and rose or ice,true,true,F(.22,.06,-.66))
  local ant=sub(V(.12,.5,.12),copper,false,false,F(0,.68,0))
  local tip=sub(V(.24,.24,.24),"ffb971",true,true,F(0,.96,0))
  local ring=sub(V(.72,.16,.72),ice,true,true,F(0,-.54,0))
  local finL=sub(V(.14,.32,.78),copper,false,false,F(-.68,0,.05))
  local finR=sub(V(.14,.32,.78),copper,false,false,F(.68,0,.05))
  m.Parent=pets
  return {model=m,visor=visor,eyeL=eyeL,eyeR=eyeR,ant=ant,tip=tip,ring=ring,finL=finL,finR=finR}
 end
 local function stepPets(t)
  local players=game.Players and game.Players.GetPlayers and game.Players:GetPlayers() or {}
  local active={}
  for _,pl in players do
   active[pl]=true
   local want=math.clamp(tonumber(pl:GetAttribute("CompanionBots")) or 0,0,3)
   local list=owned[pl]
   if not list and want>0 then list={} owned[pl]=list end
   if list then
    while #list<want do table.insert(list,makePet(pl,#list+1)) end
    while #list>want do local b=table.remove(list) if b then b.model:Destroy() end end
    local c=pl.Character
    local root=c and c.PrimaryPart
    local hide=not root or c:GetAttribute("Flying")
    for k,b in list do
     if hide then
      b.model.PrimaryPart.CFrame=F(0,1500,0)
     else
      local ang=t*1.35+k*2.1
      local bob=.38*math.sin(t*3.2+k)
      local goal=root.Position+V(math.cos(ang)*3.2,2.4+bob,math.sin(ang)*3.2)
      local bank=math.sin(t*2.1+k)*.18
      local nod=math.sin(t*1.9+k)*.14
      b.model.PrimaryPart.CFrame=F(goal,root.Position+V(0,1.7+bob*.4,0))*A(nod,0,bank)
      local flap=math.sin(t*8.5+k)*.32
      b.finL.C0=F(-.68,0,.05)*A(0,0,.22+flap)
      b.finR.C0=F(.68,0,.05)*A(0,0,-.22-flap)
      local sway=math.sin(t*4.5+k)*.16
      b.ant.C0=F(0,.68,0)*A(0,0,sway)
      b.tip.C0=F(-sway*.25,.96,0)
      b.ring.C0=F(0,-.54-.06*math.sin(t*9+k),0)
     end
    end
   end
  end
  for pl,list in pairs(owned) do
   if not active[pl] then
    for _,b in list do b.model:Destroy() end
    owned[pl]=nil
   end
  end
 end
 local function update()
  local t=clock()
  local beat=math.floor(t*8)
  if #windows>0 then
   local pane=windows[1+(beat*109)%#windows]
   pane.Transparency=pane.Transparency==0 and .91 or 0
  end
  for _,a in actors do animate(a,t) end
  stepPets(t)
 end
 update()
 street.Parent=workspace
 local budget=0
 run.Heartbeat:Connect(function(dt)
  budget+=dt
  if budget<.125 then return end
  budget=0 update()
 end)
 return true
end
for _,a in (workspace:GetAttribute("AsterMap") and workspace:WaitForChild("Map") or workspace):WaitForChild("Aster night market"):GetDescendants() do if a.Name=="Meter" then table.insert(meters,a) end end
-- Spatial, procedural 120 BPM instrumental. Reuse pooled local sounds.
local dj=make(V(.1,.1,.1),ink)
dj.Parent=workspace
dj.Position=base+V(0,deck+5,82) dj.Transparency=1
local function sound(id)
 local a=Instance.new("Sound",dj)
 a.SoundId="rbxasset://sounds/"..id a.RollOffMinDistance=16 a.RollOffMaxDistance=46
 a.RollOffMode=Enum.RollOffMode.Linear
 return a
end
local voices={sound("volume_slider.ogg"),sound("volume_slider.ogg"),sound("volume_slider.ogg"),sound("volume_slider.ogg")}
local kick=sound("action_jump_land.mp3")
local echo=Instance.new("EchoSoundEffect",voices[2]) echo.Delay=.375 echo.Feedback=.18 echo.WetLevel=-13
local function note(a,pitch,volume)
 a.PlaybackSpeed=pitch a.Volume=volume a.TimePosition=0 a:Play()
end
local arp={0,7,12,15,12,7,3,7,0,7,10,14,10,7,3,7}
local roots={0,-4,3,-2}
local last,tick0=-1,0
run.Heartbeat:Connect(function(dt)
 tick0+=dt if tick0<1/32 then return end tick0=0
 local t=clock()
 local eye=workspace.CurrentCamera.CFrame.Position
 local beat=math.floor(t*8)
 if beat~=last then
  last=beat
  if (eye-dj.Position).Magnitude<48 then
   local key=roots[math.floor(beat/16)%4+1]
   if beat%4==0 then note(kick,.67,.24) end
   if beat%4==2 then note(voices[4],.36*2^(key/12),.19) end
   if beat%8~=7 then note(voices[beat%3+1],.86*2^((key+arp[beat%16+1])/12),.09) end
  end
 end
 for i,a in meters do
  local h=3.54+2.5*math.sin(t*math.pi*4+i*.7)
  a.Size=V(.61,h,.65) a.Position=V(a.Position.X,1600+deck+.8+h*.5,82)
 end
 for _,a in actors do
  if not a.placed or (a.origin-eye).Magnitude<350 then animate(a,t) end
 end
end)
return true
