return function(make)
    local n=0;local function check(v,m)assert(v,m);n+=1 end
    local id,sets,calls=8,0,0
    local failure="Cannot require a non-RobloxScript module from a RobloxScript"
    local mode="delta"
    local p={Other="untouched",GetCost=function(...)
        calls+=1
        if mode=="potassium"and id~=2 then error(failure)end
        if mode=="broken"then error(failure)end
        if mode=="unrelated"then error("unknown cost")end
        return ...,nil,42
    end}
    local r=make(p,function()return id end,function(v)sets+=1;id=v end)
    local a,b,c=r.GetCost("cost")
    check(a=="cost"and b==nil and c==42 and calls==1 and sets==0,"Delta-like successful calls preserve identity, arguments and return arity")
    mode="potassium";a,b,c=r.GetCost("price")
    check(a=="price"and c==42 and id==8 and sets==2,"Potassium read retries at2 and restores8")
    mode="broken";check(not pcall(r.GetCost)and id==8,"Failed fallback restores original identity")
    mode="unrelated";local previous=sets
    check(not pcall(r.GetCost)and sets==previous,"Unrelated errors never trigger identity retries")
    check(r.Other=="untouched","Only selected package readers are wrapped")
    local req=make({Check=function()if id~=2 then error(failure)end;return false end},function()return id end,function(v)id=v end)
    check(req.Check()==false and id==8,"Potassium requirement reader preserves a real false requirement and restores identity")
    return {passed=n}
end
