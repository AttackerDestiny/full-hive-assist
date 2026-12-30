return function(createWalk,Settings)
    local passed=0
    local function check(v,m)assert(v,m);passed+=1 end
    local function trial(kind)
        local t=0;local calls=0;local searches=0;local steps=0;local gates=0
        local pos=Vector3.new(0,0,0);local target=Vector3.new(10,0,0)
        local cfg={vars={cannon=true},autofarm={}}
        local character={};local h={Health=100,WalkSpeed=20,FloorMaterial="ground"}
        function h:Move()end
        function h:MoveTo(p)if kind~="stuck"then pos=p end end
        local function finder()if kind=="missing"then return nil end;return {{Position=target,Label=kind=="shortcut"and"Transport"or""}}end
        local function jump()end
        local function travel()end
        local handlers={MultiJump=function()end,Drop=function()end,Transport=function()calls+=1;pos=target end}
        local walk=createWalk({functions=function()searches+=1;return {travel}end,
            name=function(f)return f==travel and"travelTo"or f==finder and"findPath"or"disableJumpRequests"end,
            values=function()return {cfg,finder,jump,handlers}end,alive=function()return true end,
            root=function()return {Position=pos}end,character=function()return character end,humanoid=function()return h end,
            clock=function()return t end,wait=function()t+=1 end,check=function()steps+=1;if kind=="cancel"then error("cancelled")end end,
            gate=function()gates+=1;if kind=="locked"then error("locked gate")end end,
            call=function(f,p)f(p)end})
        local report={};local ok,why=pcall(walk,target,report)
        return ok,why,calls,searches,steps,gates,report,walk,target,function()return searches end
    end
    local ok,_,calls,searches,_,gates,report,walk,target,discoveryCount=trial("success")
    check(ok and report.Method=="Walk"and report.Waypoint==1,"Walk reaches graph endpoint")
    check(gates==2,"Complete route and live segment are checked")
    check(pcall(walk,target,{})and discoveryCount()==1,"Binding may be reused without another discovery")
    check(trial("shortcut"),"Native shortcut may reach endpoint")
    local locked,why=trial("locked");check(not locked and tostring(why):find("locked gate"),"Locked route blocked before movement")
    check(not trial("missing"),"Missing path never resets character or tweens")
    check(not trial("stuck"),"Stationary character times out")
    check(not trial("cancel"),"Human cancellation stops walking")
    local decoded={schema=1,userId=1,values={MovementMode="Walk"}}
    local store=Settings.new({userId=1,read=function()return"data"end,decode=function()return decoded end})
    check(store.load().MovementMode=="Walk","Walk preference loads")
    decoded.values.MovementMode="invalid";check(store.load().MovementMode==nil,"Invalid saved mode ignored")
    do
        local nodes,links={},{};local loads,travels=0,0;local jumpEnabled=true
        local jump=function()end
        local walk=createWalk({data=function()loads+=1;return nodes,links end,
            shortcuts=function()return jumpEnabled end,jump=jump,drop=function()end,
            glide=function()error('Removed glider walking must not be bound')end,
            alive=function(c)return type(c.vars)=='table'end,
            functions=function()error('Official Atlas private function discovery must not run')end},
            function(n,l,cfg)check(n==nodes and l==links and cfg.vars.cannon==false,'Assist uses supplied walking data without cannon/teleport handlers');return function()end end,
            function(H)check(H.jump==jump,'Actual native jump input is retained');check(H.glide==nil,'Feather normal walking has no glide controller');return function()travels+=1;check(H.cfg.vars.jumpshortcuts==jumpEnabled,'Walking admission reflects current native jump capability')end end)
        walk(Vector3.zero,{})
        jumpEnabled=false;walk(Vector3.zero,{})
        check(loads==1 and travels==2,'Official Atlas walking data is bound once without private-function searches')
    end
    do
        local ready=true;local cfgSeen;local used;local handlerBound=false
        local _,plan=createWalk({data=function()return {},{}end,root=function()return{Position=Vector3.zero}end,
            alive=function()return true end,cannonAvailable=function()return ready end},
            function(_,_,cfg)cfgSeen=cfg;return function(_,_,cannon)used=cannon;return{}end end,
            function()return function()end end,nil,function()handlerBound=true;return function()end end)
        local star={Destination="Workspace.Toys.Bronze Star Amulet Generator.Platform"}
        plan(Vector3.zero,star)
        check(handlerBound and used==true and cfgSeen.vars.cannon==true,"Ready Glider cannon is enabled for Star Hall")
        ready=false;plan(Vector3.zero,star)
        check(used==false and star.StarCannonEligible==false,"Changed native readiness disables cannon on next plan")
        ready=true;plan(Vector3.zero,{Destination="Workspace.Toys.Blender.Platform"})
        check(used==false,"Unrelated assist jobs do not gain cannon shortcuts")
    end
    return {passed=passed}
end
