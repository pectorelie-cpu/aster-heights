local V,F,A=Vector3.new,CFrame.new,CFrame.Angles
local S={active={}}
local function ease(t)t=math.clamp(t,0,1)return t*t*(3-2*t)end
local function isTwoHanded(id)
 return id==10 or id==11 or id==18 or id==21 or id==22 or id==24
end
local function emoteDuration(id)
 return id==18 and 2.85 or 2.35
end
function S.pose(player,s,base,eye)
 local entry=S.active[player]
 if not entry then return base end
 local n=entry.id
 if s==-1 and not isTwoHanded(n) then return base end
 local t=workspace:GetServerTimeNow()-entry.start
 local dur=emoteDuration(n)
 local mix=ease(t/.27)*ease((dur-t)/.35)
 if mix<=0 then return base end
 local x,y,z=.43,-.12,-1.44
 local rot=A(1.34,0,0)
 local fingers=0
 local thumbOverride=nil
 local sin=math.sin
 if n<=2 then
  rot=A(0,1.05,n==1 and -1.57 or 1.57)
  y=-.08+.04*sin(t*7)
 elseif n<=5 then
  local reveal=t>.85
  y=-.09-(reveal and 0 or .23*math.abs(sin(t*11)))
  rot=reveal and A(1.49,0,0) or A(.54,.65,-1.23)
  if reveal then fingers=n==4 and 4 or n==5 and 2 or 0 end
 elseif n==6 then
  fingers=4 x=.52+.17*sin(10*t) y=.02
  rot=A(0,0,-.4*sin(10*t))*A(1.55,0,0)
 elseif n==7 then
  fingers=1 x=.34 z=-1.52 y=-.18
  rot=A(.32,.33,-.74)
 elseif n==8 then
  fingers=1 x=.5 y=-.29 z=-1.18
  rot=A(-.41,2.38+.17*sin(t*8),-1)
 elseif n==9 then
  fingers=4 x=.31 rot=A(.03,.61,.54*sin(t*10))
 elseif n==10 then
  fingers=4 x=s*(.123+.47*math.sin(math.pi*(t-.46)/.4)^2)
  rot=A(.56,0,-s*1.57)
 elseif n==11 then
  fingers=4 x=s*.86 y=.22+.17*sin(9*t)
  rot=A(0,0,-s*.29)*A(1.5,0,0)
 elseif n==18 then
  -- Iconic 6-7 two-handed rhythmic weighing/juggling gesture
  local phase=(s==1) and 0 or math.pi
  local bob=sin(t*11.5+phase)
  fingers=4 thumbOverride=.6*mix
  x=s*.54 y=-.06+.24*bob z=-1.36
  rot=A(.28+.26*bob,-s*.14,s*.12)
 elseif n==19 then
  -- Peace sign
  fingers=2 x=.42 y=.14+.05*sin(t*7) z=-1.38
  rot=A(1.48,.15,-.18*sin(t*6))
 elseif n==20 then
  -- Military brow salute
  fingers=4 x=.30 y=.34 z=-1.04
  rot=A(.22,-.45,-1.25)
 elseif n==21 then
  -- Two-handed pulsing heart
  local beat=.04*math.abs(sin(t*6.5))
  fingers=4 x=s*(.21+beat) y=.06+beat z=-1.34
  rot=A(.72,-s*.48,-s*.88)
 elseif n==22 then
  -- Two-handed shrug
  fingers=4 x=s*.80 y=.02+.08*sin(t*6) z=-1.22
  rot=A(.18,-s*.35,s*.25)
 elseif n==23 then
  -- Fist bump
  local punch=ease(t/.55)*ease((1.85-t)/.5)
  fingers=0 thumbOverride=0
  x=.36 y=-.02 z=-1.25-.58*punch
  rot=A(.1,0,-1.52)
 elseif n==24 then
  -- Mind blown
  local burst=ease((t-.42)/.45)
  fingers=burst>.3 and 4 or 0
  x=s*(.50+.52*burst) y=.26+.18*burst z=-1.02-.28*burst
  rot=A(1.25*burst,-s*.4*burst,-s*.65)
 end
 local thumb=thumbOverride~=nil and thumbOverride or (n<=2 and mix or 0)
 return base:Lerp(eye*F(x,y,z)*rot,mix),{curl=mix,open=fingers,split=(n==5 or n==19) and fingers==2,thumb=thumb}
end
function S.cleanup(player)
 S.active[player]=nil
