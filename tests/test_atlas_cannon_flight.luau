return function(create)
    local passed=0
    local function check(v,m)assert(v,m);passed+=1 end
    local function trial(neverLaunch,noGlider)
        local now,fires,jumps,firstJump=0,0,0,nil
        local pos=Vector3.zero;local glider,landed,moved=false,false,false
        local character={};local h={WalkSpeed=20}
        function h:Move(v)if v.Magnitude>0 then moved=true end end
        function h:MoveTo()end
        local fly=create({character=function()return character end,root=function()return {Position=pos}end,
            humanoid=function()return h end,canGlide=function()return not noGlider end,fire=function()fires+=1 end,check=function()end,
            clock=function()return now end,airborne=function()return not neverLaunch and now>=3 and not landed end,
            gliding=function()return glider end,jump=function()
                jumps+=1;firstJump=firstJump or now;check(moved,"Forward movement is set before opening the glider")
                if glider then glider=false;landed=true;pos=Vector3.new(pos.X,0,0)else glider=true end
            end,
            wait=function()
                now+=.1
                if not neverLaunch and now>=3 and pos.X==0 then pos=Vector3.new(9,15,0)end
                if glider then pos=pos+Vector3.new(2,0,0)end
            end})
        local ok=pcall(fly,Vector3.new(20,0,0))
        return ok,fires,firstJump,jumps
    end
    local ok,fires,first,jumps=trial(false)
    check(ok and fires==1,"One native launch reaches and proves the walking waypoint")
    check(first>=3.95,"Flight timing starts at observed takeoff, not the earlier activation request")
    check(jumps==2,"An open glider is not toggled closed by a blind second opening input")
    local failed,count=trial(true)
    check(not failed and count==1,"An unobserved cannon launch fails without another activation")
    local missing,sent=trial(false,true)
    check(not missing and sent==0,"Missing equipped Glider prevents the cannon dispatch")
    return {passed=passed}
end
