-- Directed shop and Star Hall crossings for Feather's private graph. The native
-- controller owns all flight physics. Opening and landing require observations.
return function(H,nodes,handlers,report)
    local world=H.world or workspace
    local D={}
    local edges={}
    local points={
        [3173]={84,176,-81},[2488]={103,63,272},
        [3402]={-130,232,-250},[3403]={-340,134,-250},[3404]={-340,132,-265},
        [3405]={-340,132,-292},[3406]={-340,132,-301},[3407]={-340,132,-338},
        [3408]={-340,132,-349},[3409]={-340,132,-380},
    }
    local function match(id)
        local p,t=nodes[id],points[id]
        return p and p.X==t[1]and p.Y==t[2]and p.Z==t[3]
    end
    local function add(label,a,b)
        if match(a)and match(b)then edges[label]={a=a,b=b}end
    end
    add("DiamondGlider",3402,3403)
    add("Diamond1",3404,3405);add("Diamond2",3406,3407);add("Diamond3",3408,3409)
    add("Diamond4",3409,3408);add("Diamond5",3407,3406);add("Diamond6",3405,3404)
    -- From Mountain Top to the interior of the roof beside Star Hall.
    -- The native graph has only downhill exits from that roof.
    add("StarHallGlide",3173,2488)
    -- The supplied 3408 coordinate overhangs the island on its +X side.
    -- Use the surveyed interior footprint on both directions of travel.
    function D.position(id)
        if id==3407 and match(id)then return Vector3.new(-341.5,133.3,-338.5)end
        if id==3408 and match(id)then return Vector3.new(-341.5,133.3,-345.5)end
        return nodes[id]
    end
    function D.connect(graph)
        for label,e in pairs(edges)do
            if graph[e.a]and graph[e.b]and not graph[e.a][e.b]then
                graph[e.a][e.b]={label=label,shopFlight=true}
            end
        end
    end
    function D.launch(label)return edges[label]~=nil end
    local function params()
        local roots={}
        for _,name in ipairs({"Map","Decorations","Platforms","Terrain","Paths","Gates","Invisible Walls","Shops"})do
            local folder=world:FindFirstChild(name)
            if folder then table.insert(roots,folder)end
        end
        for _,part in ipairs(world:GetChildren())do
            if part:IsA("BasePart")and part.CanCollide or part:IsA("Model")and not part:FindFirstChildOfClass("Humanoid")then table.insert(roots,part)end
        end
        local filter=RaycastParams.new()
        filter.FilterType=Enum.RaycastFilterType.Include
        filter.FilterDescendantsInstances=roots
        filter.RespectCanCollide=true
        return filter
    end
    local offsets={Vector3.zero,Vector3.new(1.25,0,0),Vector3.new(-1.25,0,0),Vector3.new(0,0,1.25),Vector3.new(0,0,-1.25)}
    local function support(point,filter)
        local first,platform
        for _,offset in ipairs(offsets)do
            local hit=world:Raycast(point+offset+Vector3.new(0,3,0),Vector3.new(0,-12,0),filter)
            if not hit or not hit.Instance or not hit.Instance.CanCollide or hit.Normal.Y<.65
                or math.abs(hit.Position.Y+3-point.Y)>3.5 or first and math.abs(hit.Position.Y-first.Y)>2 then return nil end
            first=first or hit.Position
            platform=platform or hit.Instance
        end
        return first+Vector3.new(0,3,0),platform
    end
    local function available(e)
        if e.a==3173 then return H.starAvailable and H.starAvailable()==true end
        return H.diamondAvailable()==true
    end
    local function endpoints(e,filter)
        if not available(e)then return nil end
        local start=support(D.position(e.a),filter)
        local goal=support(D.position(e.b),filter)
        if not start or not goal then return nil end
        if e.a==3173 then
            local up=Vector3.new(0,7,0)
            for _,offset in ipairs(offsets)do
                local p=start+offset
                if world:Raycast(p,up,filter)or world:Raycast(p+up,goal-start-up,filter)then return nil end
            end
        end
        return start,goal
    end
    function D.admit(label,entering,startNode,starGoal)
        local e=edges[label]
        if not e then return false end
        if label=="StarHallGlide"then
            if not starGoal or entering then return false end
        elseif e.b>e.a then
            if not entering then return false end
        elseif entering or startNode<3405 or startNode>3409 then return false end
        return endpoints(e,params())~=nil
    end
    local function flight(label,e,requested)
        local star=label=="StarHallGlide"
        local destination=star and "Star Hall" or "Diamond"
        local filter=params()
        local launch,goal=endpoints(e,filter)
        assert(launch and (requested-D.position(e.b)).Magnitude<.1,destination.." crossing unavailable")
        local character,root,h=H.character(),H.root(),H.humanoid()
        local registry=H.ownership or type(getgenv)=="function"and getgenv().FeatherNativeWalkOwnership
        local owner=registry and registry.Owner
        local function owns()
            return H.character()==character and H.root()==root and (not registry or registry.Owner==owner)
        end
        local function active()
            return hasNativeGlider(character)or root:FindFirstChild("SteeringVelocity")~=nil
        end
        local function ground()return h.FloorMaterial~=Enum.Material.Air end
        local function flat()
            local d=goal-root.Position
            return Vector3.new(d.X,0,d.Z)
        end
        local status=report()
        local state={Label=label,Phase="aligning"}
        if star then status.StarHallFlight=state else status.DiamondFlight=state end
        local started=H.clock()
        local function check()
            assert(owns()and not(owner and owner.Cancelled)and h.Health>0,destination.." walk superseded")
            H.check()
            assert(H.clock()-started<15,destination.." flight not confirmed: "..state.Phase)
        end
        local function close()
            if state.OpenSent and not state.CloseSent and owns()and active()and not ground()then
                state.CloseSent=true;state.Phase="closing"
                H.glideInput()
            end
        end
        local function run()
            check()
            assert(ground()and h.AutoRotate and not active(),destination.." launch requires ground")
            H.gate(root.Position,goal,label)
            local function aligned()
                check()
                local d,facing=flat(),root.CFrame.LookVector
                assert(ground()and (root.Position-launch).Magnitude<=5,"Left "..destination.." launch before takeoff")
                return facing.X*d.X+facing.Z*d.Z>=.98*d.Magnitude
            end
            if label=="Diamond3"and not aligned()then
                -- Turn on the broad part of this curved island. A distant
                -- MoveTo during alignment can carry a slow frame past its lip.
                local function onIsland(point)
                    local standing,part=support(point,filter)
                    local _,expected=support(launch,filter)
                    assert(standing and part==expected,"Diamond turn lost island support")
                end
                -- Give AutoRotate a straight run after reversing direction.
                -- Both endpoints and the whole run stay inside the surveyed rim.
                local turn=Vector3.new(-341.5,133.3,-340.9)
                local aim=Vector3.new(-341.25,133.3,-347.75)
                onIsland(root.Position)
                for i=0,4 do onIsland(turn+(aim-turn)*(i/4))end
                H.gate(root.Position,turn,label);H.gate(turn,aim,label)
                if (root.Position-turn).Magnitude>1.15 then
                    h:MoveTo(turn)
                    repeat
                        H.wait();check()
                        assert(ground()and not active(),"Left Diamond island during turn")
                        onIsland(root.Position)
                    until (root.Position-turn).Magnitude<=1.15
                end
                h:MoveTo(aim)
                local previous=root.Position
                local still=0
                while true do
                    H.wait();check()
                    assert(ground()and not active(),"Left Diamond island during alignment")
                    onIsland(root.Position)
                    local remaining=(root.Position-aim).Magnitude
                    if remaining<=4 and aligned()then break end
                    -- MoveTo stops within its arrival radius. A stationary
                    -- character cannot finish turning by continuing to wait.
                    still=(root.Position-previous).Magnitude<.05 and still+1 or 0
                    assert(still<2 or remaining>1.25,"Diamond alignment stopped short of native heading")
                    previous=root.Position
                end
            elseif label~="Diamond3"then
                h:MoveTo(goal)
                while not aligned()do H.wait()end
            end
            assert(not active()and support(root.Position,filter)and available(e),destination.." launch support or access changed")
            local heading=flat()
            if label=="Diamond3"then h:MoveTo(goal)end
            state.Phase="jumping";H.jump()
            repeat H.wait();check()until not ground()
            state.Airborne=true
            while not ground()and (h:GetState()~=Enum.HumanoidStateType.Freefall or root.AssemblyLinearVelocity.Y>0)do
                H.wait();check()
            end
            assert(not ground()and not active(),destination.." jump ended before opening")
            local lastFrame=H.clock()
            state.OpenSent=true;state.Phase="opening";H.glideInput()
            while not ground()do
                check()
                local now=H.clock()
                local frame=math.clamp(now-lastFrame,1/120,.1)
                lastFrame=now
                local d=flat()
                if hasNativeGlider(character)and root:FindFirstChild("SteeringVelocity")then
                    state.Opened=true
                    if not state.CloseSent then
                        state.Phase="gliding"
                        local v=root.AssemblyLinearVelocity
                        local fall=math.max(0,root.Position.Y-goal.Y)
                        local flight=(v.Y+math.sqrt(v.Y*v.Y+2*world.Gravity*fall))/world.Gravity
                        local speed=math.max(0,(v.X*d.X+v.Z*d.Z)/math.max(.1,d.Magnitude))
                        -- Hand back to MoveTo when the remaining descent can
                        -- cover the horizontal gap at native walking speed.
                        if d.X*heading.X+d.Z*heading.Z<=0 or d.Magnitude<=math.max(2,math.min(speed,h.WalkSpeed)*flight+speed*frame)then
                            state.CloseDistance=d.Magnitude
                            close()
                        end
                    end
                end
                h:MoveTo(goal)
                H.wait()
            end
            assert(state.Opened and state.CloseSent,destination.." glide not confirmed")
            while active()or not ground()do check();H.wait()end
            check()
            state.LandingDistance=flat().Magnitude
            -- A native glide can carry through the edge waypoint into the
            -- middle of the same island. Verify the actual platform, then
            -- walk to the next launch or the shop centre on the ground.
            local standing,actualPart=support(root.Position,filter)
            local expected,platform=support(goal,filter)
            assert(standing and expected and actualPart==platform
                and math.abs(root.Position.Y-goal.Y)<=3,destination.." landing missed")
            state.PlatformConfirmed=true
            state.Phase="landed";state.Landed=true
            if not star then status.DiamondCrossings=(status.DiamondCrossings or 0)+1 end
        end
        local ok,why=pcall(run)
        if not ok then
            local stopped=H.clock()
            while owns()and (active()or not ground())and H.clock()-stopped<8 do
                close();H.wait()
            end
            if owns()and (active()or not ground())then status.CleanupError=destination.." glider close or landing unconfirmed"end
            error(why,0)
        end
    end
    for label,e in pairs(edges)do handlers[label]=function(target)return flight(label,e,target)end end
    return D
end
