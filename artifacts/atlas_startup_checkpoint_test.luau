local waits,loads=0,0
local task={wait=function()waits+=1 end}
local _G={}
local function tree(path)return setmetatable({Name=path},{__index=function(_,key)return tree(path.."."..key)end})end
local ReplicatedStorage=tree("ReplicatedStorage")
local game={ReplicatedStorage=ReplicatedStorage}
local gameGui=tree("gameGui")
local gameApi={}
local function require(module)
    loads+=1
    assert(waits==loads*2-1,"Each require must yield before dispatch")
    return setmetatable({},{__index=function()return function()end end})
end
local function secureCall()end
local debug={getupvalue=function()return {}end}
local function getconnections()return {{Function=function()end}}end
-- Cooperative startup budget; retain Atlas game behavior and account checks.
local atlasStartupLastYield = os.clock()
local function atlasStartupCheckpoint(stage, force)
    if force or os.clock() - atlasStartupLastYield >= 0.01 then
        _G.AtlasStartupYieldStatus = _G.AtlasStartupYieldStatus or { Yields = 0 }
        _G.AtlasStartupYieldStatus.Stage = stage
        _G.AtlasStartupYieldStatus.Yields += 1
        task.wait()
        atlasStartupLastYield = os.clock()
    end
end
local function atlasStartupRequire(module)
    atlasStartupCheckpoint("before " .. module.Name, true)
    local result = require(module)
    atlasStartupCheckpoint("after " .. module.Name, true)
    return result
end
gameApi.Setup = function(api)
	api.Events = ReplicatedStorage.Events
	api.Badges = atlasStartupRequire(ReplicatedStorage.Badges)
	api.ItemPackages = atlasStartupRequire(ReplicatedStorage.ItemPackages)
	api.ClientStatCache = atlasStartupRequire(ReplicatedStorage.ClientStatCache)
	api.CyclingShopTools = atlasStartupRequire(ReplicatedStorage.ShopTools.CyclingShopTools)
	api.StickerStack = atlasStartupRequire(ReplicatedStorage.StickerStack)
	api.Quests = atlasStartupRequire(ReplicatedStorage.Quests)
	api.BuffTile = atlasStartupRequire(ReplicatedStorage.Gui.TileDisplay.BuffTile).GetBuffTile
	api.MemoryMatch = atlasStartupRequire(ReplicatedStorage.Gui.MemoryMatch).RegisterTileSelected
	api.LocalCollect = atlasStartupRequire(ReplicatedStorage.Collectors.LocalCollect).Run
	api.LocalPlanters = atlasStartupRequire(ReplicatedStorage.LocalPlanters).CheckForNearbyHarvestablePlanters
	api.MemoryMatchManager = atlasStartupRequire(ReplicatedStorage.MemoryMatchManager).SetActiveGame
	api.ClientMonsterTools = atlasStartupRequire(ReplicatedStorage.ClientMonsterTools).GetSpawnerCooldown
	api.RoboBearGuiClose = atlasStartupRequire(ReplicatedStorage.Gui.RoboBearGui).ClosePromptBox
	api.GateManager = atlasStartupRequire(ReplicatedStorage.GateManager).UpdateGateColors
	api.Blender = atlasStartupRequire(ReplicatedStorage.BlenderRecipes).Get
	api.EggTypes = atlasStartupRequire(ReplicatedStorage.EggTypes).GetTypes
	api.StatReqs = atlasStartupRequire(ReplicatedStorage.StatReqs).Check
	api.BeeMutations = atlasStartupRequire(ReplicatedStorage.BeeStats.BeeMutations)
	api.Amulets = atlasStartupRequire(game.ReplicatedStorage.Amulets).ModsDescription
	api.StatModifiers = atlasStartupRequire(ReplicatedStorage.StatModifiers).Description
	api.BeeStatMods = atlasStartupRequire(ReplicatedStorage.BeeStats.BeeStatMods).GetType
	api.WaxTypes = atlasStartupRequire(game.ReplicatedStorage.WaxTypes).ByID
	local activatables = ReplicatedStorage.Activatables
	api.Hives = atlasStartupRequire(activatables.Hives).ButtonEffect
	api.NPCs = atlasStartupRequire(activatables.NPCs).ButtonEffect
	api.Shops = atlasStartupRequire(activatables.Shops).ButtonEffect
	api.Toys = atlasStartupRequire(activatables.Toys).ButtonEffect
	api.ToysText = atlasStartupRequire(activatables.Toys).ButtonText
	secureCall(api.LocalCollect)

	if type(debug.getupvalue(api.LocalPlanters, 1)) ~= "table" then
		error("debug.getupvalue failed")
	end

	if not getconnections(gameGui.Dialog.ButtonOverlay.MouseButton1Click)[1].Function then
		error("getconnections failed")
	end
end


gameApi.Setup(gameApi)
assert(loads==27 and waits==54,"All 27 native modules must yield before and after")
assert(_G.AtlasStartupYieldStatus.Yields==54,"Progress records actual checkpoints")
local before=waits
atlasStartupCheckpoint("UI",false)
assert(waits==before,"Small UI steps do not yield unconditionally")
atlasStartupLastYield=-100
atlasStartupCheckpoint("UI",false)
assert(waits==before+1,"Accumulated UI work releases scheduler budget")
print("Atlas startup patch PASS: 27 module loads, 54 checkpoints, bounded UI yielding")
