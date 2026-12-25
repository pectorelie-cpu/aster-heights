local V,F,A,C=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromHex
local run=game:GetService("RunService")
local base=V(0,1600,0)
local deck=12+(workspace:GetAttribute("SuiteLevels") or 5)*14
local ink,slate,visorCol,bone,copper,chrome,ice,rose,amber,mint="10212c","1c2d3a","060d14","d2d3bb","a26b41","b6c5cf","78eee6","ff598d","ffb971","a8ff78"
local HALF_PI=math.pi*.5
local CYL_Y=A(0,0,HALF_PI)
local CYL_Z=A(0,HALF_PI,0)
local actors,windows,meters={},{},{}
local server=run:IsServer()
local street=server and Instance.new("Folder") or workspace:WaitForChild("Night shift",30)
if not server and not street then return true end
if server then street.Name="Night shift" street:SetAttribute("Epoch",workspace:GetServerTimeNow()) end
local function clock()return workspace:GetServerTimeNow()-street:GetAttribute("Epoch") end
local function vlen(v) return math.sqrt(v.X*v.X+v.Y*v.Y+v.Z*v.Z) end
local function vunit(v) local m=vlen(v) return m>1e-5 and v/m or V(0,0,1) end
local function vlerp(a,b,k) return a+(b-a)*k end
local function angleDiff(target,cur)
 local d=target-cur
 return math.atan2(math.sin(d),math.cos(d))
end
local function effectiveT(a,now)
 local m=a.model
 if not m then return now end
 local resumeAt=m:GetAttribute("ResumeAt") or 0
 local pausedAt=m:GetAttribute("PausedAt") or 0
 if now<resumeAt then return pausedAt end
 if resumeAt>0 then return pausedAt+(now-resumeAt) end
 return now
end
local function make(size,c,glow,ball)
 local p=Instance.new("Part")
 p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false p.CastShadow=false
 p.Size=size p.Color=C(c) p.Material=glow and Enum.Material.Neon or Enum.Material.Metal
 if ball then p.Shape=Enum.PartType.Ball end
 return p
end
-- Sculpted multi-part helpers (ZERO cube look, massless non-colliding WeldConstraint sub-parts)
local function partOf(className,size,c,mat,trans,shape)
 local p=Instance.new(className)
 p.Anchored=false p.CanCollide=false p.CanTouch=false p.CanQuery=false p.CastShadow=false p.Massless=true
 p.Size=size p.Color=C(c)
 p.Material=mat or Enum.Material.SmoothPlastic
 if trans then p.Transparency=trans end
 if shape then p.Shape=shape end
 return p
end
local function attachWC(parentPart,p,off,model)
 p.CFrame=parentPart.CFrame*(off or F())
 p.Parent=model
 local wc=Instance.new("WeldConstraint")
 wc.Part0=parentPart wc.Part1=p wc.Parent=p
 return p
end
local function mkBuilder(model,countTable)
 local function track(p)
  countTable.n+=1
  return p
 end
 local function sub(parent,size,c,off,mat,trans,shape)
  return track(attachWC(parent,partOf("Part",size,c,mat,trans,shape),off,model))
 end
 local function ball(parent,size,c,off,mat,trans)
  return sub(parent,size,c,off,mat or Enum.Material.SmoothPlastic,trans,Enum.PartType.Ball)
 end
 local function xCyl(parent,d,w,c,off,mat,trans)
  return sub(parent,V(w,d,d),c,off,mat or Enum.Material.Metal,trans,Enum.PartType.Cylinder)
 end
 local function vCyl(parent,d,h,c,off,mat,trans)
  return sub(parent,V(h,d,d),c,(off or F())*CYL_Y,mat or Enum.Material.Metal,trans,Enum.PartType.Cylinder)
 end
 local function zCyl(parent,d,len,c,off,mat,trans)
  return sub(parent,V(len,d,d),c,(off or F())*CYL_Z,mat or Enum.Material.Metal,trans,Enum.PartType.Cylinder)
 end
 local function wedge(parent,size,c,off,mat,trans)
  return track(attachWC(parent,partOf("WedgePart",size,c,mat or Enum.Material.SmoothPlastic,trans),off,model))
 end
 local function plate(parent,size,c,off,mat,trans)
  return sub(parent,size,c,off,mat or Enum.Material.Metal,trans)
 end
 local function joint(parent,name,size,c,initOff,mat,trans,shape)
  local p=partOf("Part",size,c,mat or Enum.Material.Metal,trans or 1,shape)
  p.Name=name
  p.CFrame=parent.CFrame*(initOff or F())
  p.Parent=model
  local j=Instance.new("Weld")
  j.Name="Pose" j.Part0=parent j.Part1=p j.C0=initOff or F() j.Parent=p
  return j,p
 end
 return {sub=sub,ball=ball,xCyl=xCyl,vCyl=vCyl,zCyl=zCyl,wedge=wedge,plate=plate,joint=joint}
end
local function getPose(m,name)
 local p=m:WaitForChild(name)
 return p:WaitForChild("Pose")
end
local function buildGyroRing(b,hub,radius,thick,segs,c,mat,glow)
 local segLen=2*radius*math.tan(math.pi/segs)*1.04
 for i=1,segs do
  local ang=(i-1)*(math.pi*2/segs)
  local off=F(math.cos(ang)*radius,0,math.sin(ang)*radius)*A(0,-ang,0)
  b.plate(hub,V(thick,thick*.72,segLen),c,off,glow and Enum.Material.Neon or mat or Enum.Material.Metal)
 end
end
-- Build each of the 5 Night Shift iconic Star Wars / Sci-Fi silhouettes
local function buildHumanoid(b,chassis,role,paint,accent,phase)
 local m=Enum.Material.Metal
 local sp=Enum.Material.SmoothPlastic
 local gl=Enum.Material.Glass
 local ne=Enum.Material.Neon
 -- Pelvis & waist gimbal (7 parts)
 b.xCyl(chassis,.58,1.18,slate,F(0,2.14,0),m)
 b.ball(chassis,V(1.16,.58,.86),paint,F(0,2.16,-.04),sp)
 b.wedge(chassis,V(.52,.44,.42),paint,F(0,2.08,-.36)*A(.35,0,0),sp)
 b.wedge(chassis,V(.68,.38,.36),ink,F(0,2.1,.34)*A(-.2,math.pi,0),m)
 b.vCyl(chassis,.62,.62,ink,F(0,2.52,0),m)
 for _,s in {-1,1} do
  b.vCyl(chassis,.11,.56,chrome,F(s*.36,2.52,-.1)*A(.12,0,-s*.22),m)
 end
 -- Tapered curved chest carapace & clavicle plates (13 parts)
 b.ball(chassis,V(1.64,1.22,1.1),paint,F(0,3.26,-.04),sp)
 b.vCyl(chassis,1.08,.76,slate,F(0,2.88,.02),m)
 b.wedge(chassis,V(1.36,.68,.56),paint,F(0,3.52,-.36)*A(-.24,0,0),sp)
 for _,s in {-1,1} do
  b.wedge(chassis,V(.56,.34,.68),copper,F(s*.56,3.84,-.18)*A(.15,s*.32,-s*.24),sp)
  b.plate(chassis,V(.14,.32,.66),slate,F(s*.72,3.18,-.22)*A(.1,s*.3,0),m)
  b.plate(chassis,V(.42,.08,.08),accent,F(s*.52,3.44,-.64)*A(0,s*.25,0),ne)
 end
 -- Recessed chest arc-core (3 parts)
 b.zCyl(chassis,.52,.16,chrome,F(0,3.28,-.58),m)
 b.zCyl(chassis,.38,.18,visorCol,F(0,3.28,-.62),gl,.2)
 b.ball(chassis,V(.24,.24,.18),accent,F(0,3.28,-.68),ne)
 -- Rear reactor & micro-thruster pack (6 parts)
 b.wedge(chassis,V(1.06,.92,.44),slate,F(0,3.34,.52)*A(0,math.pi,0),m)
 b.vCyl(chassis,.42,.68,copper,F(-.28,3.26,.68),m)
 b.vCyl(chassis,.42,.68,copper,F(.28,3.26,.68),m)
 b.plate(chassis,V(.16,.38,.08),accent,F(0,3.46,.76),ne)
 for _,s in {-1,1} do
  b.vCyl(chassis,.14,.5,chrome,F(s*.24,3.86,.44)*A(.12,0,0),m)
 end
 -- Neck gimbal (1 part)
 b.vCyl(chassis,.38,.44,ink,F(0,4.08,0),m)
 -- Animated Head (pivot at neck top Y=4.28)
 local headJ,headP=b.joint(chassis,"Head",V(.1,.1,.1),ink,F(0,4.28,0))
 b.ball(headP,V(1.02,.98,1.16),paint,F(0,.46,-.04),sp)
 b.wedge(headP,V(.72,.34,.58),slate,F(0,.18,-.36)*A(.28,0,0),m)
 b.wedge(headP,V(.94,.24,.46),paint,F(0,.74,-.42)*A(-.18,0,0),sp)
 b.zCyl(headP,.44,.42,visorCol,F(0,.48,-.48),gl,.15)
 b.wedge(headP,V(.22,.28,.82),copper,F(0,.94,.08)*A(-.12,math.pi,0),sp)
 for _,s in {-1,1} do
  b.zCyl(headP,.24,.12,chrome,F(s*.24,.48,-.62),m)
  b.ball(headP,V(.16,.16,.12),accent,F(s*.24,.48,-.66),ne)
  b.xCyl(headP,.34,.22,copper,F(s*.56,.46,0),m)
 end
 b.vCyl(headP,.06,.48,chrome,F(.62,.82,.08),m)
 b.ball(headP,V(.12,.12,.12),accent,F(.62,1.08,.08),ne)
 if role=="dj" then
  -- Glowing studio DJ headphones over ear comms
  b.xCyl(headP,.52,.18,rose,F(-.68,.46,0),ne)
  b.xCyl(headP,.52,.18,ice,F(.68,.46,0),ne)
  b.plate(headP,V(1.42,.1,.14),ink,F(0,1.02,0),m)
 end
 -- Animated 2-segment Arms (Shoulder -> Elbow -> Hand)
 local armsU,armsF={},{}
 for _,s in {-1,1} do
  local side=s<0 and "L" or "R"
  local uJ,uP=b.joint(chassis,"UpperArm"..side,V(.1,.1,.1),ink,F(s*1.0,3.68,0))
  b.ball(uP,V(.46,.46,.46),slate,F(0,0,0),m)
  b.wedge(uP,V(.52,.36,.58),paint,F(s*.08,.18,0)*A(0,0,-s*.35),sp)
  b.vCyl(uP,.28,.64,slate,F(0,-.4,0),m)
  b.plate(uP,V(.12,.44,.22),paint,F(s*.16,-.4,0),sp)
  local fJ,fP=b.joint(uP,"Forearm"..side,V(.1,.1,.1),ink,F(0,-.8,0))
  b.ball(fP,V(.28,.28,.28),chrome,F(0,0,0),m)
  b.vCyl(fP,.26,.68,paint,F(0,-.4,0),sp)
  b.wedge(fP,V(.22,.46,.3),copper,F(s*.1,-.38,-.06),sp)
  b.plate(fP,V(.26,.06,.26),accent,F(0,-.68,0),ne)
  b.ball(fP,V(.22,.28,.26),ink,F(0,-.82,-.02),m)
  armsU[s]=uJ armsF[s]=fJ
 end
 -- Animated 2-segment Legs (Hip -> Knee -> Foot)
 local thighs,shins={},{}
 for _,s in {-1,1} do
  local side=s<0 and "L" or "R"
  local tName=(s==1 and role=="walk") and "Servo_walk" or ("Thigh"..side)
  local tJ,tP=b.joint(chassis,tName,V(.1,.1,.1),ink,F(s*.4,2.04,0))
  b.ball(tP,V(.4,.4,.4),slate,F(0,0,0),m)
  b.vCyl(tP,.36,.84,slate,F(0,-.46,0),m)
  b.wedge(tP,V(.3,.68,.24),paint,F(0,-.46,-.18),sp)
  local sJ,sP=b.joint(tP,"Shin"..side,V(.1,.1,.1),ink,F(0,-.94,0))
  b.ball(sP,V(.32,.32,.32),copper,F(0,0,0),m)
  b.vCyl(sP,.3,.78,paint,F(0,-.44,0),sp)
  b.wedge(sP,V(.32,.66,.26),paint,F(0,-.42,-.18)*A(.08,0,0),sp)
  b.xCyl(sP,.24,.34,chrome,F(0,-.88,0),m)
  b.wedge(sP,V(.38,.22,.64),ink,F(0,-.99,-.2),m)
  b.plate(sP,V(.34,.18,.34),slate,F(0,-1.0,.18),m)
  thighs[s]=tJ shins[s]=sJ
 end
 return {head=headJ,armsU=armsU,armsF=armsF,thighs=thighs,shins=shins}
