return function(make)
 local passed=0;local function check(v,m)assert(v,m);passed+=1 end
 local env=getfenv(make);local oldTypeof=env.typeof
 env.typeof=function(v)if type(v)=='table'and v.FakeActor then return'Instance'end;return oldTypeof(v)end
 local now=1;local function actor()
  local a={FakeActor=true};local callback;local connected=false
  a.Destroying={Connect=function(_,fn)callback=fn;connected=true;return{Disconnect=function()connected=false end}end}
  a.destroy=function()if connected then callback()end end
  a.connected=function()return connected end;return a
 end
 local ok,why=pcall(function()
  local r=make({owner=1,job='job',config={},save=function()end,time=function()return now end});local l=r.logger
  local first=actor();for _=1,200 do l.work('vicious',first,'Vicious Bee (lvl','6): Found in','Rose Field')end
  check(#r.Log==1,'One live Vicious produces one announcement despite repeated polling')
  l.warn('Walking route blocked');l.work('vicious',first,'Vicious Bee (lvl','6): Found in','Rose Field')
  check(#r.Log==2,'An intervening warning cannot reannounce the same live task')
  now=now+100000;l.work('vicious',first,'Vicious Bee (lvl','6): Found in','Rose Field')
  check(#r.Log==2,'Task logging is lifecycle-based, not a time debounce')
  local second=actor();l.work('vicious',second,'Vicious Bee (lvl','6): Found in','Rose Field')
  check(#r.Log==3,'A new same-level same-field actor still announces its new job')
  check(not first.connected()and second.connected(),'Actor replacement releases the old lifecycle connection')
  second.destroy();check(not second.connected(),'Completed actor releases its logging lifecycle')
  l.work('toy:Clock',123,'Travelling to','Wealth Clock');l.work('toy:Clock',123,'Travelling to','Wealth Clock')
  check(#r.Log==4,'Toy polling remains silent until native use identity changes')
  l.work('toy:Clock',456,'Travelling to','Wealth Clock');check(#r.Log==5,'Next server-confirmed toy use can announce')
  l.workEnd('toy:Clock',123);l.work('toy:Clock',456,'Travelling to','Wealth Clock')
  check(#r.Log==5,'Stale completion cannot release newer work')
  l.workEnd('toy:Clock',456);l.work('toy:Clock',456,'Travelling to','Wealth Clock')
  check(#r.Log==6,'Explicit current completion releases a task')
  l.warn('Failure');l.warn('Failure');check(#r.Log==7,'Repeated identical failure is logged once')
  l.warn('Different failure');check(#r.Log==8,'A different genuine failure remains visible')
  local last=actor();l.work('vicious',last,'New Vicious');r.screen:Destroy()
  check(not last.connected(),'Unload disconnects task logging watchers')
 end)
 env.typeof=oldTypeof;assert(ok,why);return{passed=passed}
end
