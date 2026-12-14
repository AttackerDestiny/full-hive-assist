return function(runtime)
 local n=0;local function check(v,m)assert(v,m);n+=1 end
 local source=assert(runtime:match('(local function finishSettingsCleanup%(desired%).-)\nlocal function release'))
 local make=assert(loadstring('return function(restoreSettingsDirect,STATS_READ_TIMEOUT,env,Report,task,os)'..source..';return finishSettingsCleanup end'))()
 local function fixture(mode)
  local sentinel={};local env={};local report={};local calls,now=0,0
  local f=make(function()calls+=1;if mode=='other'then error('actual failure',0)end;if calls==1 then env.FullHivePending={Name='RetrievePlayerStats'};error(sentinel,0)end end,sentinel,env,report,
   {wait=function(dt)now+=dt;if mode~='stuck'then env.FullHivePending=nil end;if mode=='uncertain'then env.FullHiveUncertain={}end end},{clock=function()return now end})
  local ok,why=pcall(f,{RollToGifted=false})
  return ok,why,calls,env,report
 end
 local ok,_,calls,e,r=fixture('recover')
 check(ok and calls==2 and not e.FullHivePending and r.SettingsCleanupReadRecoveries==1,'Wait for original stats read completion before settings recheck')
 ok,_,calls,e=fixture('stuck');check(not ok and calls==1 and e.FullHivePending~=nil,'Stuck original read stays pending without overlapping retry')
 ok,_,calls,e=fixture('uncertain');check(not ok and calls==1 and e.FullHiveUncertain~=nil,'New uncertain mutation blocks cleanup retry')
 local why;ok,why,calls=fixture('other');check(not ok and why=='actual failure'and calls==1,'Genuine cleanup failures are preserved')
 return {passed=n}
end
