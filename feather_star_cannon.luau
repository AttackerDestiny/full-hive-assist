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
        local launch=H.clock()
        state.Phase="airborne"
        H.humanoid():MoveTo(target)
        while H.clock()-launch<.75 do H.check();observe();H.wait()end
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
        while distance()>6 do
            observe()
            H.check();assert(H.character()==character,"Character changed during Star Hall flight")
            if not H.airborne()then
                assert((H.root().Position-target).Magnitude<=15 and H.clear(H.root().Position,target),
                    "Star Hall grounded landing has no clear walking connection")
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
            assert((H.root().Position-target).Magnitude<=15 and H.clear(H.root().Position,target),
                "Star Hall landing has no clear walking connection")
            H.gate(H.root().Position,target,"Walk")
            deadline=H.clock()+5;H.humanoid():MoveTo(target)
            while (H.root().Position-target).Magnitude>5 do
                H.check();assert(not H.airborne()and H.clock()<deadline,"Star Hall landing walk did not finish")
                H.wait()
            end
        end
        state.Phase="landed";state.Grounded=true;state.GliderClosed=true
    end
end