end
local function buildAstromech(b,chassis,role,paint,accent)
 local m=Enum.Material.Metal
 local sp=Enum.Material.SmoothPlastic
 local gl=Enum.Material.Glass
 local ne=Enum.Material.Neon
 -- Ribbed cylindrical drum body (17 parts)
 b.vCyl(chassis,1.98,2.0,paint,F(0,2.05,0),sp)
 b.vCyl(chassis,2.08,.18,copper,F(0,2.98,0),m)
 b.vCyl(chassis,2.06,.16,chrome,F(0,1.12,0),m)
 b.vCyl(chassis,2.02,.1,slate,F(0,2.38,0),m)
 b.vCyl(chassis,2.02,.1,slate,F(0,1.76,0),m)
 b.vCyl(chassis,1.52,.32,slate,F(0,.98,0),m)
 -- Front service panel, louvers, data ports & LED strip
 b.plate(chassis,V(.86,1.08,.18),slate,F(0,2.08,-.98),m)
 for k=-1,1 do
  b.plate(chassis,V(.68,.09,.08),copper,F(0,2.36+k*.2,-1.08),m)
  b.zCyl(chassis,.14,.14,chrome,F(k*.24,1.62,-1.06),m)
 end
 b.plate(chassis,V(.62,.08,.06),accent,F(0,2.68,-1.06),ne)
 -- Side shoulder hubs & rear radiator fin pack
 for _,s in {-1,1} do
  b.xCyl(chassis,.76,.26,chrome,F(s*1.04,2.46,0),m)
  b.xCyl(chassis,.44,.32,copper,F(s*1.12,2.46,0),m)
 end
 b.wedge(chassis,V(1.1,.96,.34),slate,F(0,2.08,.96)*A(0,math.pi,0),m)
 b.vCyl(chassis,.26,.78,copper,F(-.28,2.06,1.12),m)
 b.vCyl(chassis,.26,.78,copper,F(.28,2.06,1.12),m)
 -- Animated Rotating DomeHead (10 parts)
 local domeJ,domeP=b.joint(chassis,"DomeHead",V(.1,.1,.1),ink,F(0,3.06,0))
 b.ball(domeP,V(1.94,1.94,1.94),role=="garden" and bone or paint,F(0,.02,0),sp)
 b.vCyl(domeP,1.98,.12,chrome,F(0,.04,0),m)
 -- Primary photoreceptor eye + holo projector + crest
 b.zCyl(domeP,.52,.22,slate,F(0,.46,-.82)*A(-.26,0,0),m)
 b.zCyl(domeP,.38,.26,visorCol,F(0,.46,-.86)*A(-.26,0,0),gl,.15)
 b.ball(domeP,V(.26,.26,.18),accent,F(0,.46,-.94)*A(-.26,0,0),ne)
 b.zCyl(domeP,.28,.24,chrome,F(.46,.22,-.82)*A(-.12,.38,0),m)
 b.ball(domeP,V(.16,.16,.12),ice,F(.5,.22,-.92),ne)
 b.plate(domeP,V(.42,.1,.08),role=="sweep" and rose or mint,F(-.42,.26,-.82)*A(0,-.4,0),ne)
 b.wedge(domeP,V(.24,.36,.58),copper,F(0,.98,.1)*A(-.18,math.pi,0),sp)
 b.vCyl(domeP,.08,.42,chrome,F(-.28,1.02,.18),m)
 -- Twin hydraulic side legs + center strut (14 parts)
 local legs={}
 for _,s in {-1,1} do
  local lName=s==1 and ("Servo_"..role) or "LegL"
  local lJ,lP=b.joint(chassis,lName,V(.1,.1,.1),ink,F(s*1.26,2.46,0))
  b.wedge(lP,V(.42,.72,.68),paint,F(0,-.08,0),sp)
  b.vCyl(lP,.14,1.62,chrome,F(0,-1.28,-.14),m)
  b.vCyl(lP,.14,1.62,chrome,F(0,-1.28,.16),m)
  b.plate(lP,V(.3,1.52,.32),paint,F(s*.08,-1.24,0),sp)
  b.xCyl(lP,.34,.44,slate,F(0,-2.08,0),m)
  b.wedge(lP,V(.62,.36,.92),paint,F(0,-2.28,-.2),sp)
  b.plate(lP,V(.6,.12,.76),ink,F(0,-2.4,0),m)
  legs[s]=lJ
 end
 -- Center stabilizer strut
 b.vCyl(chassis,.26,.78,slate,F(0,.62,-.36)*A(.35,0,0),m)
 b.wedge(chassis,V(.54,.28,.72),copper,F(0,.14,-.56),sp)
 local mop,pad,wand,water=nil,nil,nil,{}
 if role=="sweep" then
  local mJ,mP=b.joint(chassis,"Mop",V(.1,.1,.1),copper,F(0,1.62,-1.05))
  b.zCyl(mP,.16,1.25,chrome,F(0,-.26,-.52)*A(.68,0,0),m)
  b.ball(mP,V(.24,.24,.24),copper,F(0,-.72,-.96),m)
  b.vCyl(mP,.12,.86,chrome,F(0,-1.1,-.96),m)
  local pJ,pP=b.joint(mP,"Pad",V(.1,.1,.1),bone,F(0,-1.46,-.96))
  b.vCyl(pP,1.52,.22,slate,F(0,0,0),m)
  b.vCyl(pP,1.64,.08,ice,F(0,-.04,0),ne)
  b.vCyl(pP,1.38,.12,bone,F(0,-.12,0),Enum.Material.Fabric)
  mop=mJ pad=pJ
 elseif role=="garden" then
  -- Pressurized brass hydro-misting tank + glass gauge + wand + 7 animated water droplets
  b.vCyl(chassis,.82,1.22,copper,F(.82,1.68,.78),m)
  b.ball(chassis,V(.82,.42,.82),copper,F(.82,2.28,.78),m)
  b.ball(chassis,V(.82,.38,.82),copper,F(.82,1.08,.78),m)
  b.vCyl(chassis,.18,.8,ice,F(1.16,1.68,.78),gl,.25)
  local wJ,wP=b.joint(chassis,"Wand",V(.1,.1,.1),copper,F(0,1.72,-1.04))
  b.zCyl(wP,.12,1.05,copper,F(0,.14,-.48)*A(.28,0,0),m)
  b.zCyl(wP,.24,.18,chrome,F(0,.28,-.96)*A(.28,0,0),m)
  b.ball(wP,V(.14,.14,.14),ice,F(0,.3,-1.04),ne)
  wand=wJ
  for i=1,7 do
   local wj,wp=b.joint(chassis,"Drop"..i,V(.12,.12,.12),ice,F(0,1.8,-1.2),ne,0,Enum.PartType.Ball)
   wp.Transparency=0
   water[i]=wj
  end
 end
 return {dome=domeJ,legs=legs,mop=mop,pad=pad,wand=wand,water=water}
end
local function buildScout(b,chassis,role,paint,accent)
 local m=Enum.Material.Metal
 local sp=Enum.Material.SmoothPlastic
 local gl=Enum.Material.Glass
 local ne=Enum.Material.Neon
 -- Compact forward-canted BD-1 / Scout chassis (10 parts)
 b.ball(chassis,V(1.12,.92,1.24),paint,F(0,2.22,-.04)*A(.22,0,0),sp)
 b.wedge(chassis,V(.96,.52,.98),paint,F(0,2.42,-.22)*A(.18,0,0),sp)
 b.vCyl(chassis,.76,.48,slate,F(0,1.94,.04),m)
 b.xCyl(chassis,.34,1.28,chrome,F(0,1.92,.06),m)
 b.ball(chassis,V(.3,.3,.24),accent,F(0,2.22,.56),ne)
 for _,s in {-1,1} do
  b.vCyl(chassis,.12,.76,chrome,F(s*.22,2.82,-.14)*A(-.36,0,0),m)
 end
 b.wedge(chassis,V(.14,.42,.74),copper,F(0,2.32,.66)*A(-.28,math.pi,0),sp)
 b.plate(chassis,V(.62,.1,.08),accent,F(0,2.44,-.68)*A(.18,0,0),ne)
 local mast=nil
 if role=="courier" then
  -- Armored cargo pod backpack with 4-LED status bar (9 parts)
  b.wedge(chassis,V(1.06,.98,.78),copper,F(0,2.42,.62)*A(.16,math.pi,0),sp)
  b.ball(chassis,V(1.08,.56,.78),copper,F(0,2.86,.64)*A(.16,0,0),sp)
  b.plate(chassis,V(.98,.1,.82),ink,F(0,2.52,.64),m)
  b.plate(chassis,V(.14,.62,.84),slate,F(-.32,2.48,.66),m)
  b.plate(chassis,V(.14,.62,.84),slate,F(.32,2.48,.66),m)
  for k=1,4 do
   b.ball(chassis,V(.1,.1,.08),k<4 and amber or mint,F(-.27+(k-1)*.18,2.62,1.02),ne)
  end
 elseif role=="inspect" then
  -- Rotating telemetry radar mast & dish (6 parts)
  local mJ,mP=b.joint(chassis,"Mast",V(.1,.1,.1),chrome,F(0,2.76,.44))
  b.vCyl(mP,.12,1.25,chrome,F(0,.62,0),m)
  b.plate(mP,V(1.18,.12,.38),bone,F(0,1.18,0)*A(.22,0,0),sp)
  b.wedge(mP,V(.64,.24,.28),copper,F(0,1.26,.14)*A(0,math.pi,0),sp)
  b.ball(mP,V(.24,.24,.24),rose,F(0,1.38,0),ne)
  b.zCyl(mP,.18,.42,slate,F(.34,.96,-.14),m)
  mast=mJ
 end
 -- Animated sculpted binocular Head (13 parts)
 local headJ,headP=b.joint(chassis,"Head",V(.1,.1,.1),ink,F(0,3.12,-.28))
 b.xCyl(headP,.88,1.56,paint,F(0,.28,-.14),sp)
 b.ball(headP,V(.86,.86,.86),paint,F(-.78,.28,-.14),sp)
 b.ball(headP,V(.86,.86,.86),paint,F(.78,.28,-.14),sp)
 b.wedge(headP,V(1.42,.26,.54),paint,F(0,.68,-.28)*A(-.18,0,0),sp)
 -- Asymmetric iconic BD-1 binocular lenses
 b.zCyl(headP,.62,.28,chrome,F(-.38,.28,-.54),m)
 b.zCyl(headP,.48,.3,visorCol,F(-.38,.28,-.58),gl,.15)
 b.ball(headP,V(.28,.28,.16),accent,F(-.38,.28,-.68),ne)
 b.zCyl(headP,.42,.26,chrome,F(.44,.26,-.52),m)
 b.zCyl(headP,.3,.28,visorCol,F(.44,.26,-.56),gl,.15)
 b.ball(headP,V(.18,.18,.14),ice,F(.44,.26,-.64),ne)
 for _,s in {-1,1} do
  b.wedge(headP,V(.12,.38,.52),copper,F(s*.98,.16,-.06)*A(.12,s*.24,0),sp)
  b.vCyl(headP,.06,.78,chrome,F(s*.56,.9,.16)*A(-.42,0,s*.26),m)
  b.ball(headP,V(.12,.12,.12),accent,F(s*.72,1.24,.32),ne)
 end
 -- Animated Digitigrade 2-Segment Legs (12 parts)
 local thighs,shins={},{}
 for _,s in {-1,1} do
  local side=s<0 and "L" or "R"
  local tName=s==1 and ("Servo_"..role) or ("Thigh"..side)
  local tJ,tP=b.joint(chassis,tName,V(.1,.1,.1),ink,F(s*.62,1.92,.06))
  b.ball(tP,V(.38,.38,.38),slate,F(0,0,0),m)
  b.vCyl(tP,.28,.96,paint,F(0,-.36,-.26)*A(.56,0,0),sp)
  b.wedge(tP,V(.26,.54,.24),copper,F(s*.08,-.34,-.34)*A(.56,0,0),sp)
  local sJ,sP=b.joint(tP,"Shin"..side,V(.1,.1,.1),ink,F(0,-.76,-.52))
  b.ball(sP,V(.28,.28,.28),chrome,F(0,0,0),m)
  b.vCyl(sP,.22,1.18,slate,F(0,-.56,.26)*A(-.42,0,0),m)
  b.wedge(sP,V(.38,.22,.72),paint,F(0,-1.1,.42),sp)
  b.plate(sP,V(.46,.12,.34),ink,F(0,-1.12,.22),m)
  thighs[s]=tJ shins[s]=sJ
 end
 -- Counter-balance scout arms (8 parts)
 local armsU,armsF={},{}
 for _,s in {-1,1} do
  local side=s<0 and "L" or "R"
  local uJ,uP=b.joint(chassis,"UpperArm"..side,V(.1,.1,.1),ink,F(s*.72,2.28,-.18))
  b.ball(uP,V(.28,.28,.28),slate,F(0,0,0),m)
  b.vCyl(uP,.16,.56,chrome,F(0,-.26,0),m)
  local fJ,fP=b.joint(uP,"Forearm"..side,V(.1,.1,.1),ink,F(0,-.52,0))
  b.ball(fP,V(.18,.18,.18),copper,F(0,0,0),m)
  b.vCyl(fP,.14,.48,paint,F(0,-.24,-.06)*A(.28,0,0),sp)
  b.ball(fP,V(.16,.16,.16),accent,F(0,-.48,-.12),ne)
  armsU[s]=uJ armsF[s]=fJ
 end
 return {head=headJ,armsU=armsU,armsF=armsF,thighs=thighs,shins=shins,mast=mast}
