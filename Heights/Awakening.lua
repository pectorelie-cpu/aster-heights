-- First-person suit rig. Coordinates are relative to the mattress centre, with feet toward +Z.
local V,F,A,C=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromHex
local run=game:GetService("RunService")
local pl=game.Players.LocalPlayer
local function ease(t,a,b)
 local u=math.clamp((t-a)/(b-a),0,1)
 return u*u*(3-2*u)
end
local steel,dark,white,brass="434f57","141e29","c6c7bb","c57c3d"
local insignia={"f3b86e","67ded5","c6a4ff"}
-- One part cache per viewmodel. Both the cinematic and walking camera use the same cuts.
local function suit(rig,owner)
 local pl=owner or pl
 local parts,colors={},{}
 local glove,trim
 local function style()
  local swatch=pl:GetAttribute("GloveColor")
  glove=type(swatch)=="string" and #swatch==6 and string.match(swatch,"^%x+$") and swatch or "273442"
  trim=insignia[pl:GetAttribute("Faction")] or brass
 end
 style()
 local function draw(id,cf,size,c,ball)
  local p=parts[id]
  if not p then
   p=Instance.new("Part") p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false
   p.Name=id p.CastShadow=false
   p.Material=(c==dark or c==glove) and Enum.Material.Fabric or Enum.Material.Metal
   if ball then p.Shape=Enum.PartType.Ball end
   p.Parent=rig parts[id]=p
  end
  if p.Size~=size then p.Size=size end
  if colors[id]~=c then p.Color=C(c) colors[id]=c end
  p.CFrame=cf
 end
 local function link(id,a,b,w,h,c,up)
  local cf=CFrame.lookAt((a+b)*.5,b,up or V(0,1,0))
  draw(id,cf,V(w,h,(a-b).Magnitude+.04),c)
  return cf
 end
 local function hand(id,cf,pose)
  local curl=pose and pose.curl or 0
  draw(id,cf,V(.46,.22,.52),glove)
  draw(id.."plate",cf*F(0,.116,.015),V(.37,.064,.32),steel)
  draw(id.."badge",cf*F(.1,.153,.015),V(.035,.01,.23),trim)
  for n=1,4 do
   local index=id=="R" and n or 5-n
   local flex=pose and index<=pose.open and 0 or curl
   local spread=pose and pose.split and (index==1 and 1 or index==2 and -1 or 0)*.24 or 0
   local finger=cf*F((n-2.5)*.11,0,-.22)*A(-.15-1.42*flex,(n-2.5)*-.045+spread,0)*F(0,0,-.155)
   draw(id.."f"..n,finger,V(.101,.139,.29),glove)
   draw(id.."k"..n,finger*F(0,.07,.065),V(.084,.048,.095),steel)
   draw(id.."tip"..n,finger*F(0,0,-.125)*A(-.37-1.05*flex,0,0)*F(0,0,-.068),V(.096,.126,.138),glove)
  end
  local side=id=="L" and 1 or -1
  local extension=pose and pose.thumb or 0
  local tuck=curl*(1-extension)
  local thumb=cf*F(side*(.266+.105*extension-.132*tuck),-.035-.15*tuck,-.092+.12*extension)*A(-.25,-side*(.29+1.14*extension-1.49*tuck),0)
  draw(id.."thumb",thumb,V(.144,.17,.34+.11*extension),glove)
 end
 local function torso(frame)
  draw("Waist",frame*F(0,.19,0),V(1.37,.57,.72),dark)
  draw("Harness",frame*F(0,.39,0),V(1.48,.21,.79),steel)
  draw("Buckle",frame*F(0,.39,-.42),V(.31,.17,.08),brass)
  draw("Jacket",frame*F(0,.97,0),V(1.42,1.06,.73),dark)
  local chest=frame*F(0,1.23,-.025)
  for _,side in {-1,1} do
   local pad=chest*F(side*.355,-.03,-.35)*A(0,-side*.11,0)
   draw("Shell"..side,pad,V(.65,.62,.155),white)
   draw("Binding"..side,pad*F(side*.214,-.18,-.086),V(.107,.93,.062),steel)
   draw("Clip"..side,pad*F(side*.214,-.27,-.128),V(.14,.11,.027),brass)
   draw("Radio"..side,frame*F(side*.53,.45,-.427),V(.31,.35,.13),dark)
   draw("Seam"..side,frame*F(side*.53,.54,-.50),V(.31,.055,.024),steel)
   if side<0 then
    for i=1,3 do draw("Bar"..i,pad*F(-.05+i*.086,.008,-.094)*A(0,0,-.23),V(.057,.215,.035),trim) end
   end
  end
  draw("Zip",frame*F(0,.87,-.387),V(.05,.82,.04),steel)
  return chest
 end
 local function leg(id,hip,knee,foot,forward,bend)
   link(id.."leg",hip,knee,.66,.65,steel,forward+V(0,1.3,0))
   draw(id.."knee",F(knee),V(.72,.72,.69),dark,true)
   draw(id.."armor",F(knee+V(0,.23*(1-bend),0)+forward*(.20*bend)),V(.61,.39,.61),white,true)
   local shin=link(id.."shin",knee,foot,.54,.52,dark,forward+V(0,1,0))
   draw(id.."band",shin*F(0,0,-.17),V(.56,.54,.13),brass)
   local boot=CFrame.lookAt(foot,foot+forward)*A((1-bend)*1.28,0,0)
   draw(id.."boot",boot*F(0,-.1,-.16),V(.57,.53,.94),dark)
   draw(id.."sole",boot*F(0,-.33,-.16),V(.6,.11,.99),steel)
 end
 return {draw=draw,link=link,hand=hand,leg=leg,torso=torso,style=style}
