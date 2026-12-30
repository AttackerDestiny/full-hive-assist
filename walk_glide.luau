-- Jump/glide only along an already admitted, clear ordinary walking segment.
-- Uses the game's existing jump controller; never creates forces or changes movement stats.
return function(H)
    local world=H.world
    local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Include;params.RespectCanCollide=true
    local roots={};for _,name in ipairs({'Map','Decorations','Gates','Toys','Shops','HivePlatforms','Platforms','Paths','Terrain','Leaderboards','Invisible Walls','Badge Guild','RoboBearBooth'})do
        local root=world:FindFirstChild(name);if root then roots[#roots+1]=root end
    end
    for _,part in ipairs(type(world.GetChildren)=="function"and world:GetChildren()or{})do
        if part:IsA("BasePart")and part.CanCollide or part:IsA("Model")and not part:FindFirstChildOfClass("Humanoid")then roots[#roots+1]=part end
    end
    params.FilterDescendantsInstances=roots
    local boundScript,boundCharacter,input
    local function request(character)
        if H.request then return H.request end
        local script=H.player.PlayerScripts:FindFirstChild('Controls')
        if script~=boundScript or character~=boundCharacter then
            boundScript,boundCharacter,input=script,character,nil
            local ok,value=pcall(function()return getsenv(script).onJumpRequest end)
            if ok and type(value)=='function'then input=value end
        end
        return input
    end
    return function(target,report,isCurrent)
        if H.canGlide()~=true then return nil end
        local character,h,root=H.character(),H.humanoid(),H.root()
        local function gliding()
            if H.hasNativeGlider then return H.hasNativeGlider(character)end
            return character:FindFirstChild('Glider')~=nil
        end
        if h.FloorMaterial==Enum.Material.Air or not h.AutoRotate or gliding()then return nil end
        if H.hasNativeGlider and (not h.FloorMaterial or root:FindFirstChild('SteeringVelocity'))then return nil end
        local from=root.Position;local to=target;local delta=to-from
        local flat=Vector3.new(delta.X,0,delta.Z)
        if flat.Magnitude<20 or flat.Magnitude>90 or math.abs(delta.Y)>3 then return nil end
        if not H.clear(from,to)then return nil end
        local height=h.UseJumpPower==false and h.JumpHeight or h.JumpPower*h.JumpPower/(2*world.Gravity)
        if height<4 or height>30 then return nil end
        -- Reserve head/body clearance for the real jump arc and the full glider approach.
        local lift=Vector3.new(0,height+5,0)
        for _,point in ipairs({from,from+delta*.5,to})do
            if world:Raycast(point,lift,params)then return nil end
        end
        local side=Vector3.new(-flat.Z,0,flat.X)*(2/flat.Magnitude)
        -- Check the entire jump/glide body corridor, not just ground and apex.
        for y=0,height+5,2.5 do
            for _,offset in ipairs({Vector3.zero,side,side*-1})do
                if world:Raycast(from+Vector3.new(0,y,0)+offset,delta,params)then return nil end
            end
        end
        local press=request(character);if not press then return nil end
        local started=H.clock();local lastInput=started;local freefallSince;local sent,closed,observed=false,false,false
        local airborne=false;local finishing=false;local handedBack=false;local aligning=false
        local lastTick=H.clock();local lastDirection=flat
        local function owns()return H.character()==character and(not isCurrent or isCurrent())end
        local function active()return gliding()or H.root():FindFirstChild('SteeringVelocity')~=nil end
        local function close()
            if sent and not closed and active()and owns()and H.clock()-lastInput>=.16 then
                closed=true;press();report.GliderState='closing';report.GlideClosings=(report.GlideClosings or 0)+1
            end
        end
        local function takeoff()
            local p=H.root().Position;local d=Vector3.new(target.X-p.X,0,target.Z-p.Z)
            -- Every flight starts from actual ground, never an air-jump or movement force.
            h:Move(d*(1/d.Magnitude),false);h:MoveTo(target)
            local facing=H.root().CFrame.LookVector
            local alignment=(facing.X*d.X+facing.Z*d.Z)/math.max(d.Magnitude,.1)
            if alignment<.98 then
                aligning=true;started=H.clock();report.GliderState='aligning';return true
            end
            aligning=false
            local accepted,why=pcall(press)
            if not accepted then report.GliderUnavailable=tostring(why);return false end
            h.Jump=true;report.InputMethod='Native jump controller'
            started=H.clock();lastInput=started;freefallSince=nil
            sent,closed,observed,airborne,handedBack=false,false,false,false,false
            report.GliderState='jumping';report.GlideJumps=(report.GlideJumps or 0)+1
            return true
        end
        if not takeoff()then return nil end
        return {
            finish=function()
                finishing=true
                if not owns()then return end
                if sent and not closed and active()then
                    local remaining=.16-(H.clock()-lastInput)
                    if remaining>0 then task.wait(remaining)end
                    close()
                end
                -- A toggle request is not proof of closing. Keep route ownership until
                -- the native controller, replicated model and landing agree.
                local deadline=H.clock()+5
                while owns()and(active()or h.FloorMaterial==Enum.Material.Air)do
                    assert(H.clock()<deadline,'Native glider close or landing not confirmed')
                    -- Native opening can replicate after finish started.
                    if sent and not closed and active()then
                        if not observed then observed=true;report.GlideOpenings=(report.GlideOpenings or 0)+1 end
                        close()
                    end
                    h:MoveTo(target)
                    if H.wait then H.wait()else task.wait()end
                end
                if not owns()then return end
                h:MoveTo(target)
                report.GliderState='closed';report.GlideLandingConfirmed=true
            end,
            tick=function()
                if not owns()then return end
                local p=H.root().Position;local d=Vector3.new(target.X-p.X,0,target.Z-p.Z)
                if aligning then
                    h:MoveTo(target)
                    if d.Magnitude<20 then aligning=false;report.GliderState='walking';h:MoveTo(target);return true end
                    local facing=H.root().CFrame.LookVector
                    if (facing.X*d.X+facing.Z*d.Z)/math.max(d.Magnitude,.1)>=.98 then takeoff()
                    else assert(H.clock()-started<2,'Native heading did not align for glide')end
                    return
                end
                local now=H.clock();local sample=math.clamp(now-lastTick,0,.5);lastTick=now
                local crossed=(d.X*lastDirection.X+d.Z*lastDirection.Z)<=0;lastDirection=d
                if sent and not closed and active()then
                    if not observed then observed=true;report.GlideOpenings=(report.GlideOpenings or 0)+1 end
                    report.Method='Walk + Glider';report.GliderState='gliding'
                    -- Native Glider speed is 70; close before a turn/interaction to avoid overshoot.
                    if crossed or d.Magnitude<=math.max(8,70*(sample+.12))then close()end
                end
                if h.FloorMaterial==Enum.Material.Air then airborne=true end
                if not finishing and airborne and h.FloorMaterial~=Enum.Material.Air and not active()and h.Jump~=true and not handedBack then
                    handedBack=true
                    if d.Magnitude>=math.max(26,h.WalkSpeed*math.sqrt(2*height/world.Gravity)+12)then takeoff()
                    else report.GliderState='walking';h:MoveTo(target);report.GlideWalkHandoffs=(report.GlideWalkHandoffs or 0)+1 end
                    return true
                end
                if h:GetState()==Enum.HumanoidStateType.Freefall then freefallSince=freefallSince or H.clock()else freefallSince=nil end
                if not sent and freefallSince and H.clock()-freefallSince>=.22 and H.clock()-started<2
                    and H.root().AssemblyLinearVelocity.Y<=0
                    and d.Magnitude>8 then
                    sent=true;lastInput=H.clock();press();report.GliderState='opening'
                end
            end,
        }
    end
end

