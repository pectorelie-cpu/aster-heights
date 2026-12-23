local V,F,A=Vector3.new,CFrame.new,CFrame.Angles
local S={active={}}
local function ease(t)t=math.clamp(t,0,1)return t*t*(3-2*t)end
function S.pose(player,s,base,eye)
 local entry=S.active[player]
 if not entry then return base end
 local n=entry.id
 if s==-1 and n<10 then return base end
 local t=workspace:GetServerTimeNow()-entry.start
 local mix=ease(t/.27)*ease((2.35-t)/.35)
 if mix<=0 then return base end
 local x,y,z=.43,-.12,-1.44
 local rot=A(1.34,0,0)
 local fingers=0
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
 end
 return base:Lerp(eye*F(x,y,z)*rot,mix),{curl=mix,open=fingers,split=n==5 and fingers==2,thumb=n<=2 and mix or 0}
end
function S.cleanup(player)
 S.active[player]=nil
end
function S.play(player,id,start)
 S.active[player]={id=id,start=start,char=player.Character}
end
-- Each observer draws the shared rig from replicated poses and attributes.
-- No client can write another player's character or send a custom transform.
local visible={}
local tailor
local function remove(player,e)
 e.added:Disconnect()
 e.model:Destroy()
 for part,v in e.hidden do
  if part.Parent then part.LocalTransparencyModifier=v end
 end
 visible[player]=nil
end
local function attach(player,c,coarse)
 tailor=tailor or require(script.Parent.Awakening).suit
 local model=Instance.new("Model")
 model.Name="EVA / "..player.Name
 local e={char=c,model=model,kit=tailor(model,player,coarse),hidden={},phase=0,next=0,coarse=coarse}
 local function hide(p)
  if p:IsA("BasePart") or p:IsA("Decal") then
   e.hidden[p]=p.LocalTransparencyModifier
   p.LocalTransparencyModifier=1
  end
 end
 for _,p in c:GetDescendants() do hide(p) end
 e.added=c.DescendantAdded:Connect(hide)
 visible[player]=e
 return e
end
function S.update()
 local now=workspace:GetServerTimeNow()
 local localPlayer=game.Players.LocalPlayer
 for player,e in S.active do
  local c=e.char
  if not c or c~=player.Character or not c.PrimaryPart or now-e.start>2.35 or c:GetAttribute("Flying") then S.cleanup(player) end
 end
 for player,e in visible do
  if not player.Parent or player.Character~=e.char or not e.char.Parent then remove(player,e) end
 end
 local camera=workspace.CurrentCamera
 if not camera then return end
 for _,player in game.Players:GetPlayers() do
  local c=player.Character
  local root=c and c.PrimaryPart
  local h=root and c:FindFirstChildOfClass("Humanoid")
  local e=visible[player]
  if not h or h.Health<=0 or not c.Parent or not c:GetAttribute("CheckedIn") or
   (player==localPlayer and not player:GetAttribute("ExternalPilot")) then
   if e then remove(player,e) end
   continue
  end
  local range=(root.Position-camera.CFrame.Position).Magnitude
  local coarse=range>(e and e.coarse and 105 or 125)
  if e and (e.coarse~=coarse or e.suit~=player:GetAttribute("Suit")) then
   remove(player,e) e=nil
  end
  if not e then e=attach(player,c,coarse) e.suit=player:GetAttribute("Suit") end
  if now<e.next then continue end
  local elapsed=math.clamp(now-(e.last or now),0,.12)
  e.last=now
  e.next=now+(coarse and .12 or range>48 and .032 or 0)
  if range>600 then e.model.Parent=nil continue end
  e.model.Parent=workspace
  e.kit.style()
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
  local velocity=root.AssemblyLinearVelocity*V(1,0,1)
  local speed=seated and 0 or math.clamp(velocity.Magnitude/14,0,1)
  e.phase+=elapsed*(2+speed*8)
  local lift=(h.RigType==Enum.HumanoidRigType.R6 and 2 or h.HipHeight)+root.Size.Y*.5
  local y=seated and -.53 or 2.56-lift
  local waist=root.CFrame*F(0,y+.016*math.sin(2.2*now),0)
  e.kit.outside(waist,e.phase,speed,seated,pilot,S.active[player] and S.pose,e.controls)
 end
end
return S
