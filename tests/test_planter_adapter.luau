return function(source,P,ages)
    local passed=0
    local function check(v,m)assert(v,m);passed+=1 end
    local owner={};local records={}
    local zone={Name="Sunflower Field",Size={X=80,Z=131},CFrame={PointToObjectSpace=function(_,pos)return pos end},IsA=function()return true end}
    local zones={GetChildren=function()return {zone}end,FindFirstChild=function(_,name)if name==zone.Name then return zone end end}
    local native={CheckForNearbyHarvestablePlanters=function()end}
    local rs={LocalPlanters={Module=native},PlanterTypes={Module={GetTypes=function()return {Plastic={DisplayName="Plastic Planter",Reusable=true}}end}},PlayerActives={Module={Get=function()return {Cost={Category="Eggs",Amount=1,Type="PlasticPlanter"}}end}}}
    local fakeDebug={getupvalues=function()return {records}end}
    local factory=assert(loadstring("return function(game,workspace,debug)\n"..source.."\nend"))()({ReplicatedStorage=rs,JobId="job"},{FlowerZones=zones},fakeDebug)
    local h=factory({load=function(obj)return obj.Module end,policy=P,player=owner,env={FullHivePlanterState={}},report={},ages=ages,
        runtime=function(args)return args end,buildFacts=function()return {ownedGear={}},{gear={}}end,
        nectarSeconds=function()return 0 end,clock=function()return 100 end})
    local function actor(id)return {IsMine=true,Active=true,Owner=owner,ActorID=id,Type="Plastic",Pos={X=0,Y=0,Z=0},BulbPart={Parent=true},GrowthPercent=0.1}end
    records={actor(1)}
    local state={LastFields={},Degradation={}}
    local f=h.facts({Eggs={PlasticPlanter=0},LoadTime=1},state)
    check(f.active[1].actor==1,"Reads initial native planter actor")
    records={actor(2)} -- Native LoadPlanter replaces its captured owner array.
    f=h.facts({Eggs={PlasticPlanter=0},LoadTime=1},state)
    check(#f.active==1 and f.active[1].actor==2,"Snapshot follows replaced native owner array")
    check(f.session==1 and f.active[1].age==0,"Native load timestamp reaches the age tracker")
    local receipt={Owner=1,Job="job",Actors={[1]=true},Inventory=1,Item="PlasticPlanter",Kind="planter-plant",Type="Plastic",Field="Sunflower Field"}
    local ok,proof=P.receiptProof(receipt,{PlasticPlanter=0},f.active,1,"job")
    check(ok and proof.NewActor==2,"Replaced owner list plus exact stock delta proves placement")
    check(not P.receiptProof(receipt,{PlasticPlanter=1},f.active,1,"job"),"Actor alone cannot prove a purchase/spend outcome")
    check(not P.receiptProof(receipt,{PlasticPlanter=0},f.active,1,"other-job"),"Foreign-session receipts cannot reconcile")
    receipt.Actors[2]=true
    check(not P.receiptProof(receipt,{PlasticPlanter=0},f.active,1,"job"),"Existing actor cannot be claimed as newly planted")
    return {passed=passed}
end
