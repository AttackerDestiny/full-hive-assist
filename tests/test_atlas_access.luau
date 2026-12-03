-- Pure source checks and a mocked Atlas toggle callback; no game access.
return function(runtime)
    local passed=0
    local function check(value,message)assert(value,message);passed+=1 end

    for _,marker in ipairs({"FullHiveDiamondToken","DiamondEggToken","DiamondDust","TeleportService",
        "DIAMOND_TOKEN_REJOIN","waitForDiamondTokenResume","exposeDiamondTokens","onett-diamond-token"}) do
        check(runtime:find(marker,1,true)==nil,"Runtime no longer contains removed Zone 30 token automation: "..marker)
    end

    local namedSource=assert(runtime:match("(local function atlasNamedToggleRaw%(labelText,key%).-)\nlocal function assertAtlasPaused"))
    local factory=assert(loadstring("return function(atlasAccess,getconnections,uiParent,atlasTabs,descendants,atlasValues,task,os) "
        ..namedSource.." return atlasNamedToggleRaw,setAtlasNamedToggle end"))()
    local root={};local config={farmfireflies=false};local clickCount=0
    local button={MouseButton1Click={}}
    function button:IsA(class)return class=="TextButton"end
    local label={Text="Farm Fireflies",Parent=button}
    local callback=function()clickCount+=1;config.farmfireflies=not config.farmfireflies end
    local binding={Text="Farm Fireflies",Value1=config,Value2="farmfireflies",TextButton=button}
    local raw,set=factory(function(fn,...)return fn(...)end,function()return{{Function=callback}}end,
        function()return root end,function()return{}end,
        function(parent,class)if parent==root and class=="TextLabel"then return{label}end;return{}end,
        function(fn)if fn==callback then return{binding}end;return{}end,
        {wait=function()end},{clock=function()return 1 end})
    local found=raw("Farm Fireflies","farmfireflies")
    check(found.Cell==config and found.Key=="farmfireflies"and found.Callback==callback,
        "Finds the intended Atlas Fireflies switch by label and config key")
    local before,after=set("Farm Fireflies","farmfireflies",true)
    check(before==false and after==true and config.farmfireflies and clickCount==1,
        "The unrelated Sparkles quest automation can still toggle Atlas Fireflies")
    before,after=set("Farm Fireflies","farmfireflies",true)
    check(before==true and after==true and clickCount==1,"Already-enabled Atlas setting is not toggled twice")
    return {passed=passed}
end
