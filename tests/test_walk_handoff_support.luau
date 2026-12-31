return function(runtime)
    local source=assert(runtime:match("local function awaitWalkingSupport%(.-\nend\nlocal function acquire"))
    source=source:gsub("\nlocal function acquire$","")
    local make=assert(loadstring([[return function(f)
        local player=f.player;local Enum={Material={Air="Air"}};local Report={}
        local CHARACTER_UNAVAILABLE={};local function pauseCheckpoint()f.checks+=1 end
        local function hasNativeGlider()return f.glider end
        local game={GetService=function()return {Heartbeat={Wait=function()f.waits+=1;f.land()end}}end}
    ]]..source..[[ return awaitWalkingSupport end]]))()
    local h={FloorMaterial="Air",Health=10};local root={FindFirstChild=function()end}
    local f={waits=0,checks=0,glider=true}
    f.player={Character={FindFirstChildOfClass=function()return h end,FindFirstChild=function()return root end}}
    f.land=function()if f.waits==1 then f.glider=false else h.FloorMaterial="Ground"end end
    local actualH,actualR=make(f)()
    assert(actualH==h and actualR==root and f.waits==2,"A closed glider is insufficient until actual support arrives")
    h.Health=0;assert(not pcall(make(f)),"Dead character cannot authorize a walking handoff")
    local move=assert(runtime:match("local function move%(part,pickup%)(.-)\nlocal function jellyAvailable"))
    local support=assert(move:find("local walkingHumanoid,walkingRoot=awaitWalkingSupport()",1,true))
    local stop=assert(move:find("walkingHumanoid:MoveTo(walkingRoot.Position)",1,true))
    local plan=assert(move:find("pcall(featherWalk,target,Report.Movement)",1,true))
    assert(support<stop and stop<plan,"Observe landing and cancel residual native goal before route planning")
    return {passed=3}
end
