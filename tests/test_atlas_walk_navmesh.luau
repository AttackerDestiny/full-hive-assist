return function(create)
    local passed=0
    local function check(v,m)assert(v,m);passed+=1 end
    local function trial(kind)
        local gates=0;local opts
        local h={UseJumpPower=true,JumpPower=55,JumpHeight=7}
        local finder=create({humanoid=function()return h end,gravity=function()return 192.5 end,
            gate=function()gates+=1;if kind=="locked"then error("locked",0)end end,
            create=function(options)
                opts=options
                return {Status=kind=="missing"and"none"or Enum.PathStatus.Success,
                    ComputeAsync=function()if kind=="error"then error("failure")end end,
                    GetWaypoints=function()
                        if kind=="empty"then return {}end
                        if kind=="huge"then return table.create(401,{Position=Vector3.zero})end
                        return {{Position=Vector3.zero,Action="walk"},{Position=Vector3.new(3,kind=="high"and 30 or 3,0),Action=Enum.PathWaypointAction.Jump}}
                    end}
            end})
        local ok,path=pcall(finder,Vector3.zero,Vector3.new(4,3,0))
        return ok,path,gates,opts
    end
    local ok,path,n,opts=trial("success")
    check(ok and path.Navmesh and #path==3 and path[2].Label=="Jump","Ordinary native jump waypoints are retained")
    check(n==3,"Every navigation segment including final approach is access checked")
    check(opts.AgentJumpHeight>7 and opts.AgentJumpHeight<8 and opts.AgentCanJump,"Navigation respects actual jump power/gravity")
    check(path[2].Position.Y==6 and path.Destination.Y==6,"Navigation floor points resolve to standing root height for grounded jump proof")
    check(select(2,trial("missing"))==nil,"NoPath is not movement success")
    check(select(2,trial("error"))==nil,"Navigation calculation errors fail closed")
    check(select(2,trial("empty"))==nil,"Empty navigation path is rejected")
    check(select(2,trial("huge"))==nil,"Unbounded navigation path is rejected")
    check(select(2,trial("high"))==nil,"Impossible jump exceeds actual capability")
    check(not trial("locked"),"Gate failure cannot dispatch movement")
    return {passed=passed}
end
