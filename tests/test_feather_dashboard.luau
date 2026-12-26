return function(D)
 local n=0;local function check(v,msg)assert(v,msg);n+=1 end
 local stats={Honey=1234,UnlockedCells=2,Honeycomb={x1={y1={Type="Tadpole",Lvl=12,Traits={"Gifted"}},y2={Type="Baby",Lvl=10,Traits={}}}},Amulets={Star={Type="Diamond Star Amulet"}},EquippedAccessories={Container="Blue Port-O-Hive",["Left Shoulder"]="Crimson Guard"},EquippedCollector="Porcelain Dipper",EquippedSprinkler="Silver Soakers",Accessories={["Blue Port-O-Hive"]=true},Eggs={Blueberry=2000},Quests={Completed={"Q1","Q2",Q1=true}}}
 local report={Version="test",Stage="blue",Phase="waiting",Planters={Nectar={Comforting=12},Active={{type="Plastic Planter",field="Rose Field",growth=.75}}}}
 local body=D.snapshot({stats=stats,types={Tadpole={Rarity="Mythic"}},report=report,name="Example",userId=123})
 check(body.name=="Example"and body.roblox_user_id=="123","identity")
 check(body.feather_status.hive.gifted==1 and body.feather_status.hive.mythic==1,"gifted/mythic")
 check(body.feather_status.hive.avg_level==11,"average")
 check(#body.feather_status.hive.bees==2 and #body.feather_status.hive.top_bees==2,"full hive and top")
 check(body.feather_status.progress.nectar.comforting==.5,"hours normalized")
 check(body.feather_status.progress.planter_states[1].percent_complete==75,"native growth")
 check(body.feather_status.progress.planter_states[1].time_left_seconds==nil,"never fabricate planter time")
 check(body.feather_status.gear.backpack=="Blue Port-O-Hive","actual equipment")
 check(body.feather_status.gear.guards.red=="Crimson Guard","guard")
 check(body.feather_status.progress.quests_completed==2,"Native quest list/map deduplicated")
 check(body.feather_status.inventory.Blueberry==2000 and stats.Eggs.Blueberry==2000,"read-only inventory")
 check(report.Phase=="waiting"and stats.Honey==1234,"no mutations")
 check(body.honey_per_hour==nil and body.feather_status.hive.hive_power==nil,"unknown stats omitted")
 local json=D.encode(function(v)if type(v)=="string"then return string.format("%q",v)end return tostring(v)end,{features={},feather_status={inventory={},amulets={},hive={bees={}}}})
 check(json:find('"features":{}',1,true)and json:find('"inventory":{}',1,true)and json:find('"amulets":[]',1,true)and json:find('"bees":[]',1,true),"Empty native tables preserve JSON object/array contract")
 local old={At=100,Level="log",Values={"old"}};local recent={At=100,Level="log",Values={"new"}};local log={old,recent}
 report.ConsoleSession="new-run";report.StartedAt=100
 local fresh=D.snapshot({stats=stats,report=report,name="Example",userId=123,console=log,consoleBoundary={Log=log,Entry=old}})
 check(#fresh.feather_status.progress.console==1 and fresh.feather_status.progress.console[1].message=="new","Re-execution excludes the exact old log boundary even within the same second")
 check(fresh.feather_status.progress.console_session=="new-run","Console has an explicit run identity")
 fresh=D.snapshot({stats=stats,report=report,name="Example",userId=123,console={recent},consoleBoundary={Log=log,Entry=old}})
 check(#fresh.feather_status.progress.console==1,"Fresh Atlas log after rejoin is a new console source")
 fresh=D.snapshot({stats=stats,report=report,name="Example",userId=123,console={old},consoleBoundary={Log=log,Entry=old}})
 check(#fresh.feather_status.progress.console==1,"Distinct newly created log tables are not mistaken for a reused old source")
 fresh=D.snapshot({stats=stats,report=report,name="Example",userId=123,console=log,consoleBoundary={Log=log,Entry=recent}})
 check(#fresh.feather_status.progress.console==0 and #log==2,"New run publishes an explicit empty console without deleting native logs")
 local now,queued,calls=0,{},0;local config=nil
 local p=D.publisher({now=function()return now end,wallTime=function()return 123 end,config=function()return config end,snapshot=function()return body end,encode=function()return "snapshot"end,spawn=function(fn)queued[#queued+1]=fn end,request=function(req)calls+=1;check(req.Method=="POST","POST only");return{StatusCode=200}end})
 check(not p.step()and p.State=="unconfigured","opt-in")
 config={Endpoint="https://example.supabase.co/functions/v1/ingest",Key="fk_live_"..string.rep("a",64),Interval=30}
 check(p.step()and p.State=="sending","single dispatch")
 now=60;check(not p.step()and #queued==1,"no concurrent requests")
 queued[1]();check(p.State=="connected"and p.Sent==1 and p.LastSentAt==123,"actual response confirmation")
 check(p.step()and #queued==2,"regular next heartbeat")
 p.stop();queued[2]();check(p.State=="stopped"and p.Sent==1,"late completion cannot mutate stopped owner")
 check(not p.step()and calls==2,"stopped never resends")
 config={Endpoint="http://example/functions/v1/ingest",Key="bad"};local pending={}
 local invalid=D.publisher({now=function()return 0 end,config=function()return config end,snapshot=function()error("must not read")end,spawn=function()error("must not send")end})
 check(not invalid.step()and invalid.State=="unconfigured","reject non-HTTPS/invalid key")
 return{passed=n}
end
