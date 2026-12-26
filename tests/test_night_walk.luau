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
  function world:Raycast(p,d)
   if d.Y< -5 and d.X==0 and d.Z==0 and solid then
    local y=p.X<5 and 0 or p.X>=10 and p.X*.8 or nil
    if y and y<=p.Y and y>=p.Y+d.Y then return{Position=Vector3.new(p.X,y,p.Z),Normal={Y=.8},Instance={Parent=true,CanCollide=true}}end
   end
  end
  local roundNodes={Vector3.zero,Vector3.new(30,24,0)}
  local function rounded(cap)return pathFactory(roundNodes,links,{vars={}},function()return{}end,function()return cap end)(Vector3.new(0,3,0),roundNodes[2],false)end
  local route=rounded({jumpHeight=15,walkSpeed=40,gravity=200,maxSlope=60})
  check(route~=nil,'Rounded wall uses a reachable supported lip instead of impossible top jump')
  local steps=0;for _,w in ipairs(route or{})do if w.Steps then steps+=1 end end
  check(steps>1,'Rounded ascent preserves explicit supported slope waypoints')
  check(rounded({jumpHeight=15,walkSpeed=40,gravity=200})==nil,'Unknown slope capability cannot admit rounded ascent')
  solid=false;check(rounded({jumpHeight=15,walkSpeed=40,gravity=200,maxSlope=60})==nil,'Missing night support cannot be replaced by a fabricated lip');solid=true
 end)
 env.workspace=oldWorld;assert(ok,why)
 local oldMat=Enum.Material;Enum.Material={Air='Air'}
 local t,jumped,when,handlerCalls=0,0,0,0;local pos=Vector3.zero;local goal=Vector3.new(10,8,0);local char={FindFirstChild=function()end};local report={}
 local h={Health=100,WalkSpeed=30,FloorMaterial='Ground',Jump=false}
 function h:Move()end;function h:MoveTo()end;function h:GetState()return Enum.HumanoidStateType.Running end
 local deps={begin=function()end,cfg={vars={}},report=function()return report end,character=function()return char end,
  root=function()return{Position=pos}end,humanoid=function()return h end,clock=function()return t end,check=function()end,gate=function()end,
  wait=function()t+=.1;if jumped>0 then if t-when>.2 then pos=goal end;if t-when>.5 then h.FloorMaterial='Ground'end end end,
  jump=function()jumped+=1;when=t;h.FloorMaterial='Air'end,handlers={Night=function()handlerCalls+=1 end},call=function(f,p)return f(p)end,
  find=function()return{{Position=goal,Label='Night'}}end}
 local walk=walkFactory(deps)
 walk(goal,'Night Memory Match')
 check(jumped==1 and handlerCalls==0,'Night uses verified normal jump flow rather than fixed-delay handler')
 check(t-when>.5 and report.Arrived,'Night waypoint cannot finish while still airborne at its target')
 for _,label in ipairs({'Jump','Jump1'})do
  pos=Vector3.zero;t=0;jumped=0;h.FloorMaterial='Ground';report={}
  deps.find=function()return{{Position=goal,Label=label}}end
  walkFactory(deps)(goal,label)
  check(t-when>.5 and report.Arrived,label..' must land before it can advance to ordinary walking')
 end
 pos=Vector3.zero;t=0;jumped=0;h.FloorMaterial='Ground'
 deps.jump=function()jumped+=1 end;deps.wait=function()t+=.1 end
 local accepted,err=pcall(walkFactory(deps),goal,'Rejected native jump')
 check(not accepted and tostring(err):find('takeoff not observed',1,true)and jumped==1,'An unobserved jump fails once without repeated inputs')
 pos=Vector3.zero;t=0;jumped=0;h.FloorMaterial='Ground';goal=Vector3.new(6,8,0);local airMoves=0
 h.Move=function(_,direction)assert(h.FloorMaterial~=Enum.Material.Air or direction.Magnitude==0,'Air steering must retain MoveTo ownership')end
 h.MoveTo=function(_,point)if h.FloorMaterial==Enum.Material.Air and point.X>goal.X then airMoves+=1 end end
 deps.jump=function()jumped+=1;when=t;h.FloorMaterial=Enum.Material.Air end
 deps.find=function()return{{Position=goal,Label='Jump1'}}end
 deps.wait=function()
  t+=.1
  if jumped>0 and t-when>.4 and airMoves>0 then pos=goal;h.FloorMaterial='Ground'end
 end
 walkFactory(deps)(goal,'Nearby elevated landing')
 check(airMoves>0 and jumped==1,'Nearby elevated jump maintains native MoveTo through its landing edge')
 pos=Vector3.zero;t=0;h.FloorMaterial='Ground';local shortcutCalls=0;local nativeGlider=false
 char.FindFirstChild=function(_,name)if name=='Glider'and nativeGlider then return{}end end
 deps.handlers.NativeShortcut=function()shortcutCalls+=1;nativeGlider=true;h.FloorMaterial=Enum.Material.Air end
 deps.find=function()return{{Position=goal,Label='NativeShortcut'}}end
 deps.wait=function()t+=.1;if t>.4 then nativeGlider=false end;if t>.6 then pos=goal;h.FloorMaterial='Ground'end end
 report={};walkFactory(deps)(goal,'Native shortcut landing')
 check(t>.6 and shortcutCalls==1 and report.ShortcutLandingConfirmed,'Shortcut cannot hand off until native glider removal and actual landing')
 pos=Vector3.zero;t=0;h.FloorMaterial='Ground';shortcutCalls=0;deps.wait=function()t+=.1 end
 local closed,why=pcall(walkFactory(deps),goal,'Unclosed native shortcut')
 check(not closed and tostring(why):find('shortcut close or landing',1,true)and shortcutCalls==1,'Failed native shortcut close never reactivates the shortcut')
 Enum.Material=oldMat
 return{passed=passed}
end
