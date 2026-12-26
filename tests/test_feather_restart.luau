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
    e={FullHiveReport={},FullHivePending={}}
    ok,token=run(e,function(env)env.FullHivePending=nil end)
    check(ok,"Original read may complete before restart")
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
    if loader then
        local called,downloads,atlasCalls=0,0,0
        e={}
        local make=assert(loadstring("return function(getgenv,game,loadstring,warn,task) "..loader.." end"))()
        local game={JobId="job",IsLoaded=function()return true end,GetService=function()return {LocalPlayer={UserId=13}}end,HttpGet=function(_,url,bypass)
            check(bypass==true,"Loader uses the bypass request flag")
            downloads+=1
            if url:find("atlasbss/releases/latest/download/script.lua",1,true)then return "official atlas mock ................................................................................................................"end
            check(url:find("core.luau?reload=",1,true)~=nil,"Feather bundle is fetched from the published source")
            return "-- Full Hive Assist for Atlas / Arceus X Android / Potassium. mock"
        end}
        local function compile(source)
            if source:find("official atlas mock",1,true)then
                return function()atlasCalls+=1;e.FullHiveOfficialAtlasResult={Completed=true}end
            end
            return function()called+=1;e.FullHiveRunning=true end
        end
        local function launch()return pcall(make,function()return e end,game,compile,function()end,{wait=function(dt)return dt or .1 end})end
        local first,why=launch()
        check(first and called==1 and downloads==2 and atlasCalls==1,"Loader runs official Atlas before Feather assist: "..tostring(why).." c="..called.." d="..downloads.." a="..atlasCalls)
        check(not e.FullHiveLoaderBusy and e.FullHiveRunning and e.FullHiveOfficialAtlasResult.Completed,"Official Atlas and Feather are both active")
        e.FullHiveRunning=false
        check(launch()and called==2 and downloads==3 and atlasCalls==1,"Reload does not dispatch official Atlas twice")
    end
    return {passed=passed}
end
