return function(create)
    local function model(humanoid)
        return{IsA=function(_,kind)return kind=="Model"end,FindFirstChildOfClass=function()return humanoid end}
    end
    local obstacle,character=model(nil),model({})
    local world={FindFirstChild=function()end,GetChildren=function()return{obstacle,character}end,
        Raycast=function(_,origin,delta,params)
            assert(not table.find(params.FilterDescendantsInstances,character),"Player characters are not static route geometry")
            if delta.Y< -5 then return{Position=origin+Vector3.new(0,-4,0),Normal={Y=1}}end
            if table.find(params.FilterDescendantsInstances,obstacle)then return{Instance=obstacle}end
        end}
    assert(not create(world)(Vector3.new(0,3,0),Vector3.new(20,3,0)),"Nested unnamed model walls block gliding and smoothing")
    world.GetChildren=function()return{character}end
    assert(create(world)(Vector3.new(0,3,0),Vector3.new(20,3,0)),"A player character does not become a static wall")
    local rays=0
    world.Raycast=function()rays+=1 end
    local from,to=Vector3.new(-118,170,146),Vector3.new(103,80,285)
    assert(create(world)(from,to,true)and rays==5,"Native flight uses five body-clearance rays without fabricated floor support")
    assert(not create(world)(from,to),"Ordinary walking cannot use the airborne corridor mode implicitly")
    world.Raycast=function(_,origin)if origin.Y<169 then return{Instance=obstacle}end end
    assert(not create(world)(from,to,true),"Clear centerline cannot hide a foot-level flight obstruction")
    return{passed=6}
end
