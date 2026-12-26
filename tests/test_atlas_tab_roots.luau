return function(runtime)
    local n=0;local function check(v,m)assert(v,m);n+=1 end
    local source=assert(runtime:match('(local atlasTabRegistryCache.-)\nlocal function findText'))
    local factory=assert(loadstring('return function(atlasWindow,descendants,getconnections,atlasValues,filtergc,typeof) '..source..' return atlasTabs end'))()
    local window={};local scans,clicks=0,0
    local function canvas(parent)
        return {Parent=parent,Name='Tab',Class='ScrollingFrame',IsA=function(self,c)return c==self.Class end}
    end
    local home,combat,config=canvas(window),canvas(nil),canvas(nil)
    local registry={Home=home,Combat=combat,Config=config,slider={}}
    local button={MouseButton1Click={},IsA=function(_,c)return c=='TextButton'end}
    local list={GetChildren=function()return{button}end}
    local tabs={FindFirstChild=function()return list end}
    function window:FindFirstChild()return tabs end
    local fn=function()clicks+=1 end
    local read=factory(function()return window end,function()return{}end,
        function()return{{Function=fn}}end,function()return{}end,
        function()scans+=1;return{registry}end,
        function(v)return type(v)=='table'and v.Class and'Instance'or type(v)end)
    local roots=read({});check(#roots==3,'Detached native Combat and Config canvases are discovered from the anchored UI registry')
    read({});check(scans==1 and clicks==0,'Native tab ownership is cached without activating a tab')
    home.Parent=nil;window={FindFirstChild=function()return tabs end}
    local nextHome=canvas(window);registry={Home=nextHome,Combat=canvas(nil),Config=canvas(nil),slider={}}
    roots=read({});check(scans==2 and #roots==3,'Actual Atlas window replacement invalidates the old detached tab registry')
    return{passed=n}
end
