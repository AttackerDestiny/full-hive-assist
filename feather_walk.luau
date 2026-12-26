-- Atlas graph routing, with bounded Feather arrival and cancellation handling.
return function(H,createPath)
    local cached
    local function binding()
        if cached and H.alive(cached.cfg)then return cached end
        local maintained=H.nativeBinding and H.nativeBinding()
        if maintained then
            assert(maintained.cfg and type(maintained.find)=="function"and type(maintained.handlers)=="table"
                and type(maintained.jump)=="function"and H.alive(maintained.cfg),"Invalid native walking maintenance binding")
            cached=maintained;return cached
        end
        local matches={}
        for _,f in ipairs(H.functions())do
            if H.name(f)=="travelTo"then
                local cfg,find,handlers,jump
                for _,v in pairs(H.values(f))do
                    if type(v)=="function"then
                        local name=H.name(v)
                        if name=="findPath"then find=v elseif name=="disableJumpRequests"then jump=v end
                    elseif type(v)=="table"then
                        if type(rawget(v,"vars"))=="table"and type(rawget(v,"autofarm"))=="table"then cfg=v end
                        if type(rawget(v,"MultiJump"))=="function"and type(rawget(v,"Drop"))=="function"then handlers=v end
                    end
                end
                if cfg and find and handlers and jump and H.alive(cfg)then
                    if createPath then
                        local nodes,links
                        for _,v in pairs(H.values(find))do
                            if type(v)=="table"then
                                if typeof(v[1])=="Vector3"then nodes=v
                                elseif type(v[1])=="table"then links=v end
                            end
                        end
                        assert(nodes and links,"Atlas waypoint data unavailable")
                        find=createPath(nodes,links,cfg,H.closedGates,H.capabilities)
                    end
                    matches[#matches+1]={cfg=cfg,find=find,handlers=handlers,jump=jump}
                end
            end
        end
        assert(#matches==1,"Atlas walking graph unavailable or ambiguous")
        cached=matches[1];return cached
    end
    return function(target,report)
        local b=binding()
        local rejected={Edges={},Starts={}};local current;local glide
        local function follow()
        local path=b.find(H.root().Position,target,false,nil,nil,rejected)
        assert(type(path)=="table"and #path>0,"No accessible Atlas walking route")
        -- Validate the complete route before moving, then each segment again.
        local from=H.root().Position
        for _,w in ipairs(path)do H.gate(from,w.Position,w.Label);from=w.Position end
        report.Method="Walk";report.Waypoints=#path
        local character=H.character();local started=H.clock()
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
            H.check();assert(H.character()==character,"Character changed during walking")
            assert(H.clock()-started<180,"Walking route timed out")
            H.gate(H.root().Position,w.Position,w.Label)
            report.Waypoint=index;report.Shortcut=w.Label;report.WaypointTarget=tostring(w.Position)
            local label=w.Label or ""
            if label~=""and label~="Jump"and label~="Jump1"and label~="Night"then
                -- Gumdrop entry belongs to Feather's existing durable item workflow.
                assert(type(b.handlers[label])=="function","Atlas shortcut handler unavailable: "..label)
                if label=="Glue Dispenser"then
                    assert((H.root().Position-w.Position).Magnitude<500,"Gummy lair entry requires Feather's entry workflow")
                else
                    local ok,why=pcall(H.call,b.handlers[label],w.Position)
                    if not ok then
                        H.check()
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
                    H.check()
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
            if H.glide and label=="" and not w.Steps then glide=H.glide(w.Position,report)end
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
                H.check();assert(H.character()==character and h.Health>0,"Character changed during walking")
                assert(H.clock()-begin<limit and H.clock()-started<180,"Walking waypoint timed out")
                local now=H.root().Position
                local remaining=(now-w.Position).Magnitude
                if remaining<best-0.25 then best=remaining;progress=H.clock()end
                assert(H.clock()-progress<stallLimit,"Walking waypoint blocked")
                H.wait()
                H.check()
                if glide then glide.tick()end
                if H.clock()-commanded>=2 then h:MoveTo(w.Position);commanded=H.clock()end
            end
            if glide then local finishingGlide=glide;glide=nil;finishingGlide.finish()end
        end
        assert((H.root().Position-target).Magnitude<=7,"Walking destination not reached")
        end
        for attempt=1,3 do
            report.RouteAttempt=attempt
            local ok,why=pcall(follow)
            if glide then local finishingGlide=glide;glide=nil;finishingGlide.finish()end
            if ok then return end
            local blocked=tostring(why):find("Walking waypoint blocked",1,true)
                or tostring(why):find("Walking waypoint timed out",1,true)
            if not blocked or attempt==3 or not current then error(why,0)end
            if current.FromId and current.ToId then
                rejected.Edges[current.FromId]=rejected.Edges[current.FromId]or{}
                rejected.Edges[current.FromId][current.ToId]=true
            elseif current.StartId then rejected.Starts[current.StartId]=true
            else error(why,0)end
            report.BlockedSegments=report.BlockedSegments or{}
            report.BlockedSegments[#report.BlockedSegments+1]={FromId=current.FromId,ToId=current.ToId,StartId=current.StartId,
                Target=tostring(current.Position),Position=tostring(H.root().Position),Reason=tostring(why)}
            report.ReplannedAfter=tostring(why)
        end
    end
end
