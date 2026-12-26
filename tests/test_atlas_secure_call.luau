return function(create)
 local n=0;local function check(v,m)assert(v,m);n+=1 end
 local thread;local identity
 local call=create({identity=function(v)identity=v end,spawn=function(fn)thread=coroutine.create(fn);assert(coroutine.resume(thread));return thread end,
  wait=function()local ok,why=coroutine.resume(thread);assert(ok,why)end})
 local a,b,c=call(function(x,y,z)check(x==1 and y==nil and z==3,'Nil arguments retain their exact positions');coroutine.yield();return 'a',nil,'c'end,1,nil,3)
 check(a=='a'and b==nil and c=='c'and identity==5,'Yielding native calls preserve all return values and original identity')
 check(not pcall(call,function()error('native failure')end),'Native errors propagate after worker completion')
 local broken=create({identity=function()error('identity failure')end,spawn=function(fn)local t=coroutine.create(fn);assert(coroutine.resume(t));return t end,wait=function()error('Must not hang')end})
 check(not pcall(broken,function()end),'Identity setup errors cannot strand the caller in a blank startup')
 local canceled=create({identity=function()end,spawn=function()local t=coroutine.create(function()end);assert(coroutine.resume(t));return t end,wait=function()error('Must not hang')end})
 check(not pcall(canceled,function()end),'A dead worker fails explicitly without a retry or permanent wait')
 return{passed=n}
end
