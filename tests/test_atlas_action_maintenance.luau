return function(install)
    local n=0;local function check(v,m)assert(v,m);n+=1 end
    local cache={};local env={};local api={ClientStatCache=cache,Toys=function()end}
    local toy=api.Toys;local gummy=function()end;local claim=function()end
    local root={Position=Vector3.zero};local calls=0;local clock=0;local hooks={}
    local names,values={},{}
    local bindings={}
    for _,name in ipairs({"distanceTo","waitForLanding","walkTo","getRootPart","getHumanoid","disableJumpRequests"})do
        local fn=function()end;names[fn]=name;bindings[name]=fn
    end
    local travel=function()end;names[travel]="";bindings.travel=travel
    values[gummy]={bindings.distanceTo,bindings.waitForLanding,bindings.walkTo,bindings.disableJumpRequests,travel,{Use=function()end}}
    local metadata=function()end;values[metadata]={bindings.getRootPart,bindings.getHumanoid}
    values[claim]={api}
    local patch={State="installed",Owner=1,Job="job",Metadata=metadata,FeatherBinding={handlers={["Glue Dispenser"]=gummy}}}
    local H={env=env,player={UserId=1,Character={FindFirstChild=function()return root end}},job="job",patch=patch,
        cache=cache,tables=function()return{api}end,values=function(f)return values[f]or{}end,name=function(f)return names[f]end,
        claims=function()return{claim}end,time=function()return 1 end,clock=function()return clock end,
        warn=function()end,hook=function(target,replacement)
            assert(not hooks[target],"No stacked hooks");hooks[target]=replacement
            if target==claim then return function()calls+=1 end end
            return function()end
        end}
    local factory=function(...)local args={...};assert(args[14]==bindings.disableJumpRequests,"Native jump helper must reach the copied Gummy handler");return function()end end
    local r=install(H,factory)
    check(r.State=="installed"and hooks[toy]and hooks[gummy],"Exact native functions install without invoking an action")
    check(not hooks[claim],"Action maintenance adds no NPC retry wrapper")
    check(install(H,factory)==r,"Maintenance never stacks owned native hooks")
    H.job="foreign";check(not pcall(install,H,factory),"Foreign-session ownership is rejected")
    return {passed=n}
end
