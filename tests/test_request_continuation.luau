return function(runtime)
    local body=assert(runtime:match("local function invokeRequest%(remote,%s*receiptBefore,%s*%.%.%.%)(.-)\nlocal function invoke%(remote"))
    local factory=assert(loadstring([[return function()
        local now=0
        local env,Report={},{}
        local queued,worker
        local sends=0
        local cache={Eggs={RoyalJelly=7},Honey=1000000,Totals={Purchases={Eggs={RoyalJelly=90}}}}
        local Cache={Get=function()return cache end}
        local player={UserId=123};local game={JobId="same-session"}
        local os={clock=function()return now end,time=function()return now end}
        local function checkStop()end
        local task={spawn=function(fn)queued=fn end}
        local infoUpdates={park=function(seconds,bind)
            assert(seconds==nil,"Server completion must not race a deadline")
            bind(function()assert(coroutine.resume(worker))end)
            coroutine.yield()
        end}
        local function invokeRequest(remote,receiptBefore,...)]]..body..[[
        local remote={Name="ItemPackageEvent",InvokeServer=function()sends+=1;return true end}
        local result
        worker=coroutine.create(function()result=invokeRequest(remote,nil,"Purchase",{Category="Eggs",Type="RoyalJelly",Amount=43})end)
        assert(coroutine.resume(worker))
        assert(coroutine.status(worker)=="suspended"and env.FullHivePending and env.FullHiveUncertain)
        local request=env.FullHiveUncertain
        assert(request.PurchaseBefore.Inventory==7 and request.PurchaseBefore.Purchased==90)
        cache.Eggs.RoyalJelly=50
        assert(request.PurchaseBefore.Inventory==7,"Receipt baseline must be copied")
        now=120
        assert(coroutine.status(worker)=="suspended"and sends==0,"Elapsed time cannot replay or fail the request")
        queued()
        assert(coroutine.status(worker)=="dead"and result==true and sends==1)
        assert(env.FullHivePending==nil and Report.ServerRequestPending==nil)
        assert(env.FullHiveUncertain==request and request.Completed and request.Ok and request.Accepted,
            "Response is retained; only operation-specific proof may clear the receipt")
        return 7
    end]]))()
    return {passed=factory()}
end
