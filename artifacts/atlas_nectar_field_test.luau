local function atlasNectarFarmField(planters, available)
    if type(planters) ~= "table" or type(available) ~= "table" then return nil end
    for _, planter in ipairs(planters) do
        if type(planter) == "table" and type(planter.field) == "string" and available[planter.field] then
            return planter.field
        end
    end
    return nil
end
assert(atlasNectarFarmField({}, { ["Pine Tree Forest"]=true })==nil)
assert(atlasNectarFarmField(nil,{})==nil)
assert(atlasNectarFarmField({{field="Locked"},{field="Bamboo Field"}}, { ["Bamboo Field"]=true })=="Bamboo Field")
assert(atlasNectarFarmField({false,{field=5},{field="Pine Tree Forest"},{field="Bamboo Field"}}, { ["Pine Tree Forest"]=true,["Bamboo Field"]=true })=="Pine Tree Forest")
assert(atlasNectarFarmField({{field="Pine Tree Forest"}}, {})==nil)
print("Nectar planter field selection PASS: empty/malformed/locked/ordered actual records")

local cfg={planters={enabled=true,method="Nectar",nectar={farmfield=true}}}
local tracked={planters={{field="Bamboo Field"}}};local availableFields={["Bamboo Field"]=true}
local selected;local function setField(field)selected=field end
local function farmStep()
if not (not cfg.planters.enabled or cfg.planters.method ~= "Nectar" or not cfg.planters.nectar.farmfield) then
					local fieldName = atlasNectarFarmField(tracked.planters, availableFields)
                    if fieldName then setField(fieldName) end
				end

				
end
farmStep();assert(selected=="Bamboo Field","Nectar farm uses actual tracked planter")
for _,off in ipairs({"toggle","method","farmfield"})do
 selected=nil;cfg.planters.enabled=off~="toggle";cfg.planters.method=off=="method"and"Manual"or"Nectar";cfg.planters.nectar.farmfield=off~="farmfield"
 farmStep();assert(selected==nil,"Disabled/non-Nectar farm preserves field")
end
print("Nectar actual farm gate PASS")
