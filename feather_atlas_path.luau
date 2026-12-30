-- Atlas waypoint search with explicit shortcut admission and start-node arrival.
return function(pathNodes,pathLinks,cfg,closedGates,capabilities)
local cannonLabels={["20BeeGate"]=true,["Badge Guild"]=true,["Bamboo Field"]=true,["Blue Flower Field"]=true,["Blue HQ"]=true,["BlueCannon"]=true,["BluePortal"]=true,["Brown Bear"]=true,["Cactus Field"]=true,["Clover Field"]=true,["Honey Bee"]=true,["Mountain Top Field"]=true,["Mythic Meteor Shower"]=true,["Pine Tree Forest"]=true,["Pineapple Patch"]=true,["Polar Bear"]=true,["Pumpkin Patch"]=true,["RedPortal"]=true,["Rose Field"]=true,["Slingshot"]=true,["Spider Field"]=true,["Star Hall"]=true,["Strawberry Field"]=true,["Stump Field"]=true,["Treat Dispenser"]=true,["YellowCannon"]=true}
local graphCache={}
-- Native data stops at the Ticket Shop doorway. Its interaction floor reaches
-- beyond the attachment radius, so an ordinary grounded interior waypoint is
-- needed for BOTH entry and exit. Keep the supplied graph tables unchanged.
local interiorNodes,interiorId
local last=0
local function addNode(point)
    if not interiorNodes then
        interiorNodes={}
        for id,p in pairs(pathNodes)do interiorNodes[id]=p;last=math.max(last,id)end
    end
    last+=1;interiorNodes[last]=point
    return last
end
local doorway=pathNodes[2803]
if doorway and doorway.X==-233 and doorway.Y==18 and doorway.Z==387 and type(pathLinks[2803])=="table"then
    interiorId=addNode(Vector3.new(-233,18,415))
end
-- Dapper's approach has two staircases recorded as single MultiJump links.
-- Split only the surveyed ascents. The existing downhill links stay intact.
local stairs={}
local function stair(a,b,x,y,z,u,v,w,landing)
    local p,q=pathNodes[a],pathNodes[b]
    local edge=pathLinks[a]and pathLinks[a][b]
    -- Feather's data filter already removes MultiJump. Require the matching
    -- downhill edge as well as both coordinates before filling that gap.
    local reverse=pathLinks[b]and pathLinks[b][a]
    if p and q and p.X==x and p.Y==y and p.Z==z and q.X==u and q.Y==v and q.Z==w
        and pathLinks[a]and reverse and reverse.label==""
        and (landing and (not edge or edge.label=="MultiJump")or not landing and edge and edge.label=="Jump")then
        stairs[a]={goal=b,step=landing and addNode(landing)}
    end
end
stair(3084,3090,447,88,-276,443,101,-288,Vector3.new(445,94.7,-282))
stair(3095,3098,384,101,-323,384,115,-340,Vector3.new(382,107.1,-330))
stair(3102,3103,448,117,-405,455,123,-413)
stair(3103,3104,455,123,-413,461,130,-408)
stair(3117,3118,447,130,-332,460,137,-320)
-- Surveyed shop steps use the actual ground heights. Keep the Atlas source
-- nodes unchanged, including the low nominal Y on the Petal Shop floor.
local shopSteps={}
local function crossing(a,b,first,last,steps)
    if pathNodes[a]and pathNodes[b]and pathLinks[a]and pathLinks[b]
        and (pathNodes[a]-first).Magnitude<.1 and (pathNodes[b]-last).Magnitude<.1 then
        shopSteps[a]={goal=b,steps=steps}
    end
end
local v=Vector3.new
crossing(2091,2085,v(-458,48,397),v(-484,48,397),{
    {Position=v(-466,50,397),Label="",Steps=true},
    {Position=v(-477,51.5,397),Label="Jump"},{Position=v(-484,51.5,397),Label="",Steps=true}})
crossing(3464,2144,v(-434,50,407),v(-432,70,426),{
    {Position=v(-432,59.6,416),Label="Jump"},{Position=v(-432,71.5,426),Label="Jump"}})
