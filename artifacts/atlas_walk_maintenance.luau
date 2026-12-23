-- Replace one exact native Atlas walking closure; never launch another Atlas.
return function(H,createPath,createFollow,createNavigation)
    local e=H.env
    local existing=e.AtlasNativeWalkPatch
    if existing and (existing.State=="installed"or existing.Revision==4 and existing.Original and existing.Implementation
        and tostring(existing.Error):find("Pending assist work; native walking maintenance deferred",1,true))then
        assert(existing.Owner==H.owner and existing.Job==H.job and H.alive(existing),"Native walk owner changed")
        assert(existing.Revision==4 or existing.Revision==5,"Different native walking revision already installed")
        if existing.Revision==5 then return existing end
        existing.State="installed"
    end
    assert(not existing or existing.State=="installed"or not existing.Original,"Previous native hook requires review")
    H.ready()
    local b=H.binding()
    assert(b.Target and b.cfg and b.find and b.handlers and b.jump and b.root and b.humanoid
        and b.landing and b.state and b.closed and b.gate,"Incomplete native Atlas walking binding")
    local r=existing or {Owner=H.owner,Job=H.job,Target=b.Target,Config=b.cfg,Anchor=b.Anchor,
        State="preparing",At=H.time(),Origin=tostring(b.root().Position),Arrivals=0}
    e.AtlasNativeWalkPatch=r
    local before=H.paused()
    r.BeforeAtlasStop=before
    local ok,why=pcall(function()
        H.pause(true)
        H.ready()
        local planner=createPath(b.nodes,b.links,b.cfg,b.closed)
        r.FeatherBinding={cfg=b.cfg,find=planner,handlers=b.handlers,jump=b.jump}
        local navigation=createNavigation({humanoid=b.humanoid,gravity=H.gravity,create=H.navigation,gate=b.gate})
        local follow=createFollow({cfg=b.cfg,find=planner,fallback=navigation,handlers=b.handlers,jump=b.jump,
            begin=function()b.landing();b.state.break1=nil end,
            root=b.root,humanoid=b.humanoid,character=H.character,clock=H.clock,wait=H.wait,
            check=function()if b.state.break1 or b.humanoid().Health<=0 then error("return",0)end end,
            gate=b.gate,call=function(f,target)return f(target)end,
            report=function(target,label)
                local report={State="planning",Destination=label or "destination",Target=tostring(target),StartedAt=H.time(),Revision=5}
                r.Report=report;H.report(report);return report
            end})
        local blocked
        r.Implementation=function(target,label)
            if blocked and blocked.Target==target and blocked.Cannon==b.cfg.vars.cannon and blocked.Jumps==b.cfg.vars.jumpshortcuts
                and H.clock()-blocked.At<15 and (b.root().Position-blocked.Position).Magnitude<8 then
                r.Report={State="waiting-route",Destination=label or "destination",Target=tostring(target),Failure=blocked.Reason,Revision=5}
                H.report(r.Report);H.wait();error("return",0)
            end
            local success,err=pcall(follow,target,label)
            if not success then
                if r.Report then r.Report.State="blocked";r.Report.Failure=tostring(err);r.Report.Position=tostring(b.root().Position)end
                if b.humanoid().Health>0 then b.humanoid():MoveTo(b.root().Position)end
                if err~="return"then
                    blocked={Target=target,Position=b.root().Position,At=H.clock(),Reason=tostring(err),
                        Cannon=b.cfg.vars.cannon,Jumps=b.cfg.vars.jumpshortcuts}
                end
                error("return",0)
            end
            blocked=nil;r.Arrivals+=1;r.LastArrival=r.Report
            return true
        end
        if not r.Original then r.Original=H.hook(b.Target,function(...)return r.Implementation(...)end)end
        assert(type(r.Original)=="function","Native hook did not return its original")
        r.State="installed";r.Revision=5;r.TweenCleanupInstalled=nil
    end)
    if not ok then
        if r.Original and not existing then
            local restored,reason=pcall(H.hook,b.Target,r.Original)
            r.RestoreError=not restored and tostring(reason)or nil
        end
        if existing then r.State="installed";r.MigrationError=tostring(why)
        else r.State="failed";r.Error=tostring(why)end
    end
    local restored,reason=pcall(H.pause,before)
    r.AtlasRestored=restored;r.CleanupError=not restored and tostring(reason)or nil
    assert(ok and restored,r.MigrationError or r.Error or r.CleanupError)
    r.Error=nil;r.MigrationError=nil
    return r
end