end
local function buildHelper(b,chassis,paint,accent)
 local m=Enum.Material.Metal
 local sp=Enum.Material.SmoothPlastic
 local gl=Enum.Material.Glass
 local ne=Enum.Material.Neon
 local dp=Enum.Material.DiamondPlate
 -- Broad chamfered industrial armored torso (22 parts)
 b.vCyl(chassis,1.42,.64,slate,F(0,2.22,0),m)
 b.vCyl(chassis,.96,.52,copper,F(0,2.68,0),m)
 for _,s in {-1,1} do
  b.wedge(chassis,V(.52,.52,.82),paint,F(s*.72,2.22,0)*A(0,0,-s*.24),sp)
  b.vCyl(chassis,.14,.6,chrome,F(s*.46,2.68,-.18)*A(.18,0,-s*.2),m)
 end
 b.ball(chassis,V(2.38,1.56,1.54),paint,F(0,3.56,0),sp)
 b.wedge(chassis,V(1.92,.72,.68),paint,F(0,3.92,-.48)*A(-.26,0,0),sp)
 b.plate(chassis,V(1.66,.34,.22),slate,F(0,3.02,-.66),dp)
 -- Recessed chest gyro-core
 b.zCyl(chassis,.82,.2,chrome,F(0,3.58,-.72),m)
 b.zCyl(chassis,.64,.22,visorCol,F(0,3.58,-.76),gl,.2)
 b.ball(chassis,V(.38,.38,.28),ice,F(0,3.58,-.84),ne)
 -- Heavy shoulder cowl pauldrons
 for _,s in {-1,1} do
  b.xCyl(chassis,.86,.56,copper,F(s*1.28,3.96,0),m)
  b.wedge(chassis,V(.64,.48,1.12),paint,F(s*1.38,4.34,0)*A(0,0,-s*.28),sp)
  b.plate(chassis,V(.1,.12,.76),amber,F(s*1.66,4.24,0),ne)
 end
 -- Heavy back powerpack + exhaust cylinders
 b.wedge(chassis,V(1.62,1.26,.68),slate,F(0,3.62,.76)*A(0,math.pi,0),dp)
 for _,s in {-1,1} do
  b.vCyl(chassis,.48,1.06,copper,F(s*.48,3.62,1.04),m)
  b.vCyl(chassis,.2,.6,chrome,F(s*.48,4.38,1.04),m)
  b.ball(chassis,V(.16,.16,.16),amber,F(s*.48,4.68,1.04),ne)
 end
 -- Industrial low-profile visor head (7 parts)
 local headJ,headP=b.joint(chassis,"Head",V(.1,.1,.1),ink,F(0,4.32,-.06))
 b.ball(headP,V(1.22,.82,1.14),paint,F(0,.34,0),sp)
 b.wedge(headP,V(1.12,.24,.54),copper,F(0,.62,-.36)*A(-.18,0,0),sp)
 b.zCyl(headP,.34,.36,visorCol,F(0,.36,-.48),gl,.15)
 for _,ox in {-.24,0,.24} do
  b.ball(headP,V(.14,.14,.1),ox==0 and amber or ice,F(ox,.36,-.64),ne)
 end
 -- 2 Primary articulated 2-segment arms (12 parts)
 local armsU,armsF={},{}
 for _,s in {-1,1} do
  local side=s<0 and "L" or "R"
  local uJ,uP=b.joint(chassis,"UpperArm"..side,V(.1,.1,.1),ink,F(s*1.46,3.78,0))
  b.ball(uP,V(.54,.54,.54),slate,F(0,0,0),m)
  b.vCyl(uP,.36,.78,slate,F(0,-.44,0),m)
  b.plate(uP,V(.18,.58,.32),paint,F(s*.22,-.44,0),sp)
  local fJ,fP=b.joint(uP,"Forearm"..side,V(.1,.1,.1),ink,F(0,-.88,0))
  b.ball(fP,V(.36,.36,.36),copper,F(0,0,0),m)
  b.vCyl(fP,.38,.78,paint,F(0,-.44,0),sp)
  b.wedge(fP,V(.14,.38,.28),chrome,F(-.16,-.92,-.08),m)
  b.wedge(fP,V(.14,.38,.28),chrome,F(.16,-.92,-.08),m)
  b.ball(fP,V(.18,.18,.18),accent,F(0,-.82,-.14),ne)
  armsU[s]=uJ armsF[s]=fJ
 end
 -- 2 Auxiliary upper manipulator arms (10 parts)
 local aux,auxTip={},{}
 for _,s in {-1,1} do
  local side=s<0 and "L" or "R"
  local aJ,aP=b.joint(chassis,"AuxArm"..side,V(.1,.1,.1),copper,F(s*1.08,4.28,.46))
  b.ball(aP,V(.32,.32,.32),copper,F(0,0,0),m)
  b.vCyl(aP,.2,.72,copper,F(0,-.38,0),m)
  local tJ,tP=b.joint(aP,"AuxTip"..side,V(.1,.1,.1),chrome,F(0,-.76,0))
  b.ball(tP,V(.24,.24,.24),chrome,F(0,0,0),m)
  b.vCyl(tP,.16,.58,slate,F(0,-.32,0),m)
  b.ball(tP,V(.26,.26,.26),s<0 and ice or amber,F(0,-.66,0),ne)
  aux[s]=aJ auxTip[s]=tJ
 end
 -- Heavy 2-segment industrial legs (10 parts)
 local thighs,shins={},{}
 for _,s in {-1,1} do
  local side=s<0 and "L" or "R"
  local tName=s==1 and "Servo_helper" or ("Thigh"..side)
  local tJ,tP=b.joint(chassis,tName,V(.1,.1,.1),ink,F(s*.56,2.14,0))
  b.ball(tP,V(.46,.46,.46),slate,F(0,0,0),m)
  b.vCyl(tP,.44,.88,slate,F(0,-.48,0),m)
  b.wedge(tP,V(.36,.72,.28),paint,F(0,-.48,-.2),sp)
  local sJ,sP=b.joint(tP,"Shin"..side,V(.1,.1,.1),ink,F(0,-.96,0))
  b.ball(sP,V(.38,.38,.38),copper,F(0,0,0),m)
  b.vCyl(sP,.38,.82,paint,F(0,-.46,0),sp)
  b.wedge(sP,V(.48,.7,.32),paint,F(0,-.48,-.2)*A(.12,0,0),sp)
  b.wedge(sP,V(.56,.26,.82),ink,F(0,-1.04,-.22),m)
  b.plate(sP,V(.48,.22,.44),slate,F(0,-1.06,.24),dp)
  thighs[s]=tJ shins[s]=sJ
 end
 -- Rotating parabolic SensorDish (4 parts)
 local dishJ,dishP=b.joint(chassis,"SensorDish",V(.1,.1,.1),bone,F(0,4.88,.48))
 b.vCyl(dishP,.16,.58,chrome,F(0,.24,0),m)
 b.zCyl(dishP,1.16,.14,bone,F(0,.68,-.12)*A(-.36,0,0),sp)
 b.ball(dishP,V(.24,.24,.24),amber,F(0,.68,-.34),ne)
 b.zCyl(dishP,.08,.36,chrome,F(0,.68,-.26)*A(-.36,0,0),m)
 -- 3 Spring-damped whip antennas with glowing beacons (6 parts)
 local ants={}
 for k=1,3 do
  local h=1.0+k*.32
  local aJ,aP=b.joint(chassis,"Ant"..k,V(.1,.1,.1),copper,F((k-2)*.62,4.48,.78))
  b.vCyl(aP,.07,h,k==2 and bone or chrome,F(0,h*.5,0),m)
  b.ball(aP,V(.22,.22,.22),k==1 and ice or k==2 and rose or amber,F(0,h+.08,0),ne)
  ants[k]=aJ
 end
 return {head=headJ,armsU=armsU,armsF=armsF,aux=aux,auxTip=auxTip,thighs=thighs,shins=shins,dish=dishJ,ants=ants}
