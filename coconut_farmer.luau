-- Standalone Coconut sprout farmer. Run and planting are independent switches.
local env=getgenv()
if env.CoconutFarmer then
    assert(not env.CoconutFarmer.Running and not env.CoconutFarmer.Busy,"Stop the existing Coconut Farmer before re-executing")
    assert(not env.CoconutFarmer.Pending and not env.CoconutFarmer.Receipt,"Unresolved Coconut Farmer request; no restart")
    env.CoconutFarmer.Unload()
end
local A={Version="1.0.1",Running=false,Plant=false,Status="Stopped",Pending=nil,Receipt=nil}
env.CoconutFarmer=A
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local Tween=game:GetService("TweenService")
local RunService=game:GetService("RunService")
local Input=game:GetService("UserInputService")
local player=Players.LocalPlayer
local Events=RS:WaitForChild("Events")
local STOP={}
local connections={}
local gui,statusLabel,runButton,plantButton
local movementCleanup,restoreSpeed,atlasBinding,atlasPrevious,featherPause
local cachedStats,statsAt,tracked,nextTracker= nil,0,nil,0
local ignored=setmetatable({},{__mode="k"})
local modules
local function status(s)
    A.Status=s
    if statusLabel and statusLabel.Text~=s then statusLabel.Text=s end
end
local function identity(f,...)
    local get=getthreadidentity or getidentity
    local set=setthreadidentity or setidentity
    local before=type(get)=="function"and get()or nil
    if before and type(set)=="function"then set(8)end
    local result=table.pack(pcall(f,...))
    if before and type(set)=="function"then set(before)end
    assert(result[1],result[2]);return table.unpack(result,2,result.n)
