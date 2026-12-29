return function(M)
    local passed=0
    local function check(v,m)assert(v,m);passed+=1 end
    local function clone(t)local out={};for k,v in pairs(t)do out[k]=type(v)=="table" and clone(v)or v end;return out end
    do
        local cells={}
        for i,name in ipairs({'Music','Baby','Shy','Diamond','Lion'})do cells[i]={x=i,y=1,bee={Type=name,Traits={'Gifted'}}}end
        local s={Eggs={Star=0}}
        check(not M.unlocked({earned=2},s,cells,45,nil,false,nil,false,false),'Ordinary accounts retain Demon prerequisite')
        check(M.unlocked({earned=2},s,cells,45,nil,false,nil,false,true),'Explicit Demon waiver admits completed post-Star account')
        table.remove(cells,1)
        check(not M.unlocked({earned=2},s,cells,45,nil,false,nil,false,true),'Demon waiver cannot bypass another missing gift')
    end
    do
        local s={Eggs={Star=2,Oil=3},Honeycomb={},DiscGiftTypes={}}
        local text=M.status(s,{},nil,{DiscoveryPreparation=false},nil,{history={earned=0,mother=false,panda=false},capacity=40})
        check(text:find('Mother Bear',1,true)and text:find('Panda Bear',1,true),'Status names both missing reward quests')
        check(text:find('40/44',1,true)and text:find('2 remaining Star Egg',1,true),'Status names capacity and held eggs')
        text=M.status(s,{},nil,{DiscoveryPreparation=true,QueueMaterialsReady=false,QueueMaterialRequirements={Oil=10}},nil,{})
        check(text:find('Oil 3/10 (missing 7)',1,true),'Status shows actual material deficit')
    end
    do
        local l={Owner=1,Job="job",Hive="Hive3",x=4,y=4,Mythic="Fuzzy",Original="Tadpole",Phase="acquire",Rolled=true}
        local admission={Amount=40000};local t={Owner=1,Job="job",Hive="Hive3",x=4,y=4,DiscoveryMythic="Fuzzy",Reason="ssa-mythic-acquire",Rolled=true,Admission=admission}
        check(not M.beginRestore(l,t,true)and l.Phase=="acquire"and t.DiscoveryMythic=="Fuzzy","Pending request never transitions restoration")
        t.x=3;check(not M.beginRestore(l,t,false)and l.Phase=="acquire","Wrong cell task fails closed")
        t.x=4;check(M.beginRestore(l,t,false),"Idle unfinished task transitions without waiting for an impossible new request")
        check(l.Phase=="restore"and t.DiscoveryMythic=="Tadpole"and t.Reason=="ssa-mythic-restore","Same task now restores original species")
        check(t.x==4 and t.y==4 and t.Admission==admission and t.Rolled,"Coordinate admission and request history retained")
    end
    local types,cells={},{}
    local legends={"Music","Baby","Shy","Diamond","Lion","Demon"}
    local function add(name,rarity,gifted)
        types[name]=types[name]or{ID=name.."Id",Rarity=rarity}
        cells[#cells+1]={x=#cells+1,y=1,bee={Type=name,Traits=gifted and {"Gifted"}or{},Birth=#cells+10}}
    end
    for _,name in ipairs(legends)do add(name,"Legendary",true)end
    for _,name in ipairs(M.order)do types[name]={ID=name.."Id",Rarity="Mythic"}end
    local stats={Eggs={Star=0},DiscGiftTypes={},UnlockedCells=44}
    local history={earned=2,used=0}
    check(M.unlocked(history,stats,cells,44),"A0 unlocks after six gifted Legendaries")
    history.used=2
    check(M.unlocked(history,stats,cells,44,{Phase="complete"}),"A1 unlocks after completed rebuild")
    local lionBee=cells[5].bee
    lionBee.Traits={}
    check(not M.unlocked(history,stats,cells,44),"Missing gifted Lion blocks ordinary discovery entry")
    check(M.unlocked(history,stats,cells,44,nil,false,nil,true),"Funded Lion-only exception can pass the Lion entry check")
    cells[6].bee.Traits={}
    check(not M.unlocked(history,stats,cells,44,nil,false,nil,true),"Lion exception never waives gifted Demon")
    cells[6].bee.Traits={"Gifted"};lionBee.Traits={"Gifted"}
    check(not M.unlocked(history,stats,cells,44,{Phase="rebuild"}),"A1 incomplete rebuild stays blocked")
    check(not M.unlocked({earned=1},stats,cells,44),"Both quests required")
    check(not M.unlocked(history,stats,cells,43),"Late route requires44 slots")
    stats.Eggs.Star=2;check(not M.unlocked(history,stats,cells,44),"Unused Star Eggs block feeding");stats.Eggs.Star=0
    cells[1].bee.Traits={};check(not M.unlocked(history,stats,cells,44),"All six gifted Legendary goals required");cells[1].bee.Traits={"Gifted"}
    local d={discoveryPreparation=true,queueMaterialsReady=true,reservedItems={}}
    do
        local s=clone(stats);s.Amulets={Star={Type="Supreme Star Amulet",Mods={}}};s.Eggs.Pineapple=5000
        check(M.plan(s,cells,types,{}).kind=="complete","Equipped SSA finishes discovery even with no preparation flag")
        check(M.status(s,types,nil,{},nil):find("equipped",1,true)~=nil,"SSA UI overrides the misleading post-Star preparation fallback")
        check(M.status(s,types,{Action='feed',Type='Fuzzy'},{DiscoveryPreparation=true,QueueMaterialsReady=false},nil):find("feeding stopped",1,true)~=nil,"Fresh SSA UI overrides stale feeding/material status")
        check(M.status(s,types,nil,{}, {Original='Tadpole'}):find("restoring borrowed Tadpole",1,true)~=nil,"SSA completion does not conceal mandatory borrowed-cell restoration")
        check(M.plan(stats,cells,types,{ssaAvailable=true}).kind=='complete','Verified SSA availability stops discovery before material/quest gates')
        local t,history={},{}
        for i=1,40 do t['Bee'..i]={ID=i};history[#history+1]=i end
        check(M.plan({DiscGiftTypes=history,Eggs={}},cells,t,{}).kind=='complete','Forty verified distinct types stop fruit hunting without needing all six gifted Mythics')
        history[40]=39
        check(M.completion({DiscGiftTypes=history},t)==nil,'Duplicate discovery entries cannot invent forty types')
    end
    check(M.plan(stats,cells,types,{}).kind=="wait","Preparation flag required")
    d.queueMaterialsReady=false;check(M.plan(stats,cells,types,d).kind=="wait","All queued gear materials required");d.queueMaterialsReady=true
    check(M.plan(stats,cells,types,d).kind=="acquire","No normal Mythic requests ordinary safe-slot acquisition")
    for _,name in ipairs(M.order)do
        local h=clone(cells);h[#h+1]={x=7,y=1,bee={Type=name,Traits={},Birth=100}}
        local s=clone(stats);for _,other in ipairs(M.order)do if other~=name then s.DiscGiftTypes[#s.DiscGiftTypes+1]=types[other].ID end end
        local item=M.fruit[name];s.Eggs[item]=4000
        local a=M.plan(s,h,types,d)
        check(a.kind=="feed" and a.name==name and a.item==item and a.amount==2000,"Correct2000 favorite fruit for "..name)
        for _,count in ipairs({1,37,1999})do
            s.Eggs[item]=count;check(M.plan(s,h,types,d).kind=="wait","Sub-2000 fruit stock waits for "..name)
        end
        s.Eggs[item]=2000;a=M.plan(s,h,types,d)
        check(a.kind=="feed"and a.amount==2000,"Exactly 2000 fruit qualifies for "..name)
        s.Eggs[item]=4000
        local reserve={discoveryPreparation=true,queueMaterialsReady=true,reservedItems={[item]=2500}}
        check(M.plan(s,h,types,reserve).kind=="wait","Crafting reservations can reduce stock below 2000")
        s.Eggs[item]=4500;a=M.plan(s,h,types,reserve)
        check(a.kind=="feed"and a.amount==2000,"Exactly 2000 unreserved fruit qualifies")
        s.Eggs[item]=0;s.Eggs.StarTreat=1
        a=M.plan(s,h,types,d)
        check(a.kind=="feed" and a.item=="StarTreat" and a.amount==1,"Owned Star Treat fallback for "..name)
        types.Festive={ID="FestiveId",Rarity="Event"};h[#h+1]={x=8,y=1,bee={Type="Festive",Traits={}}}
        check(M.plan(s,h,types,d).kind=="wait","Normal Event blocks Mythic Star Treat")
        s.Eggs[item]=2000
        check(M.plan(s,h,types,d).item==item,"Fruit remains available while Events need gifts")
        h[#h].bee.Traits={"Gifted"};s.Eggs[item]=0
        check(M.plan(s,h,types,d).item=="StarTreat","All Event types gifted releases Mythic Star Treat")
    end
    stats.DiscGiftTypes={Spicy=true,[types.Vector.ID]=true,types.Precise.ID,"Tadpole","Buoyant","Fuzzy"}
    check(M.plan(stats,cells,types,d).kind=="complete","History accepts names IDs and boolean maps")
    stats.DiscGiftTypes=nil;check(M.plan(stats,cells,types,d).kind=="wait","Unknown discovery history blocks spending")
    local h={{x=1,y=1,bee={Type="Fuzzy",Traits={},Birth=5}},{x=2,y=1,bee={Type="Music",Traits={"Gifted"},Birth=6}}}
    local s={Eggs={Pineapple=2500},UnlockedCells=44,Honeycomb={x1={y1=clone(h[1].bee)},x2={y1=clone(h[2].bee)}}}
    local a={item="Pineapple",amount=2000,name="Fuzzy",x=1,y=1}
    local b=M.feedBaseline(s,h,a);s.Eggs.Pineapple=500
    local ok,n=M.validateFeed(b,500,true,s.Honeycomb,s)
    check(ok and n==2000,"Full fruit feed receipt validates")
    local wrong=clone(s.Honeycomb);wrong.x1.y1.Type="Vector"
    check(not M.validateFeed(b,500,true,wrong,s),"Conflicting response comb stays unresolved")
    s.Honeycomb.x1.y1.Type="Spicy";check(not M.validateFeed(b,500,true,s.Honeycomb,s),"Feeding never changes bee type");s.Honeycomb.x1.y1.Type="Fuzzy"
    s.Honeycomb.x2.y1.Traits={};check(not M.validateFeed(b,500,true,s.Honeycomb,s),"Other gifted bees remain protected");s.Honeycomb.x2.y1.Traits={"Gifted"}
    check(not M.validateFeed(b,500,false,s.Honeycomb,s),"Rejected feeding is unresolved")
    s.Eggs.Pineapple=2499
    check(not M.validateFeed(b,2499,true,s.Honeycomb,s),"Partial feed without gift is unresolved")
    s.Honeycomb.x1.y1.Traits={"Gifted"}
    check(M.validateFeed(b,2499,true,s.Honeycomb,s),"Server early stop on gifted outcome is accepted")
    s.Eggs.StarTreat=1;a.item="StarTreat";a.amount=1;h[1].bee.Traits={};s.Honeycomb.x1.y1.Traits={}
    b=M.feedBaseline(s,h,a);s.Eggs.StarTreat=0
    check(not M.validateFeed(b,0,true,s.Honeycomb,s),"Star Treat requires a confirmed gift")
    s.Honeycomb.x1.y1.Traits={"Gifted"};check(M.validateFeed(b,0,true,s.Honeycomb,s),"Star Treat gift receipt validates")
    s.Honeycomb.x1.y1.Birth=99;check(not M.validateFeed(b,0,true,s.Honeycomb,s),"Same-coordinate replacement cannot validate a feed")
    check(not M.eventsGifted({{bee={Type="Cobalt",Traits={}}}},{Cobalt={Rarity="Event"}}),"Retained Cobalt takes Event-first Star Treat priority")
    check(M.eventsGifted({{bee={Type="Gummy",Traits={}}}},{Gummy={Rarity="Event"}}),"Unprotected Gummy does not block Mythic gifting")
    check(not M.eventsGifted({{bee={Type="Tabby",Traits={}}}},{Tabby={Rarity="Event"}}),"Other Events retain first priority for Star Treats")
    local borrowed={{x=1,y=1,bee={Type="Tadpole",Traits={},Birth=12}},
        {x=2,y=1,bee={Type="Buoyant",Traits={"Gifted"},Birth=13}},
        {x=3,y=1,bee={Type="Buoyant",Traits={},Birth=14}}}
    check(M.borrow(borrowed,function(n)check(n==2,"Only ungifted blue Mythics enter random pool");return 2 end)==borrowed[3],"Random choice may select either species")
    check(M.borrow({borrowed[2]})==nil,"Never borrow a gifted blue Mythic")
    local lease={x=1,y=1,Original="Tadpole",Birth=12,Mythic="Spicy",Phase="acquire",Rolled=false}
    local function lp()return {keep={["1,1"]=true,["2,1"]=true},protected={["1,1"]=true,["2,1"]=true},temporary={},complete=true}end
    local p=lp();M.applyLease(p,borrowed,lease,{})
    check(p.target==borrowed[1]and not p.keep["1,1"]and p.protected["2,1"]and p.mode=="off","Release only exact normal borrowed cell")
    borrowed[1].bee.Traits={"Gifted"};p=lp();M.applyLease(p,borrowed,lease,{})
    check(p.target==nil and p.discoveryBlocked~=nil,"Gifted initial collector cannot be sacrificed")
    borrowed[1].bee={Type="Spicy",Traits={"Gifted"},Birth=19};lease.Phase="restore"
    p=lp();M.applyLease(p,borrowed,lease,{})
    check(not p.target,"No restoration overwrite without discovery confirmation")
    p=lp();M.applyLease(p,borrowed,lease,{Spicy=true})
    check(p.target==borrowed[1]and p.discoveryMythic=="Tadpole"and p.mode=="off","Confirmed discovery restores original species at same cell")
    borrowed[1].bee={Type="Tadpole",Traits={},Birth=20};p=lp();M.applyLease(p,borrowed,lease,{Spicy=true})
    check(not p.target and p.keep["1,1"],"Restored collector stays kept")
    borrowed[1].bee={Type="Baby",Traits={"Gifted"}};p=lp();M.applyLease(p,borrowed,lease,{Spicy=true})
    check(not p.target and p.discoveryBlocked~=nil,"Incidental force keep blocks further spending")
    borrowed[1].bee={Type="Buoyant",Traits={}};lease.Rolled=true;p=lp();M.applyLease(p,borrowed,lease,{Spicy=true})
    check(p.target==borrowed[1]and p.discoveryMythic=="Tadpole","Other normal blue Mythic remains an intermediate while restoring original species")
    borrowed[1].bee.Traits={"Gifted"};p=lp();M.applyLease(p,borrowed,lease,{Spicy=true})
    check(not p.target and p.discoveryBlocked~=nil,"Intermediate gifted blue Mythic remains protected")
    do
        local ft=clone(types);local history={}
        for i=1,38 do ft["Known"..i]={ID=100+i,Rarity="Rare"};history[#history+1]=100+i end
        local st={Eggs={StarTreat=1,Ticket=1672,RoyalJelly=90,Strawberry=9999},DiscGiftTypes=history}
        local hive={{x=1,y=1,bee={Type="Spicy",Traits={}}}}
        local decision={discoveryPreparation=true,queueMaterialsReady=false,reservedItems={}}
        check(M.fundedSSA(st,hive,ft,decision),"38discovered plus1StarTreat/1672tickets funds two SSA discoveries")
        local a=M.plan(st,hive,ft,decision)
        check(a.kind=="feed"and a.item=="StarTreat"and a.amount==1 and a.starTreatFunded,"Already funded SSA uses owned Star Treat without spending crafting fruit")
        check(M.plan(st,{},ft,decision).kind=="acquire","Funded SSA can hunt a missing normal Mythic before materials finish")
        decision.reservedItems.Ticket=673
        check(not M.fundedSSA(st,hive,ft,decision),"Reserved tickets cannot fund the last two types")
        check(M.plan(st,hive,ft,decision).kind=="wait","Underfunded account retains combined-material gate")
        decision.reservedItems={};st.Eggs.StarTreat=0;st.Eggs.Ticket=2000
        check(M.plan(st,hive,ft,decision).kind=="fund-star-treat","Existing2000tickets can buy the two Star Treats, no honey packs")
        st.Eggs.Ticket=1999;check(not M.fundedSSA(st,hive,ft,decision),"One-ticket-short does not invent a funded plan")
        st.Eggs.StarTreat=1;st.Eggs.Ticket=1000
        ft.Tabby={ID=999,Rarity="Event"};hive[#hive+1]={x=2,y=1,bee={Type="Tabby",Traits={}}}
        check(not M.fundedSSA(st,hive,ft,decision),"Ungifted Event still owns Star Treat priority")
        hive[2].bee.Traits={"Gifted"};check(M.fundedSSA(st,hive,ft,decision),"Gifted Events release funded SSA discovery")
        ft.Known39={ID=139};history[#history+1]=139;ft.Known40={ID=140};history[#history+1]=140
        check(not M.fundedSSA(st,hive,ft,decision),"Stop funded SSA discovery at40unique types")
    end
    local collector={x=1,y=1,bee={Type="Frosty",Traits={},Birth=80}}
    local giftedCollector={x=2,y=1,bee={Type="Bubble",Traits={"Gifted"},Birth=81}}
    check(M.borrow({collector,giftedCollector})==nil,"Collector borrowing remains explicitly gated")
    check(M.borrow({collector,giftedCollector},nil,true)==collector,"Authorized normal collector fallback never borrows gifted collector")
    local blue={x=3,y=1,bee={Type="Buoyant",Traits={},Birth=82}}
    check(M.borrow({collector,blue},nil,true)==blue,"Prefer existing normal blue borrowing before collector fallback")
    local normalLease={Owner=1,Job="j",Hive="h",x=1,y=1,Original="Frosty",Birth=80,Mythic="Fuzzy",Phase="acquire",Rolled=false}
    local h={collector,giftedCollector};local p={keep={["2,1"]=true},protected={["2,1"]=true},temporary={}}
    M.applyLease(p,h,normalLease,{})
    check(p.target==collector and p.protected["2,1"],"Collector lease releases only the exact normal coordinate")
    collector.bee={Type="Fuzzy",Traits={"Gifted"},Birth=83}
    check(M.beginRestore(normalLease,nil,false),"Collector lease enters mandatory restoration after confirmed discovery")
    p={keep={["1,1"]=true,["2,1"]=true},protected={["1,1"]=true,["2,1"]=true},temporary={}}
    M.applyLease(p,h,normalLease,{Fuzzy=true})
    check(p.target==collector and p.discoveryMythic=="Frosty","Confirmed gifted target restores original collector at same coordinate")
    collector.bee={Type="Frosty",Traits={},Birth=84}
    p={keep={},protected={},temporary={}};M.applyLease(p,h,normalLease,{Fuzzy=true})
    check(p.target==nil,"Either restored normal or gifted original collector completes restoration")
    local lt,lh={},{}
    for _,name in ipairs(M.order)do lt[name]={ID=name,Rarity="Mythic"}end
    for i=1,36 do lt["Seen"..i]={ID=1000+i};lh[#lh+1]=1000+i end
    local ls={Eggs={StarTreat=2,Ticket=2000},DiscGiftTypes=lh}
    local ld={discoveryPreparation=true,reservedItems={}}
    check(M.canFundMissingMythics(ls,{},lt,ld),"Two Star Treats and 2000 tickets fund four missing discoveries")
    ld.reservedItems.Ticket=1
    check(not M.canFundMissingMythics(ls,{},lt,ld),"Reserved tickets cannot fund a bypass")
    ld.reservedItems={};ls.DiscGiftTypes={}
    for i=1,33 do ls.DiscGiftTypes[#ls.DiscGiftTypes+1]=1000+i end
    for i=1,5 do ls.DiscGiftTypes[#ls.DiscGiftTypes+1]=M.order[i]end
    check(not M.canFundMissingMythics(ls,{},lt,ld),"Enough missing Mythic types must exist to actually reach 40")
    do
        local h={ready=true,earned=2,used=2}
        local bees=clone(cells)
        bees[6]={x=1,y=8,bee={Type="Bubble",Birth=12,Traits={}}}
        local st={Eggs={Star=0,StarTreat=0,Ticket=1717},DiscGiftTypes={}}
        local t=clone(types)
        t.Bubble={ID="BubbleId",Rarity="Epic"}
        for i=1,34 do t["Known"..i]={ID=100+i,Rarity="Rare"};table.insert(st.DiscGiftTypes,100+i)end
        for _,name in ipairs({"Demon","Vector","Precise","Tadpole","Buoyant"})do
            table.insert(st.DiscGiftTypes,t[name].ID)
        end
        local quote={reservedItems={Ticket=717},queueMaterialsReady=false}
        local function funded()return M.fundedPostStar(h,st,bees,45,nil,t,quote)end
        check(not M.unlocked(h,st,bees,45,nil,false,M.discovered(st,t)),"Test03 lacks a current gifted Demon")
        check(M.unlocked(h,st,bees,46,nil,true,M.discovered(st,t)),"Existing 46-slot historical credit remains available")
        check(funded()and not quote.discoveryPreparation,"39/40 with exactly 1000 free tickets bypasses composition without changing the quote")
        check(M.fundedPostStar(h,st,bees,43,{Phase="complete"},t,quote),"Verified funded completion may precede the ordinary 44 slot gate")
        check(not M.fundedPostStar(h,st,bees,45,{Phase="rebuild"},t,quote),"Active Star work retains priority")
        quote.discoveryPreparation=true
        local a=M.plan(st,bees,t,quote)
        check(a.kind=="acquire"and a.name=="Spicy"and a.starTreatFunded,"Funded target wins before the gear queue")
        local text=M.status(st,t,{Action="acquire",Type=a.name},{DiscoveryPreparation=true,DiscoveryFundedException=true,QueueMaterialsReady=false},nil)
        check(text:find("SSA discovery first",1,true)and text:find("Spicy",1,true),"Funded display identifies the actual hunt")
        st.Eggs.Ticket=1716
        check(not funded()and M.plan(st,bees,t,quote).kind=="wait","999 free tickets keeps normal requirements")
        table.remove(st.DiscGiftTypes)
        st.Eggs.StarTreat=1;st.Eggs.Ticket=1717
        check(funded(),"38/40 accepts one held Star Treat and one affordable purchase")
        quote.reservedItems.StarTreat=1
        check(not funded(),"Reserved treat cannot fund the gap")
        quote.reservedItems.StarTreat=nil
        st.Eggs.Star=1;check(not funded(),"A held Star Egg is never skipped");st.Eggs.Star=0
        h.ready=false;check(not funded(),"Unverified Star history cannot grant priority");h.ready=true
        h.used=1;check(not funded(),"A single recorded use does not finish both Star Eggs");h.used=2
        quote.ssaAvailable=true;check(not funded(),"Existing SSA eligibility ends the shortcut");quote.ssaAvailable=nil
        bees[6].bee.Traits={"Gifted"};check(not funded(),"No safe target means no new borrowing")
        bees[6].bee={Type="Spicy",Traits={}}
        check(funded()and M.plan(st,bees,t,quote).item=="StarTreat","A missing Mythic already in the hive can be gifted directly")
        bees[6].bee={Type="Looker",Traits={}}
        quote.discoveryLease={Phase="acquire",x=1,y=8,Mythic="Spicy"}
        check(funded(),"Intermediate species retains the exact borrowed coordinate")
        quote.discoveryLease.x=2;check(not funded(),"Lost borrowed coordinate cannot redirect the hunt")
        quote.discoveryLease.x=1
        table.insert(st.DiscGiftTypes,t.Buoyant.ID);table.insert(st.DiscGiftTypes,t.Spicy.ID)
        check(not funded()and M.plan(st,bees,t,quote).kind=="complete","40 unique discoveries stops priority and feeding")
    end
    return {passed=passed}
end
