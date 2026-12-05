-- Direct, one-time treasure pickup. No token settings, teleport or item remote.
local M={}
function M.new(H)
    local R={}
    local function collected(s)
        return type(s.Treasures)=="table" and table.find(s.Treasures,"UnderStage")~=nil
    end
    function R.step(s,gear)
        local receipt=H.env.FullHiveDiamondPickupReceipt
        if receipt then
            if receipt.Owner~=H.owner or receipt.Job~=H.job then
                H.report.DiamondPickup={State="Foreign receipt; review required"};return false
            end
            if collected(s) and (s.Eggs.Diamond or 0)>=receipt.Before+1 then
                receipt.State="verified";receipt.After=s.Eggs.Diamond
                H.report.DiamondPickup=receipt;return false
            end
            H.report.DiamondPickup=receipt;return false
        end
        if gear~="Diamond Mask"or H.disabled() or H.pending() then return false end
        if type(s.Treasures)~="table"or type(s.Eggs)~="table"or type(s.Eggs.Diamond or 0)~="number"then return false end
        if collected(s)or (s.Eggs.Diamond or 0)>=5 then return false end
        if H.allowed(s)~=true then H.report.DiamondPickup={State="Waiting for 30 Bee Gate"};return false end
        local part=H.find()
        if not part then H.report.DiamondPickup={State="Waiting for visible Diamond Egg token"};return false end
        local fresh=H.refresh()
        if H.disabled()or H.pending()or collected(fresh)or (fresh.Eggs.Diamond or 0)>=5
            or H.allowed(fresh)~=true or H.find()~=part then return false end
        receipt={Owner=H.owner,Job=H.job,Before=fresh.Eggs.Diamond or 0,State="Collecting Diamond Egg"}
        H.env.FullHiveDiamondPickupReceipt=receipt;H.report.DiamondPickup=receipt
        local ok,why=pcall(function()
            H.move(part,true)
            H.wait(0.5)
            local after=H.refresh()
            if collected(after)and (after.Eggs.Diamond or 0)>=receipt.Before+1 then
                receipt.State="verified";receipt.After=after.Eggs.Diamond
            else receipt.State="Awaiting server collection confirmation"end
        end)
        H.release()
        if not ok then receipt.State="Awaiting collection reconciliation";receipt.Error=tostring(why)end
        return true
    end
    return R
end
return M
