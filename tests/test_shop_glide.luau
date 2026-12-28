return function(factory,createPath,data)
    local env=getfenv(createPath)
    local old,freefall=env.workspace,Enum.HumanoidStateType.Freefall
    Enum.HumanoidStateType.Freefall="fall"
    local count=0
    local function check(ok,msg)assert(ok,msg);count+=1 end
    local function run()
        local all,raw=data()
        local nodes,links={},{}
        for id=3402,3409 do
            nodes[id]=all[id];links[id]={}
            for k,e in pairs(raw[id])do if k>=3402 and k<=3409 then links[id][k]=e end end
        end
        local missing,blocked,unequipped=false,false,false
        local solid,other={CanCollide=true},{CanCollide=true}
        local wrongPlatform=false
        local gates={}
        local world={Map={},Decorations={},Gates=gates,Gravity=196.2,FindFirstChild=function()end,GetChildren=function()return{}end}
        function world:Raycast(p,d,params)
            if params.FilterDescendantsInstances[1]==gates or d.X~=0 or d.Z~=0 or d.Y>=0 then return end
            local y
            if math.abs(p.X+130)<4 then y=226
            elseif math.abs(p.X+340)<6 then
                if p.Z>=-269 and p.Z<=-244 then y=131
                elseif p.Z>=-307 and p.Z<=-290 and not(missing and p.X<-341)then y=130
                elseif p.Z>=-353 and p.Z<=-336 then
                    local z=-p.Z
                    local left=z<338 and -340-(z-336)*1.5 or z<342 and -343-(z-338)*.5
                        or z<349 and -345 or z<351 and -344 or -343+(z-351)
                    local right=z<342 and -329 or z<344 and -335 or z<346 and -338 or z<349 and -339 or -340
                    if p.X>=left and p.X<=right then y=130.3 end
                elseif p.Z<=-375 then y=129 end
            end
            if y and p.Y>=y and p.Y+d.Y<=y then return {Position=Vector3.new(p.X,y,p.Z),Normal={Y=1},
                Instance=wrongPlatform and p.Z < -296 and other or solid}end
        end
        env.workspace=world
        local now,opened,presses,jumps,ticks=0,false,0,0,0
        local root={Position=Vector3.new(-340,134,-265),CFrame={LookVector=Vector3.new(0,0,-1)},
            FindFirstChild=function(_,name)return name=="SteeringVelocity"and opened or nil end}
        local accessory={Name="Glider",IsA=function(_,kind)return kind=="Accessory"end}
        local character={FindFirstChild=function(_,name)
            return name=="Glider"and accessory or name=="HumanoidRootPart"and root or nil
        end,GetChildren=function()return {accessory,root}end}
        local h={Health=100,WalkSpeed=25,AutoRotate=true,FloorMaterial="ground",MoveTo=function()end,GetState=function()return "fall"end}
        local handlers,report={},{}
        local stuck=false
        local H={world=world,clock=function()return now end,check=function()end,gate=function()end,
            character=function()return character end,root=function()return root end,humanoid=function()return h end,
            diamondAvailable=function()return not blocked and not unequipped end,
            jump=function()assert(h.FloorMaterial=="ground");jumps+=1 end,
            glideInput=function()
                assert(h.FloorMaterial==Enum.Material.Air)
                presses+=1
                if not stuck or not opened then opened=not opened end
            end,
            wait=function()
                now+=.1;ticks+=1
                if ticks==1 then
                    h.FloorMaterial=Enum.Material.Air
                    root.Position=Vector3.new(-340,140,-268);root.AssemblyLinearVelocity=Vector3.new(0,25,-25)
                elseif ticks==2 then
                    assert(presses==(jumps-1)*2,"No glide before actual freefall")
                    root.Position=Vector3.new(-340,144,-273);root.AssemblyLinearVelocity=Vector3.new(0,-1,-25)
                elseif ticks==3 then
                    root.Position=Vector3.new(-340,141,-288);root.AssemblyLinearVelocity=Vector3.new(0,-10,-70)
                else
                    h.FloorMaterial="ground";root.Position=Vector3.new(-340,133,-298.1)
                end
            end}
        local D=factory(H,nodes,handlers,function()return report end)
        local cfg={vars={cannon=false,jumpshortcuts=false},shopGlide=D,diamondGoal=true}
        local path=createPath(nodes,links,cfg,nil,function()return{glider=not unequipped}end)
        local function forward()return path(nodes[3402],nodes[3409],false)end
        do
            local original=world.Raycast
            local obstruction,gate=false,true
            local roof={CanCollide=true}
            function world:Raycast(p,d,params)
                if params.FilterDescendantsInstances[1]==gates then return end
                if d.Z>300 and obstruction and p.X>85 then return {Instance=other}end
                if d.X~=0 or d.Z~=0 or d.Y>=0 then return end
                local y=p.Z>250 and 62.1 or 173
                if p.Y>=y and p.Y+d.Y<=y then
                    return {Position=Vector3.new(p.X,y,p.Z),Normal={Y=1},Instance=y==173 and solid or roof}
                end
            end
            local n,l={[3173]=all[3173],[2488]=all[2488]},{[3173]={},[2488]={}}
            local controls={}
            H.starAvailable=function()return gate end
            local glide=factory(H,n,controls,function()return report end)
            local cfg={vars={cannon=false,jumpshortcuts=false},shopGlide=glide,starGoal=true}
            local find=createPath(n,l,cfg,nil,function()return {glider=not unequipped}end)
            local function cross()return find(n[3173],n[2488],false)end
            local route=assert(cross(),"Star Hall route unavailable")
            check(route[1].Steps and route[2].Label=="StarHallGlide"and controls.StarHallGlide,"Grounded Mountain Top departure")
            cfg.starGoal=false;check(not cross(),"No glide to the roof on unrelated trips");cfg.starGoal=true
            unequipped=true;check(not cross(),"Glider required to leave Mountain Top");unequipped=false
            gate=false;check(not cross(),"Closed 25 Bee Gate prevents the trip")
            check(not pcall(controls.StarHallGlide,n[2488])and jumps==0,"Recheck access before takeoff");gate=true
            obstruction=true;check(not cross(),"Blocked side of Star Hall approach prevents departure")
            world.Raycast=original
        end
        do
            local initial=world.Raycast
            function world:Raycast(p,d,params)
                if params.FilterDescendantsInstances[1]==gates or d.X~=0 or d.Z~=0 or d.Y>=0 then return end
                local y=p.Z < -245 and 203.1 or p.Z < -234 and 190 or 181.1
                if p.Y>=y and p.Y+d.Y<=y then return {Position=Vector3.new(p.X,y,p.Z),Normal={Y=1},Instance=solid}end
            end
            local n,l={},{}
            for _,id in ipairs({3398,3400,3401})do n[id]=all[id];l[id]={}end
            l[3398][3400]=raw[3398][3400];l[3400][3401]=raw[3400][3401]
            local caps={jumpHeight=14.6,gravity=192.5,walkSpeed=26}
            local find=createPath(n,l,{vars={cannon=false,jumpshortcuts=true}},nil,function()return caps end)
            local rise=assert(find(n[3398],n[3401],false))
            check(rise[2].Steps and rise[2].Position.X==-30 and rise[3].Label=="Jump","Turn on ticket pad before jumping")
            check(rise[4].Steps and rise[4].Position.Z==-238 and rise[5].Label=="Jump","Second climb starts on the ledge")
            caps.jumpHeight=10
            check(not find(n[3398],n[3401],false),"No approach without height for the second jump")
            world.Raycast=initial
        end
        local route=assert(forward(),"Diamond route unavailable")
        local labels={}
        for i,w in ipairs(route)do
            if D.launch(w.Label)then
                table.insert(labels,w.Label)
                check(route[i-1].Steps,"Precise launch before "..w.Label)
            end
        end
        check(table.concat(labels,",")=="DiamondGlider,Diamond1,Diamond2,Diamond3","Directed island approach")
        check(route[#route-2].ToId==3408 and route[#route-2].Position.Z==-345.5 and route[#route-2].Position.X==-341.5 and nodes[3408].Z==-349,
            "Launch uses the supported island interior without changing native data")
        check(route[#route-3].ToId==3407 and route[#route-3].Position.Z==-338.5 and route[#route-3].Position.X==-341.5 and nodes[3407].X==-340,
            "Diamond2 lands on the surveyed interior")
        check(not links[3402][3403]and not links[3404][3405],"No changes to filtered source")
        cfg.diamondGoal=false
        check(not forward(),"No unrelated Diamond shortcut")
        local back=assert(path(nodes[3409],nodes[3403],false))
        labels={}
        for _,w in ipairs(back)do if D.launch(w.Label)then table.insert(labels,w.Label)end end
        check(table.concat(labels,",")=="Diamond4,Diamond5,Diamond6","Reverse island crossings")
        check(back[2].Label=="Diamond4"and back[2].Position.Z==-345.5,"Reverse landing uses the supported footprint")
        cfg.diamondGoal=true
        blocked=true;check(not forward(),"Closed gate cannot launch");blocked=false
        unequipped=true;check(not forward(),"Missing Glider blocks launch");unequipped=false
        missing=true;check(not forward(),"Missing side support blocks launch")
        check(not pcall(handlers.Diamond1,nodes[3405])and jumps==0,"Revalidate before native input");missing=false
        handlers.Diamond1(nodes[3405])
        check(report.DiamondFlight.Opened and report.DiamondFlight.CloseSent,"Observe native steering on an equipped Glider accessory")
        check(jumps==1 and presses==2 and report.DiamondFlight.Landed and not opened,"One jump and one open/close pair")
        check(report.DiamondFlight.LandingDistance>6 and report.DiamondFlight.PlatformConfirmed,"Landing deeper on the correct island succeeds")
        root.Position=Vector3.new(-340,134,-265);ticks=0;wrongPlatform=true
        check(not pcall(handlers.Diamond1,nodes[3405])and not report.DiamondFlight.Landed,"A different platform at identical height cannot confirm landing")
        wrongPlatform=false
        do
            local wait,move=H.wait,h.MoveTo
            local target,turns,frames=nil,0,0
            root.Position=Vector3.new(-340,133.1,-344.6)
            root.CFrame.LookVector=Vector3.new(-1,0,0)
            h.MoveTo=function(_,point)target=point end
            H.wait=function()
                now+=.2
                if report.DiamondFlight.Phase=="aligning"then
                    turns+=1
                    assert(turns<=2 and target.Z>=-348,"Alignment must stop short of the curved edge")
                    local d=target-root.Position
                    if turns==2 then assert(d.Magnitude>=6 and math.abs(d.X)<.5,"Allow a straight native heading run")end
                    root.CFrame.LookVector=d*(1/d.Magnitude)
                    root.Position=target
                    return
                end
                frames+=1
                if frames==1 then
                    h.FloorMaterial=Enum.Material.Air
                    root.Position=Vector3.new(-341,145,-356)
                    root.AssemblyLinearVelocity=Vector3.new(0,-1,-25)
                elseif frames==2 then
                    root.Position=Vector3.new(-340,138,-378)
                    root.AssemblyLinearVelocity=Vector3.new(0,-10,-50)
                else
                    root.Position=Vector3.new(-340,132,-380)
                    h.FloorMaterial="ground"
                end
            end
            handlers.Diamond3(nodes[3409])
            check(turns==2 and report.DiamondFlight.Landed and jumps==3 and presses==6,"Slow frame turn stays supported through one final flight")
            root.Position=Vector3.new(-341.6,133.3,-344.2)
            root.CFrame.LookVector=Vector3.new(0,0,1)
            local waits=0
            H.wait=function()
                now+=.1;waits+=1
                root.Position=target+Vector3.new(0,0,target.Z<-345 and .85 or 0)
            end
            local ok,why=pcall(handlers.Diamond3,nodes[3409])
            check(not ok and tostring(why):find("stopped short")and waits<=4 and jumps==3 and presses==6,
                "Unaligned native stop near the aim fails promptly without input")
            root.Position=Vector3.new(-340,133.27,-349.284)
            check(not pcall(handlers.Diamond3,nodes[3409])and jumps==3 and presses==6,"No jump from an unsupported side probe")
            H.wait=wait;h.MoveTo=move
            root.CFrame.LookVector=Vector3.new(0,0,-1)
        end
        root.Position=Vector3.new(-340,134,-265);ticks=0;stuck=true
        check(not pcall(handlers.Diamond1,nodes[3405])and presses==8 and not report.DiamondFlight.Landed,
            "Stuck model fails without repeated inputs")
    end
    local ok,err=pcall(run)
    env.workspace=old;Enum.HumanoidStateType.Freefall=freefall
    assert(ok,err)
    return{passed=count}
end
