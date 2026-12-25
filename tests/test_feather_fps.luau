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
 return{passed=n}
end
