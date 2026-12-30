return function(runtime)
    local body=assert(runtime:match("local function setAtlasFeature%(key,enabled%)(.-)\nlocal function hiveSnapshot"))
    local create=assert(loadstring("return function(state,Config,env,Report,saveSettings,setAtlasNamedToggle) local atlasFeatureState=state;local ATLAS_FEATURE_MANAGEMENT=false;local function setAtlasFeature(key,enabled)"..body.."\nreturn setAtlasFeature end"))()
    local state={wealthclock=true};local cfg={AtlasFeaturesRevision=3};local env={};local report={};local saved,writes=0,0
    local setter=create(state,cfg,env,report,function()saved+=1 end,function()writes+=1 end)
    assert(setter("wealthclock",false)and state.wealthclock==false)
    assert(setter("wealthclock",true)and state.wealthclock==true)
    assert(saved==2 and writes==0,"Both switch states save without touching Atlas")
    local init=assert(runtime:match("local function initializeAtlasConditions%(%)%s*(.-)atlasConditions=createAtlasConditions"))
    local run=assert(loadstring("return function(Report) local ATLAS_FEATURE_MANAGEMENT=false;local atlasConditions=true;local function init()"..init.."error('Native condition controller must not be created')end;init();return atlasConditions end"))()
    assert(run(report)==nil and report.AtlasConditions.Enabled==false)
    return{passed=4}
end
