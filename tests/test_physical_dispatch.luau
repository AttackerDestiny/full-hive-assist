return function(runtime)
 local n=0;local function check(v,m)assert(v,m);n+=1 end
 local source=assert(runtime:match('(dispatchLocationCheck=function%(name,args%).-)\nlocal function blueQuotaActive'))
 local make=assert(loadstring('return function(progressionToyPart,hiveFloor,near,lastInteractionPart)local dispatchLocationCheck;'..source..';return dispatchLocationCheck end'))()
 local checked;local allow=true
 local function near(part)checked=part;assert(allow,"Too far")end
 local f=make(function(name)return name end,function()return 'Hive pad'end,near,'Verified shop')
 for _,row in ipairs({{'BlenderCommand','Blender'},{'ToyEvent','Moon Amulet Generator'},{'NectarCondenser','Nectar Condenser'},{'ConstructHiveCellFromEgg','Hive pad'},{'ItemPackageEvent','Verified shop'}})do
  checked=nil;f(row[1],{'Moon Amulet Generator'});check(checked==row[2],'Dispatch requires correct physical point for '..row[1])
  allow=false;check(not pcall(f,row[1],{'Moon Amulet Generator'}),'Drift blocks before mutation receipt for '..row[1]);allow=true
 end
 checked=nil;f('ClientRejectAmulet',{});check(checked==nil,'Already-earned popup decisions need no machine travel')
 local missing=make(function()return nil end,function()return nil end,near,nil)
 check(not pcall(missing,'BlenderCommand',{}),'Missing machine fails closed')
 check(not pcall(missing,'ItemPackageEvent',{}),'Unknown shop arrival fails closed')
 return {passed=n}
end
