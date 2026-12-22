-- Feather loader v1.3.3. Start Atlas before entering Feather's runtime.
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
        -- Use the supplied loader's direct execution context. Do not overlap its
        -- module/UI initialization with Feather startup or launch another copy after failure.
        env.FullHiveAtlasLoaderDispatched=true
        local started,why=pcall(atlas)
        env.FullHiveAtlasLoaderResult={Completed=started,Error=not started and tostring(why)or nil}
        assert(started,"Atlas startup failed; Feather was not started: "..tostring(why))
    elseif env.FullHiveAtlasLoaderResult and not env.FullHiveAtlasLoaderResult.Completed then
        error("Atlas previously failed during startup; refusing to launch a duplicate over its partial state")
    end
    return feather
end)
env.FullHiveLoaderBusy=nil
assert(ok,"Cannot load Feather: "..tostring(chunk))
return chunk()
