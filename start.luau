-- Feather loader v1.3.22. Cooperative Atlas startup and native walking maintenance.
local env=(type(getgenv)=="function" and getgenv()) or _G
if env.FullHiveLoaderBusy or env.FullHiveReloadBusy then
    warn("[Feather] A script reload is already in progress")
    return
end
env.FullHiveLoaderBusy=true
local ok,chunk=pcall(function()
    local compile=loadstring or load
    assert(type(compile)=="function","Executor does not expose loadstring/load")
    local source=game:HttpGet("https://raw.githubusercontent.com/AttackerDestiny/full-hive-assist/bcfe276/core.luau?reload="..tostring(os.time()),true)
    local header="-- Full Hive Assist for Atlas / Arceus X Android / Potassium."
    assert(type(source)=="string" and source:sub(1,#header)==header,"Downloaded content is not the Feather bundle")
    if not env.FullHiveAtlasLoaderDispatched then
        local startup={State="waiting-game",StableSeconds=0,Samples=0}
        env.FullHiveAtlasStartup=startup
        if not game:IsLoaded()then game.Loaded:Wait()end
        local player=game:GetService("Players").LocalPlayer
        assert(player,"Local player unavailable for Atlas startup")
        startup.State="staggering"
        task.wait(player.UserId%13)
        local atlasRevision="cb1d137"
        startup.AtlasRevision=atlasRevision
        local atlasSource=game:HttpGet("https://raw.githubusercontent.com/AttackerDestiny/full-hive-assist/"..atlasRevision.."/artifacts/atlas_startup_yield.lua",true)
        -- Cooperative Atlas yields internally. Warm up without imposing an FPS minimum.
        startup.State="waiting-device"
        warn("[Feather] Warming up device scheduling before Atlas startup")
        local elapsed=0
        while startup.Samples<6 or startup.StableSeconds<3 do
            local dt=task.wait(0.1)
            assert(type(dt)=="number"and dt>0,"Cannot measure device startup readiness")
            elapsed+=dt;startup.Samples+=1;startup.LastSample=dt
            startup.StableSeconds+=math.min(dt,0.5)
            assert(elapsed<180,"Device scheduler was unresponsive for 180 seconds; Atlas was not executed")
        end
        startup.State="compiling-atlas"
        local atlas=assert(compile(atlasSource))
        task.wait()
        -- Use the supplied loader's direct execution context. Do not overlap its
        -- module/UI initialization with Feather startup or launch another copy after failure.
        env.FullHiveAtlasLoaderDispatched=true
        startup.State="starting-atlas"
        local started,why=pcall(atlas)
        env.FullHiveAtlasLoaderResult={Completed=started,Error=not started and tostring(why)or nil}
        startup.State=started and "atlas-returned"or "failed"
        assert(started,"Atlas startup failed; Feather was not started: "..tostring(why))
    elseif env.FullHiveAtlasLoaderResult and not env.FullHiveAtlasLoaderResult.Completed then
        error("Atlas previously failed during startup; refusing to launch a duplicate over its partial state")
    end
    -- Existing Atlas closures retain their old code after a settings change.
    -- Update that exact walker in place; never execute another Atlas over it.
    local player=game:GetService("Players").LocalPlayer
    local hive=player and type(player.FindFirstChild)=="function"and player:FindFirstChild("Honeycomb")
    if hive and hive.Value and type(hookfunction)=="function"and type(filtergc)=="function"then
        local patched,accepted,why=pcall(function()
            local patch=game:HttpGet("https://raw.githubusercontent.com/AttackerDestiny/full-hive-assist/615593e/artifacts/atlas_walk_live.luau",true)
            return assert(compile(patch))()
        end)
        if not patched or accepted~=true then
            warn("[Feather] Native Atlas walking maintenance deferred: "..tostring(patched and why or accepted))
        end
    end
    task.wait()
    return assert(compile(source))
end)
env.FullHiveLoaderBusy=nil
assert(ok,"Cannot load Feather: "..tostring(chunk))
return chunk()











