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
 local a={role=role,origin=base+V(x,y,z),delta=V(dx,0,dz),phase=phase,parts={},arms={},feet={},water={},aux={},ants={}}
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
 a.model=m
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
 if role=="cat" then
  local glow=phase%3==0 and rose or phase%3==1 and ice or "ffb971"
  piece(0,1.02,0,.92,.72,1.95,paint)
  piece(0,1.16,-.15,.98,.38,1.25,ink)
  piece(0,1.28,-1.02,.76,.22,.28,glow,true)
  piece(0,1.45,-1.28,.86,.74,.84,paint)
  piece(0,1.42,-1.68,.72,.34,.16,ink)
  for _,s in {-1,1} do
   piece(.22*s,1.44,-1.74,.18,.14,.08,glow,true,true)
   piece(.28*s,1.95,-1.18,.2,.34,.22,copper)
   piece(.28*s,2.04,-1.22,.12,.16,.12,glow,true)
   a.arms[s]=joint("PawF"..s,V(.24,.88,.26),ink)
   a.feet[s]=joint(s==1 and "Servo_cat" or "PawB"..s,V(.24,.88,.26),ink)
  end
  a.tail=joint("Tail",V(.16,.16,1.35),paint)
  a.tailTip=joint("TailTip",V(.18,.18,.34),glow,true)
 else
  -- Sleek armored industrial sci-fi robot chassis
  local accent=role=="inspect" and rose or (role=="courier" or role=="helper") and "ffb971" or phase%2==0 and ice or rose
  piece(0,2.22,0,1.18,1.12,.76,ink)
  piece(0,2.86,-.04,1.62,1.16,1.04,paint)
  piece(0,3.14,-.48,1.22,.46,.22,ink)
  piece(0,2.92,-.62,.62,.16,.1,accent,true)
  piece(0,3.58,0,.52,.42,.52,copper)
  piece(0,4.28,-.04,1.68,1.22,1.44,paint)
  piece(0,4.34,-.64,1.46,.62,.36,ink)
  piece(0,4.96,-.04,1.22,.22,1.12,copper)
  for _,s in {-1,1} do
   piece(.34*s,4.36,-.84,.24,.18,.08,accent,true,true)
   piece(.92*s,4.26,0,.22,.56,.58,copper)
   piece(1.02*s,3.26,0,.54,.36,.72,copper)
   a.arms[s]=joint("Arm"..s,V(.42,1.56,.46),paint)
   local servo=s==1 and (role=="walk" or role=="sweep" or role=="garden" or role=="courier" or role=="inspect" or role=="helper")
   a.feet[s]=joint(servo and "Servo_"..role or "Foot"..s,V(.5,1.64,.66),ink)
  end
  if role=="helper" then
   -- Multi-arm industrial helper bot: 2 extra upper/lower mechanical arms + 3 animated antennas + rotating crest!
   for _,s in {-1,1} do
    a.aux[s]=joint("AuxArm"..s,V(.32,1.48,.34),copper)
    a.aux[s*2]=joint("AuxTip"..s,V(.34,.34,.34),s<0 and ice or "ffb971",true,true)
   end
   for k=1,3 do
    a.ants[k]=joint("Ant"..k,V(.1,1.05+k*.28,.1),k==2 and bone or copper)
    a.ants[k+3]=joint("AntTip"..k,V(.24,.24,.24),k==1 and ice or k==2 and rose or "ffb971",true,true)
   end
   a.dish=joint("SensorDish",V(.95,.18,.55),bone)
  elseif role=="courier" or (role=="walk" and phase%2==0) then
   piece(0,2.82,.64,1.28,1.26,.48,copper)
   piece(0,3.16,.92,.84,.16,.11,accent,true)
   piece(0,4.88,-.07,1.42,.18,1.34,paint)
  end
  if role=="inspect" then
   piece(0,5.16,0,.16,.44,.16,copper)
   piece(0,5.44,0,.28,.28,.28,rose,true,true)
  end
  if role=="sweep" then a.mop=joint("Mop",V(.12,3,.12),copper) a.pad=joint("Pad",V(1.7,.26,.56),bone)
  elseif role=="garden" then
   piece(0,2.11,-.86,.99,.73,1.37,copper)
   for i=1,7 do a.water[i]=joint("Drop"..i,V(.1,.18,.1),ice,true,true) end
  end
 end
 table.insert(actors,a)
