-- Feather loader v1.4.28. Official Atlas plus visible Feather assist.
local env=(type(getgenv)=="function" and getgenv()) or _G
if env.FullHiveLoaderBusy or env.FullHiveReloadBusy then
    warn("[Feather] A script reload is already in progress")
    return
end
env.FullHiveLoaderBusy=true
local ok,chunk=pcall(function()
    local compile=loadstring or load
    assert(type(compile)=="function","Executor does not expose loadstring/load")
    local source=game:HttpGet("https://raw.githubusercontent.com/AttackerDestiny/full-hive-assist/1be2ec7/core.luau?reload="..tostring(os.time()),true)
    local header="-- Full Hive Assist for Atlas / Arceus X Android / Potassium."
    assert(type(source)=="string" and source:sub(1,#header)==header,"Downloaded content is not the Feather bundle")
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
    if env.FullHiveRunning then
        warn("[Feather] Assist is already running")
        return
    end
    task.wait()
    local assist=assert(compile(source))
    return assist
end)
env.FullHiveLoaderBusy=nil
assert(ok,"Cannot load Feather: "..tostring(chunk))
if type(chunk)=="function"then return chunk()end














