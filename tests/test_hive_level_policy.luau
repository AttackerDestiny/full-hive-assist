return function(P)
    local passed=0;local function check(v,m)assert(v,m);passed+=1 end
    local function copy(t)local r={};for k,v in pairs(t)do r[k]=type(v)=="table"and copy(v)or v end;return r end
    local cells={};local s={Honey=1e9,Eggs={Treat=0},UnlockedCells=50,Totals={Purchases={Eggs={Treat=100}}},Honeycomb={}}
    for i=1,50 do local c={x=(i-1)%5+1,y=math.floor((i-1)/5)+1,bee={Type='Cool',Birth=i,Lvl=14,Bond=990,Traits={}}};cells[i]=c;s.Honeycomb['x'..c.x]=s.Honeycomb['x'..c.x]or{};s.Honeycomb['x'..c.x]['y'..c.y]=c.bee end
    local function plan(stats,c,cap)return P.plan(stats or s,c or cells,cap or 50,1000,function()return 10 end,1.2,0)end
    local p=plan();check(p.treats==50 and p.cost==500000 and p.affordable,'Per-cell ceil uses Puppy bonus and full hive total')
    s.Honey=499999;check(not plan().affordable,'One-short full pool saves rather than buying partial hive')
    s.Honey=500000;check(plan().affordable,'Exact whole-hive budget admits')
    s.Eggs.Treat=49;check(plan().missing==1 and plan().cost==10000,'Existing Treats deducted exactly')
    s.Eggs.Treat=50;s.Honey=0;check(plan().affordable and plan().missing==0,'Owned whole pool requires no honey purchase')
    check(not plan(s,cells,49).active,'49 unlocked slots never start level15 saving')
    local fewer=copy(cells);table.remove(fewer);check(not plan(s,fewer).active,'Fill missing cell before whole hive feeding')
    check(P.treatCost(1,0)==100 and P.treatCost(100,0)==505000,'Original Treat pricing ramp')
    check(P.treatCost(10,95)==99000 and P.treatCost(100,100)==1000000,'Price ramp boundary and cap')
    local bad=copy(cells);bad[1].bee.Bond=nil;check(plan(s,bad).error~=nil,'Unknown bond fails closed')
    local before=P.capture(s,cells,cells[1],1,1000)
    local fresh=copy(s);fresh.Eggs.Treat=49;fresh.Honeycomb.x1.y1.Lvl=15;fresh.Honeycomb.x1.y1.Bond=1002
    check(P.validate(before,49,true,fresh.Honeycomb,fresh),'Exact feeding receipt proves level15 and bond')
    fresh.Honeycomb.x1.y1.Lvl=14;check(not P.validate(before,49,true,fresh.Honeycomb,fresh),'Under-level result retains uncertainty');fresh.Honeycomb.x1.y1.Lvl=15
    fresh.Honeycomb.x2.y1.Type='Music';check(not P.validate(before,49,true,fresh.Honeycomb,fresh),'Another bee changing blocks receipt');fresh.Honeycomb.x2.y1.Type='Cool'
    check(not P.validate(before,48,true,fresh.Honeycomb,fresh),'Wrong consumption cannot reconcile')
    for _,c in ipairs(cells)do c.bee.Lvl=15;c.bee.Bond=1000 end
    check(plan().complete and plan().treats==0,'Already-level15 hive releases honey reservation')
    return {passed=passed}
end
