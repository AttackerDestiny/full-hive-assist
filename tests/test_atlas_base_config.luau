return function(source)
    local n=0;local function check(v,m)assert(v,m);n+=1 end
    local body=assert(source:match('(local function atlasApplyBase%(destination,values%).-)\natlasApplyBase%(cfg,atlasBaseConfig%)'))
    local merge=assert(loadstring(body..'\nreturn atlasApplyBase'))()
    local native={autofarm={enabled=false,newNativeOption=7},vars={movement="Walk"},misc={}}
    local base={autofarm={enabled=true,field1="Pine Tree Forest",autodig=true},vars={movement="Walk"},misc={console=true,autorejoin2=false},extra={nested={flag=false}}}
    merge(native,base)
    check(native.autofarm.field1=="Pine Tree Forest"and native.autofarm.autodig,"User farm base overlays native defaults")
    check(native.autofarm.newNativeOption==7,"New native keys missing from uploaded preset are preserved")
    check(native.misc.autorejoin2==false and native.extra.nested.flag==false,"False values are applied exactly")
    native.extra.nested.flag=true;check(base.extra.nested.flag==false,"Runtime/saved changes cannot mutate base document")
    merge(native,{autofarm={field1="Bamboo Field"}})
    check(native.autofarm.field1=="Bamboo Field"and base.autofarm.field1=="Pine Tree Forest","Later saved preset remains an overlay")
    local apply=assert(source:find('atlasApplyBase(cfg,atlasBaseConfig)',1,true))
    local write=assert(source:find('writefile("atlas/default.json"',1,true))
    local saved=assert(source:find('if isfile("atlas-" .. localPlayer.Name .. ".json")',1,true))
    check(apply<write and write<saved,"Base is baked before default-file persistence and saved-account overlay")
    check(source:find('BaseConfig=atlasBaseConfig',1,true),"Live registry can distinguish the baked base from active saved config")
    for _,key in ipairs({'walkspeedenabled','walkdynamic','walkspeed2','tweenspeed','fastraretween','fastcoconuttween','fastshowertween'})do
        check(not source:find(key,1,true),"Removed feature absent from baked base and production code: "..key)
    end
    check(not source:find('"Tween"',1,true),"No selectable Tween combat/movement method remains")
    return{passed=n}
end
