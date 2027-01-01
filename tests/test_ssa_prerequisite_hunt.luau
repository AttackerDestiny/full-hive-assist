return function(P,T)
    local cells={}
    local function add(name,gifted)
        cells[#cells+1]={x=#cells+1,y=1,bee={Type=name,Traits=gifted and {"Gifted"}or{}}}
    end
    for _,name in ipairs({"Music","Baby","Shy","Diamond","Demon"})do add(name,true)end
    for _=1,35 do add("Bubble",false)end
    local ctx={slots=45,starUsed=2,postStarReady=true,blueQuotaActive=true,
        discoveryPrerequisites=true,eggs={Star=0,RoyalJelly=10000},honey=1e12}
    local p=P.planLayout50(cells,T,ctx)
    assert(#p.discoveryPrerequisites==1 and p.discoveryPrerequisites[1]=="Lion")
    assert(p.target and not p.keep[P.key(p.target)])
    add("Lion",true)
    p=P.planLayout50(cells,T,ctx)
    assert(not p.discoveryPrerequisites and p.keep[P.key(cells[#cells])],"Fresh Gifted Lion ends prerequisite hunt and remains protected")
    table.remove(cells)
    add("Fuzzy",false)
    p=P.planLayout50(cells,T,ctx)
    assert(p.discoveryPrerequisites and p.keep[P.key(cells[#cells])],"Normal Mythic stop is preserved during prerequisite hunt")
    ctx.discoverySeen={Lion=true};ctx.discoveryIgnoreDemon=true
    p=P.planLayout50(cells,T,ctx)
    assert(not p.discoveryPrerequisites,"Verified allowed history prevents unnecessary prerequisite hunts")
    ctx.discoveryPrerequisites=false;ctx.discoverySeen=nil
    p=P.planLayout50(cells,T,ctx)
    assert(not p.discoveryPrerequisites,"Completed SSA retains ordinary blue planner")
    assert(p.ssaStatsReady==false,"Quota milestone alone cannot authorize old settings")
    ctx.ssaStatsReady=true
    p=P.planLayout50(cells,T,ctx)
    assert(p.ssaStatsReady==true,"Verified equipped acceptable SSA admits old blue settings")
    return {passed=8}
end
