return function(P,T,runtime,Star)
    local passed=0
    local function check(v,m)assert(v,m);passed+=1 end
    local body=assert(runtime:match('(local function postStarRebuildPlan%(s%).-)\nlocal function hiveHoneyReserve'))
    local make=assert(loadstring('return function(Config,Types,StarState,Policy,cells,slots) local function scan()return cells,slots end;local function starEggUses(s)return StarState.usage(s).used end;local rollTask;'..body..';return postStarRebuildPlan,postStarRebuild end'))()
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
    return {passed=passed}
end
