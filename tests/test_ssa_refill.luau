return function(P)
    local passed=0
    for _,slots in ipairs({35,43,44,45,46,47,50})do
        local amount,budget=P.refillFor(slots,true,true,true)
        assert(amount==10000 and budget==10000,"SSA Mythic acquisition always uses the 10000 refill")
        passed+=1
    end
    assert(P.refillFor(44,false,false,false)==P.refill(44),"Ordinary refill is unchanged")
    assert(P.refillFor(44,true,false,false)==100,"Ordinary collector recovery is unchanged")
    return{passed=passed+2}
end
