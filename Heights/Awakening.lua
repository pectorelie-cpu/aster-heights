-- Shared suit for the registry, wake sequence, first-person camera and visible crew.
local V,F,A,C=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromHex
local run=game:GetService("RunService")
local pl=game.Players.LocalPlayer
local function ease(t,a,b)
 local u=math.clamp((t-a)/(b-a),0,1)
 return u*u*(3-2*u)
end
local steel,dark,white,brass="434f57","141e29","c6c7bb","c57c3d"
local origin=game.ReplicatedStorage:WaitForChild("Origins")
local catalog=origin and require(origin)
-- One part cache per viewmodel. Both the cinematic and walking camera use the same cuts.
local function suit(rig,owner,coarse,root)
 local joints,frames={},{}
 local pl=owner or pl
 local parts,colors={},{}
 local sitW,cuffW,ctrlW,lastOutside
 local glove,trim,kind,paint,metal
 local function style()
  local swatch=pl:GetAttribute("GloveColor")
  glove=type(swatch)=="string" and #swatch==6 and string.match(swatch,"^%x+$") and swatch or "273442"
  local faction=catalog and catalog.houses[pl:GetAttribute("Faction")]
  trim=faction and faction[3] or brass
  kind=pl:GetAttribute("Suit") or 1
  local palette=catalog and catalog.suits[kind]
  paint=palette and palette[2] or white
  metal=palette and palette[3] or steel
 end
 style()
 local function draw(id,cf,size,c,ball)
  if c==white or c=="b6c1bd" then c=paint elseif c==steel then c=metal end
  local p=parts[id]
  if not p then
   p=Instance.new("Part") p.Anchored=root==nil p.CanCollide=false p.CanTouch=false p.CanQuery=false
   p.Name=id p.CastShadow=false
   local lit=id=="Glint" or id=="PackTrim" or id=="CoreStrip" or id:match("^Lamp") or id:match("^Mark") or id:match("^Beam")
   p.Material=lit and Enum.Material.Neon or (c==dark or c==glove) and Enum.Material.Fabric or Enum.Material.Metal
   if ball then p.Shape=Enum.PartType.Ball end
   if root then
    p.Massless=true p.RootPriority=-127
    local joint=Instance.new("Weld")
    joint.Name="EVAJoint" joint.Part0=root joint.Part1=p
    joint.Parent=p joints[id]=joint
   end
   p.Parent=rig parts[id]=p
  end
  if p.Size~=size then p.Size=size end
  if colors[id]~=c then p.Color=C(c) colors[id]=c end
  if root then
   -- Keep joints in avatar space. Finger transforms are relative to the palm,
   -- so walking and turning never resend every knuckle on the network.
   local joint=joints[id]
   local palm=id:sub(1,1)
   if id~=palm and parts[palm] and id:match("^[LR]%l") then
    local suffix=id:sub(2)
    if suffix=="plate" or suffix=="badge" or suffix=="thumb" or suffix:match("^[fk]%d$") or suffix:match("^tip%d$") then
     if joint.Part0~=parts[palm] then joint.Part0=parts[palm] end
     cf=frames[palm]:ToObjectSpace(cf)
    end
   end
   if not frames[id] or not frames[id]:FuzzyEq(cf,.0001) then
    joint.C0=cf frames[id]=cf
   end
  else p.CFrame=cf end
  return p
 end
 local function link(id,a,b,w,h,c,up)
  local cf=CFrame.lookAt((a+b)*.5,b,up or V(0,1,0))
  draw(id,cf,V(w,h,(a-b).Magnitude+.04),c)
  return cf
 end
 local function hand(id,cf,pose)
  local curl=pose and pose.curl or 0
  if coarse then draw(id,cf*F(0,0,-.12),V(.47,.27,.68),glove,true) return end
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
  if coarse then
   draw("Body",frame*F(0,.82,0),V(1.48,1.58,.85),white)
   draw("Belt",frame*F(0,.36,0),V(1.56,.23,.93),steel)
   return frame*F(0,1.23,0)
  end
  draw("Waist",frame*F(0,.19,0),V(1.37,.57,.72),dark)
  draw("Harness",frame*F(0,.39,0),V(1.48,.21,.79),steel)
  draw("Buckle",frame*F(0,.39,-.42),V(.31,.17,.08),brass)
  draw("Jacket",frame*F(0,.97,0),V(1.42,1.06,.73),dark)
  local chest=frame*F(0,1.23,-.025)
  for _,side in {-1,1} do
   local pad=chest*F(side*.355,-.03,-.35)*A(0,-side*.11,0)
   local thick=kind==2 and .24 or .155
   draw("Shell"..side,pad,V(.65,kind==3 and .76 or .62,thick),white)
   local pauldron=chest*F(side*.87,.02,.02)*A(0,0,side*(kind==4 and .41 or .17))
   local width=kind==2 and .72 or kind==4 and .47 or .58
   draw("Guard"..side,pauldron,V(width,.44,.74),white,true)
   draw("Mark"..side,pauldron*F(0,.06,-.34),V(.28,.067,.041),trim)
   draw("Binding"..side,pad*F(side*.214,-.18,-.086),V(.107,.93,.062),steel)
   draw("Clip"..side,pad*F(side*.214,-.27,-.128),V(.14,.11,.027),brass)
   draw("Radio"..side,frame*F(side*.53,.45,-.427),V(.31,.35,.13),dark)
   draw("Seam"..side,frame*F(side*.53,.54,-.50),V(.31,.055,.024),steel)
   if side<0 then
    for i=1,3 do draw("Bar"..i,pad*F(-.05+i*.086,.008,-.094)*A(0,0,-.23),V(.057,.215,.035),trim) end
   end
  end
  draw("Zip",frame*F(0,.87,-.387),V(.05,.82,.04),steel)
  draw("CoreStrip",frame*F(0,1.18,-.46),V(.42,.12,.06),trim)
  draw("CollarRim",frame*F(0,1.52,-.26),V(.92,.1,.48),white)
  return chest
 end
 local function leg(id,hip,knee,foot,forward,bend,up)
   local u=up or V(0,1,0)
   if coarse then
    link(id.."leg",hip,knee,.62,.62,steel,forward)
    link(id.."shin",knee,foot,.54,.56,white,forward)
    draw(id.."boot",CFrame.lookAt(foot,foot+forward,u),V(.6,.65,.78),dark)
    return
   end
   link(id.."leg",hip,knee,.66,.65,steel,forward+u*1.3)
   draw(id.."knee",F(knee),V(.72,.72,.69),dark,true)
   draw(id.."armor",F(knee+u*(.23*(1-bend))+forward*(.20*bend)),V(.61,.39,.61),white,true)
   local shin=link(id.."shin",knee,foot,.54,.52,dark,forward+u)
   draw(id.."band",shin*F(0,0,-.17),V(.56,.54,.13),brass)
   local boot=CFrame.lookAt(foot,foot+forward,u)*A((1-bend)*1.28,0,0)
   draw(id.."boot",boot*F(0,-.1,-.16),V(.57,.53,.94),dark)
   draw(id.."sole",boot*F(0,-.33,-.16),V(.6,.11,.99),steel)
 end
 local function helmet(frame)
  local head=frame*F(0,2.24,-.05)
  local wide=kind==2 and 1.49 or kind==4 and 1.16 or 1.32
  draw("Collar",frame*F(0,1.59,0),V(1.31,.2,.96),steel)
  draw("Helmet",head,V(wide,1.29,1.18),white,true)
  draw("Visor",head*F(0,.02,-.31),V(wide*.93,.86,.81),kind==3 and "143c48" or "101d2c",true)
  if coarse then return end
  draw("Glint",head*F(0,.19,-.68),V(.52,.037,.026),trim)
  draw("Breather",head*F(0,-.37,-.48),V(.65,.21,.23),steel)
  draw("Pack",frame*F(0,1,.57),V(1.18,1.3,.46),steel)
  draw("PackTrim",frame*F(0,1.3,.81),V(.72,.08,.04),trim)
  for _,s in {-1,1} do
   draw("Seal"..s,head*F(s*wide*.47,0,0),V(.17,.55,.49),dark,true)
   draw("Beam"..s,head*F(s*wide*.525,.025,-.03),V(.09,.26,.27),trim,true)
   draw("Valve"..s,head*F(s*.17,-.37,-.61),V(.145,.055,.05),dark)
   local mount=head*F(s*wide*.38,.44,-.15)
   if kind==1 then
    draw("Survey"..s,mount,V(.22,.23,.41),steel)
    draw("Lamp"..s,mount*F(0,0,-.21),V(.15,.16,.03),"d6f9ff")
   elseif kind==2 then
    draw("Brow"..s,mount*F(-s*.23,.02,-.25),V(.72,.15,.69),white)
    draw("Spar"..s,head*F(s*.52,-.17,-.49)*A(0,0,-s*.42),V(.13,.74,.15),steel)
   elseif kind==3 then
    draw("Cylinder"..s,frame*F(s*.59,.98,.67),V(.35,1.43,.37),white,true)
    draw("Feed"..s,head*F(s*.43,-.41,-.24)*A(-.57,0,0),V(.23,.29,.83),steel)
   else
    draw("Fin"..s,mount*A(-.31,0,-s*.28),V(.1,.69,.36),steel)
    draw("Edge"..s,mount*A(-.31,0,-s*.28)*F(0,.29,-.19),V(.09,.11,.021),trim)
   end
  end
 end
 -- Waist origin and forward direction are shared by the preview and world poses.
 local function outside(waist,phase,speed,seated,pilot,gesture,controls,cuff,sip)
  local hasControls=controls and controls[-1] and controls[1] and controls[-1].Parent and controls[1].Parent
  local sitT=seated and 1 or 0
  local cuffT=cuff and 1 or 0
  local ctrlT=hasControls and 1 or 0
  local now=workspace:GetServerTimeNow()
  if not lastOutside or (root and speed==0 and not cuff and not sip and not gesture and not pilot) then
   sitW=sitT cuffW=cuffT ctrlW=ctrlT
  else
   local dt=math.clamp(now-lastOutside,0,.12)
   local k=1-math.exp(-12*dt)
   sitW+=(sitT-sitW)*k
   cuffW+=(cuffT-cuffW)*k
   ctrlW+=(ctrlT-ctrlW)*k
   if math.abs(sitT-sitW)<.002 then sitW=sitT end
   if math.abs(cuffT-cuffW)<.002 then cuffW=cuffT end
   if math.abs(ctrlT-ctrlW)<.002 then ctrlW=ctrlT end
  end
  lastOutside=now
  local forward=waist.LookVector
  local chest=torso(waist*A(-.045*speed,0,.026*speed*math.sin(phase)))
  helmet(waist)
  for _,s in {-1,1} do
   local id=s>0 and "R" or "L"
   local swing=math.sin(phase)*s*speed
   local lift=math.max(0,math.cos(phase)*s)*speed
   local hip=(waist*F(s*.38,0,0)).Position
   local knee=(waist*F(s*.38,-1.02+lift*.19,-.15-.34*swing)).Position
   local foot=(waist*F(s*.38,-2.14+lift*.36,-.68*swing)).Position
   if sitW>0 then
    local sKnee=hip+forward*1.01-waist.UpVector*.09
    local sFoot=sKnee+forward*.12-waist.UpVector*1.1
    knee=knee+(sKnee-knee)*sitW
    foot=foot+(sFoot-foot)*sitW
   end
   leg(id,hip,knee,foot,forward,1,waist.UpVector)
   local palm=waist*F(s*1.025,.01,-.21+.53*swing)*A(-1.22+.25*swing,0,-s*.72)
   if sitW>0 then
    local sPalm=waist*F(s*(pilot and .81 or .58),pilot and 1.1 or .18,-1.14)*A(0,0,-s*1.57)
    palm=palm:Lerp(sPalm,sitW)
   end
   if ctrlW>0 and hasControls then
    local grip=controls[s].CFrame
    if root then grip=root.CFrame:ToObjectSpace(grip) end
    local cPalm=grip*F(s*.127,.188,.088)*A(0,s*.49,-s*1.57)
    palm=palm:Lerp(cPalm,ctrlW)
   end
   local pose
   if sip and s>0 then
    local h=math.sin(math.pi*sip/2.65)
    local cup=waist*F(.63-.52*h,.69+1.12*h,-1.13+.22*h)*A(.79*h,0,0)
    palm=cup*F(.41,-.09,.1)*A(0,.35,-1.45)
    pose={curl=.75,open=0}
    for _,item in {{"Cup",0,.75,.63,"eee3cd"},{"Roast",.378,.025,.55,"462b20"},{"Rim",.26,.065,.64,"c8884e"}} do
     local piece=draw(item[1],cup*F(0,item[2],0)*A(0,0,math.pi/2),V(item[3],item[4],item[4]),item[5])
     piece.Shape=Enum.PartType.Cylinder piece.Transparency=0
    end
   else
    if cuffW>0 and s<0 then
     local cuffPalm=waist*F(.39,1.52,-1.07)*A(0,-math.pi/2,0)
     palm=palm:Lerp(cuffPalm,cuffW)
    end
    if gesture and (s>0 or cuffW<.5) then palm,pose=gesture(pl,s,palm,waist*F(0,2.18,0)) end
   end
   if s>0 and not sip and parts.Cup then
    parts.Cup.Transparency=1 parts.Roast.Transparency=1 parts.Rim.Transparency=1
   end
   local shoulder=(chest*F(s*.87,0,0)).Position
   local wrist=(palm*F(0,0,.26)).Position
   local elbow=(shoulder+wrist)*.5+waist.RightVector*s*.31-waist.UpVector*.36+forward*.04
   link(id.."arm",shoulder,elbow,.46,.49,steel,forward)
   local sleeve=link(id.."sleeve",elbow,wrist,.41,.42,white,forward)
   if root and s<0 then
    local restFace=sleeve*F(0,.24,0)*A(1.57,0,0)
    local face=cuffW>0 and restFace:Lerp(waist*F(-.2,1.55,-1.01)*A(.99,0,0),cuffW) or restFace
    draw("CuffLink",face,V(.54,.31,.06),brass)
    draw("CuffDisplay",face*F(0,0,-.04),V(.5,.27,.03),cuffW>.15 and "69deef" or dark)
   end
   draw(id.."seal",palm*F(0,0,.29),V(.44,.45,.16),dark)
   draw(id.."cuff",palm*F(0,0,.37),V(.45,.46,.05),brass)
   hand(id,palm,pose or {curl=pilot and 1 or .36,open=0})
  end
 end
 return {draw=draw,link=link,hand=hand,leg=leg,torso=torso,style=style,outside=outside}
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
 char:SetAttribute("Waking",true)
 pl:SetAttribute("SkipWake",nil)
 local rig=Instance.new("Model",workspace) rig.Name="Suit"
 local outfit=suit(rig)
 local link,hand,leg,torso,draw=outfit.link,outfit.hand,outfit.leg,outfit.torso,outfit.draw
 local id="AsterWake"..tostring(os.clock())
 local start=os.clock()
 local elapsed,lastTick=0,start
 local eyeEnd=V(0,1.65,-.28) -- Matches Body.lua's eye height (1.55) + CameraOffset (0, .1, -.28)
 local hidden={}
 for _,p in char:GetDescendants() do if p:IsA("BasePart") then table.insert(hidden,p) end end
 local done=false
 local function armUp(a,b,primary,fallback)
  local d=b-a
  local lenSq=d.X*d.X+d.Y*d.Y+d.Z*d.Z
  if lenSq<1e-6 then return primary end
  local dot=d.X*primary.X+d.Y*primary.Y+d.Z*primary.Z
  if dot*dot>.72*lenSq then return fallback end
  return primary
 end
 local function cleanup()
  if done then return end done=true
  run:UnbindFromRenderStep(id)
  char:SetAttribute("Waking",nil)
  pl:SetAttribute("SkipWake",nil)
  for _,p in hidden do if p.Parent then p.LocalTransparencyModifier=0 end end
  if not valid() then rig:Destroy() return end

  for _,p in halves do p.Size=UDim2.fromScale(1,0) end
  rig:Destroy()
  local curCam=workspace.CurrentCamera
  if curCam then
   curCam.CameraType=Enum.CameraType.Custom curCam.FieldOfView=73
   local endEye=root.Position+eyeEnd
   curCam.CFrame=CFrame.lookAt(endEye,endEye+V(0,-.09,-5))
  end
  finish()
 end
 task.delay(10,cleanup)
 local step=0
 run:BindToRenderStep(id,Enum.RenderPriority.Camera.Value+12,function()
  local now=os.clock()
  elapsed+=math.clamp(now-lastTick,0,.1)
  lastTick=now
  local t=elapsed
  local cam=workspace.CurrentCamera
  if not valid() or not cam or t>7.65 or not char.Parent or pl:GetAttribute("SkipWake")==true then cleanup() return end
  if t>.5 and step==0 then sound("Chime") step=1 end
  if t>3.1 and step==1 then sound("Cloth") step=2 end
  if t>4.78 and step==2 then sound("Step") step=3 end
  if t>5.85 and step==3 then sound("Cloth") step=4 end
  local bu=math.clamp((t-1.25)/.7,0,1)
  local bell=math.sin(math.pi*bu)
  local blink=.51*(1-ease(t,.28,1.83))+.32*(bell*bell)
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
  eye=eye:Lerp(root.Position+eyeEnd,face)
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
   link(id.."arm",shoulder,elbow,.46,.49,steel,armUp(shoulder,elbow,lateral,forward))
   local fore=link(id.."sleeve",elbow,wrist,.41,.42,white,armUp(elbow,wrist,lateral,forward))
   draw(id.."seal",fore*F(0,0,-(wrist-elbow).Magnitude*.4),V(.44,.45,.16),dark)
   hand(id,CFrame.lookAt(palm,palm+forward)*A(lift*.84,0,s*.14))
  end
 end)
end

return {suit=suit,wake=wake}
