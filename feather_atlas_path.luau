-- Atlas waypoint search with explicit shortcut admission and start-node arrival.
return function(pathNodes,pathLinks,cfg,closedGates,capabilities)
local cannonLabels={["20BeeGate"]=true,["Badge Guild"]=true,["Bamboo Field"]=true,["Blue Flower Field"]=true,["Blue HQ"]=true,["BlueCannon"]=true,["BluePortal"]=true,["Brown Bear"]=true,["Cactus Field"]=true,["Clover Field"]=true,["Honey Bee"]=true,["Mountain Top Field"]=true,["Mythic Meteor Shower"]=true,["Pine Tree Forest"]=true,["Pineapple Patch"]=true,["Polar Bear"]=true,["Pumpkin Patch"]=true,["RedPortal"]=true,["Rose Field"]=true,["Slingshot"]=true,["Spider Field"]=true,["Star Hall"]=true,["Strawberry Field"]=true,["Stump Field"]=true,["Treat Dispenser"]=true,["YellowCannon"]=true}
local graphCache={}
-- Native data stops at the Ticket Shop doorway. Its interaction floor reaches
-- beyond the attachment radius, so an ordinary grounded interior waypoint is
-- needed for BOTH entry and exit. Keep the supplied graph tables unchanged.
local interiorNodes,interiorId
local doorway=pathNodes[2803]
if doorway and doorway.X==-233 and doorway.Y==18 and doorway.Z==387 and type(pathLinks[2803])=="table"then
    interiorNodes={};local last=0
    for id,point in pairs(pathNodes)do interiorNodes[id]=point;last=math.max(last,id)end
    interiorId=last+1;interiorNodes[interiorId]=Vector3.new(-233,18,415)
end
-- These native cannon exits explicitly open a glider. A discovery threshold
-- enabling the cannon does not provide the missing equipment.
local gliderExits={}
for _,name in ipairs({"Pineapple Patch","Stump Field","Treat Dispenser","Badge Guild","Cactus Field","Honey Bee",
    "Mythic Meteor Shower","Pine Tree Forest","Polar Bear","Pumpkin Patch","Rose Field","20BeeGate",
    "Bamboo Field","Blue Flower Field","Blue HQ","Brown Bear","Clover Field","Spider Field","Star Hall","Strawberry Field"})do gliderExits[name]=true end
