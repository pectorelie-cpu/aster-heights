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
  if not c or c~=player.Character or not c.PrimaryPart or now-e.start>2.35 or c:GetAttribute("Flying") then S.cleanup(player) end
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
  local velocity=root.AssemblyLinearVelocity*V(1,0,1)
  local speed=seated and 0 or math.clamp(velocity.Magnitude/14,0,1)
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
