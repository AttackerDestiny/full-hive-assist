return function(runtime)
    local body=assert(runtime:match("local function monitorStats%(%)%s*(.-)\nlocal function royalJellyPurchases"))
    local make=assert(loadstring("return function(env,Cache,Report,refresh,age,now) local lastServerStatsAt=age;local os={clock=function()return now end};local rollTask={};local basicLock={};local discoveryLease={};local function monitorStats()"..body.."\nreturn monitorStats end"))()
    local cache={Eggs={},Honeycomb={}};local reads=0
    local env={};local report={}
    local function refresh()reads+=1;return{server=true}end
    local m=make(env,{Get=function()return cache end},report,refresh,10,20)
    assert(m()==cache and reads==0,"Active tasks may monitor replicated facts without redundant reads")
    env.FullHiveUncertain={};assert(m().server and reads==1,"Receipt checks still require server stats")
    env.FullHiveUncertain=nil
    assert(make(env,{Get=function()return cache end},report,refresh,10,41)().server,"Expired monitor window refreshes")
    assert(runtime:find('if mutation then deadline=remote.Name=="ConstructHiveCellFromEgg"and 180 or 45 end',1,true),"Mutation deadlines remain bounded")
    assert(runtime:find('local s=monitorStats() -- Admission only; dispatch below refreshes before spending.',1,true),"Refill waiting uses local monitor; dispatch stays separate")
    return{passed=5}
end