end
local function values(f)
    local raw=debug.getupvalues(f);local out={}
    for _,v in pairs(raw)do
        out[#out+1]=v
        if type(v)=="table"and type(rawget(v,5))=="number"and type(rawget(v,6))=="table"and rawget(v,4)~=nil then
            out[#out+1]=rawget(v,4)
        end
    end
    return out
end
local function pauseBinding()
    if atlasBinding and atlasBinding.Button.Parent and type(rawget(atlasBinding.Cell,atlasBinding.Key))=="boolean"then return atlasBinding end
    local parent=type(gethui)=="function"and gethui()or game:GetService("CoreGui")
    local found
    for _,label in ipairs(parent:QueryDescendants("TextLabel"))do
        local b=label.Parent
        if label.Text=="Stop Everything"and b and b:IsA("TextButton")then
            assert(type(getconnections)=="function","Atlas callbacks unavailable")
            for _,c in ipairs(getconnections(b.MouseButton1Click))do
                if type(c.Function)=="function"then
                    local u=values(c.Function);local bound=false
                    for _,v in pairs(u)do if v==b then bound=true end end
                    local cell,key
                    for _,v in pairs(u)do
                        if type(v)=="table"then
                            local k=type(rawget(v,1))=="boolean"and 1 or bound and type(rawget(v,4))=="boolean"and 4
                            if k then assert(not cell or cell==v and key==k,"Ambiguous Atlas state");cell,key=v,k end
                        end
                    end
                    if cell then
                        assert(not found or found.Button==b and found.Cell==cell,"Multiple Atlas controls")
                        found={Button=b,Cell=cell,Key=key,Callback=c.Function}
                    end
                end
            end
        end
    end
    atlasBinding=assert(found,"Atlas Stop Everything is not ready")
    return atlasBinding
end
local function setAtlas(value)
    identity(function()
        local b=pauseBinding()
        if rawget(b.Cell,b.Key)~=value then b.Callback()end
        local deadline=os.clock()+3
        while rawget(b.Cell,b.Key)~=value and os.clock()<deadline do task.wait(0.05)end
        assert(rawget(b.Cell,b.Key)==value,"Atlas state did not synchronize")
    end)
end
local function cleanShared()
    return not env.FullHivePending and not env.AutoHivePendingRequest and not env.FullHiveUncertain
        and not env.AutoHiveUncertain and not env.FullHiveStarRunning and not env.AutoGiftedStarRunning
end
local function check()
    if not A.Running then error(STOP,0)end
    assert(cleanShared(),"Feather has unresolved work; stop this farmer and reconcile it")
    if env.FullHiveRunning then
        assert(featherPause and env.FullHiveReport==featherPause.Report and featherPause.Report.PauseRequested
            and featherPause.Report.Phase=="paused"and not env.FullHiveAtlasOwned,"Feather resumed; Coconut job stopped")
    end
    local c=player.Character;local h=c and c:FindFirstChildOfClass("Humanoid")
    assert(h and h.Health>0,"Character unavailable")
    assert(not A.Receipt,"Unconfirmed item request retained; no retry")
end
local function root()
    return assert(player.Character and player.Character:FindFirstChild("HumanoidRootPart"),"Character root unavailable")
end
local function request(remote,...)
    assert(not A.Pending,"Previous Coconut request still pending")
    local args=table.pack(...);local done,ok,result=false,false,nil
    local tag={Name=remote.Name,At=os.time(),Owner=player.UserId,Job=game.JobId}
    A.Pending=tag
    task.spawn(function()
        ok,result=pcall(function()return remote:InvokeServer(table.unpack(args,1,args.n))end)
        done=true;if A.Pending==tag then A.Pending=nil end
    end)
    local deadline=os.clock()+45
    while not done and os.clock()<deadline do task.wait(0.1)end
    assert(done,"Server response timed out; request retained, no overlapping retry")
    assert(ok,tostring(result));return result
end
local function refresh(force)
    if not force and cachedStats and os.clock()-statsAt<1.5 then return cachedStats end
    cachedStats=request(Events.RetrievePlayerStats)
    assert(type(cachedStats)=="table"and type(cachedStats.Eggs)=="table","Inventory unavailable")
    statsAt=os.clock();return cachedStats
end
local function count(s,k)return s.Eggs[k]or 0 end
local function allowed(s)
    local gate=workspace.Gates:FindFirstChild("35 Bee Gate")
    if not gate or not gate:FindFirstChild("Requirements")or modules.Reqs.Check(s,require(gate.Requirements))~=true then return false,"35 Bee Gate locked"end
    for _,m in ipairs(workspace.Monsters:GetChildren())do
        if m.Name:find("Coconut Crab",1,true)then
            local h=m:FindFirstChildOfClass("Humanoid");local f=m:FindFirstChild("Finished");local hunter=m:FindFirstChild("Hunter")
            local other=hunter and hunter:IsA("NumberValue")and hunter.Value>0 and hunter.Value~=player.UserId and Players:GetPlayerByUserId(hunter.Value)
            if not(f and f.Value==true)and not(h and h.Health<=0)and not other then return false,"Coconut Crab is alive"end
        end
    end
    if modules.Monsters.CheckSpawnerCooldown("CoconutCrab")~=true then return false,"Waiting for Coconut Crab cooldown"end
    return true
end
local function field()return assert(workspace.FlowerZones:FindFirstChild("Coconut Field"),"Coconut Field unavailable")end
local function inside(pos)
    local f=field();local p=f.CFrame:PointToObjectSpace(pos)
    return math.abs(p.X)<=f.Size.X/2 and math.abs(p.Z)<=f.Size.Z/2 and math.abs(p.Y)<25
end
local function near(part)
    local p=part.CFrame:PointToObjectSpace(root().Position);local half=part.Size/2
    local q=Vector3.new(math.clamp(p.X,-half.X,half.X),math.clamp(p.Y,-half.Y,half.Y),math.clamp(p.Z,-half.Z,half.Z))
    assert((p-q).Magnitude<=6,"Too far from Blender; no command sent")
end
local function move(part)
    check();status("Moving to "..(part==field()and "Coconut Field"or "Blender"))
    local r=root();local c=player.Character;local h=c:FindFirstChildOfClass("Humanoid")
    local ray=RaycastParams.new();ray.FilterType=Enum.RaycastFilterType.Exclude;ray.FilterDescendantsInstances={c};ray.RespectCanCollide=true
    local hit=workspace:Raycast(part.Position+Vector3.new(0,12,0),Vector3.new(0,-100,0),ray)
    assert(hit,"Collidable landing floor unavailable")
    local target=Vector3.new(part.Position.X,hit.Position.Y+math.max(3.5,h.HipHeight+r.Size.Y/2),part.Position.Z)
    local oldStand,oldRotate=h.PlatformStand,h.AutoRotate;local collisions={}
    local attachment=Instance.new("Attachment");attachment.Name="CoconutFarmerAttachment";attachment.Parent=r
    local align=Instance.new("AlignPosition");align.Name="CoconutFarmerAlign";align.Mode=Enum.PositionAlignmentMode.OneAttachment
    align.Attachment0=attachment;align.MaxForce=math.huge;align.MaxVelocity=math.huge;align.Responsiveness=200;align.RigidityEnabled=true;align.Position=r.Position;align.Parent=r
    local orient=Instance.new("AlignOrientation");orient.Mode=Enum.OrientationAlignmentMode.OneAttachment;orient.Attachment0=attachment
    orient.CFrame=r.CFrame.Rotation;orient.MaxTorque=math.huge;orient.Responsiveness=200;orient.Parent=r
    h:Move(Vector3.zero);h.PlatformStand=true;h.AutoRotate=false
    local currentTween
    local step=RunService.Stepped:Connect(function()
        for _,p in ipairs(c:QueryDescendants("BasePart"))do
            if p:IsA("BasePart")then if collisions[p]==nil then collisions[p]=p.CanCollide end;p.CanCollide=false end
        end
        r.AssemblyLinearVelocity=Vector3.zero;r.AssemblyAngularVelocity=Vector3.zero
    end)
    local cleaned=false
    movementCleanup=function()
        if cleaned then return end;cleaned=true
        if currentTween then currentTween:Cancel()end
        step:Disconnect()
        for p,value in pairs(collisions)do if p.Parent then p.CanCollide=value end end
        if h.Parent then h.PlatformStand=oldStand;h.AutoRotate=oldRotate;h:ChangeState(Enum.HumanoidStateType.GettingUp)end
        r.AssemblyLinearVelocity=Vector3.zero;r.AssemblyAngularVelocity=Vector3.zero
        task.wait(0.15);orient:Destroy();align:Destroy();attachment:Destroy()
    end
    local high=math.max(r.Position.Y,target.Y)+15
    for _,point in ipairs({Vector3.new(r.Position.X,high,r.Position.Z),Vector3.new(target.X,high,target.Z),target})do
        local duration=math.max(0.05,(align.Position-point).Magnitude/40)
        currentTween=Tween:Create(align,TweenInfo.new(duration,Enum.EasingStyle.Linear),{Position=point});currentTween:Play()
        local deadline=os.clock()+duration+4
        repeat task.wait(0.05);check();assert(r.Parent==c,"Character changed during travel")
        until(r.Position-point).Magnitude<0.75 or os.clock()>deadline
        assert((r.Position-point).Magnitude<0.75,"Movement did not reach its destination")
        currentTween:Cancel();align.Position=point
    end
    movementCleanup();movementCleanup=nil
end
local function getTracker()
    local hook=env.FullHiveTokenVisualHook;local owner=hook and hook.Owner
    if owner and owner.Enabled and owner.Tracked then return owner.Tracked end
    if tracked or os.clock()<nextTracker then return tracked end
    nextTracker=os.clock()+30
    if type(filtergc)~="function"then return nil end
    local found
    for _,v in ipairs(filtergc("table",{Keys={"tokens","tokenlink","dupedtokens"}},false))do
        if type(rawget(v,"tokens"))=="table"then assert(not found or found==v,"Ambiguous Atlas token tracker");found=v end
    end
    tracked=found;return tracked
end
local function tokenPriority(icon,icons,coconuts)
    return icon==icons.TropicalDrink and 1 or icon==icons.Ticket and 2 or icon==icons.Coconut and coconuts<500 and 3 or nil
end
local function token(s)
    local best,rank,dist;local seen={}
    local function consider(item)
        if seen[item]then return end;seen[item]=true
        if ignored[item]and ignored[item]>os.clock()then return end
        local virtual=type(item)=="table"and item.Name==true
        if not virtual and not(typeof(item)=="Instance"and item:IsA("BasePart")and item.Parent)then return end
        if typeof(item.Position)~="Vector3"or not inside(item.Position)then return end
        local decal=not virtual and item:FindFirstChild("FrontDecal")
        local icon=tostring(virtual and item.Icon or decal and decal.Texture or ""):match("%d+")
        local priority=tokenPriority(icon,modules.Icons,count(s,"Coconut"))
        if not priority then return end
        local d=(root().Position-item.Position).Magnitude
        if not best or priority<rank or priority==rank and d<dist then best,rank,dist=item,priority,d end
    end
    local t=getTracker();if t then for item in pairs(t.tokens)do consider(item)end end
    local folder=workspace:FindFirstChild("Collectibles")
    for _,item in ipairs(folder and folder:GetChildren()or{})do consider(item)end
    return best,rank
end
local function sprout()
    local folder=workspace:FindFirstChild("Sprouts")
    for _,p in ipairs(folder and folder:GetChildren()or{})do
        if p.Name=="Sprout"and p:IsA("BasePart")and inside(p.Position)then return p end
    end
end
local function plant(s)
    if not A.Plant then return false end
    local time=game.Lighting.ClockTime
    if time<=5 or time>=19 then status("Waiting for daytime to plant; still collecting");return false end
    if count(s,"MagicBean")<1 then status("No Magic Beans; breaking and collection stay active");return false end
    if not inside(root().Position)then return false end
    local active=modules.Actives.Get("Magic Bean")
    assert(active and active.Cost and active.Cost.Type=="MagicBean"and active.Cost.Category=="Eggs"and active.Cost.Amount==1,"Magic Bean definition changed")
    if active:CanActivate()~=true then status("Waiting for sprout cooldown");return false end
    s=refresh(true);local yes,why=allowed(s);assert(yes,why);check()
    if not A.Plant or sprout()or game.Lighting.ClockTime<=5 or game.Lighting.ClockTime>=19 then return false end
    assert(count(s,"MagicBean")>0,"No Magic Beans")
    local receipt={Kind="plant",Before=count(s,"MagicBean"),Owner=player.UserId,Job=game.JobId,At=os.time()};A.Receipt=receipt
    Events.PlayerActivesCommand:FireServer({Name="Magic Bean"})
    for _=1,30 do
        task.wait(0.25);local after=refresh(true)
        if count(after,"MagicBean")==receipt.Before-1 then receipt.Verified=true;A.LastReceipt=receipt;A.Receipt=nil;break end
    end
    assert(not A.Receipt,"Bean use unconfirmed; receipt retained, no retry")
    for _=1,30 do if sprout()then return true end;task.wait(0.1)end
    error("Bean consumed but sprout unavailable; stopped before another bean",0)
end
local function blenderPart()
    local toy=workspace.Toys:FindFirstChild("Blender")
    return assert(toy and toy:FindFirstChild("Platform"),"Blender platform unavailable")
end
local function readyOrder(s)
    local b=s.BlenderState
    if not b then return false end
    local recipe=modules.Recipes.Get(b.Recipe)
    if not recipe or type(recipe.Time)~="number"or type(b.StartTime)~="number"then return false end
    local elapsed=s.PlaytimeAtLoad+(modules.OsTime()-s.LoadTime)+(s.OfflineProgressTime or 0)-b.StartTime
    return elapsed>=b.Count*recipe.Time
end
local function craft(s)
    local b=s.BlenderState
    local collect=b and b.Recipe=="TropicalDrink"and readyOrder(s)
    if not collect and(b or count(s,"Coconut")<500 or count(s,"Oil")<100 or count(s,"Enzymes")<100)then return false end
    move(blenderPart());s=refresh(true);near(blenderPart());check()
    b=s.BlenderState
    if b then
        if b.Recipe~="TropicalDrink"or not readyOrder(s)then return true end
        local before=count(s,"TropicalDrink")
        local receipt={Kind="collect",Order={Recipe=b.Recipe,Count=b.Count,StartTime=b.StartTime},Before=before,Owner=player.UserId,Job=game.JobId};A.Receipt=receipt
        near(blenderPart());request(Events.BlenderCommand,"StopOrder")
        local after=refresh(true)
        assert(not after.BlenderState and count(after,"TropicalDrink")>=before+b.Count,"Blender collection uncertain; no retry")
        receipt.Verified=true;A.LastReceipt=receipt;A.Receipt=nil;s=after
    end
    if not s.BlenderState and count(s,"Coconut")>=500 and count(s,"Oil")>=100 and count(s,"Enzymes")>=100 then
        local definition=modules.Recipes.Get("TropicalDrink");local actual={}
        for _,v in ipairs(definition.Ingredients)do assert(v.Category=="Eggs","Recipe changed");actual[v.Type]=v.Amount end
        assert(actual.Coconut==10 and actual.Oil==2 and actual.Enzymes==2,"Tropical Drink recipe changed")
        for k in pairs(actual)do assert(k=="Coconut"or k=="Oil"or k=="Enzymes","Recipe changed")end
        local req={};for _,v in ipairs(definition.Requirements or{})do if v.Type~="Earn Badges"then req[#req+1]=v end end
        assert(#req==0 or modules.Reqs.Check(s,req)==true,"Recipe requirements not met")
        check();near(blenderPart());status("At Blender: crafting 50 Tropical Drinks")
        local receipt={Kind="craft",Before={Coconut=count(s,"Coconut"),Oil=count(s,"Oil"),Enzymes=count(s,"Enzymes")},Owner=player.UserId,Job=game.JobId};A.Receipt=receipt
        local result=request(Events.BlenderCommand,"PlaceOrder",{Recipe="TropicalDrink",Count=50})
        local after=refresh(true)
        assert(type(result)=="table"and result.Recipe=="TropicalDrink"and result.Count==50 and after.BlenderState
            and after.BlenderState.Recipe=="TropicalDrink"and after.BlenderState.Count==50,"Craft outcome uncertain; no retry")
        for k,v in pairs(actual)do assert(count(after,k)==receipt.Before[k]-v*50,"Craft ingredient debit unconfirmed")end
        receipt.Verified=true;A.LastReceipt=receipt;A.Receipt=nil
    end
    return true
end
local function acquire()
    assert(cleanShared(),"Feather has unresolved work")
    local report=env.FullHiveReport
    if env.FullHiveRunning then
        assert(report and not report.CleanupError,"Feather is not ready to pause")
        featherPause={Report=report,Previous=report.PauseRequested==true}
        report.PauseRequested=true
        local deadline=os.clock()+35
        repeat task.wait(0.1)until report.Phase=="paused"and not env.FullHiveAtlasOwned and cleanShared()or os.clock()>deadline
        assert(report.Phase=="paused"and not env.FullHiveAtlasOwned and cleanShared(),"Waiting for Feather to finish its current action; try Run again later")
    end
    local binding=identity(pauseBinding);atlasPrevious=rawget(binding.Cell,binding.Key)
    setAtlas(true)
end
local function release()
    local errors={}
    if movementCleanup then local ok,e=pcall(movementCleanup);movementCleanup=nil;if not ok then errors[#errors+1]=tostring(e)end end
    if restoreSpeed then local ok,e=pcall(restoreSpeed);restoreSpeed=nil;if not ok then errors[#errors+1]=tostring(e)end end
    if A.Pending or A.Receipt then
        assert(#errors==0,table.concat(errors,"; "))
        return -- Keep both automation owners paused until the retained request is reconciled.
    end
    if atlasPrevious~=nil then local ok,e=pcall(setAtlas,atlasPrevious);if not ok then errors[#errors+1]=tostring(e)else atlasPrevious=nil end end
    if #errors==0 and featherPause and env.FullHiveReport==featherPause.Report and not featherPause.Previous then
        featherPause.Report.PauseRequested=false
    end
    featherPause=nil
    assert(#errors==0,table.concat(errors,"; "))
end
local function worker()
    modules={Reqs=require(RS.StatReqs),Monsters=require(RS.ClientMonsterTools),Recipes=require(RS.BlenderRecipes),
        OsTime=require(RS.OsTime),Actives=require(RS.PlayerActives),Collect=require(RS.Collectors.LocalCollect).Run,Icons={}}
    local eggs=require(RS.EggTypes)
    for _,name in ipairs({"TropicalDrink","Ticket","Coconut"})do modules.Icons[name]=assert(tostring(eggs.Get(name).Icon):match("%d+"))end
    local s=refresh(true);local yes,why=allowed(s);assert(yes,why)
    acquire();check();identity(getTracker);move(field())
    local h=player.Character:FindFirstChildOfClass("Humanoid");local original=h.WalkSpeed
    restoreSpeed=function()if h.Parent then h:MoveTo(root().Position);if h.WalkSpeed==90 then h.WalkSpeed=original end end end
    local nextMove,nextDig,nextGate=0,0,0;local lootClear=os.clock()
    while A.Running do
        check();assert(identity(function()local b=pauseBinding();return rawget(b.Cell,b.Key)end)==true,"Atlas was resumed externally")
        assert(h.Parent==player.Character,"Character changed; Coconut job stopped")
        s=refresh()
        if os.clock()>nextGate then local ok,reason=allowed(s);assert(ok,reason);nextGate=os.clock()+1.5 end
        if craft(s)then check();s=refresh(true);local ok,reason=allowed(s);assert(ok,reason);move(field())end
        if h.WalkSpeed~=90 then h.WalkSpeed=90 end
        local t,priority=identity(token,s);local sp=sprout()
        if t then
            lootClear=os.clock();status(priority==1 and "Collecting Tropical Drink"or priority==2 and "Collecting Ticket"or "Collecting Coconut")
            h:MoveTo(t.Position)
            if(root().Position-t.Position).Magnitude<4 then ignored[t]=os.clock()+0.7 end
        elseif sp then
            lootClear=os.clock();status("Breaking Coconut Field sprout")
            if os.clock()>=nextDig then
                identity(function()
                    local get=getthreadidentity or getidentity;local set=setthreadidentity or setidentity
                    if type(set)=="function"then set(5)end
                    modules.Collect()
                end)
                nextDig=os.clock()+0.1
            end
            if os.clock()>=nextMove then
                local f=field();local v=f.CFrame:PointToWorldSpace(Vector3.new((math.random()*2-1)*math.max(1,f.Size.X/2-5),0,(math.random()*2-1)*math.max(1,f.Size.Z/2-5)))
                h:MoveTo(Vector3.new(v.X,root().Position.Y,v.Z));nextMove=os.clock()+0.6
            end
        elseif os.clock()-lootClear>=0.6 then
            if not plant(s)then
                if not A.Plant then status("Planting OFF; waiting for sprouts / collecting drinks, tickets and Coconuts")end
                if count(s,"Coconut")>=500 then
                    status(s.BlenderState and "500 Coconuts; Blender busy. Collecting drinks and tickets"or "500 Coconuts; need 100 Oil + 100 Enzymes to craft 50 drinks")
                end
            end
        end
        task.wait(0.1)
    end
end
local function redraw()
    runButton.Text=A.Running and "Stop farmer"or "Run farmer"
    plantButton.Text="Plant Sprouts: "..(A.Plant and "ON"or "OFF")
    plantButton.BackgroundColor3=A.Plant and Color3.fromRGB(38,130,91)or Color3.fromRGB(48,52,61)
end
function A.SetRunning(value)
    if not value then A.Running=false;redraw();return end
    if A.Running or A.Busy then return end
    if A.CleanupError then status("Cleanup needs review before restarting");return end
    if A.Pending or A.Receipt then status("Unresolved request retained. No automatic replay.");return end
    A.Running=true;A.Busy=true;A.Error=nil;redraw()
    task.spawn(function()
        local ok,why=xpcall(worker,function(e)return e==STOP and e or debug.traceback(tostring(e),2)end)
        A.Running=false
        local released,cleanupError=pcall(release)
        A.Busy=false
        if not released then A.CleanupError=tostring(cleanupError);status("Cleanup needs review: "..A.CleanupError)
        elseif not ok and why~=STOP then A.Error=tostring(why);status("Stopped: "..A.Error)
        else status("Stopped")end
        redraw()
    end)
end
function A.Unload()
    assert(not A.Running and not A.Busy and not A.Pending and not A.Receipt and not A.CleanupError,"Stop and finish cleanup before unloading")
    for _,c in ipairs(connections)do c:Disconnect()end
    if gui then gui:Destroy()end
    if env.CoconutFarmer==A then env.CoconutFarmer=nil end
end
local function ui(class,props,parent)
    local x=Instance.new(class);for k,v in pairs(props)do x[k]=v end;x.Parent=parent;return x
end
gui=ui("ScreenGui",{Name="CoconutFarmerUI",ResetOnSpawn=false,ZIndexBehavior=Enum.ZIndexBehavior.Sibling},identity(function()return type(gethui)=="function"and gethui()or game:GetService("CoreGui")end))
local frame=ui("Frame",{Size=UDim2.fromOffset(330,242),Position=UDim2.new(0.5,-165,0.5,-121),BackgroundColor3=Color3.fromRGB(20,23,29),BorderSizePixel=0},gui)
ui("UICorner",{CornerRadius=UDim.new(0,12)},frame)
local title=ui("TextLabel",{Size=UDim2.new(1,-50,0,42),Position=UDim2.fromOffset(16,0),BackgroundTransparency=1,Text="Coconut Farmer  ·  1.0.1",TextSize=18,Font=Enum.Font.GothamBold,TextColor3=Color3.new(1,1,1),TextXAlignment=Enum.TextXAlignment.Left,Active=true},frame)
local close=ui("TextButton",{Size=UDim2.fromOffset(34,34),Position=UDim2.new(1,-40,0,4),BackgroundTransparency=1,Text="×",TextSize=25,TextColor3=Color3.new(1,1,1)},frame)
statusLabel=ui("TextLabel",{Size=UDim2.new(1,-32,0,60),Position=UDim2.fromOffset(16,45),BackgroundTransparency=1,Text="Stopped",TextWrapped=true,TextSize=14,Font=Enum.Font.Gotham,TextColor3=Color3.fromRGB(200,207,217),TextXAlignment=Enum.TextXAlignment.Left},frame)
runButton=ui("TextButton",{Size=UDim2.new(1,-32,0,40),Position=UDim2.fromOffset(16,110),BackgroundColor3=Color3.fromRGB(43,105,170),TextColor3=Color3.new(1,1,1),TextSize=15,Font=Enum.Font.GothamBold},frame)
plantButton=ui("TextButton",{Size=UDim2.new(1,-32,0,38),Position=UDim2.fromOffset(16,158),TextColor3=Color3.new(1,1,1),TextSize=15,Font=Enum.Font.Gotham},frame)
for _,b in ipairs({runButton,plantButton})do ui("UICorner",{CornerRadius=UDim.new(0,8)},b)end
ui("TextLabel",{Size=UDim2.new(1,-32,0,28),Position=UDim2.fromOffset(16,202),BackgroundTransparency=1,Text="Drink → Ticket → Coconut  |  90 / 40",TextSize=12,Font=Enum.Font.Gotham,TextColor3=Color3.fromRGB(140,151,168)},frame)
connections[#connections+1]=runButton.Activated:Connect(function()A.SetRunning(not A.Running)end)
connections[#connections+1]=plantButton.Activated:Connect(function()A.Plant=not A.Plant;redraw()end)
connections[#connections+1]=close.Activated:Connect(function()if A.Running then A.SetRunning(false);status("Stopping; close again after cleanup")else local ok,e=pcall(A.Unload);if not ok then status(tostring(e))end end end)
local drag,start,pos
connections[#connections+1]=title.InputBegan:Connect(function(i)if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then drag=i;start=i.Position;pos=frame.Position end end)
connections[#connections+1]=Input.InputChanged:Connect(function(i)if drag and(i==drag or i.UserInputType==Enum.UserInputType.MouseMovement)then local d=i.Position-start;frame.Position=pos+UDim2.fromOffset(d.X,d.Y)end end)
connections[#connections+1]=Input.InputEnded:Connect(function(i)if i==drag then drag=nil end end)
redraw()
