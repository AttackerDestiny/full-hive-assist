return function(create)
 local passed=0;local function check(v,m)assert(v,m);passed+=1 end
 local e={};local hive,platform={},{};local phase='Idle';local text='Make Honey';local pollen=100;local sent=0;local near=true
 local step=create({env=e,owner=1,job='job',clock=function()return 5 end,
  facts=function()return{hive=hive,platform=platform,phase=phase,pollen=pollen,balloon=0}end,
  prompt=function()return text end,search=function()return near and platform or nil end,fire=function(p)assert(p==platform);sent+=1 end})
 near=false;check(step()=='needs-position'and sent==0,'No native command outside the actual hive interaction area')
 near=true;check(step()=='pending'and sent==1,'One native command creates its durable receipt before dispatch')
 for _=1,100 do check(step()=='pending'and sent==1,'Slow server acknowledgement cannot replay conversion')end
 text='Stop Making Honey';phase='MakingHoney';check(step()=='making'and e.WallahiHiveConversionReceipt.State=='verified'and sent==1,'Native server phase/prompt confirms conversion')
 text='Make Honey';phase='Idle';check(step()=='pending'and sent==2,'Only a confirmed completed command permits a genuinely new conversion')
 pollen=0;check(step()=='empty'and sent==2,'Actually empty stock finishes observation without another command')
 e.WallahiHiveConversionReceipt={Owner=2,Job='job',Hive=hive,State='sent'};check(not pcall(step)and sent==2,'A foreign unresolved receipt fails closed')
 return{passed=passed}
end