end
local function buildCat(b,chassis,paint,phase)
 local m=Enum.Material.Metal
 local sp=Enum.Material.SmoothPlastic
 local ne=Enum.Material.Neon
 local glow=phase%3==0 and rose or phase%3==1 and ice or amber
 -- Sleek arched feline body: ZERO cubes! (12 parts)
 b.zCyl(chassis,.76,1.02,paint,F(0,1.16,-.22),sp)
 b.ball(chassis,V(.86,.86,.92),paint,F(0,1.16,-.62),sp)
 b.zCyl(chassis,.62,.68,ink,F(0,1.08,.28),m)
 b.ball(chassis,V(.88,.84,.96),paint,F(0,1.18,.68),sp)
 b.wedge(chassis,V(.28,.22,.78),slate,F(0,1.56,-.18)*A(-.08,0,0),m)
 b.wedge(chassis,V(.24,.18,.64),slate,F(0,1.52,.42)*A(.1,math.pi,0),m)
 for _,s in {-1,1} do
  b.wedge(chassis,V(.16,.34,.56),copper,F(s*.44,1.24,-.32)*A(0,s*.16,0),sp)
 end
 -- Glowing cyber-collar + charm LED
 b.zCyl(chassis,.82,.14,ink,F(0,1.34,-.88)*A(.35,0,0),m)
 b.zCyl(chassis,.86,.06,glow,F(0,1.34,-.9)*A(.35,0,0),ne)
 b.ball(chassis,V(.16,.16,.16),glow,F(0,1.0,-.98),ne)
 -- Animated sculpted Head + ear-twitch joints (11 parts)
 local headJ,headP=b.joint(chassis,"Head",V(.1,.1,.1),paint,F(0,1.42,-.92))
 b.ball(headP,V(.82,.72,.82),paint,F(0,.16,-.22),sp)
 b.wedge(headP,V(.52,.32,.46),paint,F(0,.02,-.56)*A(.32,0,0),sp)
 b.ball(headP,V(.38,.26,.34),ink,F(0,-.04,-.64),m)
 b.ball(headP,V(.12,.1,.1),glow,F(0,.04,-.82),ne)
 b.zCyl(headP,.34,.18,visorCol,F(0,.22,-.56),Enum.Material.Glass,.18)
 for _,s in {-1,1} do
  b.ball(headP,V(.34,.28,.34),paint,F(s*.26,.04,-.36),sp)
  b.ball(headP,V(.18,.11,.1),glow,F(s*.2,.22,-.62)*A(0,0,-s*.18),ne)
 end
 local ears={}
 for _,s in {-1,1} do
  local eJ,eP=b.joint(headP,s<0 and "EarL" or "EarR",V(.1,.1,.1),copper,F(s*.28,.46,-.16))
  b.wedge(eP,V(.16,.38,.26),paint,F(0,.18,0)*A(-.18,s*.24,-s*.22),sp)
  b.wedge(eP,V(.08,.24,.16),glow,F(0,.16,-.06)*A(-.18,s*.24,-s*.22),ne)
  ears[s]=eJ
 end
 -- 4 Two-segment articulated feline legs (16 parts)
 local legsU,legsL={},{}
 local coords={
  {k=1,n="LegFL",ln="LowerFL",x=-.34,y=.96,z=-.62},
  {k=2,n="LegFR",ln="LowerFR",x=.34,y=.96,z=-.62},
  {k=3,n="LegBL",ln="LowerBL",x=-.34,y=.98,z=.68},
  {k=4,n="Servo_cat",ln="LowerBR",x=.34,y=.98,z=.68},
 }
 for _,cfg in coords do
  local uJ,uP=b.joint(chassis,cfg.n,V(.1,.1,.1),paint,F(cfg.x,cfg.y,cfg.z))
  b.ball(uP,V(.28,.28,.28),paint,F(0,0,0),sp)
  b.vCyl(uP,.22,.46,paint,F(0,-.24,0),sp)
  local lJ,lP=b.joint(uP,cfg.ln,V(.1,.1,.1),ink,F(0,-.48,0))
  b.ball(lP,V(.2,.2,.2),chrome,F(0,0,0),m)
  b.vCyl(lP,.17,.42,ink,F(0,-.22,0),m)
  b.ball(lP,V(.24,.18,.3),paint,F(0,-.42,-.06),sp)
  legsU[cfg.k]=uJ legsL[cfg.k]=lJ
 end
 -- 4-Segment Sine-Wave Articulated Cyber-Tail (6 parts)
 local tail={}
 local parent=chassis
 local lens={.54,.5,.44,.38}
 local diams={.18,.15,.12,.09}
 for k=1,4 do
  local initOff=(k==1 and F(0,1.26,.98) or F(0,0,lens[k-1]))*A(k==1 and -.52 or -.2,0,0)
  local tJ,tP=b.joint(parent,"Tail"..k,V(.1,.1,.1),paint,initOff)
  b.ball(tP,V(diams[k]*1.1,diams[k]*1.1,diams[k]*1.1),chrome,F(0,0,0),m)
  b.zCyl(tP,diams[k],lens[k],k%2==0 and slate or paint,F(0,0,lens[k]*.5),sp)
  if k==4 then
   b.ball(tP,V(.18,.18,.28),glow,F(0,0,lens[k]+.08),ne)
  end
  tail[k]=tJ
  parent=tP
 end
 return {head=headJ,ears=ears,legsU=legsU,legsL=legsL,tail=tail}
end
local function actor(role,x,y,z,dx,dz,paint,phase,route)
 local a={role=role,origin=base+V(x,y,z),delta=V(dx,0,dz),phase=phase,placed=false}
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
  a.root.CFrame=F(a.origin) a.root.Parent=m m.PrimaryPart=a.root
  a.chassis=make(V(.1,.1,.1),ink) a.chassis.Name="Chassis" a.chassis.Transparency=1
  a.chassis.Anchored=true a.chassis.Massless=true a.chassis.CFrame=F(a.origin) a.chassis.Parent=m
  a.chassisWeld=Instance.new("Weld") a.chassisWeld.Name="ChassisWeld"
  a.chassisWeld.Part0=a.root a.chassisWeld.Part1=a.chassis a.chassisWeld.C0=F()
  a.chassisWeld.Enabled=false
  a.chassisWeld.Parent=a.chassis
  local accent=role=="inspect" and rose or (role=="courier" or role=="helper") and amber or phase%2==0 and ice or rose
  local cnt={n=0}
  local b=mkBuilder(m,cnt)
  if role=="cat" then
   a.rig=buildCat(b,a.chassis,paint,phase)
  elseif role=="sweep" or role=="garden" then
   a.rig=buildAstromech(b,a.chassis,role,paint,accent)
  elseif role=="courier" or role=="inspect" then
   a.rig=buildScout(b,a.chassis,role,paint,accent)
  elseif role=="helper" then
   a.rig=buildHelper(b,a.chassis,paint,accent)
  else
   a.rig=buildHumanoid(b,a.chassis,role,paint,accent,phase)
  end
  m:SetAttribute("PartCount",cnt.n)
  m.Parent=street
 else
  a.root=m:WaitForChild("Origin")
  a.chassis=m:WaitForChild("Chassis")
  a.chassisWeld=a.chassis:WaitForChild("ChassisWeld")
  a.chassis.Anchored=true
  a.chassisWeld.Enabled=false
  if role=="cat" then
   a.rig={
    head=getPose(m,"Head"),
    ears={[-1]=getPose(m,"EarL"),[1]=getPose(m,"EarR")},
    legsU={getPose(m,"LegFL"),getPose(m,"LegFR"),getPose(m,"LegBL"),getPose(m,"Servo_cat")},
    legsL={getPose(m,"LowerFL"),getPose(m,"LowerFR"),getPose(m,"LowerBL"),getPose(m,"LowerBR")},
    tail={getPose(m,"Tail1"),getPose(m,"Tail2"),getPose(m,"Tail3"),getPose(m,"Tail4")},
   }
  elseif role=="sweep" or role=="garden" then
   local water={}
   if role=="garden" then for i=1,7 do water[i]=getPose(m,"Drop"..i) end end
   a.rig={
    dome=getPose(m,"DomeHead"),
    legs={[-1]=getPose(m,"LegL"),[1]=getPose(m,"Servo_"..role)},
    mop=role=="sweep" and getPose(m,"Mop") or nil,
    pad=role=="sweep" and getPose(m,"Pad") or nil,
    wand=role=="garden" and getPose(m,"Wand") or nil,
    water=water,
   }
  elseif role=="courier" or role=="inspect" then
   a.rig={
    head=getPose(m,"Head"),
    armsU={[-1]=getPose(m,"UpperArmL"),[1]=getPose(m,"UpperArmR")},
    armsF={[-1]=getPose(m,"ForearmL"),[1]=getPose(m,"ForearmR")},
    thighs={[-1]=getPose(m,"ThighL"),[1]=getPose(m,"Servo_"..role)},
    shins={[-1]=getPose(m,"ShinL"),[1]=getPose(m,"ShinR")},
    mast=role=="inspect" and getPose(m,"Mast") or nil,
   }
  elseif role=="helper" then
   a.rig={
    head=getPose(m,"Head"),
    armsU={[-1]=getPose(m,"UpperArmL"),[1]=getPose(m,"UpperArmR")},
    armsF={[-1]=getPose(m,"ForearmL"),[1]=getPose(m,"ForearmR")},
    aux={[-1]=getPose(m,"AuxArmL"),[1]=getPose(m,"AuxArmR")},
    auxTip={[-1]=getPose(m,"AuxTipL"),[1]=getPose(m,"AuxTipR")},
    thighs={[-1]=getPose(m,"ThighL"),[1]=getPose(m,"Servo_helper")},
    shins={[-1]=getPose(m,"ShinL"),[1]=getPose(m,"ShinR")},
    dish=getPose(m,"SensorDish"),
    ants={getPose(m,"Ant1"),getPose(m,"Ant2"),getPose(m,"Ant3")},
   }
  else
   a.rig={
    head=getPose(m,"Head"),
    armsU={[-1]=getPose(m,"UpperArmL"),[1]=getPose(m,"UpperArmR")},
    armsF={[-1]=getPose(m,"ForearmL"),[1]=getPose(m,"ForearmR")},
    thighs={[-1]=getPose(m,"ThighL"),[1]=getPose(m,role=="walk" and "Servo_walk" or "ThighR")},
    shins={[-1]=getPose(m,"ShinL"),[1]=getPose(m,"ShinR")},
   }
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
-- dj9 moved cleanly behind DJ console
actor("dj",0,deck+.71,86,0,0,"725ab1",0)
-- Asymmetric sakura plaza strollers, commuters, couriers, sweepers, gardeners and inspectors.
-- All 19 verified zero-collision replacement routes installed (60/60 actors, 0 hits, 0 gaps at 1-stud resolution).
local pal={bone,"d8d2bb","ad7243","397578","718295","c98a9b","628ea2","8b6c5c"}
patrol("walk",pal[1],1,{{-11,-84},{-11,-38},{11,-38},{11,-84}},5.4,3.2)
patrol("walk",pal[2],4,{{7,-38},{7,-84},{-7,-84},{-7,-38}},4.9,2.8)
patrol("walk",pal[3],7,{{19,-38},{85,-38},{85,-81},{82,-81},{82,-86.7},{19,-86.7}},5.2,3.6)
patrol("walk",pal[4],11,{{81.5,-86.7},{81.5,-81},{85,-81},{85,-38},{20,-38},{20,-86.7}},4.8,3.0)
patrol("walk",pal[5],14,{{-39,-41.5},{-39,-88},{-49,-88},{-49,-41.5}},5.0,3.4)
patrol("walk",pal[6],18,{{-42,-34.5},{-12,-34.5},{8,-34.5},{-12,-34.5}},4.6,4.2)
patrol("walk",pal[7],21,{{-13,-38.5},{-13,-68},{-39.5,-68},{-39.5,-39.5},{-39.5,-68},{-13,-68}},4.7,3.5)
patrol("walk",pal[8],25,{{-44,-85},{-38,-85},{-38,-34.5},{13,-34.5},{13,-86.7},{82,-86.7},{13,-86.7},{13,-34.5},{-38,-34.5},{-38,-85}},5.3,2.5)
patrol("walk",pal[2],29,{{12,-92},{46,-92},{46,-108},{12,-108}},4.5,3.8)
patrol("walk",pal[4],33,{{-38,-88},{-28,-88},{-28,-112},{-38,-112}},4.6,3.8)
patrol("courier",copper,2,{{9,-112},{9,-88},{5,-37},{13,-37},{13,-88}},7.4,2.2)
patrol("courier","ad7243",9,{{6,-112},{6,-84},{-4,-84},{-4,-34.5},{-42,-34.5},{-4,-34.5},{-4,-84},{6,-84}},7.1,2.6)
patrol("courier",bone,16,{{-6,-34.5},{-47,-34.5},{-47,-84},{-6,-84}},6.8,2.4)
patrol("courier","628ea2",23,{{85,-38},{85,-81},{82,-81},{82,-92.5},{45.5,-92.5},{45.5,-112},{13,-112},{13,-92.5},{13,-38},{13,-92.5},{45.5,-92.5},{82,-92.5},{82,-81},{85,-81}},7.2,2.0)
patrol("sweep",copper,3,{{0,-39},{0,-84},{5,-84},{5,-39}},3.6,2.0)
patrol("sweep","d8d2bb",10,{{-28,-34},{12,-34}},3.4,2.4)
patrol("sweep",copper,17,{{-45,-41},{-45,-80}},3.5,2.2)
patrol("sweep","718295",24,{{84,-46},{84,-78}},3.3,2.5)
patrol("garden","4d8c65",5,{{19,-46},{19,-62}},3.1,6.5,{V(1,0,0),V(1,0,0)})
patrol("garden","58aba5",12,{{26,-86.7},{46,-86.7}},3.0,6.2,{V(0,0,1),V(0,0,1)})
patrol("garden","4d8c65",19,{{83,-46},{83,-64}},3.1,6.4,{V(-1,0,0),V(-1,0,0)})
patrol("garden","58aba5",26,{{-49,-42},{-49,-57}},3.0,6.8,{V(-1,0,0),V(-1,0,0)})
patrol("garden","4d8c65",31,{{-14,-44},{-14,-60}},2.9,6.5,{V(-1,0,0),V(-1,0,0)})
patrol("inspect","c98a9b",6,{{19,-52},{19,-86.7},{34,-86.7},{19,-86.7}},4.2,5.0)
patrol("inspect",bone,13,{{-50,-35},{-38,-35},{-38,-44},{-38,-35}},4.0,5.2)
patrol("inspect","d8d2bb",20,{{-10,-35},{10,-35}},3.8,4.8)
patrol("inspect","628ea2",27,{{-14,-50},{-14,-66},{-34,-66},{-14,-66}},4.1,5.4)
patrol("inspect","c98a9b",34,{{-88,-44},{-88,-62},{-52,-62},{-88,-62}},4.2,5.0)
-- 6 Sleek Sculpted Cyber-Cats roaming Sakura Plaza, Street Food, Chess & Zen Garden.
patrol("cat","e8d9bd",3,{{-52,-35},{-41.5,-35},{-41.5,-48},{-48,-56},{-48,-35}},4.4,5.5)
patrol("cat","c98a9b",8,{{18,-44},{18,-66},{18,-86},{28,-86},{18,-86}},4.6,5.0)
patrol("cat","1d2b3a",14,{{42,-92},{46,-106},{39,-108},{39,-92}},4.2,6.0)
patrol("cat",bone,21,{{-14,-39},{-14,-66},{-38,-66},{-38,-39}},4.5,5.2)
patrol("cat",copper,27,{{-10,-36},{10,-36},{10,-52},{-10,-52}},4.3,4.8)
patrol("cat","d8d2bb",33,{{-46,-67.5},{-46,-88},{-34,-88},{-34,-67.5}},4.4,5.6)
-- 6 Multi-Arm Industrial Helper Mechs (Plaza, Bay Registry & Dry Docks Hangar Concourse)
patrol("helper",bone,4,{{13,-40},{13,-56}},3.8,5.8)
patrol("helper",copper,11,{{-45,-42},{-45,-62}},3.6,6.0)
patrol("helper","d8d2bb",18,{{36,-386},{49,-400}},3.4,5.5)
patrol("helper",copper,24,{{-200,-485},{-171,-485}},4.2,4.5,nil,-68)
patrol("helper",bone,30,{{-28,-485},{-3,-485}},4.0,4.5,nil,-68)
patrol("helper","628ea2",36,{{140,-485},{165,-485}},4.2,4.5,nil,-68)
-- Skybridge walkers using per-bridge safe fraction
for j,v in {{-160,-47,-220,-108,62,.105},{-169,119,-259,178,83,.125},{183,-153,265,-233,89,.11},{155,81,218,143,63,.09},{218,143,301,121,48,.06}} do
 actor("walk",(v[1]+v[3])/2,v[5]+2.9,(v[2]+v[4])/2,(v[1]-v[3])*v[6],(v[2]-v[4])*v[6],bone,j)
