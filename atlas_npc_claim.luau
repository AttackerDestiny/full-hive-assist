-- One reachable NPC interaction. No retry loop, timed backoff or alternative route.
return function(H)
    return function(label)
        local npc=H.npc(label)
        local part=npc and npc:FindFirstChild("Platform")
        if not part then return false end
        local alert=part.AlertPos.AlertGui.ImageLabel
        if alert.ImageTransparency~=0 and not(label=="Polar Bear"and not H.visited(label))then return false end
        if not H.access(label,part)then return false end
        H.travel(part.Position,label)
        if(H.position()-part.Position).Magnitude>12 then return false end
        if alert.ImageTransparency~=0 and not(label=="Polar Bear"and not H.visited(label))then return false end
        H.log(label)
        H.activate(npc)
        if not H.dialog.Visible and not H.dialogOpened()then
            H.report(label,"dialog-not-opened");return false
        end
        H.skip(H.dialog,true)
        H.changed()
        H.report(label,H.dialog.Visible and "dialog-still-open"or"dialog-finished")
        return not H.dialog.Visible
    end
end
