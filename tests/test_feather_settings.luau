return function(S)
    local passed=0
    local function check(v,m) assert(v,m);passed+=1 end
    local disk,writes={},0
    local function host(userId)
        return {userId=userId,exists=function(path)return disk[path]~=nil end,
            read=function(path)return disk[path]end,write=function(path,value)writes+=1;disk[path]=value end,
            encode=function(value)return value end,decode=function(value)return value end}
    end
    local s=S.new(host(10))
    check(next(s.load())==nil,"First run uses defaults")
    check(s.save({Speed=80,SuperMaterialFarm=true,UseBlenderTickets=false,Pending={uncertain=true},Honey=9},false),"Preferences save")
    local doc=disk[s.path]
    check(doc.schema==1 and doc.userId==10,"Schema and account are recorded")
    check(doc.values.Pending==nil and doc.values.Honey==nil,"Progression and uncertainty excluded")
    check(s.saveRebuild({Uses=3,Slots=46,At=1,Job='job'}),'Verified rebuild milestone saves separately')
    check(S.new(host(10)).loadRebuild().Uses==3,'Re-execution restores the account milestone')
    check(S.new(host(11)).loadRebuild()==nil,'Rebuild milestone never crosses accounts')
    writes-=1 -- Separate milestone persistence is not a preference rewrite.
    local restored=S.new(host(10)).load()
    check(restored.Speed==nil and restored.SuperMaterialFarm and restored.UseBlenderTickets==false and restored.AssistEnabled==false,"Restart restores settings and pause")
    s.save({Speed=80,SuperMaterialFarm=true,UseBlenderTickets=false},false)
    check(writes==1,"Unchanged state is not rewritten")
    s.save({Speed=120,SuperMaterialFarm=false,UseBlenderTickets=true},true)
    check(writes==2 and S.new(host(10)).load().AssistEnabled,"Changes and resume persist")
    check(next(S.new(host(11)).load())==nil,"Accounts do not share settings")
    disk[s.path]={schema=1,userId=11,values={SuperMaterialFarm=true}}
    check(next(S.new(host(10)).load())==nil,"Wrong-account data rejected")
    disk[s.path]={schema=1,userId=10,values={Speed=900,SuperMaterialFarm="yes",AssistEnabled="no"}}
    restored=S.new(host(10)).load()
    check(restored.Speed==nil and restored.SuperMaterialFarm==nil and restored.AssistEnabled==nil,"Invalid types rejected and removed speed ignored")
    local h=host(10);h.decode=function()error("corrupt")end
    check(next(S.new(h).load())==nil,"Corrupt file retains defaults")
    h=host(10);h.write=function()error("disk failure")end;s=S.new(h)
    check(not s.save({Speed=60},true) and s.error~=nil,"Write errors are reported without terminating gameplay")
    h=host(10);h.read=nil;s=S.new(h)
    check(next(s.load())==nil and s.error~=nil,"Missing executor filesystem is graceful")
    h=host(10);h.exists=function()error("filesystem failure")end
    check(next(S.new(h).load())==nil,"Filesystem errors are contained")
    local pref=S.new(host(12));pref.save({HideTokens=true},true)
    check(S.new(host(12)).load().HideTokens==true,"Hide Tokens enabled preference survives restart")
    pref.save({HideTokens=false},true)
    check(S.new(host(12)).load().HideTokens==false,"Hide Tokens disabled preference survives restart")
    local ages={["Red Clay:Pepper Patch:1:2:3"]={Age=7199,Growth=0.4,Actor=1,Job="old"}}
    check(pref.savePlanterAges(ages),"Planter ages save separately from receipts/preferences")
    check(S.new(host(12)).loadPlanterAges()["Red Clay:Pepper Patch:1:2:3"].Age==7199,"New execution reloads planter checkpoint")
    check(next(S.new(host(13)).loadPlanterAges())==nil,"Planter age checkpoint cannot cross accounts")
    local bad=host(12);bad.write=function()error("disk failure")end
    check(not S.new(bad).savePlanterAges(ages),"Age save failure is not claimed as durable persistence")
    disk["atlasplanters-TestGuide.json"]={caustic={["Plastic Planter"]=100,["Red Clay Planter"]=200,["Blue Clay Planter"]=-1,["Tacky Planter"]=300}}
    local reward=S.new(host(12)).loadAtlasCausticHistory("TestGuide")
    check(reward["Plastic Planter"]==100 and reward["Red Clay Planter"]==200,"Imports actual Atlas per-account Caustic timer schema")
    check(reward["Blue Clay Planter"]==nil and reward["Tacky Planter"]==nil,"Invalid timers and out-of-guide planters excluded")
    check(next(S.new(host(12)).loadAtlasCausticHistory("OtherAccount"))==nil,"Other account does not inherit reward cooldowns")
    check(pref.savePlanterHistory({["CausticHarvest:Red Clay"]="200",FirstCaustic="verified"}),"Reward history saves without item receipts")
    check(S.new(host(12)).loadPlanterHistory()["CausticHarvest:Red Clay"]=="200","Reward cooldown survives restart")
    return {passed=passed}
end
