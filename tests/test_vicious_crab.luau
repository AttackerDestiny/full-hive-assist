return function(Q,createSwitch,source)
    local passed=0
    local function check(v,m) assert(v,m);passed+=1 end
    local cells={{x=4,y=5,bee={Type="Vicious",Birth=100,Lvl=10,Bond=1330152,Traits={}}}}
    check(not Q.motherComplete({},{}),"Missing final completion never inferred from inactive quests")
    check(not Q.motherComplete(nil,{}),"Unknown completion fails closed")
    check(not Q.motherComplete({"The Family Final"},nil),"Unknown active quests fail closed")
    check(not Q.motherComplete({"The Family Final"},{{npc="Mother Bear",active=true}}),"Active Mother Bear retains treat priority")
    check(Q.motherComplete({"The Family Final"},{}),"Final completed quest proves the main Mother Bear chain")
    check(Q.viciousTarget(true,cells,342722,4000000,1).amount==266985,"Cap feed at level 12 and keep surplus treats")
    local target,saving=Q.viciousTarget(true,cells,100,4000000,1)
    check(not target and saving.required==266985 and saving.held==100,"Insufficient owned Treats wait for a full single feed")
    check(not Q.viciousTarget(true,cells,266984,4000000,1),"One Treat short cannot begin feeding")
    check(Q.viciousTarget(true,cells,266985,4000000,1).amount==266985,"Exact full deficit qualifies one feed")
    check(Q.viciousTarget(true,cells,342722,4000000,1.2).amount==222488,"Gifted Puppy bonus reduces feed")
    check(not Q.viciousTarget(false,cells,100,4000000,1),"Unfinished Mother Bear blocks feed")
    for _,owned in ipairs({-1,0,0.5,math.huge})do check(not Q.viciousTarget(true,cells,owned,4000000,1),"Invalid or empty treats never spend")end
    check(not Q.viciousTarget(true,{},100,4000000,1),"Missing Vicious never feeds another bee")
    check(not Q.viciousTarget(true,{cells[1],cells[1]},100,4000000,1),"Ambiguous Vicious fails closed")
    cells[1].bee.Lvl=12;cells[1].bee.Bond=4000002
    check(Q.viciousTarget(true,cells,0,4000000,1).ready,"Level 12 enables crab without treats")
    local button={checked=false};local config={killcrab=false};local calls=0
    local api={Set=function(on) calls+=1;config.killcrab=on;button.checked=on end}
    local tables={{["Auto Coconut Crab"]=api}}
    local values={config,button}
    local worker=createSwitch({tables=function()return tables end,values=function()return values end,
        isButton=function(v)return v==button end,checked=function(b)return b.checked end,
        clock=function()return 0 end,wait=function()error("Unexpected delayed confirmation")end})
    check(not worker("Auto Kill Coconut Crab",true,false) and calls==0,"Inspection cannot mutate")
    check(worker("Auto Kill Coconut Crab",true,true) and calls==1,"Enable uses Atlas Set and confirms config plus UI")
    check(worker("Auto Kill Coconut Crab",true,true) and calls==1,"Already enabled is idempotent")
    local confirmed,why=worker("Auto Kill Coconut Crab",true,false)
    check(confirmed and why==nil,"Confirmed success never reports an error reason")
    check(worker("Auto Kill Coconut Crab",false,true) and calls==2,"Same API supports verified off state")
    check(not worker("Auto Oil",true,true) and calls==2,"Unrequested switches cannot change")
    tables[2]={["Auto Coconut Crab"]={Set=function()error("Must not call")end}}
    check(not worker("Auto Kill Coconut Crab",true,true) and calls==2,"Ambiguous API fails closed")
    tables[2]=nil;button.checked=true
    check(not worker("Auto Kill Coconut Crab",true,true) and calls==2,"Config UI mismatch cannot toggle")
    button.checked=false
    local callback=function()end
    local fallback=createSwitch({tables=function()return tables end,
        values=function(f)return f==callback and {config,button} or {} end,
        buttons=function()return {button} end,connections=function()return {{Function=callback}}end,
        isButton=function(v)return v==button end,checked=function(b)return b.checked end,
        clock=function()return 0 end,wait=function()error("Unexpected delayed confirmation")end})
    check(fallback("Auto Kill Coconut Crab",true,true) and calls==3,"Virtualized setter uses verified live GUI callback binding")
    do
        local reads=0;local anchor={}
        local cached=createSwitch({anchor=function()return anchor end,tables=function()reads+=1;return tables end,
            values=function()return {config,button}end,isButton=function(v)return v==button end,checked=function(v)return v.checked end,
            clock=function()return 0 end,wait=function()error('Unexpected delayed confirmation')end})
        check(cached('Auto Kill Coconut Crab',true,true),'Cache initial binding is verified')
        for _=1,100 do check(cached('Auto Kill Coconut Crab',true,true),'Cached checks read real config and UI')end
        check(reads==1,'One hundred stable checks do not repeat garbage-collector discovery')
        anchor={};check(cached('Auto Kill Coconut Crab',true,true)and reads==2,'New Atlas anchor rediscovers the switch')
        button.checked=false;check(not cached('Auto Kill Coconut Crab',true,true),'Mismatched cached UI fails closed')
        button.checked=config.killcrab
    end
    local fireflySource=assert(source:match("(    function R.fireflies%(s%).-)\n    function R.goldEggReserve"))
    local makeFirefly=assert(loadstring("return function(H,env,state,player,game,pending,sparklesObjective,clock) local R={};local os={clock=clock,time=function()return 99 end};"
        ..fireflySource.." return R.fireflies,state end"))()
    do
        local env,state={},{};local objective={quest="Glory Of Goo",index=8,current=41,goal=200}
        local enabled=false;local calls={};local now=10
        local H={Config={AutoQuestAssist=true,DryRun=false},setAtlasFireflies=function(value)
            calls[#calls+1]=value;local before=enabled;enabled=value;return before,enabled
        end}
        local fireflies=makeFirefly(H,env,state,{UserId=7},{PlaceId=1537690962,JobId="job"},function()return false end,
            function()return objective end,function()return now end)
        check(fireflies({})and enabled and env.FullHiveFirefliesAssistOwner.Quest=="Glory Of Goo",
            "Incomplete Sparkles objective enables Fireflies and records assistant ownership")
        check(not fireflies({})and #calls==1,"Already-on assistant-owned Fireflies are not repeatedly toggled")
        objective=nil;now=14
        check(fireflies({})and not enabled and env.FullHiveFirefliesAssistOwner==nil
            and state.Fireflies=="Sparkles task finished · Farm Fireflies OFF",
            "Completed Sparkles objective disables only the switch this assistant enabled")
    end
    do
        local env,state={},{};local objective={quest="Quest",index=2,current=1,goal=2}
        local enabled=true;local calls=0
        local H={Config={AutoQuestAssist=true,DryRun=false},setAtlasFireflies=function(value)
            calls+=1;local before=enabled;enabled=value;return before,enabled
        end}
        local fireflies=makeFirefly(H,env,state,{UserId=7},{PlaceId=1537690962,JobId="job"},function()return false end,
            function()return objective end,function()return 10 end)
        check(not fireflies({})and env.FullHiveFirefliesAssistOwner==nil,"A pre-enabled user setting is not claimed by the assistant")
        objective=nil
        check(not fireflies({})and enabled and calls==1,"Completion preserves a Fireflies setting that was already on")
    end
    do
        local env={FullHiveFirefliesAssistOwner={Owner=7,Place=1537690962,Job="job"}}
        local state={};local enabled=true;local now=10;local calls=0;local blocked=true
        local H={Config={AutoQuestAssist=true,DryRun=false},setAtlasFireflies=function(value)
            calls+=1;local before=enabled;if value then enabled=true elseif not blocked then enabled=false end
            return before,enabled
        end}
        local fireflies=makeFirefly(H,env,state,{UserId=7},{PlaceId=1537690962,JobId="job"},function()return blocked end,
            function()return nil end,function()return now end)
        check(not fireflies({})and env.FullHiveFirefliesAssistOwner~=nil and enabled,
            "Pending work defers disable and preserves ownership")
        blocked=false;now=14
        check(fireflies({})and not enabled and env.FullHiveFirefliesAssistOwner==nil,
            "Deferred completion disables the assistant-owned switch after pending work clears")
        local stale={FullHiveFirefliesAssistOwner={Owner=7,Place=1537690962,Job="old-job"}}
        enabled=true;calls=0
        fireflies=makeFirefly(H,stale,state,{UserId=7},{PlaceId=1537690962,JobId="job"},function()return false end,
            function()return nil end,function()return 20 end)
        check(not fireflies({})and enabled and calls==0 and stale.FullHiveFirefliesAssistOwner==nil,
            "An old-job ownership marker never changes the current server switch")
    end
    -- Exercise the actual background worker with copied state and fake remotes.
    local segment=assert(source:match("(    local function treatMultiplier%(s%).-)\n    function R.level"))
    local make=assert(loadstring("return function(H,Q,BeeStats,questFacts,pending,clone,key,finish) local R={};local env=H.env;local report=H.Report;local state={};"..segment.." return R end"))()
    local function copy(t)local o={};for k,v in pairs(t)do o[k]=type(v)=="table"and copy(v)or v end;return o end
    local function fixture(mode)
        local bee={Type="Vicious",Birth=100,Lvl=10,Bond=3999900,Traits={}}
        local stats={Quests={Active={},Completed={"The Family Final"}},Eggs={Treat=40},Honeycomb={x4={y5=bee}},Amulets={}}
        local env={};local fed,switched,finished=0,0,0;local before
        local H={env=env,Report={},Config={AutoQuestAssist=true},checkStop=function()end,
            scan=function(s)return{{x=4,y=5,bee=s.Honeycomb.x4.y5}}end,
            refresh=function()return stats end,hiveFloor=function()return "hive"end,near=function()end,
            assertAtlasPaused=function()end,release=function()end,
            move=function()
                if mode=="changed"then bee.Birth=101 end
                if mode=="stock-changed"then stats.Eggs.Treat=9 end
            end,
            crabSwitch=function()switched+=1;return true,nil,true end}
        H.invokeFeed=function(b,x,y,item,count)
            check(x==4 and y==5 and item=="Treat" and count==10,"Exact Vicious coordinate and capped owned feed")
            before=b;fed+=1;env.FullHiveUncertain={FeedBefore=b}
            stats.Eggs.Treat-=count;bee.Bond+=count*10;bee.Lvl=mode=="under-level"and 11 or 12
            if mode=="uncertain"then return nil,false end
            return stats.Eggs.Treat,true
        end
        if mode=="stopped"then env.FullHiveStop=true end
        if mode=="ready"then bee.Lvl=12;bee.Bond=4000000 end
        if mode=="short"then stats.Eggs.Treat=9 end
        if mode=="exact"then stats.Eggs.Treat=10 end
        local worker=make(H,Q,{LvlToTotalBond=function()return 4000000 end},function()return{}end,
            function()return mode=="pending"end,copy,function(t)return table.concat(t,",")end,
            function()finished+=1;env.FullHiveUncertain=nil end)
        local ok,acted=pcall(worker.vicious,stats)
        return ok,acted,fed,switched,finished,env,before,worker,stats
    end
    local ok,acted,fed,switched,finished,env,before,worker,stats=fixture()
    check(ok and acted and fed==1 and finished==1 and switched==0,"Feed completes before crab enable")
    check(before.Treats==40 and before.Cells[1].bee.Bond==3999900,"Receipt baseline copied before mutation")
    check(not worker.vicious(stats) and stats.Eggs.Treat==30,"Next fresh pass enables crab without more feed")
    for _,mode in ipairs({"stopped","pending","changed","short","stock-changed"})do
        ok,acted,fed,switched=fixture(mode)
        check(ok and not acted and fed==0 and switched==0,"Stop pending or changed coordinate cannot spend")
    end
    ok,acted,fed,switched,finished,env=fixture("uncertain")
    check(not ok and fed==1 and finished==0 and env.FullHiveUncertain.FeedBefore,"Uncertain feed retains copied receipt")
    ok,acted,fed,switched,finished,env=fixture("under-level")
    check(not ok and fed==1 and finished==0 and env.FullHiveUncertain.FeedBefore,"A feed falling short of12 cannot be accepted or retried")
    ok,acted,fed,switched,finished=fixture("exact")
    check(ok and acted and fed==1 and finished==1 and switched==0,"Exact owned full deficit sends one feed only")
    ok,acted,fed,switched=fixture("ready")
    check(ok and not acted and fed==0 and switched==1,"Existing level 12 enables Atlas only")
    -- Exercise the real quest-assist Basic Egg purchase branch with a receipt.
    check(source:find('if(a.mode~="own"or a.item=="Basic")and assistQuest(a,s)then return true end',1,true)~=nil,
        "Background dispatcher runs the Basic Egg own objective after higher-priority work")
    local ownSegment=assert(source:match("(    local function assistQuest%(a,s%).-)\n    function R.inspect"))
    local ownFactory=assert(loadstring("return function(H,Q,env,report,player,pending,matchingQuest,finish) local state={};local function generate()error('unexpected generator')end;local activeNames={};local Actives={};local A={};local function onField()return true end;local function event()error('unexpected active item')end;"..ownSegment.." return assistQuest,state end"))()
    local function basicPurchase(mode)
        local env={};local stats={Honey=20000000,Eggs={Basic=mode=="owned"and 1 or 0}}
        local calls,moves,finished=0,0,0;local active=true;local package={Category="Eggs",Type="Basic",Amount=1}
        local H={env=env,Report={},Config={DryRun=false,AutoPurchase=mode~="disabled",HoneyReserve=0},
            fixedShopPackage=function(item,amount,shop)
                if mode=="option"then error("No verified option")end
                check(item=="Basic"and amount==1 and shop=="EggDispenser","Only one Basic Egg from EggDispenser is allowed")
                return package
            end,
            Packages={GetCost=function()return{Category="Honey",Amount=10000000}end,
                CanPurchase=function()return true end,CanGive=function()return true end},
            Funds={check=function()return mode~="funds"end},honeyReserve=function()return 0 end,
            move=function()moves+=1;if mode=="quest-changed"then active=false end end,
            shopFloor=function(name)check(name=="EggDispenser","Use Basic Egg dispenser");return "egg-floor"end,
            near=function()end,refresh=function()return stats end,release=function()end,assertAtlasPaused=function()end,
            Events={ItemPackageEvent="ItemPackageEvent"},
            invoke=function(remote,verb,pkg)
                calls+=1;check(remote=="ItemPackageEvent"and verb=="Purchase"and pkg==package,"Use the verified package purchase remote")
                env.FullHiveUncertain={Kind="quest-buy-basic-egg"}
                if mode=="uncertain"then return false end
                stats.Eggs.Basic+=1;return true
            end}
        local function matching(fresh,a)return active and a.quest=="A Breath Of Blue"and a.item=="Basic"
            and (fresh.Eggs.Basic or 0)==0 end
        local function finish(receipt,fresh)
            check(receipt==env.FullHiveUncertain and fresh.Eggs.Basic==1,"Verify owned Basic Egg receipt")
            env.FullHiveUncertain=nil;finished+=1
        end
        local assist,state=ownFactory(H,{},env,{}, {},function()return false end,matching,finish)
        local ok,acted=pcall(assist,{quest="A Breath Of Blue",item="Basic",mode="own",remaining=1},stats)
        return ok,acted,calls,moves,finished,env,stats,state
    end
    local ok,acted,calls,moves,finished,ownEnv,ownStats,ownState=basicPurchase("success")
    check(ok and acted and calls==1 and moves==1 and finished==1 and ownStats.Eggs.Basic==1
        and ownState.Quest=="A Breath Of Blue: Basic Egg ready for donation","Purchase and verify exactly one quest Basic Egg")
    for _,mode in ipairs({"disabled","funds","owned","quest-changed","option"})do
        ok,acted,calls,moves,finished,ownEnv,ownStats=basicPurchase(mode)
        check(ok and not acted and calls==0 and finished==0,"Do not buy without quest, funds, AutoPurchase, or an exact shop option: "..mode)
    end
    ok,acted,calls,moves,finished,ownEnv=basicPurchase("uncertain")
    check(not ok and calls==1 and finished==0 and ownEnv.FullHiveUncertain,"Uncertain Basic Egg purchase preserves receipt and cannot retry")
    local ownSegment=assert(source:match("(    local function assistQuest%(a,s%).-)\n    function R.inspect"))
    local ownFactory=assert(loadstring("return function(H,Q,env,report,player,pending,matchingQuest,finish) local state={};local function generate()error('unexpected generator')end;local activeNames={};local Actives={};local A={};local function onField()return true end;local function event()error('unexpected active item')end;"..ownSegment.." return assistQuest,state end"))()
    local function basicPurchase(mode)
        local env={};local stats={Honey=20000000,Eggs={Basic=mode=="owned"and 1 or 0}}
        local calls,moves,finished=0,0,0;local active=true;local package={Category="Eggs",Type="Basic",Amount=1}
        local H={env=env,Report={},Config={DryRun=false,AutoPurchase=mode~="disabled",HoneyReserve=0},
            fixedShopPackage=function(item,amount,shop)
                if mode=="option"then error("No verified option")end
                check(item=="Basic"and amount==1 and shop=="EggDispenser","Only one Basic Egg from EggDispenser is allowed")
                return package
            end,
            Packages={GetCost=function()return{Category="Honey",Amount=10000000}end,
                CanPurchase=function()return true end,CanGive=function()return true end},
            Funds={check=function()return mode~="funds"end},honeyReserve=function()return 0 end,
            move=function()moves+=1;if mode=="quest-changed"then active=false end end,
            shopFloor=function(name)check(name=="EggDispenser","Use Basic Egg dispenser");return "egg-floor"end,
            near=function()end,refresh=function()return stats end,release=function()end,assertAtlasPaused=function()end,
            Events={ItemPackageEvent="ItemPackageEvent"},
            invoke=function(remote,verb,pkg)
                calls+=1;check(remote=="ItemPackageEvent"and verb=="Purchase"and pkg==package,"Use the verified package purchase remote")
                env.FullHiveUncertain={Kind="quest-buy-basic-egg"}
                if mode=="uncertain"then return false end
                stats.Eggs.Basic+=1;return true
            end}
        local function matching(fresh,a)return active and a.quest=="A Breath Of Blue"and a.item=="Basic"
            and (fresh.Eggs.Basic or 0)==0 end
        local function finish(receipt,fresh)
            check(receipt==env.FullHiveUncertain and fresh.Eggs.Basic==1,"Verify owned Basic Egg receipt")
            env.FullHiveUncertain=nil;finished+=1
        end
        local assist,state=ownFactory(H,{},env,{}, {},function()return false end,matching,finish)
        local ok,acted=pcall(assist,{quest="A Breath Of Blue",item="Basic",mode="own",remaining=1},stats)
        return ok,acted,calls,moves,finished,env,stats,state
    end
    local ok,acted,calls,moves,finished,ownEnv,ownStats,ownState=basicPurchase("success")
    check(ok and acted and calls==1 and moves==1 and finished==1 and ownStats.Eggs.Basic==1
        and ownState.Quest=="A Breath Of Blue: Basic Egg ready for donation","Purchase and verify exactly one quest Basic Egg")
    for _,mode in ipairs({"disabled","funds","owned","quest-changed","option"})do
        ok,acted,calls,moves,finished,ownEnv,ownStats=basicPurchase(mode)
        check(ok and not acted and calls==0 and finished==0,"Do not buy without quest, funds, AutoPurchase, or an exact shop option: "..mode)
    end
    ok,acted,calls,moves,finished,ownEnv=basicPurchase("uncertain")
    check(not ok and calls==1 and finished==0 and ownEnv.FullHiveUncertain,"Uncertain Basic Egg purchase preserves receipt and cannot retry")
    return {passed=passed}
end
