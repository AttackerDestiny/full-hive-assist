return function(factory)
    local env=getfenv(factory);local saved=env.workspace
    local gates={};local blocked=false
    env.workspace={Map={},Decorations={},Gates=gates,FindFirstChild=function()end,
        Raycast=function(_,from,delta,params)
            if delta.Y==-12 and delta.X==0 and delta.Z==0 then return{Position=from+Vector3.new(0,-4,0),Normal={Y=1}}end
            if blocked and params.FilterDescendantsInstances[1]==gates then return {}end
        end}
    local ok,result=pcall(function()
        local n={Vector3.new(0,0,0),Vector3.new(10,0,0),Vector3.new(20,0,0)}
        local links={
            {[2]={bidirectional=true,label=""},[3]={bidirectional=false,label="CoconutJump"}},
            {[3]={bidirectional=true,label=""}}, {}}
        local cfg={vars={jumpshortcuts=false,cannon=false}}
        local path=factory(n,links,cfg)
        local p=assert(path(n[3],n[1],false))
        assert((p[1].Position-(n[3]+Vector3.new(0,3,0))).Magnitude<.001,"Start node is included at its actual standing height")
        assert(#p==4,"Missing bidirectional return connections repaired")
        p=assert(path(n[1],n[3],false))
        for _,w in ipairs(p)do assert(w.Label~="CoconutJump","OFF excludes jump shortcut")end
        cfg.vars.jumpshortcuts=true
        p=assert(path(n[1],n[3],false));local shortcut=false
        for _,w in ipairs(p)do shortcut=shortcut or w.Label=="CoconutJump"end
        assert(shortcut,"Enabled shortcut remains available")
        assert(links[2][1]==nil,"Atlas live graph is unchanged")
        local locked=factory(n,links,cfg,function()return {{Name="35 Bee Gate"}}end)
        p=assert(locked(n[1],n[3],false))
        for _,w in ipairs(p)do assert(w.Label~="CoconutJump","35-zone jump must obey gate requirement")end
        links[1][3]={label="Blue HQ",bidirectional=false}
        cfg.vars.cannon=false
        p=assert(factory(n,links,cfg)(n[1],n[3],false))
        for _,w in ipairs(p)do assert(w.Label~="Blue HQ","OFF excludes cannon links embedded in graph")end
        blocked=true
        assert(path(n[1],n[3],false)==nil,"Closed gates exclude edges")
        blocked=false
        links[1][3]={label="DiamondGlider",bidirectional=false}
        p=assert(factory(n,links,cfg,nil,function()return{glider=false}end)(n[1],n[3],false))
        for _,w in ipairs(p)do assert(w.Label~="DiamondGlider","Missing actual equipped glider excludes gliding route")end
        p=assert(factory(n,links,cfg,nil,function()return{glider=true}end)(n[1],n[3],false))
        local glide=false;for _,w in ipairs(p)do glide=glide or w.Label=="DiamondGlider"end
        assert(glide,"Verified equipped glider admits its native handler")
        local launchNodes={Vector3.new(0,0,0),Vector3.new(0,50,0)}
        local launchLinks={{[2]={label="Mythic Meteor Shower"}},{}}
        assert(factory(launchNodes,launchLinks,cfg,nil,function()return{glider=false}end)(launchNodes[1],launchNodes[2],true)==nil,"Meteor cannon exit cannot be admitted without an equipped Glider")
        assert(factory(launchNodes,launchLinks,cfg,nil,function()return{glider=true}end)(launchNodes[1],launchNodes[2],true)~=nil,"An equipped Glider admits the existing Meteor cannon exit")
        return {passed=12}
    end)
    env.workspace=saved
    assert(ok,result);return result
end

