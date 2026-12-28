return function(factory)
 local n=0;local function check(v,m)assert(v,m);n+=1 end
 local handlers={};local disconnected=0
 local signal={Connect=function(_,fn)handlers[#handlers+1]=fn;return{Disconnect=function()disconnected+=1 end}end}
 local function object(class,values)
  values=values or{};values.Parent=true
  function values:IsA(c)return c==class or class=="Part"and c=="BasePart"end
  return values
 end
 local part=object("Part",{CastShadow=true,Reflectance=.5,CanCollide=true,Transparency=.2})
 local emitter=object("ParticleEmitter",{Enabled=true})
 local effect=object("PostEffect",{Enabled=true})
 local root={DescendantAdded=signal,QueryDescendants=function()return{part}end}
 local terrain={WaterWaveSize=1,WaterWaveSpeed=4,WaterReflectance=.2}
 local lighting={GlobalShadows=true,EnvironmentDiffuseScale=1,EnvironmentSpecularScale=1,ChildAdded=signal,GetChildren=function()return{effect}end}
 local rendering={QualityLevel=10}
 local r=factory({world={FindFirstChild=function(_,name)if name=="Map"then return root elseif name=="Terrain"then return terrain end end},lighting=lighting,rendering=rendering,lowQuality=1})
 r.set(true);check(rendering.QualityLevel==1 and not lighting.GlobalShadows and not effect.Enabled,"Low quality and lighting applied")
 r.step();check(not part.CastShadow and part.Reflectance==0,"Decorative rendering cost reduced")
 check(part.CanCollide and part.Transparency==.2 and emitter.Enabled,"Collision, visibility and gameplay emitter data untouched")
 r.set(true);check(#handlers==2,"Repeated enable never stacks event listeners")
 part.Reflectance=.8;r.destroy()
 check(part.CastShadow and part.Reflectance==.8,"Restore owned values without overwriting external changes")
 check(rendering.QualityLevel==10 and lighting.GlobalShadows and effect.Enabled and terrain.WaterWaveSize==1,"Original render settings restored")
 check(disconnected==2,"Unload disconnects every owned listener")
 local many={};for i=1,4100 do many[i]=object("Part",{CastShadow=true,Reflectance=.5})end
 local discovery={}
 for i=1,4096 do discovery[i]=object("Part",{CastShadow=false,Reflectance=0})end
 for _,item in ipairs(many)do table.insert(discovery,item)end
 root.QueryDescendants=function()return discovery end
 local yields=0
 local r2=factory({world={FindFirstChild=function(_,name)if name=="Map"then return root end end},lighting=lighting,wait=function()yields+=1 end})
 r2.set(true);local sample=r2.step()
 check(sample.Queued==3936 and sample.Dropped==100,"Streaming queue is bounded at4000 instances")
 check(not many[64].CastShadow and many[65].CastShadow,"One poll applies at most64 parts/128 property writes")
 handlers[#handlers](discovery[1])
 handlers[#handlers](many[65])
 check(r2.step().Queued==3872,"No-op additions and duplicate changed parts consume no slots")
 local shadow=object("Part",{CastShadow=true,Reflectance=0})
 local reflection=object("Part",{CastShadow=false,Reflectance=.4})
 handlers[#handlers](shadow);handlers[#handlers](reflection)
 for i=1,61 do r2.step()end
 check(not shadow.CastShadow and reflection.Reflectance==0,"Each single-property change still applies")
 discovery[1].CastShadow=true
 handlers[#handlers](discovery[1]);r2.step()
 check(not discovery[1].CastShadow,"A previously skipped part can become eligible")
 check(yields>=64,"Initial enumeration yields in128-instance chunks")
 local before=yields;r2.destroy()
 check(yields>before and many[64].CastShadow,"Restoration yields in bounded property chunks")
 check(shadow.CastShadow and reflection.Reflectance==.4 and discovery[1].CastShadow,"Restore single-property changes")
 return{passed=n}
end
