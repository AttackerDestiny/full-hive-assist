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
    for _,scenario in ipairs({"normal","quest-changed","stock-gone","reserved","disabled","birth-changed","no-progress","uncertain"})do
        local s={Eggs={Treat=5},Honeycomb={x1={y1={Type="Basic",Birth=8,Lvl=2,Traits={"Gifted"}}}}}
        local uncertain;local calls,moved,near,released=0,false,0,false;local progressed=0
        local H={blocked=function()return uncertain~=nil or scenario=="disabled"end,
            available=function(stats)return scenario=="reserved"and 0 or stats.Eggs.Treat end,
            hiveFloor=function()return "hive"end,move=function(target)
                check(target=="hive","Feeding travels to the hive first");moved=true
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
    return {passed=n}
end