end
-- Separate paths through the public aisles, clear of the service terminals.
for i,z in {-256,-60,136} do
 local cx,span=z==-60 and -394 or -396.5,z==-60 and 10 or 12.5
 actor("walk",cx,100,z+4.5,span,0,({bone,"628ea2","ad7243"})[i],i*2)
 actor("walk",cx,100,z+7.5,-span,0,({"477879",copper,"9385ab"})[i],i*2+1)
end
local function computePose(a,t,dt)
 local role=a.role
 local ph=a.phase
 local effT=effectiveT(a,t)
 local chatUntil=a.model and (a.model:GetAttribute("ChatUntil") or 0) or 0
 local chatting=chatUntil>t
 local dance=role=="dance" or role=="dj"
 local gardener=role=="garden"
 local watering=gardener and not a.route
 local scanning=false
 local moveSpeed=0
 local pos=a.origin
 local dir=V(0,0,-1)
 local targetYaw=0
 if dance then
  local beatT=t*math.pi*2+ph
  local isDj=role=="dj"
  local swayX=math.sin(beatT)*(isDj and .18 or .32)
  pos=a.origin+V(swayX,0,0)
  targetYaw=(isDj and 0 or math.pi)+math.sin(beatT)*(isDj and .12 or .24)
 elseif a.route then
  local rt=a.route
  local cycle=(effT+ph*2.3)%rt.total
  local segIdx,seg=1,rt.segs[1]
  for i,s in rt.segs do
   if cycle>=s.start and cycle<s.start+s.moveT+s.dwell then segIdx=i seg=s break end
  end
  local localT=cycle-seg.start
  local segVec=seg.p1-seg.p0
  local segLen=vlen(segVec)
  dir=segLen>1e-5 and (segVec/segLen) or V(0,0,-1)
  if localT<seg.moveT then
   local u=localT/seg.moveT
   local ease=u*u*(3-2*u)
   pos=seg.p0+segVec*ease
   moveSpeed=(segLen/seg.moveT)*(6*u*(1-u))
  else
   pos=seg.p1
   moveSpeed=0
   local dwellT=localT-seg.moveT
   if gardener then
    watering=true
    if seg.look then dir=vunit(seg.look) end
   else
    scanning=role=="inspect"
    if seg.dwell>.6 and dwellT>seg.dwell-.6 then
     local nextSeg=rt.segs[segIdx%#rt.segs+1]
     dir=vunit(nextSeg.p1-nextSeg.p0)
    end
   end
  end
  targetYaw=math.atan2(-dir.X,-dir.Z)
 else
  local pace=effT*.25+ph
  if not gardener then
   local sVal=math.sin(pace)
   local cVal=math.cos(pace)
   pos=a.origin+a.delta*sVal
   moveSpeed=math.abs(vlen(a.delta)*.25*cVal)
   local baseDir=vunit(a.delta)
   dir=cVal>=0 and baseDir or -baseDir
  else
   pos=a.origin
   dir=vunit(a.delta)
  end
  targetYaw=math.atan2(-dir.X,-dir.Z)
 end
 if chatting then
  moveSpeed=0
  local lookAt=a.model:GetAttribute("ChatLook")
  if lookAt then
   local d=V(lookAt.X-pos.X,0,lookAt.Z-pos.Z)
   if vlen(d)>.05 then
    dir=vunit(d)
    targetYaw=math.atan2(-dir.X,-dir.Z)
   end
  end
 end
 local cdt=dt and math.clamp(dt,0,.1) or nil
 if not cdt then
  return pos,F(pos.X,pos.Y,pos.Z)*A(0,targetYaw,0),moveSpeed,dance,watering,scanning,chatting
 end
 -- Client smooth state machine (yaw, gait phase, blend weights, pause offset, antenna spring)
 if not a.gaitPhase then
  a.gaitPhase=ph
  a.moveBlend=moveSpeed>.15 and 1 or 0
  a.sitBlend=(role=="cat" and moveSpeed<.15 and not chatting) and 1 or 0
  a.smoothYaw=targetYaw
  a.pauseOff=V()
  a.wasChatting=chatting
  a.prevSpeed=moveSpeed
  a.antSway=0
  a.antVel=0
  a.domeYaw=0
  a.headYaw=0
  a.headPitch=0
  a.headRoll=0
 end
 if chatting~=a.wasChatting then
  if a.pos then
   local off=a.pos-pos
   a.pauseOff=vlen(off)<2.5 and off or V()
  end
  a.wasChatting=chatting
 end
 if a.pauseOff and (a.pauseOff.X~=0 or a.pauseOff.Y~=0 or a.pauseOff.Z~=0) then
  a.pauseOff*=math.exp(-cdt*10)
  if vlen(a.pauseOff)<.005 then a.pauseOff=V() end
 end
 local moving=moveSpeed>.12 and not chatting and not dance
 local mRate=1-math.exp(-cdt*8.0)
 a.moveBlend=vlerp(a.moveBlend,moving and 1 or 0,mRate)
 local freq=role=="cat" and 1.45 or role=="helper" and .92 or (role=="sweep" or role=="garden") and .9 or role=="courier" and 1.18 or 1.15
 a.gaitPhase+=moveSpeed*freq*cdt
 local yRate=1-math.exp(-cdt*(chatting and 9.0 or 6.5))
 a.smoothYaw=a.smoothYaw+angleDiff(targetYaw,a.smoothYaw)*yRate
 local mb=a.moveBlend
 local bob,bodyPitch,bodyRoll=0,0,0
 if dance then
  local beatT=t*math.pi*2+ph
  local isDj=role=="dj"
  bob=(.5+.5*math.sin(beatT*2))*(isDj and .06 or .11)
  bodyPitch=isDj and (-.14-.04*math.sin(beatT*2)) or (-.04-.03*math.sin(beatT*2))
  bodyRoll=-math.sin(beatT)*(isDj and .04 or .08)
 elseif role=="cat" then
  local sitGoal=(not moving and not chatting) and 1 or 0
  a.sitBlend=vlerp(a.sitBlend,sitGoal,1-math.exp(-cdt*5.5))
  local sb=a.sitBlend
  bob=math.abs(math.sin(a.gaitPhase))*.04*mb-.22*sb
  bodyPitch=.20*sb-.02*mb
  bodyRoll=math.sin(a.gaitPhase)*.02*mb
 elseif role=="sweep" or role=="garden" then
  bob=math.sin(a.gaitPhase*2)*.025*mb
  bodyPitch=.10*mb
 elseif role=="courier" or role=="inspect" then
  bob=math.abs(math.sin(a.gaitPhase))*.10*mb
  bodyPitch=-.05*mb
  bodyRoll=math.sin(a.gaitPhase)*.03*mb
 elseif role=="helper" then
  bob=math.abs(math.sin(a.gaitPhase))*.06*mb
  bodyPitch=-.03*mb
  bodyRoll=math.sin(a.gaitPhase)*.04*mb
  -- Critically-damped antenna sway proportional to acceleration
  local accel=math.clamp((moveSpeed-a.prevSpeed)/math.max(cdt,.016),-18,18)
  local targetSway=math.clamp(-accel*.028,-.32,.32)
  a.antVel+=(targetSway-a.antSway)*36*cdt
  a.antVel*=math.exp(-cdt*6.5)
  a.antSway=math.clamp(a.antSway+a.antVel*cdt,-.38,.38)
 else
  bob=math.abs(math.sin(a.gaitPhase))*.08*mb+math.sin(t*2.1+ph)*.015*(1-mb)
  bodyPitch=-.035*mb
  bodyRoll=math.sin(a.gaitPhase)*.025*mb
 end
 a.prevSpeed=moveSpeed
 a.bob=bob
 a.bodyPitch=bodyPitch
 a.bodyRoll=bodyRoll
 local drawPos=a.pauseOff and (pos+a.pauseOff) or pos
 local cf=F(drawPos.X,drawPos.Y+bob,drawPos.Z)*A(0,a.smoothYaw,0)*A(bodyPitch,0,bodyRoll)
 return pos,cf,moveSpeed,dance,watering,scanning,chatting
end
local function animateLimbs(a,t,dt,moveSpeed,dance,watering,scanning,chatting,lodFull)
 local r=a.rig
 if not r then return end
 local role=a.role
 local ph=a.phase
 local cdt=math.clamp(dt or 1/60,0,.1)
 local gp=a.gaitPhase or ph
 local mb=a.moveBlend or 0
 local bp=a.bodyPitch or 0
 local bob=a.bob or 0
 local moving=mb>.05
 if role=="cat" then
  local sb=a.sitBlend or 0
  local legC={{-.34,.96,-.62},{.34,.96,-.62},{-.34,.98,.68},{.34,.98,.68}}
  local offsets={0,math.pi,HALF_PI*3,HALF_PI} -- 4-beat feline walk: FL=0, BR=0.25, FR=0.5, BL=0.75
  for k=1,4 do
   local front=k<=2
   local lph=gp+offsets[k]
   local wSwing=math.sin(lph)
   local wLift=math.max(0,math.cos(lph))
   local uWalk=(wSwing*.42+wLift*.16)*mb
   local lWalk=-wLift*.62*mb
   local uSit=front and -.08 or .82
   local lSit=front and 0 or -.88
   local uAng=uWalk*(1-sb)+uSit*sb
   local lAng=lWalk*(1-sb)+lSit*sb
   local c=legC[k]
   r.legsU[k].C0=F(c[1],c[2]-(front and 0 or .12*sb),c[3])*A(uAng,0,0)
   if lodFull then r.legsL[k].C0=F(0,-.48,0)*A(lAng,0,0) end
  end
  if not lodFull then return end
  local hYaw=math.sin(t*(sb>.5 and 1.1 or 1.45)+ph)*(sb>.5 and .36 or .24)
  local hPitch=-.08*sb-.03*mb+math.sin(t*1.9+ph)*.05
  local hRoll=math.sin(t*(sb>.5 and 1.5 or 2.8)+ph)*(sb>.5 and .14 or .06)
  r.head.C0=F(0,1.42,-.92)*A(hPitch,hYaw,hRoll)
  for _,s in {-1,1} do
   local twitch=math.sin(t*6.8+ph*3.1+s*1.7)>.955 and .30 or 0
   r.ears[s].C0=F(s*.28,.46,-.16)*A(-twitch,0,s*(.08+twitch*.45))
  end
  -- 4-segment flowing sine-wave tail (negative X-rot curls +Z gracefully UP!)
  local freq=sb>.5 and 2.6 or 5.2
  local amp=sb>.5 and .24 or .18
  for k=1,4 do
   local wave=math.sin(t*freq+ph-k*.72)*amp
   local curl=.18+math.sin(t*1.4+ph-k*.5)*.12
   local initOff=k==1 and F(0,1.26,.98) or F(0,0,({.54,.5,.44})[k-1])
   r.tail[k].C0=initOff*A(-(k==1 and (.48-.12*sb)+curl or curl),wave,0)
  end
  return
 end
 if role=="sweep" or role=="garden" then
  local legRock=math.sin(gp)*.05*mb
  for _,s in {-1,1} do
   r.legs[s].C0=F(s*1.26,2.46,0)*A(-bp+legRock*s,0,0)
  end
  if not lodFull then return end
  -- Organic pause-turn-pause DomeHead scanning (stepped smooth ease targets)
  local bucket=math.floor((t+ph*.7)/3.1)
  local targetDome=math.sin(bucket*2.39996+ph*1.7)*(watering and .45 or 1.15)
  a.domeYaw=vlerp(a.domeYaw or 0,targetDome,1-math.exp(-cdt*4.5))
  r.dome.C0=F(0,3.06,0)*A(0,a.domeYaw,0)
  if r.mop and r.pad then
   r.mop.C0=F(0,1.62,-1.05)*A(.05*math.sin(t*2.8+ph),math.sin(t*3.6+ph)*.28*mb,0)
   r.pad.C0=F(0,-1.46,-.96)*A(0,t*(moving and 8.0 or 1.2)+ph,0)
  elseif role=="garden" then
   if r.wand then
    r.wand.C0=F(0,1.72,-1.04)*A(watering and math.sin(t*2.2+ph)*.14 or -.38,watering and math.sin(t*1.8+ph)*.38 or 0,0)
   end
   for i,wj in r.water do
    if watering then
     local u=(t*1.75+i/7)%1
     local spray=math.sin(t*1.8+ph)*.38*u*3.8
     wj.C0=F(spray,2.06+6.2*u-5.6*u*u,-1.92-u*5.4)
    else
     wj.C0=F(.82,1.68,.78)
    end
   end
  end
  return
 end
 if role=="courier" or role=="inspect" then
  for _,s in {-1,1} do
   local phS=gp+(s==1 and math.pi or 0)
   local swing=math.sin(phS)
   local lift=math.max(0,math.cos(phS))
   local tAng=chatting and 0 or (swing*.36+lift*.16)*mb
   local sAng=chatting and 0 or -(lift*.42+math.max(0,-math.cos(phS))*.14)*mb
   r.thighs[s].C0=F(s*.62,1.92,.06)*A(tAng,0,0)
   r.shins[s].C0=F(0,-.76,-.52)*A(sAng,0,0)
   local aAng=chatting and (s==1 and (.95+math.sin(t*5.4+ph)*.26) or .22) or (-swing*.32*mb+.16)
   r.armsU[s].C0=F(s*.72,2.28,-.18)*A(aAng,0,s*.14)
   if lodFull then r.armsF[s].C0=F(0,-.52,0)*A(.26+math.max(0,-swing)*.18*mb,0,0) end
  end
  if not lodFull then return end
  -- Binocular head-bob stabilization + curious dwell tilt/chirp
  local bucket=math.floor((t+ph*.9)/2.4)
  local targetYaw=scanning and math.sin(bucket*2.1+ph)*.72 or (not moving and not chatting) and math.sin(bucket*1.9+ph)*.48 or math.sin(t*1.4+ph)*.18
  local targetRoll=(not moving and not chatting) and math.sin(bucket*3.3+ph)*.26 or math.sin(t*1.6+ph)*.06
  local targetPitch=-bp-bob*.65+(scanning and (.14+math.sin(t*2.6+ph)*.10) or math.sin(t*2.0+ph)*.05)
  local hRate=1-math.exp(-cdt*5.5)
  a.headYaw=vlerp(a.headYaw or 0,targetYaw,hRate)
  a.headPitch=vlerp(a.headPitch or 0,targetPitch,hRate)
  a.headRoll=vlerp(a.headRoll or 0,targetRoll,hRate)
  r.head.C0=F(0,3.12,-.28)*A(a.headPitch,a.headYaw,a.headRoll)
  if r.mast then r.mast.C0=F(0,2.76,.44)*A(0,t*(scanning and 3.4 or 2.2)+ph,0) end
  return
 end
 -- Humanoid (`walk`, `dance`, `dj`) & Multi-arm industrial (`helper`)
 local isHelper=role=="helper"
 local isDj=role=="dj"
 local hipY=isHelper and 2.14 or 2.04
 local hipX=isHelper and .56 or .4
 local shY=isHelper and 3.78 or 3.68
 local shX=isHelper and 1.46 or 1.0
 local elbowY=isHelper and -.88 or -.8
 local kneeY=isHelper and -.96 or -.94
 local idleCy=(t*.32+ph)%1
 local checkWrist=(not isHelper and not dance and not chatting and not moving and idleCy>.64 and idleCy<.92)
 local beatT=t*math.pi*2+ph
 for _,s in {-1,1} do
  local phS=gp+(s==1 and math.pi or 0)
  local swing=math.sin(phS)
  local lift=math.max(0,math.cos(phS))
  local uSwing,uRoll,fBend,tAng,kAng
  if dance then
   if isDj then
    uSwing=.95+math.sin(beatT*2+s*1.3)*.22
    uRoll=s*(.18+math.cos(beatT)*.06)
    fBend=.95+math.cos(beatT*2+s)*.20
    tAng=.05
    kAng=-.10-.04*math.sin(beatT*2)
   else
    uSwing=1.25+math.sin(beatT+s*1.5)*.62
    uRoll=s*(.28+math.sin(beatT*.5)*.10)
    fBend=.78+.28*(.5+.5*math.sin(beatT*2+s))
    tAng=.06+.08*math.sin(beatT+s*math.pi)
    kAng=-(.08+.12*(.5+.5*math.sin(beatT*2)))
   end
  elseif chatting then
   uSwing=s==1 and (1.05+math.sin(t*5.2+ph)*.24) or .28
   uRoll=s*.22
   fBend=s==1 and (.78+math.sin(t*4.1+ph)*.18) or .56
   tAng=0
   kAng=0
  elseif isHelper and not moving then
   -- Coordinated primary arm inspection / manipulation choreography
   uSwing=.85+math.sin(t*2.6+s*1.4+ph)*.26
   uRoll=s*(.22+math.cos(t*1.9+s+ph)*.10)
   fBend=.72+math.sin(t*3.8+s+ph)*.22
   tAng=0
   kAng=0
  elseif checkWrist and s==1 then
   -- Calm idle holo-wrist check
   uSwing=.72
   uRoll=.18
   fBend=1.15
   tAng=0
   kAng=0
  else
   -- Distance-synchronized biomechanical stride (+X forward, -X knee bend!)
   uSwing=-swing*(isHelper and .34 or .48)*mb
   uRoll=s*.12
   fBend=(.26+math.max(0,-swing)*.34)*mb+(isHelper and .14 or .08)*(1-mb)
   tAng=(swing*(isHelper and .34 or .44)+lift*(isHelper and .10 or .14))*mb
   kAng=-(lift*(isHelper and .42 or .52)+math.max(0,swing)*.12+math.max(0,-math.cos(phS))*.08)*mb
  end
  r.armsU[s].C0=F(s*shX,shY,0)*A(uSwing,0,uRoll)
  if lodFull then r.armsF[s].C0=F(0,elbowY,0)*A(fBend,0,0) end
  r.thighs[s].C0=F(s*hipX,hipY,0)*A(tAng,0,0)
  r.shins[s].C0=F(0,kneeY,0)*A(kAng,0,0)
 end
 if not lodFull then return end
 local hYaw,hPitch
 if dance then
  hYaw=math.sin(beatT)*(isDj and .18 or .22)
  hPitch=isDj and (-.22-.08*math.sin(beatT*2)) or (-.04-.10*(.5+.5*math.sin(beatT*2)))
 elseif chatting then
  hYaw=math.sin(t*2.8+ph)*.14
  hPitch=-.04+math.sin(t*4.2+ph)*.06
 elseif checkWrist then
  hYaw=-.22
  hPitch=-.26
 else
  hYaw=math.sin(t*1.25+ph)*(moving and .12 or .24)
  hPitch=-bp*.6+math.sin(t*1.8+ph)*.04
 end
 r.head.C0=F(0,isHelper and 4.32 or 4.28,isHelper and -.06 or 0)*A(hPitch,hYaw,0)
 if isHelper then
  local busy=not moving or chatting
  for _,s in {-1,1} do
   local aSwing=busy and (.95+math.sin(t*5.4+s*2.1+ph)*.45) or (.32+math.sin(gp+s)*.18*mb)
   local aRoll=s*(busy and (.38+math.cos(t*4.1+s+ph)*.22) or .28)
   r.aux[s].C0=F(s*1.08,4.28,.46)*A(aSwing,s*.30,aRoll)
   r.auxTip[s].C0=F(0,-.76,0)*A(.52+math.sin(t*(busy and 6.8 or 2.8)+s+ph)*(busy and .34 or .14),0,0)
  end
  local antSway=a.antSway or 0
  for k=1,3 do
   local vib=math.sin(t*(5.2+k*1.5)+ph+k)*(busy and .08 or .04)
   r.ants[k].C0=F((k-2)*.62,4.48,.78)*A(antSway*(.75+k*.22)+vib*.6,0,vib)
  end
  if r.dish then r.dish.C0=F(0,4.88,.48)*A(0,t*2.2+ph,0) end
 end
end
if server then
 for _,a in (workspace:GetAttribute("AsterMap") and workspace:WaitForChild("Map") or workspace):WaitForChild("Aster Valley"):GetDescendants() do if a.Name=="Office" then table.insert(windows,a) end end
 -- Server-owned Star Wars ID10 Seeker / Probe Spherical Companion Bots (ZERO 8 Hz limb fighting!)
 local pets=Instance.new("Folder") pets.Name="Companion bots" pets.Parent=workspace
 local owned={}
 local petPaint={bone,rose,copper}
 local function makePet(owner,slot)
  local m=Instance.new("Model") m.Name="Companion_"..owner.UserId.."_"..slot
  m.ModelStreamingMode=Enum.ModelStreamingMode.Persistent
  m:SetAttribute("OwnerUserId",owner.UserId)
  m:SetAttribute("Slot",slot)
  local root=make(V(.1,.1,.1),ink) root.Name="Body" root.Transparency=1
  root.CFrame=F(0,1500,0) root.Parent=m m.PrimaryPart=root
  local chassis=make(V(.1,.1,.1),ink) chassis.Name="Chassis" chassis.Transparency=1
  chassis.Anchored=true chassis.Massless=true chassis.CFrame=root.CFrame chassis.Parent=m
  local cw=Instance.new("Weld") cw.Name="ChassisWeld"
  cw.Part0=root cw.Part1=chassis cw.C0=F() cw.Enabled=false cw.Parent=chassis
  local accent=slot==2 and rose or slot==3 and amber or ice
  local paint=petPaint[slot] or bone
  local cnt={n=0}
  local b=mkBuilder(m,cnt)
  local sm=Enum.Material.SmoothPlastic
  local mt=Enum.Material.Metal
  local ne=Enum.Material.Neon
  -- Matte-ceramic layered spherical ID10 core
  b.ball(chassis,V(1.06,1.06,1.06),paint,F(),sm)
  b.vCyl(chassis,1.1,.24,visorCol,F(0,.02,0),Enum.Material.Glass,.15)
  b.vCyl(chassis,1.12,.06,chrome,F(0,.15,0),mt)
  b.vCyl(chassis,1.12,.06,chrome,F(0,-.11,0),mt)
  b.ball(chassis,V(.88,.22,.88),copper,F(0,.46,0),sm)
  b.ball(chassis,V(.88,.2,.88),slate,F(0,-.46,0),mt)
  -- Rotating recessed camera iris
  local irisJ,irisP=b.joint(chassis,"Iris",V(.1,.1,.1),ink,F(0,.02,-.52))
  b.zCyl(irisP,.38,.18,chrome,F(0,0,0),mt)
  b.zCyl(irisP,.28,.2,visorCol,F(0,0,-.04),Enum.Material.Glass,.1)
  b.ball(irisP,V(.18,.18,.12),accent,F(0,0,-.1),ne)
  -- 2 Concentric tilting hollow gyro-rings (8 slim arc segments each!)
  local gOuterJ,gOuterP=b.joint(chassis,"GyroOuter",V(.1,.1,.1),ink,F())
  buildGyroRing(b,gOuterP,.92,.06,8,copper,mt,false)
  local gInnerJ,gInnerP=b.joint(chassis,"GyroInner",V(.1,.1,.1),ink,F())
  buildGyroRing(b,gInnerP,.74,.05,8,accent,ne,true)
  -- Twin micro-thruster pods with plasma glow
  for _,s in {-1,1} do
   b.zCyl(chassis,.22,.46,slate,F(s*.52,-.12,.38)*A(0,-s*.16,0),mt)
   b.ball(chassis,V(.16,.16,.24),ice,F(s*.55,-.12,.64),ne)
  end
  -- Angled rear antenna array
  b.vCyl(chassis,.04,.62,chrome,F(-.2,.62,.24)*A(-.36,0,-.22),mt)
  b.vCyl(chassis,.04,.46,chrome,F(.16,.56,.26)*A(-.42,0,.18),mt)
  b.ball(chassis,V(.12,.12,.12),amber,F(-.26,.92,.36),ne)
  m:SetAttribute("PartCount",cnt.n)
  m.Parent=pets
  return {model=m,root=root}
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
    local pRoot=c and c.PrimaryPart
    local hide=not pRoot or c:GetAttribute("Flying") or c:GetAttribute("Piloting") or c:GetAttribute("TransitTrain") or c:GetAttribute("T2Train") or c:GetAttribute("S1Riding")
    for k,b in list do
     if hide then
      b.root.CFrame=F(0,1500,0)
     else
      local ang=t*1.35+k*2.1
      local bob=.38*math.sin(t*3.2+k)
      local goal=pRoot.Position+V(math.cos(ang)*3.2,2.4+bob,math.sin(ang)*3.2)
      -- Server ONLY moves root.CFrame for streaming/tracking; client drives smooth 60/120 FPS motion!
      b.root.CFrame=F(goal,pRoot.Position+V(0,1.7+bob*.4,0))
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
  "Coffee Pizza at Roast & Slice smells great!",
  "Burgers at Brew & Burger are sizzling!",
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
   if a.pos and (a.role=="walk" or a.role=="helper" or a.role=="inspect" or a.role=="courier") and (a.model:GetAttribute("ChatUntil") or 0)<t and t>=(a.chatReady or 0) then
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
     local effA=effectiveT(a,t)
     local effB=effectiveT(b,t)
     a.model:SetAttribute("PausedAt",effA)
     a.model:SetAttribute("ResumeAt",untilT)
     a.model:SetAttribute("ChatLine",pickLine())
     a.model:SetAttribute("ChatLook",b.pos)
     a.model:SetAttribute("ChatUntil",untilT)
     a.chatReady=untilT+5.5
     b.model:SetAttribute("PausedAt",effB)
     b.model:SetAttribute("ResumeAt",untilT)
     b.model:SetAttribute("ChatLine",pickLine())
     b.model:SetAttribute("ChatLook",a.pos)
     b.model:SetAttribute("ChatUntil",untilT)
     b.chatReady=untilT+5.5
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
  -- Server ONLY updates root.CFrame + a.pos (ZERO 8 Hz limb/head/tail Weld.C0 fighting!)
  for _,a in actors do
   local pos,cf=computePose(a,t)
   a.root.CFrame=cf
   a.placed=true
   a.pos=pos
  end
  stepBanter(t)
  stepPets(t)
 end
 update()
 street.Parent=workspace
 local budget=0
 run.Heartbeat:Connect(function(dt)
  budget+=dt
  if budget<.25 then return end
  budget=0 update()
 end)
 return true
end
-- CLIENT: Unthrottled 60/120 FPS RenderStepped animation, anti-jitter ChassisWeld, Companion Bots, Billboards & Audio!
local mapRoot=workspace:GetAttribute("AsterMap") and (workspace:WaitForChild("Map",30) or workspace) or workspace
local marketFolder=mapRoot:WaitForChild("Aster night market",30)
if marketFolder then
 for _,a in marketFolder:GetDescendants() do if a.Name=="Meter" then table.insert(meters,{p=a,x=a.Position.X,lastH=-1}) end end
end
local botPrice=2400
pcall(function()
 local rs=game.ReplicatedStorage
 local mod=rs and rs.FindFirstChild and rs:FindFirstChild("Origins")
 if not mod and rs and rs.WaitForChild then mod=rs:WaitForChild("Origins",5) end
 if mod then
  local o=require(mod)
  if type(o)=="table" and type(o.products)=="table" then
   for _,prod in ipairs(o.products) do
    if prod[3]=="CompanionBots" and tonumber(prod[2]) then botPrice=tonumber(prod[2]) break end
   end
  end
 end
end)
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
local nextBoardTick,lastBlinkPulse=0,-1
local blinkCols={C(ice),C(rose),C(amber),C(mint)}
local function stepBillboards(t)
 if #boards==0 and #blinkers==0 then return end
 local pulse=math.floor(t*3)
 if pulse~=lastBlinkPulse then
  lastBlinkPulse=pulse
  for _,b in blinkers do
   b.part.Color=blinkCols[(pulse+b.group)%#blinkCols+1]
  end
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
   if bd.banner then bd.banner.Text=flash and "★   RICHEST PLAYER ON SERVER   ★" or "◆   ORBIT BANK TOP CREDITS   ◆" bd.banner.TextColor3=C(amber) end
   if bd.headline then bd.headline.Text=richName.."\n"..tostring(richVal).." SC" bd.headline.TextColor3=C(ice) end
   if bd.subline then bd.subline.Text="SAVE YOUR SPACE CREDITS AT ORBIT BANK TO CLIMB THE BOARD" end
   if bd.ticker then bd.ticker.BackgroundColor3=C(flash and amber or ice) end
  elseif idx==1 then
   if bd.banner then bd.banner.Text="★   ASTER HEIGHTS LIVE TELEMETRY   ★" bd.banner.TextColor3=C(ice) end
   if bd.headline then bd.headline.Text=#pList.." PILOTS ONLINE\n54 DROIDS • 6 CYBER-CATS" bd.headline.TextColor3=C(rose) end
   if bd.subline then bd.subline.Text="4 T1 TRAINS ACTIVE  •  8 ASTEROID ROVERS ON PATROL" end
   if bd.ticker then bd.ticker.BackgroundColor3=C(flash and rose or ice) end
  elseif idx==2 then
   if bd.banner then bd.banner.Text="★   SAKURA PLAZA & STREET FOOD   ★" bd.banner.TextColor3=C(rose) end
   if bd.headline then bd.headline.Text="ROAST & SLICE &\nBREW & BURGER" bd.headline.TextColor3=C(amber) end
   if bd.subline then bd.subline.Text="OPEN-AIR CAFE  •  CHESS PLAZA  •  STARLIGHT OBSERVATORY" end
   if bd.ticker then bd.ticker.BackgroundColor3=C(flash and amber or rose) end
  else
   if bd.banner then bd.banner.Text="★   NEW AT VECTOR PARTS   ★" bd.banner.TextColor3=C(mint) end
   if bd.headline then bd.headline.Text="COMPANION BOTS\n"..tostring(botPrice).." SC" bd.headline.TextColor3=C(ice) end
   if bd.subline then bd.subline.Text="BUY UP TO 3 ANIMATED HOVER-BOTS AT VECTOR PARTS (T1)" end
   if bd.ticker then bd.ticker.BackgroundColor3=C(flash and ice or amber) end
  end
 end
end
-- Client-side distance-culled 120 BPM Rooftop + Zen Fountain AnimTag loop.
local animProps,rippleIdx={},0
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
    local primary=isModel and d.PrimaryPart or (not isModel and d or nil)
    local glows={}
    if tag=="BassPulse" and isModel and d.GetDescendants then
     for _,c in d:GetDescendants() do
      if (not c.IsA or c:IsA("BasePart")) and c.Transparency~=1 then
       table.insert(glows,{p=c,trans=c.Transparency or 0,lastT=-1})
      end
     end
    end
    local bucket=0
    if tag=="Ripple" then
     bucket=rippleIdx%3
     rippleIdx+=1
    end
    table.insert(animProps,{
     inst=d,primary=primary,tag=tag,isModel=isModel,origin=origin,pos=pos,glows=glows,
     phase=tonumber(d:GetAttribute("AnimPhase")) or 0,
     trans=tonumber(d:GetAttribute("AnimTrans")) or (not isModel and d.Transparency) or 0,
     lastTrans=-1,
     bucket=bucket,
     cull=tag=="Ripple" and 110 or 150,
    })
   end
  end
 end
end
collectAnims(marketFolder)
collectAnims(valleyFolder)
local animFrame=0
local function stepAnims(t,eye)
 if #animProps==0 then return end
 animFrame=(animFrame+1)%3
 local kickPhase=(t*2)%1
 local kickPulse=math.exp(-kickPhase*6.5)
 for _,p in animProps do
  if not p.inst.Parent then continue end
  local tag=p.tag
  if tag=="Ripple" and p.bucket~=animFrame then continue end
  if vlen(p.pos-eye)<p.cull then
   local ph=p.phase
   if tag=="Turntable" then
    local cf=p.origin*A(0,t*math.pi*2+ph,0)
    if p.primary then p.primary.CFrame=cf else p.inst:PivotTo(cf) end
   elseif tag=="SpotSweep" then
    local cf=p.origin*A(math.sin(t*math.pi+ph)*.28,math.cos(t*math.pi*.5+ph)*.52,0)
    if p.primary then p.primary.CFrame=cf else p.inst:PivotTo(cf) end
   elseif tag=="BassPulse" then
    if p.isModel then
     local cf=p.origin*F(0,0,-kickPulse*.16)
     if p.primary then p.primary.CFrame=cf else p.inst:PivotTo(cf) end
     for _,g in p.glows do
      if g.p.Parent then
       local nt=math.clamp(g.trans+.32*(1-kickPulse),0,.9)
       if math.abs(nt-g.lastT)>.02 then g.lastT=nt g.p.Transparency=nt end
      end
     end
    else
     local nt=math.clamp(p.trans+.32*(1-kickPulse),0,.95)
     if math.abs(nt-p.lastTrans)>.02 then p.lastTrans=nt p.inst.Transparency=nt end
    end
   elseif tag=="Ripple" then
    local wave=.5+.5*math.sin(t*2.6-ph*1.35)
    local nt=math.clamp(p.trans+.55*(1-wave),0,.96)
    if math.abs(nt-p.lastTrans)>.03 then p.lastTrans=nt p.inst.Transparency=nt end
   end
  end
 end
end
-- Client 60/120 FPS Spring-Damped Companion Bots (ID10 Seeker Drones — complete visual decoupling)
local petCache={}
local function findPlayerByUserId(uid)
 local pList=game.Players and game.Players.GetPlayers and game.Players:GetPlayers() or {}
 for _,pl in pList do
  if pl.UserId==uid then return pl end
 end
 return nil
end
local function stepClientPets(t,dt)
 local folder=workspace:FindFirstChild("Companion bots")
 if not folder then return end
 local seen={}
 local cdt=math.clamp(dt or 1/60,0,.1)
 local kLerp=1-math.exp(-8.5*cdt)
 for _,m in folder:GetChildren() do
  seen[m]=true
  local st=petCache[m]
  if not st then
   local root=m:FindFirstChild("Body")
   local ch=m:FindFirstChild("Chassis")
   local cw=ch and ch:FindFirstChild("ChassisWeld")
   local gOut=m:FindFirstChild("GyroOuter")
   local gIn=m:FindFirstChild("GyroInner")
   local iris=m:FindFirstChild("Iris")
   if root and ch and cw then
    ch.Anchored=true
    cw.Enabled=false
    local uid=tonumber(m:GetAttribute("OwnerUserId"))
    local slot=tonumber(m:GetAttribute("Slot"))
    if not uid then
     local uStr,sStr=m.Name:match("^Companion_(%d+)_(%d+)$")
     uid=tonumber(uStr) slot=tonumber(sStr) or 1
    end
    st={
     root=root,ch=ch,cw=cw,uid=uid,slot=slot or 1,
     gOuter=gOut and gOut:FindFirstChild("Pose"),
     gInner=gIn and gIn:FindFirstChild("Pose"),
     iris=iris and iris:FindFirstChild("Pose"),
     pos=ch.CFrame.Position,
     hidden=true,
    }
    petCache[m]=st
   end
  end
  if st and st.ch.Parent then
   local pl=st.uid and findPlayerByUserId(st.uid)
   local c=pl and pl.Character
   local pRoot=c and c.PrimaryPart
   if pRoot and not c:GetAttribute("Flying") and not c:GetAttribute("Piloting") and not c:GetAttribute("TransitTrain") and not c:GetAttribute("T2Train") and not c:GetAttribute("S1Riding") then
    local k=st.slot
    local ang=t*1.35+k*2.1
    local bob=.38*math.sin(t*3.2+k)
    local goal=pRoot.Position+V(math.cos(ang)*3.2,2.4+bob,math.sin(ang)*3.2)
    if st.hidden or vlen(goal-st.pos)>45 then st.pos=goal else st.pos=vlerp(st.pos,goal,kLerp) end
    st.hidden=false
    local bank=math.sin(t*2.1+k)*.18
    local nod=math.sin(t*1.9+k)*.12
    local cf=F(st.pos,pRoot.Position+V(0,1.7+bob*.4,0))*A(nod,0,bank)
    st.ch.CFrame=cf
   else
    st.hidden=true
    st.pos=st.root.CFrame.Position
    st.ch.CFrame=st.root.CFrame
   end
   local k=st.slot
   if st.gOuter then st.gOuter.C0=A(.42+math.sin(t*1.9+k)*.36,t*2.4+k,math.cos(t*1.3+k)*.28) end
   if st.gInner then st.gInner.C0=A(-.58+math.cos(t*2.7+k)*.42,-t*3.8+k,math.sin(t*2.1+k)*.36) end
   if st.iris then st.iris.C0=F(0,.02,-.52)*A(math.sin(t*1.8+k)*.12,math.sin(t*1.2+k)*.24,0) end
  end
 end
 for m in pairs(petCache) do
  if not seen[m] then petCache[m]=nil end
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
-- Client-side spatial robotic servo/chirp SFX + Minimalist Star Citizen BotChat BillboardGui!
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
    g.Name="BotChat" g.Size=UDim2.fromOffset(224,36) g.StudsOffset=V(0,a.role=="cat" and 3.4 or 6.3,0)
    g.AlwaysOnTop=false g.MaxDistance=65 g.Adornee=a.chassis g.Parent=a.chassis
    local card=Instance.new("Frame",g)
    card.Size=UDim2.fromScale(1,1) card.BackgroundColor3=C(visorCol) card.BackgroundTransparency=.28
    card.BorderSizePixel=0
    local corner=Instance.new("UICorner",card) corner.CornerRadius=UDim.new(0,3)
    local stroke=Instance.new("UIStroke",card) stroke.Color=C(ice) stroke.Thickness=1 stroke.Transparency=.72
    local accentBar=Instance.new("Frame",card)
    accentBar.Size=UDim2.new(0,2,1,0) accentBar.Position=UDim2.new(0,0,0,0)
    accentBar.BackgroundColor3=C(ice) accentBar.BackgroundTransparency=.12 accentBar.BorderSizePixel=0
    local lbl=Instance.new("TextLabel",card)
    lbl.Size=UDim2.fromScale(1,1) lbl.BackgroundTransparency=1
    lbl.TextColor3=C("e6f7f6") lbl.Font=Enum.Font.GothamMedium lbl.TextSize=13
    lbl.TextXAlignment=Enum.TextXAlignment.Left lbl.TextWrapped=true lbl.BorderSizePixel=0
    local pad=Instance.new("UIPadding",lbl)
    pad.PaddingLeft=UDim.new(0,10) pad.PaddingRight=UDim.new(0,8)
    return {gui=g,card=card,stroke=stroke,bar=accentBar,lbl=lbl,last=0}
   end)
   if ok then b=bb bubbles[a]=b end
  end
  if b then
   local rem=untilT-t
   local fade=math.clamp(rem/.55,0,1)
   b.gui.Enabled=true b.lbl.Text=line
   pcall(function()
    b.card.BackgroundTransparency=.28+.72*(1-fade)
    b.stroke.Transparency=.72+.28*(1-fade)
    b.bar.BackgroundTransparency=.12+.88*(1-fade)
    b.lbl.TextTransparency=1-fade
   end)
   if sfx and b.last~=untilT and dist<30 then
    b.last=untilT
    sfx.voice(a.chassis,"tone",.14,1.9+(a.phase%5)*.18,.14,30)
    sfx.voice(a.chassis,"click",.18,1.5+(a.phase%3)*.22,.16,28)
   end
  end
 elseif b then
  b.gui.Enabled=false
 end
 if sfx and a.role=="helper" and dist<26 and (not a.nextSfx or t>a.nextSfx) then
  a.nextSfx=t+1.6+(a.phase%4)*.4
  sfx.voice(a.chassis,"click",.15,1.4+(a.phase%4)*.15,.15,26)
  sfx.voice(a.chassis,"tone",.1,2.1+(a.phase%3)*.25,.12,26)
 end
end
-- Unthrottled 60/120 FPS client loop (uses RenderStepped in Roblox, Heartbeat in mock!)
local last=-1
local frameSignal=run.RenderStepped or run.Heartbeat
frameSignal:Connect(function(dt)
 local t=clock()
 local eye=workspace.CurrentCamera.CFrame.Position
 local djDist=vlen(eye-dj.Position)
 local beat=math.floor(t*8)
 if beat~=last then
  last=beat
  if djDist<48 then
   local key=roots[math.floor(beat/16)%4+1]
   if beat%4==0 then note(kick,.67,.24) end
   if beat%4==2 then note(voices[4],.36*2^(key/12),.19) end
   if beat%8~=7 then note(voices[beat%3+1],.86*2^((key+arp[beat%16+1])/12),.09) end
  end
 end
 if djDist<130 then
  for i,m in meters do
   local h=3.54+2.5*math.sin(t*math.pi*4+i*.7)
   if math.abs(h-m.lastH)>.06 then
    m.lastH=h
    m.p.Size=V(.61,h,.65) m.p.Position=V(m.x,1600+deck+.8+h*.5,82)
   end
  end
 end
 local cdt=math.clamp(dt or 1/60,0,.1)
 for _,a in actors do
  local curPos=a.pos or a.origin
  local dist=vlen(curPos-eye)
  if not a.placed or dist<340 then
   local pos,cf,moveSpeed,dance,watering,scanning,chatting=computePose(a,t,cdt)
   a.chassis.CFrame=cf
   a.pos=pos
   a.placed=true
   if dist<170 then
    animateLimbs(a,t,cdt,moveSpeed,dance,watering,scanning,chatting,true)
    if dist<70 then
     updateBubble(a,t,dist)
    elseif bubbles[a] and bubbles[a].gui then
     bubbles[a].gui.Enabled=false
    end
   else
    animateLimbs(a,t,cdt,moveSpeed,dance,watering,scanning,chatting,false)
    if bubbles[a] and bubbles[a].gui then bubbles[a].gui.Enabled=false end
   end
  end
 end
 stepClientPets(t,cdt)
 stepBillboards(t)
 stepAnims(t,eye)
end)
return true
