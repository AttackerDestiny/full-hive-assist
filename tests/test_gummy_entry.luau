return function(create)
    local passed=0
    local function check(v,m)assert(v,m);passed+=1 end
    local function fixture(options)
        options=options or {};local e={};local count=2;local inside=false;local fires,moves=0,0
        local stamp,clock,jumps,reads=30,0,0,0
        local run,contact=create({env=e,owner=1,job='job',inside=function()return inside end,
            clock=function()return clock end,
            pending=function()return e.FullHiveUncertain or options.pending end,
            allowed=function()return not options.locked end,
            refresh=function()
                reads+=1
                if options.delayed and jumps>0 then clock+=1;stamp=42 end
                if options.changedStock and jumps>0 then count=1 end
                return {Eggs={Gumdrops=count},Transient={GummyBeeTouchTime=stamp}}
            end,
            part=function()return {}end,near=function()end,release=function()end,
            land=function()end,jump=function()jumps+=1;if not options.stale and not options.delayed then stamp=42 end;return not options.airborne end,
            touch=function()error("Cached touch data is stale")end,serverTime=function()return options.expired and 45 or 42.5 end,
            stock=function()return options.lost and 0 or count end,
            ready=function()return not options.noPrompt end,
            move=function()moves+=1;if options.change then count=0 end end,
            canActivate=function()return true end,
            fire=function()fires+=1;if options.error then error('uncertain')end;count-=1;if not options.timeout and not options.delayed then inside=true end end,
            wait=function(dt)
                clock+=dt
                if options.delayed and clock>=13 then stamp=42 end
                if options.delayed and fires>0 and clock>=31 then inside=true end
            end})
        return run,e,function()return fires,moves,count,jumps,reads end,contact
    end
    local run,e,read=fixture();check(run(),'Native portal arrival verified');check(read()==1 and e.FullHiveUncertain==nil and e.FullHiveGummyEntryReceipt.State=='verified','Exactly one Gumdrop and durable verification')
    local _,_,stock,contact=fixture()
    check(contact({})==42 and stock()==0,"Contact-only audit never spends a Gumdrop")
    local late,_,counts=fixture({delayed=true})
    check(late(),"Delayed contact and arrival still require fresh proof")
    local sends,_,_,jumps,reads=counts()
    check(sends==1 and jumps==1 and reads==4,"One jump, one server touch verification, one activation and one final verification")
    for _,opts in ipairs({{locked=true},{pending=true},{change=true},{changedStock=true},{noPrompt=true},{expired=true},{stale=true},{lost=true},{airborne=true}})do
        local r,_,f=fixture(opts);pcall(r);check(f()==0,'Locked/pending/changed stock never spends')
    end
    for _,opts in ipairs({{error=true},{timeout=true}})do
        local r,env,f=fixture(opts);check(not pcall(r)and env.FullHiveUncertain~=nil,'Unconfirmed entry retains receipt')
        check(not pcall(r)and f()==1,'Uncertain request cannot replay')
    end
    return {passed=passed}
end
