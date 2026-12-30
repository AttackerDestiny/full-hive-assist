return function(P)
    local n=0
    for _,case in ipairs({{1,1},{24,1},{25,10},{26,10},{30,10},{31,20},{33,20},{34,20}})do
        local bees,minimum=case[1],case[2]
        assert(P.ownedJellyMinimum(bees)==minimum,"Occupied-bee threshold")
        assert(not P.ownedJellyReady(minimum-1,minimum,false),"Insufficient stock cannot start a batch")
        assert(P.ownedJellyReady(minimum,minimum,false),"Required stock admits a batch")
        assert(P.ownedJellyReady(1,minimum,true),"An admitted batch drains its last jelly")
        assert(not P.ownedJellyReady(0,minimum,true),"Exhaustion ends a batch")
        n+=5
    end
    for _,bees in ipairs({35,36,44,50})do assert(P.ownedJellyMinimum(bees)==nil,"Owned-only ends at 35 occupied bees");n+=1 end
    for _,bees in ipairs({0,-1,24.5,51})do assert(P.ownedJellyMinimum(bees)==nil,"Invalid count fails closed");n+=1 end
    assert(not P.ownedJellyReady(20,nil,false),"Unknown admission fails closed");n+=1
    local cells={};for i=1,32 do cells[i]={}end
    assert(P.singleJelly(cells),"Existing starter planner remains active below 33")
    cells[33]={};assert(not P.singleJelly(cells),"New admission thresholds do not change the existing bee planner")
    return{passed=n+2}
end
