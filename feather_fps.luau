-- Rendering-only reductions. Never changes collision, positions, token/planter data or gameplay emitters.
return function(H)
 local saved=setmetatable({},{__mode="k"});local connections={};local active=false
 local pending={};local queued=setmetatable({},{__mode="k"});local head,tail,size=1,0,0;local dropped=0;local changed=0;local failed=0
 local function yieldBatch()if H.wait then H.wait()end end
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
 local function alreadyOptimized(object)
  return object.CastShadow==false and object.Reflectance==0
 end
 local function enqueue(object)
  if queued[object]then return end
  -- Keep queue capacity for parts that still need a visual change.
  local ok,skip=pcall(alreadyOptimized,object)
  if ok and skip then return end
  if size>=4000 then dropped+=1;return end
  tail=tail%4000+1;pending[tail]=object;queued[object]=true;size+=1
 end
 local R={}
 function R.step()
  if not active then return end
  for _=1,math.min(size,64)do
   local object=pending[head];pending[head]=nil;head=head%4000+1;size-=1
   if object then queued[object]=nil;if object.Parent then visual(object)end end
  end
  return {Enabled=true,Changed=changed,Unsupported=failed,Queued=size,Dropped=dropped,Mode="Low render quality; shadows/reflections/post-effects reduced"}
 end
 function R.set(enabled)
  if active==enabled then return end
  active=enabled
  if not enabled then
   for _,connection in ipairs(connections)do connection:Disconnect()end;connections={};pending={};queued=setmetatable({},{__mode="k"});head=1;tail=0;size=0
   local restored=0
   for object,row in pairs(saved)do for key,value in pairs(row)do
    pcall(function()if object[key]==value.Applied then object[key]=value.Before end end)
    restored+=1;if restored%128==0 then yieldBatch()end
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
    for index,object in ipairs(root:QueryDescendants("BasePart"))do
     if not active then return end
     enqueue(object);if index%128==0 then yieldBatch()end
    end
    connections[#connections+1]=root.DescendantAdded:Connect(function(object)if active and object:IsA("BasePart")then enqueue(object)end end)
   end
  end
 end
 function R.destroy()R.set(false)end
 return R
end
