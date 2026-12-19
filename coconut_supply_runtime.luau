-- Atlas-source farm/collection and fixed90 walk-speed loop, scoped to one job.
return function(H)
    local field,tracked,collectTool,character,humanoid,originalSpeed,lastWalk,nextDig,nextMove
    local tokenIcons
    local function inside(position)
        if not field or not field.Parent then return false end
        local p=field.CFrame:PointToObjectSpace(position)
        return math.abs(p.X)<=field.Size.X/2 and math.abs(p.Z)<=field.Size.Z/2 and math.abs(p.Y)<25
    end
    local function alive()
        return character==H.player.Character and humanoid.Parent==character and humanoid.Health>0
    end
    local function walk(speed)
        if not alive()then H.characterLost()end
        -- Atlas Enable Walk Speed with Dynamic Walk Speed off: raise every0.1s.
        if not lastWalk or H.clock()-lastWalk>=0.1 then
            lastWalk=H.clock()
            if humanoid.WalkSpeed<speed then humanoid.WalkSpeed=speed end
        end
    end
    local function sprout()
        local folder=workspace:FindFirstChild("Sprouts")
        if not field then field=workspace.FlowerZones:FindFirstChild("Coconut Field")end
        for _,part in ipairs(folder and folder:GetChildren()or{})do
            if part.Name=="Sprout"and part:IsA("BasePart")and inside(part.Position)then return part end
        end
    end
    local function token(need)
        local best,bestPriority,bestDistance
        if tracked.Refresh then tracked.Refresh()end
        for item in pairs(tracked.tokens)do
            local virtual=type(item)=="table"and item.Name==true
            if virtual or typeof(item)=="Instance"and item:IsA("BasePart")and item.Parent then
                local decal=not virtual and item:FindFirstChild("FrontDecal")
                local icon=tostring(virtual and item.Icon or decal and decal.Texture or ""):match("%d+")
                local priority=icon==tokenIcons.TropicalDrink and need.tropicalMissing>0 and 1
                    or icon==tokenIcons.Coconut and need.held.Coconut<500 and 2
                if priority and inside(item.Position)then
                    local distance=(H.root().Position-item.Position).Magnitude
                    if not best or priority<bestPriority or priority==bestPriority and distance<bestDistance then
                        best,bestPriority,bestDistance=item,priority,distance
                    end
                end
            end
        end
        return best
    end
    local function collect(item)
        local root=H.root()
        local delta=root.Position-item.Position
        local distance=Vector3.new(delta.X,0,delta.Z).Magnitude
        humanoid:MoveTo(item.Position)
        local start=H.clock()
        local deadline=start+1+distance/humanoid.WalkSpeed
        repeat
            H.wait();H.check();walk(90)
            if H.disabled()or H.allowed(H.cached())~=true then return end
            if not(type(item)=="table"and item.Name==true or item.Parent)then return end
            delta=H.root().Position-item.Position
            distance=Vector3.new(delta.X,0,delta.Z).Magnitude
        until distance<4 or H.clock()>deadline or H.clock()-start>4 or delta.Magnitude>200
        -- Atlas drops this target after the same arrival/deadline test; it is not a spend receipt.
        tracked.tokenlink[item]=nil;tracked.tokens[item]=nil
    end
    local function farm()
        if H.clock()>=(nextDig or 0)then
            H.collect(collectTool);nextDig=H.clock()+0.1
        end
        if H.clock()<(nextMove or 0)then return end
        local x=math.max(1,field.Size.X/2-5)
        local z=math.max(1,field.Size.Z/2-5)
        local position=field.CFrame:PointToWorldSpace(Vector3.new((math.random()*2-1)*x,0,(math.random()*2-1)*z))
        position=Vector3.new(position.X,H.root().Position.Y,position.Z)
        local distance=(position-H.root().Position).Magnitude
        nextMove=H.clock()+math.max(0.2,math.min(1,distance/humanoid.WalkSpeed))
        if distance>5 then humanoid:MoveTo(position)end
    end
    return H.module.new({env=H.env,report=H.report,owner=H.player.UserId,job=game.JobId,
        clock=H.clock,wait=H.wait,check=H.check,disabled=H.disabled,pending=H.pending,
        refresh=H.refresh,spec=H.spec,allowed=H.allowed,acquire=H.acquire,release=H.release,
        day=function()local t=game.Lighting.ClockTime;return t>5 and t<19 end,
        prepare=function()
            field=workspace.FlowerZones:FindFirstChild("Coconut Field")
            if not field or not field:IsA("BasePart")then return false,"Coconut Field unavailable"end
            local ok,value=pcall(H.tracker)
            if not ok or type(value)~="table"or type(value.tokens)~="table"or type(value.tokenlink)~="table"then
                return false,"Atlas token data unavailable"
            end
            tracked=value
            collectTool=H.load(game.ReplicatedStorage.Collectors.LocalCollect).Run
            if type(collectTool)~="function"then return false,"Native collector unavailable"end
            tokenIcons={}
            for _,name in ipairs({"TropicalDrink","Coconut"})do
                tokenIcons[name]=tostring(H.eggTypes.Get(name).Icon):match("%d+")
                if not tokenIcons[name]then return false,"Token icon unavailable: "..name end
            end
            return true
        end,
        sprout=sprout,token=token,collect=collect,farm=farm,
        move=function()H.move(field)end,land=H.land,
        speed=function()
            character=H.player.Character;humanoid=character and character:FindFirstChildOfClass("Humanoid")
            assert(humanoid and humanoid.Health>0,"Coconut farming humanoid unavailable")
            originalSpeed=humanoid.WalkSpeed;lastWalk=nil;nextDig=nil;nextMove=nil
            walk(90)
            return function()
                if humanoid.Parent==character then
                    local root=character:FindFirstChild("HumanoidRootPart")
                    if root then humanoid:MoveTo(root.Position)end
                    -- Restore only our fixed90 override; retain changes made by another owner.
                    if humanoid.WalkSpeed==90 then humanoid.WalkSpeed=originalSpeed end
                end
            end
        end,
        walk=walk,canPlant=H.canPlant,plant=H.plant,
    })
end
