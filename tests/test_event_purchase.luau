return function(P,runtime)
    local source=assert(runtime:match("(local function eventAction%(s,cells,p,mythicOnly%).-)\nlocal function giftedBasic"))
    local make=assert(loadstring("return function(Policy,buy,scan,rollTask,progression,Packages,fixedShopPackage,hiveHoneyReserve,Types,spend,Report,env)\n"
        .."local Config={AutoPurchase=true};local EggTypes={Get=function() return {TicketCost=500} end};local function mode()if progression and progression.onMode then progression.onMode()end end\n"
        .."Report=Report or {};env=env or {};local MythicDiscovery={fundedSSA=function()return false end}\n"
        ..source.."\nreturn eventAction\nend"))()
    local cells={{x=1,y=1,bee={Type="Basic",Traits={}}}}
    local plan={starter=true,candidates=cells,keep={},protected={},temporary={}}
    local stats={Eggs={Ticket=500}}
    local purchases=0
    local worker=make(P,function(item,amount,shop,_,validate)
        assert(item=="TabbyBee" and amount==1 and shop=="TicketShop")
        assert(validate(stats))
        assert(not validate({Eggs={Ticket=499}}))
        assert(not validate({Eggs={Ticket=500,TabbyBee=1}}))
        purchases+=1
        return true
    end,function() return cells end,{x=1,y=1},{
        allowsEventPurchase=function(_,currency,cost) return currency=="Ticket" and cost==500 end,
    })
    assert(worker(stats,cells,plan) and purchases==1,"Starter Bee can buy during an active roll lease")
    assert(not worker({Eggs={Ticket=499}},cells,plan) and purchases==1,"Event buy order holds tickets for Tabby")
    assert(P.eventGumdropPack(1499,1000)==nil,"Gummy holds tickets below 1500 Gumdrops")
    assert(P.eventGumdropPack(1500,333)==nil,"Gummy waits for the full fixed-pack budget")
    local gumdrops,tickets=1500,334
    while gumdrops<2500 do
        local pack=assert(P.eventGumdropPack(gumdrops,tickets))
        assert(pack==3 or pack==30 or pack==300,"Only actual shop packs are used")
        gumdrops+=pack;tickets-=pack/3
    end
    assert(gumdrops==2502 and tickets==0,"Only the smallest attainable top-up is bought")
    local purchaseSource=assert(runtime:match("(local function buy%(item,amount,shop,inventoryCeiling,validatePurchase%).-)\nlocal function refill"))
    local purchase=assert(loadstring("return function()\nlocal function postStarRebuild()return false end\n"
        .. 'local stats={Eggs={Ticket=503}};local env={};local Config={AutoPurchase=true,MaxActions=10};local Report={Actions=0};local Events={};local background={allowsHive=function()return false end};local function acquire() end;local function move()end;local function near()end;local function release()end;local function shopFloor()end;local function refresh()return stats end;local function hiveHoneyReserve()return 0 end;local function fixedShopPackage(item)return {Type=item}end;local EggTypes={Get=function()return {TicketCost=500}end};local function invoke(_,_,pack)stats.Eggs[pack.Type]=1;stats.Eggs.Ticket-=500;return true end\n'
        ..purchaseSource.."\nreturn buy,stats\nend"))()
    local buy,live=purchase()
    assert(not buy("PuppyBee",1,"TicketShop",nil,function()return false end) and live.Eggs.Ticket==503,
        "Failed event validation sends no purchase")
    assert(not buy("PuppyBee",1,"TicketShop") and live.Eggs.Ticket==503,
        "Ordinary purchases retain the background priority check")
    assert(buy("PuppyBee",1,"TicketShop",nil,function(s)return s.Eggs.Ticket>=500 end)
        and live.Eggs.PuppyBee==1 and live.Eggs.Ticket==3,"Validated ticket spending proceeds during Star Amulet honey priority")
    local events={}
    for i,name in ipairs({"Tabby","Gummy","Festive","Cobalt","Vicious","Puppy"}) do
        events[i]={x=i,y=1,bee={Type=name,Traits=i==1 and {} or {"Gifted"}}}
    end
    local balance={Honey=999,Eggs={Ticket=750}}
    local action
    local fund=make(P,function(item,n,shop,_,validate)
        assert(validate(balance));action={item,n,shop};return true
    end,function() return events end,nil,nil,{
        GetCost=function() return {Category="Honey",Amount=1000} end,
        PurchaseRequirements=function()end,CanPurchase=function()return true end,CanGive=function()return true end,
    },function(item,n) return {Type=item,Amount=n} end,function() return 0 end)
    local readyPlan={candidates={},keep={},protected={}}
    assert(not fund(balance,events,readyPlan) and not action,"Unaffordable 500-ticket pack waits")
    balance.Honey=1000
    assert(fund(balance,events,readyPlan) and action[1]=="Ticket" and action[2]==500 and action[3]=="TicketDispenser",
        "Star Treat funding buys only the 500-ticket option")
    balance.Eggs.Ticket=1250
    assert(fund(balance,events,readyPlan) and action[1]=="StarTreat" and action[2]==1,"Stops funding once 1000 tickets are available")
    events[#events+1]={x=7,y=1,bee={Type="Photon",Traits={}}}
    for _,c in ipairs(events)do if c.bee.Type=="Tabby"then c.bee.Traits={"Gifted"}end end
    local giftedPhoton=false
    local allEvents=make(P,function()error("Owned Star Treat should be used before purchases")end,function()return events end,nil,nil,nil,nil,nil,
        {Photon={Rarity="Event"},Cobalt={Rarity="Event"}},function()giftedPhoton=true;return {}end)
    assert(not allEvents({Eggs={StarTreat=1}},events,readyPlan)and not giftedPhoton,"Unlisted Photon never receives Event gifting")
    local remaining={}
    for i,name in ipairs({"Tabby","Gummy","Festive","Vicious","Puppy"})do remaining[i]={x=i,y=1,bee={Type=name,Traits={"Gifted"}}}end
    local cobaltBuys=0
    local noCobalt=make(P,function(item,amount,shop,_,validate)
        assert(item=="CobaltBee"and amount==1 and shop=="TicketShop");cobaltBuys+=1;return true
    end,function()return remaining end,nil,nil,nil,nil,nil,
        {Cobalt={Rarity="Event"}},function(c,item)assert(c.bee.Type=="Cobalt"and item=="StarTreat");return true end)
    assert(noCobalt({Eggs={Ticket=1000,StarTreat=1}},remaining,readyPlan)and cobaltBuys==1,"Missing Cobalt is automatically purchased")
    remaining[#remaining+1]={x=6,y=1,bee={Type="Cobalt",Traits={}}}
    assert(noCobalt({Eggs={Ticket=1000,StarTreat=1}},remaining,readyPlan),"Normal Cobalt receives a Star Treat")
    remaining[#remaining].bee.Traits={"Gifted"};assert(not noCobalt({Honey=1e15,Eggs={Ticket=1000}},remaining,readyPlan),"Gifted Cobalt needs no additional Star Treat")
    table.remove(remaining)
    local hatched=false
    local ownedEgg=make(P,function()error("Owned egg must not be rebought")end,function()return remaining end,nil,
        {hatchEvent=function(_,egg,name)assert(egg=="CobaltBee"and name=="Cobalt");hatched=true;return true end},nil,nil,nil,{})
    assert(ownedEgg({Eggs={CobaltBee=1}},remaining,readyPlan)and hatched,"Existing Cobalt egg hatching remains independent of disabled purchases")
    local mythicCalls=0
    local inventory={Eggs={Mythic=1}}
    local mythic=make(P,function()error("No purchase needed")end,function()return cells end,nil,
        {hatchEvent=function()return false,nil,false end,eventCurrency=function()return 0 end},nil,nil,nil,{},
        function(c,item,validate,_,expected)
            assert(item=="Mythic"and expected=="Mythic"and validate(c,cells,plan,inventory))
            mythicCalls+=1;return true
        end)
    assert(mythic(inventory,cells,plan,true)and mythicCalls==1,"Owned Mythic Egg uses a guarded safe slot during rebuild")
    plan.keep[P.key(cells[1])]=true
    assert(not mythic(inventory,cells,plan,true)and mythicCalls==1,"Protected cells cannot receive a Mythic Egg")
    do
        events[1].bee.Traits={}
        assert(P.eventGiftTarget(events)==events[1],"An ungifted Tabby would otherwise receive the Star Treat")
        local blocked=make(P,function()error('No buy during crafting reserve')end,function()return events end,nil,
            {allowsHive=function()return false end,eventCurrency=function()return nil end,allowsEventPurchase=function()return false end,onMode=function()error('Blocked owned Star Treat must not move to set mode')end},nil,nil,nil,
            {Tabby={Rarity='Event'}},function()error('Blocked Star Treat must not travel/spend')end)
        assert(not blocked({Eggs={StarTreat=1}},events,readyPlan),'Reserved Royal Jelly priority rejects Star Treat before mode/travel')
    end
    do
        local held={x=2,y=8,Reason="ssa-mythic-acquire"}
        local gummy={x=3,y=8,bee={Type="Bear",Traits={}}}
        local cells={gummy};for i,name in ipairs({"Tabby","Vicious","Festive","Cobalt"})do cells[#cells+1]={x=i,y=1,bee={Type=name,Traits={"Gifted"}}}end;local p={layout50=true,candidates={},keep={[P.key(gummy)]=true},protected={[P.key(gummy)]=true}}
        local stats={Eggs={Ticket=1000}};local n=0;local env={}
        local worker=make(P,function(item,amount,shop,_,validate)
            assert(item=="StarTreat"and amount==1 and validate(stats));n+=1;return true
        end,function()return cells end,held,{inspect=function()return {reservedItems={}}end,eventCurrency=function(s)return s.Eggs.Ticket end,allowsHive=function()return true end,allowsEventPurchase=function()return false end},
            nil,nil,nil,{Bear={Rarity="Event"}},nil,{Progression={DiscoveryPreparation=true}},env)
        assert(worker(stats,cells,p)and n==1,"SSA task can buy Event Star Treat without retiring its roll coordinate")
        stats.Eggs.Ticket=499;assert(not worker(stats,cells,p)and n==1,"Below500 cannot reach native ticket quote or buy during SSA")
        stats.Eggs.Ticket=1000;env.FullHiveUncertain={};assert(not worker(stats,cells,p)and n==1,"Unresolved receipt blocks parallel Event funding")
        assert(held.x==2 and held.y==8 and held.Reason=="ssa-mythic-acquire","Parallel Event work preserves exact task")
    end
    do
        local retained={}
        for i,name in ipairs({"Tabby","Festive","Vicious","Cobalt"})do retained[i]={x=i,y=1,bee={Type=name,Traits={"Gifted"}}}end
        local blocked=make(P,function()error("Disabled Puppy/Gummy acquisition must not buy anything")end,function()return retained end,nil,
            {hatchEvent=function()error("Disabled Puppy/Gummy eggs must not hatch")end},nil,nil,nil,{})
        assert(not blocked({Eggs={Ticket=10000000,Gumdrops=10000000,Stinger=10000000,GummyBee=1,PuppyBee=1}},retained,readyPlan),
            "Disabled Events neither buy/claim nor hatch owned eggs even with sufficient resources")
        assert(not P.eventAcquisitionAllowed("Gummy")and not P.eventAcquisitionAllowed("Puppy"),"Both requested acquisition exclusions apply")
        assert(P.eventAcquisitionAllowed("Tabby")and P.eventAcquisitionAllowed("Festive")and P.eventAcquisitionAllowed("Vicious"),"Other automatic Event acquisitions remain enabled")
    end
    local extra=0
    do
        local occupied={}
        for i,name in ipairs({"Tabby","Festive","Cobalt","Vicious"})do occupied[i]={x=i,y=1,bee={Type=name,Traits={"Gifted"}}}end
        while #occupied<42 do local i=#occupied+1;occupied[i]={x=i,y=1,bee={Type="Bubble",Traits={}}}end
        local buys=0;local live={Eggs={Ticket=1000}}
        local w=make(P,function(item,amount,shop,_,validate)
            assert(item=="PuppyBee"and amount==1 and shop=="TicketShop"and validate(live))
            local last=table.remove(occupied);assert(not validate(live),"Final purchase recheck rejects lost43rd bee");occupied[#occupied+1]=last
            buys+=1;return true
        end,function()return occupied end,nil,nil,nil,nil,nil,{})
        assert(not w(live,occupied,readyPlan)and buys==0,"42 bees cannot buy Puppy");extra+=1
        occupied[43]={x=43,y=1,bee={Type="Bubble",Traits={}}}
        assert(w(live,occupied,readyPlan)and buys==1,"Exactly43 occupied bees unlock Puppy acquisition");extra+=2
    end
    for _,bear in ipairs({false,true})do
        local list={};local types={}
        for i,name in ipairs(bear and {"Bear","Tabby","Vicious","Festive","Cobalt","Puppy","Gummy"}or{"Tabby","Vicious","Festive","Cobalt","Puppy","Gummy"})do
            list[i]={x=i,y=1,bee={Type=name,Traits={}}};types[name]={Rarity="Event"}
        end
        local gifted={};local worker=make(P,function()error("Owned Star Treat is used first")end,function()return list end,nil,nil,nil,nil,nil,types,
            function(c,item,validate)
                assert(item=="StarTreat"and validate(c,list,{layout50=true,keep=(function()local k={};for _,v in ipairs(list)do if v.bee.Type~="Puppy"then k[P.key(v)]=true end end;return k end)()}))
                gifted[#gifted+1]=c.bee.Type;c.bee.Traits={"Gifted"};return true
            end)
        for _=1,bear and 6 or 5 do assert(worker({Eggs={StarTreat=1}},list,readyPlan));extra+=1 end
        assert(table.concat(gifted,",")==table.concat(P.eventGiftOrder(list),","),"Actual gifting dispatcher follows Bear-dependent order");extra+=1
    end
    return {passed=32+extra}
end
