-- One owned-food feed, at the hive, for a freshly revalidated quest objective.
return function(H)
    return function(a,s)
        if H.blocked()then return false end
        local function plan(action,stats)
            local count=action.remaining or 0
            local chosen,goal
            if action.mother and action.item=="Treat" and H.level then
                local target,quantity
                goal,target,quantity=H.level(stats)
                if action.level and (quantity or not goal or action.index~=goal.index or action.level~=goal.level) then return end
                if goal then
                    if not target or action.quest~=goal.quest or action.questKey~=goal.questKey then return end
                    chosen=target
                    -- One batch can advance both the food counter and the bee's level.
                    count=math.max(count,target.treats)
                end
            end
            local available=H.available(stats,action)
            if type(available)~="number" or not(available>=1) then return end
            if not action.mother then count=math.min(count,available) end
            if count<1 or count%1~=0 or count>available or count>(stats.Eggs[action.item]or 0) then return end
            -- Publish the effective stock threshold for the passive information
            -- watcher. `available` already excludes reserved food, so the
            -- planner wakes when the owned stock can cover those reservations
            -- plus this complete batch. This is read-only and never authorizes
            -- a partial feed.
            if H.goal then
                H.goal(action.item,count,available,stats.Eggs[action.item]or 0)
            end
            if not chosen then
                for _,c in ipairs(H.cells(stats))do
                    local b=c.bee
                    if b and b.Birth~=nil and type(b.Type)=="string"then
                        if action.mother then
                            if type(b.Lvl)=="number" and type(b.Bond)=="number" and b.Bond>=0
                                and (not chosen or b.Lvl>chosen.bee.Lvl or b.Lvl==chosen.bee.Lvl and b.Bond>chosen.bee.Bond) then chosen=c end
                        elseif not chosen or (b.Lvl or 0)<(chosen.bee.Lvl or 0) then chosen=c end
                    end
                end
            end
            if not chosen or chosen.bee.Birth==nil or type(chosen.bee.Type)~="string" then return end
            local b=chosen.bee
            return {x=chosen.x,y=chosen.y,birth=b.Birth,name=b.Type,gifted=table.find(b.Traits or{},"Gifted")~=nil,
                bond=b.Bond,count=count,goal=goal}
        end
        local initial
        if a.mother then
            initial=plan(a,s)
            if not initial then return false end
        elseif H.available(s,a)<1 then return false end
        H.move(H.hiveFloor());H.near(H.hiveFloor())
        s=H.refresh()
        if H.blocked()then H.release();return false end
        local current=a.level and a or H.match(s,a)
        local c=current and plan(current,s)
        if not c or current.goal~=a.goal then H.release();return false end
        if initial then
            local g,h=initial.goal,c.goal
            if c.x~=initial.x or c.y~=initial.y or c.birth~=initial.birth or c.name~=initial.name or c.gifted~=initial.gifted
                or (g~=nil)~=(h~=nil) or g and (g.index~=h.index or g.level~=h.level or g.goal~=h.goal) then
                H.release();return false
            end
        end
        if a.level then current=c.goal end
        local count=c.count
        local before={Kind="quest-feed",Quest=a.quest,QuestKey=a.questKey,Objective=a.index,
            Item=a.item,Stock=s.Eggs[a.item],Amount=count,X=c.x,Y=c.y,Birth=c.birth,Type=c.name,
            Gifted=c.gifted,Current=current.current,Goal=current.goal,Bond=c.bond,LevelObjective=c.goal}
        H.near(H.hiveFloor());H.paused()
        if H.blocked()then H.release();return false end
        before.Position=H.position and H.position()or nil
        before.HivePosition=H.hivePosition and H.hivePosition()or nil
        local remaining,accepted=H.invoke(before,c.x,c.y,a.item,count,false)
        local receipt=assert(H.receipt(),"Quest feed receipt unavailable")
        local fresh=H.refresh();local after=(fresh.Honeycomb["x"..c.x]or{})["y"..c.y]
        assert(accepted and remaining==before.Stock-count and fresh.Eggs[a.item]==remaining
            and after and after.Birth==before.Birth and after.Type==before.Type
            and(not before.Gifted or table.find(after.Traits or{},"Gifted"))
            and (not c.goal or type(after.Lvl)=="number" and after.Lvl>=c.goal.level
                and type(after.Bond)=="number" and after.Bond>before.Bond and H.proven(c.goal,count,fresh))
            and (current.level or H.proven(current,math.min(count,current.remaining),fresh)),"Quest feeding uncertain; receipt retained; no retry")
        receipt.Kind="quest-feed";receipt.Quest=a.quest;receipt.Objective=a.index
        H.finish(receipt,fresh);H.release();return true
    end
end
