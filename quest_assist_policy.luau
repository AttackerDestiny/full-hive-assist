-- Only explicitly requested quest/objective pairs. Counts come from Quests.GetProgression.
local P={rules={
 ["Hive Minded Bias"]={MoonCharm="feed",Stinger="active",Enzymes="active",Oil="active"},
 ["Nature's Lessons"]={MagicBean="field"},["Beans Becoming"]={MagicBean="field"},
 ["Forcefully Friendly"]={FieldDice="active"},["A Breath Of Blue"]={BlueExtract="active",FieldDice="active",Basic="own"},
 ["Beeternity"]={RedExtract="active",Coconut="coconut"},
 ["The Ways Of The Winds / The Wind And Its Ways"]={CloudVial="field",Gold="own"},
 ["Do You Bee-lieve In Magic?"]={["Moon Amulet Generator"]="toy",["Sprout Summoner"]="toy",Honeystorm="toy"}
}}
local caps={MoonCharm=44,Stinger=4,Enzymes=1,Oil=1,MagicBean=1,FieldDice=10,CloudVial=3,Gold=1,Basic=1,RedExtract=5,BlueExtract=5,Coconut=20,
 ["Moon Amulet Generator"]=1,["Sprout Summoner"]=1,Honeystorm=1}
P.hiveRules={
 ["Star Journey 1"]={species="Ninja",tag="Haste",goal=2500},
 ["Star Journey 2"]={species="Shy",tag="Red Boost",goal=5000}
}
function P.hiveRetirements(quests,completed,capacity)
    local retired,evidence={},{}
    for _,name in ipairs(completed or{})do
        local rule=type(name)=="string"and P.hiveRules[name]
        if rule then retired[rule.species]=true;evidence[rule.species]={quest=name,reason="completed-quest",goal=rule.goal}end
    end
    for _,q in ipairs(quests or{})do
        local rule=P.hiveRules[q.name]
        if rule and q.active==true and not retired[rule.species]then
            for _,t in ipairs(q.tasks or{})do
                if t.type=="Collect Tokens"and t.tag==rule.tag and t.goal==rule.goal
                    and type(t.current)=="number"and t.current<math.huge and t.current>=rule.goal and t.current%1==0 then
                    retired[rule.species]=true
                    evidence[rule.species]={quest=q.name,reason="token-objective",current=t.current,goal=rule.goal}
                end
            end
        end
    end
    if retired.Shy and not(type(capacity)=="number"and capacity%1==0 and capacity>=48 and capacity<=50)then
        retired.Shy=nil
        evidence.Shy.RetirementDeferredUntilCapacity=48
    end
    return retired,evidence
