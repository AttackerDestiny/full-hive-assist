-- Wallahi cooperative startup scheduler: scheduling only, no access changes.
local wallahiStartupCheckpoint = (function()
    local started = os.clock()
    local lastYield = started
    local finished = false
    local progress = {Build = "cooperative-2", Stage = "modules", Yields = 0, StartedAt = started, Complete = false}
    _G.WallahiStartup = progress
    if type(getgenv) == "function"then getgenv().WallahiStartup = progress end
    return function(stage, complete)
        if finished then return end
        progress.Stage = stage
        if complete then
            finished = true
            progress.Complete = true
            progress.CompletedAt = os.clock()
            return
        end
        if os.clock() - lastYield >= 0.008 then
            progress.Yields += 1
            task.wait()
            lastYield = os.clock()
        end
    end
end)()
local function wallahiStartupRequire(module)
    wallahiStartupCheckpoint("before module", false)
    local result = require(module)
    wallahiStartupCheckpoint("after module", false)
    return result
end
-- End Wallahi startup scheduler.
