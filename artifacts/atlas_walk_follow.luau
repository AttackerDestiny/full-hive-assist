-- Atlas's original waypoint-following flow, with native glide input and arrival proof.
-- No alternate-route retry loop or character reset on a missing route.
return function(H)
 local environment=type(getgenv)=='function'and getgenv()or nil
 local registry=H.ownership or environment and environment.FeatherNativeWalkOwnership or{Serial=0}
 if environment and not environment.FeatherNativeWalkOwnership then environment.FeatherNativeWalkOwnership=registry end
 return function(target,label)
  local owner;local glide;local desired
  local function current()return owner~=nil and registry.Owner==owner and owner.Character==H.character()end
  local function check()if not current()or owner.Cancelled then error('Walk superseded',0)end;H.check()end
  local report=H.report(target,label);local started=H.clock()
  local function claim()
   local old=registry.Owner;local thread=coroutine.running();local parent
   if old and(old.Character~=H.character()or coroutine.status(old.Thread)=='dead')then
    old.Cancelled=true;registry.Owner=nil;old=nil
   end
   if old and old.Thread~=thread then
    local cancel=old;while cancel do cancel.Cancelled=true;cancel=cancel.Parent end
    report.State='waiting-movement-release';local deadline=H.clock()+12
    while registry.Owner==old do
     assert(H.clock()<deadline,'Previous native movement has not released');H.wait()
    end
    assert(registry.Owner==nil,'A newer movement already owns the character')
   elseif old then parent=old end
   registry.Serial+=1
   owner={Serial=registry.Serial,Character=H.character(),Thread=thread,Parent=parent}
   registry.Owner=owner
  end
  local function release()
   if registry.Owner==owner and owner then
    local parent=owner.Parent
    registry.Owner=parent and not parent.Cancelled and parent or nil
   end
  end
  local function run()
   claim();H.begin();check()
   local path=H.find(H.root().Position,target,H.cfg.vars.cannon==true)
   assert(type(path)=='table'and #path>0,'No accessible Atlas walking route')
   local from=H.root().Position
   for _,w in ipairs(path)do H.gate(from,w.Position,w.Label);from=w.Position end
   report.Planner=path.Navmesh and'Roblox navigation'or'Atlas graph';report.Method='Walk';report.State='walking';report.Waypoints=#path;report.RouteAttempt=1;report.Follower='Atlas original'
   local character=H.character();local skip=0
   local function flat(p)local r=H.root().Position;return(Vector3.new(p.X,r.Y,p.Z)-r).Magnitude end
   local function finishGlide()if glide then local g=glide;glide=nil;g.finish()end end
   for i,w in ipairs(path)do
    if i<skip then continue end
    check();assert(H.character()==character,'Character changed during walking');assert(H.clock()-started<180,'Walking route timed out')
    local kind=w.Label or''
    if kind==''and not w.Steps and H.glide and H.clear then
     -- Glide only through a straight, clear run of the original route's waypoints.
     local far=i;local origin=H.root().Position;local direction=w.Position-origin;direction=Vector3.new(direction.X,0,direction.Z)
     for n=i+1,math.min(#path,i+10)do
      local v=path[n];if v.Steps or(v.Label~=nil and v.Label~='')or math.abs(v.Position.Y-w.Position.Y)>2 then break end
      local d=v.Position-origin;d=Vector3.new(d.X,0,d.Z)
      if direction.Magnitude>4 and d.Magnitude>0 and direction:Dot(d)/(direction.Magnitude*d.Magnitude)<.98 then break end
      if H.clear(origin,v.Position)then far=n end
     end
     local v=path[far];glide=H.glide(v.Position,report,current)
     if glide then report.GlideWaypoints=(report.GlideWaypoints or 0)+far-i;skip=far+1;w=v end
    end
    kind=w.Label or'';H.gate(H.root().Position,w.Position,kind)
    report.Waypoint=i;report.Shortcut=kind;report.WaypointTarget=tostring(w.Position)
    if kind~=''and kind~='Jump'and kind~='Jump1'and kind~='Night'then
     finishGlide();desired=nil;H.humanoid():Move(Vector3.zero,false);assert(type(H.handlers[kind])=='function','Atlas shortcut handler unavailable: '..kind)
     H.call(H.handlers[kind],w.Position);check()
     local h=H.humanoid();local untilLanded=H.clock()+8
     local function nativeFlight()
      return h.FloorMaterial==Enum.Material.Air
       or type(character.FindFirstChild)=='function'and character:FindFirstChild('Glider')~=nil
       or type(H.root().FindFirstChild)=='function'and H.root():FindFirstChild('SteeringVelocity')~=nil
     end
     while nativeFlight()or type(h.GetState)=='function'and h:GetState()==Enum.HumanoidStateType.Landed do
      check();assert(H.clock()<untilLanded,'Native shortcut close or landing not confirmed')
      h:MoveTo(w.Position);H.wait()
     end
     report.ShortcutLandingConfirmed=true
     continue
    end
    local h=H.humanoid();local begin=H.clock();local limit=math.min(45,8+(H.root().Position-w.Position).Magnitude/math.max(h.WalkSpeed,1)*2)
    if kind=='Jump'or kind=='Jump1'or kind=='Night'then
     local untilTime=H.clock()+4
     while h.FloorMaterial==Enum.Material.Air do check();assert(H.clock()<untilTime,'Jump landing not confirmed');H.wait()end
     if flat(w.Position)>4 or H.root().Position.Y<w.Position.Y-2 then
      local function aim()
       local d=w.Position-H.root().Position;d=Vector3.new(d.X,0,d.Z)
       if d.Magnitude>.1 then h:Move(d*(1/d.Magnitude),false)end
       h:MoveTo(w.Position)
      end
      -- The marked StrongHill jump needs the raised lip for its full rise.
      -- Keep the launch as the MoveTo goal through grounded recovery.
      if w.HillLaunch then h:MoveTo(w.HillLaunch)else aim()end
      -- A just-landed Humanoid may reject an immediate jump. Wait for grounded
      -- recovery before the single native request; never replay failed inputs.
      local settled=H.clock()
      while H.clock()-settled<.15 do
       check();H.wait()
       if h.FloorMaterial==Enum.Material.Air then settled=H.clock()end
       assert(H.clock()<untilTime,'Jump ground recovery not confirmed')
      end
      if w.HillLaunch then
       assert(flat(w.HillLaunch)<=2 and math.abs(H.root().Position.Y-w.HillLaunch.Y)<=.85,
        'StrongHill launch support not confirmed')
       aim()
      end
      report.JumpStartY=H.root().Position.Y;report.JumpMaxY=report.JumpStartY
      H.jump();report.JumpIssued=(report.JumpIssued or 0)+1
      local takeoffUntil=H.clock()+.75
      while h.FloorMaterial~=Enum.Material.Air do
       check();assert(H.clock()<takeoffUntil,'Native jump takeoff not observed');H.wait()
      end
      report.JumpTakeoffs=(report.JumpTakeoffs or 0)+1
     end
    end
    h:MoveTo(w.Position);desired=w.Position
    local previous=H.root().Position;local stuck=0;local stationarySamples=0;local last=H.clock();local commanded=last
    local function arrived()
     if kind=='Night'or kind=='Jump'or kind=='Jump1'then return flat(w.Position)<=2.5 and math.abs(H.root().Position.Y-w.Position.Y)<=3 and h.FloorMaterial~=Enum.Material.Air end
     if w.Steps then return (H.root().Position-w.Position).Magnitude<=2 end
     if flat(w.Position)>5 then return false end
     -- The five-stud tolerance must not cut a corner into a shop machine.
     -- Only hand over early when the next leg is clear from the ACTUAL root.
     local nextPoint=path[math.max(i+1,skip)]
     if nextPoint and H.clear and flat(w.Position)>1.25 and not H.clear(H.root().Position,nextPoint.Position)then return false end
     return true
    end
    while not arrived()do
     local direction=w.Position-H.root().Position;direction=Vector3.new(direction.X,0,direction.Z)
     local directed=kind=='Night'or kind=='Jump'or kind=='Jump1'
     local wasAir=h.FloorMaterial==Enum.Material.Air
     if directed and wasAir then report.JumpMaxY=math.max(report.JumpMaxY or H.root().Position.Y,H.root().Position.Y)end
     if directed and wasAir then
      -- Move() cancels MoveTo and competes with the player's controller. Keep
      -- Atlas's native MoveTo ownership through the jump. Aim through the near
      -- edge until the actual landing point is reached, then stop on that point.
      if flat(w.Position)>.75 and direction.Magnitude>.1 then
       local aim=w.Position+direction*(4/direction.Magnitude)
       H.gate(H.root().Position,aim,kind);h:MoveTo(aim)
      else h:MoveTo(w.Position)end
     elseif glide then h:MoveTo(w.Position)end
     H.wait();check();assert(H.character()==character and h.Health>0,'Character changed during walking')
     local now=H.clock()
     local gap=now-last
     -- A suspended executor supplied no physics observations. Resume the same
     -- native MoveTo before judging progress; do not mistake a scheduler pause
     -- for a collision or launch another route.
     if gap>math.max(1,(report.FrameInterval or 1/30)*4)then
      begin+=gap;started+=gap;stuck=0;stationarySamples=0
      h:MoveTo(w.Position);commanded=now
      report.SchedulerPauseSeconds=(report.SchedulerPauseSeconds or 0)+gap
     end
     report.FrameInterval=(report.FrameInterval or 1/30)*.8+math.min(gap,1)*.2
     assert(now-begin<limit and now-started<180,'Walking waypoint timed out')
     if glide and glide.tick()then stuck=0;stationarySamples=0;previous=H.root().Position;last=now;commanded=now end
     local position=H.root().Position
     if(position-previous).Magnitude<.1 and h.FloorMaterial~=Enum.Material.Air and not h.Jump then stuck+=math.min(now-last,math.max(.25,(report.FrameInterval or 1/30)*2));stationarySamples+=1 else stuck=0;stationarySamples=0 end
     if stuck>math.clamp(40/math.max(h.WalkSpeed,1),1.5,2.5) and stationarySamples>=3 then
      report.BlockedPhysics={MoveDirection=tostring(h.MoveDirection),Speed=h.WalkSpeed,Anchored=H.root().Anchored,Velocity=tostring(H.root().AssemblyLinearVelocity),PlatformStand=h.PlatformStand,
       State=type(h.GetState)=='function'and tostring(h:GetState())or nil,Desired=tostring(desired),Frames=report.SteeringFrames}
      error('Native Atlas walking blocked')
     end
     previous=position;last=now
     if directed and wasAir and h.FloorMaterial~=Enum.Material.Air then h:MoveTo(w.Position);commanded=now
     elseif not(directed and h.FloorMaterial==Enum.Material.Air)and now-commanded>=2 then h:MoveTo(w.Position);commanded=now end
    end
    finishGlide();desired=nil
    if kind=='Night'or kind=='Jump'or kind=='Jump1'then
     local settleUntil=H.clock()+1
     while type(h.GetState)=='function'and h:GetState()==Enum.HumanoidStateType.Landed do
      check();assert(H.clock()<settleUntil,'Native landing recovery not confirmed');H.wait()
     end
    end
   end
   H.humanoid():Move(Vector3.zero,false)
   local landingUntil=H.clock()+5
   while H.humanoid().FloorMaterial==Enum.Material.Air do
    check();assert(H.clock()<landingUntil,'Final native landing not confirmed');H.wait()
   end
   assert((H.root().Position-(path.Destination or target)).Magnitude<=7,'Walking destination not reached')
  end
  local ok,why=pcall(run)
  desired=nil
  if glide and current()then local g=glide;glide=nil;local closed,err=pcall(g.finish);if not closed then report.CleanupError=tostring(err);if ok then ok=false;why=err end end end
  if current()then H.humanoid():Move(Vector3.zero,false)end
  release()
  if not ok then report.State='blocked';report.Failure=tostring(why);error(why,0)end
  report.State='arrived';report.Arrived=true
 end
end
