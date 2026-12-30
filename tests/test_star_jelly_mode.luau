return function(runtime)
    local source=assert(runtime:match("local function mode%(name,p,item%)(.-)\nlocal function finishSettingsCleanup"))
    local create=assert(loadstring("return function(acquire,jellyAvailable,env,Report,Policy,rollTask,Types) local previousSettings;local function mode(name,p,item)"..source.."\nreturn mode end"))()
    local passed=0
    for _,plan in ipairs({{collectorFallback=true},{discoveryLease={Phase="acquire"},discoveryMythic="Spicy"},{legendaryHunt=true}})do
        local state={enabled=true,requireGiftedOnly=true,untilMythic=true,selected={Bubble=true}}
        local clears=0;local report={}
        local api={endStage=function()clears+=1;state={enabled=false,requireGiftedOnly=false,untilMythic=false,selected={}}end,
            read=function()return state end,begin=function()error("Recovery must not override Star Jelly OFF")end,
            beginAnyMythic=function()error("Mythic hunt must not override Star Jelly OFF")end}
        local mode=create(function()end,function()return{}end,{FullHiveAutoJelly=api},report,{},nil,{})
        mode("off",plan,"StarJelly")
        assert(clears==1 and report.RollMode=="off"and next(report.RollTargets)==nil);passed+=1
        api.endStage=function()end;state.enabled=true
        assert(not pcall(mode,"off",plan,"StarJelly"),"Unconfirmed OFF must block");passed+=1
    end
    return{passed=passed}
end
