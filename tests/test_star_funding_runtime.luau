return function(runtime,P,T,Star)
    local passed=0
    local function check(v,m)assert(v,m);passed+=1 end
    local body=assert(runtime:match("(local function starFundingStep%(s%).-)\nlocal function waitFor"))
    local make=assert(loadstring("return function(H) local Report,env,Config=H.report,H.env,H.config;local rollTask,basicLock,discoveryLease=H.task,H.basic,H.discovery;local progression=H.progression;local function scan()return {},45 end;local function starReady(s,c,ignoreHoney)assert(ignoreHoney==true);return H.ready end;local function hiveHoneyReserve()return H.reserve or 0 end;local function plan()return {stage='late',needs={}}end;local function useStarScript(s)H.calls+=1;return H.accept end;"..body.." return starFundingStep end"))()
    for _,honey in ipairs({0,15930000000,46000000000,99999999999,100000000000,146000000000})do
        local H={report={},env={},config={StarEggHoney=1e11,HoneyReserve=0},ready=true,calls=0,accept=true}
        local did,why=make(H)({Honey=honey,Eggs={RoyalJelly=5000}})
        check(did,"Ready Star funding gate owns this serialized turn before hive purchases")
        if honey<1e11 then
            check(H.report.SavingStarEggHoney and H.calls==0 and why:find("Saving honey for Star Eggs",1,true),"Below100B no Star spend or optional growth; readable saving state")
        else check(H.calls==1 and not H.report.SavingStarEggHoney,"At100B enter Star workflow before buying next slot")end
        check(H.report.StarEggFunding.ReservedHoney==1e11 and H.report.StarEggFunding.Missing==math.max(0,1e11-honey),"Report exact entry reserve and shortfall")
    end
    for _,flag in ipairs({"FullHivePending","FullHiveUncertain","AutoHivePendingRequest","AutoHiveUncertain","FullHiveStarRunning","AutoGiftedStarRunning"})do
        local H={report={},env={[flag]={}},config={},ready=true,calls=0}
        check(not make(H)({})and H.calls==0 and H.env[flag]~=nil,"Unresolved work remains untouched: "..flag)
    end
    for _,lease in ipairs({"task","basic","discovery"})do
        local H={report={},env={},config={},ready=true,calls=0};H[lease]={}
        check(not make(H)({})and H.calls==0,"Existing exact task is preserved: "..lease)
    end
    local H={report={},env={},config={StarEggHoney=1e11,HoneyReserve=0,DryRun=true},ready=true,calls=0}
    check(make(H)({Honey=1e11,Eggs={}})and H.calls==0,"Dry run cannot start embedded Star spending")
    H.config.DryRun=false;H.ready=false
    check(not make(H)({})and H.calls==0,"Not-ready accounts do not reserve100B")
    H.ready=true;H.progression={allowsHive=function()return false end}
    check(not make(H)({})and H.calls==0,"Existing gear priority stays authoritative")
    local run=assert(runtime:match("local function run%(%)%s*(.-)\nlocal function runWithCharacterRecovery"))
    local gate=assert(run:find("starFundingStep(s)",1,true))
    check(gate<assert(run:find("background.fullHiveLevel(s)",1,true))and gate<assert(run:find("progression.step(s)",1,true))and gate<assert(run:find("progression.grow(s,slots+1)",1,true)),"Actual main loop intercepts optional purchases before gear/background/growth work")
    local readiness=assert(runtime:match("(local function starReady%(s,cells,ignoreHoney%).-)\nlocal function useStarScript"))
    local readyFactory=assert(loadstring("return function(H)local Report={};local Config=H.config;local StarState={read=function()return {}end,coverage=function()return {missing={},missingMythics=H.mythics}end,budget=function()return H.budget end};local Policy={legendaryRoute=function()return H.route end,missingStarLegendaries=function()return H.legend==1 and {}or {'Baby'}end};local function scan()return {},H.slots end;local function starEggUses()return H.used end;"..readiness.." return starReady end"))()
    local R={config={MaxActions=math.huge,MaxRoyalJellies=math.huge,StarEggHoney=1e11},mythics={'Spicy'},budget=2,route='eggs',normal=false,legend=1,slots=45,used=0}
    local s={Honey=46e9,Eggs={Star=2}}
    check(readyFactory(R)(s,{},true)and not readyFactory(R)(s,{}),"Saving eligibility ignores only honey, while actual Star entry still requires100B")
    for _,case in ipairs({{'slots',43},{'used',2},{'budget',0},{'route','waiting'},{'legend',0},{'mythics',{}}})do
        local old=R[case[1]];R[case[1]]=case[2]
        check(not readyFactory(R)(s,{},true),"Other Star prerequisite remains enforced: "..case[1]);R[case[1]]=old
    end
    s.Eggs.Star=1;R.budget=1;R.used=1
    check(readyFactory(R)(s,{},true),"One remaining egg with both quests may save the normal entry fund")
    s.Honey=1e11;check(readyFactory(R)(s,{}),"Funded one-egg continuation qualifies for the existing Star workflow")
    R.used=2;check(readyFactory(R)(s,{},true),"One held egg retains entry eligibility despite older recorded uses")
    R.legend=0;check(not readyFactory(R)(s,{},true),"Missing gifted Legendary copies are required before saving100B")
    s.Eggs.Star=0;check(not readyFactory(R)(s,{},true),"Absent Star Egg inventory cannot reserve honey")
    -- Actual late-stage planner, lease reconciliation, coverage, quest checks
    -- and funding. The substituted child records handoffs only, never hatches.
    local planning=assert(runtime:match('(local function scan%(s%).-)\nlocal function hiveSlotFundingNeeded'))
    local actual=assert(loadstring([[
        return function(Policy,Types,StarState,env,Config)
        local Report={};local player={UserId=7};local game={JobId="test"}
        local rollTask=env.FullHiveRollTask
        local function hive()return{Name="Hive"}end
        local function starEggUses(s)return StarState.usage(s).used end
    ]]..planning.."\n"..readiness..[[
        local function useStarScript(s)
            assert(starReady(s,scan(s)))
            Report.Handoffs=(Report.Handoffs or 0)+1
            return true
        end
    ]]..body.." return starFundingStep,plan,Report,hiveHoneyReserve end"))()
    local stats={Honey=46e9,UnlockedCells=45,Totals={Purchases={HiveSlots=20,Eggs={RoyalJelly=75}},EggUses={}},
        Honeycomb={},Eggs={Star=2,RoyalJelly=5000},Quests={Completed={"Seven To Seven","Royal Rumble"}}}
    local index,bees=0,{}
    local function add(name,gifted)
        local x="x"..(index%5+1);local y="y"..(math.floor(index/5)+1)
        local bee={Type=name,Traits=gifted and {"Gifted"}or{}}
        stats.Honeycomb[x]=stats.Honeycomb[x]or{};stats.Honeycomb[x][y]=bee
        if gifted then bees[name]=bee end
        index+=1
    end
    for _,name in ipairs(Star.coverage({},T).required)do add(name,true)end
    for i=1,7 do add("Bubble")end
    for i=1,3 do add("Frosty");add("Baby");add("Music")end
    local cells=P.snapshot(stats,T)
    check(#cells==45 and #P.missingStarLegendaries(cells)==0 and P.hasCollectorUpgrade(cells),"45 slots with all eight gifts and ten normal collectors")
    local config={HoneyReserve=0,StarEggHoney=1e11,MaxActions=math.huge,MaxRoyalJellies=math.huge,Layout50=true}
    for _,i in ipairs({30,37})do
        local lease=P.startRollTask(cells[i],cells,{stage="late",reason="convert-flexible",mode="gifted"})
        lease.Owner=7;lease.Job="test";lease.Hive="Hive";lease.Rolled=true
        local env={FullHiveRollTask=lease,FullHiveJellyBatch={},FullHiveUncertain={}}
        local step,plan,report,reserve=actual(P,T,Star,env,config)
        check(not step(stats)and env.FullHiveRollTask==lease and env.FullHiveJellyBatch,"Unresolved collector receipt preserves the old task")
        env.FullHiveUncertain=nil
        for _,name in ipairs(P.legendary)do
            bees[name].Traits={}
            check(not step(stats)and env.FullHiveRollTask==lease and not report.StarEggFunding,"Missing gifted "..name.." blocks handoff")
            bees[name].Traits={"Gifted"}
        end
        stats.Quests.Completed[2]=nil
        check(not step(stats)and not report.StarEggFunding and env.FullHiveRollTask==lease,"Missing reward quest preserves normal collector progression")
        stats.Quests.Completed[2]="Royal Rumble"
        bees.Cool.Traits={}
        check(step(stats)and report.SavingStarEggHoney and report.StarEggFunding.Missing==54e9 and reserve(stats)==1e11,"Reserve 100B with 54B still needed")
        check(not env.FullHiveRollTask and not env.FullHiveJellyBatch and report.LastCompletedTarget.Reason=="star-legendary-coverage","Retire obsolete conversion without rolling")
        local p=plan(stats)
        check(p.starCollectorsHeld and not p.target and not P.rollTaskSafe(lease,cells[i],cells,T,p),"No next conversion or stale roll authorization")
        check(report.StarEggFunding.EggBudget==2 and report.StarEggPrerequisitesMissing[1]=="Cool"and not report.Handoffs,"Separate saving from actual egg prerequisites")
        stats.Honey=1e11;bees.Cool.Traits={"Gifted"}
        check(step(stats)and report.Handoffs==1 and stats.Eggs.Star==2 and #report.StarEggPrerequisitesMissing==0,"At 100B hand off with fresh complete coverage and no synthetic egg use")
        stats.Honey=46e9
    end
    for _,route in ipairs({"waiting","six"})do
        local p=P.plan(cells,T,{slots=45,starUsed=0,legendaryRoute=route,layout50=true})
        check(not p.starCollectorsHeld and p.reason~="star-egg-funding","Unchanged alternative route "..route)
    end
    check(not P.plan(cells,T,{slots=46,starUsed=2,layout50=true,postStarReady=true,legendaryRoute="six"}).starCollectorsHeld,"Post-Star layout remains independent")
    return {passed=passed}
end
