return function(runtime)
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
    check(gate<assert(run:find("progression.step(s)",1,true))and gate<assert(run:find("progression.grow(s,slots+1)",1,true)),"Actual main loop intercepts optional purchases before gear/background/growth work")
    local readiness=assert(runtime:match("(local function starReady%(s,cells,ignoreHoney%).-)\nlocal function useStarScript"))
    local readyFactory=assert(loadstring("return function(H)local Report={};local Config=H.config;local StarState={read=function()return {}end,coverage=function()return {missing={},missingMythics=H.mythics}end,budget=function()return H.budget end};local Policy={legendaryRoute=function()return H.route end,hasCollectorUpgrade=function()return H.normal end,legendary={'Baby'},count=function()return H.legend end};local function scan()return {},H.slots end;local function starEggUses()return H.used end;"..readiness.." return starReady end"))()
    local R={config={MaxActions=math.huge,MaxRoyalJellies=math.huge,StarEggHoney=1e11},mythics={'Spicy'},budget=2,route='eggs',normal=false,legend=1,slots=45,used=0}
    local s={Honey=46e9,Eggs={Star=2}}
    check(readyFactory(R)(s,{},true)and not readyFactory(R)(s,{}),"Saving eligibility ignores only honey, while actual Star entry still requires100B")
    for _,case in ipairs({{'slots',43},{'used',2},{'budget',0},{'route','waiting'},{'normal',true},{'legend',0},{'mythics',{}}})do
        local old=R[case[1]];R[case[1]]=case[2]
        check(not readyFactory(R)(s,{},true),"Other Star prerequisite remains enforced: "..case[1]);R[case[1]]=old
    end
    s.Eggs.Star=1;R.budget=1;R.used=1
    check(readyFactory(R)(s,{},true),"One remaining egg with both quests may save the normal entry fund")
    s.Honey=1e11;check(readyFactory(R)(s,{}),"Funded one-egg continuation qualifies for the existing Star workflow")
    R.used=2;check(readyFactory(R)(s,{},true),"One held egg retains entry eligibility despite older recorded uses")
    R.legend=0;check(not readyFactory(R)(s,{},true),"Missing gifted Legendary copies are required before saving100B")
    s.Eggs.Star=0;check(not readyFactory(R)(s,{},true),"Absent Star Egg inventory cannot reserve honey")
    return {passed=passed}
end
