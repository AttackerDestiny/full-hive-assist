-- Use the actual filtered Atlas data with isolated, measured floor heights.
return function(factory,data)
    local env=getfenv(factory)
    local old=env.workspace
    local nodes,links=data()
    local passed=0
    local function check(ok,msg)assert(ok,msg);passed+=1 end
    local function run()
        local stats={jumpHeight=10,gravity=196.2,walkSpeed=36}
        local gates={}
        for _,r in ipairs({{3084,3090,85,98.4,91.7},{3095,3098,98.4,112.3,104.1},
            {3102,3103,114,120},{3103,3104,120,127},{3117,3118,127,134.4}})do
            local a,b=r[1],r[2]
            local n={[a]=nodes[a],[b]=nodes[b]}
            local l={[a]={[b]=links[a][b]},[b]={[a]=links[b][a]}}
            local original=l[a][b]
            local locked,missing,narrow=false,false,false
            env.workspace={Gates=gates,Map={},Decorations={},FindFirstChild=function()end,
                Raycast=function(_,p,d,params)
                    if params.FilterDescendantsInstances[1]==gates then
                        if locked then return {}end
                        return
                    end
                    if d.X~=0 or d.Z~=0 or d.Y>=0 then return end
                    local function close(pt)return math.abs(p.X-pt.X)<2 and math.abs(p.Z-pt.Z)<2 end
                    local y=close(n[a])and r[3]or close(n[b])and r[4]or r[5]
                    if a==3117 then
                        if narrow and p.X==452.25 then return end
                        y=p.X<454 and r[3]or r[4]
                    end
                    if y and not(missing and y==(r[5]or r[4]))and p.Y>=y and p.Y+d.Y<=y then
                        return {Position=Vector3.new(p.X,y,p.Z),Normal={Y=1}}
                    end
                end}
            local cfg={vars={cannon=false,jumpshortcuts=false}}
            local find=factory(n,l,cfg,nil,function()return stats end)
            local function path()return find(n[a],n[b],false)end
            local route=assert(path(),"Missing stair from "..a)
            check(route[1].StartId==a and route[1].Steps,"Starting directly at a stair requires a precise on-foot launch")
            local count=0
            for _,w in ipairs(route)do
                if w.Label=="Jump"then count+=1 else assert(w.Label=="","Unexpected shortcut")end
            end
            check(count==(r[5]and 2 or 1),"One grounded jump per rise")
            check(l[a][b]==original and not cfg.vars.jumpshortcuts,"Supplied graph and shortcut setting unchanged")
            if a==3084 then
                local approach=Vector3.new(427,88,-276)
                local cast=env.workspace.Raycast
                env.workspace.Raycast=function(world,p,d,params)
                    if p.Z==-276 and p.X<445 and d.Y==-12 then
                        return {Position=Vector3.new(p.X,85,p.Z),Normal={Y=1}}
                    end
                    return cast(world,p,d,params)
                end
                local more={[1]=approach,[a]=n[a],[b]=n[b]}
                local edges={[1]={[a]={label=""}},[a]=l[a],[b]=l[b]}
                local entry=assert(factory(more,edges,cfg,nil,function()return stats end)(approach,n[b],false))
                check(entry[2].ToId==a and entry[2].Steps and entry[3].Label=="Jump","No glide into the first Dapper stair")
                env.workspace.Raycast=cast
            end
            stats.jumpHeight=4;check(not path(),"Insufficient vertical reach");stats.jumpHeight=10
            missing=true;check(not path(),"Missing support");missing=false
            locked=true;check(not path(),"Closed gate");locked=false
            stats.walkSpeed=1;check(not path(),"Insufficient horizontal reach");stats.walkSpeed=36
            if a==3117 then
                stats.walkSpeed=16
                local short=assert(path(),"Shorter surveyed jump is reachable")
                check(short[2].Steps and short[2].Position.X==451 and short[3].Label=="Jump"
                    and short[3].Position.X==456.5 and short[4].Steps,"Walk to launch, jump, then walk off")
                narrow=true;check(not path(),"Narrow takeoff is not admissible")
            end
        end
        -- Doorway floor and higher shop interior are distinct surfaces.
        env.workspace={Gates=gates,Map={},Decorations={},FindFirstChild=function()end,
            Raycast=function(_,p,d,params)
                if params.FilterDescendantsInstances[1]==gates or d.X~=0 or d.Z~=0 or d.Y>=0 then return end
                local y=p.X>526 and 137.34 or 134.86
                if p.Y>=y and p.Y+d.Y<=y then return {Position=Vector3.new(p.X,y,p.Z),Normal={Y=1}}end
            end}
        local n={[3121]=nodes[3121],[3123]=nodes[3123]}
        local l={[3121]={[3123]=links[3121][3123]},[3123]={[3121]=links[3123][3121]}}
        local center=Vector3.new(530,140.34,-316)
        local cfg={vars={cannon=false,jumpshortcuts=false},goalPart={Name="Terrain",Parent={Name="DapperPlanterShop"},
            Size=Vector3.new(22,10,16),CFrame={PointToObjectSpace=function(_,p)return p-center end}}}
        local route=assert(factory(n,l,cfg)(n[3121],center,false))
        check(#route==2 and route[2].ToId==3123,"Dapper region goal has no duplicate terminal point")
        check(route[1].Steps and route[2].Steps,"Approach and entrance exclude glide and glide lookahead")
        check(math.abs(route.Destination.Y-137.86)<.001 and (route[2].Position-route.Destination).Magnitude<.001,
            "Precise arrival uses the supported doorway height")
    end
    local ok,why=pcall(run)
    env.workspace=old
    assert(ok,why)
    return {passed=passed}
end
