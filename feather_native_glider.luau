-- A cosmetic Accessory can share the flight model's name. Never let it
-- mask another child, and keep movement blocked if inspection fails.
local function inspect(character)
    local first=character:FindFirstChild("Glider")
    if first==nil then return false end
    if first:IsA("Accessory")~=true then return true end
    for _,child in ipairs(character:GetChildren())do
        if child.Name=="Glider" and child:IsA("Accessory")~=true then return true end
    end
    return false
end
return function(character)
    local ok,active=pcall(inspect,character)
    return not ok or active
end
