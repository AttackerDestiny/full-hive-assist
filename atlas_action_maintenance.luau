-- Update exact live native functions. Never dispatch a toy or Gumdrop during installation.
return function(H,gummyFactory)
    local e=H.env;local r=e.FeatherAtlasActionMaintenance
    if r then
        assert(r.Owner==H.player.UserId and r.Job==H.job,"Native action maintenance owner changed")
        assert(r.State=="installed","Earlier native action installation needs review")
        return r
    end
    local patch=assert(H.patch,"Verified native walking metadata unavailable")
    assert(patch.Owner==H.player.UserId and patch.Job==H.job and patch.State=="installed","Native walking ownership changed")
    local apis=H.tables();local api
    for _,v in ipairs(apis)do if v.ClientStatCache==H.cache then assert(not api,"Multiple native game APIs");api=v end end
    assert(api and type(api.Toys)=="function","Native activatable API unavailable")
    if not r then
    local original=assert(patch.FeatherBinding.handlers["Glue Dispenser"],"Native Gummy handler unavailable")
    local bindings={}
    for _,v in pairs(H.values(original))do
        if type(v)=="function"then
            local name=H.name(v)
            if name==""then assert(not bindings.goTo,"Ambiguous native travel wrapper");bindings.goTo=v
            else bindings[name]=v end
        elseif type(v)=="table"and type(rawget(v,"Use"))=="function"then bindings.inventory=v end
    end
    for _,v in pairs(H.values(patch.Metadata or patch.Original))do
        if type(v)=="function"then local name=H.name(v);if name=="getRootPart"or name=="getHumanoid"then bindings[name]=v end end
    end
    for _,name in ipairs({"goTo","distanceTo","waitForLanding","walkTo","inventory","getRootPart","getHumanoid","disableJumpRequests"})do
        assert(bindings[name],"Missing native Gummy binding: "..name)
    end
    local gummy=gummyFactory(bindings.distanceTo,bindings.goTo,bindings.waitForLanding,bindings.inventory,
        bindings.walkTo,api,H.rs,H.player,H.runService,H.gui,bindings.getRootPart,bindings.getHumanoid,{warn=H.warn},bindings.disableJumpRequests)
    r={Owner=H.player.UserId,Job=H.job,State="installing",At=H.time(),SkippedToys=0}
    e.FeatherAtlasActionMaintenance=r
    local toyOriginal
    toyOriginal=H.hook(api.Toys,function(player,toy,...)
        local part=typeof(toy)=="Instance"and toy:FindFirstChild("Platform")
        if part and part:IsA("ObjectValue")then part=part.Value end
        local root=H.player.Character and H.player.Character:FindFirstChild("HumanoidRootPart")
        if player~=H.player or not part or not part:IsA("BasePart")or not root or(root.Position-part.Position).Magnitude>20 then
            r.SkippedToys+=1;r.LastSkipped=typeof(toy)=="Instance"and toy.Name or"unknown"
            H.warn("[Atlas] Skipped a delayed toy activation away from its platform: "..r.LastSkipped)
            return
        end
        return toyOriginal(player,toy,...)
    end)
    r.ToyOriginal=toyOriginal
    r.GummyOriginal=H.hook(original,gummy)
    end
    r.State="installed"
    return r
end
