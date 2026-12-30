-- Standalone Luau regression tests. The scheduler never sleeps in real time.
local create=require("../feather_info")
local passed=0
local function check(ok,label)
    assert(ok,label)
    passed+=1
end
local function signal()
    local s={listeners={}}
    function s:Connect(fn)
        self.listeners[fn]=true
        return {Disconnect=function()self.listeners[fn]=nil end}
    end
    function s:fire(...)
        for fn in pairs(self.listeners)do fn(...)end
    end
    return s
end
local function fixture()
    local f={report={},reads=0,draws=0,published=0,checks=0,now=0,timers={},queue={},signals={}}
    local function event()
        local s=signal()
        table.insert(f.signals,s)
        return s
    end
    local function defer(fn,...)
        local args=table.pack(...)
        table.insert(f.queue,function()
            if type(fn)=="thread"then
                local ok,err=coroutine.resume(fn,table.unpack(args,1,args.n))
                assert(ok,err)
            else fn(table.unpack(args,1,args.n))end
        end)
    end
    function f.flush()
        while #f.queue>0 do table.remove(f.queue,1)()end
    end
    function f.advance(dt)
        f.now+=dt
        for _,timer in ipairs(f.timers)do
            if timer.at<=f.now and not timer.cancelled and not timer.fired then
                timer.fired=true;timer.fn()
            end
        end
        f.flush()
    end
    function f.wait()
        local thread=coroutine.create(function()f.api.wait(5)end)
        assert(coroutine.resume(thread))
        assert(coroutine.status(thread)=="suspended")
        return thread
    end
    local function lookup(self,key)return self[key]end
    function f.character()
        local jump=event()
        local hum={GetPropertyChangedSignal=function(_,name)assert(name=="JumpPower");return jump end}
        return {FindFirstChildOfClass=lookup,Humanoid=hum},jump
    end
    f.character1,f.jump=f.character()
    f.honey={Value=10,Changed=event()}
    f.p={FindFirstChild=lookup,CoreStats={FindFirstChild=lookup,Honey=f.honey},Honeycomb={Changed=event()},
        CharacterAdded=event(),Character=f.character1}
    f.heartbeat=event()
    f.events={FindFirstChild=lookup}
    for _,name in ipairs({"ReceiveItems","GiveItemPackage","QuestsChanged","BeeLevelUp","LocalAmuletEvent"})do
        f.events[name]={OnClientEvent=event(),IsA=function(_,kind)return kind=="RemoteEvent"end}
    end
    f.stats={Honey=10,Eggs={RoyalJelly=4,Ticket=998,Treat=3900,Oil=3},Quests={Completed={},Active={}},
        Honeycomb={x1={y1={Type="Basic",Birth=1,Lvl=2,Traits={}}}},UnlockedCells=32}
    f.api=create({report=f.report,defer=defer,
        delay=function(dt,fn)
            local timer={at=f.now+dt,fn=fn}
            table.insert(f.timers,timer)
            return timer
        end,
        cancel=function(timer)timer.cancelled=true end,
        cache=function()f.reads+=1;return f.stats end,
        publishHive=function(s)assert(s==f.stats);f.published+=1 end,
        conditions=function()f.checks+=1 end})
    f.remove=f.api.subscribe(function()f.draws+=1 end)
    f.api.attach(f.p,f.events,f.heartbeat)
    f.metrics=f.report.InfoUpdates
    return f
end

