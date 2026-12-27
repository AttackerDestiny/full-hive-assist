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
    local scalarSource=assert(runtime:match("(local function atlasScalarPause%(.-)\nlocal atlasPauseControl"))
    local captured={};local native=function()end;local nativeButton={Text=""}
    local scalar=assert(loadstring("return function(atlasValues) "..scalarSource.." return atlasScalarPause end"))()(function()return captured end)
    captured={nativeButton,false}
    local state=scalar(native,nativeButton,captured)
    check(state and state.Read()==false,"Editable Atlas pause reads exact native boolean capture")
    captured[2]=true;nativeButton.Text=utf8.char(10003)
    check(state.Read()==true,"Native callback state changes are read fresh without editing upvalues")
    nativeButton.Text=""
    check(not pcall(state.Read),"Native pause rejects checkbox/capture disagreement")
    check(scalar(native,nativeButton,{nativeButton,true,false})==nil,"Multiple boolean captures fail closed")
    check(scalar(native,nativeButton,{false})==nil,"Unbound callbacks cannot provide pause state")
    local bridgeSource=assert(runtime:match("(local function atlasScopedTokenBridge%(.-)\nlocal function syncHideTokens"))
    local refs={};local bridge=assert(loadstring("return function(atlasValues) "..bridgeSource.." return atlasScopedTokenBridge end"))()(function(fn)return refs[fn]or{}end)
    local click,hide,spawn=function()end,function()end,function()end
    local live={tokens={},tokenlink={},dupedtokens={}}
    local filter={TokenSpawn=spawn,DupedTokenSpawn=function()end,list={}}
    refs[click]={hide};refs[hide]={filter,live};refs[spawn]={live}
    check(bridge(nil)==nil and bridge(false)==nil,"Direct visible rows need no callback")
    local directFilter,directTracked=bridge(nil,{TokenBridge=function()return filter,live end})
    check(directFilter==filter and directTracked==live,"Visible bridge returns exact live tracker without a toggle")
    check(not pcall(bridge,nil,{TokenBridge=function()end}),"Unloaded visible tracker cannot select stale GC data")
    local f,t=bridge(click)
    check(f==filter and t==live,"Token bridge resolves exact native callback references without global GC matches")
    refs[spawn]={}
    check(not pcall(bridge,click),"Token filter must reference the selected farming tracker")
    refs[spawn]={live};refs[hide]={filter,live,{TokenSpawn=function()end,DupedTokenSpawn=function()end,list={}}}
    check(not pcall(bridge,click),"Truly ambiguous native token filters remain blocked")
    refs[hide]={}
    check(bridge(click)==nil,"Unsupported native callback does not fabricate a token tracker")
    return {passed=passed}
end

