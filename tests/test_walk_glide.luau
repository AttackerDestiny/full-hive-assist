return function(factory)
 local oldMaterial,oldFreefall=Enum.Material,Enum.HumanoidStateType.Freefall
 Enum.Material={Air='Air'};Enum.HumanoidStateType.Freefall='Freefall'
 local passed=0;local function check(v,m)assert(v,m);passed+=1 end
 local cosmetic={Name="Glider",IsA=function(_,class)return class=="Accessory"end}
 local model={Name="Glider",IsA=function()return false end}
 local children={cosmetic,cosmetic}
 local steering=false
 local hrp={FindFirstChild=function(_,name)return name=="SteeringVelocity" and steering or nil end}
 local probe={FindFirstChild=function(_,name)return name=="HumanoidRootPart"and hrp or children[1]end,GetChildren=function()return children end}
 check(not hasNativeGlider(probe),"Only confirmed accessories are ignored")
 steering=true;check(hasNativeGlider(probe),"Glider accessory with steering is active flight")
 steering=false;check(not hasNativeGlider(probe),"Grounded accessory releases control when steering is removed")
 children={cosmetic,model};check(hasNativeGlider(probe),"Accessory cannot mask flight")
 children={model,cosmetic};check(hasNativeGlider(probe),"Real model first blocks flight")
 children={cosmetic,{Name="Glider"}};check(hasNativeGlider(probe),"Unknown class blocks movement")
 probe.GetChildren=nil;check(hasNativeGlider(probe),"Missing sibling scan blocks movement")
 local function fixture(options)
  options=options or{};local now,presses=0,0;local open=false;local state='Running';local closingAt;local waits=0
  local pos=Vector3.new(0,3,0);local velocity=Vector3.zero;local facing=options.facing or Vector3.new(1,0,0)
  local h={FloorMaterial='Ground',AutoRotate=true,UseJumpPower=true,JumpPower=60,WalkSpeed=20,Health=100}
  function h:GetState()return state end
  function h:Move()end;function h:MoveTo()end
  local character={FindFirstChild=function(_,name)return name=='Glider'and cosmetic or nil end,
   GetChildren=function()return open and {cosmetic,model}or{cosmetic}end}
  local world={Gravity=200,FindFirstChild=function()return{}end,Raycast=function()return options.ceiling and{}or nil end}
  local report={};local create=factory({world=world,canGlide=function()return not options.missing end,
   hasNativeGlider=hasNativeGlider,character=function()return character end,root=function()return{Position=pos,CFrame={LookVector=facing},AssemblyLinearVelocity=velocity,FindFirstChild=function()return options.steering end}end,
   humanoid=function()return h end,clock=function()return now end,clear=function()return not options.blocked end,
   wait=function()now+=.1;waits+=1
    if options.lateOpen and waits==3 then open=true end
    if not options.lateOpen or closingAt then h.FloorMaterial='Ground'end
    if closingAt and now-closingAt>.3 and not options.neverClose then open=false end end,
   request=function()presses+=1;if state=='Freefall'then if options.lateOpen and presses==2 then return end;if open and(options.delayedClose or options.neverClose)then closingAt=now else open=not open end else h.Jump=true end end})
  local control=create(Vector3.new(options.distance or 40,0,0),report)
  return {control=control,report=report,h=h,face=function(v)facing=v end,waits=function()return waits end,presses=function()return presses end,open=function()return open end,
   step=function(t,x,y,vy)now=t;pos=Vector3.new(x,y,0);velocity=Vector3.new(0,vy,0);state='Freefall';h.FloorMaterial='Air';if control then control.tick()end end,
   land=function(t,x)now=t;pos=Vector3.new(x,3,0);state='Running';h.FloorMaterial='Ground';h.Jump=false;open=false;if control then control.tick()end end}
 end
 for _,opt in ipairs({{steering=true},{missing=true},{ceiling=true},{blocked=true},{distance=10}})do
  local f=fixture(opt);check(f.control==nil and f.presses()==0,'Ineligible segment stays walking without input')
 end
 local f=fixture();check(f.control~=nil and f.presses()==1 and f.h.Jump==true,'Forward ground jump primes native input once')
 f.step(.15,3,8,10);f.step(.3,6,12,0)
 check(f.presses()==1,'Wait for native Freefall activation, not a fixed early double jump')
 f.step(.4,10,12,0);check(f.open()and f.presses()==2,'Native opening occurs once after airborne readiness')
 f.step(.45,12,11,-24);check(f.report.GlideOpenings==1,'Report opening only after actual Glider appears')
 f.step(.5,16,10,-24);check(f.presses()==2,'No repeated toggle while gliding')
 f.step(.7,34,7,-24);check(not f.open()and f.presses()==3,'Closes before the next turn or interaction')
 f.control.finish();check(f.presses()==3,'Cleanup never repeats a close')
 f=fixture();f.step(.1,2,7,4);f.step(.4,12,12,0);f.step(.6,15,11,-24);f.control.finish()
 check(not f.open()and f.presses()==3,'Interrupted owned glide closes through the same native input')
 f=fixture({delayedClose=true});f.step(.1,2,7,4);f.step(.4,12,12,0);f.step(.6,15,11,-24);f.control.finish()
 check(f.waits()>=3 and not f.open()and f.report.GlideLandingConfirmed,'Finish proves delayed native model disappearance and landing')
 check(f.presses()==3,'Asynchronous close confirmation does not issue another toggle')
 f=fixture({lateOpen=true,delayedClose=true});f.step(.1,2,7,4);f.step(.4,12,12,0)
 check(not f.open()and f.presses()==2,'Finish starts before native opening replicates')
 f.control.finish()
 check(f.presses()==3 and f.report.GlideOpenings==1 and f.report.GlideClosings==1 and not f.open()and f.report.GlideLandingConfirmed,'Late opening during finish closes once and waits for landing')
 f=fixture({neverClose=true});f.step(.1,2,7,4);f.step(.4,12,12,0);f.step(.6,15,11,-24)
 check(not pcall(f.control.finish)and f.presses()==3 and not f.report.GlideLandingConfirmed,'Unconfirmed native close fails without repeated inputs or false success')
 f=fixture({distance=80});f.step(.1,2,7,4);f.step(.4,12,12,0);f.step(.6,35,10,-24)
 check(f.report.GlideJumps==1,'No repeated takeoff while airborne')
 f.land(.9,38);check(f.report.GlideJumps==2,'Long clear travel repeats its native jump/glide cycle only after landing')
 f=fixture({facing=Vector3.new(0,0,1)})
 check(f.presses()==0 and not f.h.Jump,'Wrong heading walks and turns before any jump input')
 f.face(Vector3.new(1,0,0));f.step(.1,2,3,0)
 check(f.presses()==1 and f.h.Jump,'Native heading alignment admits the first jump without rotation writes')
 Enum.Material=oldMaterial;Enum.HumanoidStateType.Freefall=oldFreefall
 return{passed=passed}
end
