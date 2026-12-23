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
local function actor(role,x,y,z,dx,dz,paint,phase)
 local a={role=role,origin=base+V(x,y,z),delta=V(dx,0,dz),phase=phase,parts={},arms={},feet={},water={}}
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
  piece(.34*s,4.29,-.95,.18,.33,.13,ice,true,true)
  piece(.94*s,4.17,0,.21,.6,.62,copper)
  a.arms[s]=joint("Arm"..s,V(.45,1.58,.51),paint)
  local servo=s==1 and (role=="walk" or role=="sweep" or role=="garden")
  a.feet[s]=joint(servo and "Servo_"..role or "Foot"..s,V(.53,1.63,.69),ink)
 end
 if role=="walk" and phase%2==0 then
  piece(0,2.77,.6,1.28,1.28,.47,copper)
  piece(0,3.1,.88,.84,.16,.11,ice,true)
  piece(0,4.76,-.07,1.56,.22,1.59,paint)
 end
 if role=="sweep" then a.mop=joint("Mop",V(.12,3,.12),copper) a.pad=joint("Pad",V(1.7,.26,.56),bone)
 elseif role=="garden" then
  piece(0,2.11,-.86,.99,.73,1.37,copper)
  for i=1,7 do a.water[i]=joint("Drop"..i,V(.1,.18,.1),ice,true,true) end
 end
 table.insert(actors,a)
end
for n=1,8 do
 actor("dance",((n-1)%4)*8-12,deck,66+math.floor((n-1)/4)*8,0,0,({rose,bone,"58aba5",copper})[1+n%4],n)
end
actor("dj",0,deck+.71,84,0,0,"725ab1",0)
for _,s in {-1,1} do
 for i=1,4 do actor("walk",s*(29+14*i),0,-62,0,23,({bone,"ad7243","397578","718295"})[i],i+s) end
 actor("sweep",s*20,0,-55,0,24,copper,3+s)
 actor("garden",s*29,0,-64,s*6,0,"4d8c65",2+s)
 actor("walk",s*47,0,-107,31,0,bone,s)
end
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
 local x=dance and math.sin(t*math.pi*2+a.phase)*.38 or 0
 local step=dance and math.sin(t*math.pi*4+a.phase) or math.sin(t*8+a.phase)
 local pos=a.origin+(gardener and V() or a.delta*math.sin(pace))
 local cf
 if dance then
  cf=F(pos+V(x,.21+.2*step,0))*A(.1,math.pi+.55*step+(a.role=="dj" and math.pi or 0),-.4*x)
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
  local swing=dance and 1.99+step*s*.9 or gardener and 1.12 or step*s*.55
  if s==1 and a.mop then swing=.7 end
  p.C0=F(s*.97,3.11,0)*A(swing,0,s*.22)*F(0,-.74,0)
  a.feet[s].C0=F(s*.42,1.69,0)*A(gardener and 0 or -step*s*.37,0,0)*F(0,-.82,0)
 end
 if a.mop then
  a.mop.C0=F(1.13,1.45,-1.7)*A(.36,0,step*.3)
  a.pad.C0=a.mop.C0*F(0,-1.35,0)*A(0,0,-step*.3)
 elseif gardener then
  for i,p in a.water do
   local u=(t*1.7+i/7)%1
   p.C0=F(0,2.24+7*u-6*u*u,-1.47-u*6)
  end
 end
end
if server then
 for _,a in (workspace:GetAttribute("AsterMap") and workspace:WaitForChild("Map") or workspace):WaitForChild("Aster Valley"):GetDescendants() do if a.Name=="Office" then table.insert(windows,a) end end
 local function update()
  local t=clock()
  local beat=math.floor(t*8)
  if #windows>0 then
   local pane=windows[1+(beat*109)%#windows]
   pane.Transparency=pane.Transparency==0 and .91 or 0
  end
  for _,a in actors do animate(a,t) end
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