end
function P.actions(quests)
    local out={};local reserves={}
    for _,q in ipairs(quests or{})do
        local rule=P.rules[q.name]
        if rule and q.active==true then for _,t in ipairs(q.tasks or{})do
            local mode=rule[t.item or t.toy or(t.type=="Catch Falling Coconuts"and"Coconut")]
            if mode and type(t.current)=="number"and type(t.goal)=="number"and t.current>=0 and t.goal<math.huge and t.current%1==0
                and t.goal%1==0 and t.goal>t.current and t.current<(caps[t.item or t.toy or"Coconut"]or 0) then
                local item=t.item or t.toy or"Coconut"
                local matches=(mode=="toy"and t.type=="Use Toy")or(mode=="coconut"and t.type=="Catch Falling Coconuts")
                    or(mode=="own"and t.type=="Donate To Wind Shrine")or((mode=="active"or mode=="feed"or mode=="field")and t.type=="Use Items")
                if matches then
                    local left=math.ceil(math.min(t.goal,caps[item])-t.current)
                    out[#out+1]={quest=q.name,index=t.index,item=item,mode=mode,remaining=left,current=t.current,goal=t.goal,questKey=q.key}
                    if mode=="feed"then reserves[item]=math.max(reserves[item]or 0,left)end
                end
            end
        end end
    end
    return out,reserves
end
function P.duringSaving(a)
    return a and(a.mode=="field"or a.mode=="active"or a.mode=="coconut")or false
end

P.motherFoods={Treat=true,Strawberry=true,Blueberry=true,SunflowerSeed=true,Pineapple=true}
function P.motherFeeds(quests)
    local out={}
    for _,q in ipairs(quests or{})do if q.active==true and q.npc=="Mother Bear"and type(q.name)=="string"and type(q.key)=="string"then
        for _,t in ipairs(q.tasks or{})do
            if t.type=="Use Items"and P.motherFoods[t.item]and type(t.index)=="number"and t.index>=1 and t.index%1==0
                and type(t.current)=="number"and type(t.goal)=="number"
                and t.current>=0 and t.current%1==0 and t.goal%1==0 and t.goal>t.current and t.goal<=1000000 then
                out[#out+1]={quest=q.name,questKey=q.key,index=t.index,item=t.item,mode="feed",mother=true,
                    current=t.current,goal=t.goal,remaining=t.goal-t.current}
            end
        end
    end end
    return out
end
function P.feedProgressProven(a,count,quests,completed)
    if type(count)~="number"or count<1 or count%1~=0 or (not a.level and count>a.remaining) then return false end
    for _,q in ipairs(quests or{})do if q.name==a.quest and q.key==a.questKey and q.active==true then
        for _,t in ipairs(q.tasks or{})do
            if a.level and t.index==a.index and t.type=="Have Bees" and t.level==a.level then
                return t.goal==a.goal and type(t.current)=="number" and t.current>a.current
            end
            if not a.level and t.index==a.index and t.type=="Use Items"and t.item==a.item then
            return t.goal==a.goal and type(t.current)=="number"and t.current>=a.current+count
        end end
    end end
    for _,q in ipairs(completed or{})do if q==a.quest or type(q)=="table"and q.Name==a.quest then return true end end
    return false
end

function P.sparklesTokenObjective(quests)
    local best
    for _,q in ipairs(quests or{})do
        if q.active==true then
            for _,t in ipairs(q.tasks or{})do
                if t.type=="Collect Tokens"and t.tag=="Sparkles"
                    and type(t.current)=="number"and t.current>=0 and t.current<math.huge
                    and type(t.goal)=="number"and t.goal>0 and t.goal<math.huge
                    and t.current%1==0 and t.goal%1==0 and t.current<t.goal then
                    if not best or t.current/t.goal<best.current/best.goal then
                        best={quest=q.name,index=t.index,current=t.current,goal=t.goal}
                    end
                end
            end
        end
    end
    return best
end

function P.motherLevelTarget(quests,cells,levelBond,treatValue,treatMultiplier)
    local objective
    for _,q in ipairs(quests) do
        if q.active and q.npc=="Mother Bear" then
            for _,t in ipairs(q.tasks) do
                if t.type=="Have Bees" and type(t.level)=="number" and t.level%1==0 and t.level>=2 and t.level<=10
                    and type(t.current)=="number" and type(t.goal)=="number" and t.goal<=50 and t.current<t.goal
                    and (not objective or t.level>objective.level) then
                    objective={quest=q.name,questKey=q.key,index=t.index,level=t.level,mother=true,
                        mode="feed",item="Treat",current=t.current,goal=t.goal}
                end
            end
        end
    end
    if not objective then return nil end
    local threshold=levelBond(objective.level)
    if not (type(threshold)=="number" and threshold>0 and threshold<math.huge
        and type(treatMultiplier)=="number" and treatMultiplier>0 and treatMultiplier<math.huge) then return objective end
    local best
    for _,c in ipairs(cells) do
        local bee=c.bee
        if type(bee.Lvl)=="number" and bee.Lvl>=1 and bee.Lvl<objective.level
            and type(bee.Bond)=="number" and bee.Bond>=0
            and (not best or bee.Lvl>best.bee.Lvl or bee.Lvl==best.bee.Lvl and bee.Bond>best.bee.Bond) then
            best=c
        end
    end
    if not best or best.bee.Bond>=threshold then return objective end
    local base=treatValue(best.bee.Type)
    if not (type(base)=="number" and base>0 and base<math.huge) then return objective end
    local bond=threshold-best.bee.Bond
    return objective,{x=best.x,y=best.y,bee=best.bee,bond=bond,treats=math.ceil(bond/(base*treatMultiplier))}
end
function P.motherComplete(completed,quests)
    if type(completed)~="table" then return false end
    return table.find(completed,"The Family Final")~=nil
end
function P.viciousFeedProven(r,s,owner,job)
    local b=type(r)=="table"and r.FeedBefore
    if type(b)~="table"or b.Kind~="vicious-feed"or r.Owner~=owner or r.Job~=job
        or r.Name~="ConstructHiveCellFromEgg"or r.Item~="Treat"or r.X~=b.X or r.Y~=b.Y
        or r.Amount~=b.Amount or type(b.Amount)~="number"or b.Amount<=0 or b.Amount%1~=0
        or type(b.Treats)~="number"or b.Treats<b.Amount or type(b.Cells)~="table"
        or type(s)~="table"or type(s.Eggs)~="table"or type(s.Eggs.Treat)~="number"
        or s.Eggs.Treat<b.Treats-b.Amount or type(s.Honeycomb)~="table"then return false end
    local found,count=0,0
    for _,col in pairs(s.Honeycomb)do for _ in pairs(col)do count+=1 end end
    if count~=#b.Cells then return false end
    for _,c in ipairs(b.Cells)do
        local old=c.bee
        local now=(s.Honeycomb["x"..c.x]or{})["y"..c.y]
        if not old or not now or not old.Birth or old.Birth~=now.Birth or old.Type~=now.Type then return false end
        local a,t=old.Traits or{},now.Traits or{}
        if #a~=#t then return false end
        for _,trait in ipairs(a)do if not table.find(t,trait)then return false end end
        if c.x==b.X and c.y==b.Y then
            if old.Type~="Vicious"or type(old.Lvl)~="number"or old.Lvl>=12
                or now.Lvl~=12 or type(old.Bond)~="number"or type(now.Bond)~="number"or now.Bond<=old.Bond then return false end
            found+=1
        end
    end
    return found==1
end
function P.viciousTarget(complete,cells,owned,threshold,multiplier)
    if complete~=true or type(owned)~="number" or owned<0 or owned%1~=0
        or type(threshold)~="number" or threshold~=threshold or threshold<=0 or threshold==math.huge
        or type(multiplier)~="number" or multiplier~=multiplier or multiplier<=0 or multiplier==math.huge then return nil end
    local target
    for _,c in ipairs(cells) do if c.bee.Type=="Vicious" then
        if target then return nil end
        target=c
    end end
    local b=target and target.bee
    if not b or type(b.Lvl)~="number" or b.Lvl%1~=0 or b.Lvl<1 or b.Lvl>25
        or type(b.Bond)~="number" or b.Bond~=b.Bond or b.Bond<0 or b.Bond==math.huge or not b.Birth then return nil end
    if b.Lvl>=12 then return {ready=true,x=target.x,y=target.y,bee=b} end
    if b.Bond>=threshold then return nil end
    local needed=math.ceil((threshold-b.Bond)/(10*multiplier))
    if owned<needed then return nil,{held=owned,required=needed,level=b.Lvl,x=target.x,y=target.y,bee=b} end
    return {x=target.x,y=target.y,bee=b,amount=needed}
end
return P