return function(from, to, useCannon, nodes, links, rejected)
	local capability=capabilities and capabilities()or{}
	local nodePositions = nodes or interiorNodes or pathNodes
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
        if interiorId and not nodes and not links then
            graph[interiorId]={[2803]={bidirectional=true,label=""}}
            graph[2803][interiorId]={bidirectional=true,label=""}
        end
        entry={raw=rawLinks,graph=graph,geometry={}};graphCache[key]=entry
    end
	local nodeLinks = entry.graph
	local startNode = nil
	local goalNode = nil
	local huge = math.huge
	local huge2 = math.huge
    local goals={};local regionGoals={}
    local function interactionPoint(point)
        local part=cfg.goalPart
        if not part or not part.Parent then return false end
        local p=part.CFrame:PointToObjectSpace(point);local half=part.Size*0.5
        return math.abs(p.X)<=math.max(0,half.X-1.5)and math.abs(p.Z)<=math.max(0,half.Z-1.5)
            and math.abs(p.Y)<=half.Y+6
    end
    local attachmentStarted=os.clock()
	local raycastParams = RaycastParams.new()
	local roots = { workspace.Map, workspace.Decorations, workspace.Gates }
    -- Dispensers, shops and hive frames are collidable route geometry too.
    for _,name in ipairs({"Toys","Shops","HivePlatforms","Platforms","Paths","Terrain","Leaderboards","Invisible Walls","Badge Guild","RoboBearBooth"})do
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
    local nightApproaches={}
    local function nightJump(first,last)
        local height,speed,gravity=capability.jumpHeight,capability.walkSpeed,capability.gravity
        if type(height)~="number"or type(speed)~="number"or type(gravity)~="number"
            or height<=0 or speed<=0 or gravity<=0 then return false end
        local function support(point)
            return workspace:Raycast(point+Vector3.new(0,6,0),Vector3.new(0,-12,0),raycastParams)
        end
        local a,b=support(first),support(last)
        if not a or not b or not a.Normal or not b.Normal or a.Normal.Y<.5 or b.Normal.Y<.5 then return false end
        -- A root-sized landing footprint must fit on the actual surface. A
        -- centre ray alone can select a lip too narrow for a Humanoid to stand.
        for _,offset in ipairs({Vector3.new(1.25,0,0),Vector3.new(-1.25,0,0),Vector3.new(0,0,1.25),Vector3.new(0,0,-1.25)})do
            local side=support(last+offset)
            if not side or not side.Normal or side.Normal.Y<.5 or math.abs(side.Position.Y-b.Position.Y)>2.5 then return false end
        end
        local rise=b.Position.Y-a.Position.Y
        if rise>height-.5 then return false end
        local power=math.sqrt(2*gravity*height)
        local flight=(power+math.sqrt(math.max(0,power*power-2*gravity*rise)))/gravity
        local delta=last-first;local horizontal=Vector3.new(delta.X,0,delta.Z).Magnitude
        return horizontal<=speed*flight+2
    end
    local function nightEdge(first,last)
        if nightJump(first,last)then return true end
        -- A rounded wall can have a reachable lower lip below the native top node.
        -- Admit the real supported jump and the continuous walk up its slope,
        -- rather than pretending the whole top-height jump is possible.
        if type(capability.maxSlope)~="number"or last.Y<=first.Y then return false end
        local delta=last-first;local flat=Vector3.new(delta.X,0,delta.Z).Magnitude
        local count=math.ceil(flat);if count<2 or count>60 then return false end
        local minimumNormal=math.cos(math.rad(math.min(capability.maxSlope,60)))
        for i=1,count-1 do
            local sample=first+delta*(i/count)
            local hit=workspace:Raycast(Vector3.new(sample.X,last.Y+6,sample.Z),Vector3.new(0,-(last.Y-first.Y+18),0),raycastParams)
            if hit and hit.Normal and hit.Normal.Y>=minimumNormal then
                local lip=hit.Position+Vector3.new(0,3,0)
                if nightJump(first,lip)then
                    local steps={{Position=lip,Label="Night"}};local previous=lip;local valid=true
                    for j=i+1,count do
                        local q=first+delta*(j/count)
                        local floor=workspace:Raycast(Vector3.new(q.X,last.Y+6,q.Z),Vector3.new(0,-(last.Y-first.Y+18),0),raycastParams)
                        if not floor or not floor.Normal or floor.Normal.Y<minimumNormal then valid=false;break end
                        local standing=floor.Position+Vector3.new(0,3,0)
                        if math.abs(standing.Y-previous.Y)>4 then valid=false;break end
                        -- Supported sample points alone can straddle a vertical
                        -- step. Every walking leg must clear the actual ankle/body
                        -- corridor; otherwise choose a higher reachable jump lip.
                        local leg=standing-previous
                        for _,lift in ipairs({Vector3.new(0,-2.5,0),Vector3.zero})do
                            local barrier=workspace:Raycast(previous+lift,leg,raycastParams)
                            if barrier and barrier.Normal and barrier.Normal.Y<.05 then valid=false;break end
                        end
                        if not valid then break end
                        steps[#steps+1]={Position=standing,Label="",Steps=true};previous=standing
                    end
                    if valid then nightApproaches[tostring(first)..":"..tostring(last)]=steps;return true end
                end
            end
        end
        return false
    end
    local function standingNode(point)
        local hit=workspace:Raycast(point+Vector3.new(0,4,0),Vector3.new(0,-12,0),raycastParams)
        if hit and hit.Position and hit.Normal and hit.Normal.Y>.5 then return hit.Position+Vector3.new(0,3,0)end
        return point+Vector3.new(0,.5,0)
    end
    local function groundEdge(a,b,label)
        if label~=""then return true end
        local first,last=standingNode(nodePositions[a]),standingNode(nodePositions[b])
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
        local hit=workspace:Raycast(first,last-first,raycastParams)
        local steps=hit and ladder(hit.Instance)
        local clear=not hit or steps or hit.Normal and (hit.Normal.Y>0.05 or rise<=0 and hit.Normal.Y< -0.05)
        if clear and not steps and flat>0.1 then
            local side=Vector3.new(-(last.Z-first.Z),0,last.X-first.X)*(1.25/flat)
            for _,offset in ipairs({side,side*-1})do
                local edge=workspace:Raycast(first+offset,last-first,raycastParams)
                if edge and not ladder(edge.Instance)and(not edge.Normal or math.abs(edge.Normal.Y)<.05)then
                    clear=false;hit=edge;break
                end
            end
        end
        if clear and not steps then
            local low=workspace:Raycast(first-Vector3.new(0,2.5,0),last-first,raycastParams)
            if low and low.Normal and math.abs(low.Normal.Y)<.05 then
                -- A shop doormat/doorstep can intersect the ankle ray while
                -- the complete body corridor is clear. Admit only a measured
                -- native step (at most one stud), with solid support beyond it.
                local support
                if low.Position then
                    local ahead=Vector3.new(last.X-first.X,0,last.Z-first.Z)*(0.35/flat)
                    support=workspace:Raycast(low.Position+ahead+Vector3.new(0,1.25,0),Vector3.new(0,-2,0),raycastParams)
                end
                local step=support and support.Instance==low.Instance and support.Normal and support.Normal.Y>.65
                    and support.Position.Y<=first.Y-2 and support.Position.Y>=first.Y-3.25
                if not step then clear=false;hit=low end
            end
        end
        entry.geometry[a][b]={clear=clear==true,part=hit and hit.Instance,steps=steps==true}
        return clear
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

        local standing=standingNode(nodePosition)
        local inRegion=interactionPoint(standing)and attachmentClear(standing,standing)
		if inRegion or math.abs(nodePosition.Y+.5-destination.Y)<=6 and attachmentClear(standing,destination)
		    and not workspace:Raycast(standing,destination-standing,gateParams)then
            if inRegion then regionGoals[k]=standing end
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
    local finalDestination=regionGoals[bestGoal]or destination
    local pathPoints = {Destination=finalDestination}
	local parent = bestGoal

	while true do
		local cameFromEntry = cameFrom[parent]

		if not cameFromEntry then
			break
		else
            local geometry=entry.geometry[cameFromEntry.parent]and entry.geometry[cameFromEntry.parent][parent]
            local approach=nightApproaches[tostring(nodePositions[cameFromEntry.parent])..":"..tostring(nodePositions[parent])]
            if approach then
                for i=#approach,1,-1 do local step=approach[i];table.insert(pathPoints,1,{Position=step.Position,Label=i==1 and cameFromEntry.connection.label or step.Label,Steps=step.Steps})end
            else
			table.insert(pathPoints, 1, { Position = (cameFromEntry.connection.label==""or geometry and geometry.steps)and standingNode(nodePositions[parent])or nodePositions[parent], Label = cameFromEntry.connection.label, FromId=cameFromEntry.parent, ToId=parent,
                Steps=geometry and geometry.steps==true })
            end
            -- Native Clover ladder upper node lies outside the rung face. Approach
            -- the real rung centre before stepping onto the top, using MoveTo only.
            local point=nodePositions[parent]
            if math.abs(point.X-108)<.1 and math.abs(point.Y-31)<.1 and math.abs(point.Z-189)<.1 then
                table.insert(pathPoints,1,{Position=Vector3.new(102.8,35,185),Label="",Steps=true})
            end
			parent = cameFromEntry.parent
		end
	end

	table.insert(pathPoints, 1, { Position = standingNode(nodePositions[startNode]), Label = "", StartId=startNode })
	table.insert(pathPoints, { Position = finalDestination, Label = "" })
	return pathPoints
end

end

