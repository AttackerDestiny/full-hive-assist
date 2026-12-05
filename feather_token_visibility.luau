-- Feather-owned implementation of Atlas's CollectiblesAnimator suppression.
-- Keep token spawn data in the existing farming tracker without creating visuals.
local M={}
local names={"Spawn","AnimateCollect","Destroy","Update"}
function M.new(H)
    local R={Enabled=false,Spawns=0}
    local hookState
    local function attach(animator)
        local state=H.getHookState()
        if not state or state.Animator~=animator or not state.Functions then
            state={Animator=animator,Functions={}};H.setHookState(state)
        end
        for _,name in ipairs(names)do
            local target=animator[name]
            assert(type(target)=="function","CollectiblesAnimator "..name.." unavailable")
            if not state.Functions[name]then
                local previous
                local field=name
                previous=H.hook(target,function(...)
                    local owner=state.Owner
                    if not owner or not owner.Enabled then return previous(...)end
                    if field~="Spawn"then return end
                    if not ... or not owner.Tracked then return previous(...)end
                    local ok,why=pcall(owner.Filter.TokenSpawn,...)
                    if not ok then
                        owner.Error=tostring(why);owner.Enabled=false;state.Owner=nil
                        return previous(...)
                    end
                    owner.Spawns+=1
                end)
                assert(type(previous)=="function","Executor hook did not return original "..name)
                state.Functions[name]={Target=target,Previous=previous}
            end
        end
        hookState=state
    end
    function R.set(enabled)
        enabled=enabled==true
        if enabled==R.Enabled then return end
        if not enabled then
            R.Enabled=false
            if hookState and hookState.Owner==R then hookState.Owner=nil end
            R.Filter=nil;R.Tracked=nil
            return
        end
        assert(type(H.hook)=="function","Executor token hooks unavailable")
        local filter,tracked=H.bridge()
        assert(type(filter)=="table"and type(filter.TokenSpawn)=="function"and type(tracked)=="table"
            and type(tracked.tokens)=="table"and type(tracked.tokenlink)=="table","Token farming tracker unavailable")
        attach(H.animator())
        R.Filter=filter;R.Tracked=tracked;R.Error=nil
        R.Enabled=true;hookState.Owner=R
        -- Match Atlas: remove existing visuals and rebuild tracking from new spawns.
        local folder=H.world:FindFirstChild("Collectibles")
        if folder then folder:Destroy();tracked.tokenlink={};tracked.tokens={}end
    end
    function R.snapshot()
        return {Enabled=R.Enabled,SuppressedSpawns=R.Spawns,HookOwned=hookState~=nil,Error=R.Error}
    end
    R.destroy=function()R.set(false)end
    return R
end
return M