-- Black Bear Cave's raised lip reaches the low end of StrongHill at ordinary
-- jump power. The direct rise farther south exceeds that jump's apex.
local hillLaunch=v(-301,18.4,333)
crossing(3461,3462,v(-300,17,343),v(-324,33,349),{
    {Position=hillLaunch,Label="",Steps=true},
    {Position=v(-310,31.9,338),Label="Jump",HillLaunch=hillLaunch},{Position=v(-324,33,349),Label="",Steps=true}})
crossing(3462,2059,v(-324,33,349),v(-340,48,359),{
    {Position=v(-332,45.7,351),Label="Jump"},{Position=v(-340,50,359),Label="Jump"}})
-- The diagonal handoff from the ticket pad otherwise starts the jump
-- already pressed against the sloping wall. Turn on the flat part of the pad.
crossing(3398,3400,v(-34,184,-227),v(-39,194,-241),{
    {Position=v(-30,184.1,-229),Label="",Steps=true},
    {Position=v(-39,193,-238),Label="Jump"}})
crossing(3400,3401,v(-39,194,-241),v(-38,206,-250),{
    {Position=v(-39,193,-238),Label="",Steps=true},
    {Position=v(-38,206.1,-249),Label="Jump"}})
-- Campsite rises at Z=524. The recorded 20-stud Jump1 is not an
-- ordinary jump. Walk to the lip and jump the actual six-stud rise.
local campsiteLaunch=v(14,66.4,527)
crossing(2777,2778,v(14,66,535),v(14,72,515),{
    {Position=campsiteLaunch,Label="",Steps=true},
    {Position=v(14,72.3,522),Label="Jump",HillLaunch=campsiteLaunch},
    {Position=v(14,72.3,515),Label="",Steps=true}})
-- Normal entrance from the hive row beside the tree. These are short,
-- supported steps, so a long jump shortcut is unnecessary.
local lowerLip,treeLip,treeStep=v(30,4,325),v(33,6.3,340),v(33,11.53,345)
crossing(2326,2729,v(25,2,319),v(34,6,336),{
    {Position=lowerLip,Label="",Steps=true},
    {Position=v(32,6.3,331),Label="Jump",HillLaunch=lowerLip},
    {Position=v(34,6.3,336),Label="",Steps=true}})
crossing(2729,2730,v(34,6,336),v(31,14,350),{
    {Position=treeLip,Label="",Steps=true},
    {Position=treeStep,Label="Jump",HillLaunch=treeLip},
    {Position=v(31,14.83,350),Label="Jump",HillLaunch=treeStep}})
if cfg.shopGlide then
    for _,id in ipairs({3407,3408})do
        if pathNodes[id]then
            local safe=cfg.shopGlide.position(id)
            if safe~=pathNodes[id]then
                interiorNodes=interiorNodes or table.clone(pathNodes)
                interiorNodes[id]=safe
            end
        end
    end
end
-- These native cannon exits explicitly open a glider. A discovery threshold
-- enabling the cannon does not provide the missing equipment.
local gliderExits={}
for _,name in ipairs({"Pineapple Patch","Stump Field","Treat Dispenser","Badge Guild","Cactus Field","Honey Bee",
    "Mythic Meteor Shower","Pine Tree Forest","Polar Bear","Pumpkin Patch","Rose Field","20BeeGate",
    "Bamboo Field","Blue Flower Field","Blue HQ","Brown Bear","Clover Field","Spider Field","Star Hall","Strawberry Field"})do gliderExits[name]=true end