end
function S.play(player,id,start)
 S.active[player]={id=id,start=start,char=player.Character}
end
-- Only the server constructs third-person suits. The ordinary character is
-- retained as an invisible locomotion / seating skeleton.
local visible={}
local function detach(player,e)
 e.added:Disconnect()
 e.model:Destroy()
 visible[player]=nil
end
local function attach(player,c,root)
 local model=Instance.new("Model")
 model.Name="EVA"
 local function hide(p)
  if p:IsA("BasePart") or p:IsA("Decal") then
   if p.Parent~=model then p.Transparency=1 end
  end
 end
 for _,p in c:GetDescendants() do hide(p) end
 local e={char=c,model=model,kit=require(script.Parent.Awakening).suit(model,player,false,root),
  phase=0,suit=player:GetAttribute("Suit"),added=c.DescendantAdded:Connect(hide)}
 visible[player]=e
 return e
end
function S.update(server)
 local now=workspace:GetServerTimeNow()
 for player,e in S.active do
  local c=e.char
  if not c or not c.Parent or c~=player.Character or not c.PrimaryPart or now-e.start>emoteDuration(e.id) or c:GetAttribute("Flying") then S.cleanup(player) end
 end
 if not server then return end
 for player,e in visible do
  if not player.Parent or player.Character~=e.char or not e.char.Parent or player:GetAttribute("Suit")~=e.suit then detach(player,e) end
 end
 for _,player in game.Players:GetPlayers() do
  local c=player.Character
  local root=c and c.PrimaryPart
  local h=root and c:FindFirstChildOfClass("Humanoid")
  if not h or h.Health<=0 or not c.Parent or not c:GetAttribute("CheckedIn") then continue end
  local e=visible[player] or attach(player,c,root)
  local elapsed=math.clamp(now-(e.last or now),0,.12)
  e.last=now
  local pilot=c:GetAttribute("Piloting")
  if pilot and not e.controls then
   local fleet=workspace:FindFirstChild("Ships")
   local ship=fleet and fleet:FindFirstChild("Ship "..player.UserId)
   if ship then
    local grips={}
    for _,part in ship:GetChildren() do
     local side=part:GetAttribute("Stick")
     if side then grips[side]=part end
    end
    if grips[-1] and grips[1] then e.controls=grips end
   end
  elseif not pilot then e.controls=nil end
  local seated=h.Sit or c:GetAttribute("TransitSeat")~=nil or pilot
  local up=(root.CFrame and root.CFrame.UpVector) or V(0,1,0)
  local rawVel=root.AssemblyLinearVelocity
  local vDot=rawVel.X*up.X+rawVel.Y*up.Y+rawVel.Z*up.Z
  local velocity=rawVel-up*vDot
  local targetSpeed=seated and 0 or math.clamp(velocity.Magnitude/14,0,1)
  local prevSpeed=e.speed or 0
  local speed=targetSpeed
  if prevSpeed>0 and targetSpeed==0 then
   speed=prevSpeed*math.exp(-12*elapsed)
   if speed<.008 then speed=0 end
  elseif prevSpeed~=targetSpeed and elapsed>0 then
   speed=prevSpeed+(targetSpeed-prevSpeed)*(1-math.exp(-14*elapsed))
   if math.abs(speed-targetSpeed)<.008 then speed=targetSpeed end
  end
  e.speed=speed
  e.phase+=elapsed*(2+speed*8)
  local lift=(h.RigType==Enum.HumanoidRigType.R6 and 2 or h.HipHeight)+root.Size.Y*.5
  local y=seated and -.53 or 2.56-lift
  local active=S.active[player]
  local sipping=now-(c:GetAttribute("CoffeeAt") or -10)
  local cuff=c:GetAttribute("ReadingCuff") and not pilot
  local drink=sipping>=0 and sipping<2.65 and not pilot
  local busy=active or cuff or drink
  local style=tostring(player:GetAttribute("GloveColor")).."/"..tostring(player:GetAttribute("Faction"))
  if speed==0 and not busy and not pilot and e.idle and e.seated==seated and e.y==y and e.style==style then continue end
  e.idle=speed==0 and not busy and not pilot
  e.seated=seated e.y=y e.style=style
  e.kit.style()
  local waist=F(0,y,0)
  e.kit.outside(waist,e.phase,speed,seated,pilot,active and S.pose,e.controls,cuff,drink and sipping)
  if not e.model.Parent then e.model.Parent=c end
 end
end
return S
