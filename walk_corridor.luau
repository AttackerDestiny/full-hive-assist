-- Conservative body clearance plus continuous floor support, for route smoothing only.
return function(world,closed)
 return function(from,to,flight)
  if not flight and math.abs(to.Y-from.Y)>3.5 then return false end
  local delta=to-from;local flat=Vector3.new(delta.X,0,delta.Z)
  if flat.Magnitude<.1 or flat.Magnitude>(flight and 500 or 90)then return false end
  local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Include;params.RespectCanCollide=true
  local roots={};for _,name in ipairs({"Map","Decorations","Gates","Toys","Shops","HivePlatforms","Platforms","Paths","Terrain","Leaderboards","Invisible Walls","Badge Guild","RoboBearBooth"})do
   local object=world:FindFirstChild(name);if object then roots[#roots+1]=object end
  end
  for _,part in ipairs(type(world.GetChildren)=="function"and world:GetChildren()or{})do
   if part:IsA("BasePart")and part.CanCollide or part:IsA("Model")and not part:FindFirstChildOfClass("Humanoid")then roots[#roots+1]=part end
  end
    params.FilterDescendantsInstances=roots
  local side=Vector3.new(-flat.Z,0,flat.X)*(1.5/flat.Magnitude)
  local offsets={Vector3.zero,side,side*-1}
  if flight then offsets[#offsets+1]=Vector3.new(0,-2.5,0);offsets[#offsets+1]=Vector3.new(0,2.5,0)end
  for _,offset in ipairs(offsets)do
   if world:Raycast(from+offset,to-from,params)then return false end
  end
  local gates=closed and closed()or{}
  if #gates>0 then
   local gate=RaycastParams.new();gate.FilterType=Enum.RaycastFilterType.Include;gate.FilterDescendantsInstances=gates
   if world:Raycast(from,delta,gate)then return false end
  end
  if flight then return true end -- Native airborne segment; landing is verified separately.
  local count=math.max(1,math.ceil(flat.Magnitude/5))
  for index=0,count do
   local point=from+delta*(index/count)
   local hit=world:Raycast(point+Vector3.new(0,1,0),Vector3.new(0,-8,0),params)
   if not hit or hit.Normal.Y<.65 or math.abs(hit.Position.Y-(point.Y-3))>3 then return false end
  end
  return true
 end
end


