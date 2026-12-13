return function(source,F)
 local n=0;local function check(v,m)assert(v,m);n+=1 end
 local grow=assert(source:match('(    function R.grow%(s,target%).-)\n    return R'))
 local make=assert(loadstring('return function(H,P)local R={};'..grow..';return R end'))()
 local reserve=205;local attempts=0;local observed
 local stats={Honey=285,Eggs={}}
 local H={Config={HoneyReserve=0},honeyReserve=function()return reserve end,
  buildFacts=function(s)return s,{}end,rebuildPriority=function()return false end}
 local P={plan=function()return {action={kind='wait'},reserveHoney=0}end,
  growth=function(s,_,target,held)observed=held;return {kind=s.Honey-held>=285 and 'buy-hive-slot'or 'wait'}end}
 H.perform=function(d,s,f,c,replan)attempts+=1;return true end
 local worker=make(H,P);worker.perform=H.perform
 check(not worker.grow(stats,48)and attempts==0 and observed==205,'Slot affordable alone cannot spend ticket reservation')
 stats.Honey=490;check(worker.grow(stats,48)and attempts==1,'Slot plus exact reserved pack funds can qualify')
 reserve=0;stats.Honey=285;check(worker.grow(stats,48)and attempts==2,'Completed Event gifting releases optional growth funds')
 local final=assert(source:match('(        local reserve=H.Config.HoneyReserve.-)\n        if not funded'))
 local guard=assert(loadstring('return function(H,a,decision,package,s)'..final..';return funded,why end'))()
 local h={Config={HoneyReserve=0},honeyReserve=function()return reserve end,Funds=F,Packages={GetCost=function()return {Category='Honey',Amount=285}end}}
 reserve=205;stats.Honey=489
 check(not guard(h,{kind='buy-hive-slot'},{},{},stats),'One honey short after travel blocks final slot purchase')
 stats.Honey=490;check(guard(h,{kind='buy-hive-slot'},{},{},stats),'Exact fresh combined balance passes final slot check')
 reserve=206;check(not guard(h,{kind='buy-hive-slot'},{},{},stats),'Fresh increased ticket quote blocks stale admitted purchase')
 check(guard(h,{kind='buy-gear'},{},{},stats),'Gear priority is not changed by the optional growth gate')
 return {passed=n}
end
