return function(pathFactory,walkFactory)
 local passed=0;local function check(v,m)assert(v,m);passed+=1 end
 local env=getfenv(pathFactory);local oldWorld=env.workspace;local solid=true;local map={}
 local world={Map=map,Decorations={},Gates={},FindFirstChild=function(_,name)return name=='Platforms'and{}or nil end}
 function world:Raycast(p,d,params)
  if d.Y< -5 and d.X==0 and d.Z==0 and solid then
   return{Position=Vector3.new(p.X,p.X<10 and 0 or 8,p.Z),Normal={Y=1},Instance={Parent=true,CanCollide=true}}
  end
 end
 env.workspace=world
 local ok,why=pcall(function()
  local nodes={Vector3.zero,Vector3.new(20,8,0)};local links={{[2]={label='Night'}},{}}
  local function path(cap)return pathFactory(nodes,links,{vars={}},function()return{}end,function()return cap end)(Vector3.new(0,3,0),nodes[2],false)end
  local cap={jumpHeight=15,walkSpeed=40,gravity=200}
  check(path(cap)~=nil,'Supported reachable Night jump is admitted')
  solid=false;check(path(cap)==nil,'Daytime non-solid Night platform cannot schedule travel');solid=true
  check(path({jumpHeight=5,walkSpeed=40,gravity=200})==nil,'Actual jump height must reach the next platform')
  check(path({jumpHeight=15,walkSpeed=10,gravity=200})==nil,'Actual horizontal jump range must reach the next platform')
  check(path({})==nil,'Unknown jump physics fails closed')
 end)
 env.workspace=oldWorld;assert(ok,why)
 local oldMat=Enum.Material;Enum.Material={Air='Air'}
 local t,jumped,when,handlerCalls=0,0,0,0;local pos=Vector3.zero;local goal=Vector3.new(10,8,0);local char={FindFirstChild=function()end};local report={}
 local h={Health=100,WalkSpeed=30,FloorMaterial='Ground',Jump=false}
 function h:Move()end;function h:MoveTo()end;function h:GetState()return Enum.HumanoidStateType.Running end
 local walk=walkFactory({begin=function()end,cfg={vars={}},report=function()return report end,character=function()return char end,
  root=function()return{Position=pos}end,humanoid=function()return h end,clock=function()return t end,check=function()end,gate=function()end,
  wait=function()t+=.1;if jumped>0 then if t-when>.2 then pos=goal end;if t-when>.5 then h.FloorMaterial='Ground'end end end,
  jump=function()jumped+=1;when=t;h.FloorMaterial='Air'end,handlers={Night=function()handlerCalls+=1 end},call=function(f,p)return f(p)end,
  find=function()return{{Position=goal,Label='Night'}}end})
 walk(goal,'Night Memory Match');Enum.Material=oldMat
 check(jumped==1 and handlerCalls==0,'Night uses verified normal jump flow rather than fixed-delay handler')
 check(t-when>.5 and report.Arrived,'Night waypoint cannot finish while still airborne at its target')
 return{passed=passed}
end
