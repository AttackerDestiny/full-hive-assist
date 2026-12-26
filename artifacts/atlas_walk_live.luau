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
    for _,name in ipairs({"Toys","Shops","HivePlatforms","Platforms","Terrain","Leaderboards"})do
        local object=workspace:FindFirstChild(name)
        if object then roots[#roots+1]=object end
    end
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
        entry.geometry[a][b]={clear=clear==true,part=hit and hit.Instance,steps=steps==true}
        return clear
    end

    local function attachmentClear(first,last)
        local delta=last-first
        local flat=Vector3.new(delta.X,0,delta.Z)
        local side=flat.Magnitude>.1 and Vector3.new(-flat.Z,0,flat.X)*(1.5/flat.Magnitude)or Vector3.zero
        for _,offset in ipairs({Vector3.zero,side,side*-1})do
            if workspace:Raycast(first+offset,delta,raycastParams)then return false end
        end
        return true
    end

	for k, nodePosition in pairs(nodePositions) do
        if os.clock()-attachmentStarted>.008 then task.wait();attachmentStarted=os.clock()end
		local magnitude = (from - nodePosition).Magnitude
		local magnitude2 = (destination - nodePosition).Magnitude

		if not (rejected and rejected.Starts[k]) and not (not (magnitude < huge) or not (magnitude < 100)
            or not attachmentClear(from,nodePosition+Vector3.new(0,3,0))
            or workspace:Raycast(from,nodePosition+Vector3.new(0,3,0)-from,gateParams)) then
			huge = magnitude
			startNode = k
		end

		if math.abs(nodePosition.Y+3-destination.Y)<=6 and attachmentClear(nodePosition+Vector3.new(0,3,0),destination)
		    and not workspace:Raycast(nodePosition+Vector3.new(0,3,0),destination-nodePosition,gateParams)then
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
-- Native Atlas transport. Does not acquire Feather leases or dispatch item/shop actions.
return function(H)
    local generation=0
    return function(target,label)
        generation+=1;local owner=generation
        local function check()assert(owner==generation,"Walk superseded");H.check()end
        H.begin()
        local report=H.report(target,label)
        local routeStarted=H.clock()
        local b={find=H.find,cfg=H.cfg,handlers=H.handlers,jump=H.jump}
        local rejected={Edges={},Starts={}};local current;local glide
        local function follow()
        local path=b.find(H.root().Position,target,b.cfg.vars.cannon==true,nil,nil,rejected)
        if (type(path)~="table"or #path==0)and H.fallback then path=H.fallback(H.root().Position,target)end
        assert(type(path)=="table"and #path>0,"No accessible Atlas walking route")
        -- Validate the complete route before moving, then each segment again.
        local from=H.root().Position
        for _,w in ipairs(path)do H.gate(from,w.Position,w.Label);from=w.Position end
        report.State="walking";report.Method=path.Navmesh and "Walk navigation"or"Walk";report.Waypoints=#path
        local character=H.character();local started=routeStarted
        local function flatDistance(p)
            local r=H.root().Position
            return (Vector3.new(p.X,r.Y,p.Z)-r).Magnitude
        end
        local skipUntil=0
        for index,w in ipairs(path)do
            if index<skipUntil then continue end
            if H.clear and(w.Label==nil or w.Label=="")and not w.Steps then
                local far=index
                for n=index+1,math.min(#path,index+10)do
                    local candidate=path[n]
                    if candidate.Steps or(candidate.Label~=nil and candidate.Label~="")then break end
                    if math.abs(candidate.Position.Y-w.Position.Y)>2 then break end
                    if H.clear(H.root().Position,candidate.Position+Vector3.new(0,3,0))then far=n end
                end
                if far>index then report.Smoothed=(report.Smoothed or 0)+far-index;skipUntil=far+1;w=path[far]end
            end
            current=w
            check();assert(H.character()==character,"Character changed during walking")
            assert(H.clock()-started<180,"Walking route timed out")
            H.gate(H.root().Position,w.Position,w.Label)
            report.Waypoint=index;report.Shortcut=w.Label;report.WaypointTarget=tostring(w.Position)
            local label=w.Label or ""
            if label~=""and label~="Jump"and label~="Jump1"and label~="Night"then
                -- Keep native Gummy entry single-dispatch; never retry its item handler.
                assert(type(b.handlers[label])=="function","Atlas shortcut handler unavailable: "..label)
                if label=="Glue Dispenser"then
                    H.call(b.handlers[label],w.Position)
                    continue
                else
                    local ok,why=pcall(H.call,b.handlers[label],w.Position)
                    if not ok then
                        check()
                        assert(H.character()==character and H.humanoid().Health>0,"Character changed during walking")
                        if why=="return"then error("Walking waypoint blocked: "..label,0)end
                        error(why,0)
                    end
                    -- Native handlers complete their own landing/approach sequence.
                    continue
                end
            end
            local h=H.humanoid();local begin=H.clock();local last=H.root().Position;local progress=begin
            local best=(H.root().Position-w.Position).Magnitude
            local limit=math.min(45,8+(last-w.Position).Magnitude/math.max(h.WalkSpeed,1)*2)
            if label=="Jump"or label=="Jump1"or label=="Night"then
                local landed=H.clock()
                while H.clock()-landed<4 do
                    check()
                    local state=h:GetState()
                    if not h.Jump and state~=Enum.HumanoidStateType.Freefall
                        and state~=Enum.HumanoidStateType.Landed and not character:FindFirstChild("Glider")then break end
                    H.wait()
                end
                if flatDistance(w.Position)>4 or math.abs(H.root().Position.Y-w.Position.Y)>2 then
                    -- Commit the forward destination before takeoff; never jump toward the previous waypoint.
                    local delta=w.Position-H.root().Position
                    local forward=Vector3.new(delta.X,0,delta.Z)
                    if forward.Magnitude>.1 then h:Move(forward*(1/forward.Magnitude),false)end
                    h:MoveTo(w.Position)
                    -- Let physics consume the new direction before requesting takeoff.
                    H.wait()
                    H.check()
                    assert(H.character()==character and h.Health>0,"Character changed before jumping")
                    h:MoveTo(w.Position)
                    b.jump()
                end
                begin=H.clock();progress=begin
            end
            local commanded=H.clock()
            local stallLimit=math.clamp(40/math.max(h.WalkSpeed,1),1.5,2.5)
            h:MoveTo(w.Position)
            if H.glide and label=="" and not w.Steps then glide=H.glide(w.Position,report,function()return owner==generation end)end
            local sampled=H.root().Position
            local function reached()
                local now=H.root().Position
                local radius=w.Steps and 2 or 4
                if label=="Night"then
                    return flatDistance(w.Position)<=2.5 and math.abs(now.Y-w.Position.Y)<=3
                        and h.FloorMaterial~=Enum.Material.Air
                end
                if flatDistance(w.Position)<=radius and math.abs(now.Y-w.Position.Y)<=6 then return true end
                -- At low FPS, test the actual travelled segment, not just its final sample.
                -- Stairs and labelled jumps still require the exact ordinary arrival check.
                local travel=now-sampled
                local length2=travel.X*travel.X+travel.Z*travel.Z
                local crossed=false
                if label==""and not w.Steps and length2>0 and math.abs(now.Y-sampled.Y)<=3 then
                    local offset=w.Position-sampled
                    local alpha=math.clamp((offset.X*travel.X+offset.Z*travel.Z)/length2,0,1)
                    local closest=sampled+travel*alpha
                    local dx,dz=closest.X-w.Position.X,closest.Z-w.Position.Z
                    crossed=dx*dx+dz*dz<=radius*radius and math.abs(closest.Y-w.Position.Y)<=6
                end
                sampled=now
                return crossed
            end
            while not reached() do
                check();assert(H.character()==character and h.Health>0,"Character changed during walking")
                assert(H.clock()-begin<limit and H.clock()-started<180,"Walking waypoint timed out")
                local now=H.root().Position
                local remaining=(now-w.Position).Magnitude
                if remaining<best-0.25 then best=remaining;progress=H.clock()end
                assert(H.clock()-progress<stallLimit,"Walking waypoint blocked")
                H.wait()
                check()
                if glide then glide.tick()end
                if H.clock()-commanded>=2 then h:MoveTo(w.Position);commanded=H.clock()end
            end
            if glide then local finishingGlide=glide;glide=nil;finishingGlide.finish()end
        end
        local arrival=path.Destination or target
        assert((H.root().Position-arrival).Magnitude<=7,"Walking destination not reached")
        end
        for attempt=1,3 do
            report.RouteAttempt=attempt
            local ok,why=pcall(follow)
            if glide then if owner==generation then glide.finish()end;glide=nil end
            if ok then report.Arrived=true;report.State="arrived";return end
            local blocked=tostring(why):find("Walking waypoint blocked",1,true)
                or tostring(why):find("Walking waypoint timed out",1,true)
            if not blocked or attempt==3 or not current then report.State="blocked";report.Failure=tostring(why);error(why,0)end
            if current.FromId and current.ToId then
                rejected.Edges[current.FromId]=rejected.Edges[current.FromId]or{}
                rejected.Edges[current.FromId][current.ToId]=true
            elseif current.StartId then rejected.Starts[current.StartId]=true
            elseif current.NavmeshId then error(why,0)
            else error(why,0)end
            report.BlockedSegments=report.BlockedSegments or{}
            report.BlockedSegments[#report.BlockedSegments+1]={FromId=current.FromId,ToId=current.ToId,StartId=current.StartId,
                Target=tostring(current.Position),Position=tostring(H.root().Position),Reason=tostring(why)}
            report.ReplannedAfter=tostring(why)
        end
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
