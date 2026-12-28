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
        -- A shop floor can still require reaching the exact supported centre.
        -- Its last approach is on foot without altering distant waypoints.
        n[1]=Vector3.new(470,138,-324);l[1]={[3121]={label=""}}
        cfg.goalPart=nil;cfg.preciseGoal=true
        local find=factory(n,l,cfg)
        local direct=assert(find(n[1],center,false))
        check(#direct==4 and not direct[1].Steps and direct[2].Steps and direct[3].Steps and direct[4].Steps,
            "Distant route stays glide eligible while the shop approach stays on foot")
        check((direct.Destination-center).Magnitude<.001,"Precise approach does not grant region arrival")
        cfg.preciseGoal=false
        local normal=assert(find(n[1],center,false))
        check(not normal[2].Steps and not normal[3].Steps and not normal[4].Steps,"Other destinations retain normal glide")

        -- Retain the filtered links for each measured shop approach in
        -- isolation. No unrelated graph path can rescue a rejected crossing.
        local V=Vector3.new
        do
            -- The Campsite ledge is an ordinary ascent to the Gummy pad, even
            -- on a hive without the 35-bee area or advanced jump shortcuts.
            local map={}
            local missing=false
            env.workspace={Map=map,Decorations={},Gates=gates,FindFirstChild=function()end,
                Raycast=function(_,p,d,params)
                    if params.FilterDescendantsInstances[1]~=map or d.X~=0 or d.Z~=0 or d.Y>=0 then return end
                    local y=p.Z>524.5 and 63.4 or p.Z<495 and 70.1 or 69.3
                    if missing and math.abs(p.Z-522)<.1 then return end
                    if p.Y>=y and p.Y+d.Y<=y then return {Position=V(p.X,y,p.Z),Normal={Y=1}}end
                end}
            local n,l={},{}
            for i=2777,2779 do n[i]=nodes[i];l[i]=i<2779 and {[i+1]=links[i][i+1]}or{} end
            local cfg={vars={cannon=false,jumpshortcuts=false},preciseGoal=true}
            local cap={jumpHeight=10,walkSpeed=19,gravity=196.2}
            local find=factory(n,l,cfg,function()return{{Name="35 Bee Gate"}}end,function()return cap end)
            local pad=V(14.5,73.1,488.9)
            local path=assert(find(n[2777],pad,false))
            check(path[2].Steps and path[3].Label=="Jump"and path[3].HillLaunch==path[2].Position,"Grounded Campsite approach")
            check(path[#path].Steps and (path.Destination-pad).Magnitude<.01,"On-foot terminal point under Gummy Bee")
            missing=true;check(not find(n[2777],pad,false),"Missing Campsite landing cannot be crossed")
            missing=false;cap.jumpHeight=4;check(not find(n[2777],pad,false),"Insufficient jump height rejects Campsite")
        end
        local lip=true
        local function hill(x,z)
            if lip and x>=-302 and x<=-299 and z>=330 and z<=335 then return 15.4 end
            if x>-307 or z<336 then return 14.1 end
            if x>-319 then return math.min(29.5,28.7+.1*(z-336))end
            if x>-328 then return 29.9 end
            if x>-336 then return 42.7 end
            return 47
        end
        local function crossing(a,b,shop,surface,expected)
            local points={[a]=nodes[a],[b]=nodes[b]}
            local edges={[a]={[b]=links[a][b]},[b]={[a]=links[b][a]}}
            local oldEdge=edges[a][b]
            local capability={jumpHeight=18,walkSpeed=30,gravity=192.5}
            local cfg35={goalPart={Name=shop},vars={cannon=false,jumpshortcuts=false}}
            local closed,missing={},nil
            local map={}
            env.workspace={Gates=gates,Map=map,Decorations={},FindFirstChild=function()end,
                Raycast=function(_,p,d,params)
                    if params.FilterDescendantsInstances[1]~=map then return end
                    if d.X~=0 or d.Z~=0 then
                        -- The Petal seam blocks a direct walk attachment.
                        if a==2091 and (p.X+471.3)*(p.X+d.X+471.3)<0 then
                            return {Normal={Y=0},Position=p+d*.5}
                        end
                        return
                    end
                    if missing and math.abs(p.X-missing.X)<.1 and math.abs(p.Z-missing.Z)<.1 then return end
                    local y=surface(p.X,p.Z)
                    if d.Y<0 and p.Y>=y and p.Y+d.Y<=y then return {Position=V(p.X,y,p.Z),Normal={Y=1}}end
                end}
            local search=factory(points,edges,cfg35,function()return closed end,function()return capability end)
            local function plan()return search(points[a],points[b],false)end
            local route=assert(plan(),"Missing supported shop approach from "..a)
            local jumps={}
            for i,w in ipairs(route)do
                if w.Label=="Jump"or w.Label=="Jump1"then
                    table.insert(jumps,{route[i-1].Position,w.Position})
                else assert(w.Label=="","Unexpected shortcut from "..a)end
            end
            check(#jumps==#expected,"One grounded jump per measured rise from "..a)
            for i,leg in ipairs(expected)do
                check((jumps[i][1]-leg[1]).Magnitude<.6 and (jumps[i][2]-leg[2]).Magnitude<.6,
                    "Supported launch and landing from "..a.." rise "..i)
                missing=leg[2]
                check(not plan(),"Missing landing surface from "..a.." rise "..i)
                missing=leg[1]+V(1.25,0,0)
                check(not plan(),"Incomplete takeoff footprint from "..a.." rise "..i)
                missing=leg[2]+V(-1.25,0,0)
                check(not plan(),"Incomplete landing footprint from "..a.." rise "..i)
                missing=nil
            end
            check(edges[a][b]==oldEdge and cfg35.vars.jumpshortcuts==false,"Preserve native edge and disabled shortcuts")
            if a==3461 then
                capability.jumpHeight=75*75/(2*192.5)
                local low=assert(plan())
                check(low[3].HillLaunch==low[2].Position and low[2].Steps,"Power 75 jump requires the surveyed launch")
                capability.walkSpeed=20
                check(not plan(),"Horizontal reach must span the entire rise")
                capability.walkSpeed=30;lip=false
                check(not plan(),"Ground below the launch lip is too low")
                lip=true
            end
            capability.jumpHeight=1
            check(not plan(),"Reject insufficient jump height from "..a)
            capability.jumpHeight=18;capability.walkSpeed=1
            check(not plan(),"Reject insufficient horizontal reach from "..a)
            capability.walkSpeed=30
            closed={{Name="35 Bee Gate"}}
            check(not plan(),"Closed 35 Bee Gate blocks shop crossing from "..a)
            if a==3464 then
                closed={{Name="Coconut Gate"}}
                check(not plan(),"Coconut approach requires open Coconut Gate")
            end
        end
        crossing(2091,2085,"PetalShopFloor",function(x)return x>-471.3 and 47 or 48.5 end,
            {{V(-466,50,397),V(-477,51.5,397)}})
        crossing(3464,2144,"ShopFloor",function(_,z)return z<411 and 47 or z<424 and 56.6 or 68.5 end,
            {{V(-434,50,407),V(-432,59.6,416)},{V(-432,59.6,416),V(-432,71.5,426)}})
        crossing(3461,3462,"PetalShopFloor",hill,{{V(-301,18.4,333),V(-310,31.9,338)}})
        crossing(3462,2059,"PetalShopFloor",hill,
            {{V(-324,32.9,349),V(-332,45.7,351)},{V(-332,45.7,351),V(-340,50,359)}})
        do
            local from=V(353.066,86.6323,-161.319)
            local map,decorations={},{}
            local stump={Name="Stump",Parent={Name="Stump",Parent=decorations}}
            local ground={Name="Level3Ground"}
            local blocked,missing=false,false
            env.workspace={Gates=gates,Map=map,Decorations=decorations,FindFirstChild=function()end,
                Raycast=function(_,p,d,filter)
                    if filter.FilterDescendantsInstances[1]~=map then return end
                    if d.X~=0 or d.Z~=0 then
                        if blocked and p.X>353.25 then return {Normal=V(1,0,0)}end
                        return
                    end
                    if p.X>352 then return {Instance=stump,Normal=V(-.8,.5,.2),Position=V(p.X,83.9,p.Z)}end
                    if missing and p.X==339.25 then return end
                    if p.X<342 and p.Y+d.Y<=65 then return {Instance=ground,Normal=V(0,1,0),Position=V(p.X,65,p.Z)}end
                end}
            local search=factory({[3002]=nodes[3002]},{[3002]={}},{vars={cannon=false,jumpshortcuts=false}})
            local function plan(rejected)return search(from,nodes[3002],false,nil,nil,rejected)end
            local route=assert(plan())
            check(route[1].StartId==3002 and route[1].Label=="Drop"and route[1].Position.Y==68,"Directed west Stump descent")
            check(not plan({Starts={[3002]=true},Edges={}}),"Rejected downhill start remains rejected")
            blocked=true;check(not plan(),"Stump requires body clearance");blocked=false
            missing=true;check(not plan(),"Stump requires solid landing footprint");missing=false
            stump.Name="Other";check(not plan(),"Only the surveyed Stump rim permits this descent")
        end
        do
            local proNodes,proLinks={},{}
            for _,id in ipairs({3421,1782,1781,2990})do proNodes[id]=nodes[id];proLinks[id]={}end
            for id,list in pairs(proLinks)do
                for k,edge in pairs(links[id])do if proNodes[k]then list[k]=edge end end
            end
            local map,missing={},false
            env.workspace={Gates=gates,Map=map,Decorations={},FindFirstChild=function()end,
                Raycast=function(_,p,d,filter)
                    if filter.FilterDescendantsInstances[1]~=map or d.X~=0 or d.Z~=0 or d.Y>=0 then return end
                    if missing and p.X==170.25 and p.Z==-126 then return end
                    local y=p.Y>155 and 157 or 65.096
                    if p.Y>=y and p.Y+d.Y<=y then return {Position=V(p.X,y,p.Z),Normal={Y=1}}end
                end}
            local pro={vars={cannon=false,jumpshortcuts=false},preciseGoal=true,goalPart={
                Name="Terrain",Parent={Name="ProShop"},Size=V(10,8,12),
                CFrame={PointToObjectSpace=function(_,point)return point-nodes[2990]end}}}
            local search=factory(proNodes,proLinks,pro)
            local function path()return search(nodes[3421],nodes[2990],false)end
            local route=assert(path(),"Pro Shop approach from upper platform")
            check(route[1].Steps and route[2].Label=="Drop"and route[2].ToId==1782 and route[3].ToId==1781,
                "Require grounded descent before turning to the Pro Shop entrance")
            check(math.abs(route[2].Position.Y-68.096)<.01,"Pro Shop descent uses the measured ground")
            missing=true;check(not path(),"Cached descent still needs current landing support")
            missing=false;pro.goalPart=nil
            check(path()[2].Label==""and proLinks[3421][1782].label=="","No Pro Shop drop override outside this trip")
        end
        do
            local pts={[3180]=nodes[3180],[3182]=nodes[3182]}
            local edges={[3180]={[3182]=links[3180][3182]},[3182]={[3180]=links[3182][3180]}}
            local map,blocked,missing,ceiling={},false,false,false
            env.workspace={Gates=gates,Map=map,Decorations={},FindFirstChild=function()end,
                Raycast=function(_,p,d,filter)
                    if filter.FilterDescendantsInstances[1]~=map then
                        if blocked and p.X==-83.5 and p.Z==-122 then return {}end
                        return
                    end
                    if d.X~=0 or d.Z~=0 then return end
                    if d.Y>0 then
                        if ceiling and p.X==-83.5 and p.Z==-123.25 then return {}end
                        return
                    end
                    if missing and p.X==-82.25 then return end
                    local y=p.X<=-90 and 124.1 or 115
                    if p.Y>=y and p.Y+d.Y<=y then return {Position=V(p.X,y,p.Z),Normal={Y=1}}end
                end}
            local caps={jumpHeight=75^2/(2*192.5),gravity=192.5,walkSpeed=29}
            local cfg={vars={cannon=false,jumpshortcuts=true}}
            local search=factory(pts,edges,cfg,nil,function()return caps end)
            local function path()return search(pts[3180],pts[3182],false)end
            local route=assert(path())
            check(route[1].Steps and route[2].Steps and (route[2].Position-V(-83.5,118,-122)).Magnitude<.01,
                "Leave room to rise before the ThirdFloor wall")
            check(route[3].Label=="Jump1"and route[3].HillLaunch==route[2].Position
                and (route[3].Position-V(-97,127.1,-122)).Magnitude<.01,"Hold the measured launch until native jump")
            missing=true;check(not path(),"Missing ThirdFloor launch footprint");missing=false
            ceiling=true;check(not path(),"ThirdFloor overhead obstruction");ceiling=false
            blocked=true;check(not path(),"Gate blocks new launch");blocked=false
            caps.walkSpeed=19;check(not path(),"ThirdFloor needs full horizontal reach");caps.walkSpeed=29
            caps.jumpHeight=8;check(not path(),"ThirdFloor needs vertical reach");caps.jumpHeight=15
            cfg.vars.jumpshortcuts=false;check(not path(),"ThirdFloor jump still requires enabled shortcuts")
        end
        do
            local from=V(-66.492,125.705,-182.774)
            local map,missing,blocked,wall={},false,false,false
            local floor={Name="ThirdFloor"}
            local raised={Name="Part",Position=V(-57.2,110,-144.5),Size=V(36.2,25.2,108.3)}
            env.workspace={Gates=gates,Map=map,Decorations={},FindFirstChild=function()end,GetChildren=function()return{}end,
                Raycast=function(_,p,d,filter)
                    if filter.FilterDescendantsInstances[1]~=map then
                        if blocked and p.X==-72.75 and d.X<0 then return {}end
                        return
                    end
                    if d.X~=0 or d.Z~=0 then
                        if wall and p.X==-72.75 and p.Z==-184.25 then return {}end
                        return
                    end
                    if missing and p.X==-85.25 and p.Z==-183 then return end
                    local y=p.X>=-75.3 and 122.6 or 115
                    if p.Y>=y and p.Y+d.Y<=y then
                        return {Position=V(p.X,y,p.Z),Normal=V(0,1,0),Instance=p.X>=-75.3 and raised or floor}
                    end
                end}
            raised.Parent=env.workspace
            local search=factory({[3167]=nodes[3167]},{[3167]={}},{vars={cannon=false,jumpshortcuts=false}})
            local function path(rejected)return search(from,nodes[3167],false,nil,nil,rejected)end
            local route=assert(path())
            check(route[1].Steps and route[1].StartId==3167 and route[1].Position.X==-72.75
                and route[2].Label=="Drop"and route[2].Position.X==-84 and route[3].Steps
                and route[3].Position.X==-95,"Raised west strip drops before joining ThirdFloor")
            check(not path({Starts={[3167]=true},Edges={}}),"West exit respects rejected start")
            missing=true;check(not path(),"West drop needs a full landing footprint");missing=false
            blocked=true;check(not path(),"West drop respects closed gates");blocked=false
            wall=true;check(not path(),"West drop checks lateral body clearance");wall=false
            raised.Position=raised.Position+V(1,0,0);check(not path(),"Unrelated raised part cannot supply a drop")
        end
        for _,a in ipairs({2528,2537})do
            local pts={[a]=nodes[a],[3292]=nodes[3292]}
            local edges={[a]={[3292]=links[a][3292]},[3292]={[a]=links[3292][a]}}
            local map,missing,blocked={},false,false
            env.workspace={Gates=gates,Map=map,Decorations={},FindFirstChild=function()end,
                Raycast=function(_,p,d,filter)
                    if filter.FilterDescendantsInstances[1]~=map then
                        if blocked and p.X==-184 and p.Z==40 then return {}end
                        return
                    end
                    if d.X~=0 or d.Z~=0 or d.Y>=0 then return end
                    if missing and p.X==-182.75 and p.Z==40 then return end
                    local y=p.Z<48.5 and 17 or 24.4
                    if p.Y>=y and p.Y+d.Y<=y then return {Position=V(p.X,y,p.Z),Normal={Y=1}}end
                end}
            local guild={vars={cannon=false,jumpshortcuts=true},goalPart={Name="Floor",Parent={Name="Walls"},
                Size=V(6,6,6),CFrame={PointToObjectSpace=function(_,point)return point-pts[3292]end}}}
            local caps={jumpHeight=18,gravity=192.5,walkSpeed=26}
            local search=factory(pts,edges,guild,nil,function()return caps end)
            local function path()return search(pts[a],pts[3292],false)end
            local route=assert(path(),"Guild wedge route from "..a)
            check(route[1].Steps and route[2].Steps and (route[2].Position-V(-184,20,40)).Magnitude<.01,
                "Precise grounded approach before Guild jump")
            check(route[3].Label=="Jump"and (route[3].Position-V(-184,27.4,53)).Magnitude<.01,
                "Jump straight onto the supported Guild wedge")
            guild.goalPart=nil
            local transit=assert(path())
            check(transit[3].HillLaunch==transit[2].Position and transit[2].Steps and transit[2].Position.X==-184,
                "Through traffic holds the same grounded Guild launch")
            missing=true;check(not path(),"Narrow Guild takeoff rejected");missing=false
            blocked=true;check(not path(),"Closed gate across the adjusted approach blocks Guild jump");blocked=false
            caps.jumpHeight=6;check(not path(),"Low jump cannot reach the Guild wedge")
        end
    end
    local ok,why=pcall(run)
    env.workspace=old
    assert(ok,why)
    return {passed=passed}
end
