-- One native Red Cannon launch. MoveTo remains the only flight controller.
return function(H,report)
    return function(target)
        local movement=report and report()
        local state={Phase="admitting",Samples={}}
        local lastSample=-math.huge
        local function observe()
            if H.clock()-lastSample<.25 then return end
            lastSample=H.clock()
            if #state.Samples>=160 then return end
            local r=H.root()
            state.Samples[#state.Samples+1]={At=lastSample,Position=tostring(r.Position),Airborne=H.airborne(),Gliding=H.gliding(),
                Velocity=r.AssemblyLinearVelocity and tostring(r.AssemblyLinearVelocity),Heading=r.CFrame and tostring(r.CFrame.LookVector)}
        end
        if movement then movement.StarCannon=state end
        assert(H.cannonAvailable()==true,"Star Hall cannon requirements are not met")
        assert(type(H.flightClear)=="function","Star Hall flight clearance reader unavailable")
        local stats=H.glideStats()
        local speed,fall=stats and stats.Speed,stats and stats.Float
        assert(type(speed)=="number"and speed>0 and speed<math.huge
            and type(fall)=="number"and fall<0 and fall>-math.huge,"Native Glider flight statistics unavailable")
        local character=H.character()
        local origin=H.root().Position
        assert(not H.gliding(),"Cannon approach still has an open glider")
        H.fireCannon()
        state.Phase="launching";state.Activations=1
        local deadline=H.clock()+8
        while not H.airborne()or(H.root().Position-origin).Magnitude<8 do
            H.check();assert(H.character()==character,"Character changed during cannon launch")
            assert(H.clock()<deadline,"Red Cannon launch was not observed; not firing again")
            H.wait()
        end
        state.Phase="ascending"
        H.humanoid():MoveTo(target)
        deadline=H.clock()+8
        while true do
            H.check();observe()
            assert(H.character()==character and H.airborne(),"Star Hall cannon ascent ended before a reachable glide")
            local p=H.root().Position
            local horizontal=Vector3.new(target.X-p.X,0,target.Z-p.Z).Magnitude
            local projected=p.Y+fall*(horizontal/speed)
            if projected>=target.Y+8 and H.flightClear(p,Vector3.new(target.X,projected,target.Z))then
                state.OpenPosition=tostring(p);state.ProjectedArrivalY=projected
                state.NativeSpeed=speed;state.NativeFloat=fall
                break
            end
            assert(H.clock()<deadline,"Star Hall cannon never reached sufficient glide height")
            H.humanoid():MoveTo(target);H.wait()
        end
        H.humanoid():MoveTo(target)
        H.openCannonGlider()
        state.Phase="opening"
        deadline=H.clock()+2
        while not H.gliding()do
            H.check();assert(H.airborne()and H.clock()<deadline,"Star Hall glider did not open")
            H.wait()
        end
        deadline=H.clock()+35
        state.Phase="gliding"
        local function distance()
            local p=H.root().Position
            return Vector3.new(target.X-p.X,0,target.Z-p.Z).Magnitude
        end
        local function groundedTarget()
            local p=H.root().Position
            -- Graph coordinates are floor-adjacent, not root heights. Require
            -- body clearance and continuous floor support for the roof handoff.
            local standing=Vector3.new(target.X,p.Y,target.Z)
            assert(math.abs(p.Y-target.Y)<=6 and (p-standing).Magnitude<=45 and H.clear(p,standing),
                "Star Hall grounded landing has no clear walking connection")
            return standing
        end
        while distance()>6 do
            observe()
            H.check();assert(H.character()==character,"Character changed during Star Hall flight")
            if not H.airborne()then
                groundedTarget()
                break
            end
            assert(H.clock()<deadline,"Star Hall flight did not reach its landing")
            H.humanoid():MoveTo(target);H.wait()
        end
        if H.gliding()then H.glideInput()end
        state.Phase="landing"
        deadline=H.clock()+8
        while H.airborne()or H.gliding()do
            H.check();assert(H.clock()<deadline,"Star Hall landing or glider closure unconfirmed")
            H.humanoid():MoveTo(target);H.wait()
        end
        if (H.root().Position-target).Magnitude>5 then
            local standing=groundedTarget()
            state.WalkLandingTarget=tostring(standing)
            H.gate(H.root().Position,standing,"Walk")
            deadline=H.clock()+5;H.humanoid():MoveTo(standing)
            while (H.root().Position-standing).Magnitude>5 or H.airborne()do
                H.check();assert(H.character()==character and H.clock()<deadline,"Star Hall landing walk did not finish")
                assert(not H.gliding(),"Star Hall walking handoff reopened its glider")
                if H.airborne()then state.WalkAirborneObserved=true end
                H.wait()
            end
        end
        assert(not H.airborne()and not H.gliding(),"Star Hall final grounded closure unconfirmed")
        state.Phase="landed";state.Grounded=true;state.GliderClosed=true
    end
end
