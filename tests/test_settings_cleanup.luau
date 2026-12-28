return function(runtime)
 local n=0;local function check(v,m)assert(v,m);n+=1 end
 local source=assert(runtime:match('(local function finishSettingsCleanup%(desired%).-)\nlocal function release'))
 local make=assert(loadstring('return function(env) '..source..';return finishSettingsCleanup end'))()
 local function fixture(mode)
  local env={};local calls=0
  local ui={enabled=true,requireGiftedOnly=true,selected={Basic=true}}
  env.FullHiveAutoJelly={read=function()return ui end,restore=function(snapshot)
   calls+=1
   if mode=='other'then error('actual failure',0)end
   if mode=='stuck'then env.FullHivePending={Name='RetrievePlayerStats'};error('pending read',0)end
   if mode=='uncertain'then env.FullHiveUncertain={};error('uncertain mutation',0)end
   ui={enabled=snapshot.enabled,requireGiftedOnly=snapshot.requireGiftedOnly,selected={}}
   for _,name in ipairs(snapshot.selected)do ui.selected[name]=true end
  end}
  local cleanup=make(env)
  local ok,why=pcall(cleanup,{enabled=false,requireGiftedOnly=false,selected={}})
  return ok,why,calls,env,cleanup
 end
 local ok,_,calls,e,cleanup=fixture('recover')
 local state=e.FullHiveAutoJelly.read()
 check(ok and calls==1 and not e.FullHivePending and not state.enabled and not state.requireGiftedOnly and not next(state.selected),'Restore the original OFF state directly without a stats request')
 cleanup({enabled=true,requireGiftedOnly=true,selected={'Bomber'}})
 state=e.FullHiveAutoJelly.read()
 check(state.enabled and state.requireGiftedOnly and state.selected.Bomber and not state.selected.Basic,'Restore the exact enabled snapshot and selections')
 ok,_,calls,e=fixture('stuck');check(not ok and calls==1 and e.FullHivePending~=nil,'Stuck original read stays pending without overlapping retry')
 ok,_,calls,e=fixture('uncertain');check(not ok and calls==1 and e.FullHiveUncertain~=nil,'New uncertain mutation blocks cleanup retry')
 local why;ok,why,calls=fixture('other');check(not ok and why=='actual failure'and calls==1,'Genuine cleanup failures are preserved')
 local missing=make({})
 check(pcall(missing,nil) and not pcall(missing,{enabled=false,requireGiftedOnly=false,selected={}}),'Missing controls block required cleanup only')
 return {passed=n}
end
