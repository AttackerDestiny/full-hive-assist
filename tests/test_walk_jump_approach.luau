return function(create)
 local passed=0
 for _,dt in ipairs({.1,.2})do
  local t=0;local pos=Vector3.zero;local goal=Vector3.new(5,4,0);local jumped=0;local at;local character={}
  local h={Health=100,WalkSpeed=20,FloorMaterial='ground'}
  function h:MoveTo()end
  local walker=create({cfg={vars={}},begin=function()end,report=function()return{}end,root=function()return{Position=pos}end,
   humanoid=function()return h end,character=function()return character end,clock=function()return t end,
   wait=function()t+=dt;pos=goal end,check=function()end,gate=function()end,
   jump=function()jumped+=1;at=t end,handlers={},find=function()return{{Position=goal,Label=''}}end})
  walker(goal,'step')
  assert(jumped==0,'Waypoint height alone must not dispatch an automatic jump')
  passed+=1
 end
 return{passed=passed}
end
