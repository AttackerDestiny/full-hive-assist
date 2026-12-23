local env=(type(getgenv)=="function"and getgenv())or _G
local getid=getthreadidentity or getidentity
local setid=setthreadidentity or setidentity
local prior=getid and getid()
if setid then setid(8)end
local preparation
local ok,result=pcall(function()
    local player=game.Players.LocalPlayer
    assert(type(hookfunction)=="function"and type(filtergc)=="function","Native walking maintenance APIs unavailable")
    local function access(f,...)
        local id=getid and getid();if setid then setid(8)end
        local called,a,b=pcall(f,...)
        if setid and id then setid(id)end
        assert(called,a);return a,b
    end
    local function ready()
        assert(not env.FullHivePending and not env.AutoHivePendingRequest and not env.FullHiveUncertain and not env.AutoHiveUncertain
            and not env.FullHiveStarRunning and not env.AutoGiftedStarRunning and not env.FullHiveAtlasOwned,
            "Pending assist work; native walking maintenance deferred")
    end
    local before=env.AtlasNativeWalkPatch
    if not(before and before.State=="installed"and before.Revision==5)then
        assert(not env.FullHiveUncertain and not env.AutoHiveUncertain and not env.FullHiveStarRunning and not env.AutoGiftedStarRunning,
            "Unresolved hive work blocks native maintenance")
        preparation={Owner=player.UserId,Job=game.JobId,BeforeStop=env.FullHiveStop,
            BeforeRunning=env.FullHiveRunning,At=os.time(),State="waiting-safe-stop"}
        env.AtlasNativeWalkPreparation=preparation
        env.FullHiveStop=true
    end
    local deadline=os.clock()+35
    while preparation and env.FullHiveRunning or env.FullHivePending or env.AutoHivePendingRequest or env.FullHiveAtlasOwned do
        assert(os.clock()<deadline,"Assist still owns movement; native patch not dispatched")
        assert(not env.FullHiveUncertain and not env.AutoHiveUncertain,"Uncertainty blocks native patch")
        task.wait(0.2)
    end
    ready()
    local parent=type(gethui)=="function"and gethui()or game:GetService("CoreGui")
    local button,callback
    local roots,seenRoots={parent},{[parent]=true}
    for _,window in ipairs(parent:QueryDescendants("Frame"))do
        local tabs=window.Name=="Window"and window:FindFirstChild("TabButtons")
        local buttons=tabs and tabs:FindFirstChild("ScrollingFrame")
        for _,tab in ipairs(buttons and buttons:GetChildren()or{})do
            if tab:IsA("TextButton")then for _,c in ipairs(getconnections(tab.MouseButton1Click))do
                if type(c.Function)=="function"then for _,v in pairs(debug.getupvalues(c.Function))do
                    if typeof(v)=="Instance"and v:IsA("ScrollingFrame")and not seenRoots[v]then
                        seenRoots[v]=true;roots[#roots+1]=v
                    end
                end end
            end end
        end
    end
    local seenLabels={}
    for _,root in ipairs(roots)do for _,l in ipairs(root:QueryDescendants('TextLabel[Text="Stop Everything"]'))do
        if seenLabels[l]then continue end
        seenLabels[l]=true
        local b=l.Parent
        if b:IsA("TextButton")then for _,c in ipairs(getconnections(b.MouseButton1Click))do if type(c.Function)=="function"then
            local bound=false;local n=0
            for _,v in pairs(debug.getupvalues(c.Function))do if v==b then bound=true elseif type(v)=="boolean"then n+=1 end end
            if bound and n==1 then assert(not button,"Multiple Atlas Stop controls");button=b;callback=c.Function end
        end end end
    end end
    assert(button and callback,"Native Atlas Stop binding unavailable")
    local function paused()
        return access(function()
            assert(button.Parent,"Atlas Stop control replaced")
            local value,n=nil,0
            for _,v in pairs(debug.getupvalues(callback))do if type(v)=="boolean"then value=v;n+=1 end end
            assert(n==1 and button.Text==(value and utf8.char(10003)or""),"Native Stop state disagrees")
            return value
        end)
    end
    local function pause(wanted)
        access(function()
            if paused()~=wanted then callback();task.wait(0.1)end
            assert(paused()==wanted,"Native Stop change was not confirmed")
        end)
    end
    local function binding()
        local owned=env.AtlasNativeWalkPatch
        local target=owned and owned.Owner==player.UserId and owned.Job==game.JobId and (owned.Metadata or owned.Original)
        if target then
            local valid=false
            for _,v in pairs(debug.getupvalues(target))do
                if type(v)=="function"and debug.info(v,"n")=="findPath"then valid=true end
            end
            if not valid then target=nil end
        end
        if not target then
            for _,f in ipairs(filtergc("function",{Constants={"No path found"},IgnoreExecutor=false},false))do
                if debug.info(f,"n")=="travelTo"then
                    local valid,matched=false,not owned
                    for _,v in pairs(debug.getupvalues(f))do
                        if type(v)=="function"and debug.info(v,"n")=="findPath"then valid=true end
                        if owned and v==owned.Config then matched=true end
                    end
                    if valid and matched then assert(not target,"Multiple live native Atlas walkers");target=f end
                end
            end
        end
        assert(target,"Native Atlas walker unavailable")
        local b={Target=target,Anchor=button}
        for _,v in pairs(debug.getupvalues(target))do
            if type(v)=="function"then
                local n=debug.info(v,"n")
                if n=="findPath"then b.find=v elseif n=="getRootPart"then b.root=v elseif n=="getHumanoid"then b.humanoid=v
                elseif n=="disableJumpRequests"then b.jump=v elseif n=="waitForLanding"then b.landing=v end
            elseif type(v)=="table"then
                if type(rawget(v,"vars"))=="table"and type(rawget(v,"autofarm"))=="table"then b.cfg=v
                elseif type(rawget(v,"MultiJump"))=="function"and type(rawget(v,"Drop"))=="function"then b.handlers=v
                elseif typeof(rawget(v,"hive"))=="Instance"then b.state=v end
            end
        end
        assert(b.find,"Native path search unavailable")
        for _,v in pairs(debug.getupvalues(b.find))do if type(v)=="table"then
            if typeof(v[1])=="Vector3"then b.nodes=v elseif type(v[1])=="table"then b.links=v end
        end end
        assert(b.nodes and b.links,"Native path graph unavailable")
        assert(player:FindFirstChild("Honeycomb")and player.Honeycomb.Value==b.state.hive,"Native hive owner mismatch")
        if owned then owned.Metadata=target end
        local C=require(game.ReplicatedStorage.ClientStatCache)
        local S=require(game.ReplicatedStorage.StatReqs)
        b.closed=function()
            return access(function()
                local stats=C:Get();local blocked={}
                for _,g in ipairs(workspace.Gates:GetChildren())do local q=g:FindFirstChild("Requirements")
                    if q then local read,allowed=pcall(function()return S.Check(stats,require(q))end)
                        if not read or allowed~=true then blocked[#blocked+1]=g end
                    end
                end
                return blocked
            end)
        end
        b.gate=function(from,to,label)
            local closed=b.closed()
            if label=="CoconutJump"then for _,g in ipairs(closed)do assert(g.Name~="35 Bee Gate","Access blocked:35 Bee Gate")end end
            local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Include;params.FilterDescendantsInstances=closed
            assert(not workspace:Raycast(from,to-from,params),"Access blocked by game requirement")
        end
        return b
    end
    local installed=installAtlasWalk({env=env,owner=player.UserId,job=game.JobId,ready=ready,binding=binding,
        alive=function(r)return r.Anchor and r.Anchor.Parent~=nil end,
        paused=paused,pause=pause,hook=hookfunction,time=os.time,clock=os.clock,
        wait=function()game:GetService("RunService").Heartbeat:Wait()end,
        character=function()return player.Character end,gravity=function()return workspace.Gravity end,
        navigation=function(options)return game:GetService("PathfindingService"):CreatePath(options)end,
        report=function(r)_G.AtlasWalkReport=r;_G.AtlasWalkRevision=5 end},createAtlasPath,createAtlasFollow,createAtlasNavigation)
    if not installed.TweenCleanupInstalled then
        local b=binding()
        local previous=installed.Implementation
        installed.Implementation=function(...)
            -- A Tween -> Walk setting change made native stopMovement skip its
            -- tween cleanup. Retire only the native pair with its live noclip owner.
            if b.state.tweennoclip then
                local root=b.root();local attachment=root:FindFirstChild("RootAttachment")
                local position,orientation
                for _,v in ipairs(root:GetChildren())do
                    if v:IsA("AlignPosition")and v.Name=="AlignPosition"and v.Attachment0==attachment then
                        assert(not position,"Ambiguous native tween position hold");position=v
                    elseif v:IsA("AlignOrientation")and v.Name=="AlignOrientation"and v.Attachment0==attachment then
                        assert(not orientation,"Ambiguous native tween orientation hold");orientation=v
                    end
                end
                assert(position and orientation,"Native tween ownership could not be verified")
                b.state.tweennoclip:Disconnect();b.state.tweennoclip=nil
                position:Destroy();orientation:Destroy()
                b.humanoid():ChangeState(Enum.HumanoidStateType.GettingUp)
                installed.RetiredTweenAt=os.time()
            end
            return previous(...)
        end
        installed.TweenCleanupInstalled=true
    end
    return installed
end)
if preparation then
    preparation.State=ok and "native-installed"or"failed"
    preparation.RequiresAssistResume=preparation.BeforeRunning==true and not env.FullHiveRunning
    if not env.FullHiveUncertain and not env.AutoHiveUncertain and not env.FullHivePending and not env.AutoHivePendingRequest then
        env.FullHiveStop=preparation.BeforeStop
        preparation.StopRestored=true
    end
end
if setid and prior then setid(prior)end
if not ok then env.AtlasNativeWalkInstallError=tostring(result);warn("[Atlas walk] "..tostring(result))end
if ok then env.AtlasNativeWalkInstallError=nil end
return ok,result
