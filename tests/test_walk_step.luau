return function(factory)
 local env=getfenv(factory);local old=env.workspace;local height=.58;local part={Parent=true,CanCollide=true};local map={}
 env.workspace={Map=map,Decorations={},Gates={},FindFirstChild=function()end,Raycast=function(_,p,d,params)
  if params.FilterDescendantsInstances[1]~=map then return end
  if d.Y==-12 or d.Y==-60 then return{Position=Vector3.new(p.X,0,p.Z),Normal={Y=1}}end
  if d.Y==-2 then return{Position=Vector3.new(p.X,height,p.Z),Normal={Y=1},Instance=part}end
  if p.Y<1 and d.X>1 then return{Position=Vector3.new(5,.5,0),Normal={Y=0},Instance=part}end
 end}
 local ok,why=pcall(function()
  local nodes={Vector3.new(0,0,0),Vector3.new(50,0,0),Vector3.new(100,0,0)}
  local links={ {[2]={label="",bidirectional=true}}, {[3]={label="",bidirectional=true}}, {} }
  local cfg={vars={cannon=false,jumpshortcuts=false}}
  assert(factory(nodes,links,cfg)(Vector3.new(0,3,0),nodes[3],false),'Measured sub-stud doorstep is a native step')
  height=2
  assert(not factory(nodes,links,cfg)(Vector3.new(0,3,0),nodes[3],false),'A two-stud vertical obstacle remains blocked')
  height=0
  cfg.goalPart={Parent=true,Size=Vector3.new(200,1,100),CFrame={PointToObjectSpace=function(_,point)return point-Vector3.new(150,0,0)end}}
  local region=assert(factory(nodes,links,cfg)(Vector3.new(0,3,0),Vector3.new(150,3,0),false))
  assert(region.Destination.X==100,'A large native shop floor uses a reachable point in the interaction volume, not its blocked centre')
  local oldCast=env.workspace.Raycast
  env.workspace.Raycast=function(_,p,d,params)
   if d.Y==-12 or d.Y==-60 then return{Position=Vector3.new(p.X,15,p.Z),Normal={Y=1}}end
  end
  local nativeNodes={[2802]=Vector3.new(-233,18,365),[2803]=Vector3.new(-233,18,387)}
  local nativeLinks={[2802]={[2803]={bidirectional=true,label=""}},[2803]={}}
  local exit=assert(factory(nativeNodes,nativeLinks,{vars={cannon=false,jumpshortcuts=false}})(Vector3.new(-233,18,433),Vector3.new(-233,18,350),false))
  local inside=false;for _,point in ipairs(exit)do if point.Position.Z==415 then inside=true end end
  assert(inside and nativeNodes[2804]==nil and nativeLinks[2803][2804]==nil,'Ticket Shop can exit from a real arrived pose without mutating native waypoint data')
  env.workspace.Raycast=oldCast
 end)
 env.workspace=old;assert(ok,why);return{passed=4}
end

