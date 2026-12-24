return function(runtime,P)
 local source=assert(runtime:match('(local function eventStarHoney%(s%).-)\nlocal function activeJellyBatch'))
 local make=assert(loadstring('return function(Report,Policy,cells) local Config={AutoPurchase=true,HoneyReserve=100};local Types={};local FeatherWindUI={giftedDiscoveryCount=function()return 38 end};local Packages={GetCost=function()return {Category="Honey",Amount=1000}end};local function fixedShopPackage(item,n,shop)assert(item=="Ticket"and n==500 and shop=="TicketDispenser");return {}end;local function scan()return cells end;local function postStarRebuild()return false end;local progression={inspect=function()return {reserveHoney=200}end};'..source..' return hiveHoneyReserve end'))()
 local r={Progression={DiscoveryPreparation=true}};local c={ {x=1,y=1,bee={Type='Cobalt',Traits={}}} }
 local reserve=make(r,P,c);local s={Eggs={Ticket=605}}
 assert(reserve(s)==1200,'Pack reservation adds to higher-priority gear reserve')
 assert(reserve(s,true)==200,'Event ticket funding excludes its own reservation')
 assert(r.EventStarTreatFunding==nil or r.EventStarTreatFunding.Target=='Cobalt','Funding identifies Cobalt')
 for _,tickets in ipairs({0,1,499})do s.Eggs.Ticket=tickets;assert(reserve(s)==200,'Below500 does not reserve Event ticket honey')end
 for _,tickets in ipairs({500,999})do s.Eggs.Ticket=tickets;assert(reserve(s)==1200,'500..999 reserves exactly one500-ticket pack')end
 r.Progression.ReservedItems={Ticket=1};s.Eggs.Ticket=500
 assert(reserve(s)==200,'Reserved tickets cannot qualify an underfunded Event topup')
 r.Progression.ReservedItems=nil
 s.Eggs.Ticket=1000;assert(reserve(s)==200,'Enough tickets releases honey reservation')
 s.Eggs.Ticket=605;c[1].bee.Traits={'Gifted'};assert(reserve(s)==200,'Gifted Event releases reservation')
 c[1].bee.Traits={};s.Eggs.StarTreat=1;assert(reserve(s)==200,'Owned Star Treat needs no ticket honey')
 return {passed=12}
end
