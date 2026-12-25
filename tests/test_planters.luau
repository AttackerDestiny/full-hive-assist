return function(P,makeRuntime,Progression)
    local passed=0
    local function check(v,m)assert(v,m);passed+=1 end
    check(P.insidePoint(0,-0.5,-65.91,40.35,65.75),"Native Sunflower planter 0.16 studs over edge remains mapped")
    check(not P.insidePoint(0,0,-67,40.35,65.75),"Edge tolerance does not accept unrelated ground")
    check(not P.insidePoint(0,25,0,40,65),"Vertically separated arenas are not merged")
    local nativeTypes={["Red Clay"]={MaxGrowth=21600},Tacky={MaxGrowth=28800},["Blue Clay"]={MaxGrowth=21600}}
    check(P.nectarHarvestReady({type="Red Clay",growth=0.738,age=3540},nativeTypes),"Atlas Red Clay growth-hours authorize harvest despite short tracked minimum")
    check(P.nectarHarvestReady({type="Tacky",growth=0.719,age=3540},nativeTypes),"Atlas Tacky growth-hours survive inherited planter history")
    check(not P.nectarHarvestReady({type="Blue Clay",growth=0.235,age=4560},nativeTypes),"Blue Clay below two growth-hours is not harvested")
    check(P.nectarHarvestReady({type="Red Clay",growth=1/3},nativeTypes),"Native two-growth-hour boundary is exact")
    check(not P.nectarHarvestReady({type="Red Clay",growth=1/3-0.000001},nativeTypes),"Growth time never rounds up before threshold")
    check(not P.nectarHarvestReady({type="Unknown",growth=0.9},nativeTypes),"Unknown native duration cannot invent growth time")
    local owned={["Plastic Planter"]=true,["Red Clay Planter"]=true,["Blue Clay Planter"]=true}
    local t,profile=P.targets(owned)
    check(t.Motivating==23 and t.Comforting==23 and not t.Satisfying,"Starter reusable planters target two nectars, 23h each")
    owned.TackyPlanter=true;t=P.targets(owned)
    check(t.Satisfying>0 and not t.Refreshing,"Tacky expands targets to three")
    owned["Pesticide Planter"]=true;t=P.targets(owned)
    check(t.Refreshing>0 and t.Invigorating>0,"Base four unlock five adaptive targets")
    local missing={}
    for _,id in ipairs(P.order)do check(P.nextPurchase(missing)==id,"Guide purchase order "..id);missing[id]=true end
    check(not P.nextPurchase(missing),"Completed guide has no extra purchases")
    for i,id in ipairs(P.order)do
        local f={featherPlanters=true,ownedGear={},capacity=50,inventory={},beeCounts={Baby=4,Music=4,Shy=3}}
        for n=1,i-1 do f.ownedGear[P.order[n]]=true end
        if i>1 then f.ownedGear[P.order[i-1]]=nil;check(not Progression.gearPrerequisite(f,id),"Missing predecessor blocks "..id)end
    end
    local f={owned=owned,inventory={},catalog={gear={}},active={},available={Plastic=true,["Red Clay"]=true,["Blue Clay"]=true,Tacky=true,Pesticide=true},
        allowed={},nectar={},types={},colors={},lastFields={},degradation={}}
    for name,fields in pairs(P.fields)do f.nectar[name]=0;for _,field in ipairs(fields)do f.allowed[field]=true end end
    for name in pairs(f.available)do f.types[name]={Reusable=true,MaxGrowth=7200,NectarMultipliers={},GrowthMultipliers={}}end
    local r=P.plan(f);check(r.kind=="plant"and f.allowed[r.field],"Schedules accessible owned reusable planter")
    check(r.type~="Plastic"and r.type~="Candy","Base four replace Plastic/Candy for maintenance efficiency")
    local previous=r.field
    for _,fields in pairs(P.fields)do for _,field in ipairs(fields)do f.allowed[field]=false end end
    check(P.plan(f).kind=="wait","Locked fields never cause travel")
    f.allowed[previous]=true;f.active={{type=r.type,field=previous,actor=1,growth=0.9999}}
    check(P.plan(f).kind~="harvest","99.99% is not full grown")
    f.active[1].growth=1;r=P.plan(f)
    check(r.kind=="harvest"and r.actor==1,"100% harvest eligible")
    f.active[1].growth=0.3;f.active[1].age=7200;r=P.plan(f)
    check(r.kind=="harvest"and r.nectarHarvest==true,"Complete base four allow timed two-hour nectar harvest")
    f.active[1].age=7199;check(P.plan(f).kind~="harvest","Two-hour cycle never rounds placement age up")
    f.active[1].age=7200;f.owned["Pesticide Planter"]=false
    check(P.plan(f).kind~="harvest","Material-building phase never harvests early")
    f.owned["Pesticide Planter"]=true;f.active[1].age=nil
    check(P.plan(f).kind~="harvest","Unknown placement age waits until full grown")
    f.active[1].growth=1
    f.allowed[previous]=false;check(P.plan(f).kind~="harvest","Even fully grown harvest needs field access")
    f.active[1].growth=nil;check(P.plan(f).kind=="wait","Unreadable growth fails closed")
    f.active={};f.allowed[previous]=true;f.active={{type="Plastic",field=previous,actor=1,growth=0.1},{type="Tacky",field=previous,actor=2,growth=0.2},{type="Red Clay",field=previous,actor=3,growth=0.3}}
    check(P.plan(f).kind=="wait","Three occupied slots prevent planting")
    local goal,nextId=P.materialGoal({["Plastic Planter"]=true},{SoftWax=0},{gear={["Red Clay Planter"]={items={SoftWax=20}}}})
    check(goal.planter=="Plastic"and goal.field=="Rose Field"and nextId=="Red Clay Planter","Guide wax route uses Plastic Rose")
    goal=P.materialGoal({["Plastic Planter"]=true},{},{gear={}})
    check(goal and goal.item=="CausticWax"and goal.field=="Rose Field","First Caustic preparation survives excluded Red Clay purchase")
    check(not P.materialGoal({["Plastic Planter"]=true},{CausticWax=1},{gear={}}),"One actual Caustic releases Plastic to nectar")
    check(not P.materialGoal({["Plastic Planter"]=true},{},{gear={}},{FirstCaustic="verified"}),"Previously observed wax does not chase cooldown after consumption")
    goal=P.materialGoal({["Plastic Planter"]=true,["Red Clay Planter"]=true,["Blue Clay Planter"]=true,TackyPlanter=true},{},{gear={["Pesticide Planter"]={items={CausticWax=3,HardWax=10}}}})
    check(goal.planter=="Red Clay"and goal.field=="Pumpkin Patch"and goal.item=="HardWax","Red Pumpkin builds needed wax before Clover")
    local guideOwned={["Plastic Planter"]=true,["Red Clay Planter"]=true,["Blue Clay Planter"]=true,TackyPlanter=true}
    local guideCatalog={gear={["Pesticide Planter"]={items={CausticWax=3,HardWax=10,SoftWax=20}}}}
    goal=P.materialGoal(guideOwned,{HardWax=10,SoftWax=20},guideCatalog,{},100)
    check(goal.planter=="Blue Clay"and goal.field=="Clover Field","After other wax Blue Clay farms missing Caustic")
    goal=P.materialGoal(guideOwned,{HardWax=10,SoftWax=20},guideCatalog,{["CausticHarvest:Blue Clay"]="100"},101)
    check(goal.planter=="Red Clay"and goal.field=="Clover Field","Red Clay gets its independent Clover reward while Blue cooldown runs")
    local timers={["CausticHarvest:Blue Clay"]="100",["CausticHarvest:Red Clay"]="100"}
    check(not P.materialGoal(guideOwned,{HardWax=10,SoftWax=20},guideCatalog,timers,101),"Both cooldowns release planters to nectar despite remaining Caustic deficit")
    check(not P.causticReady("Blue Clay",timers,100+P.causticCooldown),"Atlas exact cooldown boundary remains unavailable")
    check(P.causticReady("Blue Clay",timers,101+P.causticCooldown),"Expired Atlas cooldown allows needed reward again")
    check(not P.materialGoal(guideOwned,{HardWax=10,SoftWax=20,CausticWax=3},guideCatalog,{},100),"Enough actual recipe rewards release nectar priority")
    guideOwned["Pesticide Planter"]=true
    check(not P.materialGoal(guideOwned,{},guideCatalog,{},100),"Finished four-planter guide never chases other planter rewards")
    check(not P.causticRoutes.Tacky and not P.causticRoutes.Pesticide,"Reward extension is confined to Plastic and clay guide routes")
    do
        local done={["Red Clay Planter"]=true,["Blue Clay Planter"]=true,TackyPlanter=true,["Pesticide Planter"]=true}
        check(not P.nextPurchase(done),"Owned four guide planters never purchase Plastic or additional planters")
        check(not P.materialGoal(done,{}, {gear={["Plastic Planter"]={items={SoftWax=99}},PetalPlanter={items={CausticWax=99}}}}, {},100),"Completed guide ignores all further reward deficits")
        check(not P.materialGoal({["Plastic Planter"]=true},{},{gear={}},{FirstCaustic="verified"},100),"After first actual Caustic, wait for Red Clay purchase while nectar remains eligible")
    end
    local function fixture(kind,fail)
        local now=0;local sent=0;local released=0;local enabled=true;local atlas=true;local before=true
        local env={};local report={Actions=0};local stock=kind=="plant"and 1 or 0
        local records=kind=="harvest"and{{actor=7,type="Plastic",field="Rose Field",growth=1}}or{}
        local fs={owned={},inventory={},catalog={},active=records,available={},allowed={["Rose Field"]=true},nectar={},items={Plastic="PlasticPlanter"}}
        local policy={receiptProof=P.receiptProof,plan=function()
            return {kind=kind,type="Plastic",field="Rose Field",actor=kind=="harvest"and 7 or nil}
        end}
        local h={env=env,report=report,owner=1,job="job",policy=policy,enabled=function()return enabled end,
            dryRun=function()return false end,blocked=function()return false end,clock=function()return now end,
            wait=function(n)now+=n end,atlasEnabled=function()return atlas end,setAtlas=function(v)atlas=v end,
            facts=function()return fs end,acquire=function()end,release=function()released+=1 end,
            refresh=function()return {Eggs={PlasticPlanter=stock}}end,
            move=function()if fail=="access"then fs.allowed["Rose Field"]=false end end,
            canDispatch=function()return true end,saveHistory=function()end,loot=function()end,
            dispatch=function()
                sent+=1
                if fail=="dispatch"then error("lost response")end
                if fail=="outcome"then return end
                if kind=="plant"then stock=0;fs.active={{actor=8,type="Plastic",field="Rose Field",growth=0}}
                else stock=1;fs.active={}end
            end}
        return h,function()return sent,released,atlas end
    end
    do
        local h,counts=fixture("plant");h.env.FullHivePending={Name="existing-feed"}
        h.report.PlanterJobRunning=true;h.report.Planters={Status="Moving to planter"}
        local w=makeRuntime(h)
        check(w.observe({})==true,"Background observer reads planter facts while another action is pending")
        check(select(1,counts())==0 and h.env.FullHivePending.Name=="existing-feed","Observation never dispatches items or changes the pending request")
        check(h.report.Planters.Status=="Moving to planter","Observation preserves the active movement status")
        check(w.step({})==false and select(1,counts())==0,"Action dispatch remains serialized behind the pending request")
    end
    for _,kind in ipairs({"plant","harvest"})do
        local h,counts=fixture(kind);local w=makeRuntime(h)
        check(w.step({})==true,"Native "..kind.." confirmed")
        local sent,released,atlas=counts()
        check(sent==1 and released==1 and not atlas,"One dispatch and serialized release for "..kind)
        check(not h.env.FullHiveUncertain and h.report.LastPlanterAction.ProvedAt,"Receipt clears only after actual planter and inventory delta")
        check(w.restore()and select(3,counts())==true,"Previous Atlas state restored")
        for _,failure in ipairs({"access","dispatch","outcome"})do
            h,counts=fixture(kind,failure);w=makeRuntime(h)
            local ok=pcall(w.step,{})
            sent,released=counts()
            check(failure=="access"and ok and sent==0 or failure~="access"and not ok and sent==1,"Guarded "..kind.." failure "..failure)
            if failure~="access"then check(h.env.FullHiveUncertain~=nil,"Unknown outcome retains receipt");pcall(w.step,{});check(select(1,counts())==1,"Uncertain action never replays")end
            check(released==1,"Movement released on every attempted job")
        end
    end
    do
        local h,counts=fixture("plant");h.dryRun=function()return true end
        local w=makeRuntime(h);w.step({})
        local sent,_,atlas=counts()
        check(sent==0 and atlas==true,"Dry run does not mutate Atlas or dispatch planter actions")
    end
    do
        local h=fixture("plant")
        local task={x=2,y=4,Admission=4000};local lease={Original="Tadpole",Phase="acquire"}
        h.env.FullHiveTask=task;h.env.FullHiveDiscoveryLease=lease
        local w=makeRuntime(h);w.step({})
        check(h.env.FullHiveTask==task and h.env.FullHiveDiscoveryLease==lease and task.Admission==4000,"Planter job preserves exact hive task and discovery lease")
    end
    do
        local f={capacity=44,owned={},inventory={TicketPlanter=2},catalog={gear={}},active={},available={Ticket=true},allowed={["Dandelion Field"]=true,["Sunflower Field"]=true},nectar={Comforting=0,Motivating=0},types={Ticket={Reusable=false,MaxGrowth=7200}},colors={},lastFields={},degradation={}}
        local p=P.plan(f);check(p.kind=="plant"and p.type=="Ticket","Ticket used with fewer than three owned planters")
        f.owned={["Red Clay Planter"]=true,["Blue Clay Planter"]=true,TackyPlanter=true,["Pesticide Planter"]=true};f.nectar={Comforting=24,Motivating=24,Satisfying=24,Refreshing=24,Invigorating=24}
        p=P.plan(f);check(p.kind=="plant"and p.type=="Ticket","Ticket used even with all permanent planters and full nectar")
        f.capacity=45;check(P.plan(f).type~="Ticket","Ticket farming stops exactly45 unlocked slots")
        f.capacity=50;check(P.plan(f).type~="Ticket","Ticket farming remains off after45")
        f.capacity=nil;check(P.plan(f).type~="Ticket","Unknown unlocked capacity never consumes Ticket")
        f.capacity=44
        f.active={{actor=1,type="Ticket",field="Dandelion Field",growth=.99,age=999999}};f.nectar.Comforting=0
        check(P.plan(f).kind~="harvest","Ticket cannot be harvested early even after two hours")
        f.capacity=45;f.active[1].growth=1;p=P.plan(f);check(p.kind=="harvest"and not p.nectarHarvest,"Ticket harvested at exactly100percent")
        local receipt={Owner=1,Job="j",Kind="planter-harvest",Actor=1,Actors={[1]=true},Type="Ticket",Item="TicketPlanter",Inventory=2,Growth=1,Consumable=true}
        check(P.receiptProof(receipt,{TicketPlanter=2},{},1,"j"),"Consumable harvest removes exact actor without returning a planter")
        check(not P.receiptProof(receipt,{TicketPlanter=3},{},1,"j"),"Unexpected inventory delta remains unresolved")
        check(not P.receiptProof(receipt,{TicketPlanter=2},f.active,1,"j"),"Actor must actually disappear")
    end
    do
        local f={owned={["Red Clay Planter"]=true,["Blue Clay Planter"]=true,TackyPlanter=true,["Pesticide Planter"]=true},inventory={},catalog={gear={}},active={},available={Pesticide=true},allowed={},nectar={Comforting=23,Motivating=5,Satisfying=23,Refreshing=23,Invigorating=8},types={Pesticide={Reusable=true,MaxGrowth=36000,NectarMultipliers={Motivating=1.3,Satisfying=1.3},GrowthMultipliers={Zones={["Spider Field"]=1.3}}}},colors={},lastFields={Pesticide="Spider Field"},degradation={["Spider Field"]=0}}
        for _,fields in pairs(P.fields)do for _,field in ipairs(fields)do f.allowed[field]=true end end
        local targets=P.targets(f.owned);check(targets.Comforting==23 and targets.Motivating==23 and targets.Satisfying==23 and targets.Refreshing==23 and targets.Invigorating==23,"Base four maintain23h primary targets")
        local p=P.plan(f);check(p.kind=="plant"and p.nectar=="Motivating"and p.field=="Spider Field","Comparable deficits honor Motivating priority and native boosted Spider")
        f.nectar.Motivating=23;p=P.plan(f);check(p.nectar=="Invigorating","Invigorating recovers when other nectars reach their floors")
        f.active={{actor=1,type="Pesticide",field="Spider Field",growth=.2}};p=P.plan(f)
        check(p.kind=="harvest"and p.nectarHarvest,"Native two-growth-hour harvest releases capped lanes for rotation")
        f.active[1].growth=.1999;p=P.plan(f);check(p.kind~="harvest","Nectar-only harvesting never fabricates2h eligibility")
        f.available={Pesticide=false,["Blue Clay"]=true};f.active={};f.types["Blue Clay"]={Reusable=true,MaxGrowth=21600,NectarMultipliers={Refreshing=1.2,Comforting=1.2},GrowthMultipliers={Colors={Blue=1.25}}};f.colors["Blue Flower Field"]={Blue=1};f.nectar.Refreshing=4;p=P.plan(f)
        check(p.nectar=="Refreshing"and p.field=="Blue Flower Field","Low Refreshing uses Blue Clay native blue growth boost")
    end
    do
        local owned={["Red Clay Planter"]=true,["Blue Clay Planter"]=true,TackyPlanter=true,["Pesticide Planter"]=true}
        local f={capacity=45,owned=owned,inventory={},catalog={gear={}},active={},available={Tacky=true},allowed={},nectar={},types={Tacky={Reusable=true,MaxGrowth=28800}},colors={},lastFields={},degradation={}}
        for _,fields in pairs(P.fields)do for _,field in ipairs(fields)do f.allowed[field]=true end end
        for _,key in ipairs(P.nectarOrder)do f.nectar[key]=0 end
        check(P.plan(f).nectar=="Comforting","Equal deficits retain first blue priority")
        f.nectar.Comforting=23;check(P.plan(f).nectar=="Motivating","Second priority follows Comforting")
        f.nectar.Motivating=23;check(P.plan(f).nectar=="Satisfying","Third priority follows Motivating")
        f.nectar.Satisfying=23;check(P.plan(f).nectar=="Refreshing","Fourth priority follows Satisfying")
        f.nectar.Refreshing=23;check(P.plan(f).nectar=="Invigorating","Fifth nectar never waits for24h or gets disabled")
        f.nectar={Comforting=17,Motivating=22,Satisfying=20,Refreshing=17,Invigorating=1}
        check(P.plan(f).nectar=="Invigorating","Depleted fifth nectar recovers before healthy higher-priority top-ups")
        f.nectar.Invigorating=23;f.nectar.Comforting=0;f.nectar.Motivating=0
        f.types.Tacky.NectarMultipliers={Motivating=100}
        check(P.plan(f).nectar=="Comforting","Planter bonus cannot overturn equal-deficit nectar priority")
        f.active={{actor=9,type="Red Clay",field="Dandelion Field",growth=.1}}
        check(P.plan(f).nectar=="Motivating","Existing lane reduces duplicate work without claiming future nectar")
        check(P.minimums.Comforting==16.8 and P.minimums.Motivating==21.6 and P.minimums.Satisfying==19.2 and P.minimums.Refreshing==16.8 and P.minimums.Invigorating==16.8,"Guide70/90/80/70/70percent minimums preserved")
        check(not P.ticketAllowed(45)and P.ticketAllowed(44)and not P.ticketAllowed(44.5),"Ticket uses exact unlocked integer boundary")
    end
    do
        local h,counts=fixture("plant")
        local f={capacity=44,owned={},inventory={TicketPlanter=1},catalog={gear={}},active={},available={Ticket=true},allowed={["Dandelion Field"]=true},nectar={Comforting=0,Motivating=0},types={Ticket={Reusable=false,MaxGrowth=7200}},colors={},lastFields={},degradation={},items={Ticket="TicketPlanter"}}
        h.policy=P;h.facts=function()return f end
        h.move=function()f.capacity=45 end
        local w=makeRuntime(h);w.step({})
        check(select(1,counts())==0 and not h.env.FullHiveUncertain,"Slot45 unlocked during travel rejects Ticket before dispatch without receipt")
    end
    return {passed=passed}
end
