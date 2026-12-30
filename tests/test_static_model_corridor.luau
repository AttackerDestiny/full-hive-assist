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
    return{passed=3}
end
