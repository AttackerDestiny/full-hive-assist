local calls={};local cfg={toys={progblender=false}};local locations={blender={Oil=true,Glue=true}}
local count,recipe,speedUp,logPrefix=2,"Glitter",false,"test"
local logger={log=function()end};local function setTimer()end
local function useBlender(item,amount)table.insert(calls,{item,amount})end
local function run(missingIngredients)
for _, missingIngredient in ipairs(missingIngredients) do
				if cfg.toys.progblender then
					logger.log(logPrefix, "Crafting x" .. count, recipe)
					logger.log(logPrefix, "Missing x" .. missingIngredient.Amount, missingIngredient.Type)
				end

				if locations.blender[missingIngredient.Type] then
					useBlender(missingIngredient.Type, missingIngredient.Amount, speedUp, logPrefix)
				end

				setTimer("Blender", os.time() + 15)
				return
end
end
run({{Type="Oil",Amount=3},{Type="Glue",Amount=7}})
assert(#calls==1 and calls[1][1]=="Oil"and calls[1][2]==3,"Blender uses first actual deficit and preserves one-job return")
run({})
assert(#calls==1,"Empty missing list sends no craft")
print("Experimental Blender iterator PASS")
