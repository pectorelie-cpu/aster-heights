local remote=Instance.new("RemoteEvent")
remote.Name="CrewSignals" remote.Parent=game.ReplicatedStorage
local last={}
game.Players.PlayerRemoving:Connect(function(p)last[p]=nil end)
remote.OnServerEvent:Connect(function(pl,id)
 if type(id)~="number" or id%1~=0 or id<1 or id>17 then return end
 local c=pl.Character local r=c and c.PrimaryPart
 if not r or not c:GetAttribute("CheckedIn") or c:GetAttribute("Flying") then return end
 local now=workspace:GetServerTimeNow()
 if now<(last[pl] or 0) then return end
 last[pl]=now+(id>11 and 2.5 or 1.65)
 for _,other in game.Players:GetPlayers() do
  local root=other.Character and other.Character.PrimaryPart
  if root and (r.Position-root.Position).Magnitude<=85 then remote:FireClient(other,pl,id,now) end
 end
end)
