return function(runtime,P)
 local source=assert(runtime:match('(local function eventStarHoney%(s%).-)\nlocal function activeJellyBatch'))
 local make=assert(loadstring('return function(Report,Policy,cells) local Config={AutoPurchase=true,HoneyReserve=100};local Types={};local FeatherWindUI={giftedDiscoveryCount=function()return 38 end};local Packages={GetCost=function()return {Category="Honey",Amount=1000}end};local function fixedShopPackage(item,n,shop)assert(item=="Ticket"and n==500 and shop=="TicketDispenser");return {}end;local function scan()return cells end;local function postStarRebuild()return false end;local progression={inspect=function()return {reserveHoney=200}end};'..source..' return hiveHoneyReserve end'))()
 local r={Progression={DiscoveryPreparation=true}};local c={ {x=1,y=1,bee={Type='Gummy',Traits={}}} }
 local reserve=make(r,P,c);local s={Eggs={Ticket=605}}
 assert(reserve(s)==1200,'Pack reservation adds to higher-priority gear reserve')
 assert(reserve(s,true)==200,'Event ticket funding excludes its own reservation')
 assert(r.EventStarTreatFunding==nil or r.EventStarTreatFunding.Target=='Gummy','Funding identifies Gummy')
 s.Eggs.Ticket=1000;assert(reserve(s)==200,'Enough tickets releases honey reservation')
 s.Eggs.Ticket=605;c[1].bee.Traits={'Gifted'};assert(reserve(s)==200,'Gifted Event releases reservation')
 c[1].bee.Traits={};s.Eggs.StarTreat=1;assert(reserve(s)==200,'Owned Star Treat needs no ticket honey')
 return {passed=6}
end
