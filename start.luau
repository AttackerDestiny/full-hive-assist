-- Feather loader v1.4.112. Feather assist only; start Atlas separately.
local env=(type(getgenv)=="function" and getgenv()) or _G
if env.FullHiveLoaderBusy or env.FullHiveReloadBusy then
    warn("[Feather] A script reload is already in progress")
    return
end
env.FullHiveLoaderBusy=true
local ok,chunk=pcall(function()
    local compile=loadstring or load
    assert(type(compile)=="function","Executor does not expose loadstring/load")
    local source=game:HttpGet("https://raw.githubusercontent.com/AttackerDestiny/full-hive-assist/9f5bc1657fcd2f121793cf3784fd2f70d7dbe15c/core.luau?reload="..tostring(os.time()),true)
    local header="-- Full Hive Assist for Atlas / Arceus X Android / Potassium."
    assert(type(source)=="string" and source:sub(1,#header)==header,"Downloaded content is not the Feather bundle")
    -- An updated core performs its own serialized FeatherRestart handoff.
    -- Reopening the same revision must not interrupt an active session.
    local version=source:match("^%-%- [^\n]+\n%-%- Version: ([%d%.]+)")
    if env.FullHiveRunning and (not version or env.FullHiveVersion==version) then
        warn("[Feather] This version is already running")
        return
    end
    task.wait()
    local assist=assert(compile(source))
    return assist
end)
env.FullHiveLoaderBusy=nil
assert(ok,"Cannot load Feather: "..tostring(chunk))
if type(chunk)=="function"then return chunk()end