end
local function patrol(role,paint,phase,points,speed,dwell,look,yOff)
 actor(role,points[1][1],yOff or 0,points[1][2],0,1,paint,phase,{points=points,speed=speed,dwell=dwell,look=look})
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
-- 6 Server-side wandering Cyber-Cats roaming the Sakura Plaza, Street Food, Chess & Zen Garden.
patrol("cat","e8d9bd",3,{{-52,-36},{-42,-36},{-42,-48},{-48,-56}},4.4,5.5)
patrol("cat","c98a9b",8,{{18,-44},{18,-66},{28,-86},{18,-78}},4.6,5.0)
patrol("cat","1d2b3a",14,{{42,-92},{46,-106},{36,-108},{36,-92}},4.2,6.0)
patrol("cat",bone,21,{{-14,-44},{-14,-66},{-36,-66},{-36,-44}},4.5,5.2)
patrol("cat",copper,27,{{-10,-36},{10,-36},{10,-52},{-10,-52}},4.3,4.8)
patrol("cat","d8d2bb",33,{{-46,-66},{-46,-88},{-34,-88},{-34,-66}},4.4,5.6)
-- 6 Multi-Arm Animated Helper Bots (Plaza, Bay Registry & Dry Docks Hangar Concourse)
patrol("helper",bone,4,{{13,-40},{13,-56}},3.8,5.8)
patrol("helper",copper,11,{{-45,-42},{-45,-62}},3.6,6.0)
patrol("helper","d8d2bb",18,{{36,-386},{52,-400}},3.4,5.5)
patrol("helper",copper,24,{{-200,-485},{-144,-485}},4.2,4.5,nil,-68)
patrol("helper",bone,30,{{-28,-485},{28,-485}},4.0,4.5,nil,-68)
patrol("helper","628ea2",36,{{140,-485},{196,-485}},4.2,4.5,nil,-68)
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
 local chatting=false
 local chatUntil=a.model and (a.model:GetAttribute("ChatUntil") or 0) or 0
 if chatUntil>t then
  chatting=true
  step=0
  local lookAt=a.model:GetAttribute("ChatLook")
  if lookAt then
   local d=V(lookAt.X-pos.X,0,lookAt.Z-pos.Z)
   if vlen(d)>.05 then cf=F(pos,pos+vunit(d)) end
  end
 end
 a.root.CFrame=cf
 a.placed=true
 a.pos=pos
 if a.role=="cat" then
  local sit=step==0
  local trot=sit and 0 or math.sin(t*11+a.phase)*.55
  for s,p in a.arms do
   p.C0=F(s*.36,.52,-.68)*A(sit and -.35 or trot*s,0,0)
   a.feet[s].C0=F(s*.36,.52,.66)*A(sit and .45 or -trot*s,0,0)
  end
  local wag=math.sin(t*(sit and 4.2 or 6.5)+a.phase)*.55
  a.tail.C0=F(0,1.25,1.02)*A(.55,wag,0)*F(0,0,.58)
  a.tailTip.C0=a.tail.C0*F(0,0,.74)
  return
 end
 for s,p in a.arms do
  local swing=dance and 1.99+step*s*.9 or chatting and (s==1 and 1.45+math.sin(t*7+a.phase)*.45 or .35) or watering and 1.12 or scanning and .45+math.sin(t*3+s)*.18 or step*s*.55
  if a.role=="helper" and step==0 then swing=1.1+math.sin(t*6.5+s*1.8+a.phase)*.65 end
  if s==1 and a.mop then swing=.7 end
  p.C0=F(s*.97,3.11,0)*A(swing,0,s*(chatting and .45 or .22))*F(0,-.74,0)
  a.feet[s].C0=F(s*.42,1.69,0)*A((watering or scanning or chatting) and 0 or -step*s*.37,0,0)*F(0,-.82,0)
 end
 if a.role=="helper" then
  local busy=step==0 or chatting
  for _,s in {-1,1} do
   local aSwing=busy and (.85+math.sin(t*9.2+s*2.1+a.phase)*.75) or (.35+math.sin(t*4+s)*.25)
   local aRoll=s*(.45+math.cos(t*7.4+s+a.phase)*.32)
   local armCF=F(s*.76,3.55,.32)*A(aSwing,s*.35,aRoll)*F(0,-.62,0)
   a.aux[s].C0=armCF
   a.aux[s*2].C0=armCF*F(0,-.76,0)
  end
  for k=1,3 do
   local whip=math.sin(t*(5.5+k*1.7)+a.phase+k)*(busy and .42 or .18)
   local bx=(k-2)*.48
   local antCF=F(bx,5.08,.12)*A(whip*.7,0,whip)
   a.ants[k].C0=antCF*F(0,.52+k*.14,0)
   a.ants[k+3].C0=antCF*F(0,1.08+k*.28,0)
  end
  if a.dish then a.dish.C0=F(0,5.28,-.15)*A(.2,t*2.6+a.phase,0) end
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
 local banter={
  "Did you see AX-900 dock?",
  "Sakura petals look incredible today.",
  "Ramen at Aster Noodle smells great!",
  "Servo #4 needs more oil...",
  "Watch the West Viaduct clearance!",
  "Have you seen the cyber-cat by the pool?",
  "Battery at 96% — still need espresso.",
  "Rooftop DJ is running 120 BPM!",
  "Bay 03 diagnostics complete.",
  "Check the live server leaderboard!",
  "Want a match at Chess Plaza?",
  "Starlight Observatory view is clear.",
  "T1 Metro is right on schedule.",
  "Hello citizen! All systems nominal.",
  "BEEP-BOP! Hydraulic pressure optimal.",
  "Antennas picking up orbital chatter!",
 }
 local nextBanter=0
 local seed=17
 local function pickLine()
  seed=(seed*1103515245+12345)%2147483648
  return banter[seed%#banter+1]
 end
 local function stepBanter(t)
  if t<nextBanter then return end
  nextBanter=t+2.2
  local social={}
  for _,a in actors do
   if a.pos and (a.role=="walk" or a.role=="helper" or a.role=="inspect" or a.role=="courier") and (a.model:GetAttribute("ChatUntil") or 0)<t then
    table.insert(social,a)
   end
  end
  for i=1,#social do
   local a=social[i]
   if (a.model:GetAttribute("ChatUntil") or 0)>=t then continue end
   for j=i+1,#social do
    local b=social[j]
    if (b.model:GetAttribute("ChatUntil") or 0)>=t then continue end
    if vlen(a.pos-b.pos)<9.5 then
     local untilT=t+4.5
     a.model:SetAttribute("ChatLine",pickLine())
     a.model:SetAttribute("ChatLook",b.pos)
     a.model:SetAttribute("ChatUntil",untilT)
     b.model:SetAttribute("ChatLine",pickLine())
     b.model:SetAttribute("ChatLook",a.pos)
     b.model:SetAttribute("ChatUntil",untilT)
     break
    end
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
  stepBanter(t)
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
local mapRoot=workspace:GetAttribute("AsterMap") and workspace:WaitForChild("Map") or workspace
local marketFolder=mapRoot:WaitForChild("Aster night market")
for _,a in marketFolder:GetDescendants() do if a.Name=="Meter" then table.insert(meters,a) end end
-- Live animated Cyberpunk City Billboards (richest player, station telemetry & promos).
local boards,blinkers={},{}
local valleyFolder=mapRoot:FindFirstChild("Aster Valley")
local dbFolder=valleyFolder and valleyFolder:FindFirstChild("DynamicBillboards")
if dbFolder then
 for _,d in dbFolder:GetDescendants() do
  if d.Name=="DynamicScreen" then
   local gui=d:FindFirstChild("LiveDisplay")
   local bg=gui and gui:FindFirstChild("BG")
   if bg then
    table.insert(boards,{phase=d:GetAttribute("BillboardPhase") or 0,
     banner=bg:FindFirstChild("Banner"),headline=bg:FindFirstChild("Headline"),
     subline=bg:FindFirstChild("Subline"),ticker=bg:FindFirstChild("Ticker")})
   end
  elseif d:GetAttribute("BlinkGroup") then
   table.insert(blinkers,{part=d,group=d:GetAttribute("BlinkGroup")})
  end
 end
end
local nextBoardTick=0
local blinkCols={C(ice),C(rose),C("ffb971"),C("a8ff78")}
local function stepBillboards(t)
 if #boards==0 and #blinkers==0 then return end
 local pulse=math.floor(t*3)
 for _,b in blinkers do
  b.part.Color=blinkCols[(pulse+b.group)%#blinkCols+1]
 end
 if t<nextBoardTick then return end
 nextBoardTick=t+.5
 local richName,richVal="ASTER CITIZEN",0
 local pList=game.Players and game.Players.GetPlayers and game.Players:GetPlayers() or {}
 for _,pl in pList do
  local total=(tonumber(pl:GetAttribute("Credits")) or 0)+(tonumber(pl:GetAttribute("Bank")) or 0)
  if total>=richVal then richVal=total richName="@"..pl.Name end
 end
 local slideBase=math.floor(t/5.5)
 local flash=math.floor(t*2)%2==0
 for _,bd in boards do
  local idx=(slideBase+bd.phase)%4
  if idx==0 then
   if bd.banner then bd.banner.Text=flash and "★   RICHEST CITIZEN ON SERVER   ★" or "◆   ORBIT BANK TOP WEALTH   ◆" bd.banner.TextColor3=C("ffb971") end
   if bd.headline then bd.headline.Text=richName.."\n"..tostring(richVal).." SC" bd.headline.TextColor3=C(ice) end
   if bd.subline then bd.subline.Text="DEPOSIT CREDITS AT ORBIT BANK TO CLIMB THE BOARD" end
   if bd.ticker then bd.ticker.BackgroundColor3=C(flash and "ffb971" or ice) end
  elseif idx==1 then
   if bd.banner then bd.banner.Text="★   ASTER HEIGHTS LIVE TELEMETRY   ★" bd.banner.TextColor3=C(ice) end
   if bd.headline then bd.headline.Text=#pList.." PILOTS ONLINE\n48 BOTS • 6 CYBER-CATS" bd.headline.TextColor3=C(rose) end
   if bd.subline then bd.subline.Text="4 T1 TRAINS ACTIVE  •  8 ASTEROID ROVERS ON PATROL" end
   if bd.ticker then bd.ticker.BackgroundColor3=C(flash and rose or ice) end
  elseif idx==2 then
   if bd.banner then bd.banner.Text="★   SAKURA PLAZA & STREET FOOD   ★" bd.banner.TextColor3=C(rose) end
   if bd.headline then bd.headline.Text="ASTER NOODLE\n& ORBIT BAO" bd.headline.TextColor3=C("ffb971") end
   if bd.subline then bd.subline.Text="OPEN-AIR CAFE  •  CHESS PLAZA  •  STARLIGHT OBSERVATORY" end
   if bd.ticker then bd.ticker.BackgroundColor3=C(flash and "ffb971" or rose) end
  else
   if bd.banner then bd.banner.Text="★   NEW AT VECTOR PARTS   ★" bd.banner.TextColor3=C("a8ff78") end
   if bd.headline then bd.headline.Text="COMPANION BOTS\n950 SPACE CREDITS" bd.headline.TextColor3=C(ice) end
   if bd.subline then bd.subline.Text="BUY UP TO 3 ANIMATED HOVER-BOTS AT VECTOR PARTS (T1)" end
   if bd.ticker then bd.ticker.BackgroundColor3=C(flash and ice or "ffb971") end
  end
 end
end
-- Client-side distance-culled 120 BPM Rooftop + Zen Fountain AnimTag loop.
local animProps={}
local function collectAnims(folder)
 if not folder or not folder.GetDescendants then return end
 for _,d in folder:GetDescendants() do
  local tag=d.GetAttribute and d:GetAttribute("AnimTag")
  if tag=="Turntable" or tag=="SpotSweep" or tag=="BassPulse" or tag=="Ripple" then
   local isModel=d.IsA and d:IsA("Model")
   local origin=d:GetAttribute("AnimOrigin")
   if not origin then origin=isModel and d:GetPivot() or d.CFrame end
   local pos=origin and origin.Position
   if pos then
    local glows={}
    if tag=="BassPulse" and isModel and d.GetDescendants then
     for _,c in d:GetDescendants() do
      if (not c.IsA or c:IsA("BasePart")) and c.Transparency~=1 then
       table.insert(glows,{p=c,trans=c.Transparency or 0})
      end
     end
    end
    table.insert(animProps,{
     inst=d,tag=tag,isModel=isModel,origin=origin,pos=pos,glows=glows,
     phase=tonumber(d:GetAttribute("AnimPhase")) or 0,
     trans=tonumber(d:GetAttribute("AnimTrans")) or d.Transparency or 0,
     cull=tag=="Ripple" and 200 or 180,
    })
   end
  end
 end
end
collectAnims(marketFolder)
collectAnims(valleyFolder)
local function stepAnims(t,eye)
 if #animProps==0 then return end
 local kickPhase=(t*2)%1
 local kickPulse=math.exp(-kickPhase*6.5)
 for _,p in animProps do
  if not p.inst.Parent then continue end
  if vlen(p.pos-eye)<p.cull then
   local tag=p.tag
   local ph=p.phase
   if tag=="Turntable" then
    local cf=p.origin*A(0,t*math.pi*2+ph,0)
    if p.isModel then p.inst:PivotTo(cf) else p.inst.CFrame=cf end
   elseif tag=="SpotSweep" then
    local cf=p.origin*A(math.sin(t*math.pi+ph)*.28,math.cos(t*math.pi*.5+ph)*.52,0)
    if p.isModel then p.inst:PivotTo(cf) else p.inst.CFrame=cf end
   elseif tag=="BassPulse" then
    if p.isModel then
     p.inst:PivotTo(p.origin*F(0,0,-kickPulse*.16))
     for _,g in p.glows do
      if g.p.Parent then g.p.Transparency=math.clamp(g.trans+.32*(1-kickPulse),0,.9) end
     end
    else
     p.inst.Transparency=math.clamp(p.trans+.32*(1-kickPulse),0,.95)
    end
   elseif tag=="Ripple" then
    local wave=.5+.5*math.sin(t*2.6-ph*1.35)
    p.inst.Transparency=math.clamp(p.trans+.55*(1-wave),0,.96)
   end
  end
 end
end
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
-- Client-side spatial robotic servo/chirp SFX + diegetic floating speech bubbles for talking robots!
local sfx
pcall(function() sfx=require(script.Parent:WaitForChild("Acoustics",3)) end)
local bubbles={}
local function updateBubble(a,t,dist)
 local line=a.model and a.model:GetAttribute("ChatLine")
 local untilT=a.model and (a.model:GetAttribute("ChatUntil") or 0) or 0
 local active=line and untilT>t and dist<65
 local b=bubbles[a]
 if active then
  if not b then
   local ok,bb=pcall(function()
    local g=Instance.new("BillboardGui")
    g.Name="BotChat" g.Size=UDim2.fromOffset(220,44) g.StudsOffset=V(0,6.2,0)
    g.AlwaysOnTop=false g.MaxDistance=65 g.Adornee=a.root g.Parent=a.root
    local lbl=Instance.new("TextLabel",g)
    lbl.Size=UDim2.fromScale(1,1) lbl.BackgroundColor3=C("0b151f") lbl.BackgroundTransparency=.15
    lbl.TextColor3=C(ice) lbl.Font=Enum.Font.GothamBold lbl.TextScaled=true lbl.BorderSizePixel=0
    Instance.new("UICorner",lbl).CornerRadius=UDim.new(0,8)
    return {gui=g,lbl=lbl,last=0}
   end)
   if ok then b=bb bubbles[a]=b end
  end
  if b then
   b.gui.Enabled=true b.lbl.Text=line
   if sfx and b.last~=untilT and dist<30 then
    b.last=untilT
    sfx.voice(a.root,"tone",.14,1.9+(a.phase%5)*.18,.14,30)
    sfx.voice(a.root,"click",.18,1.5+(a.phase%3)*.22,.16,28)
   end
  end
 elseif b then
  b.gui.Enabled=false
 end
 if sfx and a.role=="helper" and dist<26 and (not a.nextSfx or t>a.nextSfx) then
  a.nextSfx=t+1.6+(a.phase%4)*.4
  sfx.voice(a.root,"click",.15,1.4+(a.phase%4)*.15,.15,26)
  sfx.voice(a.root,"tone",.1,2.1+(a.phase%3)*.25,.12,26)
 end
end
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
  local dist=(a.origin-eye).Magnitude
  if not a.placed or dist<350 then
   animate(a,t)
   if dist<70 then updateBubble(a,t,dist) end
  end
 end
 stepBillboards(t)
 stepAnims(t,eye)
end)
return true
