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
 local old=S.active[player]
 if old and old.model then
  old.model:Destroy()
  for a,v in old.hidden do if a.Parent then a.LocalTransparencyModifier=v end end
 end
 S.active[player]=nil
end
function S.play(player,id,start)
 S.cleanup(player)
 S.active[player]={id=id,start=start,char=player.Character}
end
function S.update()
 local now=workspace:GetServerTimeNow()
 for player,e in S.active do
  local c=e.char
  if not c or c~=player.Character or not c.PrimaryPart or now-e.start>2.35 or c:GetAttribute("Flying") then S.cleanup(player) continue end
  if player==game.Players.LocalPlayer then continue end
  if not e.model then
   e.model=Instance.new("Model",workspace) e.hidden={}
   e.kit=require(script.Parent.Awakening).suit(e.model,player)
   for _,a in c:GetChildren() do
    if a:IsA("BasePart") and (a.Name:find("Arm") or a.Name:find("Hand")) and (e.id>=10 or a.Name:find("Right")) then
     e.hidden[a]=a.LocalTransparencyModifier a.LocalTransparencyModifier=1
    end
   end
  end
  local eye=c.PrimaryPart.CFrame*F(0,1.5,0)
  for _,s in {-1,1} do
   if s<0 and e.id<10 then continue end
   local side=s>0 and "R" or "L"
   local hand,pose=S.pose(player,s,eye*F(s,-2,0)*A(-1.5,0,0),eye)
   local shoulder=(eye*F(s*.91,-.76,0)).Position
   local wrist=(hand*F(0,0,.25)).Position
   local elbow=(shoulder+wrist)*.5+eye.RightVector*.36*s-V(0,.39,0)
   e.kit.link(side.."arm",shoulder,elbow,.47,.46,"394453",eye.RightVector)
   e.kit.link(side.."wrist",elbow,wrist,.41,.42,"bdc7be",eye.RightVector)
   e.kit.hand(side,hand,pose)
  end
 end
end
return S
