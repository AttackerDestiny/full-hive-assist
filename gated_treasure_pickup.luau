-- Verified fixed spawn neighborhoods select live token parts, never fabricated destinations.
local M={}
M.routes={
    {id="gold-cave",item="Gold",pos=Vector3.new(83.807,69.477,-142.149),gates={"15 Bee Gate"}},
    {id="star-blender",item="StarJelly",pos=Vector3.new(-436.266,94.315,49.612),gates={"15 Bee Gate","Badge Build Gate"}},
    {id="star-inner-room",item="StarJelly",pos=Vector3.new(-481.066,71.706,-0.260),gates={"15 Bee Gate","Badge Build Gate","Master Room Gate"}},
    {id="star-dapper",item="StarJelly",pos=Vector3.new(524.506,151.902,-411.876),gates={"10 Bee Gate","Dapper Shop"}},
    {id="star-petal-passage",item="StarJelly",pos=Vector3.new(-412.990,19.293,467.024),gates={"35 Bee Gate"}},
    {id="star-gummy-lair",item="StarJelly",pos=Vector3.new(271.973,25294.129,-871.085),gates={"15 Bee Gate"},goo=true},
}
function M.new(H)
    local R={}
    local function verify(route,receipt,s)
        if H.collected(route)~=true then return false end
        if (s.Eggs[receipt.Item]or 0)<receipt.Before+1 then return false end
        for _,id in ipairs(s.Treasures or {})do
            if not table.find(receipt.Treasures,id)then
                receipt.State="verified";receipt.After=s.Eggs[receipt.Item];receipt.Treasure=id;return true
            end
        end
        return false
    end
    function R.step(s)
        local receipts=H.env.FullHiveGatedPickups or {};H.env.FullHiveGatedPickups=receipts
        local active=receipts["star-gummy-lair"]
        local activePending=active and active.Owner==H.owner and active.Job==H.job and active.State~="verified"
        -- An unresolved pickup is the one operation allowed to bypass the
        -- generic pending gate. It must be reconciled in place so the Atlas
        -- lease cannot be released before the Star Jelly receipt is proven.
        if H.disabled()or (H.pending()and not activePending)
            or type(s.Treasures)~="table"or type(s.Eggs)~="table"then return false end
        H.report.TreasurePickups=H.report.TreasurePickups or {}
        for _,route in ipairs(M.routes)do
            local receipt=receipts[route.id]
            if receipt then
                if receipt.Owner==H.owner and receipt.Job==H.job then
                    if receipt.State~="verified" and route.goo then
                        local fresh=H.refresh()
                        if verify(route,receipt,fresh) then
                            H.report.TreasurePickups[route.id]=receipt
                            H.report.AtlasHoldReason=nil
                            H.report.Activity="Collected "..route.item.." treasure"
                            H.release()
                            return true
                        end
                        H.report.TreasurePickups[route.id]=receipt
                        H.report.AtlasHoldReason="Star Jelly pickup unconfirmed; Atlas remains paused"
                        H.report.Activity="Waiting for Star Jelly pickup confirmation"
                        return true
                    end
                    if not verify(route,receipt,s) and H.find(route) then receipt.State="Awaiting uncollected token retry"end
                end
                H.report.TreasurePickups[route.id]=receipt
            end
            local retry=receipt and receipt.Owner==H.owner and receipt.Job==H.job and receipt.State~="verified"
                and H.clock()>=(receipt.RetryAt or 0) and H.find(route)~=nil
            if (not receipt or retry) and H.allowed(route,s)~=true then
                H.report.TreasurePickups[route.id]={State="Waiting for area requirements"}
            elseif not receipt or retry then
                local part=H.find(route)
                if part and route.goo and H.enter then
                    if not H.enter()then H.report.TreasurePickups[route.id]={State="Waiting for Gumdrop portal entry"};return false end
                    part=H.find(route)
                end
                if part then
                    local fresh=H.refresh()
                    if H.disabled()or H.pending()then return false end
                    if H.allowed(route,fresh)==true and H.find(route)==part then
                        local history=receipt and receipt.Attempts or {}
                        if receipt then history[#history+1]={Before=receipt.Before,Treasures=receipt.Treasures,State=receipt.State,Error=receipt.Error}end
                        receipt={Attempts=history,RetryAt=H.clock()+30,Owner=H.owner,Job=H.job,Item=route.item,Before=fresh.Eggs[route.item]or 0,
                            Treasures=table.clone(fresh.Treasures),State="Collecting"}
                        receipts[route.id]=receipt;H.report.TreasurePickups[route.id]=receipt
                        local ok,why=pcall(function()
                            H.report.Activity="Collecting "..route.item.." treasure ("..route.id..")"
                            local moved=H.move(part,true)
                            if moved==false then
                                receipt.State="Awaiting accessible treasure route"
                                return
                            end
                            -- A native arrival is separate from token contact.
                            -- Confirm the actual pickup neighbourhood before
                            -- waiting for the replicated treasure receipt.
                            if H.near then H.near(part)end
                            H.wait(1)
                            if not verify(route,receipt,H.refresh())then receipt.State="Awaiting collection confirmation"end
                        end)
                        H.report.Activity=receipt.State=="verified"and ("Collected "..route.item.." treasure")or "Waiting for treasure collection confirmation"
                        if receipt.State=="verified"then
                            -- Atlas is handed back only after both the token
                            -- disappearance and the server treasure delta are
                            -- proven. An unconfirmed pickup keeps the native
                            -- pause so Atlas cannot reset the character and
                            -- replay the portal entry.
                            H.release()
                        elseif H.report then
                            H.report.AtlasHoldReason="Star Jelly pickup unconfirmed; Atlas remains paused"
                        end
                        if not ok then receipt.State="Awaiting collection reconciliation";receipt.Error=tostring(why)end
                        return true
                    end
                else H.report.TreasurePickups[route.id]={State="Collected or not currently visible"}end
            end
        end
        return false
    end
    return R
end
return M
