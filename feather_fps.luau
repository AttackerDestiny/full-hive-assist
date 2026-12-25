-- Rendering-only reductions. Never changes collision, positions, token/planter data or gameplay emitters.
return function(H)
 local saved=setmetatable({},{__mode="k"});local connections={};local active=false
 local pending={};local cursor=1;local changed=0;local failed=0
 local function set(object,key,value)
  local ok,before=pcall(function()return object[key]end)
  if not ok or before==value then return end
  local row=saved[object];if not row then row={};saved[object]=row end
  if not row[key]then row[key]={Before=before,Applied=value}end
  local yes=pcall(function()object[key]=value end)
  if yes then changed+=1 else row[key]=nil;failed+=1 end
 end
 local function visual(object)
  if object:IsA("BasePart")then set(object,"CastShadow",false);set(object,"Reflectance",0)end
 end
 local function enqueue(object)pending[#pending+1]=object end
 local R={}
 function R.step()
  if not active then return end
  local stop=math.min(#pending,cursor+63)
  for index=cursor,stop do local object=pending[index];if object and object.Parent then visual(object)end;pending[index]=false end
  cursor=stop+1
  if cursor>#pending then pending={};cursor=1 end
  return {Enabled=true,Changed=changed,Unsupported=failed,Queued=math.max(0,#pending-cursor+1),Mode="Low render quality; shadows/reflections/post-effects reduced"}
 end
 function R.set(enabled)
  if active==enabled then return end
  active=enabled
  if not enabled then
   for _,connection in ipairs(connections)do connection:Disconnect()end;connections={};pending={};cursor=1
   for object,row in pairs(saved)do for key,value in pairs(row)do
    pcall(function()if object[key]==value.Applied then object[key]=value.Before end end)
   end end
   saved=setmetatable({},{__mode="k"});return
  end
  set(H.lighting,"GlobalShadows",false)
  set(H.lighting,"EnvironmentDiffuseScale",0);set(H.lighting,"EnvironmentSpecularScale",0)
  if H.rendering then set(H.rendering,"QualityLevel",H.lowQuality)end
  for _,effect in ipairs(H.lighting:GetChildren())do if effect:IsA("PostEffect")then set(effect,"Enabled",false)end end
  connections[#connections+1]=H.lighting.ChildAdded:Connect(function(effect)
   if active and effect:IsA("PostEffect")then set(effect,"Enabled",false)end
  end)
  local terrain=H.world:FindFirstChild("Terrain")
  if terrain then for _,key in ipairs({"WaterWaveSize","WaterWaveSpeed","WaterReflectance"})do set(terrain,key,0)end end
  -- One scoped discovery per activation. Process at most64 visual parts each normal poll.
  for _,name in ipairs({"Map","Decorations","Toys","Shops","HivePlatforms"})do
   local root=H.world:FindFirstChild(name)
   if root then
    for _,object in ipairs(root:QueryDescendants("BasePart"))do enqueue(object)end
    connections[#connections+1]=root.DescendantAdded:Connect(function(object)if active and object:IsA("BasePart")then enqueue(object)end end)
   end
  end
 end
 function R.destroy()R.set(false)end
 return R
end