return function(from, to, useCannon, nodes, links, rejected)
	local capability=capabilities and capabilities()or{}
    local supplied=not nodes and not links
	local nodePositions = nodes or supplied and interiorNodes or pathNodes
	local rawLinks = links or pathLinks
    local key=tostring(cfg.vars.cannon)..":"..tostring(cfg.vars.jumpshortcuts)
    local entry=graphCache[key]
    if not entry or entry.raw~=rawLinks or entry.supplied~=supplied then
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
        if supplied then
            if cfg.shopGlide then cfg.shopGlide.connect(graph)end
            for a,route in pairs(shopSteps)do
                graph[a][route.goal]={label="Jump",shopStep=true}
            end
            for a,staircase in pairs(stairs)do
                local b,step=staircase.goal,staircase.step
                if step then
                    graph[a][b]=nil
                    graph[step]={[b]={label="Jump",stair=true}}
                end
                graph[a][step or b]={label="Jump",stair=true}
            end
        end
        entry={raw=rawLinks,supplied=supplied,graph=graph,geometry={}};graphCache[key]=entry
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
	for _,part in ipairs(type(workspace.GetChildren)=="function"and workspace:GetChildren()or{})do
        if part:IsA("BasePart")and part.CanCollide or part:IsA("Model")and not part:FindFirstChildOfClass("Humanoid")then roots[#roots+1]=part end
    end
    raycastParams.FilterDescendantsInstances = roots
	raycastParams.FilterType = Enum.RaycastFilterType.Include
	raycastParams.RespectCanCollide = true
    local gateParams=RaycastParams.new()
    local blockedGates=closedGates and closedGates()or{workspace.Gates}
    local coconutLocked,caveLocked=false,false
    for _,gate in ipairs(blockedGates)do
        if gate.Name=="35 Bee Gate"then coconutLocked=true end
        if gate.Name=="Coconut Gate"then caveLocked=true end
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
    local stairApproaches={}
    local function nightJump(first,last,stair,checkLaunch,exactReach)
        local height,speed,gravity=capability.jumpHeight,capability.walkSpeed,capability.gravity
        if type(height)~="number"or type(speed)~="number"or type(gravity)~="number"
            or height<=0 or speed<=0 or gravity<=0 then return false end
        local function support(point)
            return workspace:Raycast(point+Vector3.new(0,6,0),Vector3.new(0,-12,0),raycastParams)
        end
        local a,b=support(first),support(last)
        if not a or not b or not a.Normal or not b.Normal or a.Normal.Y<.5 or b.Normal.Y<.5 then return false end
        if stair and (math.abs(first.Y-a.Position.Y-3)>2.5 or math.abs(last.Y-b.Position.Y-3)>2.5) then return false end
        -- A root-sized landing footprint must fit on the actual surface. A
        -- centre ray alone can select a lip too narrow for a Humanoid to stand.
        for _,offset in ipairs({Vector3.new(1.25,0,0),Vector3.new(-1.25,0,0),Vector3.new(0,0,1.25),Vector3.new(0,0,-1.25)})do
            if checkLaunch then
                local start=support(first+offset)
                if not start or not start.Normal or start.Normal.Y<.5 or math.abs(start.Position.Y-a.Position.Y)>2.5 then return false end
            end
            local side=support(last+offset)
            if not side or not side.Normal or side.Normal.Y<.5 or math.abs(side.Position.Y-b.Position.Y)>2.5 then return false end
        end
        local rise=b.Position.Y-a.Position.Y
        if rise>height-.5 then return false end
        local power=math.sqrt(2*gravity*height)
        local flight=(power+math.sqrt(math.max(0,power*power-2*gravity*rise)))/gravity
        local delta=last-first;local horizontal=Vector3.new(delta.X,0,delta.Z).Magnitude
        return horizontal<=speed*flight+(exactReach and 0 or 2)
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
                        -- Black Bear Cave's wedge ends below a three-stud
                        -- vertical lip on the cannon approach. That lip needs
                        -- a jump; supported samples must not turn it into Walk.
                        -- Choose the higher reachable launch result instead.
                        if standing.Y-previous.Y>1 and floor.Normal.Y>.99 then valid=false;break end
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
    -- The native Pro Shop descent is blank-labelled. Flat arrival there
    -- would turn toward the door while still high above the landing.
    local proDrop=supplied and cfg.goalPart and cfg.goalPart.Name=="Terrain"and cfg.goalPart.Parent
        and cfg.goalPart.Parent.Name=="ProShop"and nodePositions[3421]and nodePositions[1782]
        and (nodePositions[3421]-v(163,160,-154)).Magnitude<.1
        and (nodePositions[1782]-v(169,66,-126)).Magnitude<.1
    local proLanding
    local function cannonApproach(first,last)
        local function inside(p)return p.X>=-265 and p.X<=-180 and p.Z>=300 and p.Z<=370 end
        return inside(first)or inside(last)
    end
    local function walkFloor(first,last)
        local delta=last-first
        local flat=Vector3.new(delta.X,0,delta.Z).Magnitude
        local count=math.max(1,math.ceil(flat))
        local previous
        local slope=math.tan(math.rad(math.min(capability.maxSlope or 45,60)))
        for i=0,count do
            local point=first+delta*(i/count)
            local hit=workspace:Raycast(point+v(0,1,0),v(0,-12,0),raycastParams)
            if not hit or not hit.Normal or hit.Normal.Y<.5 then return false end
            if previous and hit.Position.Y-previous.Y>flat/count*slope+.5 then return false end
            previous=hit.Position
        end
        return true
    end
    local function groundEdge(a,b,label)
        if label~=""then return true end
        local first,last=standingNode(nodePositions[a]),standingNode(nodePositions[b])
        if proDrop and a==3421 and b==1782 then
            for _,offset in ipairs({Vector3.zero,v(1.25,0,0),v(-1.25,0,0),v(0,0,1.25),v(0,0,-1.25)})do
                local hit=workspace:Raycast(nodePositions[b]+offset+v(0,4,0),v(0,-12,0),raycastParams)
                if not hit or not hit.Normal or hit.Normal.Y<.65 or math.abs(hit.Position.Y-65)>2 then return false end
            end
            proLanding=last
        end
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
        if cannonApproach(first,last)and rise>1 and not walkFloor(first,last)then
            entry.geometry[a][b]={clear=false};return false
        end
        if cannonApproach(first,last)and rise>1 and flat>1 then
            local previous=first.Y-3
            for i=1,math.ceil(flat/1.5)do
                local point=first+(last-first)*(i/math.ceil(flat/1.5))
                local floor=workspace:Raycast(point+v(0,4,0),v(0,-12,0),raycastParams)
                if not floor or not floor.Normal or floor.Normal.Y<math.cos(math.rad(math.min(capability.maxSlope or 45,60)))
                    or floor.Normal.Y>.99 and floor.Position.Y-previous>1 then
                    entry.geometry[a][b]={clear=false,part=floor and floor.Instance}
                    return false
                end
                previous=floor.Position.Y
            end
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
        if cannonApproach(first,last)and last.Y-first.Y>1 and not walkFloor(first,last)then return false end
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

    local function stairJump(a,b,first,last)
        if nightJump(first,last,true)then return true end
        if a~=3117 or b~=3118 then return false end
        -- A slower Humanoid can walk to the near lip and jump between the
        -- surveyed supports instead of jumping the full node-to-node gap.
        local launch=Vector3.new(451,130,-328)
        local landing=Vector3.new(456.5,137.4,-323.4)
        if not attachmentClear(first,launch)or not attachmentClear(landing,last)
            or workspace:Raycast(first,launch-first,gateParams)
            or workspace:Raycast(launch,landing-launch,gateParams)
            or workspace:Raycast(landing,last-landing,gateParams)
            or not nightJump(launch,landing,true,true)then return false end
        stairApproaches[a]={{Position=launch,Label="",Steps=true},
            {Position=landing,Label="Jump"},{Position=last,Label="",Steps=true}}
        return true
    end
    local function shopCrossing(a)
        if (a==2091 or a==3461 or a==3462 or a==3464) and (coconutLocked or a==3464 and caveLocked)then return false end
        local previous=standingNode(nodePositions[a])
        for _,step in ipairs(shopSteps[a].steps)do
            local p=step.Position
            if workspace:Raycast(previous,p-previous,gateParams)then return false end
            if step.Label=="Jump"then
                if not nightJump(previous,p,true,true,step.HillLaunch)then return false end
            elseif not attachmentClear(previous,p)then return false end
            previous=p
        end
        return true
    end
    -- Approach the Guild wedge straight on, leaving enough flat ground for
    -- MoveTo to turn and settle before the follower issues its single jump.
    local guildSteps={}
    local ticketSteps
    local function raisedJump(a,b)
        local first,last=nodePositions[a],nodePositions[b]
        if supplied and a==3180 and b==3182 and (first-v(-88,118,-125)).Magnitude<.1
            and (last-v(-97,127,-122)).Magnitude<.1 then
            -- ThirdFloor ends at X=-90. Hold a straight westward launch
            -- back from the wall during native recovery, clear of the Feast.
            local approach=standingNode(first)
            local launch=v(-83.5,118,-122)
            local landing=standingNode(last)
            if not attachmentClear(approach,launch)or workspace:Raycast(approach,launch-approach,gateParams)
                or workspace:Raycast(launch,landing-launch,gateParams)
                or not nightJump(launch,landing,true,true,true)then return false end
            for _,offset in ipairs({v(0,0,-1.25),Vector3.zero,v(0,0,1.25)})do
                if workspace:Raycast(launch+offset,v(0,capability.jumpHeight+3,0),raycastParams)then return false end
            end
            ticketSteps={{Position=launch,Label="",Steps=true},
                {Position=landing,Label="Jump1",HillLaunch=launch,FromId=a,ToId=b}}
            return true
        end
        if not(supplied and b==3292 and (last-v(-184,28,53)).Magnitude<.1
            and (a==2528 and (first-v(-179,18,43)).Magnitude<.1
                or a==2537 and (first-v(-166,18,43)).Magnitude<.1))then
            return nightEdge(first,last)
        end
        local approach=standingNode(first)
        local launch=v(-184,20,40)
        local landing=standingNode(last)
        if not attachmentClear(approach,launch)or workspace:Raycast(approach,launch-approach,gateParams)
            or workspace:Raycast(launch,landing-launch,gateParams)
            or not nightJump(launch,landing,true,true)then return false end
        guildSteps[a]={{Position=launch,Label="",Steps=true},{Position=landing,Label="Jump",HillLaunch=launch,FromId=a,ToId=b}}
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

    -- The raised part above ThirdFloor has no Atlas node. Only start on
    -- its surveyed west strip, drop straight west, then join the lower graph.
    local westLaunch,westLanding
    if not startNode and supplied and goalNode and nodePositions[3167]and nodeLinks[3167]
        and not (rejected and rejected.Starts[3167])and (nodePositions[3167]-v(-95,118,-166)).Magnitude<.1
        and from.X>=-74 and from.X<=-54 and from.Z>=-187 and from.Z<=-175 and math.abs(from.Y-125.6)<1 then
        local function westExit()
            local hit=workspace:Raycast(from,v(0,-5,0),raycastParams)
            local part=hit and hit.Instance
            if not part or part.Name~="Part"or part.Parent~=workspace or not hit.Normal or hit.Normal.Y<.95
                or math.abs(hit.Position.Y-122.6)>.3 or (part.Position-v(-57.2,110,-144.5)).Magnitude>.5
                or (part.Size-v(36.2,25.2,108.3)).Magnitude>.5 then return end
            local launch=v(-72.75,125.6,-183)
            local landing=v(-84,118,-183)
            local join=standingNode(nodePositions[3167])
            if not attachmentClear(from,launch)or not attachmentClear(landing,join)
                or workspace:Raycast(from,launch-from,gateParams)or workspace:Raycast(landing,join-landing,gateParams)then return end
            for _,offset in ipairs({Vector3.zero,v(1.25,0,0),v(-1.25,0,0),v(0,0,1.25),v(0,0,-1.25)})do
                local top=workspace:Raycast(launch+offset,v(0,-5,0),raycastParams)
                local floor=workspace:Raycast(landing+offset,v(0,-5,0),raycastParams)
                if not top or top.Instance~=part or not floor or not floor.Instance or floor.Instance.Name~="ThirdFloor"
                    or not floor.Normal or floor.Normal.Y<.95 or math.abs(floor.Position.Y-115)>.3 then return end
            end
            for _,z in ipairs({-1.25,0,1.25})do
                for _,y in ipairs({0,2})do
                    local origin=launch+v(0,y,z)
                    local delta=landing-launch
                    if workspace:Raycast(origin,delta,gateParams)or workspace:Raycast(origin,delta,raycastParams)then return end
                end
            end
            return launch,landing
        end
        westLaunch,westLanding=westExit()
        if westLanding then startNode=3167 end
    end
    -- A character already on the west Stump slope can walk downhill to the
    -- native Level3Ground node. This is a directed start only, never an ascent.
    local stumpDrop
    if not startNode and supplied and goalNode and nodePositions[3002]and nodeLinks[3002]
        and not (rejected and rejected.Starts[3002])
        and (nodePositions[3002]-v(338,66,-154)).Magnitude<.1
        and (from-v(353.066,86.6323,-161.319)).Magnitude<=3 then
        local function descent()
            local rim=workspace:Raycast(from+v(0,1,0),v(0,-6,0),raycastParams)
            local part=rim and rim.Instance
            if not part or part.Name~="Stump"or not part.Parent or part.Parent.Name~="Stump"
                or part.Parent.Parent~=workspace.Decorations or not rim.Normal or rim.Normal.X>-.5
                or rim.Normal.Y<=0 or math.abs(from.Y-rim.Position.Y-3)>1 then return end
            local landing=standingNode(nodePositions[3002])
            if math.abs(landing.Y-68)>1 then return end
            local delta=landing-from
            local side=v(-delta.Z,0,delta.X)*(1.25/v(delta.X,0,delta.Z).Magnitude)
            for _,offset in ipairs({Vector3.zero,side,side*-1,v(1.25,0,0),v(-1.25,0,0),v(0,0,1.25),v(0,0,-1.25)})do
                local hit=workspace:Raycast(landing+offset,v(0,-5,0),raycastParams)
                if not hit or not hit.Instance or hit.Instance.Name~="Level3Ground"or not hit.Normal or hit.Normal.Y<.8
                    or math.abs(hit.Position.Y-landing.Y+3)>.5 then return end
            end
            for _,offset in ipairs({Vector3.zero,side,side*-1})do
                for _,height in ipairs({0,2})do
                    local origin=from+offset+v(0,height,0)
                    if workspace:Raycast(origin,delta,gateParams)or workspace:Raycast(origin,delta,raycastParams)then return end
                end
            end
            return landing
        end
        stumpDrop=descent()
        if stumpDrop then startNode=3002 end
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
                and (not link.shopFlight or capability.glider==true and
                    cfg.shopGlide.admit(link.label,cfg.diamondGoal,startNode,cfg.starGoal))
                and not(link.label=="DiamondGlider"and capability.glider~=true)
                and not(gliderExits[link.label]and capability.glider~=true)
                and not (coconutLocked and link.label=="CoconutJump")
                and not (useCannon ~= true and cannonLabels[link.label])
                and (link.label~="Star Hall"or cfg.starGoal==true and cfg.vars.cannon==true)
                and (link.label~="StarHallGlide"or cfg.vars.cannon~=true)
                and not (rejected and rejected.Edges[currentNode] and rejected.Edges[currentNode][k])
                and not (cfg.vars.jumpshortcuts ~= true and
                    (link.label == "MultiJump" or link.label == "CoconutJump"
                    or (not link.stair and not link.shopStep and (link.label == "Jump" or link.label == "Jump1")
                        and (math.abs(neighborPosition.Y-currentPosition.Y)>5
                            or (neighborPosition-currentPosition).Magnitude>18))))
                and not workspace:Raycast(currentPosition+Vector3.new(0,3,0),neighborPosition-currentPosition,gateParams)
                and (link.label~="Night"or nightEdge(currentPosition,neighborPosition))
                and (not link.stair or stairJump(currentNode,k,currentPosition,neighborPosition))
                and (not link.shopStep or shopCrossing(currentNode))
                and (link.shopStep or link.stair or not((link.label=="Jump"or link.label=="Jump1")and neighborPosition.Y-currentPosition.Y>5)or raisedJump(currentNode,k))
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
            if parent==3182 and cameFromEntry.parent==3180 and ticketSteps then
                table.insert(pathPoints,1,ticketSteps[2])
                table.insert(pathPoints,1,ticketSteps[1])
            elseif parent==3292 and guildSteps[cameFromEntry.parent]then
                local steps=guildSteps[cameFromEntry.parent]
                table.insert(pathPoints,1,steps[2])
                table.insert(pathPoints,1,steps[1])
            elseif proLanding and cameFromEntry.parent==3421 and parent==1782 then
                table.insert(pathPoints,1,{Position=proLanding,Label="Drop",FromId=3421,ToId=1782})
            elseif cameFromEntry.connection.shopStep then
                local steps=shopSteps[cameFromEntry.parent].steps
                for i=#steps,1,-1 do table.insert(pathPoints,1,table.clone(steps[i]))end
            elseif cameFromEntry.connection.stair and stairApproaches[cameFromEntry.parent]then
                local steps=stairApproaches[cameFromEntry.parent]
                for i=#steps,1,-1 do table.insert(pathPoints,1,steps[i])end
            elseif approach then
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

	table.insert(pathPoints, 1, { Position = stumpDrop or standingNode(nodePositions[startNode]), Label = stumpDrop and "Drop"or "", StartId=startNode })
    if westLanding then
        pathPoints[1].Steps=true;pathPoints[1].StartId=nil
        table.insert(pathPoints,1,{Position=westLanding,Label="Drop"})
        table.insert(pathPoints,1,{Position=westLaunch,Label="",Steps=true,StartId=startNode})
    end
    -- A glide ending at the foot of a stair can carry past the surveyed
    -- launch. Keep ordinary approaches precise, including the start node.
    if supplied then
        for i=1,#pathPoints-1 do
            local point,nextPoint=pathPoints[i],pathPoints[i+1]
            local id=point.ToId or point.StartId
            -- These two ramp crests precede a steep native descent. Ordinary
            -- smoothing clearance rejects the next height change even after
            -- MoveTo has reached its real stopping radius. Use the existing
            -- precise two-stud 3D approach rather than five-stud handover.
            if point.Label==""and (id==3270 or id==3271)and point.Position.Z>-4 and point.Position.Z<2 then point.Steps=true end
            if point.Label==""and (guildSteps[id]and nextPoint==guildSteps[id][1]
                or ticketSteps and nextPoint==ticketSteps[1]
                or proLanding and id==3421 and nextPoint.Label=="Drop"
                or shopSteps[id]and nextPoint.Label=="Jump"
                or stairs[id]and nextPoint.FromId==id and nextPoint.Label=="Jump"
                or cfg.shopGlide and cfg.shopGlide.launch(nextPoint.Label))then
                point.Steps=true
            end
        end
    end
    local part=cfg.goalPart
    if cfg.preciseGoal or part and part.Name=="Terrain"and part.Parent and part.Parent.Name=="DapperPlanterShop"then
        -- A glide across the doorway can land on a higher interior surface.
        -- Keep the approach and threshold on foot at their raycast standing
        -- heights. A region goal already ends at the interaction point.
        for i=math.max(1,#pathPoints-1),#pathPoints do
            local point=pathPoints[i]
            if point.Label==""then point.Steps=true end
        end
        if (pathPoints[#pathPoints].Position-finalDestination).Magnitude>.001 then
            table.insert(pathPoints,{Position=finalDestination,Label="",Steps=true})
        end
    else
        table.insert(pathPoints, { Position = finalDestination, Label = "" })
    end
	return pathPoints
end

end

