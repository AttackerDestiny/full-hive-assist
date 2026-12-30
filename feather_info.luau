-- Publish replicated facts independently of the serialized, server-verified planner.
-- No inventory writes or remote calls belong in this module.
return function(H)
    local R,report={},H.report
    local closed=false
    local listeners,connections={},{}
    local metrics={Updates=0,Wakes=0,Changes=0,Revision=0,InventoryRevision=0}
    report.InfoUpdates=metrics
    local wake,previousHoney,ready,queueSample,waitingTimer
    local inventory,columns={},{}
    local last={}
    function R.subscribe(fn)
        listeners[fn]=true
        return function()listeners[fn]=nil end
    end
    function R.mark()
        if closed then return end
        metrics.Updates+=1
        for fn in pairs(listeners)do fn()end
    end
    local function changed(reason,conditions)
        if closed then return end
        metrics.Changes+=1
        metrics.LastChange=reason
        if conditions then metrics.Revision+=1 end
        if wake then wake(reason)end
    end
    function R.settings()
        changed("settings",true)
        R.mark()
    end
    function R.honey(value)
        if closed or type(value)~="number"then return end
        report.Honey=value
        local before=previousHoney
        previousHoney=value
        if before~=nil and before~=value then report.HoneyRevision=(report.HoneyRevision or 0)+1 end
        local star=report.StarEggFunding
        if star and star.Target then
            star.Honey=value
            star.Missing=math.max(0,star.Target-value)
            if report.SavingStarEggHoney and report.Phase=="waiting"and
               type(report.Activity)=="string"and report.Activity:find("Saving honey for Star Eggs",1,true)==1 then
                report.Activity=string.format("Saving honey for Star Eggs: %.2fB / %.0fB (%.2fB remaining)",value/1e9,star.Target/1e9,star.Missing/1e9)
            end
        end
        if value==before then return end
        if before and wake then
            local pg=report.Progression or {}
            local function crossed(price)
                return type(price)=="number"and before<price and price<=value
            end
            if crossed(star and star.Target)or crossed(report.RefillHoneyRequired)or crossed(pg.FundsRequired)
                or crossed(report.NextHiveSlotPrice)or crossed(pg.GrowthHoney)or crossed(pg.ReserveHoney)
                or crossed(pg.Status and pg.Status.gearHoney)or crossed(report.Background and report.Background.ReserveHoney)then
                changed("funded")
            end
        end
    end
    -- A completion and its deadline share one continuation. A late completion
    -- cannot resume a replacement worker or clear an outstanding request.
    function R.park(seconds,bind)
        local thread=coroutine.running()
        local active=true
        local timer
        local function finish(reason)
            if not active then return end
            active=false
            if reason and timer then H.cancel(timer)end
            H.defer(thread,reason)
        end
        if seconds~=nil then timer=H.delay(seconds,function()finish()end)end
        bind(finish,timer)
        return coroutine.yield()
    end
    function R.wait(seconds)
        R.mark()
        local why=R.park(seconds,function(resume,timer)wake=resume;waitingTimer=timer end)
        wake=nil;waitingTimer=nil
        if why then metrics.Wakes+=1;metrics.LastWake=why end
    end
    local function observe(key,value)
        if last[key]==value then return false end
        last[key]=value
        return true
    end
    local function hiveChanged(s)
        local count=0
        local dirty=false
        for x,col in pairs(s.Honeycomb or {})do
            if type(col)~="table"then return false end
            local row=columns[x]
            if not row then row={};columns[x]=row end
            for y,b in pairs(col)do
                if type(b)~="table"then return false end
                count+=1
                local gifted=type(b.Traits)=="table"and table.find(b.Traits,"Gifted")~=nil or false
                local old=row[y]
                if not old or old.name~=b.Type or old.level~=b.Lvl or old.birth~=b.Birth or old.gifted~=gifted then
                    row[y]={name=b.Type,level=b.Lvl,birth=b.Birth,gifted=gifted}
                    dirty=true
                end
            end
        end
        for x,row in pairs(columns)do
            local col=s.Honeycomb[x]
            if not col then columns[x]=nil;dirty=true
            else for y in pairs(row)do if col[y]==nil then row[y]=nil;dirty=true end end end
        end
        if observe("occupation",count)then dirty=true end
        if observe("capacity",s.UnlockedCells)then dirty=true end
        if observe("slots",s.Totals and s.Totals.Purchases and s.Totals.Purchases.HiveSlots)then dirty=true end
        return dirty
    end
    local function itemChanged(name,old,value)
        if name=="RoyalJelly"or name=="StarJelly"or name=="Star"or name=="StarTreat"or name=="Basic"
            or name=="Mythic"or name=="GummyBee"or name=="PesticidePlanter"then return true end
        if name=="Ticket"and math.floor(old/1000)~=math.floor(value/1000)then return true end
        local goal=(report.QuestFoodGoals or {})[name]or report.QuestFoodGoal
        if goal and goal.Item==name and old<goal.Required and value>=goal.Required then return true end
        local pg=report.Progression
        if not pg then return false end
        if name=="Ticket"and pg.RequiredTickets and value>=pg.RequiredTickets and old<pg.RequiredTickets then return true end
        for _,row in ipairs(pg.Status and pg.Status.materials or {})do
            if row.item==name then
                local need=row.required or (row.actual and row.deficit and row.actual+row.deficit)
                if need and old<need and value>=need then return true end
            end
        end
        return false
    end
    local names={}
    local function changedNames(key,values)
        local old=names[key]
        if not old then old={};names[key]=old end
        local dirty=false
        if type(values)~="table"then values={}end
        for k,v in pairs(values)do
            local name=type(v)=="table"and v.Name or v
            if name~=old[k]then old[k]=name;dirty=true end
        end
        for k in pairs(old)do if values[k]==nil then old[k]=nil;dirty=true end end
        return dirty
    end
    local lists={"Accessories","Collectors","Sprinklers","Parachutes","DiscoveredBees","DiscGiftTypes"}
    function R.sample(s,force)
        if closed or type(s)~="table"or type(s.Eggs)~="table"then return end
        local dirty,important,conditions=false,false,false
        for name,n in pairs(s.Eggs)do
            if type(n)=="number"and inventory[name]~=n then
                local old=inventory[name]or 0
                inventory[name]=n
                dirty=true
                if name=="PesticidePlanter"then conditions=true end
                if ready and itemChanged(name,old,n)then important=true end
            end
        end
        for name,n in pairs(inventory)do
            if s.Eggs[name]==nil then
                inventory[name]=nil;dirty=true
                if name=="PesticidePlanter"then conditions=true end
                if itemChanged(name,n,0)then important=true end
            end
        end
        if dirty then metrics.InventoryRevision+=1;report.InventoryRevision=metrics.InventoryRevision end
        report.RoyalJelly=s.Eggs.RoyalJelly or 0
        local q=type(s.Quests)=="table"and s.Quests or {}
        local b=type(s.BlenderState)=="table"and s.BlenderState or {}
        local hive=type(s.Honeycomb)=="table"and hiveChanged(s)
        for _,key in ipairs(lists)do if changedNames(key,s[key])then conditions=true end end
        if changedNames("quest",q.Completed)then conditions=true end
        if changedNames("active",q.Active)then conditions=true end
        if observe("equipped",s.EquippedCollector)then conditions=true end
        if observe("recipe",b.Recipe)then important=true end
        if observe("craft",b.StartTime)then important=true end
        local incoming=type(s.IncomingAmulets)=="table"and next(s.IncomingAmulets)or nil
        if observe("incoming",incoming)then important=true end
        if hive or conditions or force then H.publishHive(s)end
        if ready and (hive or conditions or important)then
            changed(hive and "hive"or conditions and "progression"or "inventory",hive or conditions)
        end
        ready=true
        -- Ordinary cache mutations remain visible through the short local UI
        -- tick. Only objective/condition changes notify subscribers, avoiding
        -- a callback per token or honey increment while preserving immediate
        -- planner wakes at meaningful thresholds.
        if important or conditions or hive or force then R.mark()end
    end
    local function connect(signal,fn)
        if signal then connections[#connections+1]=signal:Connect(fn)end
    end
    local function sample(force)
        if closed then return end
        local ok,err=pcall(function()R.sample(H.cache(),force)end)
        if not ok then metrics.Error=tostring(err)end
    end
    function R.attach(p,events,heartbeat)
        local core=p:FindFirstChild("CoreStats")
        local honey=core and core:FindFirstChild("Honey")
        if honey then
            R.honey(honey.Value)
            connect(honey.Changed,function()R.honey(honey.Value)end)
        end
        local function invalidate()
            if closed or queueSample then return end
            queueSample=true
            H.defer(function()queueSample=false;sample(false)end)
        end
        local function progress()
            changed("progression",true)
            invalidate()
        end
        local function attachCharacter(c)
            if R.jump then R.jump:Disconnect();R.jump=nil end
            if R.child then R.child:Disconnect();R.child=nil end
            local hum=c and c:FindFirstChildOfClass("Humanoid")
            if hum then R.jump=hum:GetPropertyChangedSignal("JumpPower"):Connect(progress)
            elseif c and c.ChildAdded then
                R.child=c.ChildAdded:Connect(function(v)if v:IsA("Humanoid")then attachCharacter(c);progress()end end)
            end
        end
        attachCharacter(p.Character)
        connect(p.CharacterAdded,function(c)attachCharacter(c);progress()end)
        local hive=p:FindFirstChild("Honeycomb")
        connect(hive and hive.Changed,progress)
        for _,name in ipairs({"ReceiveItems","GiveItemPackage","QuestsChanged","BeeLevelUp","LocalAmuletEvent"})do
            local event=events:FindFirstChild(name)
            if event and event:IsA("RemoteEvent")then
                connect(event.OnClientEvent,name=="LocalAmuletEvent"and progress or invalidate)
            end
        end
        sample(true)
        -- Some in-place inventory and hive edits emit no dedicated signal.
        -- Compare small cached fields only, never request stats on a heartbeat.
        local elapsed=0
        connect(heartbeat,function(dt)
            elapsed+=dt
            if elapsed<0.2 or closed then return end
            elapsed=0
            if not honey and H.cache()then R.honey(H.cache().Honey)end
            sample(false)
            if H.conditions then H.conditions(metrics.Revision)end
        end)
    end
    function R.destroy()
        closed=true
        for _,c in ipairs(connections)do c:Disconnect()end
        if waitingTimer then H.cancel(waitingTimer);waitingTimer=nil;wake=nil end
        if R.jump then R.jump:Disconnect()end
        if R.child then R.child:Disconnect()end
        table.clear(connections);table.clear(listeners)
    end
    return R
end
