-- Observe real statue contact; a collidable part need not overlap the character.
return function(H)
 local character=H.character()
 local touchedAt
 local function own(part)
  return part and part:IsDescendantOf(character)
 end
 local connection=H.model.Touched:Connect(function(part)
  if own(part)then touchedAt=H.clock()end
 end)
 local ok,ready=pcall(function()
  H.move();H.jump()
  local deadline=H.clock()+10
  while H.clock()<deadline do
   assert(H.character()==character and H.healthy(),'Gummy approach character changed')
   if H.model.CanTouch then
    for _,part in ipairs(H.model:GetTouchingParts())do
     if own(part)then touchedAt=H.clock();break end
    end
    if touchedAt and H.clock()-touchedAt<1 then return true end
   end
   H.wait()
  end
  return false
 end)
 connection:Disconnect()
 if not ok then error(ready,0)end
 return ready
end
