-- Read-only dashboard projection. Never receives commands, refreshes stats, or spends items.
local D={}
local function finite(n)return type(n)=="number"and n==n and math.abs(n)<9007199254740991 end
local function text(v)return type(v)=="string"and v or nil end
local function ownedNames(s)
 local out,seen={},{}
 for _,key in ipairs({"Accessories","Collectors","Sprinklers"})do
  for k,v in pairs(type(s[key])=="table"and s[key]or{})do
   local name=type(k)=="string"and v==true and k or type(v)=="string"and v or nil
   if name and not seen[name]then seen[name]=true;out[#out+1]=name end
  end
 end
 table.sort(out);return out
end
function D.snapshot(H)
 local s,r=H.stats,H.report or{}
 assert(type(s)=="table"and type(s.Honeycomb)=="table","Cached hive unavailable")
 local bees,gifted,mythic,total={},0,0,0
 for x,col in pairs(s.Honeycomb)do
  for y,b in pairs(col)do
   local g=false;for _,v in ipairs(b.Traits or{})do if v=="Gifted"then g=true end end
   local def=(H.types or{})[b.Type]or{}
   local level=finite(b.Lvl)and b.Lvl or 0
   bees[#bees+1]={name=b.Type.." Bee",level=level,gifted=g,x=tonumber(tostring(x):match("%d+")),y=tonumber(tostring(y):match("%d+"))}
   gifted+=g and 1 or 0;mythic+=def.Rarity=="Mythic"and 1 or 0;total+=level
  end
 end
 table.sort(bees,function(a,b)if a.y~=b.y then return(a.y or 0)<(b.y or 0)end return(a.x or 0)<(b.x or 0)end)
 local top={};for _,b in ipairs(bees)do top[#top+1]={name=b.name,level=b.level,gifted=b.gifted}end
 table.sort(top,function(a,b)return a.level>b.level end);while #top>6 do table.remove(top)end
 local amulets={};for id,a in pairs(s.Amulets or{})do if type(a)=="table"and text(a.Type)then
  local rarity=a.Type:match("^(Supreme) ")or a.Type:match("^(Diamond) ")or a.Type:match("^(Gold) ")or a.Type:match("^(Silver) ")or a.Type:match("^(Bronze) ")
  amulets[#amulets+1]={id=tostring(id),name=a.Type,equipped=true,rarity=rarity}
 end end;table.sort(amulets,function(a,b)return a.id<b.id end)
 local a=type(s.EquippedAccessories)=="table"and s.EquippedAccessories or{}
 local nectar,planters={},{};local p=r.Planters or{}
 for key,v in pairs(p.Nectar or{})do if finite(v)then nectar[string.lower(key)]=math.clamp(v/24,0,1)end end
 for _,v in ipairs(p.Active or{})do
  planters[#planters+1]={name=v.type,field=v.field,percent_complete=finite(v.growth)and math.clamp(v.growth*100,0,100)or 0}
 end
 local completed,seen=0,{};local completion=(s.Quests or{}).Completed
 if type(completion)=="table"then for key,v in pairs(completion)do
  local name=type(v)=="string"and v or v==true and type(key)=="string"and key or nil
  if name and not seen[name]then seen[name]=true;completed+=1 end
 end end
 local inventory={};for k,v in pairs(s.Eggs or{})do if type(k)=="string"and finite(v)and v>0 then inventory[k]=v end end
 local progress={stage=text(r.Stage),activity=text(r.Activity)or text(r.Phase),version=text(r.Version),nectar=nectar,planter_states=planters,quests_completed=type(completion)=="table"and completed or nil}
 if finite(H.pollen)then progress.pollen=math.floor(H.pollen)end
 if finite(H.pollenCapacity)then progress.pollen_capacity=math.floor(H.pollenCapacity)end
 if finite(s.PlaytimeAtLoad)then progress.playtime_seconds=math.floor(s.PlaytimeAtLoad)end
 local console={}
 local first=1
 local boundary=H.consoleBoundary
 if type(boundary)=="table"and boundary.Log==H.console and boundary.Entry then
  for i,entry in ipairs(H.console or{})do if entry==boundary.Entry then first=i+1;break end end
 end
 for i=first,#(H.console or{})do
  local entry=H.console[i]
  local values={};for i,v in ipairs(entry.Values or{})do if i>8 then break end;if type(v)=="string"or type(v)=="number"or type(v)=="boolean"then values[#values+1]=tostring(v)end end
  console[#console+1]={at=entry.At,level=tostring(entry.Level or"log"),message=table.concat(values," "):sub(1,500)}
  if #console>=50 then break end
 end
 progress.console=console
 progress.console_session=text(r.ConsoleSession)
 progress.console_started_at=finite(r.StartedAt)and r.StartedAt or nil
 local features={};for key,v in pairs(H.features or{})do if type(v)=="boolean"or type(v)=="string"or finite(v)then features[key]=v end end
 local pg=r.Progression or{};local status=pg.Status or{}
 local materials={};for _,v in ipairs(status.materials or{})do
  materials[#materials+1]={item=text(v.item),held=finite(v.actual)and v.actual or nil,required=finite(v.required)and v.required or nil,missing=finite(v.deficit)and v.deficit or nil,crafting=finite(v.queued)and v.queued or nil}
 end
 local queues={honey={},material={}}
 for key,dest in pairs({A="honey",B="material"})do for _,v in ipairs((pg.GearQueues or{})[key]or{})do
  if text(v.id)then queues[dest][#queues[dest]+1]=v.id end
 end end
 progress.gear_target=text(pg.Gear);progress.gear_honey=finite(status.gearHoney)and status.gearHoney or nil
 progress.gear_materials=materials;progress.queues=queues
 progress.discovery=text(type(r.SSADiscovery)=="table"and r.SSADiscovery.Status or r.SSADiscovery)
 local blender=r.Blender
 if type(blender)=="table"then progress.blender={recipe=text(blender.Recipe),count=finite(blender.Count)and blender.Count or nil,remaining_seconds=finite(blender.RemainingSeconds)and blender.RemainingSeconds or nil}end
 local body={name=H.name,roblox_user_id=tostring(H.userId),status=H.paused and "idle"or "online",features=features,
  feather_status={hive={bees_owned=#bees,bees_max=finite(s.UnlockedCells)and s.UnlockedCells or nil,gifted=gifted,mythic=mythic,avg_level=#bees>0 and total/#bees or nil,bees=bees,top_bees=top},
   amulets=amulets,gear={collector=text(s.EquippedCollector),backpack=text(a.Container),sprinkler=text(s.EquippedSprinkler),guards={red=text(a["Left Shoulder"]),blue=text(a["Right Shoulder"])},owned=ownedNames(s)},progress=progress,inventory=inventory}}
 if finite(s.Honey)then body.honey=math.floor(s.Honey)end
 if finite(H.honeyPerHour)then body.honey_per_hour=math.floor(H.honeyPerHour)end
 return body
end
-- Roblox encodes an empty table as []; preserve map/array schema explicitly.
function D.encode(encode,body)
 local arrays={console=true,amulets=true,bees=true,top_bees=true,owned=true,equipped=true,planter_states=true,gear_materials=true,honey=true,material=true}
 local function value(v,key)
  if type(v)~="table"then return encode(v)end
  if arrays[key]then
   local out={};for _,item in ipairs(v)do out[#out+1]=value(item,nil)end
   return "["..table.concat(out,",").."]"
  end
  local out={};for k,item in pairs(v)do out[#out+1]=encode(tostring(k))..":"..value(item,k)end
  table.sort(out);return "{"..table.concat(out,",").."}"
 end
 return value(body,nil)
end
function D.publisher(H)
 local state={State="unconfigured",Sent=0};local generation={}
 local nextAt=0;local busy=false;local stopped=false
 function state.step()
  if stopped or busy or H.now()<nextAt then return false end
  local cfg=H.config();if type(cfg)~="table"or cfg.Enabled==false then state.State="unconfigured";return false end
  local endpoint,key=cfg.Endpoint,cfg.Key
  if type(endpoint)~="string"or not endpoint:match("^https://[%w%.%-]+/functions/v1/ingest$")or type(key)~="string"or not key:match("^fk_live_%x+$")or #key~=72 then state.State="unconfigured";return false end
  nextAt=H.now()+math.clamp(tonumber(cfg.Interval)or 30,15,300)
  if type(H.request)~="function"then state.State="unsupported";return false end
  local ok,payload=pcall(H.snapshot);if not ok then state.State="waiting for cached data";return false end
  local encoded,body=pcall(H.encode,payload);if not encoded then state.State="snapshot encoding failed";return false end
  busy=true;state.State="sending";local owner=generation
  H.spawn(function()
   local sent,response=pcall(H.request,{Url=endpoint,Method="POST",Headers={Authorization="Bearer "..key,["Content-Type"]="application/json"},Body=body})
   if stopped or owner~=generation then return end
   busy=false
   local code=sent and type(response)=="table"and tonumber(response.StatusCode)or nil
   if code and code>=200 and code<300 then state.State="connected";state.Sent+=1;state.LastSentAt=H.wallTime()
   else state.State=code==401 and "key rejected"or "send failed";state.HTTPStatus=code end
  end)
  return true
 end
 function state.stop()stopped=true;generation={};state.State="stopped"end
 return state
end
return D
