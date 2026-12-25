-- Jump/glide only along an already admitted, clear ordinary walking segment.
-- Uses the game's existing jump controller; never creates forces or changes movement stats.
return function(H)
    local world=H.world
    local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Include;params.RespectCanCollide=true
    local roots={};for _,name in ipairs({'Map','Decorations','Gates','Toys','Shops','HivePlatforms','Platforms','Terrain','Leaderboards'})do
        local root=world:FindFirstChild(name);if root then roots[#roots+1]=root end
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
    return function(target,report)
        if H.canGlide()~=true then return nil end
        local character,h,root=H.character(),H.humanoid(),H.root()
        if h.FloorMaterial==Enum.Material.Air or not h.AutoRotate or character:FindFirstChild('Glider')then return nil end
        local from=root.Position;local to=target+Vector3.new(0,3,0);local delta=to-from
        local flat=Vector3.new(delta.X,0,delta.Z)
        if flat.Magnitude<24 or flat.Magnitude>45 or math.abs(delta.Y)>3 then return nil end
        if not H.clear(from,to)then return nil end
        local height=h.UseJumpPower==false and h.JumpHeight or h.JumpPower*h.JumpPower/(2*world.Gravity)
        if height<4 or height>30 then return nil end
        -- Reserve head/body clearance for the real jump arc and the full glider approach.
        local lift=Vector3.new(0,height+5,0)
        for _,point in ipairs({from,from+delta*.5,to})do
            if world:Raycast(point,lift,params)then return nil end
        end
        local side=Vector3.new(-flat.Z,0,flat.X)*(2/flat.Magnitude)
        for _,offset in ipairs({Vector3.zero,side,side*-1})do
            if world:Raycast(from+lift+offset,delta,params)then return nil end
        end
        local press=request(character);if not press then return nil end
        local started=H.clock();local lastInput=started;local freefallSince;local sent,closed,observed=false,false,false
        local function gliding()return character:FindFirstChild('Glider')~=nil end
        local function close()
            if sent and not closed and gliding()and H.character()==character and H.clock()-lastInput>=.16 then
                closed=true;press();report.GliderState='closing';report.GlideClosings=(report.GlideClosings or 0)+1
            end
        end
        -- Set forward direction first. The ground request primes the native double-jump counter.
        h:Move(flat*(1/flat.Magnitude),false);h:MoveTo(target)
        local accepted,why=pcall(press)
        if not accepted then report.GliderUnavailable=tostring(why);return nil end
        h.Jump=true;report.InputMethod='Native jump controller'
        report.GliderState='jumping';report.GlideJumps=(report.GlideJumps or 0)+1
        return {
            finish=function()
                if sent and not closed and gliding()then
                    local remaining=.16-(H.clock()-lastInput)
                    if remaining>0 then task.wait(remaining)end
                    close()
                end
            end,
            tick=function()
                if H.character()~=character then return end
                local p=H.root().Position;local d=Vector3.new(target.X-p.X,0,target.Z-p.Z)
                if sent and not closed and gliding()then
                    if not observed then observed=true;report.GlideOpenings=(report.GlideOpenings or 0)+1 end
                    report.Method='Walk + Glider';report.GliderState='gliding'
                    -- Native Glider speed is 70; close before a turn/interaction to avoid overshoot.
                    if d.Magnitude<=15 then close()end
                end
                if h:GetState()==Enum.HumanoidStateType.Freefall then freefallSince=freefallSince or H.clock()else freefallSince=nil end
                if not sent and freefallSince and H.clock()-freefallSince>=.22 and H.clock()-started<2
                    and H.root().AssemblyLinearVelocity.Y<=0
                    and d.Magnitude>15 then
                    sent=true;lastInput=H.clock();press();report.GliderState='opening'
                end
            end,
        }
    end
end
