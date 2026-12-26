-- Atlas native walk maintenance revision4; no second Atlas or rejoin.
local createAtlasPath=(function()
-- Atlas waypoint search with explicit shortcut admission and start-node arrival.
return function(pathNodes,pathLinks,cfg,closedGates,capabilities)
local cannonLabels={["20BeeGate"]=true,["Badge Guild"]=true,["Bamboo Field"]=true,["Blue Flower Field"]=true,["Blue HQ"]=true,["BlueCannon"]=true,["BluePortal"]=true,["Brown Bear"]=true,["Cactus Field"]=true,["Clover Field"]=true,["Honey Bee"]=true,["Mountain Top Field"]=true,["Mythic Meteor Shower"]=true,["Pine Tree Forest"]=true,["Pineapple Patch"]=true,["Polar Bear"]=true,["Pumpkin Patch"]=true,["RedPortal"]=true,["Rose Field"]=true,["Slingshot"]=true,["Spider Field"]=true,["Star Hall"]=true,["Strawberry Field"]=true,["Stump Field"]=true,["Treat Dispenser"]=true,["YellowCannon"]=true}
local graphCache={}
-- These native cannon exits explicitly open a glider. A discovery threshold
-- enabling the cannon does not provide the missing equipment.
local gliderExits={}
for _,name in ipairs({"Pineapple Patch","Stump Field","Treat Dispenser","Badge Guild","Cactus Field","Honey Bee",
    "Mythic Meteor Shower","Pine Tree Forest","Polar Bear","Pumpkin Patch","Rose Field","20BeeGate",
    "Bamboo Field","Blue Flower Field","Blue HQ","Brown Bear","Clover Field","Spider Field","Star Hall","Strawberry Field"})do gliderExits[name]=true end
return function(from, to, useCannon, nodes, links, rejected)
	local capability=capabilities and capabilities()or{}
	local nodePositions = nodes or pathNodes
	local rawLinks = links or pathLinks
    local key=tostring(cfg.vars.cannon)..":"..tostring(cfg.vars.jumpshortcuts)
    local entry=graphCache[key]
    if not entry or entry.raw~=rawLinks then
        local graph={}
        for a,edges in pairs(rawLinks)do
            graph[a]={}
            for b,e in pairs(edges)do graph[a][b]=e end
        end
        for a,edges in pairs(rawLinks)do
            for b,e in pairs(edges)do
                if e.bidirectional and graph[b]and not graph[b][a]then
                    graph[b][a]={bidirectional=true,label=e.label}
                end
            end
        end
        entry={raw=rawLinks,graph=graph,geometry={}};graphCache[key]=entry
    end
	local nodeLinks = entry.graph
	local startNode = nil
	local goalNode = nil
	local huge = math.huge
	local huge2 = math.huge
    local goals={}
    local attachmentStarted=os.clock()
	local raycastParams = RaycastParams.new()
	local roots = { workspace.Map, workspace.Decorations, workspace.Gates }
    -- Dispensers, shops and hive frames are collidable route geometry too.
    for _,name in ipairs({"Toys","Shops","HivePlatforms","Platforms","Paths","Terrain","Leaderboards","Invisible Walls","Badge Guild"})do
        local object=workspace:FindFirstChild(name)
        if object then roots[#roots+1]=object end
    end
	for _,part in ipairs(type(workspace.GetChildren)=="function"and workspace:GetChildren()or{})do if part:IsA("BasePart")and part.CanCollide then roots[#roots+1]=part end end
    raycastParams.FilterDescendantsInstances = roots
	raycastParams.FilterType = Enum.RaycastFilterType.Include
	raycastParams.RespectCanCollide = true
    local gateParams=RaycastParams.new()
    local blockedGates=closedGates and closedGates()or{workspace.Gates}
    local coconutLocked=false
    for _,gate in ipairs(blockedGates)do
        if gate.Name=="35 Bee Gate"then coconutLocked=true end
    end
    gateParams.FilterDescendantsInstances=blockedGates
    gateParams.FilterType=Enum.RaycastFilterType.Include
    gateParams.RespectCanCollide=closedGates==nil
	-- Interaction volumes can be non-collidable and float above their actual floor.
	-- Resolve the destination to the first collidable support surface before graph admission.
	local destination=to+Vector3.new(0,3,0)
	-- Start inside the interaction volume, not above the shop roof.
	local floorHit=workspace:Raycast(to+Vector3.new(0,3,0),Vector3.new(0,-60,0),raycastParams)
	if floorHit and floorHit.Position and floorHit.Normal and floorHit.Normal.Y>.65 then
		destination=floorHit.Position+Vector3.new(0,3,0)
	end
    local function ladder(part)
        if not part or type(part.IsA)~="function"then return false end
        if part:IsA("TrussPart")then return true end
        local ancestor=part.Parent
        local misc=workspace.Decorations:FindFirstChild("Misc")
        for _=1,3 do
            if not ancestor then break end
            if ancestor.Parent==misc and type(ancestor.Name)=="string"and ancestor.Name:match("^Ladder")then return true end
            ancestor=ancestor.Parent
        end
        return false
    end
    local function nightEdge(first,last)
        local height,speed,gravity=capability.jumpHeight,capability.walkSpeed,capability.gravity
        if type(height)~="number"or type(speed)~="number"or type(gravity)~="number"
            or height<=0 or speed<=0 or gravity<=0 then return false end
        local function support(point)
            return workspace:Raycast(point+Vector3.new(0,6,0),Vector3.new(0,-12,0),raycastParams)
        end
        local a,b=support(first),support(last)
        if not a or not b or not a.Normal or not b.Normal or a.Normal.Y<.5 or b.Normal.Y<.5 then return false end
        local rise=b.Position.Y-a.Position.Y
        if rise>height-.5 then return false end
        local power=math.sqrt(2*gravity*height)
        local flight=(power+math.sqrt(math.max(0,power*power-2*gravity*rise)))/gravity
        local delta=last-first;local horizontal=Vector3.new(delta.X,0,delta.Z).Magnitude
        return horizontal<=speed*flight+2
    end
    local function groundEdge(a,b,label)
        if label~=""then return true end
        local first,last=nodePositions[a],nodePositions[b]
        local rise=last.Y-first.Y
        local flat=Vector3.new(last.X-first.X,0,last.Z-first.Z).Magnitude
        -- A blank graph label cannot supply a jump up a cliff.
        if rise>5 and flat<1 then return false end
        entry.geometry[a]=entry.geometry[a]or{}
        local old=entry.geometry[a][b]
        if old then
            if old.clear then return true end
            if old.part and old.part.Parent and old.part.CanCollide then return false end
        end
        local hit=workspace:Raycast(first+Vector3.new(0,3,0),last-first,raycastParams)
        local steps=hit and ladder(hit.Instance)
        local clear=not hit or steps or hit.Normal and (hit.Normal.Y>0.05 or rise<=0 and hit.Normal.Y< -0.05)
        if clear and not steps and flat>0.1 then
            local side=Vector3.new(-(last.Z-first.Z),0,last.X-first.X)*(1.25/flat)
            for _,offset in ipairs({side,side*-1})do
                local edge=workspace:Raycast(first+Vector3.new(0,3,0)+offset,last-first,raycastParams)
                if edge and not ladder(edge.Instance)and(not edge.Normal or math.abs(edge.Normal.Y)<.05)then
                    clear=false;hit=edge;break
                end
            end
        end
        if clear and not steps then
            local low=workspace:Raycast(first+Vector3.new(0,.5,0),last-first,raycastParams)
            if low and low.Normal and math.abs(low.Normal.Y)<.05 then clear=false;hit=low end
        end
        entry.geometry[a][b]={clear=clear==true,part=hit and hit.Instance,steps=steps==true}
        return clear
    end

    local function standingNode(point)
        local hit=workspace:Raycast(point+Vector3.new(0,4,0),Vector3.new(0,-12,0),raycastParams)
        if hit and hit.Position and hit.Normal and hit.Normal.Y>.5 then return hit.Position+Vector3.new(0,3,0)end
        return point+Vector3.new(0,.5,0)
    end
    local function attachmentClear(first,last)
        local delta=last-first
        local flat=Vector3.new(delta.X,0,delta.Z)
        if flat.Magnitude>45 then return false end
        local side=flat.Magnitude>.1 and Vector3.new(-flat.Z,0,flat.X)*(1.5/flat.Magnitude)or Vector3.zero
        for _,offset in ipairs({Vector3.zero,side,side*-1})do
            if workspace:Raycast(first+offset,delta,raycastParams)then return false end
        end
        local samples=math.max(1,math.ceil(flat.Magnitude/5))
        for i=0,samples do
            local point=first+delta*(i/samples)
            local floor=workspace:Raycast(point+Vector3.new(0,1,0),Vector3.new(0,-12,0),raycastParams)
            if not floor or not floor.Position or not floor.Normal or floor.Normal.Y<.5
                or math.abs(floor.Position.Y-(point.Y-3))>4 then return false end
        end
        return true
    end

	for k, nodePosition in pairs(nodePositions) do
        if os.clock()-attachmentStarted>.008 then task.wait();attachmentStarted=os.clock()end
		local magnitude = (from - nodePosition).Magnitude
		local magnitude2 = (destination - nodePosition).Magnitude

		if not (rejected and rejected.Starts[k]) and not (not (magnitude < huge) or not (magnitude < 100)
            or not attachmentClear(from,standingNode(nodePosition))
            or workspace:Raycast(from,standingNode(nodePosition)-from,gateParams)) then
			huge = magnitude
			startNode = k
		end

		if math.abs(nodePosition.Y+.5-destination.Y)<=6 and attachmentClear(standingNode(nodePosition),destination)
		    and not workspace:Raycast(standingNode(nodePosition),destination-nodePosition,gateParams)then
			goals[k]=magnitude2
            if magnitude2<huge2 then huge2=magnitude2;goalNode=k end
		end
	end

	if not startNode or not goalNode then
		return
	end
	local magnitude = (to - from).Magnitude
	local goalPosition = destination
    -- A nearest visible node can be disconnected. Search the graph against all
    -- nearby, collision-checked terminal attachments in the same search.
    for k,d in pairs(goals)do if d>huge2+20 then goals[k]=nil end end
    local bestGoal,bestCost=nil,math.huge
	local openSet = { [startNode] = { 0, magnitude, magnitude } }
	local closedSet = {}
	local cameFrom = {}
	local huge3 = math.huge
    local lastYield=os.clock()

	while true do
        if os.clock()-lastYield>0.008 then task.wait();lastYield=os.clock()end
		local currentNode = nil
		local currentG = nil
		local currentH = nil
		local huge4 = math.huge

		for k, openEntry in pairs(openSet) do
			local entryG = openEntry[1]
			local entryH = openEntry[2]
			local entryF = openEntry[3]

			if entryF < huge4 then
				currentNode = k
				currentG = entryG
				currentH = entryH
				huge4 = entryF
			end
		end

		if not currentNode or bestGoal==goalNode and huge4>=bestCost then break end

		if currentH < huge3 then
			huge3 = currentH
		end

		openSet[currentNode] = nil
		closedSet[currentNode] = true
        if goals[currentNode] and (currentNode==goalNode or bestGoal~=goalNode and currentG+goals[currentNode]<bestCost) then
            bestGoal=currentNode;bestCost=currentG+goals[currentNode]
        end
		local currentPosition = nodePositions[currentNode]

		for k, link in pairs(nodeLinks[currentNode]) do
			local neighborPosition = nodePositions[k]

			if nodePositions[k] and not closedSet[k] and link.label~="Reset"
                and not(link.label=="DiamondGlider"and capability.glider~=true)
                and not(gliderExits[link.label]and capability.glider~=true)
                and not (coconutLocked and link.label=="CoconutJump")
                and not (useCannon ~= true and cannonLabels[link.label])
                and not (rejected and rejected.Edges[currentNode] and rejected.Edges[currentNode][k])
                and not (cfg.vars.jumpshortcuts ~= true and
                    (link.label == "MultiJump" or link.label == "CoconutJump"
                    or ((link.label == "Jump" or link.label == "Jump1")
                        and (math.abs(neighborPosition.Y-currentPosition.Y)>5
                            or (neighborPosition-currentPosition).Magnitude>18))))
                and not workspace:Raycast(currentPosition+Vector3.new(0,3,0),neighborPosition-currentPosition,gateParams)
                and (link.label~="Night"or nightEdge(currentPosition,neighborPosition))
                and (not((link.label=="Jump"or link.label=="Jump1")and neighborPosition.Y-currentPosition.Y>5)or nightEdge(currentPosition,neighborPosition))
                and groundEdge(currentNode,k,link.label) then
				local baseCost = currentG
				local newCost

				if not useCannon or link.label == "" or link.label == "Jump" or link.label == "Jump1" or link.label == "CoconutJump" or link.label == "MultiJump" or link.label == "Drop" or link.label == "Wait" or (from - to).Magnitude < 300 then
					newCost = baseCost + (neighborPosition - currentPosition).Magnitude
				else
					newCost = baseCost + (from - currentPosition).Magnitude * 0.7
				end

				if not openSet[k] then
					local v92 = newCost
					local magnitude2 = useCannon and 0 or (neighborPosition - goalPosition).Magnitude
					openSet[k] = { v92, magnitude2, v92 + magnitude2 }
					cameFrom[k] = { parent = currentNode, connection = link }
				elseif newCost < openSet[k][1] then
					openSet[k][1] = newCost
					openSet[k][3] = newCost + openSet[k][2]
					cameFrom[k] = { parent = currentNode, connection = link }
				end
			end
		end
	end

	if not bestGoal then return end
    local pathPoints = {Destination=destination}
	local parent = bestGoal

	while true do
		local cameFromEntry = cameFrom[parent]

		if not cameFromEntry then
			break
		else
            local geometry=entry.geometry[cameFromEntry.parent]and entry.geometry[cameFromEntry.parent][parent]
			table.insert(pathPoints, 1, { Position = nodePositions[parent], Label = cameFromEntry.connection.label, FromId=cameFromEntry.parent, ToId=parent,
                Steps=geometry and geometry.steps==true })
			parent = cameFromEntry.parent
		end
	end

	table.insert(pathPoints, 1, { Position = nodePositions[startNode], Label = "", StartId=startNode })
	table.insert(pathPoints, { Position = destination, Label = "" })
	return pathPoints
end

end

end)()
local createAtlasFollow=(function()
-- Atlas's original waypoint-following flow, with native glide input and arrival proof.
-- No alternate-route retry loop or character reset on a missing route.
return function(H)
 local generation=0
 return function(target,label)
  generation+=1;local owner=generation;local glide;local desired;local steering
  local function check()assert(owner==generation,'Walk superseded');H.check()end
  H.begin();local report=H.report(target,label);local started=H.clock()
  if H.steer then steering=H.steer(function()
   if owner~=generation or not desired or not glide or report.GliderState=="walking"or report.GliderState=="closed"then return end
   report.SteeringFrames=(report.SteeringFrames or 0)+1
   local d=desired-H.root().Position;d=Vector3.new(d.X,0,d.Z)
   if d.Magnitude>.1 then H.humanoid():Move(d*(1/d.Magnitude),false)end
  end)end
  local function run()
   local path=H.find(H.root().Position,target,H.cfg.vars.cannon==true)
   if(type(path)~='table'or #path==0)and H.fallback then path=H.fallback(H.root().Position,target)end
   assert(type(path)=='table'and #path>0,'No accessible Atlas walking route')
   local from=H.root().Position
   for _,w in ipairs(path)do H.gate(from,w.Position,w.Label);from=w.Position end
   report.Method='Walk';report.State='walking';report.Waypoints=#path;report.RouteAttempt=1;report.Follower='Atlas original'
   local character=H.character();local skip=0
   local function flat(p)local r=H.root().Position;return(Vector3.new(p.X,r.Y,p.Z)-r).Magnitude end
   local function finishGlide()if glide then local g=glide;glide=nil;g.finish()end end
   for i,w in ipairs(path)do
    if i<skip then continue end
    check();assert(H.character()==character,'Character changed during walking');assert(H.clock()-started<180,'Walking route timed out')
    local kind=w.Label or''
    if kind==''and not w.Steps and H.glide and H.clear then
     -- Glide only through a straight, clear run of the original route's waypoints.
     local far=i;local origin=H.root().Position;local direction=w.Position-origin;direction=Vector3.new(direction.X,0,direction.Z)
     for n=i+1,math.min(#path,i+10)do
      local v=path[n];if v.Steps or(v.Label~=nil and v.Label~='')or math.abs(v.Position.Y-w.Position.Y)>2 then break end
      local d=v.Position-origin;d=Vector3.new(d.X,0,d.Z)
      if direction.Magnitude>4 and d.Magnitude>0 and direction:Dot(d)/(direction.Magnitude*d.Magnitude)<.98 then break end
      if H.clear(origin,v.Position+Vector3.new(0,3,0))then far=n end
     end
     local v=path[far];glide=H.glide(v.Position,report,function()return owner==generation end)
     if glide then report.GlideWaypoints=(report.GlideWaypoints or 0)+far-i;skip=far+1;w=v end
    end
    kind=w.Label or'';H.gate(H.root().Position,w.Position,kind)
    report.Waypoint=i;report.Shortcut=kind;report.WaypointTarget=tostring(w.Position)
    if kind~=''and kind~='Jump'and kind~='Jump1'and kind~='Night'then
     finishGlide();desired=nil;H.humanoid():Move(Vector3.zero,false);assert(type(H.handlers[kind])=='function','Atlas shortcut handler unavailable: '..kind)
     H.call(H.handlers[kind],w.Position);check()
     continue
    end
    local h=H.humanoid();local begin=H.clock();local limit=math.min(45,8+(H.root().Position-w.Position).Magnitude/math.max(h.WalkSpeed,1)*2)
    if kind=='Jump'or kind=='Jump1'or kind=='Night'then
     local untilTime=H.clock()+4
     while h.FloorMaterial==Enum.Material.Air do check();assert(H.clock()<untilTime,'Jump landing not confirmed');H.wait()end
     if flat(w.Position)>4 or H.root().Position.Y<w.Position.Y-2 then
      local d=w.Position-H.root().Position;d=Vector3.new(d.X,0,d.Z)
      if d.Magnitude>.1 then h:Move(d*(1/d.Magnitude),false)end
      h:MoveTo(w.Position);H.wait();check();H.jump()
     end
    end
    h:MoveTo(w.Position);desired=w.Position
    local previous=H.root().Position;local stuck=0;local stationarySamples=0;local last=H.clock();local commanded=last
    local function arrived()
     if kind=='Night'then return flat(w.Position)<=2.5 and math.abs(H.root().Position.Y-w.Position.Y)<=3 and h.FloorMaterial~=Enum.Material.Air end
     if w.Steps then return (H.root().Position-w.Position).Magnitude<=4 end
     return flat(w.Position)<=4
    end
    while not arrived()do
     local direction=w.Position-H.root().Position;direction=Vector3.new(direction.X,0,direction.Z)
     if glide and report.GliderState~="walking"and report.GliderState~="closed"and not H.steer and direction.Magnitude>.1 then h:Move(direction*(1/direction.Magnitude),false)end
     H.wait();check();assert(H.character()==character and h.Health>0,'Character changed during walking')
     local now=H.clock();assert(now-begin<limit and now-started<180,'Walking waypoint timed out')
     if glide and glide.tick()then stuck=0;stationarySamples=0;previous=H.root().Position;last=now;commanded=now end
     local position=H.root().Position
     if(position-previous).Magnitude<.1 and h.FloorMaterial~=Enum.Material.Air and not h.Jump then stuck+=now-last;stationarySamples+=1 else stuck=0;stationarySamples=0 end
     if stuck>math.clamp(40/math.max(h.WalkSpeed,1),1.5,2.5) and stationarySamples>=3 then
      report.BlockedPhysics={MoveDirection=tostring(h.MoveDirection),Speed=h.WalkSpeed,Anchored=H.root().Anchored,Velocity=tostring(H.root().AssemblyLinearVelocity),PlatformStand=h.PlatformStand,
       State=type(h.GetState)=='function'and tostring(h:GetState())or nil,Desired=tostring(desired),Frames=report.SteeringFrames}
      error('Native Atlas walking blocked')
     end
     previous=position;last=now
     if now-commanded>=2 then h:MoveTo(w.Position);commanded=now end
    end
    finishGlide();desired=nil
   end
   H.humanoid():Move(Vector3.zero,false)
   local landingUntil=H.clock()+5
   while H.humanoid().FloorMaterial==Enum.Material.Air do
    check();assert(H.clock()<landingUntil,'Final native landing not confirmed');H.wait()
   end
   assert((H.root().Position-(path.Destination or target)).Magnitude<=7,'Walking destination not reached')
  end
  local ok,why=pcall(run)
  desired=nil;if steering then steering:Disconnect();steering=nil end
  if glide and owner==generation then local g=glide;glide=nil;local closed,err=pcall(g.finish);if not closed then report.CleanupError=tostring(err);if ok then ok=false;why=err end end end
  if owner==generation then H.humanoid():Move(Vector3.zero,false)end
  if not ok then report.State='blocked';report.Failure=tostring(why);error(why,0)end
  report.State='arrived';report.Arrived=true
 end
end

end)()
local createAtlasNavigation=(function()
-- Native navigation fallback for destinations omitted by the Atlas waypoint graph.
return function(H)
    return function(from,to)
        local h=H.humanoid()
        local height=h.UseJumpPower and h.JumpPower*h.JumpPower/(2*H.gravity())or h.JumpHeight
        if type(height)~="number"or height<=0 then return nil end
        local path=H.create({AgentRadius=1.5,AgentHeight=5,AgentCanJump=true,
            AgentJumpHeight=height,AgentCanClimb=false,WaypointSpacing=5})
        local ok=pcall(function()path:ComputeAsync(from,to+Vector3.new(0,3,0))end)
        if not ok or path.Status~=Enum.PathStatus.Success then return nil end
        local waypoints=path:GetWaypoints()
        if #waypoints==0 or #waypoints>400 then return nil end
        local result={Navmesh=true}
        local previous=from
        for index,w in ipairs(waypoints)do
            if w.Action==Enum.PathWaypointAction.Jump and w.Position.Y-previous.Y>height+2 then return nil end
            H.gate(previous,w.Position)
            result[#result+1]={Position=w.Position,Label=w.Action==Enum.PathWaypointAction.Jump and "Jump"or "",
                NavmeshId=index}
            previous=w.Position
        end
        H.gate(previous,to)
        result[#result+1]={Position=to,Label=""}
        return result
    end
end

end)()
local installAtlasWalk=(function()
-- Replace one exact native Atlas walking closure; never launch another Atlas.
return function(H,createPath,createFollow,createNavigation)
    local e=H.env
    local existing=e.AtlasNativeWalkPatch
    if existing and (existing.State=="installed"or existing.Revision==4 and existing.Original and existing.Implementation
        and tostring(existing.Error):find("Pending assist work; native walking maintenance deferred",1,true))then
        assert(existing.Owner==H.owner and existing.Job==H.job and H.alive(existing),"Native walk owner changed")
        assert(existing.Revision==4 or existing.Revision==5,"Different native walking revision already installed")
        if existing.Revision==5 then return existing end
        existing.State="installed"
    end
    assert(not existing or existing.State=="installed"or not existing.Original,"Previous native hook requires review")
    H.ready()
    local b=H.binding()
    assert(b.Target and b.cfg and b.find and b.handlers and b.jump and b.root and b.humanoid
        and b.landing and b.state and b.closed and b.gate,"Incomplete native Atlas walking binding")
    local r=existing or {Owner=H.owner,Job=H.job,Target=b.Target,Config=b.cfg,Anchor=b.Anchor,
        State="preparing",At=H.time(),Origin=tostring(b.root().Position),Arrivals=0}
    e.AtlasNativeWalkPatch=r
    local before=H.paused()
    r.BeforeAtlasStop=before
    local ok,why=pcall(function()
        H.pause(true)
        H.ready()
        local planner=createPath(b.nodes,b.links,b.cfg,b.closed)
        r.FeatherBinding={cfg=b.cfg,find=planner,handlers=b.handlers,jump=b.jump}
        local navigation=createNavigation({humanoid=b.humanoid,gravity=H.gravity,create=H.navigation,gate=b.gate})
        local follow=createFollow({cfg=b.cfg,find=planner,fallback=navigation,handlers=b.handlers,jump=b.jump,
            begin=function()b.landing();b.state.break1=nil end,
            root=b.root,humanoid=b.humanoid,character=H.character,clock=H.clock,wait=H.wait,
            check=function()if b.state.break1 or b.humanoid().Health<=0 then error("return",0)end end,
            gate=b.gate,call=function(f,target)return f(target)end,
            report=function(target,label)
                local report={State="planning",Destination=label or "destination",Target=tostring(target),StartedAt=H.time(),Revision=5}
                r.Report=report;H.report(report);return report
            end})
        local blocked
        r.Implementation=function(target,label)
            if blocked and blocked.Target==target and blocked.Cannon==b.cfg.vars.cannon and blocked.Jumps==b.cfg.vars.jumpshortcuts
                and H.clock()-blocked.At<15 and (b.root().Position-blocked.Position).Magnitude<8 then
                r.Report={State="waiting-route",Destination=label or "destination",Target=tostring(target),Failure=blocked.Reason,Revision=5}
                H.report(r.Report);H.wait();error("return",0)
            end
            local success,err=pcall(follow,target,label)
            if not success then
                if r.Report then r.Report.State="blocked";r.Report.Failure=tostring(err);r.Report.Position=tostring(b.root().Position)end
                if b.humanoid().Health>0 then b.humanoid():MoveTo(b.root().Position)end
                if err~="return"then
                    blocked={Target=target,Position=b.root().Position,At=H.clock(),Reason=tostring(err),
                        Cannon=b.cfg.vars.cannon,Jumps=b.cfg.vars.jumpshortcuts}
                end
                error("return",0)
            end
            blocked=nil;r.Arrivals+=1;r.LastArrival=r.Report
            return true
        end
        if not r.Original then r.Original=H.hook(b.Target,function(...)return r.Implementation(...)end)end
        assert(type(r.Original)=="function","Native hook did not return its original")
        r.State="installed";r.Revision=5;r.TweenCleanupInstalled=nil
    end)
    if not ok then
        if r.Original and not existing then
            local restored,reason=pcall(H.hook,b.Target,r.Original)
            r.RestoreError=not restored and tostring(reason)or nil
        end
        if existing then r.State="installed";r.MigrationError=tostring(why)
        else r.State="failed";r.Error=tostring(why)end
    end
    local restored,reason=pcall(H.pause,before)
    r.AtlasRestored=restored;r.CleanupError=not restored and tostring(reason)or nil
    assert(ok and restored,r.MigrationError or r.Error or r.CleanupError)
    r.Error=nil;r.MigrationError=nil
    return r
end

end)()
local env=(type(getgenv)=="function"and getgenv())or _G
local getid=getthreadidentity or getidentity
local setid=setthreadidentity or setidentity
local prior=getid and getid()
if setid then setid(8)end
local preparation
local ok,result=pcall(function()
    local player=game.Players.LocalPlayer
    assert(type(hookfunction)=="function"and type(filtergc)=="function","Native walking maintenance APIs unavailable")
    local function access(f,...)
        local id=getid and getid();if setid then setid(8)end
        local called,a,b=pcall(f,...)
        if setid and id then setid(id)end
        assert(called,a);return a,b
    end
    local function ready()
        assert(not env.FullHivePending and not env.AutoHivePendingRequest and not env.FullHiveUncertain and not env.AutoHiveUncertain
            and not env.FullHiveStarRunning and not env.AutoGiftedStarRunning and not env.FullHiveAtlasOwned,
            "Pending assist work; native walking maintenance deferred")
    end
    local before=env.AtlasNativeWalkPatch
    if not(before and before.State=="installed"and before.Revision==5)then
        assert(not env.FullHiveUncertain and not env.AutoHiveUncertain and not env.FullHiveStarRunning and not env.AutoGiftedStarRunning,
            "Unresolved hive work blocks native maintenance")
        preparation={Owner=player.UserId,Job=game.JobId,BeforeStop=env.FullHiveStop,
            BeforeRunning=env.FullHiveRunning,At=os.time(),State="waiting-safe-stop"}
        env.AtlasNativeWalkPreparation=preparation
        env.FullHiveStop=true
    end
    local deadline=os.clock()+35
    while preparation and env.FullHiveRunning or env.FullHivePending or env.AutoHivePendingRequest or env.FullHiveAtlasOwned do
        assert(os.clock()<deadline,"Assist still owns movement; native patch not dispatched")
        assert(not env.FullHiveUncertain and not env.AutoHiveUncertain,"Uncertainty blocks native patch")
        task.wait(0.2)
    end
    ready()
    local parent=type(gethui)=="function"and gethui()or game:GetService("CoreGui")
    local button,callback
    local roots,seenRoots={parent},{[parent]=true}
    for _,window in ipairs(parent:QueryDescendants("Frame"))do
        local tabs=window.Name=="Window"and window:FindFirstChild("TabButtons")
        local buttons=tabs and tabs:FindFirstChild("ScrollingFrame")
        for _,tab in ipairs(buttons and buttons:GetChildren()or{})do
            if tab:IsA("TextButton")then for _,c in ipairs(getconnections(tab.MouseButton1Click))do
                if type(c.Function)=="function"then for _,v in pairs(debug.getupvalues(c.Function))do
                    if typeof(v)=="Instance"and v:IsA("ScrollingFrame")and not seenRoots[v]then
                        seenRoots[v]=true;roots[#roots+1]=v
                    end
                end end
            end end
        end
    end
    local seenLabels={}
    for _,root in ipairs(roots)do for _,l in ipairs(root:QueryDescendants('TextLabel[Text="Stop Everything"]'))do
        if seenLabels[l]then continue end
        seenLabels[l]=true
        local b=l.Parent
        if b:IsA("TextButton")then for _,c in ipairs(getconnections(b.MouseButton1Click))do if type(c.Function)=="function"then
            local bound=false;local n=0
            for _,v in pairs(debug.getupvalues(c.Function))do if v==b then bound=true elseif type(v)=="boolean"then n+=1 end end
            if bound and n==1 then assert(not button,"Multiple Atlas Stop controls");button=b;callback=c.Function end
        end end end
    end end
    assert(button and callback,"Native Atlas Stop binding unavailable")
    local function paused()
        return access(function()
            assert(button.Parent,"Atlas Stop control replaced")
            local value,n=nil,0
            for _,v in pairs(debug.getupvalues(callback))do if type(v)=="boolean"then value=v;n+=1 end end
            assert(n==1 and button.Text==(value and utf8.char(10003)or""),"Native Stop state disagrees")
            return value
        end)
    end
    local function pause(wanted)
        access(function()
            if paused()~=wanted then callback();task.wait(0.1)end
            assert(paused()==wanted,"Native Stop change was not confirmed")
        end)
    end
    local function binding()
        local owned=env.AtlasNativeWalkPatch
        local target=owned and owned.Owner==player.UserId and owned.Job==game.JobId and (owned.Metadata or owned.Original)
        if target then
            local valid=false
            for _,v in pairs(debug.getupvalues(target))do
                if type(v)=="function"and debug.info(v,"n")=="findPath"then valid=true end
            end
            if not valid then target=nil end
        end
        if not target then
            for _,f in ipairs(filtergc("function",{Constants={"No path found"},IgnoreExecutor=false},false))do
                if debug.info(f,"n")=="travelTo"then
                    local valid,matched=false,not owned
                    for _,v in pairs(debug.getupvalues(f))do
                        if type(v)=="function"and debug.info(v,"n")=="findPath"then valid=true end
                        if owned and v==owned.Config then matched=true end
                    end
                    if valid and matched then assert(not target,"Multiple live native Atlas walkers");target=f end
                end
            end
        end
        assert(target,"Native Atlas walker unavailable")
        local b={Target=target,Anchor=button}
        for _,v in pairs(debug.getupvalues(target))do
            if type(v)=="function"then
                local n=debug.info(v,"n")
                if n=="findPath"then b.find=v elseif n=="getRootPart"then b.root=v elseif n=="getHumanoid"then b.humanoid=v
                elseif n=="disableJumpRequests"then b.jump=v elseif n=="waitForLanding"then b.landing=v end
            elseif type(v)=="table"then
                if type(rawget(v,"vars"))=="table"and type(rawget(v,"autofarm"))=="table"then b.cfg=v
                elseif type(rawget(v,"MultiJump"))=="function"and type(rawget(v,"Drop"))=="function"then b.handlers=v
                elseif typeof(rawget(v,"hive"))=="Instance"then b.state=v end
            end
        end
        assert(b.find,"Native path search unavailable")
        for _,v in pairs(debug.getupvalues(b.find))do if type(v)=="table"then
            if typeof(v[1])=="Vector3"then b.nodes=v elseif type(v[1])=="table"then b.links=v end
        end end
        assert(b.nodes and b.links,"Native path graph unavailable")
        assert(player:FindFirstChild("Honeycomb")and player.Honeycomb.Value==b.state.hive,"Native hive owner mismatch")
        if owned then owned.Metadata=target end
        local C=require(game.ReplicatedStorage.ClientStatCache)
        local S=require(game.ReplicatedStorage.StatReqs)
        b.closed=function()
            return access(function()
                local stats=C:Get();local blocked={}
                for _,g in ipairs(workspace.Gates:GetChildren())do local q=g:FindFirstChild("Requirements")
                    if q then local read,allowed=pcall(function()return S.Check(stats,require(q))end)
                        if not read or allowed~=true then blocked[#blocked+1]=g end
                    end
                end
                return blocked
            end)
        end
        b.gate=function(from,to,label)
            local closed=b.closed()
            if label=="CoconutJump"then for _,g in ipairs(closed)do assert(g.Name~="35 Bee Gate","Access blocked:35 Bee Gate")end end
            local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Include;params.FilterDescendantsInstances=closed
            assert(not workspace:Raycast(from,to-from,params),"Access blocked by game requirement")
        end
        return b
    end
    local installed=installAtlasWalk({env=env,owner=player.UserId,job=game.JobId,ready=ready,binding=binding,
        alive=function(r)return r.Anchor and r.Anchor.Parent~=nil end,
        paused=paused,pause=pause,hook=hookfunction,time=os.time,clock=os.clock,
        wait=function()game:GetService("RunService").Heartbeat:Wait()end,
        character=function()return player.Character end,gravity=function()return workspace.Gravity end,
        navigation=function(options)return game:GetService("PathfindingService"):CreatePath(options)end,
        report=function(r)_G.AtlasWalkReport=r;_G.AtlasWalkRevision=5 end},createAtlasPath,createAtlasFollow,createAtlasNavigation)
    if not installed.TweenCleanupInstalled then
        local b=binding()
        local previous=installed.Implementation
        installed.Implementation=function(...)
            -- A Tween -> Walk setting change made native stopMovement skip its
            -- tween cleanup. Retire only the native pair with its live noclip owner.
            if b.state.tweennoclip then
                local root=b.root();local attachment=root:FindFirstChild("RootAttachment")
                local position,orientation
                for _,v in ipairs(root:GetChildren())do
                    if v:IsA("AlignPosition")and v.Name=="AlignPosition"and v.Attachment0==attachment then
                        assert(not position,"Ambiguous native tween position hold");position=v
                    elseif v:IsA("AlignOrientation")and v.Name=="AlignOrientation"and v.Attachment0==attachment then
                        assert(not orientation,"Ambiguous native tween orientation hold");orientation=v
                    end
                end
                assert(position and orientation,"Native tween ownership could not be verified")
                b.state.tweennoclip:Disconnect();b.state.tweennoclip=nil
                position:Destroy();orientation:Destroy()
                b.humanoid():ChangeState(Enum.HumanoidStateType.GettingUp)
                installed.RetiredTweenAt=os.time()
            end
            return previous(...)
        end
        installed.TweenCleanupInstalled=true
    end
    return installed
end)
if preparation then
    preparation.State=ok and "native-installed"or"failed"
    preparation.RequiresAssistResume=preparation.BeforeRunning==true and not env.FullHiveRunning
    if not env.FullHiveUncertain and not env.AutoHiveUncertain and not env.FullHivePending and not env.AutoHivePendingRequest then
        env.FullHiveStop=preparation.BeforeStop
        preparation.StopRestored=true
    end
end
if setid and prior then setid(prior)end
if not ok then env.AtlasNativeWalkInstallError=tostring(result);warn("[Atlas walk] "..tostring(result))end
if ok then env.AtlasNativeWalkInstallError=nil end
return ok,result
