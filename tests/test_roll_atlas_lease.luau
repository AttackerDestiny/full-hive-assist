return function(backgroundSource,runtime)
    local source=assert(backgroundSource:match("(    function R.step%(s%).-)\n    return R"))
    local make=assert(loadstring("return function(H,R,state,A,canSpendHoney,generate,pending) local env=H.env;local function assistQuest()return false end\n"..source.."\nreturn R.step end"))()
    local passed=0
    local function check(v,m)assert(v,m);passed+=1 end
    local releases,generated=0,0
    local lease={x=2,y=4};local env={FullHiveRollTask=lease}
    local H={env=env,Config={AutoAmulets=true,AutoQuestAssist=false},release=function()releases+=1 end}
    local target={name="Gold Star Amulet Generator",price=250000000,minimumPollenTotal=0}
    local ready,blocked=false,false
    local R={inspect=function()return target,{},{}end,consumables=function()return false end}
    local step=make(H,R,{}, {moonGood=function()return true end,read=function()end},function()return ready end,
        function()generated+=1;return true end,function()return blocked end)
    for i=1,10 do
        check(step({Eggs={}})==false,"Passive savings pass returns without spending")
        check(releases==0 and env.FullHiveRollTask==lease,"Rolling lease stays held across passive passes")
    end
    env.FullHiveRollTask=nil;env.FullHiveBasicLock={x=1,y=1}
    check(not step({Eggs={}})and releases==0,"Gifted Basic continuation also retains Atlas")
    env.FullHiveBasicLock=nil
    check(not step({Eggs={}})and releases==1,"Idle savings still releases Atlas")
    env.FullHiveRollTask=lease;ready=true
    check(step({Eggs={}})and generated==1,"Actually funded amulet work retains its existing priority")
    blocked=true
    check(not step({Eggs={}})and generated==1 and releases==1,"Pending work is not retried or released by passive step")
    do
        local helpers=assert(runtime:match("(function starTravel%.padHeight.-)\nlocal function move%(part,pickup%)"))
        local factory=assert(loadstring("return function(starTravel,player,characterRoot,featherPlan) "..helpers.." return starTravel.reachable end"))()
        local v=Vector3.new
        local glider,plans,path=false,0,nil
        local root={Position=v(-100,70,0),FindFirstChild=function()end}
        local h={FloorMaterial="ground",JumpPower=75,WalkSpeed=25}
        local player={Character={FindFirstChildOfClass=function()return h end,FindFirstChild=function()end}}
        local part={Position=v(130,66,300),Size=v(6,2,6),CFrame={RightVector=v(1,0,0),UpVector=v(0,1,0),LookVector=v(0,0,1)},
            GetFullName=function()return "Workspace.Toys.Gold Star Amulet Generator.Platform"end}
        local access=factory({available=function()return glider end,prepare=function()end},player,function()return root end,
            function(goal,report)
                plans+=1
                assert(goal.Y==70 and report.Destination==part:GetFullName())
                return path
            end)
        check(not access(part)and plans==0,"Outside Star Hall without verified equipment, no planner work")
        glider=true
        check(not access(part)and plans==1,"Equipment does not authorize a disconnected Star Hall")
        check(not access(part)and plans==1,"No repeated search at an unchanged approach")
        root.Position=v(-60,70,0);path={{Position=v(130,70,300)}}
        check(access(part)and plans==2,"A changed approach with a real planner route permits travel")
        glider=false;root.Position=v(112,69,280)
        check(access(part)and plans==3,"Grounded Hall trips can use a connected local path without a glider")
        h.FloorMaterial=Enum.Material.Air
        check(not access(part)and plans==3,"Preflight never interrupts native flight")
    end
    do
        local generateSource=assert(backgroundSource:match("(    local function canSpendHoney.-)\n    local feedQuest"))
        local allowSource=assert(backgroundSource:match("(    function R.allowsHive.-)\n    local function treatMultiplier"))
        local factory=assert(loadstring("return function(H,state,A,env,report,toy,pending) local R={}\n"..generateSource.."\n"..allowSource.."\nreturn generate,R.allowsHive end"))()
        local s={Honey=target.price+10,DiscGiftTypes={"A","B","C","D","E"}}
        local state={ReserveHoney=target.price}
        local part,toy={},{}
        local moves,probes,admit=0,0,false
        local work={Config={AutoAmulets=true},honeyReserve=function()return 10 end,
            starReachable=function(p)assert(p==part);probes+=1;return admit end,
            move=function(p)assert(p==part);moves+=1 end,near=function()end,refresh=function()return s end,release=function()end}
        local generate,allows=factory(work,state,{starTarget=function()return target end},env,{},
            function()return toy,part end,function()return moves>0 end)
        local price={category="Honey",amount=target.price}
        check(not allows(s,true),"Funded generator retains priority before admission")
        check(not generate(target.name,s,price)and moves==0 and probes==1,"Disconnected generator never takes movement")
        check(allows(s,true)and not allows(s)and state.ReserveHoney==target.price,"Owned hive items continue without releasing the honey reserve")
        check(env.FullHiveRollTask==lease,"Deferred generator preserves the active slot")
        s.Honey-=1
        check(not generate(target.name,s,price)and probes==1,"Existing honey reserve runs before route planning")
        s.Honey+=1;admit=true
        check(not generate(target.name,s,price)and moves==1 and not allows(s,true),"Reachable generator regains priority and still checks pending work")
    end
    local waitSource=assert(runtime:match("(local function waitFor%(reason,seconds%).-)\nlocal function run"))
    local report={};local waited
    local wait=assert(loadstring("return function(Report,release,infoUpdates,Config) "..waitSource.." return waitFor end"))()(report,
        function()releases+=1 end,{wait=function(seconds)waited=seconds end},{PollSeconds=3})
    wait("Waiting for refill")
    check(releases==2 and waited==3 and report.Phase=="waiting","A real refill wait resumes farming")
    local idleSource=assert(runtime:match("(local function releaseIdle%(%).-)%s*local function scan"))
    local idle=assert(loadstring("return function(leased,rollTask,basicLock,env,Report,release) "..idleSource.." return releaseIdle end"))()
    local function exercise(held,task,lock,flags,report,shouldHold)
        local calls=0
        report=report or {}
        idle(held,task,lock,flags or {},report,function()calls+=1 end)()
        check(calls==(shouldHold and 0 or 1),"Only active uninterrupted rolling retains the lease")
        check((report.RollLeaseHeld==true)==shouldHold,"Lease telemetry matches the decision")
    end
    exercise(true,lease,nil,nil,nil,true)
    exercise(true,nil,lease,nil,nil,true)
    exercise(true,nil,nil,nil,nil,false)
    exercise(false,lease,nil,nil,nil,false)
    for _,flag in {"FullHiveStop","FullHivePending","AutoHivePendingRequest","FullHiveUncertain","AutoHiveUncertain","FullHiveStarRunning","AutoGiftedStarRunning"}do
        local flags={[flag]={}}
        exercise(true,lease,nil,flags,nil,false)
        check(flags[flag]~=nil,"Request/stop/workflow flags are never cleared")
    end
    exercise(true,lease,nil,nil,{PauseRequested=true},false)
    exercise(true,lease,nil,nil,{CleanupError="test"},false)
    check(runtime:find("near=near,release=releaseIdle,",1,true)~=nil,"Workers use the idle-only release")
    do
        local source=assert(backgroundSource:match("(    local function assistQuest%(a,s%).-)\n    function R.inspect"))
        local build=assert(loadstring("return function(H,state,env,matchingQuest,finish) "..source.." return assistQuest end"))()
        local function fixture(mode)
            local stats={Eggs={Ticket=100,Gold=0}};local env={};local state={};local sent,lookups,released=0,0,0
            local package={Category="Eggs",Type="Gold",Amount=1};local moved=false
            local H={Config={AutoPurchase=true},Events={ItemPackageEvent={}},
                fixedShopPackage=function(item,amount,shop)
                    lookups+=1;check(item=="Gold"and amount==1 and shop=="TicketShop","Gold lookup uses the verified real shop option")
                    if mode=="missing"or mode=="disappeared"and moved then error("not loaded")end
                    return package
                end,
                shopFloor=function(shop)check(shop=="TicketShop","Gold movement uses the same verified shop");return "floor"end,
                move=function()moved=true end,near=function()end,refresh=function()return stats end,
                assertAtlasPaused=function()end,release=function()released+=1 end,honeyReserve=function()return 0 end,
                Packages={CanPurchase=function()return not(mode=="unavailable"and moved)end,CanGive=function()return true end,GetCost=function()return {}end},
                Funds={check=function()return true end}}
            H.invoke=function(_,command,pkg)
                sent+=1;check(command=="Purchase"and pkg==package,"Gold purchase sends the exact verified package once")
                env.FullHiveUncertain={};stats.Eggs.Gold=1;return true
            end
            local worker=build(H,state,env,function()return mode~="quest-ended"end,function(receipt)
                check(receipt==env.FullHiveUncertain,"Gold receipt is reconciled before release")
            end)
            local result=worker({mode="own",item="Gold",quest="Active donation",remaining=1},stats)
            return result,sent,lookups,released,state
        end
        local done,sent,lookups,released=fixture()
        check(done and sent==1 and lookups==2 and released==1,"Quest Gold acquisition revalidates and finishes once")
        for _,mode in ipairs({"missing","disappeared","unavailable","quest-ended"})do
            done,sent=fixture(mode)
            check(not done and sent==0,"No Gold purchase after an unsent availability/quest change: "..mode)
        end
    end
    return {passed=passed}
end
