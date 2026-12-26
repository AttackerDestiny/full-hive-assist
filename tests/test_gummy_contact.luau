return function(confirm)
 local passed=0;local function check(v,m)assert(v,m);passed+=1 end
 local function run(mode)
  local character={};local current=character;local now=0;local jumps=0;local moves=0;local disconnected=false;local callback
  local part={IsDescendantOf=function(_,c)return c==character end}
  local foreign={IsDescendantOf=function()return false end}
  local model={CanTouch=true,Touched={Connect=function(_,f)callback=f;return{Disconnect=function()disconnected=true end}end}}
  function model:GetTouchingParts()return mode=='standing'and{part}or{}end
  local ok,result=pcall(confirm,{model=model,character=function()return current end,healthy=function()return true end,
   clock=function()return now end,move=function()moves+=1 end,jump=function()jumps+=1;if mode=='touch'then callback(part)elseif mode=='foreign'then callback(foreign)end end,
   wait=function()now+=.1;if mode=='changed'then current={}end end})
  return ok,result,jumps,moves,disconnected
 end
 local ok,yes,jumps,moves,off=run('touch')
 check(ok and yes and jumps==1 and moves==1 and off,'Physical touch without geometric penetration confirms one native approach')
 ok,yes,_,_,off=run('standing');check(ok and yes and off,'Existing real contact on the statue is accepted')
 ok,yes,jumps,_,off=run('missing');check(ok and not yes and jumps==1 and off,'No contact times out without repeated jump input')
 ok,yes,_,_,off=run('foreign');check(ok and not yes and off,'Another player cannot authorize Gumdrop use')
 ok,yes,_,_,off=run('changed');check(not ok and off,'Character change disconnects contact observation on failure')
 return{passed=passed}
end
