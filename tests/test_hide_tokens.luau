return function(runtime,M)
    local n=0;local function check(v,m)assert(v,m);n+=1 end
    local world=Instance.new("Folder");local folder=Instance.new("Folder");folder.Name="Collectibles";folder.Parent=world
    local state,wrappers,hooks,calls=nil,{},0,{}
    local animator={};for _,name in ipairs({"Spawn","AnimateCollect","Destroy","Update"})do
        local k=name;animator[name]=function(...)calls[k]=(calls[k]or 0)+1;return "original",nil,42 end
    end
    local seen={};local tracked={tokens={old=true},tokenlink={old=true}}
    local fail=false
    local filter={TokenSpawn=function(data)if fail then error("tracker failed")end;seen[#seen+1]=data;tracked.tokens[data]=true end}
    local H={world=world,keepIcons={["123"]=true,["456"]=true,["789"]=true},animator=function()return animator end,bridge=function()return filter,tracked end,
        hook=function(original,replacement)hooks+=1;wrappers[original]=replacement;return original end,
        getHookState=function()return state end,setHookState=function(v)state=v end}
    local c=M.new(H)
    local ok,why=pcall(function()
        c.set(false);check(hooks==0,"Default off installs no hooks")
        c.set(true)
        check(hooks==4 and folder.Parent==world,"Keep renderer folder alive")
        check(tracked.tokens.old and tracked.tokenlink.old,"Keep existing farming tracker data")
        local treasure={ID=99,TreasureID="hidden",Icon="rbxassetid://123"}
        check(wrappers[animator.Spawn](treasure)=="original","Allow selected treasure spawn")
        check(wrappers[animator.AnimateCollect](treasure)=="original","Allow selected treasure collection")
        for _,icon in ipairs({"123","456","789"})do
            check(c.Keep({TreasureID="fixed",Icon="rbxassetid://"..icon}),"Each configured hidden treasure is exempt")
            check(not c.Keep({Icon="rbxassetid://"..icon}),"Ordinary drops retain hiding")
        end
        check(not c.Keep({TreasureID="other",Icon="rbxassetid://999"}),"Other hidden treasures retain hiding")
        calls={}
        local data={Icon="test",Pos=Vector3.new(),Dur=1}
        wrappers[animator.Spawn](data)
        check(seen[1]==data and tracked.tokens[data]and not calls.Spawn,"Enabled Spawn tracks data without creating a token visual")
        for _,name in ipairs({"AnimateCollect","Destroy"})do
            check(wrappers[animator[name]](data)=="original","Native cleanup remains available: "..name)
        end
        check(wrappers[animator.Update]() == "original","Keep native visual lifetime updates")
        local a,b,d=wrappers[animator.Spawn](nil)
        check(a=="original"and b==nil and d==42,"Missing spawn payload preserves original function and return arity")
        c.set(false)
        for _,name in ipairs({"Spawn","AnimateCollect","Destroy","Update"})do
            local before=calls[name]or 0;local x,y,z=wrappers[animator[name]](data)
            check(x=="original"and y==nil and z==42 and calls[name]==before+1,"Off forwards original animator behavior: "..name)
        end
        check(state.Owner==nil,"Off releases only Feather handler ownership")
        c.set(true);check(hooks==4,"Re-enable does not stack four more hooks")
        fail=true;local result=wrappers[animator.Spawn](data)
        check(result=="original"and not c.snapshot().Enabled and c.snapshot().Error,"Tracker failure falls back to original renderer instead of breaking listener")
        fail=false;c.set(true);c.destroy()
        local nextController=M.new(H);nextController.set(true)
        check(hooks==4 and state.Owner==nextController,"Maintenance reuses the existing owned hooks")
        nextController.destroy();check(state.Owner==nil,"Cleanup disables Feather suppression")
        local bad=M.new({world=world,hook=H.hook,bridge=function()return nil,nil end})
        check(not pcall(bad.set,true)and not bad.Enabled,"Unavailable tracking fails closed before installing suppression")
    end)
    c.destroy();world:Destroy();assert(ok,why)
    local source=assert(runtime:match("(local function syncHideTokens%(%).-)\nlocal function assertAtlasPaused"))
    check(not source:find("setAtlasNamedToggle",1,true)and not source:find("atlasNamedToggleRaw",1,true),"Production controller never calls Atlas Hide Tokens switch")
    return {passed=n}
end
