return function(accessFactory,claimFactory)
    local n=0;local function check(v,m)assert(v,m);n+=1 end
    local floor={};local position=Vector3.zero;local signature="no-cannon";local searches=0;local reachable=false
    local target={Position=Vector3.new(50,22,0)}
    local access=accessFactory({mode=function()return"Walk"end,position=function()return position end,support=function()return floor end,
        signature=function()return signature end,path=function()searches+=1;return reachable and{{}}or nil end,report=function()end})
    check(not access("Honey Bee",target)and searches==1,"Unreachable cliff is excluded before claim selection")
    for _=1,100 do check(not access("Honey Bee",target),"Same inaccessible claim stays excluded")end
    check(searches==1,"Stationary job evaluation does not repeat path searches or use timers")
    reachable=true;signature="cannon-enabled";check(access("Honey Bee",target)and searches==2,"Actual movement setting change recomputes admission")
    position=target.Position;check(access("Honey Bee",target)and searches==2,"Already nearby needs no route search")
    local calls,travels,dialogs=0,0,0;local allowed=false
    local part={Position=Vector3.new(50,0,0),AlertPos={AlertGui={ImageLabel={ImageTransparency=0}}}}
    local npc={FindFirstChild=function()return part end};local dialog={Visible=false}
    local H={npc=function()return npc end,visited=function()return true end,access=function()return allowed end,
        position=function()return position end,travel=function(p)travels+=1;position=p end,log=function()end,
        activate=function()calls+=1;dialog.Visible=true end,dialog=dialog,dialogOpened=function()return false end,
        skip=function()dialogs+=1;dialog.Visible=false end,changed=function()end,report=function()end}
    local claim=claimFactory(H)
    check(not claim("Honey Bee")and travels==0 and calls==0,"Inaccessible NPC causes no movement, activation or dialog")
    allowed=true;check(claim("Honey Bee")and travels==1 and calls==1 and dialogs==1,"Reachable NPC performs one native interaction")
    H.activate=function()calls+=1 end;check(not claim("Honey Bee")and calls==2,"Missing dialog does not retry activation")
    return{passed=n}
end
