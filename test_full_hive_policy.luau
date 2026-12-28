return function(P,T)
    local checked=0
    local function check(v,m) assert(v,m); checked=checked+1 end
    local n=0
    local function cell(t,g) n=n+1; return {x=n,y=1,bee={Type=t,Traits=g and {"Gifted"} or {}}} end
    local function ctx(slots,used,jelly) return {slots=slots,starUsed=used or 0,jelly=jelly or 10000,lateStarted=true,bubbleMaskOwned=slots>=40} end
    local function hive(list)
        local h={}
        for _,row in ipairs(list) do for _=1,row[2] do h[#h+1]=cell(row[1],row[3]) end end
        return h
    end
    check(P.stage(ctx(39))=="early","39 early")
    check(P.stage(ctx(40))=="mid","40 mid")
    check(P.stage(ctx(44))=="late","44 late")
    check(P.stage(ctx(50,1))=="late","No blue before two eggs")
    check(P.stage(ctx(49,2))=="blue","49 stays blue")
    check(P.stage(ctx(50,2))=="final","50 final")
    do
        local bees=hive({{"Spicy",1,false},{"Spicy",1,true},{"Brave",1,false}})
        local q=P.plan(bees,T,ctx(43,0))
        local kept,eligible,keptGifted=0,0,false
        for _,c in ipairs(bees)do if c.bee.Type=="Spicy"then
            if q.keep[P.key(c)]then kept+=1;keptGifted=keptGifted or P.gifted(c)
            else eligible+=1;check(not q.protected[P.key(c)],"Mid-stage extra Spicy is not protected")end
        end end
        check(kept==1 and eligible==1 and keptGifted,
            "Mid stage keeps exactly one Spicy and prefers its gifted copy")
        local zero=P.plan(hive({{"Brave",1,false}}),T,ctx(43,0));local needsSpicy=false
        for _,n in ipairs(zero.needs)do if n.name=="Spicy"and n.amount==1 then needsSpicy=true end end
        check(not needsSpicy,"Mid stage keeps an incidental Spicy but never hunts a missing one")
        local late=P.plan(bees,T,ctx(44,0));local lateProtected=0
        for _,c in ipairs(bees)do if c.bee.Type=="Spicy"and late.protected[P.key(c)]then lateProtected+=1 end end
        check(lateProtected==2,"The Spicy quota is limited to Mid stage; later legacy Mythic protection remains")
    end
    do
        local history={earned=2,usageKnown=true,used=0}
        do
            local bees=hive({{"Bubble",4,true},{"Frosty",4,true},{"Baby",4,true},{"Music",4,true},
                {"Shy",1,true},{"Diamond",1,true},{"Lion",1,true},{"Ninja",1,true},{"Carpenter",1,true},{"Tabby",25,false}})
            for _,used in ipairs({0,1,2})do
                local c=ctx(46,used);c.legendaryRoute="eggs";c.layout50=true;c.legendaryChoice=0
                local q=P.plan(bees,T,c)
                check(q.starLegendaryCollectors and q.legendaryHunt and q.target,"Held egg Legendary preparation releases four-copy collector forces")
                local kept={Bubble=0,Frosty=0}
                for _,b in ipairs(bees)do if kept[b.bee.Type]and q.keep[P.key(b)]then kept[b.bee.Type]+=1 end end
                check(kept.Bubble==1 and kept.Frosty==1,"Keep one gifted collector of each type for Star coverage")
                local task=P.startRollTask(q.target,bees,q)
                check(P.rollTaskSafe(task,q.target,bees,T,q),"Final guard accepts the selected fourth-copy collector")
                c.legendaryChoice=.999
                check(P.plan(bees,T,c).target.bee.Type~=q.target.bee.Type,"Random choice can select either collector species")
                local held=bees[1]
                check(not P.rollTaskSafe(P.startRollTask(held,bees,q),held,bees,T,q),"The reserved gifted coverage copy remains protected")
            end
            local waiting=ctx(46,0);waiting.legendaryRoute="waiting"
            local q=P.plan(bees,T,waiting)
            check(not q.starLegendaryCollectors,"No collector-force release without held-egg route")
        end
        check(P.legendaryRoute(history,2)=="eggs" and P.legendaryRoute(history,1)=="eggs","Both quests permit the Star route with one or two held eggs")
        history.used=1
        check(P.legendaryRoute(history,1)=="eggs","A verified first hatch leaves a one-egg continuation")
        history.used=2
        check(P.legendaryRoute(history,1)=="eggs","One held egg remains on preparation route after earlier recorded uses")
        check(P.stage({slots=46,starUsed=2,legendaryRoute="eggs"})=="late","Held Star Egg preparation precedes blue layout")
        for _,slots in ipairs({44,46,50})do
            local c=ctx(slots,2);c.legendaryRoute="eggs";c.layout50=true
            local q=P.plan(hive({{"Bubble",5,true},{"Frosty",5,true}}),T,c)
            local missing={};for _,need in ipairs(q.needs)do if need.gifted then missing[need.name]=true end end
            check(q.stage=="late"and not q.layout50,"Held egg prevents premature blue layout even with older hatch history")
            for _,name in ipairs(P.legendary)do check(missing[name],"Held egg requires missing gifted Legendary "..name)end
        end
        check(P.legendaryRoute(history,0)=="six" and P.legendaryRoute(history,2)=="waiting","No-egg route does not spend beyond the existing two-hatch budget")
        history.earned=1
        check(P.legendaryRoute(history,2)=="waiting" and P.legendaryRoute(history,0)=="waiting","Both quest completions are required")
        local cells=hive({{"Bubble",5,true},{"Tabby",28,false}})
        for _,case in ipairs({{44,0},{46,2},{50,2}}) do
            local context=ctx(case[1],case[2]);context.legendaryRoute="six"
            local q=P.plan(cells,T,context)
            local gifts={}
            for _,goal in ipairs(q.needs) do if goal.gifted then gifts[goal.name]=goal.amount end end
            for _,name in ipairs(P.noStarEggLegendary) do check(gifts[name]==1,"Missing one gifted "..name.." at "..case[1]) end
            check(not gifts.Carpenter and not gifts.Ninja and q.legendaryHunt and P.gifted(q.target),"Six-target route uses a safe collector and skips the other two Legendaries")
        end
    end
    do
        local cells=hive({{"Bubble",5,true},{"Frosty",5,true},{"Tabby",24,false}})
        local isolated=hive({{"Carpenter",1,true},{"Bubble",4,true},{"Frosty",4,true},{"Tabby",35,false}})
        local carpenter=isolated[1]
        for _,case in ipairs({{44,0},{46,2},{50,2}}) do
            local context=ctx(case[1],case[2]);context.legendaryRoute="six"
            local q=P.plan(isolated,T,context)
            check(not q.keep[P.key(carpenter)] and q.target==carpenter,"Zero-egg route selects the lone gifted Carpenter at "..case[1])
            check(q.legendaryHunt and q.mode=="gifted","Released Carpenter pursues the existing Legendary goals")
            local task=P.startRollTask(carpenter,isolated,q)
            check(P.rollTaskSafe(task,carpenter,isolated,T,q),"Unrolled Carpenter lease is eligible")
            task.Rolled=true
            check(not P.rollTaskDone(task,carpenter,isolated,T,q) and P.rollTaskSafe(task,carpenter,isolated,T,q),
                "A new gifted Carpenter result continues the same coordinate")
            check(q.protected[P.key(isolated[#isolated])],"Event protection remains active")
        end
        for _,route in ipairs({"eggs","waiting"}) do
            local context=ctx(44);context.legendaryRoute=route
            check(P.plan(isolated,T,context).keep[P.key(carpenter)],"Existing Carpenter keep for route "..route)
        end
        local before=ctx(43);before.legendaryRoute="six"
        local lastEvent=table.remove(isolated)
        check(P.plan(isolated,T,before).keep[P.key(carpenter)],"Before 44 slots the ordinary Carpenter keep applies")
        isolated[#isolated+1]=lastEvent
        local preparing=ctx(44);preparing.legendaryRoute="six";preparing.starPrepare=true
        local starPlan=P.plan(isolated,T,preparing)
        check(starPlan.keep[P.key(carpenter)] and P.giftedLimit("Carpenter","late",4,"six",true)==1,
            "Explicit Star preparation reserves required gifted Carpenter coverage")
        check(not P.plan(cells,T,ctx(43)).legendaryHunt,"Legendary hunt waits for the 44th unlocked slot")
        cells[#cells+1]=cell("Frosty",false)
        check(not P.plan(cells,T,ctx(44)).legendaryHunt,"A normal collector upgrade delays the Legendary hunt")
        table.remove(cells)
        local context=ctx(44)
        local q=P.plan(cells,T,context)
        local target=q.target
        check(q.legendaryHunt and q.mode=="gifted" and target and P.gifted(target),"Eligible gifted surplus starts the hunt")
        context.legendaryChoice=.99
        check(P.plan(cells,T,context).target.bee.Type~=target.bee.Type,"The choice can select a different eligible gifted surplus")
        check(P.rollItem(cells,{StarJelly=20},q)=="RoyalJelly","Legendary hunts use Royal Jelly")
        local task=P.startRollTask(target,cells,q)
        check(P.rollTaskSafe(task,target,cells,T,q),"The exact selected coordinate preserves four gifted copies of its type")
        for i,c in ipairs(cells) do
            if c~=target and c.bee.Type==target.bee.Type then table.remove(cells,i);break end
        end
        check(not P.rollTaskSafe(task,target,cells,T,P.plan(cells,T,context)),"Cannot roll the same collector if it becomes required")
    end
    do
        local kept,protected,safe=cell("Bubble",true),cell("Tabby",false),cell("Brave",false)
        local plan={candidates={kept,protected,safe},keep={[P.key(kept)]=true},protected={[P.key(protected)]=true}}
        check(P.basicReplacement(plan)==safe,"Gifted Basic replacement skips kept and protected cells")
        plan.candidates={kept,protected}
        check(P.basicReplacement(plan)==nil,"Gifted Basic waits when no safe replacement exists")
    end
    do
        local withoutMask=ctx(40)
        withoutMask.bubbleMaskOwned=false
        local withMask=ctx(35)
        withMask.bubbleMaskOwned=true
        local cells=hive({{"Brave",1},{"Baby",4},{"Music",4},{"Shy",3}})
        local before,after=P.plan(cells,T,withoutMask),P.plan(cells,T,withMask)
        for _,name in ipairs(P.mid) do
            local function hasGoal(plan)
                for _,need in ipairs(plan.needs) do if need.name==name and need.gifted then return true end end
                return false
            end
            check(not hasGoal(before) and hasGoal(after),"Bubble Mask, not capacity, activates the gifted goal for "..name)
        end
        check(P.rollItem(cells,{StarJelly=1},before)=="RoyalJelly" and P.rollItem(cells,{StarJelly=1},after)=="StarJelly",
            "Targeted Star Jelly waits for Bubble Mask ownership")
    end
    for _,slots in ipairs({25,35,40,42,43,44,45,46,47,48,49,50}) do
        local amount,pack=P.refill(slots)
        check(amount%pack==0,"Invalid refill increments")
    end
    do
        local amount,pack=P.refill(46)
        check(amount==10000 and pack==10000,"46-slot threshold and refill are10000")
        for _,case in ipairs({{45,10000},{47,40000},{48,40000},{49,40000},{50,500000}})do
            check(P.refill(case[1])==case[2],"Other stage thresholds retained at "..case[1])
        end
    end
    do
        local lease={StarTreatFunded=true,Phase="acquire"}
        local p={mode="off",discoveryMythic="Spicy",discoveryLease=lease}
        for _,refill in ipairs({10000,40000,500000})do
            check(P.autoJellyObjective(p,refill)=="gifted","Funded SSA hunt uses gifted Auto Jelly at "..refill)
            check(P.autoJellyObjective(p,refill,{DiscoveryMythic="Spicy",Mode="off"})=="gifted","Existing exact hunt task adopts gifted Auto Jelly without a coordinate change")
        end
        lease.Phase="restore"
        check(P.autoJellyObjective(p,10000)=="gifted"and P.autoJellyObjective(p,40000)=="gifted","Funded blue restoration also uses gifted Auto Jelly")
        lease.Phase="acquire";lease.StarTreatFunded=false
        check(P.autoJellyObjective(p,10000)=="off","Unfunded workflows retain existing objective")
    end
    do
        local p={mode="gifted",reason="fixed-targets",target=cell("Brave"),needs={
            {name="Music",gifted=true},{name="Bubble",gifted=true},{name="Music",gifted=true},
            {name="Shy",gifted=false},{name="Tabby"},{name="Basic"},{name="Unknown"},{name="Honey",amount=0}}}
        local function targets(task)return table.concat(P.jellyTargets(p,task,T),",")end
        check(targets({Goals={{name="Lion"}}})=="Bubble,Music,Shy","Names come from fresh deficits only, sorted and deduplicated")
        p.legendaryHunt=true
        check(targets()=="Music","Only missing gifted Legendary names during legendary hunt")
        p.legendaryHunt=false;p.mode="legendary"
        check(targets()=="Music,Shy","Legendary mode excludes lower rarities")
        p.mode="mythic"
        check(targets()=="","No matching objective means no targets")
        p.mode="gifted";p.reason="post-star-shy-quota"
        check(targets()=="Shy","Dedicated post-Star Shy goal")
        p.reason="post-star-honey-rebuild";p.needs={{name="Bubble",flexible=true}}
        check(targets()=="Bubble,Frosty","Flexible rebuild accepts either collector")
        p.needs={}
        check(targets()==""and targets({Reason="convert-flexible"})=="Bubble,Frosty","Empty needs never infer the displaced bee")
        p.discoveryLease={Phase="acquire",Mythic="Spicy",Original="Tadpole"}
        check(targets()=="Spicy","Only acquire the exact discovery type")
        p.discoveryLease.Phase="restore"
        check(targets()=="Tadpole"and targets({DiscoveryMythic="Spicy"})=="","Reject a stale discovery target at restoration")
        p.discoveryLease=nil;p.reason="gifted-collector"
        for _,flag in ipairs({"collectorFallback","basicOnly","quotaRolling"})do
            p[flag]=true
            check(targets()==""and P.autoJellyObjective(p,40000)=="off","Manual jelly for "..flag)
            p[flag]=nil
        end
        local recovery={Reason="gifted-collector-fallback"}
        check(targets(recovery)==""and P.autoJellyObjective(p,40000,recovery)=="off","Gifted collector recovery still uses manual rolls")
        p.mode="off";check(targets()=="","Manual objective never selects bees")
    end
    for _,bought in ipairs({0,10,74,75,90}) do
        local slow=0
        for i=0,199 do slow=slow+math.min(250000+10000*(bought+i),1000000) end
        check(P.jellyCost(bought,200)==slow,"Jelly ramp formula")
    end
    for _,slots in ipairs({25,35,40,44,46,49,50}) do
        local h={}
        for name,info in pairs(T) do
            if info.Rarity=="Event" or info.Rarity=="Mythic" then
                h[#h+1]=cell(name,false); h[#h+1]=cell(name,true)
            end
        end
        h[#h+1]=cell("Rascal",false)
        local plan=P.plan(h,T,ctx(slots,2))
        for _,c in ipairs(h) do
            if T[c.bee.Type].Rarity=="Event" or T[c.bee.Type].Rarity=="Mythic" then
                local midSpicy=c.bee.Type=="Spicy"and slots>=40 and slots<44
                local excludedEvent=T[c.bee.Type].Rarity=="Event"and not P.eventKeeps[c.bee.Type]
                check(excludedEvent or(c.bee.Type=="Fuzzy" and not P.gifted(c)) or midSpicy or plan.protected[P.key(c)],"Protected bee released outside explicit Event/Mythic exceptions: "..c.bee.Type)
                check(excludedEvent or(c.bee.Type=="Fuzzy" and not P.gifted(c)) or midSpicy or not plan.target or P.key(c)~=P.key(plan.target),"Protected bee targeted outside explicit Event/Mythic exceptions")
            end
        end
    end
    local h=hive({{"Bubble",4},{"Frosty",4},{"Ninja",2},{"Lion",1},{"Baby",4},{"Music",4},{"Shy",2}})
    local p=P.plan(h,T,ctx(35))
    check(p.target and p.target.bee.Type=="Lion","Lion replacement priority")
    h[#h+1]=cell("Rascal",false)
    p=P.plan(h,T,ctx(35))
    check(p.target and p.target.bee.Type=="Lion","Lion must precede generic safe bees")
    for _,c in ipairs(h) do if c.bee.Type=="Bubble" or c.bee.Type=="Frosty" or c.bee.Type=="Ninja" then
        check(p.keep[P.key(c)],"Collector minimum released")
    end end
    h=hive({{"Baby",4},{"Music",4},{"Shy",3},{"Bubble",5},{"Frosty",4},{"Ninja",2}})
    p=P.plan(h,T,ctx(35))
    check(not p.target,"Settled early collector hive keeps surplus collectors")
    h=hive({{"Baby",4},{"Music",4},{"Shy",2},{"Bubble",5},{"Frosty",4},{"Ninja",2}})
    p=P.plan(h,T,ctx(35))
    check(p.target and p.target.bee.Type=="Bubble","Surplus Bubble available for Shy")
    h=hive({{"Cool",3,true},{"Looker",3,true},{"Baby",4},{"Music",4},{"Shy",3},{"Bubble",5},{"Frosty",4},{"Ninja",2}})
    p=P.plan(h,T,ctx(40))
    local keptCool,keptLooker=0,0
    for _,c in ipairs(h) do
        if p.keep[P.key(c)] and P.gifted(c) and c.bee.Type=="Cool" then keptCool=keptCool+1 end
        if p.keep[P.key(c)] and P.gifted(c) and c.bee.Type=="Looker" then keptLooker=keptLooker+1 end
    end
    check(keptCool==1,"Failsafe keeps exactly one gifted Cool")
    check(keptLooker==1,"Failsafe keeps exactly one gifted Looker")
    local coolNeed=false
    for _,need in ipairs(p.needs) do if need.name=="Cool" then coolNeed=true end end
    check(not coolNeed,"Existing gifted Cool is skipped as a satisfied failsafe")
    h=hive({{"Baby",4},{"Music",2},{"Looker",1},{"Commander",1},{"Fire",3},{"Bubble",4},{"Frosty",4},{"Ninja",2}})
    p=P.plan(h,T,ctx(35))
    check(p.target and p.target.bee.Type=="Looker","A full placeholder hive must upgrade Looker to Music")
    h=hive({{"Baby",4},{"Music",4},{"Fire",3},{"Bubble",4},{"Frosty",4},{"Ninja",2}})
    p=P.plan(h,T,ctx(35))
    check(p.target and p.target.bee.Type=="Fire","A full placeholder hive must upgrade Fire to Shy")
    h=hive({{"Baby",4},{"Music",2},{"Looker",1,true},{"Commander",1,true},{"Fire",3},{"Bubble",4},{"Frosty",4},{"Ninja",2}})
    p=P.plan(h,T,ctx(35))
    check(p.target and p.target.bee.Type=="Fire","Unique gifted crit failsafes must survive placeholder upgrades")
        h=hive({{"Baby",4},{"Music",4},{"Shy",3},{"Spicy",1},{"Bubble",4},{"Frosty",4}})
    for _,name in ipairs(P.mid) do h[#h+1]=cell(name,true) end
    p=P.plan(h,T,ctx(40))
    check(p.reason=="convert-flexible","Force flexible can convert after fixed gifts")
    check(not P.gifted(p.target),"Conversion targets a normal")
        h=hive({{"Baby",4},{"Music",4},{"Shy",3},{"Spicy",1},{"Bubble",4,true},{"Frosty",4,true},{"Ninja",2}})
    for _,name in ipairs(P.mid) do h[#h+1]=cell(name,true) end
    h[#h+1]=cell("Basic",false)
    while #h<35 do h[#h+1]=cell("Tabby",false) end
    p=P.plan(h,T,ctx(40))
    check(p.target and p.target.bee.Type=="Basic" and p.basicCleanup and p.mode=="off","New mid-stage Basic gets one normal roll before gifted collector rolls")
    h=hive({{"Baby",4},{"Music",4,true},{"Diamond",4,true},{"Tadpole",4,true},{"Tadpole",6},{"Buoyant",17},{"Fuzzy",1,true}})
    p=P.plan(h,T,ctx(50,2))
    check(p.babyGoal==0,"Gifted Tad replaces normal Baby")
    for _,c in ipairs(h) do if c.bee.Type=="Baby" then check(not p.keep[P.key(c)],"Normal baby not released") end end
    h=hive({{"Tadpole",15},{"Buoyant",18},{"Baby",4},{"Music",4}})
    p=P.plan(h,T,ctx(46,2,9000))
    check(P.count(h,"Tadpole")==15,"Fixture")
    local protectedTad,protectedBuoy=0,0
    for _,c in ipairs(h) do if p.protected[P.key(c)] then
        if c.bee.Type=="Tadpole" then protectedTad=protectedTad+1 end
        if c.bee.Type=="Buoyant" then protectedBuoy=protectedBuoy+1 end
    end end
    check(protectedTad==15,"Low-jelly 15th Tad protected from rolling")
    check(protectedBuoy==17,"Buoyant cap")
    p=P.plan(h,T,ctx(46,2,26000)); protectedTad=0
    for _,c in ipairs(h) do if c.bee.Type=="Tadpole" and p.protected[P.key(c)] then protectedTad=protectedTad+1 end end
    check(protectedTad==14,"High-jelly 15th Tad safe")
    h=hive({{"Basic",1,true},{"Bumble",1,true},{"Cool",1,true},{"Looker",1,true},{"Bubble",1,true},
        {"Commander",1,true},{"Bucko",1,true},{"Diamond",4,true},{"Music",1,true},{"Music",3},
        {"Tadpole",4,true},{"Tadpole",6},{"Buoyant",1,true},{"Buoyant",16},{"Fuzzy",1,true},
        {"Tabby",1,true},{"Bear",1,true},{"Vicious",1,true},{"Puppy",1,true},{"Festive",1,true},
        {"Cobalt",1,true},{"Frosty",1,true}})
    check(#h==50,"Final hive fixture has 50 bees")
    local finalCtx=ctx(50,2);finalCtx.questRetired={Shy=true};p=P.plan(h,T,finalCtx)
    check(p.complete and not p.target and #p.needs==0,"Final hive must stop rolling when all requirements hold")
    for _,c in ipairs(h) do if c.bee.Type=="Frosty" then c.bee={Type="Baby",Traits={}} end end
    local finalCtx=ctx(50,2);finalCtx.questRetired={Shy=true};p=P.plan(h,T,finalCtx)
    check(not p.complete and p.target and p.target.bee.Type=="Baby","Final surplus Baby must be replaced")
    for _,c in ipairs(h) do if c.bee.Type=="Cool" then c.bee={Type="Hasty",Traits={}} end end
    local finalCtx=ctx(50,2);finalCtx.questRetired={Shy=true};p=P.plan(h,T,finalCtx)
    local needsCool=false
    for _,need in ipairs(p.needs) do if need.name=="Cool" and need.gifted then needsCool=true end end
    check(needsCool and not p.complete,"Final stage must repair missing gifted baseline")
    do
        local base=hive({{"Honey",1},{"Baby",4},{"Music",4},{"Shy",3},{"Bubble",4},{"Frosty",4},{"Ninja",2},{"Cool",1,true}})
        local q=P.plan(base,T,ctx(43))
        local task=P.startRollTask(base[1],base,q)
        local x,y=base[1].x,base[1].y
        task.Rolled=true
        local function result(name,g)
            base[1].bee={Type=name,Traits=g and {"Gifted"} or {}}
            return P.plan(base,T,ctx(43))
        end
        q=result("Exhausted",false)
        check(not P.rollTaskDone(task,base[1],base,T,q),"Honey task continues through Exhausted")
        check(P.rollTaskSafe(task,base[1],base,T,q),"Exhausted remains safe in same task")
        q=result("Cool",true)
        check(q.keep[P.key(base[1])],"Fixture duplicate sorts ahead of old gifted copy")
        check(not P.rollTaskDone(task,base[1],base,T,q),"Duplicate gifted failsafe does not end task")
        check(P.rollTaskSafe(task,base[1],base,T,q),"Duplicate gifted safe despite reordered keep")
        q=result("Baby",false)
        check(not P.rollTaskDone(task,base[1],base,T,q),"Fifth normal Baby does not end task")
        check(P.rollTaskSafe(task,base[1],base,T,q),"Fifth normal Baby stays in active slot")
        q=result("Carpenter",true)
        check(P.rollTaskDone(task,base[1],base,T,q),"First lucky gifted Carpenter ends task")
        base[#base+1]=cell("Carpenter",true)
        q=P.plan(base,T,ctx(43))
        check(not P.rollTaskDone(task,base[1],base,T,q),"Duplicate gifted Carpenter continues")
        q=result("Bumble",true)
        check(P.rollTaskDone(task,base[1],base,T,q),"Missing gifted Bumble satisfies task")
        check(not P.rollTaskSafe(task,base[1],base,T,q),"No reroll after needed gifted result")
        q=result("Tabby",false)
        check(P.rollTaskDone(task,base[1],base,T,q),"Event ends task protected")
        check(not P.rollTaskSafe(task,base[1],base,T,q),"Event never rerolled")
        q=result("Fuzzy",false)
        check(P.rollTaskDone(task,base[1],base,T,q),"Mythic ends task protected")
        q=result("Bubble",false)
        check(not P.rollTaskDone(task,base[1],base,T,q),"Unneeded normal collector does not end gifted task")
        local fallbackTask=P.startRollTask(base[1],base,{stage="mid",reason="collector-fallback",mode="off",needs={}})
        fallbackTask.Rolled=true
        check(P.rollTaskDone(fallbackTask,base[1],base,T,q),"Fallback finishes on a collector result")
        check(task.x==x and task.y==y and task.InitialTotal.Baby==4 and task.InitialGifted.Cool==1,
            "Replanning preserves slot and starting counts")
    end
    for _,name in ipairs({"Bubble","Frosty"}) do
        local base=hive({{name,8,true},{"Baby",4},{"Music",4},{"Shy",3}})
        local q=P.plan(base,T,ctx(44));local target
        for _,c in ipairs(q.candidates) do if c.bee.Type==name then target=c;break end end
        check(target~=nil and q.reason=="fixed-targets","Fixed needs select a surplus gifted "..name)
        local task=P.startRollTask(target,base,q)
        check(not task.Rolled and P.rollTaskSafe(task,target,base,T,q),"Original unsent surplus gifted collector lease remains safe")
        local kept
        for _,c in ipairs(base) do if q.keep[P.key(c)] and c.bee.Type==name then kept=c;break end end
        check(not P.rollTaskSafe(task,kept,base,T,q),"Cannot switch the lease to a reserved collector")
        local original=task.InitialFingerprint;task.InitialFingerprint="Brave:false"
        check(not P.rollTaskSafe(task,target,base,T,q),"A changed gifted result cannot use the initial-source exception")
        task.InitialFingerprint=original;task.Rolled=true
        check(P.rollTaskSafe(task,target,base,T,q),"An unwanted gifted collector result can continue with four other copies and a gifted failsafe")
        task.Rolled=false;q.protected[P.key(target)]=true
        check(not P.rollTaskSafe(task,target,base,T,q),"Permanent protection still wins over a source lease")
        q.protected[P.key(target)]=nil;q.reason="convert-flexible"
        check(not P.rollTaskSafe(task,target,base,T,q),"Source exception requires an active fixed-target plan")
        q.reason="fixed-targets";q.needs={}
        check(not P.rollTaskSafe(task,target,base,T,q),"Satisfied goals cannot consume surplus gifted collectors")
        q=P.plan(base,T,ctx(44))
        local removed=false
        for _,c in ipairs(base) do if not removed and q.keep[P.key(c)] and c.bee.Type==name then q.keep[P.key(c)]=nil;removed=true end end
        check(not P.rollTaskSafe(task,target,base,T,q),"Fewer than four reserved collectors fails closed")
        local exact=hive({{name,4,true},{"Baby",4},{"Music",4},{"Shy",3}})
        local exactPlan=P.plan(exact,T,ctx(44));local exactTask=P.startRollTask(exact[1],exact,exactPlan)
        check(not P.rollTaskSafe(exactTask,exact[1],exact,T,exactPlan),"A four-copy gifted force group stays reserved")
    end
    do
        local fallbackCtx=ctx(43); fallbackCtx.collectorFallback=true
        local base=hive({{"Honey",1},{"Exhausted",2},{"Baby",4},{"Music",4},{"Shy",3},
            {"Bubble",4},{"Frosty",4},{"Ninja",2},{"Lion",1},{"Tabby",1},{"Fuzzy",1}})
        local q=P.plan(base,T,fallbackCtx)
        check(#q.fallbackCandidates==3,"Honey and Exhausted are three recovery slots")
        check(q.collectorFallback and q.target.bee.Type=="Honey" and q.mode=="off","Recovery chooses noncollector with single rolls")
        check(P.collectorRecovery(43,3,100000000,75,false),"Cannot afford 2k: enter recovery")
        check(not P.collectorRecovery(43,3,2000000000,75,false),"Can afford 2k: normal refill")
        check(P.collectorRecovery(43,3,5000000000,75,true),"Recovery stays until conversion ends")
        check(not P.collectorRecovery(43,0,100000000,75,true),"No noncollector: leave recovery")
        local amount,pack=P.refillFor(43,true)
        check(amount==100 and pack==100,"Recovery buys one 100 pack")
        amount,pack=P.refillFor(43,false)
        check(amount==2000 and pack==1000,"Normal resumes two 1000 packs")
        for i=1,3 do base[i].bee={Type="Bubble",Traits={}} end
        q=P.plan(base,T,fallbackCtx)
        check(not q.collectorFallback and #q.fallbackCandidates==0,"Recovery exits when all safe sources are collectors")
        fallbackCtx.slots=42
        q=P.plan(base,T,fallbackCtx)
        check(not q.collectorFallback,"No recovery at another stage when wrong slots are already repaired")
    end
    -- Exhaustive varied duplicate mixtures: the planner cannot target any kept slot,
    -- except the explicit normal flexible conversion path.
    for i=1,80 do
        h={}
        for j,name in ipairs({"Basic","Bubble","Frosty","Baby","Music","Shy","Ninja","Lion","Tabby","Fuzzy","Tadpole","Buoyant"}) do
            for k=1,(i*j)%6 do h[#h+1]=cell(name,(i+j+k)%3==0) end
        end
        p=P.plan(h,T,ctx(({25,35,40,44,46,50})[i%6+1],2,26000))
        if p.target then
            check(not p.protected[P.key(p.target)],"Fuzz targeted protected slot")
            check(not p.keep[P.key(p.target)] or p.reason=="convert-flexible","Fuzz targeted a force slot")
        end
    end
    -- Species caps count normal and gifted copies together, at every stage.
    for _,spec in ipairs({{"Ninja",4},{"Lion",2}}) do
        local name,cap=spec[1],spec[2]
        check(P.slotCaps[name]==cap,"Configured total cap for "..name)
        for _,slots in ipairs({25,35,41,44,46,50}) do
            local base=hive({{"Baby",4},{"Music",4},{"Shy",3},{"Bubble",4},{"Frosty",4},
                {name,1,true},{name,cap,false},{"Tabby",1},{"Fuzzy",1}})
            local q=P.plan(base,T,ctx(slots,2))
            local kept=0
            for _,c in ipairs(base) do if c.bee.Type==name and q.keep[P.key(c)] then kept+=1 end end
            check(kept<=cap,"Reservations respect total cap at "..slots)
            if slots<46 or (name=="Ninja" and slots<50) then
                check(q.keep[P.key(base[#base-cap-2])],"Existing gifted failsafe retained at "..slots)
            end
            check(q.target and q.target.bee.Type==name and not P.gifted(q.target),"Surplus species selected before other conversion at "..slots)
            local recovery=ctx(slots,2); recovery.collectorFallback=true; recovery.honey=1
            local r=P.plan(base,T,recovery)
            if slots>=35 then
                check(r.collectorFallback and r.target.bee.Type==name,"Over-cap collector enters repair at "..slots)
            end
        end
        for _,existing in ipairs({cap-1,cap}) do
            local base=hive({{"Hasty",1},{name,existing,false}})
            local target=base[1]
            local task=P.startRollTask(target,base,{stage="mid",reason="collector-fallback",mode="off",needs={}})
            task.Rolled=true; target.bee={Type=name,Traits={}}
            local q=P.plan(base,T,{slots=41,starUsed=0,jelly=100,honey=1,collectorFallback=true})
            check(P.rollTaskDone(task,target,base,T,q)==(existing<cap),"Recovery result respects "..name.." cap")
            check(P.rollTaskSafe(task,target,base,T,q)==(existing>=cap),"Excess new result remains on active coordinate")
        end
        local base=hive({{"Hasty",1},{name,cap,false}})
        local task=P.startRollTask(base[1],base,{stage="mid",reason="collector-fallback",mode="off",needs={}})
        task.Rolled=true; base[1].bee={Type=name,Traits={"Gifted"}}
        local q=P.plan(base,T,ctx(41))
        check(P.rollTaskDone(task,base[1],base,T,q),"First gifted failsafe may replace a normal at cap")
        check(q.target and q.target.bee.Type==name and not P.gifted(q.target),"Cap cleanup releases a normal after gifted upgrade")
    end
    do
        for _,slots in ipairs({35,40,44,46,50})do
            for _,species in ipairs({"Baby","Music"})do
                for gifts=0,5 do
                    local base=hive({{"Basic",1,true},{"Bubble",5,true},{"Frosty",4,true},
                        {species=="Baby"and"Music"or"Baby",4},{species,gifts,true},{species,5-gifts}})
                    local context=ctx(slots,slots>=46 and 2 or 0,1000000);context.legendaryRoute="six"
                    local q=P.plan(base,T,context)
                    local kept,keptGift=0,0
                    for _,c in ipairs(base)do if c.bee.Type==species and q.keep[P.key(c)]then
                        kept+=1;keptGift+=P.gifted(c)and 1 or 0
                    end end
                    check(kept==4 and keptGift==math.min(gifts,4),"Total force cap and gifted preference at "..slots.." / "..species.." / "..gifts)
                    check(q.target and q.reason=="force-surplus"and q.target.bee.Type==species,"Surplus force cleanup precedes unrelated goals at "..slots.." / "..species)
                    check(gifts==5 or not P.gifted(q.target),"Normal excess is repaired before gifted upgrades")
                    check(P.rollTaskSafe(P.startRollTask(q.target,base,q),q.target,base,T,q),"Every force cleanup target passes the final request guard")
                end
            end
        end
        for _,species in ipairs({"Bubble","Frosty"})do
            for _,total in ipairs({1,4,5,6})do
                local base=hive({{"Baby",4},{"Music",4},{"Basic",1,true},{species,total,true}})
                local q=P.plan(base,T,{slots=46,starUsed=2,jelly=10000,honey=30000000000,legendaryRoute="six",bubbleMaskOwned=true})
                local kept=0;for _,c in ipairs(base)do if c.bee.Type==species and q.keep[P.key(c)]then kept+=1 end end
                check(kept==math.min(4,total),"Planner reserves the gifted collector floor for "..species.." / "..total)
                if q.target then
                    check(P.rollTaskSafe(P.startRollTask(q.target,base,q),q.target,base,T,q),"Gifted collector selection agrees with final guard")
                else
                    check(total<=4,"No target only when collector minimum is held")
                end
            end
        end
    end
    check(P.slotCaps.Fuzzy==1,"Fuzzy cap is one total slot")
    for _,slots in ipairs({25,41,44,46,50}) do
        local base=hive({{"Fuzzy",3},{"Fuzzy",1,true},{"Baby",4},{"Music",4},{"Shy",3}})
        local q=P.plan(base,T,ctx(slots,2));local kept,gift,safe=0,0,0
        for _,c in ipairs(base)do if c.bee.Type=="Fuzzy"then
            if q.keep[P.key(c)]then kept+=1;if P.gifted(c)then gift+=1 end
            else safe+=1;check(not q.protected[P.key(c)],"Explicit Fuzzy surplus is a Mythic protection exception")end
        end end
        check(kept==1 and gift==1 and safe==3,"Keep one gifted Fuzzy and repair only surplus copies")
    end
    do
        local base=hive({{"Hasty",1},{"Fuzzy",1}});local target=base[1]
        local task=P.startRollTask(target,base,{stage="mid",reason="collector-fallback",mode="off",needs={}});task.Rolled=true
        target.bee={Type="Fuzzy",Traits={}}
        local q=P.plan(base,T,ctx(41))
        check(not P.rollTaskDone(task,target,base,T,q)and P.rollTaskSafe(task,target,base,T,q),"Over-cap Fuzzy outcome cannot finish the active repair")
        target.bee={Type="Fuzzy",Traits={"Gifted"}};q=P.plan(base,T,ctx(41))
        check(P.rollTaskDone(task,target,base,T,q),"First gifted Fuzzy is retained while normal surplus becomes cleanup")
    end
    do
        local base=hive({{"Hasty",1},{"Fuzzy",1},{"Tabby",1,true},{"Spicy",1}});local target=base[1]
        local lease=P.startRollTask(target,base,{stage="blue",reason="fixed-targets",mode="gifted",needs={}})
        lease.Rolled=true;target.bee={Type="Fuzzy",Traits={}}
        local q=P.plan(base,T,ctx(46,2))
        check(q.protected[P.key(target)],"Fixture reproduces a newly rolled Fuzzy sorting before the old Fuzzy")
        check(P.fuzzyRollRelease(lease,target,base,T,q),"Exact rolled surplus normal Fuzzy carries its existing exception into response verification")
        lease.Rolled=false
        check(not P.fuzzyRollRelease(lease,target,base,T,q),"Unrolled task cannot obtain the continuation exception")
        lease.Rolled=true;lease.x=99
        check(not P.fuzzyRollRelease(lease,target,base,T,q),"Another coordinate cannot borrow the exception")
        lease.x=target.x;target.bee.Traits={"Gifted"};q=P.plan(base,T,ctx(46,2))
        check(not P.fuzzyRollRelease(lease,target,base,T,q),"Sole gifted Fuzzy remains protected")
        target.bee={Type="Spicy",Traits={}};q=P.plan(base,T,ctx(46,2))
        check(not P.fuzzyRollRelease(lease,target,base,T,q),"Other Mythics never receive the Fuzzy exception")
        target.bee={Type="Fuzzy",Traits={}};table.remove(base,2);q=P.plan(base,T,ctx(46,2))
        check(not P.fuzzyRollRelease(lease,target,base,T,q),"Last Fuzzy remains protected")
    end
    for _,slots in ipairs({25,41,43,44,46,50})do
        local base=hive({{"Ninja",2},{"Ninja",2,true},{"Shy",2},{"Shy",2,true},{"Baby",4},{"Music",4},{"Bubble",4},{"Frosty",4},{"Tabby",1,true}})
        local context=ctx(slots,2);context.questRetired={Ninja=true,Shy=true}
        local q=P.plan(base,T,context)
        for _,name in ipairs({"Ninja","Shy"})do
            local kept,safe,gift=0,0,0
            for _,c in ipairs(base)do if c.bee.Type==name then
                if q.keep[P.key(c)]then kept+=1;gift+=P.gifted(c)and 1 or 0
                else safe+=1 end
            end end
            if name=="Shy"and slots<48 then check(kept==3 and gift>=1 and safe==1,"Through47 Shy keeps three total despite completed objective") else check(kept==1 and gift==1 and safe==3,"Completed objective keeps exactly one gifted "..name.." at "..slots)end
            check(name=="Shy"and slots<48 and not q.questRetired.Shy or P.slotCap(name,q)==1,"Retirement respects the Shy48 boundary")
            for _,need in ipairs(q.needs)do check(need.name~=name or need.gifted,"Retired normal quota cannot reappear")end
        end
        for _,c in ipairs(base)do if c.bee.Type=="Tabby"then check(q.protected[P.key(c)],"Quest retirement preserves Event protection")end end
        local normal=base[1]
        check(not P.isUsableCollector(normal,base,q),"Retired normal Ninja is a wrong bee for100-jelly recovery")
        check(q.target and(q.target.bee.Type=="Ninja"or q.target.bee.Type=="Shy"),"Retired surplus precedes optional flexible conversion")
        context.collectorFallback=true;context.honey=0
        q=P.plan(base,T,context)
        if slots>=35 then check(q.collectorFallback and q.target and not q.keep[P.key(q.target)],"Retired surplus enters100-jelly recovery")end
    end
    for _,name in ipairs({"Ninja","Shy"})do
        for _,reason in ipairs({"collector-fallback","gifted-collector-fallback","fixed-targets","convert-flexible"})do
            local base=hive({{"Hasty",1},{name,1,true},{name,1,false}});local target=base[1]
            local old={stage="mid",reason=reason,mode="off",needs={{name=name,amount=2,gifted=false}}}
            local task=P.startRollTask(target,base,old);task.Rolled=true
            local context=ctx(name=="Shy"and 48 or 41, name=="Shy"and 2 or 0);context.questRetired={[name]=true}
            for _,gifted in ipairs({false,true})do
                target.bee={Type=name,Traits=gifted and{"Gifted"}or{}}
                local q=P.plan(base,T,context)
                check(not P.rollTaskDone(task,target,base,T,q),"Retired normal/duplicate gifted cannot finish even a stale task goal")
                check(P.rollTaskSafe(task,target,base,T,q),"Rejected retired result stays on the same active coordinate")
            end
            base=hive({{"Hasty",1},{name,1,false}});target=base[1]
            task=P.startRollTask(target,base,old);task.Rolled=true;target.bee={Type=name,Traits={"Gifted"}}
            local q=P.plan(base,T,context)
            check(P.rollTaskDone(task,target,base,T,q),"First needed gifted result is retained after retirement")
            check(not P.rollTaskSafe(task,target,base,T,q),"Accepted first gifted cannot be overwritten")
        end
    end
    do
        local base=hive({{"Ninja",2},{"Shy",3},{"Bubble",4},{"Frosty",4},{"Baby",4},{"Music",4}})
        local context=ctx(41);context.questRetired={Ninja=true}
        local q=P.plan(base,T,context);local shyKept=0
        for _,c in ipairs(base)do if c.bee.Type=="Shy"and q.keep[P.key(c)]then shyKept+=1 end end
        check(shyKept==3,"Ninja objective completion never retires Shy early")
        context.questRetired={Shy=true};q=P.plan(base,T,context);local ninjaKept=0
        for _,c in ipairs(base)do if c.bee.Type=="Ninja"and q.keep[P.key(c)]then ninjaKept+=1 end end
        check(ninjaKept==2,"Shy objective completion never retires Ninja early")
        context.starPrepare=true;context.questRetired={Ninja=true,Shy=true}
        q=P.plan(base,T,context)
        for _,name in ipairs({"Ninja","Shy"})do
            local needed=false;for _,need in ipairs(q.needs)do if need.name==name and need.gifted then needed=true end end
            check(needed,"Star Egg preparation still requires one gifted "..name)
        end
    end
    do
        local base=hive({{"Ninja",2},{"Shy",2},{"Shy",1,true},{"Baby",4},{"Music",4},{"Bubble",4,true},{"Frosty",4,true}})
        local target=base[1]
        local original=P.plan(base,T,ctx(44))
        original.reason="fixed-targets";original.mode="gifted"
        local task=P.startRollTask(target,base,original);task.Rolled=true
        target.bee={Type="Fire",Traits={}}
        local context=ctx(44);context.jelly=0;context.honey=600000000;context.collectorFallback=true
        context.slots=48;context.starUsed=2;context.questRetired={Ninja=true,Shy=true}
        local q=P.plan(base,T,context)
        check(not q.keep[P.key(target)]and q.collectorFallback,"Completed RedBoost objective also retires the Fire placeholder")
        check(not P.rollTaskDone(task,target,base,T,q),"An exhausted fixed task cannot accept retired Fire")
        check(P.rollTaskSafe(task,target,base,T,q),"Retired Fire continues safely on the same coordinate")
        target.bee={Type="Hasty",Traits={}}
        q=P.plan(base,T,context)
        check(not P.rollTaskDone(task,target,base,T,q)and P.rollTaskSafe(task,target,base,T,q),"Unlisted outcomes still continue the same repair coordinate")
    end
    do
        local base=hive({{"Spicy",1},{"Tadpole",2},{"Buoyant",2},{"Fuzzy",1,true},{"Tabby",1,true},{"Basic",1,true},{"Brave",1}})
        local spicy,tad,tabby,basic=base[1],base[2],base[7],base[8]
        local context=ctx(44);context.starPrepare=true
        local original=P.plan(base,T,context)
        check(original.protected[P.key(spicy)]and original.protected[P.key(tad)],"Ordinary Star preparation still protects Mythics without a pressure exception")
        context.starReleased={[P.key(spicy)]=true,[P.key(tabby)]=true,[P.key(basic)]=true}
        local q=P.plan(base,T,context)
        check(not q.keep[P.key(spicy)]and not q.protected[P.key(spicy)],"The exact host-authorized Mythic slot becomes a preparation candidate")
        check(q.protected[P.key(tad)]and q.protected[P.key(tabby)]and q.keep[P.key(basic)],"Pressure never releases another Mythic, an Event or a gifted prerequisite")
        check(q.candidates[1]~=spicy,"Existing ordinary safe slots precede the Mythic exception")
        local task=P.startRollTask(spicy,base,q)
        check(P.rollTaskSafe(task,spicy,base,T,q),"Authorized Mythic coordinate passes the actual last-moment task guard")
        context.starReleased=nil;q=P.plan(base,T,context)
        check(not P.rollTaskSafe(task,spicy,base,T,q),"Lost pressure authorization restores the permanent guard")
    end
    for _,slots in ipairs({48,49,50})do
        local base=hive({{"Fire",2},{"Fire",2,true},{"Shy",1,true},{"Shy",2},{"Baby",4},{"Music",4},{"Bubble",4},{"Frosty",4}})
        local context=ctx(slots,2);context.questRetired={Shy=true}
        local q=P.plan(base,T,context)
        local shy=0;local fire=0
        for _,c in ipairs(base)do
            if c.bee.Type=="Fire"then
                check(not q.keep[P.key(c)]and not q.protected[P.key(c)],"Every retired normal/gifted Fire is safe at "..slots)
                fire+=1
            elseif c.bee.Type=="Shy"and q.keep[P.key(c)]then shy+=1;check(P.gifted(c),"Only gifted Shy is retained")end
        end
        check(fire==4 and shy==1,"Red group collapses to exactly one gifted Shy after completion")
        if slots<46 then check(q.target and q.target.bee.Type=="Fire","Retired Fire cleanup precedes flexible collector conversions")end
        context.collectorFallback=true;context.honey=0;q=P.plan(base,T,context)
        if slots>=35 then check(q.collectorFallback,"Retired Fire qualifies for genuine100-jelly repair")end
    end
    for _,gift in ipairs({false,true})do
        for _,reason in ipairs({"collector-fallback","gifted-collector-fallback","fixed-targets","convert-flexible"})do
            local base=hive({{"Hasty",1},{"Shy",1,true}});local target=base[1]
            local task=P.startRollTask(target,base,{stage="mid",reason=reason,mode="off",needs={{name="Fire",amount=1,gifted=gift}}})
            task.Rolled=true;target.bee={Type="Fire",Traits=gift and{"Gifted"}or{}}
            local context=ctx(48,2);context.questRetired={Shy=true};local q=P.plan(base,T,context)
            check(not P.rollTaskDone(task,target,base,T,q),"Retired Fire cannot satisfy even an old Fire task goal")
            check(P.rollTaskSafe(task,target,base,T,q),"Retired Fire remains on its active roll coordinate")
        end
    end
    do
        local base=hive({{"Fire",2},{"Shy",1,true},{"Baby",4},{"Music",4},{"Bubble",4},{"Frosty",4},{"Brave",1}})
        for _,retired in ipairs({{}, {Ninja=true}, {Shy=false}})do
            local context=ctx(41);context.questRetired=retired;local q=P.plan(base,T,context)
            check(q.keep[P.key(base[1])]and q.keep[P.key(base[2])],"Before RedBoost completion, three-slot red placeholders are unchanged")
        end
        base[#base+1]=cell("Shy",false);base[#base+1]=cell("Shy",false)
        local context=ctx(44);context.questRetired={Shy=true};context.starPrepare=true
        local q=P.plan(base,T,context);local needed=false
        for _,need in ipairs(q.needs)do if need.name=="Fire"and need.gifted then needed=true end end
        check(needed,"Actual Star Egg preparation still needs Gifted Fire")
        local task=P.startRollTask(base[1],base,q);task.Rolled=true
        base[1].bee={Type="Fire",Traits={"Gifted"}};q=P.plan(base,T,context)
        check(P.rollTaskDone(task,base[1],base,T,q)and not P.rollTaskSafe(task,base[1],base,T,q),"Sole needed Gifted Fire remains a Star prerequisite")
        base[2].bee={Type="Fire",Traits={"Gifted"}};q=P.plan(base,T,context)
        check(not P.rollTaskDone(task,base[2],base,T,q)and P.rollTaskSafe(task,base[2],base,T,q),"Extra Gifted Fire never consumes another Star prerequisite slot")
    end
    for count=0,24 do
        local cells={}
        for i=1,count do cells[i]={x=i,y=1,bee={Type="Basic",Traits={}}}end
        local q=P.plan(cells,T,{slots=25,starUsed=0,jelly=1000,lateStarted=true,enforceGrowth=true})
        check(q.growth.Empty==25-count and q.growth.CanReroll==(count>0),"Empty capacity does not block an occupied starter target")
        check(count==0 and q.target==nil or count>0 and q.target~=nil and not q.protected[P.key(q.target)],"Only safe occupied cells may roll while hatching waits")
    end
    do
        local cells={{x=1,y=1,bee={Type="Brave",Traits={}}},
            {x=2,y=1,bee={Type="Basic",Traits={"Gifted"}}},
            {x=3,y=1,bee={Type="Basic",Traits={}}},
            {x=4,y=1,bee={Type="Tabby",Traits={}}}}
        local q=P.plan(cells,T,{slots=40,starUsed=0,jelly=1,enforceGrowth=true})
        check(P.singleJelly(cells) and q.mode=="off","Below 33 occupied bees uses normal rolls even at larger capacity")
        check(q.target and P.key(q.target)=="3,1","Eligible normal Basic precedes other safe candidates")
        check(q.keep["2,1"]and q.protected["4,1"],"Basic preference preserves Gifted Basic and Event protection")
        local lease=P.startRollTask(q.target,cells,q);lease.Rolled=true
        check(P.rollItem(cells,{StarJelly=1},q,lease)=="StarJelly","Starter cleanup can use Star Jelly on a normal Basic")
        check(not P.rollTaskDone(lease,cells[3],cells,T,q) and P.rollTaskSafe(lease,cells[3],cells,T,q),"A repeated normal Basic remains eligible on the same coordinate")
        cells[3].bee={Type="Brave",Traits={}}
        q=P.plan(cells,T,{slots=40,starUsed=0,jelly=1,enforceGrowth=true})
        check(P.rollTaskDone(lease,cells[3],cells,T,q) and not P.rollTaskSafe(lease,cells[3],cells,T,q),"Every non-Basic starter result closes the task")
        check(not q.basicOnly and q.target and q.mode=="off","After the last normal Basic, continue with eligible one-jelly rolls")
        check(q.target.bee.Type=="Brave" and P.rollItem(cells,{StarJelly=1},q)=="RoyalJelly","Post-Basic rolls use Royal Jelly and preserve Gifted Basic and Events")
        for i=5,33 do cells[i]={x=i,y=1,bee={Type="Tabby",Traits={}}}end
        check(not P.singleJelly(cells),"Exactly 33 occupied bees restores the usual batch path")
    end
    do
        local bees=hive({{"Basic",1,true},{"Tabby",1},{"Brave",31}})
        local c=ctx(33,0,104);c.enforceGrowth=true
        local q=P.plan(bees,T,c)
        local stale=P.startRollTask(q.target,bees,q)
        stale.Rolled=true;c.activeRollTask=stale
        local prior=q.target
        for i=32,33 do bees[i].bee={Type="Basic",Traits={}}end
        q=P.plan(bees,T,c)
        check(q.basicOnly and q.basicCleanup and not q.starter and q.quotaRolling and q.mode=="off","At 33 occupied bees clean normal Basics before quota work")
        check(q.keep[P.key(bees[1])]and q.protected[P.key(bees[2])],"Cleanup retains gifted Basic and Event")
        local done,why=P.reconcileRollTask(stale,prior,bees,T,q)
        check(done and why=="normal-basic-priority"and not P.rollTaskSafe(stale,prior,bees,T,q),"Stale ordinary task yields before another roll")
        c.activeRollTask=nil
        for _,result in ipairs({"Brave","Bubble"})do
            local target=q.target
            local task=P.startRollTask(target,bees,q)
            check(target.bee.Type=="Basic"and not P.gifted(target)and task.BasicCleanup and #task.Goals==0,"Cleanup leases only a normal Basic")
            check(P.rollItem(bees,{StarJelly=10,RoyalJelly=104},q,task)=="RoyalJelly"and P.autoJellyObjective(q,40000,task)=="off","Use one Royal Jelly even with Star Jelly held")
            check(P.rollTaskSafe(task,target,bees,T,q)and not P.rollTaskSafe(task,bees[1],bees,T,q),"Only the exact normal Basic is safe")
            task.Rolled=true;c.activeRollTask=task
            target.bee={Type=result,Traits={}}
            q=P.plan(bees,T,c)
            done,why=P.rollTaskDone(task,target,bees,T,q)
            check(done and why=="normal-basic-replaced"and not P.rollTaskSafe(task,target,bees,T,q),"Close after one replacement including a non-quota result")
        end
        check(q.target and not q.basicCleanup and q.quotaRolling and q.reason=="fixed-targets","Gradual quota selection resumes")
        for _,name in ipairs({"Bubble","Frosty"})do
            local before=P.count(bees,name)
            for count=before+1,4 do
                local target=q.target
                local task=P.startRollTask(target,bees,q)
                task.Rolled=true;c.activeRollTask=task
                target.bee={Type=name,Traits={}}
                q=P.plan(bees,T,c)
                check(P.rollTaskDone(task,target,bees,T,q) and q.keep[P.key(target)] and q.target~=target,
                    "QuackService keeps normal "..name.." #"..count.." before rolling elsewhere")
                check(q.mode=="off" and P.count(bees,name)==count,"Quota rolls stay single while Baby, Music or Shy is missing")
            end
        end
        bees[33].bee={Type="Basic",Traits={}}
        c.activeRollTask={DiscoveryMythic="Spicy"};c.activeDiscoveryLease={Phase="restore"}
        check(not P.plan(bees,T,c).basicCleanup,"Discovery restoration remains leased")
        c.activeRollTask=nil;c.activeDiscoveryLease=nil;c.starPrepare=true
        check(not P.plan(bees,T,c).basicCleanup,"Preserve Star preparation")
    end
    for _,name in ipairs({"Bubble","Frosty","Ninja"}) do
        local base=hive({{"Basic",2}})
        local context=ctx(25)
        local plan=P.plan(base,T,context)
        local target=assert(plan.target)
        local task=P.startRollTask(target,base,plan);task.Rolled=true
        check(task.Reason=="fixed-targets" and #task.Goals>0,"Starter task has other fixed goals")
        target.bee={Type=name,Traits={}}
        plan=P.plan(base,T,context)
        local done,reason=P.rollTaskDone(task,target,base,T,plan)
        check(plan.keep[P.key(target)] and done and reason=="force-quota-result","Kept early "..name.." completes the roll")
        check(not P.rollTaskSafe(task,target,base,T,plan),"Keep the reserved "..name.." after closing the task")
        check(plan.target and P.key(plan.target)~=P.key(target),"Next task can choose another Basic Bee")
    end
    do
        local cells=hive({{"Commander",3},{"Looker",1},{"Brave",1}})
        local context={slots=25,starUsed=0,enforceGrowth=true}
        local plan=P.plan(cells,T,context)
        local task=P.startRollTask(cells[4],cells,plan)
        task.InitialTotal.Music=1
        task.Rolled=true
        cells[4].bee={Type="Commander",Traits={}}
        plan=P.plan(cells,T,context)
        local done,reason,safe=P.reconcileRollTask(task,cells[4],cells,T,plan)
        check(done and reason=="starter-bee-kept" and not safe,"A freshly kept starter placeholder ends a stale fixed task safely")
    end
    do
        for _,case in ipairs({{25,0},{40,0},{44,0},{46,2},{50,2}}) do
            local h=hive({{"Basic",2,true},{"Tabby",18,false}})
            local c=ctx(case[1],case[2]);c.enforceGrowth=true
            local p=P.plan(h,T,c)
            check(p.keep[P.key(h[1])] and not p.keep[P.key(h[2])],"Exactly one gifted Basic reserved at "..case[1])
            check(not P.basicSlotSafe(h[1],h[1],p) and P.basicSlotSafe(h[2],h[2],p),"Only surplus gifted Basic is a safe replacement")
            local extra=P.startRollTask(h[2],h,p)
            check(P.rollTaskSafe(extra,h[2],h,T,p) and not P.rollTaskDone(extra,h[2],h,T,p),"Surplus Basic stays eligible through starter keep rules")
            local force=P.startRollTask(h[1],h,p)
            check(not P.rollTaskSafe(force,h[1],h,T,p) and P.rollTaskDone(force,h[1],h,T,p),"Unrolled force coordinate cannot be consumed")
            h[1].bee={Type="Brave",Traits={}}
            p=P.plan(h,T,c)
            check(not P.rollTaskSafe(extra,h[2],h,T,p) and P.rollTaskDone(extra,h[2],h,T,p),"Last remaining gifted Basic becomes protected on refresh")
            check(not P.basicSlotSafe(h[2],h[2],p),"Last remaining gifted Basic cannot be used for placement")
        end
        local h=hive({{"Brave",1},{"Basic",1,true},{"Tabby",18,false}})
        local c=ctx(40);local p=P.plan(h,T,c)
        local task=P.startRollTask(h[1],h,p);task.Rolled=true
        h[1].bee={Type="Basic",Traits={"Gifted"}}
        p=P.plan(h,T,c)
        check(not P.rollTaskDone(task,h[1],h,T,p) and P.rollTaskSafe(task,h[1],h,T,p),"New earlier-coordinate duplicate cannot steal the existing Basic force")
    end
    check(math.abs(P.rollWait(10,10.1,0.3)-0.2)<0.0001,"Roll delay counts time already spent waiting for server")
    check(P.rollWait(10,10.5,0.3)==0,"Slow server responses need no extra fixed delay")
    check(P.rollWait(10,10,0)==0.3,"Roll interval keeps conservative300ms floor")
    check(P.rollWait(10,10.5,1)==0.5,"Explicit slower roll settings are honored")
    do
        local cell={x=1,y=1,bee={Type="Baby",Traits={}}}
        local cells={cell};local key=P.key(cell)
        local task={Rolled=true,Reason="fixed-targets",InitialTotal={Baby=4},InitialGifted={},Goals={{name="Music",before=0,target=4}}}
        local plan={stage="mid",keep={[key]=true},protected={},questRetired={}}
        local done,reason,safe=P.reconcileRollTask(task,cell,cells,T,plan)
        check(done and reason=="target-now-reserved" and not safe,"A newly reserved force ends an obsolete goal without overwriting the bee")
        cell.bee={Type="Bubble",Traits={"Gifted"}};task.InitialGifted.Bubble=1
        done,reason=P.reconcileRollTask(task,cell,cells,T,plan)
        check(done and reason=="target-now-reserved","Reserved gifted collector survives an old incompatible task")
        plan.keep={};done,reason,safe=P.reconcileRollTask(task,cell,cells,T,plan)
        check(not done and not safe,"Unknown unreserved unsafe cells still fail closed")
        cell.bee={Type="Hasty",Traits={}};done,reason,safe=P.reconcileRollTask(task,cell,cells,T,plan)
        check(not done and safe,"An eligible intermediate result keeps the same unfinished task")
    end
    do
        for _,slots in ipairs({35,40,44})do
            for _,missingName in ipairs({"Baby","Music","Shy"})do
                local h=hive({{"Baby",4},{"Music",4},{"Shy",3},{"Brave",8}})
                for i,c in ipairs(h)do if c.bee.Type==missingName then table.remove(h,i);break end end
                local c=ctx(slots);c.bubbleMaskOwned=true
                local q=P.plan(h,T,c)
                check(not q.failsafeGoalsActive and not q.forceQuotasReady,"Missing "..missingName.." defers failsafe hunting at "..slots)
                for _,need in ipairs(q.needs)do check(not(table.find(P.mid,need.name)and need.gifted),"No ordinary failsafe goal before force quotas")end
                check(P.rollItem(h,{StarJelly=1,RoyalJelly=1000},q)=="RoyalJelly","Star Jelly does not start failsafe hunting before quotas")
                h[#h+1]=cell("Cool",true);q=P.plan(h,T,c)
                check(q.keep[P.key(h[#h])] and not q.failsafeGoalsActive,"Incidental gifted failsafe is kept before force quotas complete")
                h[#h+1]=cell(missingName,false);q=P.plan(h,T,c)
                check(q.forceQuotasReady and q.failsafeGoalsActive,"Last missing force automatically enables failsafe goals")
                check(P.count(h,"Cool",true)==1,"Incidental gifted failsafe remains present after force completion")
            end
        end
    end
    return {passed=checked}
end



