-- Atlas graph routing, with bounded Feather arrival and cancellation handling.
return function(H,createPath,createFollow,createShopGlide,createStarCannon)
    local cached,currentReport
    local function binding()
        if cached and H.alive(cached.cfg)then return cached end
        if H.data then
            local nodes,links=H.data()
            assert(type(nodes)=='table'and type(links)=='table','Assist waypoint data unavailable')
            local cfg={vars={cannon=false,jumpshortcuts=H.shortcuts and H.shortcuts()==true},autofarm={}}
            local handlers={Drop=H.drop,Wait=H.drop}
            if createStarCannon and H.cannonAvailable then handlers["Star Hall"]=createStarCannon(H,function()return currentReport end)end
            if createShopGlide and H.diamondAvailable and H.glideInput then
                cfg.shopGlide=createShopGlide(H,nodes,handlers,function()return currentReport end)
            end
            cached={cfg=cfg,find=createPath(nodes,links,cfg,H.closedGates,H.capabilities),
                handlers=handlers,jump=H.jump}
            return cached
        end
        local maintained=H.nativeBinding and H.nativeBinding()
        if maintained then
            assert(maintained.cfg and type(maintained.find)=="function"and type(maintained.handlers)=="table"
                and type(maintained.jump)=="function"and H.alive(maintained.cfg),"Invalid native walking maintenance binding")
            cached=maintained;return cached
        end
        local matches={}
        for _,f in ipairs(H.functions())do
            if H.name(f)=="travelTo"then
                local cfg,find,handlers,jump
                for _,v in pairs(H.values(f))do
                    if type(v)=="function"then
                        local name=H.name(v)
                        if name=="findPath"then find=v elseif name=="disableJumpRequests"then jump=v end
                    elseif type(v)=="table"then
                        if type(rawget(v,"vars"))=="table"and type(rawget(v,"autofarm"))=="table"then cfg=v end
                        if type(rawget(v,"MultiJump"))=="function"and type(rawget(v,"Drop"))=="function"then handlers=v end
                    end
                end
                if cfg and find and handlers and jump and H.alive(cfg)then
                    if createPath then
                        local nodes,links
                        for _,v in pairs(H.values(find))do
                            if type(v)=="table"then
                                if typeof(v[1])=="Vector3"then nodes=v
                                elseif type(v[1])=="table"then links=v end
                            end
                        end
                        assert(nodes and links,"Atlas waypoint data unavailable")
                        find=createPath(nodes,links,cfg,H.closedGates,H.capabilities)
                    end
                    matches[#matches+1]={cfg=cfg,find=find,handlers=handlers,jump=jump}
                end
            end
        end
        assert(#matches==1,"Atlas walking graph unavailable or ambiguous")
        cached=matches[1];return cached
    end
    assert(type(createFollow)=="function","Native Atlas follower unavailable")
    local follow
    local function configure(report)
        local b=binding()
        if H.data then
            local destination=report and report.Destination or ""
            b.cfg.preciseGoal=report and report.PreciseGoal==true or false
            b.cfg.diamondGoal=destination=="Workspace.Decorations.Diamond Mask Hall.Part"
            b.cfg.starGoal=destination:match("^Workspace%.Toys%..+ Star Amulet Generator%.Platform$")~=nil
            b.cfg.vars.cannon=b.cfg.starGoal and H.cannonAvailable~=nil and H.cannonAvailable()==true
            if report and b.cfg.starGoal then report.StarCannonEligible=b.cfg.vars.cannon==true end
            if H.shortcuts then b.cfg.vars.jumpshortcuts=H.shortcuts()==true end
        end
        b.cfg.goalPart=not b.cfg.starGoal and H.goalPart and H.goalPart()or nil
        return b
    end
    local function plan(target,report)
        local b=configure(report)
        return b.find(H.root().Position,target,b.cfg.vars.cannon==true)
    end
    local function walk(target,report)
        local b=configure(report);currentReport=report
        if not follow then follow=createFollow({cfg=b.cfg,find=b.find,handlers=b.handlers,jump=b.jump,
            steer=H.steer,glide=H.glide,clear=H.clear,begin=function()end,root=H.root,humanoid=H.humanoid,character=H.character,
            clock=H.clock,wait=H.wait,check=H.check,gate=H.gate,call=H.call,
            report=function()return currentReport end})end
        return follow(target)
    end
    return walk,plan
end
