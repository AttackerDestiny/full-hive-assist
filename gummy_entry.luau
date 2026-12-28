-- Native Gumdrop portal; no long flight, direct teleport call or uncertain retry.
return function(H)
    local function freshTouch(part,baseline,stamp)
        if type(stamp)~="number"or stamp<=baseline then return end
        local age=H.serverTime()-stamp
        if age>=0 and age<2 and H.ready(part) then return stamp end
    end
    local function contact(part,before)
        H.land(part)
        before=before or H.refresh()
        local baseline=(before.Transient or{}).GummyBeeTouchTime or 0
        if type(baseline)~="number"or H.pending()or not H.jump(part) then return end
        -- GummyBeeTouchTime is fresh on the server while ClientStatCache can
        -- still hold the previous visit. Read once after physical contact.
        if H.pending()or not H.ready(part)then return end
        local current=H.refresh()
        local stamp=(current.Transient or{}).GummyBeeTouchTime
        if H.pending()or not H.allowed(current)or not freshTouch(part,baseline,stamp)then return end
        return stamp,baseline,current
    end
    local function enter()
        assert(not H.pending(),"Unresolved request before Gummy Lair entry")
        local previous=H.env.FullHiveGummyEntryReceipt
        assert(not previous or previous.State=="verified","Earlier Gumdrop entry needs reconciliation")
        if H.inside()then return true end
        local s=H.refresh()
        if not H.allowed(s)or (s.Eggs.Gumdrops or 0)<1 then return false end
        local part=H.part();if not part then return false end
        if H.move(part)==false then return false end
        H.near(part)
        s=H.refresh()
        if not H.allowed(s)or (s.Eggs.Gumdrops or 0)<1 or H.pending()then H.release();return false end
        local touch,baseline,current=contact(part,s)
        if not touch or current.Eggs.Gumdrops~=s.Eggs.Gumdrops or not H.canActivate()
            or H.pending()or H.stock()~=s.Eggs.Gumdrops or not freshTouch(part,baseline,touch)then H.release();return false end
        H.near(part)
        local receipt={Kind="gummy-lair-entry",Owner=H.owner,Job=H.job,Before=s.Eggs.Gumdrops,State="pending",TouchTime=touch}
        H.env.FullHiveGummyEntryReceipt=receipt
        H.env.FullHiveUncertain=receipt;H.env.FullHivePending=receipt
        local ok,err=pcall(H.fire)
        if H.env.FullHivePending==receipt then H.env.FullHivePending=nil end
        assert(ok,"Gumdrop entry request uncertain: "..tostring(err))
        -- Watch local replication first. A delayed transfer must not turn
        -- into repeated stats requests or a second activation.
        local deadline=H.clock()+35
        while H.clock()<deadline do
            H.wait(0.25)
            if H.inside()then
                local after=H.refresh()
                if after.Eggs.Gumdrops~=receipt.Before-1 or not H.inside()then break end
                assert(H.env.FullHiveUncertain==receipt,"Gumdrop entry receipt changed")
                receipt.State="verified";receipt.After=after.Eggs.Gumdrops
                H.env.FullHiveUncertain=nil;return true
            end
        end
        error("Gumdrop entry unconfirmed; receipt retained without retry",0)
    end
    return enter,contact
end
