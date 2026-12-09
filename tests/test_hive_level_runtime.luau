return function(source,P)
    local body=assert(source:match('(    local function fullHiveLevelPlan%(s%).-)\n    local function viciousTarget'))
    local make=assert(loadstring('return function(H) local report,env=H.Report,H.env;local R={};local BeeStats={LvlToTotalBond=function()return 1000 end};local BeeTypes={Get=function()return {}end};local function treatMultiplier()return 1.2 end;local pending=H.pending;local finish=H.finish;'..body..' return R end'))()
    local passed=0;local function check(v,m)assert(v,m);passed+=1 end
    for _,scenario in ipairs({'saving','purchase','changed-budget','wrong-quote','feed','under-level','pending','complete','below50'})do
        local cells={};local s={Honey=500000,Eggs={Treat=0},UnlockedCells=50,Totals={Purchases={Eggs={Treat=100}}},Honeycomb={}}
        for i=1,50 do local x,y=(i-1)%5+1,math.floor((i-1)/5)+1;local b={Type='Cool',Birth=i,Lvl=14,Bond=990,Traits={}};s.Honeycomb['x'..x]=s.Honeycomb['x'..x]or{};s.Honeycomb['x'..x]['y'..y]=b;cells[i]={x=x,y=y,bee=b}end
        if scenario=='saving'then s.Honey=499999 end
        if scenario=='feed'or scenario=='under-level'then s.Eggs.Treat=50;s.Honey=0 end
        if scenario=='complete'then for _,c in ipairs(cells)do c.bee.Lvl=15;c.bee.Bond=1000 end end
        if scenario=='below50'then s.UnlockedCells=49;table.remove(cells)end
        local H={LevelPolicy=P,env={},Report={Actions=0,Phase="hive-leveling",Activity="Feeding Diamond to level 15 (1 bees remaining)"},Config={HoneyReserve=0,AutoPurchase=true,MaxActions=100},buys=0,feeds=0,moves=0}
        H.pending=function()return H.env.FullHiveUncertain or scenario=='pending'end
        H.scan=function()return cells,s.UnlockedCells end;H.refresh=function()return s end
        H.move=function()H.moves+=1;if scenario=='changed-budget'then s.Honey=0 end end
        H.near=function()end;H.release=function()H.released=true end;H.checkStop=function()end;H.assertAtlasPaused=function()end
        H.shopFloor=function()return {}end;H.hiveFloor=function()return {}end
        H.customShopPackage=function(item,amount,shop)check(item=='Treat'and shop=='TreatShop','Only native Treat custom purchase');return {Amount=amount}end
        H.Packages={GetCost=function(pkg)return {Category='Honey',Amount=P.treatCost(pkg.Amount,100)+(scenario=='wrong-quote'and 1 or 0)}end,
            CanPurchase=function()return true end,CanGive=function()return true end,PurchaseRequirements=function()end}
        H.Reqs={Check=function()return true end}
        H.invokeLevelPurchase=function(before,pkg)H.buys+=1;check(before.Amount==50 and before.Cost==500000,'Entire affordable missing pool purchased exactly');H.env.FullHiveUncertain={TreatPurchaseBefore=before};s.Eggs.Treat+=pkg.Amount;return true end
        H.invokeFeed=function(before,x,y,item,amount,untilGifted)
            H.feeds+=1;check(item=='Treat'and amount==1 and untilGifted==false,'One exact full-level feed with flags off')
            H.env.FullHiveUncertain={FeedBefore=before};s.Eggs.Treat-=amount
            s.Honeycomb['x'..x]['y'..y].Lvl=scenario=='under-level'and 14 or 15;s.Honeycomb['x'..x]['y'..y].Bond=1002
            return s.Eggs.Treat,true,s.Honeycomb
        end
        H.finish=function(receipt)check(H.env.FullHiveUncertain==receipt,'Only owned receipt closes');H.env.FullHiveUncertain=nil;H.Report.Actions+=1 end
        local ok,did=pcall(make(H).fullHiveLevel,s)
        if scenario=='under-level'then check(not ok and H.env.FullHiveUncertain and H.feeds==1,'Under-level outcome stays uncertain without retry')
        elseif scenario=='purchase'then check(ok and did and H.buys==1 and H.feeds==0 and not H.env.FullHiveUncertain,'Verified whole-pool purchase reconciles')
        elseif scenario=='feed'then check(ok and did and H.feeds==1 and H.Report.LastHiveLevel15.Level==15,'Actual runtime verifies full target level')
        elseif scenario=='complete'or scenario=='below50'then check(ok and not did and H.feeds==0 and H.buys==0,'Ineligible/completed target yields ordinary progression')
        else check(ok and did and H.feeds==0 and H.buys==0,'Saving/pending/changed budget/quote never spends')end
        if scenario=='complete'then
            check(H.Report.FullHiveLevel15.Complete and H.Report.Phase=='waiting'and H.Report.Activity=='Whole hive is level 15; continuing progression','Completed hive clears stale feeding status without spending')
        end
    end
    return {passed=passed}
end
