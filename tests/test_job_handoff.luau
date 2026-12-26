return function(source,runtime)
 local n=0;local function check(v,m)assert(v,m);n+=1 end
 local tail=assert(source:match('(        if %(action.kind=="cancel%-craft".-)\n    function R.step'))
 local make=assert(loadstring('return function(H,env,report,action,replan,destination,freshPart)return function()'..tail..' end'))()
 local released=0;local env={};local report={};local kind='craft';local place='Blender'
 local f=make({refresh=function()return {}end,near=function(p)assert(p=='Blender')end,release=function()released+=1 end},env,report,{kind='cancel-craft'},
 function()return {action={kind=kind}},nil,{}end,function()return place end,'Blender')
 check(f()and released==0 and report.WorkLeaseHeld~=nil,'Cancel to replacement craft retains Atlas lease')
 kind='wait';check(f()and released==1 and report.WorkLeaseHeld==nil,'Actual waiting ends active job')
 kind='craft';place='Other';check(f()and released==2,'A different destination ends this machine job')
 place='Blender';env.FullHiveUncertain={};check(f()and released==3,'Unresolved mutation never starts another machine action')
 env.FullHiveUncertain=nil;report.PauseRequested=true;check(f()and released==4,'Human pause releases work lease')
 local release=assert(runtime:match('(local function release%(%).-)\nlocal function releaseIdle'))
 check(release:find('finishSettingsCleanup,previousSettings',1,true)<release:find('pcall(setAtlas,previousAtlas==true)',1,true),'Settings cleanup precedes Atlas resume')
 return {passed=n}
end
