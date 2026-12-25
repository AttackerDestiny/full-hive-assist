return function(R,loader)
    local passed=0
    local function check(v,m)assert(v,m);passed+=1 end
    local function run(env,tick)
        local now=0
        return pcall(R.prepare,env,function()return now end,function(dt)now+=dt;if tick then tick(env,now)end end)
    end
    local handed={FullHiveRunning=false,FullHiveStop=true,FullHiveStartPaused=false,FullHiveReport={}}
    local handedOK,handedToken=run(handed)
    check(handedOK and handed.FullHiveStartPaused==false,"Explicit active maintenance handoff must not become a human pause")
    if handedOK then R.finish(handed,handedToken)end
    local task={x=2,y=3};local batch={remaining=9}
    local e={FullHiveRunning=true,FullHiveReport={},FullHiveRollTask=task,FullHiveJellyBatch=batch}
    local ok,token=run(e,function(env)if env.FullHiveStop then env.FullHiveRunning=false end end)
    check(ok and e.FullHiveStartPaused==false and e.FullHiveStop,"Active run stops cleanly without becoming a user pause")
    check(e.FullHiveRollTask==task and e.FullHiveJellyBatch==batch,"Restart preserves task and admission")
    check(e.FullHiveReloadBusy==token,"Handoff remains serialized until new run is registered")
    R.finish(e,token);check(not e.FullHiveReloadBusy,"New execution releases restart lock")
    for _,kind in ipairs({"pause","stop"})do
        e={FullHiveRunning=true,FullHiveStop=kind=="stop",FullHiveReport={PauseRequested=kind=="pause"}}
        ok,token=run(e,function(env)env.FullHiveRunning=false end)
        check(ok and e.FullHiveStartPaused,"Intentional stop/pause survives restart")
        R.finish(e,token)
    end
    e={FullHiveReport={},FullHivePending={Name="read"}}
    ok,token=run(e,function(env)env.FullHivePending=nil end)
    check(ok,"Original read may complete before restart")
    R.finish(e,token)
    e={FullHiveReport={},FullHivePending={}}
    ok,token=run(e,function(env)env.FullHivePending=nil;env.FullHiveReport.PauseRequested=true end)
    check(ok and e.FullHiveStartPaused,"A user pause while waiting is preserved")
    R.finish(e,token)
    for _,flag in ipairs({"FullHivePending","AutoHivePendingRequest","FullHiveUncertain","AutoHiveUncertain","FullHiveStarRunning","AutoGiftedStarRunning","FullHiveAtlasOwned","FullHiveReloadBusy"})do
        local request={};e={[flag]=request,FullHiveReport={}}
        ok=run(e)
        check(not ok and e[flag]==request,"Unresolved state blocks restart without being cleared: "..flag)
        if flag~="FullHiveReloadBusy"then check(not e.FullHiveReloadBusy,"Rejected restart unlocks its own handoff")end
    end
    e={FullHiveRunning=true,FullHiveReport={}}
    ok=run(e)
    check(not ok and e.FullHiveRunning and not e.FullHiveReloadBusy,"An unclean stop cannot launch a duplicate")
    e={FullHiveReport={CleanupError="failed"}}
    check(not run(e),"Failed cleanup blocks restart")
    e={FullHivePending={},FullHiveReport={}}
    ok=run(e,function(env)env.FullHivePending=nil;env.AutoGiftedStarRunning=true end)
    check(not ok and e.AutoGiftedStarRunning and not e.FullHiveStop,"New Star work during pending wait is not interrupted")
    if loader then
        local called,downloads,warnings,atlasCalls=0,0,0,0
        e={FullHiveRunning=true}
        local downloadFail,atlasFail,busy,slow=false,false,false,false
        local waits=0
        local make=assert(loadstring("return function(getgenv,game,loadstring,warn,task) "..loader.." end"))()
        local game={JobId="job",IsLoaded=function()return true end,GetService=function()return {LocalPlayer={UserId=13}}end,HttpGet=function(_,url,bypass)
            if url:find("/artifacts/atlas_headless.lua",1,true)then downloads+=1;return "atlas mock"end
            check(url:find("core.luau?reload=",1,true)~=nil and bypass==true,"Bundle download bypasses stale executor URL cache")
            downloads+=1
            if downloadFail then error("offline")end
            return "-- Full Hive Assist for Atlas / Arceus X Android / Potassium. mock"
        end}
        local function launch()
            return pcall(make,function()return e end,game,function(source)if source=="atlas mock"then return function()check(called==0,"Atlas finishes before Feather runtime starts");atlasCalls+=1;if atlasFail then error("vendor startup failed")end;e.FullHiveAtlasHeadless={Ready=true,Alive=true,Job="job"}end end;return function()called+=1 end end,function()warnings+=1 end,{wait=function(dt)waits+=1;return busy and 200 or slow and 0.25 or dt or 0.1 end,spawn=function()error("Atlas must run directly, not in a background task")end})
        end
        check(launch()and called==1 and downloads==2 and atlasCalls==1,"Loader compiles and enters running-client restart path")
        check(not e.FullHiveLoaderBusy and e.FullHiveRunning,"Download does not stop the current client")
        check(launch()and called==2 and downloads==3 and atlasCalls==1,"Reload does not dispatch Atlas twice")
        check(waits>=30 and e.FullHiveAtlasStartup.StableSeconds>=3,"Cold startup waits for sustained scheduler readiness")
        e.FullHiveLoaderBusy=true
        check(launch()and called==2 and warnings==2,"Overlapping loader is ignored")
        e.FullHiveLoaderBusy=nil;downloadFail=true
        check(not launch()and called==2 and e.FullHiveRunning and not e.FullHiveLoaderBusy,"Failed download unlocks loader and leaves current run intact")
        downloadFail=false;atlasFail=true;e={};called=0
        check(not launch()and called==0 and e.FullHiveAtlasLoaderResult.Completed==false,"Failed Atlas startup prevents Feather execution")
        local previousAtlasCalls=atlasCalls
        check(not launch()and called==0 and atlasCalls==previousAtlasCalls,"Failed startup is not automatically replayed")
        e={};called=0;slow=true;atlasFail=false
        check(launch()and called==1 and e.FullHiveAtlasStartup.StableSeconds>=3,"Quarter-second scheduler samples admit cooperative Atlas on low-FPS devices")
        slow=false
        e={};called=0;busy=true;atlasFail=false
        local previousCalls=atlasCalls
        check(not launch()and atlasCalls==previousCalls and not e.FullHiveAtlasLoaderDispatched,"Busy device never dispatches Atlas or leaves an execution receipt")
        check(e.FullHiveAtlasStartup.State=="waiting-device"and e.FullHiveAtlasStartup.Samples==1,"Unresponsive scheduler aborts before vendor dispatch")
    end
    return {passed=passed}
end










