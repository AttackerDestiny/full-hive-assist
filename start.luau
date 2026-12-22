-- Feather loader v1.3.2. Download and compile before a safe runtime handoff.
local env=(type(getgenv)=="function" and getgenv()) or _G
if env.FullHiveLoaderBusy or env.FullHiveReloadBusy then
    warn("[Feather] A script reload is already in progress")
    return
end
env.FullHiveLoaderBusy=true
local ok,chunk=pcall(function()
    local compile=loadstring or load
    assert(type(compile)=="function","Executor does not expose loadstring/load")
    local source=game:HttpGet("https://raw.githubusercontent.com/AttackerDestiny/full-hive-assist/main/core.luau?reload="..tostring(os.time()),true)
    local header="-- Full Hive Assist for Atlas / Arceus X Android / Potassium."
    assert(type(source)=="string" and source:sub(1,#header)==header,"Downloaded content is not the Feather bundle")
    local feather=assert(compile(source))
    if not env.FullHiveAtlasLoaderDispatched then
        local atlasSource=game:HttpGet("https://raw.githubusercontent.com/Chris12089/atlasbss/main/script.lua",true)
        local atlas=assert(compile(atlasSource))
        -- Atlas can yield during startup; let Feather's existing readiness checks wait for its controls.
        -- Mark before dispatch so a yielded/failed execution cannot launch a second copy on reload.
        env.FullHiveAtlasLoaderDispatched=true
        task.spawn(function()
            local started,why=pcall(atlas)
            if not started then warn("[Feather] Atlas loader failed: "..tostring(why))end
        end)
    end
    return feather
end)
env.FullHiveLoaderBusy=nil
assert(ok,"Cannot load Feather: "..tostring(chunk))
return chunk()
