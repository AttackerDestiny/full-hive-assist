return function(factory)
 local make=type(factory)=="table" and factory.new or factory
 local passed=0
 local function check(v,m)assert(v,m);passed+=1 end
 local selected={};local enabled=false;local gifted=false;local mods={}
 local function read()local a={};for k in pairs(selected)do a[#a+1]=k end;table.sort(a);return{selected=a,enabled=enabled,requireGiftedOnly=gifted,modifiers=mods}end
 local H={read=read,setEnabled=function(v)enabled=v end,setRequireGiftedOnly=function(v)gifted=v end,select=function(n)selected[n]=true end,unselect=function(n)selected[n]=nil end}
 local R=make(H)
 R.begin({"Demo","Fire","Honey"});local s=R.snapshot();check(s.enabled and s.requireGiftedOnly and #s.selected==3,"three persistent Auto Jelly targets")
 R.removeTarget("Demo");s=R.snapshot();check(#s.selected==2 and s.selected[1]=="Fire" and s.selected[2]=="Honey","only completed target is removed")
 local ok=pcall(function()R.setTargets({"Fire","Fire"})end);check(not ok,"duplicate selected bee fails closed")
 R.endStage();s=R.snapshot();check(#s.selected==0 and not s.enabled and not s.requireGiftedOnly,"stage transition clears selection and options")
 enabled=true;gifted=true;selected.Basic=true;local before=R.snapshot();R.withAutoOff(function()check(not R.snapshot().enabled,"Basic/recovery rolls disable Auto Jelly")end);check(R.snapshot().enabled and R.snapshot().selected[1]=="Basic","previous Auto Jelly state restored")
 local bad={read=function()return{selected={"Fire"},enabled=true,requireGiftedOnly=true,modifiers={Mythic=true}}end};local Q=make(bad);check(not pcall(function()Q:snapshot()end),"ambiguous modifier state fails closed")
 return{passed=passed}
end


