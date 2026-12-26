return function(factory,corridorFactory)
 local n=0;local function check(v,m)assert(v,m);n+=1 end
 local function trial(clear,special)
  local pos=Vector3.new(0,3,0);local moves={};local report={};local h={Health=100,WalkSpeed=20,FloorMaterial="ground"};local char={};local t=0
  function h:Move()end
        function h:MoveTo(p)moves[#moves+1]=p;pos=p+Vector3.new(0,3,0)end
  local walk=factory({begin=function()end,report=function()return report end,cfg={vars={}},root=function()return{Position=pos}end,humanoid=function()return h end,character=function()return char end,clock=function()return t end,wait=function()t+=.1 end,check=function()end,gate=function()end,clear=function()return clear end,jump=function()end,call=function(f,p)return f(p)end,handlers={Transport=function(p)pos=p+Vector3.new(0,3,0)end},find=function()return{{Position=Vector3.new(10,0,0),Label=""},{Position=Vector3.new(20,0,0),Label=special and"Transport"or""},{Position=Vector3.new(30,0,0),Label=""}}end})
  walk(Vector3.new(30,0,0),"test");return moves,report
 end
 local moves,r=trial(true,false);check(#moves==3,"Original Atlas walking preserves its ordinary waypoint sequence")
 check(#trial(false,false)==3,"Blocked corridor retains every waypoint")
 moves,r=trial(true,true);check(#moves==2 and not r.Smoothed,"Smoothing never skips labelled native handler")
 local wall,void,slope=false,false,false;local part={};local world={FindFirstChild=function()return part end,Raycast=function(_,origin,delta)
  if delta.Y< -5 then if void then return nil end;return{Position=origin+Vector3.new(0,-4,0),Normal={Y=slope and .2 or 1}}end
  if wall then return{}end
 end}
 local clear=corridorFactory(world)
 check(clear(Vector3.new(0,3,0),Vector3.new(20,3,0)),"Open level supported corridor accepted")
 wall=true;check(not clear(Vector3.new(0,3,0),Vector3.new(20,3,0)),"Body rays reject walls")
 wall=false;void=true;check(not clear(Vector3.new(0,3,0),Vector3.new(20,3,0)),"No smoothing across unsupported gaps")
 void=false;slope=true;check(not clear(Vector3.new(0,3,0),Vector3.new(20,3,0)),"No smoothing across steep ground")
 check(not clear(Vector3.new(0,3,0),Vector3.new(20,10,0)),"Vertical transitions cannot be flattened")
 return{passed=n}
end
