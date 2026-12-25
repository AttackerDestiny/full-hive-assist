return function(create)
 local passed=0
 for _,dt in ipairs({.1,.2})do
  local t=0;local pos=Vector3.zero;local character={};local goal=Vector3.new(10,0,0);local commands=0
  local h={Health=100,WalkSpeed=60,FloorMaterial="ground"}
  function h:MoveTo()commands+=1 end
  local r={}
  local walk=create({cfg={vars={cannon=false}},begin=function()end,report=function()return r end,
   root=function()return{Position=pos}end,humanoid=function()return h end,character=function()return character end,
   clock=function()return t end,wait=function()t+=dt;pos=Vector3.new(t<dt*2 and 5 or 15,0,0)end,
   check=function()end,gate=function()end,handlers={},jump=function()error("Unexpected jump")end,
   find=function()return{{Position=goal,Label=""},{Position=Vector3.new(15,0,0),Label=""}}end})
  -- A final target still needs exact proof; this fixture ends at the observed final position.
  local ok,why=pcall(walk,Vector3.new(15,0,0),"low FPS")
  assert(ok,why);assert(r.Arrived and r.RouteAttempt==1 and commands==2,"Crossed waypoint must not reverse or replan")
  passed+=1
 end
 return{passed=passed}
end
