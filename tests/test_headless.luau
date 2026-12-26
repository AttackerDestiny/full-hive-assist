return function(make,N,atlas,runtime)
    local n=0;local function check(v,m)assert(v,m);n+=1 end
    local cfg={vars={cannon=false,viciousmax=1},autofarm={field1="Bamboo Field"},progress={enabled=true}}
    local saved,paused,field=0,false,nil
    local h=make({owner=1,job="job",config=cfg,save=function()saved+=1 end,time=function()return 100 end})
    local home=h.ui.AddTab("Home").AddFolder("Home")
    home.AddSwitch("Stop Everything",function(v)paused=v end)
    local config=h.ui.AddTab("Config").AddFolder("Config")
    cfg.vars.multi=false
    config.AddDropdown("Unset multiple",{},true,function()error("Native false multi selection must not dispatch")end,"vars","multi",{Multiple=true})
    check(cfg.vars.multi==false,"False native multi-selection does not invoke a table callback")
    config.AddSwitch("Use Red Cannon",nil,"vars","cannon")
    config.AddSlider("Max Level",nil,1,12,"vars","viciousmax")
    config.AddSwitch("Auto Progression",nil,"progress","enabled")
    h.ui.AddTab("Farming").AddFolder("Farm").AddDropdown("Field",{},true,function(v)field=v end,"autofarm","field1")
    check(field=="Bamboo Field","Native initial field callback is retained")
    h.Ready=true
    check(pcall(h.logger.toggle,true),"Saved Atlas console preference remains harmless without UI")
    local bridge=N({headless=function()return h end})
    local row,_,yes=bridge.named("Stop Everything")
    check(yes and row.Headless and row.Read()==false,"Headless Stop state is bound without UI")
    bridge.set(row,true);check(paused and row.Read(),"Pause invokes original Atlas callback")
    bridge.set(row,false);check(not paused and not row.Read(),"Resume invokes original Atlas callback")
    row=bridge.named("Use Red Cannon","cannon");bridge.set(row,true)
    check(cfg.vars.cannon and saved>0,"Feature setter changes exact native configuration and saves")
    local slider=bridge.number("Max Level","viciousmax");slider.Set(11)
    check(slider.Read()==11 and cfg.vars.viciousmax==11,"Headless slider uses exact numeric value")
    check(bridge.field("Rose Field")=="Rose Field"and field=="Rose Field","Field setter invokes native field callback")
    local rows=bridge.rows({["Auto Progression"]=true});check(#rows==1,"Spender controls remain discoverable without UI")
    bridge.set(rows[1],false);check(cfg.progress.enabled==false,"Independent spender can be disabled headlessly")
    local stopped=0;h.screen.Destroying:Connect(function()stopped+=1 end);h.screen:Destroy()
    check(stopped==1 and not h.Alive and not h.Ready,"Headless lifecycle runs native cleanup once")
    check(not pcall(row.Set,false),"Old unloaded control cannot operate")
    for _,source in ipairs({atlas,runtime})do
        check(not source:match('WalkSpeed%s*='),"Production movement never assigns WalkSpeed")
        check(not source:find('Instance.new("AlignPosition")',1,true),"Production movement never allocates force-position constraints")
    end
    check(not atlas:find('TweenService',1,true),"Headless Atlas has no tween service")
    check(not atlas:match('%.CanCollide%s*='),"Production Atlas never writes map or character collision properties")
    check(not atlas:find('Instance.new("Part")',1,true),"Production Atlas cannot create invisible combat platforms")
    check(atlas:find('local Settings=config.AddFolder("Settings",true)',1,true),"Removing motion controls preserves independent saved-settings folder")
    for _,class in ipairs({"ScreenGui","Frame","TextButton","ImageButton","TextLabel","ScrollingFrame"})do
        check(not atlas:find('Instance.new("'..class..'")',1,true),"Atlas allocates no custom UI "..class)
        check(not runtime:find('Instance.new("'..class..'")',1,true),"Feather allocates no custom UI "..class)
    end
    check(not runtime:find('TweenService',1,true),"Feather runtime contains no tween service")
    check(not atlas:find('TeleportService',1,true),"Production Atlas has no automatic reconnect dispatch")
    check(runtime:find('Report.Headless=true',1,true)and not runtime:find('local gui,parent=makeStatusGui()',1,true),"Feather startup does not build its interface")
    check(not atlas:lower():find("noclip",1,true),"No production noclip hooks")
    check(not atlas:find("CanCollide%s*=%s*false"),"Atlas never disables collisions")
    check(not atlas:find('Fences:Destroy()',1,true),"Atlas preserves fences")
    check(not atlas:find('FindFirstChild("Invisible Walls")',1,true),"Atlas preserves map barriers")
    check(atlas:find('if not atlasGraph then',1,true)and atlas:find('atlasGraph=createAtlasGraph(pathNodes,pathLinks',1,true),"Atlas binds populated graph on first route rather than capturing nil startup tables")
    check(atlas:find('WalkBinding={cfg=cfg,find=findPath',1,true),"Feather uses native planner without whole-GC discovery")
    return{passed=n}
end
