-- Native adapter for the current QOL Auto Jelly controls.
local M={}
local bees={"Basic","Bomber","Brave","Bumble","Bucko","Bubble","Commander","Cool","Demon","Diamond","Exhausted","Fire","Frosty","Hasty","Honey","Lion","Looker","Music","Ninja","Rage","Rascal","Shy","Stubborn","Tadpole","Tough","Vicious","Vector","Spicy","Precise","Fuzzy","Buoyant","Bear","Festive","Tabby","Cobalt","Puppy","Gummy"}
local modifierNames={"Require Gifted Only","Require Mythic","Require Legendary","Require Mutation","Require Normal","Require Event","Require Rare","Require Epic","Require Common"}
local function find(atlas,name,key)
    local row=atlas.named(name,key)
    if row then return row end
    row=atlas.named(name)
    if row then return row end
    if type(atlas.all)=="function"then
        local rows=atlas.all();if type(rows)=="table"then
            for _,candidate in ipairs(rows)do
                if candidate.Name==name or candidate.Label==name or candidate.Cell and candidate.Cell.Text==name then return candidate end
            end
        end
    end
end
function M.create(atlas)
    assert(atlas and type(atlas.named)=="function"and type(atlas.set)=="function","Atlas Auto Jelly controls unavailable")
    local enabled=find(atlas,"Auto Jelly","autojelly")
    local gifted=find(atlas,"Require Gifted Only","autojelly")
    assert(enabled and gifted,"Auto Jelly controls unavailable")
    local rows={};for _,name in ipairs(bees)do local row=find(atlas,name,"autojelly");if row then rows[name]=row end end
    local function read()
        local selected={};for name,row in pairs(rows)do local cell=row.Cell;local on=cell and cell.Toggled;if type(on)~="boolean"then error("Auto Jelly bee state unavailable",0)end;if on then selected[name]=true end end
        local modifiers={}
        for _,name in ipairs(modifierNames)do
            if name~="Require Gifted Only" then
                local row=find(atlas,name,"autojelly")
                if row then
                    local toggled=row.Cell and row.Cell.Toggled
                    if type(toggled)~="boolean" then error("Auto Jelly modifier state unavailable",0) end
                    modifiers[name]=toggled
                end
            end
        end
        return{selected=selected,enabled=enabled.Cell.Toggled==true,requireGiftedOnly=gifted.Cell.Toggled==true,modifiers=modifiers}
    end
    local function setRow(row,value)atlas.set(row,value)end
    return{read=read,setEnabled=function(v)setRow(enabled,v)end,setRequireGiftedOnly=function(v)setRow(gifted,v)end,
        select=function(name)local row=assert(rows[name],"Auto Jelly bee type unavailable: "..name);setRow(row,true)end,
        unselect=function(name)local row=assert(rows[name],"Auto Jelly bee type unavailable: "..name);setRow(row,false)end}
end
return M
