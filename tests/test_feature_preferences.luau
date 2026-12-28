-- Run from the repository root with luau tests/test_feature_preferences.luau
local policy=require("../atlas_condition_policy")
local create=require("../atlas_condition_runtime")
local settings=require("../feather_settings")
local disk
local store=settings.new({userId=17,read=function()return disk end,write=function(_,data)disk=data end,
    encode=function(v)return v end,decode=function(v)return v end})
local defaults=policy.preferences()
assert(not defaults.killtunnelbear and not defaults.night and defaults.coconutcrab)
local oldSession={}
for _,row in ipairs(policy.featureList)do oldSession[row.key]=true end
disk={schema=1,userId=17,values={AtlasFeaturesRevision=2,AtlasFeatures={night=true,killtunnelbear=true,cannon=false}}}
local migrated=store.load()
assert(migrated.AtlasFeaturesRevision==3 and not migrated.AtlasFeatures.killtunnelbear)
oldSession.coconutcrab=false
local resumed=policy.preferences(migrated.AtlasFeatures,oldSession)
assert(not resumed.killtunnelbear and not resumed.night and not resumed.cannon and not resumed.coconutcrab)
assert(not policy.preferences(nil,oldSession).killtunnelbear)
local current=policy.preferences(migrated.AtlasFeatures,{cannon=true,night=true,killtunnelbear=true},3)
assert(current.cannon and current.killtunnelbear and not current.night)
for _,value in ipairs({true,false})do
    local features={}
    for _,row in ipairs(policy.featureList)do features[row.key]=value end
    assert(store.save({AtlasFeatures=features,AtlasFeaturesRevision=3},true))
    local saved=store.load()
    for _,row in ipairs(policy.featureList)do assert(saved.AtlasFeatures[row.key]==value,row.key)end
    local state=policy.preferences(saved.AtlasFeatures,{night=true})
    assert(state.night==false)
    for key in pairs(features)do assert(state[key]==(key~="night" and value),key)end
end
local controls,changes,now,report={},0,0
local step=create({policy=policy,clock=function()return now end,time=function()return now end,
    enabled=function()return false end,blocked=function()return false end,wait=function()end,
    jumpPower=function()return 75 end,types={},access=function(f)return f()end,
    report=function(r)report=r end,named=function(label,key)
        local on=true
        controls[key]=label
        return {NativeDirect=true,Button={Parent={}},Read=function()return on end,
            Set=function(value)assert(value==false);on=value;changes+=1 end}
    end})
local stats={DiscoveredBees={},Honeycomb={}}
step(stats)
assert(controls.coconutcrab=="Auto Kill Coconut Crab")
assert(controls.highlvlpriority=="High Level Priority")
assert(controls.blackbear and controls.lootmondo and controls.enabled)
assert(changes==#policy.featureList-3)
now=11
step(stats)
assert(changes==#policy.featureList-3)
for _,row in ipairs(policy.featureList)do
    local result=report.Controls[row.key]
    assert(result and not result.Error and result.Observed==(controls[row.key]==nil and "unmanaged" or false),row.key)
end
print("Feature preferences and disabled Atlas controls passed")
