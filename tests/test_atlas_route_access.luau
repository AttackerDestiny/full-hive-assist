return function(source,compile)
    local a=assert(source:find("local function atlasGateAllows(",1,true))
    local b=assert(source:find("local function atlasClosedWalkingGates(",a,true))
    local chunk=compile(source:sub(a,b-1).."\nreturn {allows=atlasGateAllows,refresh=atlasRefreshAccess}")
    local nativeEnv=getfenv(chunk);local stats={};local allowed=false
    local req={};local gate={Door={CanCollide=false},FindFirstChild=function()return req end}
    local env=setmetatable({state={},workspace={Gates={FindFirstChild=function()return gate end}},
        require=function(v)return v end,secureCall=function(f,...)return f(...)end,
        gameApi={Cache=function()return stats end,StatReqs=function(s,r)
            assert(s==stats and r==req)
            if allowed=="error"then error("unavailable")end
            return allowed
        end}}, {__index=nativeEnv})
    setfenv(chunk,env);local api=chunk()
    assert(api.allows("Red HQ Gate")==false,"Noncolliding door cannot prove access")
    api.refresh();assert(env.state.redhq==false,"Stale access is cleared")
    allowed=true;api.refresh();assert(env.state.redhq==true,"Fresh actual access enables HQ")
    allowed=nil;assert(api.allows("Red HQ Gate")==false,"Unknown fails closed")
    allowed="error";assert(api.allows("Red HQ Gate")==false,"Read error fails closed")
    gate.FindFirstChild=function()end;assert(api.allows("Red HQ Gate")==false,"Missing requirement fails closed")
    local toy=source:sub((assert(source:find("toyUse.Do = function",1,true))))
    assert(toy:find("accessGate and not atlasGateAllows(accessGate)",1,true),"Toy revalidates access")
    local count=0;for _ in source:gmatch('Not at destination; activation skipped')do count+=1 end
    assert(count==2,"Both native toy paths guard actual arrival")
    local travel=source:sub((assert(source:find("local function travelTo(",1,true))))
    travel=travel:sub(1,assert(travel:find("goTo = function",1,true))-1)
    assert(not travel:find(".Health = 0",1,true),"No-path fallback cannot kill player")
    return {passed=9}
end
