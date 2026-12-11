-- Read the native RewardsPopUp.Show offer without hooks, text parsing or GC scans.
local M={}
function M.read(frame,values,description,getGroup)
    if not frame or frame.Visible~=true or type(values)~="table"then return nil end
    local body=frame:FindFirstChild("AmuletFrame")
    local title=body and body:FindFirstChild("Title")
    local text=body and body:FindFirstChild("InfoNew")
    if not body or body.Visible~=true or not title or not text then return nil end
    local found,group
    for _,value in pairs(values)do
        if type(value)=="table"and rawget(value,"Category")=="Amulet"and rawget(value,"Type")==title.Text
            and type(rawget(value,"Mods"))=="table"then
            local ok,desc=pcall(description,value)
            local grouped,g=pcall(getGroup,value.Type)
            if ok and desc==text.Text and grouped and(g=="King Beetle"or g=="Ant"or g=="Moon"or g=="Star")then
                if found and found~=value then return nil,"Ambiguous native amulet popup"end
                found,group=value,g
            end
        end
    end
    return found,group
end
return M
