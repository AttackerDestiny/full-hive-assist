return function(runtime)
    local body=assert(runtime:match('(local function waitFor%(reason,seconds%).-)\n%-%- Optional no%-spend'))
    local factory=assert(loadstring([[return function()
        local Report,env,Config={},{},{PollSeconds=1}
        local leased=false;local fundingResumeHandled=false;local calls=0;local paused=true
        local function release()end
        local function setAtlas(value)calls+=1;paused=value end
        local infoUpdates={wait=function()end}
    ]]..body..[[
        return waitFor,Report,env,Config,function()return calls,paused end
    end]]))()
    local wait,r,e,c,state=factory()
    wait('Saving honey for Petal Belt');local n,p=state()
    assert(n==1 and p==false and r.AtlasFundingResumed)
    wait('Saving honey for Petal Belt');assert(state()==1,'Do not repeatedly override a manual pause')
    local wait2,r2,e2,c2,state2=factory();e2.FullHivePending={Name='Purchase'}
    wait2('Saving for Supreme Star Amulet Generator');assert(state2()==0,'Pending receipt blocks forced release')
    e2.FullHivePending=nil;e2.FullHiveUncertain={};wait2('Saving for Supreme Star Amulet Generator');assert(state2()==0)
    e2.FullHiveUncertain=nil;r2.CleanupError='unresolved';wait2('Saving for Supreme Star Amulet Generator');assert(state2()==0)
    r2.CleanupError=nil;r2.PauseRequested=true;wait2('Saving honey for Petal Belt');assert(state2()==0)
    r2.PauseRequested=false;wait2('Waiting for a safe roll target');assert(state2()==0,'Nonfunding waits preserve original pause')
    wait2('Waiting for at least 10000 Royal Jelly to start a batch');assert(state2()==1)
    return {passed=8}
end
