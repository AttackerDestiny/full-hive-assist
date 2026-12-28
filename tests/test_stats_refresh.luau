return function(runtime)
 local source=assert(runtime:match('(local STATS_READ_TIMEOUT = {}.-)\nlocal function royalJellyPurchases'))
 local make=assert(loadstring('return function()'..
  'local now,calls=0,0;local queued=false;local worker;local env,Report={},{};local player={UserId=1};local game={JobId="job"};local rollTask,basicLock,discoveryLease;local state={Eggs={},Honeycomb={},Settings={},UnlockedCells=50};local native=state;local Policy={hiveCapacity=function(s)return s.UnlockedCells end};local Cache={Get=function()return state end,Set=function(_,k,v)state[k]=v end};local function checkStop()end;local os={clock=function()return now end,time=function()return now end};local task={spawn=function(f)if queued then worker=f else f()end end,wait=function(dt)now+=dt end};local Events={RetrievePlayerStats={Name="RetrievePlayerStats",InvokeServer=function()calls+=1;return native end}};'..
  'local infoUpdates={sample=function()end,park=function(dt)now+=dt end};'..
  source..';return {refresh=refresh,monitor=monitorStats,env=env,report=Report,sentinel=STATS_READ_TIMEOUT,time=function(v)now=v end,queue=function(v)queued=v end,finish=function()local f=worker;worker=nil;f()end,read=function()return lastTimedStatsRead end,recover=function(r)recoveredStatsRead=r end,calls=function()return calls end,guard=function(v)rollTask=v end} end'))()
 local n=0;local function check(v,m)assert(v,m);n+=1 end
 local h=make();h.refresh();h.time(10);h.monitor()
 check(h.calls()==1 and h.report.MonitorCacheReads==1,'Completed-hive monitoring uses the native live cache between full audits')
 h.time(31);h.monitor();check(h.calls()==2,'Completed-hive monitoring still performs a bounded periodic full-server audit')
 h.guard({});h.monitor();check(h.calls()==3,'Active exact roll task keeps its normal fresh-server read path')
 h.guard(nil);h.env.FullHivePending={Name='RetrievePlayerStats'}
 check(not pcall(h.monitor)and h.calls()==3,'Native pending read is never overlapped by monitoring')
 h=make();h.queue(true)
 local ok,why=pcall(h.refresh);local original=h.read()
 check(not ok and why==h.sentinel and h.env.FullHivePending==original,'Timed-out original read stays pending until its own completion')
 check(h.env.FullHiveUncertain==nil,'Readonly timeout never creates an item receipt')
 h.finish();check(original.Completed and original.Ok and h.env.FullHivePending==nil,'Only the original read callback clears its pending flag')
 h.recover(original);h.queue(false);h.refresh()
 check(h.calls()==1 and h.report.LateStatsReadsUsed==1 and h.report.StatsReadSuccesses==1,'Fresh completed late response is consumed once without a second RPC')
 h.refresh();check(h.calls()==2 and h.report.LateStatsReadsUsed==1,'Consumed late response is never reused for a later proof')
 h.recover(original);h.time(100);h.refresh()
 check(h.calls()==3 and h.report.LateStatsReadsUsed==1,'A late response aged during pause cannot substitute for fresh data')
 original.CompletedAt=100;original.Owner=2;h.recover(original);h.refresh()
 check(h.calls()==4 and h.report.LateStatsReadsUsed==1,'Foreign-owner response cannot seed current stats')
 return {passed=n}
end
