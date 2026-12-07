-- Retry only known read-only package queries after Potassium's module identity error.
return function(packages,getIdentity,setIdentity)
    local proxy=setmetatable({},{__index=packages})
    for _,name in ipairs({"GetCost","PurchaseRequirements","CanPurchase","CanGive","PlayerHas","PlayerHasEquipped","Check","Description"})do
        local fn=packages[name]
        if type(fn)=="function"then proxy[name]=function(...)
            local result=table.pack(pcall(fn,...))
            if result[1]then return table.unpack(result,2,result.n)end
            if not tostring(result[2]):find("Cannot require a non-RobloxScript module from a RobloxScript",1,true)
                or type(getIdentity)~="function"or type(setIdentity)~="function"then error(result[2],0)end
            local before=getIdentity()
            local switched,why=pcall(setIdentity,2);assert(switched,why)
            result=table.pack(pcall(fn,...))
            local restored,restoreError=pcall(setIdentity,before);assert(restored,restoreError)
            if not result[1]then error(result[2],0)end
            return table.unpack(result,2,result.n)
        end end
    end
    return proxy
end
