return function(runtime)
    local passed=0
    local function check(v,m)assert(v,m);passed+=1 end
    local source=assert(runtime:match("local function initializeAtlasConditions%(%)\n(.-)\nend\nlocal function spend"),"Native initializer not found")
    local make=assert(loadstring([[return function(H)
        local Config={DryRun=false};local Report={};local env=H.env
        local player={UserId=1};local Cache={};local RS={ScreenInfo={}};local Types={};local AtlasConditionPolicy={}
        local atlasConditions;local nativeGummyFactory={};local atlasValues=function()end
        local function acquire()error("Installer must not acquire rolling settings")end
        local function release()error("Installer must not invoke settings cleanup")end
        local function checkStop()end
        local function atlasControl()return {},{},H.toggle end
        local function readAtlasState()return H.state end
        local function atlasAccess(f,...)return f(...)end
        local function createAtlasActions()H.installs+=1;if H.fail then error("installation failed")end;return true end
        local function createAtlasConditions()return {}end
        local function loadModule()return {GetScreenGui=function()return {}end}end
        local game={JobId="job",GetService=function()return {}end}
        local filtergc=function()return {}end;local atlasNamedToggleRaw=function()end
        local getconnections=function()end;local hookfunction=function()end
        local task={wait=function()end};local warn=function()end
        local function initializeAtlasConditions()
    ]]..source..[[
        end
        initializeAtlasConditions()
        return Report,atlasConditions
    end]]))()
    for _,initial in ipairs({false,true})do
        local h={state=initial,env={},installs=0,toggles=0}
        h.toggle=function()h.state=not h.state;h.toggles+=1 end
        local r,c=make(h)
        check(h.installs==1 and c~=nil and not r.AtlasActionMaintenanceError,"Native installer completes without stats/settings lease")
        check(h.state==initial and h.toggles==(initial and 0 or 2),"Exact original Atlas pause state restored")
    end
    local h={state=false,env={},installs=0,toggles=0,fail=true}
    h.toggle=function()h.state=not h.state;h.toggles+=1 end
    local r=make(h)
    check(h.state==false and h.toggles==2 and r.AtlasActionMaintenanceError:find("installation failed",1,true),"Installation failure restores native pause without settings RPC")
    h={state=false,env={FullHivePending={Name="RetrievePlayerStats"}},installs=0,toggles=0}
    h.toggle=function()h.toggles+=1 end
    r=make(h)
    check(h.installs==0 and h.toggles==0 and r.AtlasActionMaintenanceError:find("Pending work blocks",1,true),"Unresolved work prevents native installation")
    return {passed=passed}
end