end
local function wake(halves,sound,finish,char,valid)
 if not valid() then return end
 local root=char:WaitForChild("HumanoidRootPart",8)
 if not root then finish() return end
 local bed=pl:GetAttribute("Berth")
 local born=os.clock()
 while not bed and os.clock()-born<6 do task.wait() bed=pl:GetAttribute("Berth") end
 if not valid() then return end
 if not bed then finish() return end
 local rig=Instance.new("Model",workspace) rig.Name="Suit"
 local outfit=suit(rig)
 local link,hand,leg,torso,draw=outfit.link,outfit.hand,outfit.leg,outfit.torso,outfit.draw
 local id="AsterWake"..tostring(os.clock())
 local start=os.clock()
 local hidden={}
 for _,p in char:GetDescendants() do if p:IsA("BasePart") then table.insert(hidden,p) end end
 local cam=workspace.CurrentCamera
 local done=false
 local function cleanup()
  if done then return end done=true
  run:UnbindFromRenderStep(id)
  if not valid() then rig:Destroy() return end

  for _,p in halves do p.Size=UDim2.fromScale(1,0) end
  rig:Destroy() cam.CameraType=Enum.CameraType.Custom cam.FieldOfView=73
  cam.CFrame=CFrame.lookAt(root.Position+V(0,1.55,0),root.Position+V(0,1.46,-5))
  finish()
 end
 task.delay(9,cleanup)
 local step=0
 run:BindToRenderStep(id,Enum.RenderPriority.Camera.Value+12,function()
  local t=os.clock()-start
  if not valid() or t>7.65 or not char.Parent then cleanup() return end
  if t>.5 and step==0 then sound("Chime") step=1 end
  if t>3.1 and step==1 then sound("Cloth") step=2 end
  if t>4.78 and step==2 then sound("Step") step=3 end
  if t>5.85 and step==3 then sound("Cloth") step=4 end
  local blink=.51*(1-ease(t,.28,1.83))+.32*(ease(t,1.3,1.52)-ease(t,1.52,1.95))
  for _,p in halves do p.Size=UDim2.fromScale(1,blink) end
  for _,p in hidden do if p.Parent then p.LocalTransparencyModifier=1 end end
  local sit=ease(t,1.8,3.54)
  local turn=ease(t,3.22,5.04)
  local rise=ease(t,5.27,6.54)
  local face=ease(t,6.25,7.61)
  local lean=math.sin(math.pi*rise)
  local yaw=turn*math.pi*.5
  local forward=V(math.sin(yaw),0,math.cos(yaw))
  local lateral=V(math.cos(yaw),0,-math.sin(yaw))
  local hips=bed+V(3.43*turn+2.37*rise,.41+.07*sit+.12*rise,.12)
  local spine=(1-sit)*1.51-.22*lean
  local eye=hips+forward*(.23*math.cos(spine)-2.15*math.sin(spine))
   +V(0,2.15*math.cos(spine)+.23*math.sin(spine)+.026*math.sin(3*t),0)
  eye=eye:Lerp(root.Position+V(0,1.55,0),face)
  local theta=yaw+face*math.pi*.5
  -- Roll the view from the ceiling to the raised glove, then to the bed edge.
  local pitch=1.48-1.6*ease(t,1.15,2.54)-.64*ease(t,2.5,3.85)+.74*ease(t,4.85,6.38)
  local look=V(math.sin(theta)*math.cos(pitch),math.sin(pitch),math.cos(theta)*math.cos(pitch))
  cam.CameraType=Enum.CameraType.Scriptable cam.FieldOfView=77+4*sit-8*rise
  cam.CFrame=CFrame.lookAt(eye,eye+look)*A(0,0,.052*math.sin(3.6*t)*(1-rise))
  cam.Focus=F(eye+look*4)
  local chest=torso(CFrame.lookAt(hips,hips+forward)*A(spine,0,0))
  for _,s in {-1,1} do
   local id=s==1 and "L" or "R"
   local hip=hips+lateral*(s*.38)
   local bend=ease(t,3.45+s*.12,5.02+s*.09)
   local knee=hip+forward*(1.34-.72*rise)+V(0,.49*math.sin(math.pi*turn)+.2*sit-1.21*rise,0)
   local foot=hip+forward*(2.66-1.46*bend-1.14*rise)+V(0,.12-2.21*bend-.19*rise+.6*math.sin(math.pi*bend),0)
   leg(id,hip,knee,foot,forward,bend)
   local shoulder=chest.Position+lateral*s*.76
   local palm=hips+forward*(1.18-.98*turn)+lateral*s*.99+V(0,.23-.6*turn,0)
   local lift=math.sin(math.pi*ease(t,.8,3.38))*(s==1 and 1 or .18)
   palm=palm:Lerp(eye+forward*1.17+lateral*s*.39+V(0,.08,0),lift)
   palm=palm:Lerp(eye+forward*.72+lateral*s*.91-V(0,1.94,0),rise)
   local elbow=(shoulder+palm)*.5+lateral*s*.28-V(0,.35,0)
   local wrist=palm-forward*.31
   link(id.."arm",shoulder,elbow,.46,.49,steel)
   local fore=link(id.."sleeve",elbow,wrist,.41,.42,white)
   draw(id.."seal",fore*F(0,0,-(wrist-elbow).Magnitude*.4),V(.44,.45,.16),dark)
   hand(id,CFrame.lookAt(palm,palm+forward)*A(lift*.84,0,s*.14))
  end
 end)
end

return {suit=suit,wake=wake}
