return function(M)
    local passed=0
    local function check(v,msg)assert(v,msg);passed+=1 end
    local function clone(t)if type(t)~="table"then return t end;local o={};for k,v in pairs(t)do o[k]=clone(v)end;return o end
    local old={Type="Supreme Ant Amulet",Mods={{Type="BaseProductionRate",Value=2.04,Op="Mul"}}}
    local new={Type="Bronze Ant Amulet",Mods={{Type="BaseProductionRate",Value=1.25,Op="Mul"}}}
    local r={Kind="keep-amulet",Name="ClientRejectAmulet",Owner=7,Job="job",Started=12,Item=new.Type,Offer=new,Before=old}
    local function group(t)return t:find("Ant")and"Ant"or"Moon"end
    local s={Amulets={Ant=clone(old)}}
    check(M.prove(r,s,clone(s),group,7,"job"),"Two fresh server snapshots prove original Supreme kept without replaying Bronze rejection")
    for _,field in ipairs({"Owner","Job","Name","Kind","Item"})do
        local bad=clone(r);bad[field]="foreign"
        check(not M.prove(bad,s,s,group,7,"job"),"Wrong receipt identity cannot reconcile: "..field)
    end
    check(not M.prove(r,nil,s,group,7,"job")and not M.prove(r,s,nil,group,7,"job"),"Both snapshots are required")
    local pending=clone(s);pending.IncomingAmulets={Ant={new}}
    check(not M.prove(r,s,pending,group,7,"job"),"Still pending offer never clears receipt")
    local changed=clone(s);changed.Amulets.Ant.Mods[1].Value=2.03
    check(not M.prove(r,s,changed,group,7,"job"),"Even a small original modifier difference blocks proof")
    check(not M.prove(r,s,{Amulets={Ant=new}},group,7,"job"),"Equipped new amulet is not a successful Keep Old")
    check(not M.prove(r,s,{Amulets={}},group,7,"job"),"Unknown current amulet stays blocked")
    check(not M.prove(r,s,{Amulets=s.Amulets,IncomingAmulets=false},group,7,"job"),"Malformed offer state stays blocked")
    local function fixture(options)
        options=options or{}
        local env={FullHiveUncertain=clone(r),FullHiveStop=options.stopped==true}
        local reads,closes=0,0
        local H={env=env,owner=7,job="job",getGroup=group,wait=function()end,
            refresh=function()
                reads+=1;if options.readError then error("server unavailable")end
                if options.changed and reads==2 then return changed end
                return options.pendingOffer and pending or clone(s)
            end,
            dismiss=function(offer)closes+=1;check(offer.Type==new.Type,"Only the exact retained offer is dismissed")end}
        if options.running then env.FullHiveRunning=true end
        if options.pending then env.FullHivePending={}end
        if options.foreign then env.FullHiveUncertain.Job="foreign"end
        return H,env,function()return reads,closes end
    end
    local H,e,counts=fixture({stopped=true});local original=e.FullHiveUncertain
    check(M.try(H)and not e.FullHiveUncertain,"Archive proven receipt and clear only that uncertainty")
    local reads,closes=counts()
    check(reads==2 and closes==1 and e.FullHiveStop==true,"No decision remote; two reads and local dismissal preserve human stop")
    local archive=e.FullHiveAmuletReconciliations[e.FullHiveAmuletRepair.Archive]
    check(archive.NoReplay and archive.Original.Started==original.Started and archive.Original.Offer.Type==new.Type,"Original receipt is copied into permanent no-replay evidence")
    check(archive.FirstCurrent.Type==old.Type and archive.SecondCurrent.Type==old.Type,"Both actual equipped snapshots are preserved")
    check(not M.try(H)and select(1,counts())==2,"Already reconciled receipt cannot execute again")
    for _,o in ipairs({{running=true},{pending=true},{foreign=true},{pendingOffer=true},{changed=true},{readError=true}})do
        H,e,counts=fixture(o)
        check(not M.try(H)and e.FullHiveUncertain~=nil and select(2,counts())==0,"Unproven/active/foreign work never clears or dismisses")
    end
    return {passed=passed}
end
