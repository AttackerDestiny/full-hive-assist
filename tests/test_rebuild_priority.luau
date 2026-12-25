return function(P,T,runtime,Star)
    local passed=0
    local function check(v,m)assert(v,m);passed+=1 end
    local body=assert(runtime:match('(local function blueQuotaActive%(s%).-)\nlocal function hiveHoneyReserve'))
    local make=assert(loadstring('return function(Config,Types,StarState,Policy,cells,slots) local env={};local player={UserId=1};local function scan()return cells,slots end;local function starEggUses(s)return StarState.usage(s).used end;local rollTask;'..body..';return postStarRebuildPlan,postStarRebuild end'))()
    local s={Eggs={Star=0,RoyalJelly=0},Honey=7e10,Totals={EggUses={Star=2}},Quests={Completed={['Seven To Seven']=true,['Royal Rumble']=true}}}
    local cells={}
    for i=1,46 do cells[i]={x=(i-1)%5+1,y=math.floor((i-1)/5)+1,bee={Type='Frosty',Traits={}}}end
    local plan,active=make({Layout50=true},T,Star,P,cells,46)
    check(active(s),'Verified two-egg completion starts rebuild')
    local p=plan(s)
    check(p.stage=='blue'and p.target~=nil,'Existing cells are rebuildable despite projected capacity shortfall')
    check(p.capacityStatus.Conflict,'Fixture actually exercises conflicting capacity')
    for _,slots in ipairs({44,45,46,47,48,49})do
        local q,a=make({Layout50=true},T,Star,P,cells,slots)
        check(a(s)and q(s).stage=='blue','Post-Star stage bypasses old late-stage saving')
    end
    for _,inventory in ipairs({1,2})do s.Eggs.Star=inventory;check(not active(s),'Held eggs do not enter rebuild')end
    s.Eggs.Star=0;s.Totals.EggUses.Star=1;check(not active(s),'One recorded hatch cannot fabricate two')
    s.Totals.EggUses.Star=2;s.Quests.Completed['Royal Rumble']=nil;check(not active(s),'Unknown completion remains blocked')
    s.Quests.Completed['Royal Rumble']=true
    local _,off=make({Layout50=false},T,Star,P,cells,46);check(not off(s),'Legacy profile unchanged')
    local _,early=make({Layout50=true},T,Star,P,cells,43);check(not early(s),'Invalid early completion cannot activate layout')
    -- A full core with ungifted Events must release priority so existing gifting can finish.
    local full={}
    local function add(name,n,gifted)for _=1,n do local i=#full+1;full[i]={x=(i-1)%5+1,y=math.floor((i-1)/5)+1,bee={Type=name,Traits=gifted and {'Gifted'}or{}}}end end
    add('Baby',4);add('Music',4);add('Shy',1,true)
    for _,name in ipairs(P.layoutSingles)do add(name,name=='Diamond'and 4 or 1,true)end
    for _,name in ipairs(P.layoutEvents)do add(name,1)end
    add('Tadpole',10);add('Buoyant',15)
    local final,done=make({Layout50=true},T,Star,P,full,50)
    check(#full==50 and not final(s).complete and not done(s),'Event-only gifting cannot deadlock behind rebuild')
    local d={};for i=1,40 do d[i]=i end
    s.DiscGiftTypes=d
    check(not P.blueQuotaReady(s),'Discovery unlock alone cannot hunt blue quotas')
    s.Amulets={Star={Type='Diamond Star Amulet',Mods={}}}
    check(not P.blueQuotaReady(s),'Diamond Star is not equipped SSA')
    s.Amulets.Star.Type='Supreme Star Amulet'
    check(P.blueQuotaReady(s),'Forty discovered and actual equipped SSA enables hunting')
    check(not active(s),'Active blue quotas release exclusive rebuild priority so gear and crafting resume')
    s.DiscGiftTypes[40]=nil;check(not P.blueQuotaReady(s),'Unknown or insufficient unlock evidence fails closed')
    s.DiscGiftTypes[40]=1;check(not P.blueQuotaReady(s),'Duplicates cannot fabricate40 discoveries')
    s.DiscGiftTypes[40]=40
    local c={}
    local function cell(name,gifted)local i=#c+1;local a={x=(i-1)%5+1,y=math.floor((i-1)/5)+1,bee={Type=name,Traits=gifted and {'Gifted'}or{}}};c[i]=a;return a end
    for _=1,4 do cell('Baby');cell('Music')end
    cell('Shy',true)
    for _,name in ipairs(P.layoutSingles)do cell(name,true)end
    for _,name in ipairs(P.layoutEvents)do cell(name,true)end
    cell('Tadpole');cell('Buoyant')
    local first=cell('Bubble',true);local second=cell('Bubble',true);cell('Frosty',true)
    while #c<46 do cell('Shocked')end
    local x={layout50=true,slots=46,starUsed=2,jelly=10000,honey=7e10,blueQuotaActive=false}
    local q=P.plan(c,T,x)
    for _,n in ipairs(q.needs)do check(n.name~='Tadpole'and n.name~='Buoyant','Pre-SSA never hunts blue quota')end
    check(q.keep[P.key(first)]and q.keep[P.key(second)],'Every gifted flexible filler kept before SSA')
    local target=q.target;local task=P.startRollTask(target,c,q);task.Rolled=true
    target.bee={Type='Bubble',Traits={'Gifted'}};q=P.plan(c,T,x)
    check(P.rollTaskDone(task,target,c,T,q)and not P.rollTaskSafe(task,target,c,T,q),'New gifted Bubble finishes exact task and cannot be rolled again')
    check(q.target and P.key(q.target)~=P.key(target),'Next target is a different cell')
    x.blueQuotaActive=true;q=P.plan(c,T,x)
    local blueNeed=false;for _,n in ipairs(q.needs)do if n.name=='Tadpole'or n.name=='Buoyant'then blueNeed=true end end
    check(blueNeed,'SSA explicitly enables missing blue quota hunts')
    x.blueQuotaActive=false
    for _,v in ipairs(c)do if not q.keep[P.key(v)]then v.bee={Type='Frosty',Traits={'Gifted'}}end end
    q=P.plan(c,T,x)
    check(q.honeyRebuildComplete and not q.complete,'Filled honey rebuild releases priority without claiming endgame')
    check(q.target==nil,'Completed screenshot-style rebuild never starts another no-op hive trip')
    x.slots=50;q=P.plan(c,T,x)
    local extraDiamond=false;for _,n in ipairs(q.needs)do if n.name=='Diamond'then extraDiamond=true end end
    check(not extraDiamond,'Pre-SSA does not hunt extra blue-layout Diamonds')
    check(P.rebuiltHive(c,T,46),'Gifted filler hive with current forces counts rebuilt')
    local candidate,other;for _,v in ipairs(c)do if v.bee.Type=="Frosty"then if not candidate then candidate=v else other=v;break end end end;local old=candidate.bee
    candidate.bee={Type="Frosty",Traits={}}
    check(P.ssaRebuildReady(c,T,46),"Normal collector filler permits discovery priority with gifted Bubble and Frosty present")
    check(not P.rebuiltHive(c,T,46),"Discovery readiness does not falsely finish collector upgrades or seed a rebuild milestone")
    local changed={}
    for _,v in ipairs(c)do if v.bee.Type=="Frosty"then changed[v]=v.bee.Traits;v.bee.Traits={}end end
    check(not P.ssaRebuildReady(c,T,46),"At least one actual gifted Frosty remains mandatory")
    for v,traits in pairs(changed)do v.bee.Traits=traits end
    changed={};for _,v in ipairs(c)do if v.bee.Type=="Bubble"then changed[v]=v.bee.Traits;v.bee.Traits={}end end
    check(not P.ssaRebuildReady(c,T,46),"At least one actual gifted Bubble remains mandatory")
    for v,traits in pairs(changed)do v.bee.Traits=traits end
    check(not P.ssaRebuildReady(c,T,47),"Priority relaxation cannot waive empty hive capacity")
    candidate.bee={Type="Lion",Traits={}}
    check(not P.ssaRebuildReady(c,T,46),"Normal collector exception does not waive other unfinished cleanup")
    check(P.ssaRebuildReady(c,T,46,true),"Explicit funded Lion exception allows only the normal Lion cleanup to wait")
    candidate.bee={Type="Demon",Traits={}}
    check(not P.ssaRebuildReady(c,T,46,true),"Funded Lion exception does not waive normal Demon cleanup")
    candidate.bee=old
    candidate.bee={Type='Demon',Traits={'Gifted'}}
    check(P.rebuiltHive(c,T,46),'Other gifted Legendary types are valid rebuilt fillers')
    other.bee={Type='Demon',Traits={'Gifted'}}
    check(P.rebuiltHive(c,T,46),'Gifted Legendary duplicates do not delay completion')
    candidate.bee={Type='Shocked',Traits={'Gifted'}}
    check(not P.rebuiltHive(c,T,46),'Unlisted gifted Epic is an unfinished cleanup cell')
    local cleanupCtx={layout50=true,slots=46,starUsed=2,jelly=10000,honey=1e11,blueQuotaActive=false}
    local cleanup=P.plan(c,T,cleanupCtx);local lease=P.startRollTask(candidate,c,cleanup)
    lease.Rolled=true;cleanupCtx.activeRollTask=lease;candidate.bee={Type='Demon',Traits={'Gifted'}}
    cleanup=P.plan(c,T,cleanupCtx)
    check(cleanup.target and not cleanup.honeyRebuildComplete and not P.rollTaskDone(lease,candidate,c,T,cleanup),'Intermediate Legendary cannot falsely complete the active collector cleanup')

    candidate.bee={Type='Bubble',Traits={}}
    check(not P.rebuiltHive(c,T,46),'Normal flexible filler still needs rebuilding')
    candidate.bee=old
    check(not P.rebuiltHive(c,T,47),'Empty unlocked cell prevents completion')
    local before=c[1].bee;c[1].bee={Type='Frosty',Traits={'Gifted'}}
    check(not P.rebuiltHive(c,T,46),'Missing Baby force prevents completion');c[1].bee=before
    local x={layout50=true,slots=46,starUsed=2,jelly=10000,honey=1e11,blueQuotaActive=false}
    local p=P.plan(c,T,x);local task={Rolled=true,x=candidate.x,y=candidate.y,Reason='post-star-honey-rebuild'}
    check(P.rollTaskDone(task,candidate,c,T,p),'Completed rebuilt hive retires its clean exact roll task')
    local a,b=c[#c],c[#c-1];a.bee={Type='Bubble',Traits={'Gifted'}};b.bee={Type='Bubble',Traits={'Gifted'}}
    x.blueQuotaActive=true;x.activeDiscoveryLease={x=a.x,y=a.y}
    local p=P.plan(c,T,x)
    check(not p.keep[P.key(a)],'Borrowed surplus collector yields to another force copy during blue transition')
    local body=assert(runtime:match('(local function blueQuotaActive%(s%).-)\nlocal function postStarRebuildPlan'))
    local ready=assert(loadstring('return function(Policy,StarState,env,player)'..body..' return blueQuotaActive end'))()(P,Star,{FullHiveRebuildMilestone={Schema=1,Owner=7,State='complete'}},{UserId=7})
    s.Amulets.Star.Type='Diamond Star Amulet'
    check(ready(s),'Saved owned milestone activates blue quotas without SSA')
    s.Eggs.Star=1;check(not ready(s),'Held Star Egg prevents a saved milestone bypassing preparation');s.Eggs.Star=0
    local passive=assert(runtime:match("(if background and Config.AutoAmulets and background.offers%(s%) then s=refresh%(%)%;continue end)"))
    local runPassive=assert(loadstring("return function(enabled) local rebuildFirst=true;local calls,reads=0,0;local s={};local Config={AutoAmulets=enabled};local background={offers=function()calls+=1;return true end};local function refresh()reads+=1;return s end;for _=1,1 do "..passive.." end;return calls,reads end"))()
    local calls,reads=runPassive(true)
    check(calls==1 and reads==1,"Passive amulet offer can finish during post-Star rebuild without changing rebuilding priority")
    calls,reads=runPassive(false)
    check(calls==0 and reads==0,"Disabled amulet automation remains disabled during rebuild")
    local priority=assert(runtime:match("(if discoveryFirst then\n            local did,why=mythicDiscoveryStep%(s,p%).-\n        end)\n        if eventAction"))
    local runPriority=assert(loadstring("return function(discoveryFirst,worked)local order={};local s,p={},{};local function mythicDiscoveryStep()order[#order+1]='discovery';return worked end;local function refresh()return s end;local function waitFor()end;for _=1,1 do "..priority.." order[#order+1]='rebuild' end;return table.concat(order,',')end"))()
    check(runPriority(true,true)=="discovery","Discovery job executes before collector rebuilding")
    check(runPriority(true,false)=="discovery,rebuild","Unavailable discovery work falls back to second-priority collector rebuilding")
    check(runPriority(false,true)=="rebuild","Unqualified hive keeps original rebuilding order")
    local planterGate=assert(runtime:match("(if planterWorker and planterWorker.step%(s%)then s=refresh%(%)%;continue end)"))
    local runPlanters=assert(loadstring("return function(fundedDiscoveryFirst)local calls=0;local s={};local planterWorker={step=function()calls+=1;return false end};local function refresh()return s end;for _=1,1 do "..planterGate.." end;return calls end"))()
    check(runPlanters(true)==1 and runPlanters(false)==1,"Nectar maintenance remains admitted during SSA funding")
    check(runtime:find("pcall(planterWorker.observe,Cache:Get())",1,true)~=nil,"Cached nectar observation runs in the existing background worker")
    check(P.mythicRollMode({discoveryLease={Original="Frosty",Phase="restore",StarTreatFunded=true},discoveryMythic="Frosty",mode="gifted"},40000)=="off","Collector restoration stops on original species without requiring another gifted roll")
    local priorityExpression=assert(runtime:match("local discoveryFirst=(.-)\n        Report.PostStarRebuildPriority"))
    local priorityValue=assert(loadstring("return function(discoveryLease,rebuildFirst,ready,stopped)local priorityCells,prioritySlots={},46;local Policy={ssaRebuildReady=function()return ready end};local function supremeStarFundingStopped()return stopped end;local s={};return "..priorityExpression.." end"))()
    check(priorityValue({},true,false,false),"Intermediate borrowed-cell results retain discovery priority")
    check(priorityValue({},false,false,true),"Mandatory restoration retains priority even after SSA unlock")
    return {passed=passed}
end