do
    local f=fixture()
    check(f.report.Honey==10 and f.report.RoyalJelly==4 and f.published==1,"Initial attach publishes current data")
    local initial=f.draws
    local inventoryRevision=f.metrics.InventoryRevision
    for i=1,100 do
        f.events.ReceiveItems.OnClientEvent:fire()
        f.events.BeeLevelUp.OnClientEvent:fire()
    end
    f.stats.Eggs.Oil=4
    check(f.reads==1 and #f.queue==1,"Bursts queue exactly one deferred cache read")
    f.flush()
    check(f.reads==2 and f.metrics.InventoryRevision==inventoryRevision+1 and f.draws==initial,"Deferred sample sees late in-place mutation without render spam")
    f.heartbeat:fire(0.1)
    check(f.reads==2,"No per-frame cache scans")
    f.stats.Eggs.Oil=5
    f.events.GiveItemPackage.OnClientEvent:fire()
    f.flush()
    check(f.metrics.InventoryRevision==inventoryRevision+2 and f.draws==initial,"An event during heartbeat cooldown is retained")
    f.stats.Eggs.Oil=6
    f.heartbeat:fire(0.11)
    check(f.reads==4 and f.checks==1 and f.metrics.InventoryRevision==inventoryRevision+3 and f.draws==initial,"Heartbeat catches unsignaled inventory change")
    f.heartbeat:fire(0.2)
    check(f.draws==initial and f.published==1,"Unchanged cache publishes nothing")
    f.api.sample(f.stats,true)
    check(f.published==2 and f.metrics.Changes==0,"Forced publication does not wake unchanged planner")
end
do
    local f=fixture()
    local thread=f.wait()
    local before=f.draws
    f.honey.Changed:fire()
    check(f.draws==before,"Duplicate honey signal does not redraw")
    f.api.settings()
    f.events.QuestsChanged.OnClientEvent:fire()
    f.events.LocalAmuletEvent.OnClientEvent:fire()
    f.flush()
    check(coroutine.status(thread)=="dead"and f.metrics.Wakes==1 and f.metrics.LastWake=="settings","Competing wake reasons share one continuation")
    check(f.metrics.Revision>=1 and f.reads==2,"Progression changes invalidate conditions and coalesce cache reads")
    thread=f.wait()
    f.advance(5)
    check(coroutine.status(thread)=="dead"and f.metrics.Wakes==1,"Ordinary timer is not a data-change wake")
end
for _,report in ipairs({
    {StarEggFunding={Target=100}}, {RefillHoneyRequired=100}, {Progression={FundsRequired=100}},
    {Progression={GrowthHoney=100}}, {Progression={ReserveHoney=100}}, {NextHiveSlotPrice=100},
    {Progression={Status={gearHoney=100}}}, {Background={ReserveHoney=100}},
})do
    local f=fixture()
    for k,v in pairs(report)do f.report[k]=v end
    local thread=f.wait()
    for i=11,99 do f.honey.Value=i;f.honey.Changed:fire()end
    f.flush()
    check(f.report.Honey==99 and f.metrics.Wakes==0 and coroutine.status(thread)=="suspended","Honey ticks update display without waking")
    f.honey.Value=100;f.honey.Changed:fire();f.honey.Changed:fire()
    f.advance(10)
    check(f.metrics.Wakes==1 and f.metrics.LastWake=="funded" and coroutine.status(thread)=="dead","Exactly one wake when cost is reached")
    if report.StarEggFunding then check(report.StarEggFunding.Missing==0,"Star deficit updated immediately")end
end
do
    local f=fixture()
    local first,second,resumes
    resumes=0
    local thread=coroutine.create(function()
        local a=f.api.park(1,function(done)first=done end)
        assert(a==nil)
        resumes+=1
        local b=f.api.park(5,function(done)second=done end)
        assert(b=="response")
        resumes+=1
    end)
    assert(coroutine.resume(thread))
    f.advance(1)
    first("late");f.flush()
    check(resumes==1 and coroutine.status(thread)=="suspended","Expired completion cannot resume a new wait")
    second("response");second("duplicate");f.advance(10)
    check(resumes==2 and f.timers[2].cancelled and coroutine.status(thread)=="dead","Completion cancels deadline and resumes once")
end
do
    local f=fixture()
    local s=f.stats
    local function wake(reason,mutate)
        local thread=f.wait()
        mutate()
        f.api.sample(s)
        f.flush()
        check(coroutine.status(thread)=="dead" and f.metrics.LastWake==reason,"Missing "..reason.." wake")
    end
    f.report.QuestFoodGoal={Item="Treat",Required=4000}
    f.report.Progression={Status={materials={{item="Oil",required=6}}}}
    local thread=f.wait()
    s.Eggs.Treat=3999;s.Eggs.Oil=5;s.Eggs.Ticket=999
    f.api.sample(s);f.flush()
    check(coroutine.status(thread)=="suspended","Below-threshold changes do not wake")
    s.Eggs.Treat=4000;f.api.sample(s);f.flush()
    check(coroutine.status(thread)=="dead","Whole required food wakes immediately")
    wake("inventory",function()s.Eggs.Oil=6 end)
    wake("inventory",function()s.Eggs.Ticket=1000 end)
    wake("inventory",function()s.Eggs.RoyalJelly=nil end)
    check(f.report.RoyalJelly==0,"Absent jelly clears old count")
    wake("progression",function()s.Eggs.PesticidePlanter=1 end)
    wake("progression",function()s.Eggs.PesticidePlanter=nil end)
    local b=s.Honeycomb.x1.y1
    wake("hive",function()b.Lvl+=1 end)
    wake("hive",function()b.Birth+=1 end)
    wake("hive",function()b.Type="Cool"end)
    wake("hive",function()b.Traits[1]="Gifted"end)
    wake("hive",function()b.Traits[1]=nil end)
    wake("hive",function()s.Honeycomb.x1.y1=nil end)
    wake("hive",function()s.Honeycomb.x1.y1=b end)
    wake("hive",function()s.UnlockedCells+=1 end)
    wake("hive",function()s.Honeycomb.x1={y2=b}end)
    wake("hive",function()s.Honeycomb.x1={y1=b}end)
    wake("progression",function()s.Quests.Completed.Test=true end)
    wake("progression",function()s.Quests.Active={{Name="New"}}end)
    wake("progression",function()s.Quests.Active[1].Name="Next" end)
end
do
    local f=fixture()
    local old=f.jump
    local character,jump=f.character()
    f.p.CharacterAdded:fire(character)
    check(not next(old.listeners)and next(jump.listeners),"Respawn replaces jump listener")
    f.remove()
    local before=f.draws
    f.api.mark()
    check(f.draws==before,"Subscriber can disconnect independently")
    f.api.subscribe(function()error("destroyed subscriber")end)
    f.api.destroy()
    f.flush();f.api.mark();f.api.settings();f.api.honey(9)
    check(f.reads==1 and f.report.Honey==10,"Queued sample and late writes ignored after shutdown")
    for _,s in ipairs(f.signals)do check(not next(s.listeners),"Leaked event listener")end
end
do
    local f=fixture();local complete;local ended=0
    local thread=coroutine.create(function()f.api.park(nil,function(resume)complete=resume end);ended+=1 end)
    assert(coroutine.resume(thread))
    f.advance(120)
    check(coroutine.status(thread)=="suspended"and ended==0,"Read-only completion wait has no synthetic deadline")
    complete("completed");f.flush()
    check(coroutine.status(thread)=="dead"and ended==1,"Original read completion resumes its own worker")
    complete("completed");f.flush()
    check(ended==1,"Duplicate completion cannot resume or replay a request")
end
print("PASS feather_info",passed)
