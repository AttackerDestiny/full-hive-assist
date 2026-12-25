return function(create)
 local passed=0
 for _,dt in ipairs({.1,.2})do
  local t=0;local pos=Vector3.zero;local target=Vector3.new(10,4,0);local commanded;local jumps=0
  local h={Health=100,WalkSpeed=20,FloorMaterial='ground',Jump=false}
  function h:Move(direction,relative)assert(direction.X>0 and relative==false,"Jump must use world-space forward input")end
  function h:GetState()return 'Running'end
  function h:MoveTo(p)commanded=p end
  local character={FindFirstChild=function()return nil end}
  local walk=create({cfg={vars={}},begin=function()end,report=function()return{}end,
   root=function()return{Position=pos}end,humanoid=function()return h end,character=function()return character end,
   clock=function()return t end,wait=function()t+=dt;if jumps>0 then pos=target end end,
   check=function()end,gate=function()end,handlers={},find=function()return{{Position=target,Label='Jump'}}end,
   jump=function()assert(commanded==target and t>=dt,'Forward movement must receive a physics frame before takeoff');jumps+=1 end})
  walk(target,'forward jump');assert(jumps==1,'One labelled jump only');passed+=1
 end
 return{passed=passed}
end
