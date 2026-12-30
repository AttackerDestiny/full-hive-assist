return function(P,T)
    local n=0;local function check(v,m)assert(v,m);n+=1 end
    local cells={};local function add(name,count,gifted)
        for _=1,count do cells[#cells+1]={x=#cells+1,y=1,bee={Type=name,Traits=gifted and {"Gifted"}or{}}}end
    end
    add("Baby",4);add("Music",4);add("Shy",3);add("Bubble",8);add("Frosty",8)
    add("Rad",3);add("Stubborn",3);add("Brave",2)
    local ctx={slots=35,starUsed=0,jelly=10000,honey=1e12,bubbleMaskOwned=true,enforceGrowth=true,eggs={RoyalJelly=10000,StarJelly=10}}
    local p=P.plan(cells,T,ctx)
    check(p.collectorQuotaPriority and p.collectorFallback,"Funded quota-complete hive recovers before failsafes")
    check(p.target and p.target.bee.Type~="Bubble"and p.target.bee.Type~="Frosty","Recovery chooses safe noncollector")
    check(p.mode=="off"and not p.recoveryGifted,"Normal collectors are sufficient even with high honey")
    check(not p.failsafeGoalsActive and P.rollItem(cells,ctx.eggs,p)=="RoyalJelly","Failsafe Star Jelly waits")
    for _,name in ipairs({"Ninja","Lion","Rad","Brave"})do
        check(not P.isUsableCollector({bee={Type=name}},cells,p),"Recovery does not accept non-Bubble/Frosty results")
    end
    for _,name in ipairs({"Bubble","Frosty"})do
        check(P.isUsableCollector({bee={Type=name}},cells,p),"Normal Bubble/Frosty completes recovery")
        check(P.isUsableCollector({bee={Type=name,Traits={"Gifted"}}},cells,p),"Gifted Bubble/Frosty completes recovery")
    end
    local safe=p.candidates
    local recovery=P.collectorQuotaRecovery(cells,safe,{})
    check(#recovery>0,"Safe list is populated")
    for _,c in ipairs(recovery)do check(not p.keep[P.key(c)]and not p.protected[P.key(c)],"Protected slots are not recovery candidates")end
    local fixed={cells[1],cells[5],cells[9]}
    check(#P.collectorQuotaRecovery(cells,{}, {})==0,"No safe slot means no override")
    for _,flag in ipairs({"post","starPrepare","starCollectorsHeld","activeDiscoveryLease"})do
        check(#P.collectorQuotaRecovery(cells,safe,{[flag]=true})==0,"Star/SSA leases retain priority")
    end
    for _,name in ipairs({"Baby","Music","Shy"})do
        local copy=table.clone(cells)
        for i,c in ipairs(copy)do if c.bee.Type==name then table.remove(copy,i);break end end
        check(#P.collectorQuotaRecovery(copy,safe,{})==0,"Missing force quota does not trigger recovery")
    end
    local collectors={};for _,c in ipairs(cells)do if c.bee.Type=="Bubble"or c.bee.Type=="Frosty"then collectors[#collectors+1]=c end end
    check(#P.collectorQuotaRecovery(cells,collectors,{})==0,"Normal and gifted Bubble/Frosty are left alone")
    return{passed=n}
end
