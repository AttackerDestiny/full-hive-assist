-- The native Glider can itself be an Accessory. Its steering controller
-- distinguishes flight from the same accessory equipped on the ground.
local function inspect(character)
    local first=character:FindFirstChild("Glider")
    if first==nil then return false end
    if first:IsA("Accessory")~=true then return true end
    local root=character:FindFirstChild("HumanoidRootPart")
    if root and root:FindFirstChild("SteeringVelocity")then return true end
    for _,child in ipairs(character:GetChildren())do
        if child.Name=="Glider" and child:IsA("Accessory")~=true then return true end
    end
    return false
end
return function(character)
    local ok,active=pcall(inspect,character)
    return not ok or active
end
