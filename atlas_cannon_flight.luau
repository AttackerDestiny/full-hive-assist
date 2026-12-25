-- A single native cannon launch and legitimate glider control, with landing proof.
return function(H)
    return function(target)
        assert(H.canGlide()==true,"An equipped Glider is required for this cannon route")
        local character=H.character()
        local start=H.root().Position
        H.fire()
        local deadline=H.clock()+8
        while not H.airborne()or(H.root().Position-start).Magnitude<8 do
            H.check();assert(H.character()==character,"Character changed during cannon launch")
            assert(H.clock()<deadline,"Cannon launch was not observed")
            H.wait()
        end
        local launch=H.clock()
        while H.clock()-launch<.95 do H.check();H.wait()end
        local humanoid=H.humanoid()
        local function remaining()
            local p=H.root().Position
            return Vector3.new(target.X-p.X,0,target.Z-p.Z)
        end
        local function steer()
            local d=remaining()
            if d.Magnitude>.1 then humanoid:Move(d*(1/d.Magnitude),false)end
            humanoid:MoveTo(target)
        end
        steer();H.wait();H.jump();H.wait()
        if not H.gliding()then H.jump();H.wait()end
        local flightUntil=H.clock()+math.min(45,8+remaining().Magnitude/math.max(humanoid.WalkSpeed,1)*2)
        while remaining().Magnitude>6 and H.airborne()do
            H.check();assert(H.character()==character,"Character changed during cannon flight")
            assert(H.clock()<flightUntil,"Cannon flight did not reach its waypoint")
            steer();H.wait()
        end
        assert(remaining().Magnitude<=8,"Cannon landed outside its walking waypoint")
        if H.gliding()then H.jump()end
        local landingUntil=H.clock()+8
        while H.airborne()do H.check();assert(H.clock()<landingUntil,"Cannon landing not confirmed");H.wait()end
        humanoid:Move(Vector3.zero,false)
        assert((H.root().Position-target).Magnitude<=8,"Cannon landing does not match its walking waypoint")
    end
end
