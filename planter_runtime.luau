-- Serialized planter jobs. A dispatched action is never retried without proof.
return function(H)
    local R,nextCheck,nextObserve={},nil,nil
    local env,report=H.env,H.report
    local state=env.FullHivePlanterState
    if not state then state={Owner=H.owner,LastFields={},Degradation={},PlantedAt={}};env.FullHivePlanterState=state end
    assert(state.Owner==H.owner,"Planter state belongs to another account")
    state.PlantedAt=state.PlantedAt or{}
    local function blocked()
        return H.blocked()or env.FullHivePending~=nil or env.AutoHivePendingRequest~=nil
            or env.FullHiveUncertain~=nil or env.AutoHiveUncertain~=nil
            or env.FullHiveStarRunning==true or env.AutoGiftedStarRunning==true
    end
    function R.restore()
        local lease=env.FullHivePlanterAtlasLease
        if not lease then return true end
        if env.FullHivePending or env.AutoHivePendingRequest or env.FullHiveUncertain or env.AutoHiveUncertain
            or env.FullHiveStarRunning or env.AutoGiftedStarRunning then return false end
        if lease.Owner~=H.owner or lease.Job~=H.job then return false end
        if H.atlasEnabled()==false then H.setAtlas(lease.Previous)end
        env.FullHivePlanterAtlasLease=nil;return true
    end
    local function control()
        local current=H.atlasEnabled()
        if type(current)~="boolean"then return false,"Atlas planter worker state unavailable"end
        local lease=env.FullHivePlanterAtlasLease
        if lease and(lease.Owner~=H.owner or lease.Job~=H.job)then return false,"Foreign planter control lease retained"end
        if not lease then lease={Owner=H.owner,Job=H.job,Previous=current};env.FullHivePlanterAtlasLease=lease end
        if current then H.setAtlas(false)end
        return H.atlasEnabled()==false,"Waiting for Atlas planter worker to stop"
    end
    local function activeByActor(f,actor)
        for _,v in ipairs(f.active)do if v.actor==actor then return v end end
    end
    local function same(a,b)
        return a and b and a.kind==b.kind and a.type==b.type and a.field==b.field and a.actor==b.actor
            and a.nectarHarvest==b.nectarHarvest
    end
    -- Cached observation runs independently of hive/progression waits. Only step
    -- owns movement and dispatches actions through the serialized worker.
    function R.observe(s)
        if nextObserve and H.clock()<nextObserve then return false end
        nextObserve=H.clock()+10
        local f=H.facts(s,state)
        if not f then return false end
        local p=H.policy.plan(f)
        local previous=report.Planters or{}
        local status=report.PlanterJobRunning and previous.Status
            or not H.enabled()and"Feather planter manager paused or disabled"
            or blocked()and"Planter maintenance waiting for the active action to finish"or p.reason
        report.Planters={Status=status,Profile=p.profile,Targets=p.targets,Minimums=p.minimums,
            Priority=H.policy.nectarOrder,TicketAllowed=p.ticketAllowed,Nectar=f.nectar,Active=f.active,
            NextPurchase=p.purchase,Material=p.material,Action=p.kind,Field=p.field,Type=p.type,
            AtlasDisabled=previous.AtlasDisabled,ObservedAt=H.clock()}
        return true
    end
    function R.step(s)
        if not H.enabled()then
            if not H.dryRun()then R.restore()end
            report.Planters={Status="Feather planter manager disabled"};return false
        end
        if nextCheck and H.clock()<nextCheck then return false end
        nextCheck=H.clock()+10
        if blocked()then
            report.Planters=report.Planters or{}
            report.Planters.Status="Planter maintenance waiting for the active action to finish"
            return false
        end
        local controlled,why=true,nil
        if not H.dryRun()then controlled,why=control()end
        if not controlled then report.Planters={Status=why};return false end
        local f=H.facts(s,state)
        if not f then report.Planters={Status="Planter data unavailable; no actions sent"};return false end
        local p=H.policy.plan(f)
        report.Planters={Status=p.reason,Profile=p.profile,Targets=p.targets,Minimums=p.minimums,Priority=H.policy.nectarOrder,TicketAllowed=p.ticketAllowed,Nectar=f.nectar,Active=f.active,
            NextPurchase=p.purchase,Material=p.material,Action=p.kind,Field=p.field,Type=p.type,AtlasDisabled=not H.dryRun()}
        if p.kind=="wait"then return false end
        if H.dryRun()then report.Planters.Status="Dry run: "..p.kind.." "..p.type.." in "..p.field;return false end
        H.acquire()
        report.PlanterJobRunning=true
        local worked,result=pcall(function()
            if blocked()or not H.enabled()then return false end
            local fresh=H.facts(H.refresh(),state)
            if not fresh or not fresh.allowed[p.field]then return false end
            local current=H.policy.plan(fresh)
            if not same(p,current)then return false end
            report.Planters.Status="Moving to "..p.field.." to "..p.kind.." "..p.type
            H.move(p,fresh)
            if blocked()or not H.enabled()then return false end
            local before=H.refresh();fresh=H.facts(before,state)
            if not fresh or not fresh.allowed[p.field]then return false end
            current=H.policy.plan(fresh)
            if not same(p,current)then return false end
            local old=p.actor and activeByActor(fresh,p.actor)
            if p.kind=="harvest"and(not old or old.growth<1 and p.nectarHarvest~=true)then return false end
            if not H.canDispatch(p,fresh)then return false end
            local item=assert(fresh.items[p.type],"Planter inventory identifier unavailable")
            local count=before.Eggs[item]or 0
            local actors={};for _,v in ipairs(fresh.active)do actors[v.actor]=true end
            local receipt={Name=p.kind=="plant"and"PlayerActivesCommand"or"PlanterModelCollect",Kind="planter-"..p.kind,
                Owner=H.owner,Job=H.job,Type=p.type,Field=p.field,Actor=p.actor,Item=item,Inventory=count,
                Actors=actors,Growth=old and old.growth,NectarHarvest=p.nectarHarvest==true,Consumable=p.type=="Ticket"and fresh.types.Ticket and fresh.types.Ticket.Reusable==false,Started=H.clock()}
            assert(not blocked(),"Planter work changed before dispatch")
            env.FullHiveUncertain=receipt;env.FullHivePending=receipt
            local ok,err=pcall(H.dispatch,p,fresh)
            if env.FullHivePending==receipt then env.FullHivePending=nil end
            assert(ok,"Planter dispatch uncertain; receipt retained; no retry: "..tostring(err))
            local deadline=H.clock()+12
            repeat
                H.wait(0.25)
                local after=H.refresh();local af=H.facts(after,state)
                if af then
                    local proved,proof=H.policy.receiptProof(receipt,after.Eggs,af.active,H.owner,H.job)
                    if proved then
                        receipt.NewActor=proof.NewActor;receipt.After=proof
                        assert(env.FullHiveUncertain==receipt,"Planter receipt changed")
                        receipt.ProvedAt=H.clock();env.FullHiveUncertain=nil;report.LastPlanterAction=receipt
                        report.Actions=(report.Actions or 0)+1
                        if p.kind=="harvest"then
                            state.PlantedAt[p.actor]=nil
                            state.LastFields[p.type]=p.field
                            if old.growth==1 and H.policy.causticRoutes and H.policy.causticRoutes[p.type]==p.field then
                                -- Confirmed full harvest attempt, not proof that reward tokens were collected.
                                state.LastFields["CausticHarvest:"..p.type]=tostring(os.time())
                            end
                            state.Degradation[p.field]={Value=old.degradation or 0,At=H.clock()}
                            H.saveHistory(state.LastFields)
                            H.loot(p,old)
                        else state.PlantedAt[receipt.NewActor]={Job=H.job,At=H.clock(),Session=af.session}end
                        report.Planters.Status=p.kind.." confirmed: "..p.type.." in "..p.field
                        nextCheck=nil
                        return true
                    end
                end
            until H.clock()>=deadline
            error("Planter outcome uncertain; receipt retained; no retry",0)
        end)
        local released,releaseError=pcall(H.release)
        report.PlanterJobRunning=nil
        if not released then error(releaseError,0)end
        if not worked then error(result,0)end
        return result==true
    end
    return R
end
