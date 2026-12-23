-- Shared T1 timetable. Both platforms are straight for the first 37 studs.
local T={period=32,dwell=16,origin=-155,finish=-393}
local V,F=Vector3.new,CFrame.new
function T.point(u)
 local a=math.clamp((u-.155)/.69,0,1)
 local bow=math.sin(math.pi*a)^2
 return V(-9-40*bow,1600+14*bow,-155-238*u)
end
function T.frame(u)
 local a=T.point(u)
 local tangent=T.point(u+.0002)-T.point(u-.0002)
 return F(a,a+tangent)
end
function T.travel(elapsed)
 local t=elapsed%64
 local i=t<32 and 1 or 2
 local s=t%32
 local u=.5-.5*math.cos(math.clamp((s-16)/16,0,1)*math.pi)
 if i==2 then u=1-u end
 local open=math.clamp(math.min(s,16-s)/1.1,0,1)
 return i,s,u,open*open*(3-2*open)
end
function T.seat(n)
 local side=n<=4 and -1 or 1
 local z=({-15,-9,9,15})[(n-1)%4+1]
 return F(side*3.82,4.1,z)*CFrame.Angles(0,side*math.pi/2,0)
end
return T
