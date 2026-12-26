return function(factory)
    local env=getfenv(factory);local old=env.workspace
    local map,gates,toys,booth={},{},{},{};local toyWall=false;local boothWall=false;local wall=false;local floor=false;local cliff=true
    env.workspace={Map=map,Decorations={},Gates=gates,FindFirstChild=function(_,name)if name=="Toys"then return toys elseif name=="RoboBearBooth"then return booth end end,
        Raycast=function(_,p,d,params)
            if params.FilterDescendantsInstances[1]~=map then return end
            if d.Y==-12 and d.X==0 and d.Z==0 then return{Position=p+Vector3.new(0,-4,0),Normal={Y=1}}end
            if (toyWall and table.find(params.FilterDescendantsInstances,toys)or boothWall and table.find(params.FilterDescendantsInstances,booth))and p.X==0 and d.X==0 and d.Z>0 then
                return {Normal={Y=0},Instance={Parent=true,CanCollide=true}}
            end
            if cliff and d.Y>10 and math.abs(d.Z)<10 then return {Normal={Y=0},Instance={Parent=true,CanCollide=true}}end
            if floor and p.Y+d.Y<=0 then return {Normal={Y=1},Instance={Parent=true,CanCollide=true}}end
            if wall and p.X==0 and p.Z==0 and d.X==0 and d.Z>0 then
                return {Normal={Y=0},Instance={Parent=true,CanCollide=true}}
            end
        end}
    local ok,result=pcall(function()
        local cfg={vars={cannon=false,jumpshortcuts=false}}
        local edges={{{}}, {}, {}, {}, {}}
        edges[1]={[2]={label=""},[3]={label=""}}
        edges[2]={[5]={label=""}};edges[3]={[4]={label=""}};edges[4]={[5]={label=""}}
        local n={Vector3.zero,Vector3.new(0,16,5),Vector3.new(20,0,0),Vector3.new(20,16,40),Vector3.new(0,16,40)}
        local p=assert(factory(n,edges,cfg)(Vector3.new(0,3,0),n[5],false))
        for _,w in ipairs(p)do assert(w.ToId~=2,"A blank label cannot climb the 16-stud platform wall")end
        n={Vector3.zero,Vector3.new(0,0,10),Vector3.new(20,0,0),Vector3.new(20,0,20),Vector3.new(0,0,20)}
        cliff=false;wall=true
        p=assert(factory(n,edges,cfg)(Vector3.new(0,3,0),n[5],false))
        for _,w in ipairs(p)do assert(w.ToId~=2,"Walking graph routes around a vertical collision")end
        wall=false;floor=true
        p=assert(factory(n,edges,cfg)(Vector3.new(0,3,0),n[5],false))
        assert(p[1].StartId==1,"Start visibility ends at standing height rather than below the floor")
        floor=false;toyWall=true
        p=assert(factory(n,edges,cfg)(Vector3.new(0,3,0),n[5],false))
        for _,w in ipairs(p)do assert(w.ToId~=2,"Collidable Toy dispenser cannot be omitted from graph geometry")end
        toyWall=false;boothWall=true
        p=assert(factory(n,edges,cfg)(Vector3.new(0,3,0),n[5],false))
        for _,w in ipairs(p)do assert(w.ToId~=2,"Robo Bear booth must participate in walking collision checks")end
        boothWall=false
        n={Vector3.new(0,0,0),Vector3.new(10,0,0),Vector3.new(11,0,0)}
        p=assert(factory(n,{{[2]={label=""}},{},{}},cfg)(Vector3.new(0,3,0),n[3],false))
        assert((p.Destination-Vector3.new(11,3,0)).Magnitude<.001,"A disconnected nearest destination node does not discard a reachable standing approach")
        env.workspace.Raycast=function(_,origin,direction)
            if direction.Y< -10 and direction.X==0 and direction.Z==0 then
                return {Position=Vector3.new(origin.X,origin.Y>70 and 74 or 55,origin.Z),Normal={Y=1},Instance={Parent=true,CanCollide=true}}
            end
        end
        n={Vector3.new(0,54,0),Vector3.new(10,54,0),Vector3.new(11,54,0)}
        p=assert(factory(n,{{[2]={label=""}},{[3]={label=""}},{}},cfg)(Vector3.new(0,57,0),n[3],false))
        assert(p.Destination.Y==58,"A shop interaction volume projects to the interior floor, never the roof above it")
                local oldCast=env.workspace.Raycast
        env.workspace.Raycast=function(_,origin,direction,params)
            if direction.Y==-12 then return nil end
            return oldCast(env.workspace,origin,direction,params)
        end
        assert(not factory(n,{{[2]={label=""}},{[3]={label=""}},{}},cfg)(Vector3.new(0,57,0),n[3],false),"A visible attachment cannot walk across unsupported air")
        return {passed=8}
    end)
    env.workspace=old;assert(ok,result);return result
end
