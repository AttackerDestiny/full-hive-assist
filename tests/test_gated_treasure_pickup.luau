return function(M)
    local n=0;local function check(v,m)assert(v,m);n+=1 end
    local function fixture(mode)
        local env,report={},{};local s={Eggs={Gold=0,StarJelly=0},Treasures={}}
        local moves,releases,reads=0,0,0;local part={};local active=M.routes[1]
        local H={env=env,report=report,owner=1,job="job",disabled=function()return mode=="paused"end,
            pending=function()return mode=="pending"end,clock=function()return 0 end,
            collected=function(route)return table.find(s.Treasures,route.id)~=nil end,
            allowed=function(route)return route==active and mode~="locked"and not(mode=="changed"and reads>0)end,
            find=function(route)if route==active and mode~="missing"then return part end end,
            refresh=function()reads+=1;return s end,wait=function()end,release=function()releases+=1 end,
            move=function(p,pickup)
                check(p==part and pickup==true,"Use live part with pickup tween")
                moves+=1
                if mode=="failure"then error("travel failed")end
                s.Eggs[active.item]+=1
                if mode~="unconfirmed"then s.Treasures[#s.Treasures+1]=active.id end
            end}
        return M.new(H),s,env,report,function()return moves,releases end,function(route)active=route end
    end
    check(#M.routes==6,"Gold plus five fixed Star Jelly routes")
    for _,route in ipairs(M.routes)do
        check(#route.gates>0,"Every route requires verified entry")
        local r,s,e,report,counts,select=fixture("success");select(route)
        check(r.step(s),"Eligible route acts: "..route.id)
        local moves,releases=counts()
        check(moves==1 and releases==1 and e.FullHiveGatedPickups[route.id].State=="verified","Verify item delta and new treasure; release Atlas")
        check(not r.step(s),"Never repeat collected route")
    end
    for _,mode in ipairs({"paused","pending","locked","missing","changed"})do
        local r,s,e,report,counts=fixture(mode)
        check(not r.step(s)and counts()==0,"No movement when blocked: "..mode)
    end
    for _,mode in ipairs({"failure","unconfirmed"})do
        local r,s,e,report,counts=fixture(mode)
        check(r.step(s),"Record incomplete attempt")
        check(not r.step(s)and counts()==1,"No blind replay of incomplete pickup")
        local moves,releases=counts()
        check(moves==1 and releases==0,"Atlas remains paused until the pickup is confirmed: "..mode)
    end
    for _,mode in ipairs({"failure","unconfirmed"})do
        local r,s,e,report,counts,select=fixture(mode);select(M.routes[6])
        check(r.step(s),"Record incomplete Gummy Star Jelly attempt")
        select(M.routes[1]) -- Gold is now eligible before the Gummy route.
        check(r.step(s)and counts()==1,"Reconcile held Gummy receipt without replaying movement")
        local moves,releases=counts()
        check(moves==1 and releases==0 and report.AtlasHoldReason,"Keep Atlas paused for unresolved Gummy Star Jelly: "..mode)
        s.Eggs.StarJelly+=1;s.Treasures[#s.Treasures+1]=M.routes[6].id
        check(r.step(s)and counts()==1,"A later fresh receipt confirms the held Gummy pickup")
        moves,releases=counts()
        check(releases==1 and e.FullHiveGatedPickups[M.routes[6].id].State=="verified","Release Atlas only after Gummy confirmation: "..mode)
    end
    do
        local r,s,e=fixture("unconfirmed")
        r.step(s);s.Treasures[#s.Treasures+1]="unrelated-star";s.Eggs.Gold+=1
        r.step(s)
        check(e.FullHiveGatedPickups[M.routes[1].id].State~="verified","An unrelated item gain and treasure flag cannot confirm this token")
    end
    return {passed=n}
end
