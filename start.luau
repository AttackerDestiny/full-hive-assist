-- Feather loader v1.4.24. Official Atlas-only fallback while the headless Atlas build is disabled.
local env=(type(getgenv)=="function" and getgenv()) or _G
if env.FullHiveLoaderBusy or env.FullHiveReloadBusy then
    warn("[Feather] A script reload is already in progress")
    return
end
env.FullHiveLoaderBusy=true
local ok,chunk=pcall(function()
    local compile=loadstring or load
    assert(type(compile)=="function","Executor does not expose loadstring/load")
    if not env.FullHiveOfficialAtlasDispatched then
        if not game:IsLoaded()then game.Loaded:Wait()end
        local atlasSource=game:HttpGet("https://github.com/chris12089/atlasbss/releases/latest/download/script.lua",true)
        assert(type(atlasSource)=="string" and #atlasSource>100,"Official Atlas download was empty")
        env.FullHiveOfficialAtlasDispatched=true
        local atlas=assert(compile(atlasSource))
        local started,why=pcall(atlas)
        env.FullHiveOfficialAtlasResult={Completed=started,Error=not started and tostring(why)or nil}
        assert(started,"Official Atlas startup failed: "..tostring(why))
    end
    -- The custom headless Atlas source is intentionally disabled for this build.
    -- Leave the official Atlas instance in control and do not start Feather against
    -- a missing headless registry.
    warn("[Feather] Official Atlas is active; headless Atlas/Feather is temporarily disabled")
    return
end)
env.FullHiveLoaderBusy=nil
assert(ok,"Cannot load Feather: "..tostring(chunk))
return chunk()














