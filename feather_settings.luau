-- Account-scoped preferences/passive planter checkpoints; request receipts are never serialized.
local S={}
local booleans={UltraFPS=true,UseBlenderTickets=true,SuperMaterialFarm=true,AssistEnabled=true,HideTokens=true}
local featureKeys={"jumpshortcuts","cannon","wealthclock","sproutsummoner","meteor","mega","night","extreme","polarbear","blackbear","pandabear","sciencebear","brownbear","spiritbear","killkingbeetle","coconutcrab","killtunnelbear","killvicious","killwindy","killmondochick","lootmondo","viciousmax","windymax","mondochicktime","enabled","highlvlpriority","maintain"}
local function clean(values)
    local out={}
    if type(values)~="table" then return out end
    if values.MovementMode=="Walk"then out.MovementMode="Walk"end
    for key in pairs(booleans) do if type(values[key])=="boolean" then out[key]=values[key] end end
    if type(values.AtlasFeatures)=="table"then
        out.AtlasFeatures={}
        for _,key in ipairs(featureKeys)do if type(values.AtlasFeatures[key])=="boolean"then out.AtlasFeatures[key]=values.AtlasFeatures[key]end end
        local revision=tonumber(values.AtlasFeaturesRevision)or 0
        -- v2 accidentally persisted ON for every toggle, including Tunnel Bear.
        if revision<3 then
            out.AtlasFeatures.night=false
            out.AtlasFeatures.killtunnelbear=false
            revision=3
        end
        out.AtlasFeaturesRevision=revision
    end
    return out
end
function S.new(H)
    local path="Feather-settings-"..tostring(H.userId)..".json"
    local store={path=path}
    local planterPath="Feather-planters-"..tostring(H.userId)..".json"
    local planterAgePath="Feather-planter-ages-"..tostring(H.userId)..".json"
    function store.loadPlanterAges()
        if type(H.read)~="function"then return {}end
        local ok,data=pcall(function()return H.decode(H.read(planterAgePath))end)
        if not ok or type(data)~="table"or data.Schema~=1 or data.Owner~=H.userId or type(data.Entries)~="table"then return {}end
        -- Individual checkpoint values are validated against fresh native actors.
        return data.Entries
    end
    function store.savePlanterAges(entries)
        if type(H.write)~="function"then store.planterAgeError="Executor planter age persistence unavailable";return false end
        local ok,why=pcall(function()H.write(planterAgePath,H.encode({Schema=1,Owner=H.userId,Entries=entries}))end)
        store.planterAgeError=not ok and tostring(why)or nil
        return ok
    end
    function store.loadPlanterHistory()
        if type(H.read)~="function"then return {}end
        local ok,data=pcall(function()return H.decode(H.read(planterPath))end)
        if not ok or type(data)~="table"or data.Schema~=1 or data.Owner~=H.userId or type(data.LastFields)~="table"then return {}end
        local fields={};for name,field in pairs(data.LastFields)do if type(name)=="string"and type(field)=="string"then fields[name]=field end end
        return fields
    end
    function store.savePlanterHistory(fields)
        if type(H.write)~="function"then return false end
        return pcall(function()H.write(planterPath,H.encode({Schema=1,Owner=H.userId,LastFields=fields}))end)
    end
    function store.loadAtlasCausticHistory(account)
        if type(H.read)~="function"then return {}end
        local ok,data=pcall(function()return H.decode(H.read("atlasplanters-"..account..".json"))end)
        local out={}
        if ok and type(data)=="table"and type(data.caustic)=="table"then
            for _,name in ipairs({"Plastic Planter","Red Clay Planter","Blue Clay Planter"})do
                local at=data.caustic[name]
                if type(at)=="number"and at==at and at>=0 and at<math.huge then out[name]=at end
            end
        end
        return out
    end
    local rebuildPath="Feather-rebuild-"..tostring(H.userId)..".json"
    function store.loadRebuild()
        if type(H.read)~="function"then return nil end
        local ok,data=pcall(function()return H.decode(H.read(rebuildPath))end)
        if ok and type(data)=="table"and data.Schema==1 and data.Owner==H.userId and data.State=="complete"
            and type(data.Uses)=="number"and data.Uses>=2 and type(data.Slots)=="number"and data.Slots>=44 and data.Slots<=50 then return data end
    end
    function store.saveRebuild(proof)
        if type(H.write)~="function"then return false end
        local ok,why=pcall(function()H.write(rebuildPath,H.encode({Schema=1,Owner=H.userId,State="complete",
            Uses=proof.Uses,Slots=proof.Slots,At=proof.At,Job=proof.Job}))end)
        store.rebuildError=not ok and tostring(why)or nil;return ok
    end
    local last
    function store.load()
        if type(H.read)~="function" then store.error="Executor settings read unavailable";return {} end
        local ok,data=pcall(function()
            if H.exists and not H.exists(path) then return {schema=1,userId=H.userId,values={}} end
            return H.decode(H.read(path))
        end)
        if not ok or type(data)~="table" or data.schema~=1 or data.userId~=H.userId then
            store.error="Saved settings unavailable or invalid";return {}
        end
        store.error=nil
        return clean(data.values)
    end
    function store.save(config,enabled)
        if type(H.write)~="function" then store.error="Executor settings write unavailable";return false end
        local values=clean(config);values.AssistEnabled=enabled==true
        local unchanged=last~=nil
        for key,value in pairs(values) do if not last or last[key]~=value then unchanged=false end end
        if unchanged then return true end
        local ok,why=pcall(function() H.write(path,H.encode({schema=1,userId=H.userId,values=values})) end)
        store.error=not ok and tostring(why) or nil
        if ok then last=values end
        return ok
    end
    return store
end
return S

