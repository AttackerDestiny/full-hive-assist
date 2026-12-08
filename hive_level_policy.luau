-- Whole-hive funding and immutable feeding receipts. No services or remotes.
local P={}
local function number(n)return type(n)=="number"and n==n and n>=0 and n<math.huge end
local function integer(n)return number(n)and n%1==0 end
function P.treatCost(amount,bought)
    if not integer(amount)or not integer(bought)then return nil end
    local discounted=math.min(amount,math.max(0,99-bought))
    return discounted*(2*bought+discounted+1)*50+(amount-discounted)*10000
end
function P.plan(s,cells,capacity,threshold,value,multiplier,reserve)
    if capacity~=50 or #cells~=50 then return {active=false}end
    local p={active=true,target=15,bees={},treats=0,bond=0,multiplier=multiplier}
    if not number(threshold)or threshold<=0 or not number(multiplier)or multiplier<=0 then p.error="Bond data unavailable";return p end
    for _,c in ipairs(cells)do
        local b=c.bee
        if not b or not integer(b.Lvl)or b.Lvl<1 or not number(b.Bond)then p.error="Bee bond data unavailable";return p end
        if b.Lvl<15 then
            local v=value(b.Type)
            if not number(v)or v<=0 then p.error="Treat bond value unavailable";return p end
            local bond=math.max(0,threshold-b.Bond)
            if bond<=0 then p.error="Bee level/bond needs synchronization";return p end
            local treats=math.ceil(bond/(v*multiplier))
            p.bees[#p.bees+1]={x=c.x,y=c.y,bee=b,bond=bond,treats=treats}
            p.treats+=treats;p.bond+=bond
        end
    end
    table.sort(p.bees,function(a,b)if a.treats~=b.treats then return a.treats<b.treats end;if a.x~=b.x then return a.x<b.x end;return a.y<b.y end)
    p.complete=#p.bees==0
    local owned=s.Eggs and s.Eggs.Treat or 0
    local history=s.Totals and s.Totals.Purchases and s.Totals.Purchases.Eggs
    local bought=history and(history.Treat or 0)or 100
    if not integer(owned)or not integer(bought)or not number(s.Honey)or not number(reserve)then p.error="Treat funding data unavailable";return p end
    p.owned=owned;p.missing=math.max(0,p.treats-owned);p.cost=P.treatCost(p.missing,bought)
    p.affordable=s.Honey>=p.cost+reserve
    return p
end
local function gifted(b)return table.find(b.Traits or{},"Gifted")~=nil end
function P.capture(s,cells,cell,amount,threshold)
    local before={Kind="hive-level-feed",Treats=s.Eggs.Treat or 0,Amount=amount,X=cell.x,Y=cell.y,Threshold=threshold,Cells={}}
    for _,c in ipairs(cells)do before.Cells[c.x..","..c.y]={Type=c.bee.Type,Birth=c.bee.Birth,Gifted=gifted(c.bee),Lvl=c.bee.Lvl,Bond=c.bee.Bond}end
    return before
end
function P.validate(before,remaining,accepted,comb,fresh)
    if not integer(before.Amount)or before.Amount<1 or not before.Cells[before.X..","..before.Y]then return false end
    if accepted~=true or not integer(remaining)or remaining~=before.Treats-before.Amount
        or type(comb)~="table"or not fresh.Eggs or fresh.Eggs.Treat~=remaining or fresh.UnlockedCells~=50 then return false end
    local count=0
    for _,col in pairs(fresh.Honeycomb or{})do for _ in pairs(col)do count+=1 end end
    if count~=50 then return false end
    for k,b in pairs(before.Cells)do
        local x,y=k:match("^(%d+),(%d+)$")
        local a=(fresh.Honeycomb["x"..x]or{})["y"..y];local r=(comb["x"..x]or{})["y"..y]
        if not a or not r or a.Type~=b.Type or r.Type~=b.Type or a.Birth~=b.Birth or r.Birth~=b.Birth
            or b.Gifted and(not gifted(a)or not gifted(r))then return false end
        if tonumber(x)==before.X and tonumber(y)==before.Y then
            if not number(a.Bond)or a.Bond<before.Threshold or not number(a.Lvl)or a.Lvl<15
                or not number(r.Lvl)or r.Lvl<15 then return false end
        end
    end
    return true
end
return P
