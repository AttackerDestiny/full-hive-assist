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
        local result={Navmesh=true}
        local previous=from
        for index,w in ipairs(waypoints)do
            if w.Action==Enum.PathWaypointAction.Jump and w.Position.Y-previous.Y>height+2 then return nil end
            H.gate(previous,w.Position)
            result[#result+1]={Position=w.Position,Label=w.Action==Enum.PathWaypointAction.Jump and "Jump"or "",
                NavmeshId=index}
            previous=w.Position
        end
        H.gate(previous,to)
        result[#result+1]={Position=to,Label=""}
        return result
    end
end
