return function(factory)
 local oldMaterial,oldFreefall=Enum.Material,Enum.HumanoidStateType.Freefall
 Enum.Material={Air='Air'};Enum.HumanoidStateType.Freefall='Freefall'
 local passed=0;local function check(v,m)assert(v,m);passed+=1 end
 local function fixture(options)
  options=options or{};local now,presses=0,0;local open=false;local state='Running'
  local pos=Vector3.new(0,3,0);local velocity=Vector3.zero
  local h={FloorMaterial='Ground',AutoRotate=true,UseJumpPower=true,JumpPower=60,Health=100}
  function h:GetState()return state end
  function h:Move()end;function h:MoveTo()end
  local character={FindFirstChild=function(_,name)return name=='Glider'and open and{}or nil end}
  local world={Gravity=200,FindFirstChild=function()return{}end,Raycast=function()return options.ceiling and{}or nil end}
  local report={};local create=factory({world=world,canGlide=function()return not options.missing end,
   character=function()return character end,root=function()return{Position=pos,AssemblyLinearVelocity=velocity}end,
   humanoid=function()return h end,clock=function()return now end,clear=function()return not options.blocked end,
   request=function()presses+=1;if state=='Freefall'then open=not open else h.Jump=true end end})
  local control=create(Vector3.new(options.distance or 40,0,0),report)
  return {control=control,report=report,h=h,presses=function()return presses end,open=function()return open end,
   step=function(t,x,y,vy)now=t;pos=Vector3.new(x,y,0);velocity=Vector3.new(0,vy,0);state='Freefall';if control then control.tick()end end}
 end
 for _,opt in ipairs({{missing=true},{ceiling=true},{blocked=true},{distance=10}})do
  local f=fixture(opt);check(f.control==nil and f.presses()==0,'Ineligible segment stays walking without input')
 end
 local f=fixture();check(f.control~=nil and f.presses()==1 and f.h.Jump==true,'Forward ground jump primes native input once')
 f.step(.15,3,8,10);f.step(.3,6,12,0)
 check(f.presses()==1,'Wait for native Freefall activation, not a fixed early double jump')
 f.step(.4,10,12,0);check(f.open()and f.presses()==2,'Native opening occurs once after airborne readiness')
 f.step(.45,12,11,-24);check(f.report.GlideOpenings==1,'Report opening only after actual Glider appears')
 f.step(.5,16,10,-24);check(f.presses()==2,'No repeated toggle while gliding')
 f.step(.7,26,7,-24);check(not f.open()and f.presses()==3,'Closes before the next turn or interaction')
 f.control.finish();check(f.presses()==3,'Cleanup never repeats a close')
 f=fixture();f.step(.1,2,7,4);f.step(.4,12,12,0);f.step(.6,15,11,-24);f.control.finish()
 check(not f.open()and f.presses()==3,'Interrupted owned glide closes through the same native input')
 Enum.Material=oldMaterial;Enum.HumanoidStateType.Freefall=oldFreefall
 return{passed=passed}
end
