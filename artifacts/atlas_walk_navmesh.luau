-- Native navigation fallback for destinations omitted by the Atlas waypoint graph.
return function(H)
    return function(from,to)
        local h=H.humanoid()
        local height=h.UseJumpPower and h.JumpPower*h.JumpPower/(2*H.gravity())or h.JumpHeight
        if type(height)~="number"or height<=0 then return nil end
        local path=H.create({AgentRadius=1.5,AgentHeight=5,AgentCanJump=true,
            AgentJumpHeight=height,AgentCanClimb=false,WaypointSpacing=5})
        local ok=pcall(function()path:ComputeAsync(from,to+Vector3.new(0,3,0))end)
        if not ok or path.Status~=Enum.PathStatus.Success then return nil end
        local waypoints=path:GetWaypoints()
        if #waypoints==0 or #waypoints>400 then return nil end
        local standingTarget=to+Vector3.new(0,3,0)
        local result={Navmesh=true,Destination=standingTarget}
        local previous=from
        local previousFloor=from-Vector3.new(0,3,0)
        for index,w in ipairs(waypoints)do
            if w.Action==Enum.PathWaypointAction.Jump and w.Position.Y-previousFloor.Y>height+2 then return nil end
            -- Roblox navigation returns points on the floor, whereas the follower
            -- validates the standing Humanoid root, including after a jump.
            local standing=w.Position+Vector3.new(0,3,0)
            H.gate(previous,standing)
            result[#result+1]={Position=standing,Label=w.Action==Enum.PathWaypointAction.Jump and "Jump"or "",
                NavmeshId=index}
            previous=standing;previousFloor=w.Position
        end
        H.gate(previous,standingTarget)
        result[#result+1]={Position=standingTarget,Label=""}
        return result
    end
end
