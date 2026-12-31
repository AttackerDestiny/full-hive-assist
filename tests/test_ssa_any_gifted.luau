return function(runtime,P)
    for _,funded in ipairs({true,false})do for _,refill in ipairs({10000,40000})do
        assert(P.autoJellyObjective({mode="mythic",discoveryMythic="Fuzzy",discoveryLease={Phase="acquire",StarTreatFunded=funded}},refill)=="gifted",
            "Every SSA acquire lease uses gifted-only mode regardless of funding/refill")
    end end
    local body=assert(runtime:match('if anyMythic then(.-)\n    end'))
    assert(body:find('beginAnyGifted',1,true)and not body:find('beginAnyMythic',1,true),"SSA mode invokes Any Gifted native settings")
    assert(body:find('Report.RequireGiftedRoll=true',1,true)and body:find('Report.RollTargets={}',1,true),"SSA reports gifted and empty species selection")
    assert(runtime:find('SSA any-gifted settings changed before spending',1,true),"Final spend revalidates screenshot settings")
    return {passed=7}
end
