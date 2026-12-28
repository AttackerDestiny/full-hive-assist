return function(runtime,M,P)
    local source=assert(runtime:match("(local function mythicDiscoveryStep%(s,p%).-)\nlocal function starReady"))
    local factory=assert(loadstring("return function(H)\n"..
        "local Report,env,Config,Events,MythicDiscovery=H.Report,H.env,H.Config,{},H.M\n"..
        "local rollTask,basicLock=H.rollTask;local discoveryLease=H.lease;local player={UserId=1};local game={JobId='job'};local function hive()return {Name='hive'}end;local function scan()return H.cells end;local function find(cells,k)for _,c in ipairs(cells)do if c.x==k.x and c.y==k.y then return c end end end;local Types={Spicy={ID=1}};local discoverySnapshot=H.snapshot;local acquire,move,near,release=H.acquire,H.move,H.near,H.release\n"..
        "local refresh,invokeRequest=H.refresh,H.invoke;local mode=function(name)assert(name=='off')end\n"..
        "local Cache={Get=function()return H.current or{}end};local function hiveFloor()return {}end;local function assertAtlasPaused()assert(H.leased);if H.afterPause then H.afterPause()end end\n"..
        "local buy,fixedShopPackage,Packages,Reqs,hiveHoneyReserve=H.buy,H.package,H.Packages,H.Reqs,H.reserve\n"..
        "local AmuletPolicy={starTarget=function()end};local progression={eventCurrency=function(s)return s.Eggs.Ticket or 0 end}\n"..
        "local supremeStarFundingStopped=H.ssaReady or function()return false end\n"..
        "local Policy={autoJellyObjective=function()return 'mythic'end,blueQuotaReady=function()return H.blueReady==true end,gifted=function(c)return table.find(c.bee.Traits or{},'Gifted')~=nil end}\n"..
        "local function blueQuotaActive(s)return Policy.blueQuotaReady(s)end\n"..
        "local function ensureRollTask(p)H.task={x=p.target.x,y=p.target.y,DiscoveryMythic=p.discoveryMythic}end\n"..
        source.."\nreturn mythicDiscoveryStep\nend"))()
    local passed=0
    local function check(v,m)assert(v,m);passed+=1 end
    do
        local source=assert(runtime:match("(local function discoveryOwnedJelly%(s%).-)\nlocal function jellyBatchReady"))
        local make=assert(loadstring("return function(H,Policy)local discoveryLease=H.lease;local player={UserId=1};local game={JobId='job'};local function hive()return H.hive end;local Report=H.report;local MythicDiscovery=H.M;local function scan()return {}end;local Types={};local Config={Layout50=true};"..source.." return discoveryOwnedJelly end"))()
        local funded=true
        local H={lease={StarTreatFunded=true,Owner=1,Job='job',Hive='hive',Phase='acquire'},hive={Name='hive'},
            report={Progression={DiscoveryPreparation=true,ReservedItems={RoyalJelly=10}}},M={fundedSSA=function()return funded end}}
        local ready=make(H,P)
        check(not ready({Eggs={RoyalJelly=90}}),"Bulk legacy Auto Jelly objective cannot touch a crafting jelly reservation")
        check(not ready({Eggs={RoyalJelly=10}}),"Crafting jelly reservation is held")
        H.report.Progression.ReservedItems.RoyalJelly=0
        check(ready({Eggs={RoyalJelly=90}}),"Funded SSA can use90unreserved jelly below normal10k without seeding admission")
        funded=false;check(not ready({Eggs={RoyalJelly=90}}),"Lost funding revokes acquisition exception")
        H.lease.Phase='restore';check(ready({Eggs={RoyalJelly=90}}),"Mandatory original-blue restoration may finish with owned jelly after40")
        H.lease.Job='foreign';check(not ready({Eggs={RoyalJelly=90}}),"Foreign lease cannot gain admission")
        H.lease.Job='job';H.lease.StarTreatFunded=false;check(not ready({Eggs={RoyalJelly=90}}),"Ordinary discovery batches remain unchanged")
    end
    do
        local part=assert(runtime:match("(local function supremeStarFundingStopped%(s%).-)\nlocal function discoverySnapshot"))
        local make=assert(loadstring("return function(env,player,AmuletPolicy,workspace,Reqs,loadModule) "..part.." return supremeStarFundingStopped end"))()
        local requirements={};local present=true;local env={};local ready=false;local fail=false
        local worker=make(env,{UserId=1},{read=function(a)return a end},
            {Toys={FindFirstChild=function()return {FindFirstChild=function()if present then return requirements end end}end}},
            {Check=function(s,r)check(r==requirements,"Use actual SSA generator requirements");if fail then error("unavailable")end;return ready end},function(v)return v end)
        check(not worker({}),"Unmet actual SSA requirements retain funding")
        fail=true;check(not worker({}),"Unknown SSA requirement result never fabricates eligibility");fail=false
        present=false;check(not worker({}),"Missing generator requirements do not unlock SSA");present=true
        ready=true;check(worker({})and env.FullHiveSSAFundingStop.Owner==1,"Verified actual eligibility stops funding")
        ready=false;check(worker({}),"Once available, later honey spending cannot resume discovery funding")
        env.FullHiveSSAFundingStop=nil
        check(worker({Amulets={Star={rank=5}}}),"Owned Supreme Star Amulet proves access")
    end
    for _,scenario in ipairs({"feed","early-gift","reject","changed-decision","tickets","overshoot","treat","unaffordable","acquire","ssa-ready","ssa-final-guard","ssa-feed-start","ssa-feed-travel","ssa-feed-dispatch"})do
        local H={M=M,Report={Actions=0,Progression={DiscoveryPreparation=true}},env={},Config={AutoPurchase=true,MaxActions=100},calls=0}
        local cell={x=1,y=1,bee={Type="Fuzzy",Traits={},Birth=9}}
        if scenario=="acquire"then cell.bee.Type="Tadpole"end
        local s={Honey=1000,UnlockedCells=44,Eggs={Pineapple=2500,Ticket=750},Honeycomb={x1={y1=cell.bee}}}
        H.current=s
        local action={kind="feed",name="Fuzzy",item="Pineapple",amount=2000,x=1,y=1}
        if scenario=="tickets" or scenario=="overshoot" or scenario=="treat" or scenario=="unaffordable"or scenario=="ssa-ready"or scenario=="ssa-final-guard"then action={kind="fund-star-treat",name="Fuzzy"}end
        local readyChecks=0;H.ssaReady=function()readyChecks+=1;return scenario=="ssa-ready"or scenario=="ssa-final-guard"and readyChecks>=4
            or scenario=="ssa-feed-start"or scenario=="ssa-feed-travel"and H.leased==true or scenario=="ssa-feed-dispatch"and H.dispatchReady==true end
        if scenario=="ssa-feed-dispatch"then H.afterPause=function()H.dispatchReady=true end end
        if scenario=="overshoot"then s.Eggs.Ticket=999 end
        if scenario=="treat"then s.Eggs.Ticket=1250 end
        if scenario=="unaffordable"then s.Honey=99 end
        if scenario=="acquire"then action={kind="acquire",name="Spicy"}end
        H.snapshot=function()
            if scenario=="changed-decision"and H.leased then return {kind="wait"},{cell},{}end
            return action,{cell},{discoveryPreparation=true,queueMaterialsReady=true}
        end
        H.acquire=function()H.leased=true end;H.move=function()end;H.near=function()end;H.release=function()H.leased=false end
        H.refresh=function()return s end
        H.invoke=function(_,baseline,x,y,item,amount,untilGifted)
            H.calls+=1
            check(H.leased and item=="Pineapple"and amount==2000 and untilGifted==false,"Feed uses serialized game quantity and no until-gifted flag")
            check(baseline.Inventory==2500 and baseline.Cells["1,1"].Type=="Fuzzy","Copied pre-request feeding baseline")
            H.env.FullHiveUncertain={FeedBefore=baseline}
            local used=scenario=="early-gift"and 5 or amount
            s.Eggs[item]-=used
            if scenario=="early-gift"then cell.bee.Traits={"Gifted"}end
            return s.Eggs[item],scenario~="reject",s.Honeycomb
        end
        H.reserve=function()return 0 end;H.package=function(item,amount)return {Type=item,Amount=amount}end
        H.Packages={GetCost=function()return {Category="Honey",Amount=100}end,CanPurchase=function()return true end,CanGive=function()return true end,PurchaseRequirements=function()end}
        H.Reqs={Check=function()return true end}
        H.buy=function(item,amount,shop,_,validate)
            if scenario=="ssa-final-guard"then check(not validate(s),"Post-travel SSA readiness cancels the pending funding purchase");return false end
            check(validate(s),"Fresh purchase validator passes")
            if scenario=="treat"then check(item=="StarTreat"and amount==1 and shop=="TicketShop","Funded tickets buy exactly one Star Treat")
            else check(item=="Ticket"and amount==500 and shop=="TicketDispenser","Ticket funding uses only500 even near1000")end
            H.bought=true;return true
        end
        local worker=factory(H);local p={candidates={cell},complete=true}
        local ok,did=pcall(worker,s,p)
        if scenario=="ssa-feed-start"or scenario=="ssa-feed-travel"or scenario=="ssa-feed-dispatch"then
            check(ok and not did and H.calls==0 and not H.leased,"SSA readiness blocks fruit feeding at start, after travel and immediately before dispatch")
        elseif scenario=="ssa-ready"or scenario=="ssa-final-guard"then check(ok and not did and not H.bought and H.calls==0,"SSA eligibility stops discovery funding before any purchase")
        elseif scenario=="reject"then check(not ok and H.env.FullHiveUncertain~=nil and H.calls==1,"Rejected feed stays unresolved and is never replayed")
        elseif scenario=="feed"or scenario=="early-gift"then
            check(ok and did and H.env.FullHiveUncertain==nil and not H.leased,"Verified feed clears only its own receipt and releases Atlas")
            check(H.Report.LastMythicFeed.Consumed==(scenario=="early-gift"and 5 or 2000),"Actual server consumption recorded")
        elseif scenario=="changed-decision"then check(ok and not did and H.calls==0 and not H.leased,"Changed resource decision aborts unsent feed")
        elseif scenario=="unaffordable"then check(ok and did and not H.bought,"Unaffordable500 pack waits")
        elseif scenario=="acquire"then check(ok and did and H.env.FullHiveDiscoveryLease.Original=="Tadpole"and H.env.FullHiveDiscoveryLease.Mythic=="Spicy"and H.calls==0,"Acquisition durably borrows an ungifted collector before spending")
        else check(ok and did and H.bought,"Funded fallback purchase completes")end
    end
    do
        local c={x=1,y=8,bee={Type="Bubble",Traits={},Birth=42}}
        local H={M=M,Report={Progression={DiscoveryPreparation=true,SSAFundedPriority=true}},env={},cells={c}}
        H.snapshot=function()
            return {kind="acquire",name="Spicy",starTreatFunded=true},H.cells,{discoveryPreparation=true,ssaFundedPriority=true}
        end
        local p={discoveryFirst=true,fundedPostStar=true,layout50=true,target={bee={Type="Baby"}}}
        local s={DiscGiftTypes={},Eggs={Ticket=1717,StarTreat=0}}
        local step=factory(H)
        check(step(s,p)and H.env.FullHiveDiscoveryLease.Original=="Bubble","A funded hunt takes priority over ordinary rebuild")
        local lease=H.env.FullHiveDiscoveryLease
        check(lease.x==1 and lease.y==8 and lease.StarTreatFunded and lease.Mythic=="Spicy","Funded collector retains exact coordinate and goal")
        H.Report.Progression.SSAFundedPriority=false
        local wait,why=step(s,p)
        check(wait and why:find("funding",1,true)and H.task==nil,"Lost funding blocks the next roll without redirecting the slot")
        H.Report.Progression.SSAFundedPriority=true
        c.bee={Type="Spicy",Traits={"Gifted"}}
        wait,why=step(s,p)
        check(wait and why:find("history",1,true)and lease.Phase=="acquire","Gifted target waits for fresh discovery receipt")
        s.DiscGiftTypes={1}
        check(step(s,p)and lease.Phase=="restore","Verified funded result still restores the borrowed Bubble")
        c.bee={Type="Bubble",Traits={}}
        check(step(s,p)and not H.env.FullHiveDiscoveryLease,"Only verified Bubble restoration releases the slot")
        s.DiscGiftTypes={}
        for _,key in ipairs({"FullHivePending","FullHiveUncertain","AutoHivePendingRequest","AutoHiveUncertain","FullHiveStarRunning","AutoGiftedStarRunning"})do
            H.env={[key]=true}
            local ok=pcall(factory(H),s,p)
            check(not ok and H.env[key]and not H.env.FullHiveDiscoveryLease,"Unresolved work cannot create a funded lease: "..key)
        end
    end
    -- Auto Jelly controller state is tested in test_auto_jelly_controller.
    local lease={Owner=1,Job="job",Hive="hive",x=1,y=1,Original="Tadpole",Mythic="Spicy",Phase="acquire"}
    local H={M=M,lease=lease,env={FullHiveDiscoveryLease=lease},Report={Progression={DiscoveryPreparation=true}},cells={{x=1,y=1,bee={Type="Spicy",Traits={"Gifted"}}}}}
    local step=factory(H)
    check(step({DiscGiftTypes={1}},{})==true and lease.Phase=="restore","Fresh confirmed gifted discovery transitions to restoration without a spend")
    H.cells[1].bee={Type="Tadpole",Traits={}}
    check(step({DiscGiftTypes={1}},{})==true and H.env.FullHiveDiscoveryLease==nil and H.Report.LastMythicRestoration.Type=="Tadpole","Original species receipt closes lease before another discovery")
    local wrong={M=M,lease={Owner=2},Report={},env={}}
    local did,why=factory(wrong)({}, {})
    check(did and why:find("another hive/session",1,true),"Foreign lease blocks work instead of selecting another coordinate")
    do
        local lease={Owner=1,Job='job',Hive='hive',x=1,y=1,Original='Tadpole',Mythic='Spicy',Phase='acquire',Rolled=false}
        local H={M=M,lease=lease,blueReady=true,env={FullHiveDiscoveryLease=lease},Report={},cells={{x=1,y=1,bee={Type='Tadpole',Traits={}}}}}
        check(factory(H)({DiscGiftTypes={}},{})==false and lease.Phase=='acquire','Blue rebuild readiness alone cannot repeatedly abort an unrolled discovery lease')
    end
    return {passed=passed}
end
