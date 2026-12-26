-- One native hive conversion command, followed by passive server-state observation.
return function(H)
 return function()
  local fact=assert(H.facts(),'Hive conversion facts unavailable')
  assert(fact.hive and fact.platform,'Owned hive is unavailable')
  local text,_,disabled=H.prompt(fact.platform)
  local receipt=H.env.WallahiHiveConversionReceipt
  if receipt and(receipt.State=='sent'or receipt.State=='uncertain')then
   assert(receipt.Owner==H.owner and receipt.Job==H.job and receipt.Hive==fact.hive,'Unresolved conversion belongs to another hive/session')
   if text=='Stop Making Honey'then receipt.State='verified';receipt.ObservedAt=H.clock();return 'making'end
   if fact.pollen<=0 and fact.balloon<=0 then receipt.State='complete';receipt.ObservedAt=H.clock();return 'empty'end
   return 'pending'
  end
  if text=='Stop Making Honey'then return 'making'end
  if text=='To Make Honey, Collect Pollen From Flower Fields'then return 'empty'end
  if text~='Make Honey'or disabled==true then return 'unavailable'end
  if H.search()~=fact.platform then return 'needs-position'end
  receipt={Owner=H.owner,Job=H.job,Hive=fact.hive,State='sent',SentAt=H.clock(),BeforePhase=fact.phase,BeforePollen=fact.pollen}
  H.env.WallahiHiveConversionReceipt=receipt
  local ok,why=pcall(H.fire,fact.platform)
  if not ok then receipt.State='uncertain';receipt.Error=tostring(why);error('Native conversion command outcome is unknown; no replay',0)end
  return 'pending'
 end
end
