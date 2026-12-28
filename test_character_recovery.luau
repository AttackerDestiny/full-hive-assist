-- Exercises the actual runtime helpers in isolation; no game mutations/remotes.
return function(runtime)
    local helpers=assert(runtime:match("(local CHARACTER_UNAVAILABLE = {}.-)\nlocal function distance"),"Character helpers missing")
    local recovery=assert(runtime:match("(local function runWithCharacterRecovery%(%)%s.-)\nlocal makeUI="),"Recovery loop missing")
    local factory=assert(loadstring("return function(player,env,Report,run,release,checkStop,task)\nlocal STATS_READ_TIMEOUT={}\nlocal PAUSE_REQUESTED={}\nlocal lastTimedStatsRead,recoveredStatsRead;local game={JobId='job'};player.UserId=player.UserId or 1;\n"..helpers.."\n"..recovery..
        "\nreturn runWithCharacterRecovery,root,characterRoot,CHARACTER_UNAVAILABLE,MOVEMENT_TIMEOUT,STATS_READ_TIMEOUT,PAUSE_REQUESTED,function(r)lastTimedStatsRead=r end,function()return recoveredStatsRead end\nend"))()
    local checked=0
    local function check(value,message) assert(value,message); checked+=1 end
    do
        local place,coords=assert(loadstring(helpers.."\nreturn movementPlace,routeCoordinates"))()
        check(place("Workspace.HivePlatforms.Hive2.Platform")=="Own hive","Hive waiting status names the hive")
        check(place("Workspace.Toys.Jelly Dispenser.Platform")=="Jelly Dispenser","Waiting status names the actual toy")
        check(place("Workspace.Shops.Ticket.Terrain","Ticket Shop")=="Ticket Shop","Keep verified shop labels")
        local from,target=Vector3.new(-66.49,125.705,-182.774),Vector3.new(50.9,4.2,-8.6)
        local line=coords("walk:42: No accessible Atlas walking route",from,target)
        check(line=="(-66,126,-183) → (51,4,-9)"and not coords("Walking blocked",from,target),"Show rounded coordinates only on missing routes")
        local source=assert(runtime:match("(local function readUIStatus%(%).-)%s*local function watchUI"))
        local make=assert(loadstring("return function(Report,FeatherWindUI) local Config,env,AtlasConditionPolicy={},{},{};local MythicDiscovery={status=function()end};"..source.." return readUIStatus end"))()
        local r={Stage="early",Phase="waiting-movement",Activity="Jelly Dispenser · No accessible Atlas walking route. Atlas resumed.\n"..line,
            ActiveTarget={X=3,Y=6,Reason="fixed-targets"},Counts={Baby=1,Music=2,Shy=3,Bubble=4,Frosty=2,NormalBasic=1},
            RefillAmount=1,Actions=0,RoyalJellyUsed=3}
        local read=make(r,setmetatable({inventorySummary=function(_,_,refill)return "? slots","0 jelly","? slots | 0 jelly | "..refill end},
            {__index=function()return function()return ""end end}))
        local status=read()
        check(status.gear:find(r.Activity,1,true)and status.activity==r.Activity,"Movement diagnostic remains visible while busy")
        check(status.progress:find("Slot (3,6)",1,true)and status.progress:find("Baby 1/4 | Music 2/4 | Shy 3/3",1,true)
            and status.progress:find("Bubble 4/4 | Frosty 2/4 | Normal Basic 1",1,true),"Active early slot keeps all quota counts")
        check(status.refill=="Owned jelly only"and not status.metrics:find("1 / refill",1,true),"Single rolls never display a one-jelly refill")
        r.Stage="mid";r.RefillAmount=50
        check(not read().progress:find("fixed-targets",1,true)and read().refill=="50 / refill","Readable active slot and real batch amount")
    end
    do
        local body=assert(runtime:match('(local function planningCheckpoint%(started%).-)\nlocal function run%(%)'))
        local time,waits=0,0;local report={}
        local checkpoint=assert(loadstring('return function(Report,os,task) '..body..' return planningCheckpoint end'))()(report,{clock=function()return time end},{wait=function()waits+=1;time+=0.01 end})
        time=0.005;check(checkpoint(0)==time and waits==0,'Short planning stage does not add a frame wait')
        time=0.006;check(checkpoint(0)==time and waits==1 and report.Performance.PlanningYields==1,'Planning budget yields after six milliseconds')
        time=0.02;checkpoint(0);check(waits==2 and report.Performance.MaxPlanningSegmentMs==20,'Planning counters remain bounded cumulative metrics')
    end
    if runtime:find("err==PAUSE_REQUESTED",1,true) then
        for _,scenario in ipairs({"resume","stop","pending","uncertain","cleanup"}) do
            local lease,batch,basic={},{},{}
            local env={FullHiveRollTask=lease,FullHiveJellyBatch=batch,FullHiveBasicLock=basic,FullHiveAtlasOwned=true}
            local report={PauseRequested=true,Actions=13}
            local runs,releases,waits=0,0,0
            local pause
            local loop,_,_,_,_,_,token=factory({},env,report,function()
                runs+=1
                if runs==1 then error(pause,0) end
            end,function()
                releases+=1
                env.FullHiveAtlasOwned=false
                if scenario=="cleanup" then report.CleanupError="test cleanup failure" end
            end,function()
                if env.FullHiveStop then error("test hard stop",0) end
            end,{wait=function()
                waits+=1
                assert(report.Phase=="paused" and not env.FullHiveAtlasOwned and runs==1)
                if scenario=="stop" then env.FullHiveStop=true else report.PauseRequested=false end
            end})
            pause=token
            if scenario=="pending" then env.FullHivePending={} end
            if scenario=="uncertain" then env.FullHiveUncertain={} end
            local ok=pcall(loop)
            check(releases==1,"Pause releases Atlas once")
            check(env.FullHiveRollTask==lease and env.FullHiveJellyBatch==batch
                and env.FullHiveBasicLock==basic and report.Actions==13,"Pause preserves work and counters")
            if scenario=="resume" then
                check(ok and waits==1 and runs==2 and report.Phase=="resuming","Resume re-enters planning without loading a new instance")
            elseif scenario=="stop" then
                check(not ok and waits==1 and runs==1,"External stop still terminates a paused assist")
            else
                check(not ok and waits==0 and runs==1,"Unsafe cleanup or unresolved work prevents resume")
                check(scenario~="pending" or env.FullHivePending,"Pending request preserved")
                check(scenario~="uncertain" or env.FullHiveUncertain,"Uncertain request preserved")
            end
        end
    end
    local function character(health,hasRoot)
        local r=hasRoot and {Parent=true} or nil
        return {FindFirstChildOfClass=function() return health and {Health=health} end,
            FindFirstChild=function() return r end},r
    end
    for _,failure in ipairs({"once","twice","exhausted","guild-exhausted","blue-exhausted","FullHivePending","AutoHivePendingRequest","FullHiveUncertain",
        "FullHiveStarRunning","AutoGiftedStarRunning","stop","release-failure"}) do
        local lease={x=4,y=8};local batch={Recovery=true};local basic={x=1,y=1}
        local env={FullHiveAtlasOwned=true,FullHiveRollTask=lease,FullHiveJellyBatch=batch,FullHiveBasicLock=basic}
        if failure:find("^FullHive")and failure~="FullHiveAtlasOwned"or failure:find("^Auto")then env[failure]={Unresolved=true}end
        local report={Actions=12,RoyalJellyUsed=54,Movement={Destination="Verified.Shop",Failure="Movement timed out"}}
        if failure=="exhausted" then report.Movement.RoutesExhausted=true end
        local c,r=character(100,true)
        r.Position=Vector3.zero
        if failure=="guild-exhausted" or failure=="blue-exhausted" then
            report.Movement.Destination=failure=="blue-exhausted" and "Workspace.Map.Ground.BlueHQShopFloor" or "Workspace.Badge Guild.Walls.Floor"
            report.Movement.RoutesExhausted=true
        end
        local runs,releases,waits=0,0,0;local token
        local loop,_,_,_,sentinel=factory({Character=c},env,report,function()
            runs+=1
            if runs==1 or (failure=="twice" and runs==2)then error(token,0)end
            check(report.Phase=="movement-recovered","Retry refreshes planning after movement cleanup")
        end,function()releases+=1;env.FullHiveAtlasOwned=failure=="release-failure"end,
        function()if failure=="stop"or env.FullHiveStop then error("Stopped by user",0)end end,
        {wait=function()
            waits+=1
            check(releases==runs and not env.FullHiveAtlasOwned,"Atlas is resumed before each movement recovery wait")
            r.Position=Vector3.new(waits*40,0,0) -- Atlas produces an actual new approach.
        end})
        token=sentinel;local ok,err=pcall(loop)
        if failure=="once"then
            check(ok and runs==2 and waits==1,"Failed travel resumes only after an actual new approach")
            check(report.LastMovementFailure==report.Movement and report.MovementRecoveries==1,"Movement failure evidence survives")
        elseif failure=="twice"then
            check(ok and runs==3 and releases==2 and waits==2,"Elapsed time does not schedule travel; each new approach is observed")
            check(report.MovementRecoveries==2,"Both movement failures are recorded")
        elseif failure=="exhausted" then
            check(ok and runs==2 and releases==1 and waits==1,
                "Exhausted approaches resume Atlas and replan without replaying")
        elseif failure=="guild-exhausted" or failure=="blue-exhausted" then
            check(ok and runs==2 and releases==1 and waits==1,
                "Exhausted Guild and Blue HQ routes wait for Atlas to move before trying from a new origin")
        elseif failure=="stop"or failure=="release-failure"then
            check(not ok and runs==1 and releases==1 and waits==0,"Stop or failed Atlas release blocks recovery")
        else
            check(not ok and runs==1 and releases==0 and waits==0,"Unresolved state blocks movement recovery: "..failure)
            check(type(env[failure])=="table"and env[failure].Unresolved,"Original unresolved state is retained")
        end
        check(env.FullHiveRollTask==lease and env.FullHiveJellyBatch==batch and env.FullHiveBasicLock==basic,
            "Movement recovery preserves all active objectives and admission")
        check(report.Actions==12 and report.RoyalJellyUsed==54,"Movement recovery never resets spending counters")
    end
    do
        local player={}
        local _,root,ready,token=factory(player,{},{},function() end,function() end,function() end,{})
        for _,c in ipairs({false,character(nil,true),character(0,true),character(100,false)}) do
            player.Character=c or nil
            local ok,err=pcall(root)
            check(not ok and err==token,"Missing/dead/unloaded character must use the private token")
            check(ready()==nil,"Unavailable character cannot be ready")
        end
        local c,r=character(100,true); player.Character=c
        check(root()==r and ready()==r,"Alive character root is returned")
        r.Parent=nil
        check(ready()==nil,"Detached root cannot be ready")
    end
    do
        local player={}; local env={FullHiveAtlasOwned=true,FullHiveRollTask={x=4,y=8}}
        local lease=env.FullHiveRollTask
        local report={Actions=18,RoyalJellyUsed=614}
        local token; local runs,releases,waits=0,0,0
        local loop,_,_,sentinel=factory(player,env,report,function()
            runs+=1
            if runs==1 then error(token,0) end
            check(player.Character~=nil,"Replan waits until respawn")
        end,function() releases+=1; env.FullHiveAtlasOwned=false end,function() end,
        {wait=function()
            waits+=1
            check(releases==1 and not env.FullHiveAtlasOwned,"Atlas is released before waiting")
            if waits==3 then player.Character=character(100,true) end
        end})
        token=sentinel; loop()
        check(runs==2 and waits==3 and releases==1,"Character loss recovers once")
        check(report.RespawnRecoveries==1,"Recovery count is visible")
        check(report.Actions==18 and report.RoyalJellyUsed==614,"Verified action budgets survive recovery")
        check(env.FullHiveRollTask==lease,"Coordinate lease survives recovery")
    end
    for _,flag in ipairs({"FullHivePending","AutoHivePendingRequest","FullHiveUncertain","FullHiveStarRunning","AutoGiftedStarRunning","other-error","release-failure","stop"}) do
        local env={}; local report={}; local runs,releases,waits=0,0,0
        if flag~="other-error" and flag~="release-failure" and flag~="stop" then env[flag]=true end
        local token
        local loop,_,_,sentinel=factory({},env,report,function()
            runs+=1; error(flag=="other-error" and "Uncertain server response; no retry" or token,0)
        end,function() releases+=1; env.FullHiveAtlasOwned=flag=="release-failure" end,
        function() if flag=="stop" then error("Stopped by user",0) end end,
        {wait=function() waits+=1; error("Unexpected recovery wait",0) end})
        token=sentinel; local ok,err=pcall(loop)
        check(not ok and runs==1 and waits==0,"No replay on "..flag)
        if flag=="release-failure" or flag=="stop" then
            check(releases==1,"Cleanup runs before "..flag)
        else
            check(releases==0,"Recovery does not intercept "..flag)
            check(err==(flag=="other-error" and "Uncertain server response; no retry" or token),"Original failure propagates")
        end
    end
    -- Scheduler-only stats recovery tests. No transport wrapper or remote is
    -- run: the rejected historical transport fixture remains excluded.
    for _,failure in ipairs({"resolved","late-read","stuck","twice","mutation-pending","uncertain","child-uncertain",
        "star-pending","star-running","child-running","request-replaced","uncertain-during-wait","stop","release-failure"})do
        local read={Name="RetrievePlayerStats"};local lease={x=4,y=8};local batch={Amount=4000}
        local env={FullHiveRollTask=lease,FullHiveJellyBatch=batch,FullHiveAtlasOwned=true}
        if failure=="late-read"or failure=="stuck"or failure=="request-replaced"or failure=="uncertain-during-wait"then env.FullHivePending=read end
        if failure=="mutation-pending"then env.FullHivePending={Name="ItemPackageEvent"}end
        if failure=="uncertain"then env.FullHiveUncertain={Unresolved=true}end
        if failure=="child-uncertain"then env.AutoHiveUncertain={Unresolved=true}end
        if failure=="star-pending"then env.AutoHivePendingRequest={Unresolved=true}end
        if failure=="star-running"then env.FullHiveStarRunning=true end
        if failure=="child-running"then env.AutoGiftedStarRunning=true end
        local report={Actions=19,RoyalJellyUsed=285,StatsReadFailure={Name="RetrievePlayerStats"}}
        local runs,releases,waits=0,0,0;local token
        local loop,_,_,_,_,sentinel=factory({Character=character(100,true)},env,report,function()
            runs+=1
            if runs==1 or failure=="twice"then error(token,0)end
            check(report.Phase=="stats-recovered"and not env.FullHivePending,"Fresh planning waits until original stats request completes")
        end,function()releases+=1;env.FullHiveAtlasOwned=failure=="release-failure"end,
        function()if failure=="stop"or env.FullHiveStop then error("Stopped by user",0)end end,
        {wait=function()
            waits+=1
            if waits==1 or waits==240 then
                check(releases==1 and not env.FullHiveAtlasOwned,"Atlas is released before waiting on a late stats read")
                check(env.FullHivePending==read,"The original pending read is not cleared by recovery")
            end
            if failure=="late-read"and waits==3 then env.FullHivePending=nil end -- Simulated completion callback.
            if failure=="request-replaced"then env.FullHivePending={Name="ItemPackageEvent"}end
            if failure=="uncertain-during-wait"then env.FullHiveUncertain={Unresolved=true}end
            if failure=="stuck"and waits==300 then env.FullHiveStop=true end
        end})
        token=sentinel;local ok,err=pcall(loop)
        if failure=="resolved"or failure=="late-read"then
            check(ok and runs==2 and releases==1,"Stats timeout recovers after resolution")
            check(waits==(failure=="late-read"and 3 or 0)and report.StatsReadRecoveries==1,"One bounded read recovery is reported")
        elseif failure=="twice"then
            check(not ok and runs==2 and releases==1,"A second stats timeout stops")
            check(tostring(err):find("timed out again",1,true)~=nil,"Repeated stats failure is readable")
        elseif failure=="stuck"then
            check(not ok and runs==1 and waits==300 and env.FullHivePending==read,"Slow stats read keeps waiting past60s until human stop without overlap")
        elseif failure=="request-replaced"or failure=="uncertain-during-wait"then
            check(not ok and runs==1 and waits==1,"A changed workflow cannot slip through the recovery wait")
        elseif failure=="stop"or failure=="release-failure"then
            check(not ok and runs==1 and waits==0 and releases==1,"Human stop or failed Atlas release prevents read retry")
        else
            check(not ok and runs==1 and waits==0 and releases==0,"Any unresolved mutation or Star workflow blocks read recovery")
        end
        check(env.FullHiveRollTask==lease and env.FullHiveJellyBatch==batch,"Read recovery preserves task/admission identity")
        check(report.Actions==19 and report.RoyalJellyUsed==285,"Read recovery preserves spending counters")
    end
    do
        local report={StatsReadSuccesses=5,Actions=0};local env={};local reads={}
        for i=1,2 do reads[i]={Name='RetrievePlayerStats',Owner=1,Job='job',Completed=true,Ok=true,CompletedAt=0,Stats={Eggs={}}}end
        local runs,releases=0,0;local token,setRead,getRecovered
        local loop,_,_,_,_,sentinel,_,set,get=factory({Character=character(100,true)},env,report,function()
            runs+=1
            if runs==1 then setRead(reads[1]);error(token,0)end
            if runs==2 then
                check(getRecovered()==reads[1],'Recovery retains the actual completed original response')
                report.StatsReadSuccesses+=1
                setRead(reads[2]);error(token,0)
            end
            check(getRecovered()==reads[2],'Later independent timeout retains its own native response')
        end,function()releases+=1 end,function()end,{wait=function()error('Unexpected wait')end})
        token=sentinel;setRead=set;getRecovered=get
        local ok=pcall(loop)
        check(ok and runs==3 and releases==2 and report.StatsReadRecoveries==2,'A successful read resets recovery eligibility instead of a lifetime one-shot stop')
        check(report.Actions==0 and not env.FullHiveUncertain,'Repeated read recovery never invents or replays an item action')
    end
    do
        local floorSource=assert(runtime:match("(local function hiveFloor%(%).-)%-%- A private error token"))
        local make=assert(loadstring("return function(hive) "..floorSource.." return hiveFloor end"))()
        local pad={IsA=function(_,class)return class=='BasePart'end}
        local model={IsA=function()return false end,FindFirstChild=function(_,name)if name=='Platform'then return pad end end}
        local function holder(value)return {IsA=function(_,class)return class=='ObjectValue'end,Value=value}end
        for _,value in ipairs({pad,model,holder(pad),holder(model)})do
            local getter=make(function()return {FindFirstChild=function()return value end}end)
            check(getter()==pad,"Every supported hive reference resolves the actual pad")
            check(select('#',getter())==1,"Hive resolver never leaks assert's message as a pickup argument")
        end
        local getter=make(function()return {FindFirstChild=function()end}end)
        check(not pcall(getter),"Missing hive floor still fails closed")
    end
    local movement=assert(runtime:match("(local function move%(part,pickup%).-)\nlocal function jellyAvailable"))
    check(not movement:find('AlignPosition',1,true)and not movement:find('TweenService',1,true),"Walking contains no force/tween movement")
    check(movement:find('pcall(featherWalk,target,Report.Movement)',1,true),"All verified destinations use native walking route")
    check(movement:find('WalkSpeed=',1,true)==nil,"Walking never modifies game WalkSpeed")
    do
        local source=assert(runtime:match("(local function near%(part%).-)\nlocal atlasPauseControl"))
        local make=assert(loadstring("return function(distance,Config,Report,MOVEMENT_TIMEOUT) "..source.." return near end"))()
        local gap=6;local report={LastMovementArrival="old"};local token={}
        local near=make(function()return gap end,{NearDistance=16},report,token)
        local part={GetFullName=function()return "Workspace.Map.Buildings.Ticket Bee Shop.Floor"end}
        check(pcall(near,part),"Exact near boundary remains allowed")
        gap=17;local ok,why=pcall(near,part)
        check(not ok and why==token,"Lost proximity enters the existing guarded movement recovery")
        check(report.Movement.Distance==17 and report.Movement.Arrived==false and report.LastMovementArrival==nil,"Lost arrival records fresh distance and invalidates stale success")
        check(report.Movement.Failure=="Lost proximity before action","Lost proximity has a diagnostic cause")
    end
    do
        local source=assert(runtime:match("(local function hiveLandingCheck%(%).-)\nlocal function run%(%)"))
        local make=assert(loadstring("return function(env,Report,root,move,release,task) local player={UserId=7,Character={FindFirstChildOfClass=function()return{FloorMaterial='ground'}end,FindFirstChild=function()end}};local Enum={Material={Air='air'}};local game={JobId='test'};local Config={};local function checkStop()end;local function near()end;local function hiveFloor()return 'verified-pad'end;"..source.." return hiveLandingCheck end"))()
        local function fixture(flag)
            local request={State='requested',Owner=7,Job='test'};local e={FullHiveLandingCheck=request}
            if flag then e[flag]={}end
            local report={Actions=4,RoyalJellyUsed=17};local moves=0;local releases=0
            local run=make(e,report,function()return {Position={Y=4},FindFirstChild=function()end}end,function(part)
                check(part=='verified-pad',"Diagnostic uses the actual hive resolver")
                moves+=1;report.Movement={LandingSurfaceY=1}
            end,function()releases+=1 end,{wait=function()end})
            return run,e,request,function()return moves,releases end,report
        end
        for _,flag in ipairs({'FullHivePending','AutoHivePendingRequest','FullHiveUncertain','AutoHiveUncertain','FullHiveStarRunning','AutoGiftedStarRunning'})do
            local run,e,request,counts=fixture(flag);local original=e[flag]
            check(not run()and counts()==0 and e[flag]==original and request.State=='requested',"Pending/uncertain/Star work blocks no-spend movement: "..flag)
        end
        local run,e,request,counts=fixture()
        check(run()and request.State=='passed'and counts()==1,"Serialized hive check executes once and passes")
        check(request.Actions==0 and request.RoyalJellyUsed==0,"Hive check cannot spend items or count purchases")
        check(not run()and counts()==1,"Completed hive check is never replayed")
        local run,e,request,counts=fixture();e.FullHiveStop=true
        check(not run()and counts()==0,"Human stop is never overridden by movement check")
        local run,e,request,counts=fixture();request.Job='other'
        check(not run()and counts()==0,"Wrong-session movement request remains inert")
        local run,e,request,counts,report=fixture();report.PauseRequested=true
        check(not run()and counts()==0,"Paused assist never runs a movement check")
    end
    return {passed=checked}
end
