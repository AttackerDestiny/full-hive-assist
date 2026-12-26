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
