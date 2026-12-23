local A={}
function A.top(v)return v[2]+(v[4]==2 and 1 or 0)end
function A.distance(a,b)
 return math.abs(a[1]-b[1])+math.abs(a[3]-b[3])+math.max(0,a[2]-A.top(b),b[2]-A.top(a))
end
function A.validate(blocks)
 local count={}
 for k=1,17 do count[k]=0 end
 local pilot
 for i,v in blocks do
  local kind=v[4]
  if type(kind)~="number" or kind%1~=0 or kind<1 or kind>17 then return nil,"Invalid module type." end
  count[kind]+=1
  if kind==2 then pilot=i end
  for j=1,i-1 do
   if A.distance(v,blocks[j])==0 then return nil,"Overlapping parts. Leave two cells for the cockpit." end
  end
 end
 if not pilot or count[2]~=1 or count[3]<1 or count[4]<1 then return nil,"Fit exactly one cockpit and at least one gyroscope and reactor." end
 local reached={[pilot]=true}
 local queue={pilot}
 local head=1
 while head<=#queue do
  local a=blocks[queue[head]] head+=1
  for j,b in blocks do
   if not reached[j] and A.distance(a,b)==1 then reached[j]=true table.insert(queue,j)end
  end
 end
 if #queue<#blocks then return nil,"Connect all parts face to face. Check loose blocks." end
 local c=blocks[pilot]
 for _,nozzle in blocks do
  if nozzle[4]==5 then
   if nozzle[3]>=c[3] then return nil,"Put retro thrusters ahead of the cockpit (-Z)." end
   for _,a in blocks do
    if a[1]==nozzle[1] and a[3]<nozzle[3] and a[2]<=nozzle[2] and A.top(a)>=nozzle[2] then return nil,"Clear the retro exhaust." end
   end
  end
 end
 for _,v in blocks do
  if v[1]==c[1] and v[3]<c[3] and v[2]<=c[2]+1 and A.top(v)>=c[2]+1 then return nil,"Clear the forward windscreen." end
 end
 return pilot
end
return A
