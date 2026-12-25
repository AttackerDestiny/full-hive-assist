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
        local rejected={Edges={},Starts={}};local current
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
                for n=index+1,math.min(#path,index+4)do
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
            if label~=""and label~="Jump"and label~="Jump1"then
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
            if label=="Jump"or label=="Jump1"then
                local landed=H.clock()
                while H.clock()-landed<4 do
                    check()
                    local state=h:GetState()
                    if not h.Jump and state~=Enum.HumanoidStateType.Freefall
                        and state~=Enum.HumanoidStateType.Landed and not character:FindFirstChild("Glider")then break end
                    H.wait()
                end
                if flatDistance(w.Position)>4 or math.abs(H.root().Position.Y-w.Position.Y)>2 then b.jump()end
                begin=H.clock();progress=begin
            end
            local commanded=H.clock();local stepJumps=0;local lastJump=commanded-1
            local stallLimit=math.clamp(40/math.max(h.WalkSpeed,1),1.5,2.5)
            h:MoveTo(w.Position)
            while flatDistance(w.Position)>(w.Steps and 2 or 4)or math.abs(H.root().Position.Y-w.Position.Y)>6 do
                check();assert(H.character()==character and h.Health>0,"Character changed during walking")
                assert(H.clock()-begin<limit and H.clock()-started<180,"Walking waypoint timed out")
                local now=H.root().Position
                local remaining=(now-w.Position).Magnitude
                if remaining<best-0.25 then best=remaining;progress=H.clock()end
                -- Retry an ordinary step jump at the obstacle, rather than jumping too early.
                local rise=w.Position.Y-now.Y
                if H.clock()-progress>0.45 and H.clock()-lastJump>1 and stepJumps<3
                    and flatDistance(w.Position)<18 and rise>0.5 and (rise<=5 or w.Steps)
                    and h.FloorMaterial~=Enum.Material.Air then
                    b.jump();stepJumps+=1;lastJump=H.clock()
                end
                assert(H.clock()-progress<stallLimit,"Walking waypoint blocked")
                H.wait()
                check()
                if H.clock()-commanded>=2 then h:MoveTo(w.Position);commanded=H.clock()end
            end
        end
        assert((H.root().Position-target).Magnitude<=7,"Walking destination not reached")
        end
        for attempt=1,3 do
            report.RouteAttempt=attempt
            local ok,why=pcall(follow)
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
            report.ReplannedAfter=tostring(why)
        end
    end
end
