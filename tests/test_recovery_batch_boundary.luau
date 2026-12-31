return function(runtime,P)
    local classification=assert(runtime:match('(local function classifyJellyBatch%(batch,s%).-)\nlocal function context'))
    local ready=assert(runtime:match('(local function jellyBatchReady%(s%).-)\nlocal function jellyBatchSpent'))
    local factory=assert(loadstring([[return function(P,legacy)
        local env,Report={},{RefillAmount=10000,CollectorFallback=true}
        local player={UserId=7};local game={JobId="test"};local os={time=function()return 1 end}
        local Policy=P;local rollTask
        local cells=table.create(45,true)
        local function scan()return cells,45 end
        local function hive()return{Name="Hive"}end
        local s={Eggs={RoyalJelly=74}}
    ]]..classification.."\n"..ready..[[
        local b={Version=1,Owner=7,Job="test",Hive="Hive",Amount=100,Remaining=74}
        if not legacy then b.Recovery=true end
        env.FullHivePurchasedJellyBatch=b;env.FullHiveJellyBatch=b
        assert(jellyBatchReady(s)and b.Recovery==true,"Recovery purchase must retain its class")
        local collector={x=3,y=7,bee={Type="Bubble",Traits={}}}
        local recoveryTask={x=3,y=7,Rolled=true,Reason="collector-fallback",Goals={{name="Tadpole",before=3,target=10}}}
        local done,reason=Policy.reconcileRollTask(recoveryTask,collector,{collector},{},{layout50=true,stage="blue",keep={},protected={}})
        assert(done and reason=="collector-result","A normal recovered collector completes the task despite inherited Mythic goals")
        Report.CollectorFallback=false
        assert(not jellyBatchReady(s),"Recovered collectors cannot spend recovery leftovers as a normal hunt")
        assert(b.ClosedRecovery and b.Remaining==74 and s.Eggs.RoyalJelly==74,"Close admission without spending or discarding inventory")
        assert(env.FullHivePurchasedJellyBatch==b and env.FullHiveJellyBatch==nil,"Keep purchase record, close active admission")
        assert(not jellyBatchReady(s),"Closed recovery cannot reopen on the next poll")
        s.Eggs.RoyalJelly=10000
        assert(jellyBatchReady(s)and not env.FullHiveJellyBatch.Recovery,"A real full normal batch can begin")
        s.Eggs.RoyalJelly=1
        assert(jellyBatchReady(s),"An admitted full normal batch continues until exhaustion")
        env.FullHivePending={}
        assert(not pcall(retireRecoveryBatch,b,s),"Pending actions prohibit recovery closure")
        return 9
    end]]))()
    assert(runtime:find('Recovery=recoveryPurchase',1,true),"New purchase records carry recovery intent")
    return{passed=factory(P,false)+factory(P,true)+1}
end
