return function(make,Q)
    local n=0;local function check(v,m)assert(v,m);n+=1 end
    local function fact(item,current,goal,npc)
        return {name="Treat Tutorial",key="same-instance",npc=npc or"Mother Bear",active=true,
            tasks={{index=2,type="Use Items",item=item or"Treat",current=current or 0,goal=goal or 1}}}
    end
    local a=Q.motherFeeds({fact()})[1]
    check(a and a.item=="Treat"and a.remaining==1 and a.mode=="feed","Mother tutorial creates one Treat feed")
    for item in pairs(Q.motherFoods)do check(Q.motherFeeds({fact(item)})[1].item==item,"Ordinary requested Mother food supported")end
    check(#Q.motherFeeds({fact("StarTreat"),fact("Mythic"),fact("AtomicTreat")})==0,"Special foods and eggs never become Mother feed actions")
    check(#Q.motherFeeds({fact("Treat",1,1),fact("Treat",0,1,"Brown Bear")})==0,"Completed or foreign-NPC objectives cannot feed")
    local q=fact();q.active=false;check(#Q.motherFeeds({q})==0,"Inactive quest cannot feed")
    q=fact();q.key=nil;check(#Q.motherFeeds({q})==0,"Unknown quest instance cannot feed")
    check(Q.feedProgressProven(a,1,{fact("Treat",1,1)},{}),"Exact fresh task progression proves feed")
    q=fact("Treat",1,1);q.key="different-instance"
    check(not Q.feedProgressProven(a,1,{q},{}),"Different quest instance cannot prove an old feed")
    check(not Q.feedProgressProven(a,1,{fact()},{}),"Inventory-only change is not quest completion proof")
    check(Q.feedProgressProven(a,1,{}, {"Treat Tutorial"}),"Native claimed completion also proves objective")
    for _,scenario in ipairs({"normal","swapped","quest-changed","stock-gone","reserved","disabled","birth-changed","no-progress","uncertain"})do
        local s={Eggs={Treat=5},Honeycomb={x1={y1={Type="Basic",Birth=8,Lvl=2,Bond=12,Traits={"Gifted"}}}}}
        local uncertain;local calls,moved,near,released=0,false,0,false;local progressed=0
        local H={blocked=function()return uncertain~=nil or scenario=="disabled"end,
            available=function(stats)return scenario=="reserved"and 0 or stats.Eggs.Treat end,
            hiveFloor=function()return "hive"end,move=function(target)
                check(target=="hive","Feeding travels to the hive first");moved=true
                if scenario=="swapped"then s.Honeycomb.x1.y1.Birth=99 end
                if scenario=="stock-gone"then s.Eggs.Treat=0 end
            end,near=function(target)check(target=="hive"and moved,"Hive proximity is checked after travel");near+=1 end,
            refresh=function()return s end,match=function()return scenario~="quest-changed"and a or nil end,
            cells=function()return{{x=1,y=1,bee=s.Honeycomb.x1.y1}}end,
            paused=function()check(moved and near>=2,"Atlas paused and hive arrival rechecked before dispatch")end,
            invoke=function(before,x,y,item,count,flags)
                check(moved and near>=2 and x==1 and y==1 and item=="Treat"and count==1 and flags==false,"Only exact remaining food feeds at verified hive")
                check(before.Birth==8 and before.Stock==5 and before.QuestKey==a.questKey,"Immutable food/bee/quest baseline precedes request")
                calls+=1;uncertain={FeedBefore=before}
                if scenario=="uncertain"then error("unknown dispatch")end
                s.Eggs.Treat-=count;progressed=scenario=="no-progress"and 0 or 1
                if scenario=="birth-changed"then s.Honeycomb.x1.y1.Birth=99 end
                return s.Eggs.Treat,true
            end,receipt=function()return uncertain end,
            proven=function(objective,count)return Q.feedProgressProven(objective,count,{fact("Treat",progressed,1)}, {})end,
            finish=function(r)check(r==uncertain,"Only matching receipt clears");uncertain=nil end,
            release=function()released=true end}
        local feed=make(H);local ok,did=pcall(feed,a,s)
        if scenario=="normal"then check(ok and did and calls==1 and released and s.Eggs.Treat==4 and not uncertain,"One feed completes and releases Atlas")
        elseif scenario=="birth-changed"or scenario=="no-progress"or scenario=="uncertain"then
            check(not ok and calls==1 and uncertain~=nil,"Unknown/changed outcome retains receipt")
            pcall(feed,a,s);check(calls==1,"Uncertain feed is never replayed")
        else check(ok and not did and calls==0,"Fresh admission rejects "..scenario)end
    end
    for _,mode in ipairs({"short","exact","quantity-larger","level-only","fruit-short","fruit","reserved-after","level-unproven","reprice"})do
        local fruit=mode=="fruit" or mode=="fruit-short"
        local item=fruit and "Pineapple" or "Treat"
        local qty=mode=="quantity-larger" and 5000 or fruit and 4000 or 100
        local q=fact(item,0,qty)
        if mode=="level-only" then q.tasks={} end
        local level={index=3,type="Have Bees",level=9,current=2,goal=5}
        if not fruit then table.insert(q.tasks,level) end
        local bee={Type="Basic",Birth=8,Lvl=8,Bond=300001}
        local cells={{x=1,y=1,bee={Type="Basic",Birth=1,Lvl=7,Bond=310000}},
            {x=2,y=1,bee={Type="Basic",Birth=2,Lvl=8,Bond=299999}},{x=3,y=1,bee=bee}}
        local stock=(mode=="short" or mode=="fruit-short") and 3999 or math.max(qty,4000)
        local stats={Eggs={[item]=stock},Honeycomb={x3={y1=bee}}}
        local function target()
            local goal,c=Q.motherLevelTarget({q},cells,function()return 350000 end,function()return 10 end,1.25)
            return goal,c,Q.motherFeeds({q})[1]
        end
        local moved,calls,receipt=false,0,nil
        local function match()return Q.motherFeeds({q})[1]end
        local feed=make({level=target,match=match,blocked=function()return receipt~=nil end,
            available=function()return stats.Eggs[item]-(mode=="reserved-after"and moved and 1 or 0)end,
            hiveFloor=function()return "hive"end,near=function()end,paused=function()end,release=function()end,
            move=function()moved=true;if mode=="reprice"then bee.Bond+=125 end end,
            refresh=function()return stats end,cells=function()return cells end,
            invoke=function(before,x,y,food,count)
                calls+=1;receipt={FeedBefore=before}
                check(x==3 and food==item and count==(mode=="reprice"and 3990 or math.max(qty,4000)),"Highest level then bond receives entire fresh batch")
                stats.Eggs[item]-=count
                if not fruit then bee.Lvl=9;bee.Bond+=count*12.5;if mode~="level-unproven"then level.current+=1 end end
                if mode~="level-only"then q.tasks[1].current=qty end
                return stats.Eggs[item],true
            end,receipt=function()return receipt end,finish=function()receipt=nil end,
            proven=function(action,count)return Q.feedProgressProven(action,count,{q},{})end})
        local ok,did=pcall(feed,match() or target(),stats)
        if mode=="short" or mode=="fruit-short" then check(ok and not did and not moved and calls==0,"3999 cannot start a 4000-food journey")
        elseif mode=="reserved-after" then check(ok and not did and moved and calls==0,"Fresh reservation blocks a partial batch")
        elseif mode=="level-unproven" then check(not ok and calls==1 and receipt,"Both objectives need progress")
        else check(ok and did and calls==1 and not receipt,"Single complete batch for "..mode.." "..tostring(did))end
    end
    return {passed=n}
end
