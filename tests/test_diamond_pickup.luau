return function(M)
    local n=0;local function check(v,m)assert(v,m);n+=1 end
    local function run(mode)
        local s={Eggs={Diamond=2},Treasures={}}
        local env,report={},{};local part={};local moves,releases=0,0
        local H={env=env,report=report,owner=1,job="job",disabled=function()return mode=="paused"end,
            pending=function()return mode=="pending"end,allowed=function()return mode~="gate"end,
            find=function()if mode~="missing"then return part end end,refresh=function()return s end,
            move=function(p,pickup)
                check(p==part and pickup==true,"Use exact live token pickup movement")
                moves+=1
                if mode=="failure"then error("movement unavailable")end
                if mode~="unconfirmed"then s.Eggs.Diamond+=1;s.Treasures={"UnderStage"}end
            end,wait=function()end,release=function()releases+=1 end}
        if mode=="collected"then s.Treasures={"UnderStage"}end
        if mode=="enough"then s.Eggs.Diamond=5 end
        local r=M.new(H)
        local acted=r.step(s,mode=="other"and"Cobalt Guard"or"Diamond Mask")
        return r,s,env,report,acted,moves,releases
    end
    for _,mode in ipairs({"paused","pending","gate","missing","collected","enough","other"})do
        local _,_,e,_,acted,moves=run(mode)
        check(not acted and moves==0 and not e.FullHiveDiamondPickupReceipt,"No travel when blocked: "..mode)
    end
    local r,s,e,report,acted,moves,releases=run("success")
    check(acted and moves==1 and releases==1 and s.Eggs.Diamond==3,"Collect once and release Atlas")
    check(e.FullHiveDiamondPickupReceipt.State=="verified","Require fresh treasure flag and egg delta")
    check(not r.step(s,"Diamond Mask"),"Never repeat completed treasure")
    for _,mode in ipairs({"failure","unconfirmed"})do
        local r,s,e,_,acted,moves,releases=run(mode)
        check(acted and moves==1 and releases==1,"Release Atlas even on incomplete pickup")
        check(not r.step(s,"Diamond Mask")and e.FullHiveDiamondPickupReceipt.State~="verified","Preserve receipt without blind retry")
    end
    return {passed=n}
end
