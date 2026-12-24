-- One owned-food feed, at the hive, for a freshly revalidated quest objective.
return function(H)
    return function(a,s)
        if H.blocked()then return false end
        local function amount(objective,stats)
            return math.min(objective.remaining,math.max(0,H.available(stats,objective)))
        end
        if amount(a,s)<1 then return false end
        H.move(H.hiveFloor());H.near(H.hiveFloor())
        s=H.refresh()
        if H.blocked()then H.release();return false end
        local current=H.match(s,a)
        if not current then H.release();return false end
        local count=amount(current,s)
        if count<1 or count%1~=0 then H.release();return false end
        local cells=H.cells(s);local chosen
        for _,c in ipairs(cells)do
            if c.bee and c.bee.Birth~=nil and type(c.bee.Type)=="string"
                and(not chosen or(c.bee.Lvl or 0)<(chosen.bee.Lvl or 0))then chosen=c end
        end
        if not chosen then H.release();return false end
        local c=chosen;local before={Kind="quest-feed",Quest=a.quest,QuestKey=a.questKey,Objective=a.index,
            Item=a.item,Stock=s.Eggs[a.item],Amount=count,X=c.x,Y=c.y,Birth=c.bee.Birth,Type=c.bee.Type,
            Gifted=table.find(c.bee.Traits or{},"Gifted")~=nil,Current=current.current,Goal=current.goal}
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
            and H.proven(current,count,fresh),"Quest feeding uncertain; receipt retained; no retry")
        receipt.Kind="quest-feed";receipt.Quest=a.quest;receipt.Objective=a.index
        H.finish(receipt,fresh);H.release();return true
    end
end
