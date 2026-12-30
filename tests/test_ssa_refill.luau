return function(P)
    local passed=0
    for _,slots in ipairs({35,43,44,45,46,47,50})do
        local amount,budget=P.refillFor(slots,true,true,true)
        assert(amount==10000 and budget==10000,"SSA Mythic acquisition always uses the 10000 refill")
        passed+=1
    end
    assert(P.refillFor(44,false,false,false)==P.refill(44),"Ordinary refill is unchanged")
    assert(P.refillFor(44,true,false,false)==100,"Ordinary collector recovery is unchanged")
    assert(P.refillFor(44,false,false,"acquire")==10000,"SSA acquisition uses 10000")
    assert(P.refillFor(44,false,false,"restore")==10000,"SSA borrowed-slot restoration retains 10000")
    return{passed=passed+4}
end
