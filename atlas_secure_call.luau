-- A yielding native call must remain a Lua function, not a C-closure boundary.
return function(H)
 return function(fn,...)
  local args=table.pack(...)
  local result,done
  local thread=H.spawn(function()
   result=table.pack(pcall(function()
    H.identity(5)
    return fn(table.unpack(args,1,args.n))
   end))
   done=true
  end)
  while not done do
   assert(coroutine.status(thread)~='dead','Native call worker terminated before completion')
   H.wait()
  end
  if not result[1]then error(result[2],0)end
  return table.unpack(result,2,result.n)
 end
end
