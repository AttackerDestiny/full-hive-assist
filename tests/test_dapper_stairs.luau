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
            local count=0
            for _,w in ipairs(route)do
                if w.Label=="Jump"then count+=1 else assert(w.Label=="","Unexpected shortcut")end
            end
            check(count==(r[5]and 2 or 1),"One grounded jump per rise")
            check(l[a][b]==original and not cfg.vars.jumpshortcuts,"Supplied graph and shortcut setting unchanged")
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
    end
    local ok,why=pcall(run)
    env.workspace=old
    assert(ok,why)
    return {passed=passed}
end
