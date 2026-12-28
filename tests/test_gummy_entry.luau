return function(create)
    local passed=0
    local function check(v,m)assert(v,m);passed+=1 end
    local function fixture(options)
        options=options or {};local e={};local count=2;local inside=false;local fires,moves=0,0
        local stamp=30
        local run,contact=create({env=e,owner=1,job='job',inside=function()return inside end,
            pending=function()return e.FullHiveUncertain or options.pending end,
            allowed=function()return not options.locked end,
            refresh=function()return {Eggs={Gumdrops=count}}end,
            part=function()return {}end,near=function()end,release=function()end,
            land=function()end,jump=function()if not options.stale then stamp=42 end;return not options.airborne end,
            touch=function()return stamp end,serverTime=function()return options.expired and 45 or 42.5 end,
            stock=function()return options.lost and 0 or count end,
            ready=function()return not options.noPrompt end,
            move=function()moves+=1;if options.change then count=0 end end,
            canActivate=function()return true end,
            fire=function()fires+=1;if options.error then error('uncertain')end;count-=1;if not options.timeout then inside=true end end,
            wait=function()end})
        return run,e,function()return fires,moves,count end,contact
    end
    local run,e,read=fixture();check(run(),'Native portal arrival verified');check(read()==1 and e.FullHiveUncertain==nil and e.FullHiveGummyEntryReceipt.State=='verified','Exactly one Gumdrop and durable verification')
    local _,_,stock,contact=fixture()
    check(contact({})==42 and stock()==0,"Contact-only audit never spends a Gumdrop")
    for _,opts in ipairs({{locked=true},{pending=true},{change=true},{noPrompt=true},{expired=true},{stale=true},{lost=true},{airborne=true}})do
        local r,_,f=fixture(opts);pcall(r);check(f()==0,'Locked/pending/changed stock never spends')
    end
    for _,opts in ipairs({{error=true},{timeout=true}})do
        local r,env,f=fixture(opts);check(not pcall(r)and env.FullHiveUncertain~=nil,'Unconfirmed entry retains receipt')
        check(not pcall(r)and f()==1,'Uncertain request cannot replay')
    end
    return {passed=passed}
end
