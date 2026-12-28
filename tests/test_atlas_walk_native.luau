return function(create)
    local passed=0
    local function check(v,m)assert(v,m);passed+=1 end
    local function trial(kind)
        local t=0;local pos=Vector3.zero;local calls=0;local searches=0
        local goal=Vector3.new(10,0,0);local character={};local report={}
        local h={Health=100,WalkSpeed=20,FloorMaterial="ground"}
        local moveAllowed=kind~="stuck"and kind~="replan"and kind~="jitter"
        function h:Move()end
        function h:MoveTo(p)if moveAllowed then pos=kind=="native-stop"and p-Vector3.new(4.7,0,0)or p end end
        local walker=create({cfg={vars={cannon=true}},
            begin=function()end,report=function()return report end,
            root=function()return {Position=pos}end,humanoid=function()return h end,
            character=function()return character end,clock=function()return t end,
            wait=function()t+=0.5;if kind=="jitter"then pos=Vector3.new(t%1==0 and -0.6 or 0.6,0,0)end end,
            check=function()if kind=="cancel"then error("return",0)end end,
            gate=function()if kind=="locked"then error("locked",0)end end,
            handlers={["Glue Dispenser"]=function()calls+=1;error("return",0)end},
            jump=function()end,call=function(f,p)return f(p)end,
            find=function(_,_,cannon,_,_,rejected)
                check(cannon==true,"Native cannon setting reaches planner unchanged")
                searches+=1
                if kind=="missing"then return nil end
                if kind=="replan"and rejected.Edges[1]and rejected.Edges[1][2]then moveAllowed=true end
                return {{Position=goal,Label=kind=="gummy"and"Glue Dispenser"or"",FromId=1,ToId=2}}
            end})
        local ok,why=pcall(walker,goal,"Sunflower Field")
        return ok,why,report,searches,calls,t
    end
    local ok,_,r=trial("success");check(ok and r.State=="arrived","Native walker proves arrival")
    check(trial("native-stop"),"Atlas original five-stud tolerance accepts native MoveTo stop at 4.7 studs")
    local replanned,_,rr,count=trial("replan");check(not replanned and count==1,"Original Atlas follower does not add alternate-route retries")
    local stuck,_,_,attempts,time=trial("stuck");check(not stuck and attempts==1,"One blocked original route stops")
    check(not trial("missing"),"Missing graph route never reports arrival")
    check(not trial("locked"),"Access failure aborts before walking")
    check(not trial("cancel"),"Atlas stop aborts walking")
    local gummy,_,_,n,dispatches=trial("gummy");check(not gummy and n==1 and dispatches==1,"Gumdrop handler is never retried")
    local jitter,_,_,tries,_,elapsed=trial("jitter");check(not jitter and tries==1 and elapsed<30,"Jitter cannot reset no-progress timer")
    do
        local t=0;local position=Vector3.zero;local nextCommandAt
        local corner=Vector3.new(10,0,0);local goal=Vector3.new(10,0,10);local character={};local h={Health=100,WalkSpeed=20,FloorMaterial="ground"}
        function h:Move()end
        function h:MoveTo(target)
            if target==corner then position=Vector3.new(5.3,0,0)else nextCommandAt=position;position=target end
        end
        local walker=create({cfg={vars={}},begin=function()end,report=function()return{}end,
            root=function()return{Position=position}end,humanoid=function()return h end,character=function()return character end,
            clock=function()return t end,wait=function()t+=.1;position=corner end,check=function()end,gate=function()end,
            clear=function(from,to)return to~=goal or from==corner end,
            find=function()return{{Position=corner,Label=""},{Position=goal,Label=""}}end})
        walker(goal);check(nextCommandAt==corner,"An obstructed corner cannot advance at the old five-stud tolerance")
    end
    do
        local t=0;local position=Vector3.zero;local moves=0;local character={};local report={};local goal=Vector3.new(20,0,0)
        local h={Health=100,WalkSpeed=20,FloorMaterial="ground"};function h:Move()end
        function h:MoveTo(target)moves+=1;if moves>=2 then position=target end end
        local walker=create({cfg={vars={}},begin=function()end,report=function()return report end,
            root=function()return{Position=position}end,humanoid=function()return h end,character=function()return character end,
            clock=function()return t end,wait=function()t+=20 end,check=function()end,gate=function()end,
            find=function()return{{Position=goal,Label=""}}end})
        walker(goal);check(report.Arrived and report.SchedulerPauseSeconds==20,"A suspended client resumes its original MoveTo instead of inventing a blocked route")
    end
    local function hill(offset)
        local launch,goal=Vector3.new(-301,18.4,333),Vector3.new(-310,31.9,338)
        local character,h={},{Health=100,WalkSpeed=26,FloorMaterial="ground"}
        local now,pos,aimed,jumps=0,launch+Vector3.new(0,offset,0),nil,0
        function h:Move()end
        function h:MoveTo(target)if target==goal and not aimed then aimed=now end end
        local walk=create({cfg={vars={}},begin=function()end,report=function()return{}end,
            root=function()return{Position=pos}end,humanoid=function()return h end,character=function()return character end,
            clock=function()return now end,wait=function()
                now+=.05
                if jumps>0 then pos=goal;h.FloorMaterial="ground"end
            end,check=function()end,gate=function()end,
            jump=function()assert(aimed==now and now>=.15);jumps+=1;h.FloorMaterial=Enum.Material.Air end,
            find=function()return{{Position=goal,Label="Jump",HillLaunch=launch}}end})
        local ok=pcall(walk,goal)
        return ok,jumps
    end
    local landed,issued=hill(0)
    check(landed and issued==1,"Settle at the raised lip before aiming for StrongHill")
    local low,rejected=hill(-1.3)
    check(not low and rejected==0,"Reject takeoff on the floor below the lip")
    return {passed=passed}
end
