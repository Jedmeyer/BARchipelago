---@enum APLocation
-- Yes these aren't all "locations", but we're calling them that.
local Locations = {
    -- "First" objectives

    -- First T1 Factories
	FIRST_ARM_BOT_FACTORY = "Build First Armada Bot Factory",
    FIRST_COR_BOT_FACTORY = "Build First Cortex Bot Factory",
    FIRST_ARM_VEH_FACTORY = "Build First Armada Vehicle Factory",
    FIRST_COR_VEH_FACTORY = "Build First Cortex Vehicle Factory",
    FIRST_ARM_AIR_FACTORY = "Build First Armada Air Factory",
    FIRST_COR_AIR_FACTORY = "Build First Cortex Air Factory",
    FIRST_ARM_SEA_FACTORY = "Build First Armada Dockyard",
    FIRST_COR_SEA_FACTORY = "Build First Cortex Dockyard",
    FIRST_ARM_HOV_FACTORY = "Build First Armada Hover Factory",
    FIRST_COR_HOV_FACTORY = "Build First Cortex Hover Factory",
    FIRST_ARM_SEA_AIR_FACTORY = "Build First Armada Seaplane Factory",
    FIRST_COR_SEA_AIR_FACTORY = "Build First Cortex Seaplane Factory",
    -- First T2 Factories
	FIRST_ADV_ARM_BOT_FACTORY = "Build First Advanced Armada Bot Factory",
    FIRST_ADV_COR_BOT_FACTORY = "Build First Advanced Cortex Bot Factory",
    FIRST_ADV_ARM_VEH_FACTORY = "Build First Advanced Armada Vehicle Factory",
    FIRST_ADV_COR_VEH_FACTORY = "Build First Advanced Cortex Vehicle Factory",
    FIRST_ADV_ARM_AIR_FACTORY = "Build First Advanced Armada Air Factory",
    FIRST_ADV_COR_AIR_FACTORY = "Build First Advanced Cortex Air Factory",
    FIRST_ADV_ARM_SEA_FACTORY = "Build First Advanced Armada Dockyard",
    FIRST_ADV_COR_SEA_FACTORY = "Build First Advanced Cortex Dockyard",

    FIRST_T3_ARM_FACTORY = "Build First Armada Experimental Gantry",
    FIRST_T3_COR_FACTORY = "Build First Cortex Experimental Gantry",

    -- First Units
    FIRST_ARM_BOT_UNIT = "Build First Armada Bot",
    FIRST_COR_BOT_UNIT = "Build First Cortex Bot",
    FIRST_ARM_VEH_UNIT = "Build First Armada Vehicle",
    FIRST_COR_VEH_UNIT = "Build First Cortex Vehicle",
    FIRST_ARM_AIR_UNIT = "Build First Armada Airplane",
    FIRST_COR_AIR_UNIT = "Build First Cortex Airplane",
    FIRST_ARM_SEA_UNIT = "Build First Armada Ship",
    FIRST_COR_SEA_UNIT = "Build First Cortex Ship",
    FIRST_ARM_HOV_UNIT = "Build First Armada Hover",
    FIRST_COR_HOV_UNIT = "Build First Cortex Hover",
    FIRST_ARM_SEA_AIR_UNIT = "Build First Armada Seaplane Unit",
    FIRST_COR_SEA_AIR_UNIT = "Build First Cortex Seaplane Unit",


    FIRST_ARM_T2_BOT_UNIT = "Build First Armada T2 Bot",
    FIRST_COR_T2_BOT_UNIT = "Build First Cortex T2 Bot",
    FIRST_ARM_T2_VEH_UNIT = "Build First Armada T2 Vehicle",
    FIRST_COR_T2_VEH_UNIT = "Build First Cortex T2 Vehicle",
    FIRST_ARM_T2_AIR_UNIT = "Build First Armada T2 Airplane",
    FIRST_COR_T2_AIR_UNIT = "Build First Cortex T2 Airplane",
    FIRST_ARM_T2_SEA_UNIT = "Build First Armada T2 Ship",
    FIRST_COR_T2_SEA_UNIT = "Build First Cortex T2 Ship",


    FIRST_ARM_T3_UNIT = "Build First Armada T3 Unit",
    FIRST_COR_T3_UNIT = "Build First Cortex T3 Unit",

    -- First Buildings
    FIRST_ARM_T1_DEFENSE = "Build First Armada Defense Building",
    FIRST_COR_T1_DEFENSE = "Build First Cortex Defense Building",
    FIRST_ARM_T1_ECO = "Build First Armada Economy Building",
    FIRST_COR_T1_ECO = "Build First Cortex Economy Building",
    FIRST_ARM_T2_ECO = "Build First Armada T2 Economy Building",
    FIRST_COR_T2_ECO = "Build First Cortex T2 Economy Building",
    FIRST_ARM_AFUS = "Build First Armada Advanced Fusion Reactor",
    FIRST_COR_AFUS = "Build First Cortex Advanced Fusion Reactor",
    FIRST_ARM_FUS = "Build First Armada Fusion Reactor",
    FIRST_COR_FUS = "Build First Cortex Fusion Reactor",
    FIRST_ARM_T2_DEFENSE = "Build First Armada T2 Defense Building",
    FIRST_COR_T2_DEFENSE = "Build First Cortex T2 Defense Building",
    

    -- "Combat" Objectives
    KILL_COR_MEX = "Destroy an enemy Cortex Metal Extractor",
    KILL_ARM_MEX = "Destroy an enemy Armada Metal Extractor",
    KILL_COR_ECO = "Destroy an enemy Cortex Economy Building",
    KILL_ARM_ECO = "Destroy an enemy Armada Economy Building",
    KILL_ARM_UNIT = "Destroy an enemy Armada Unit",
    KILL_COR_UNIT = "Destroy an enemy Cortex Unit",
    KILL_LEG_UNIT = "Destroy an enemy Legion Unit",
    KILL_ARM_FACTORY = "Destroy an enemy Armada Factory",
    KILL_COR_FACTORY = "Destroy an enemy Cortex Factory",
    KILL_LEG_FACTORY = "Destroy an enemy Legion Factory",

    KILL_ARM_COM = "Destroy an enemy Armada Commander",
    KILL_COR_COM = "Destroy an enemy Cortex Commander",
    KILL_LEG_COM = "Destroy an enemy Legion Commander",

    -- "Match" Objectives
    MATCH_SUPREME_8V8_WIN = "Win a match on Supreme, with a total of 16 Commanders",
    MATCH_HYDRA_4FFA_ZOMBIES_WIN = "Be the last Commander standing on Akuma of AT LEAST 4 player FFA of Scavanger Zombies",
    MATCH_SALMIAKKI_8V8_WIN = "Win a match on Salmiakki, with a total of 16 Commanders",    
    MATCH_MEDDITERRANEAN_16FFA_WIN = "Win a match on Medditerranean, with a total of 16 Commanders",
    MATCH_ARM_WIN  = "Win a match starting as Armada",
    MATCH_COR_WIN  = "Win a match starting as Cortex",
    MATCH_1V3_WIN  = "Win a match alone against 3 enemy Commanders",

    -- "Map" Objectives
    SUPREME_FLAG = "Build a Flagship on Supreme",
    SUPREME_MARAS = "Build Marauders on Supreme",

    -- "Meta" Objectives
    META_COM_BOMB = "Destroy an enemy Eco building using the self-destruct ability of a Commander",
    META_COM_DROP = "Transport a Commander using an Air Unit",

    META_GEO_BOMB = "Destroy an enemy Geothermal building using a bomber wing",
    META_FAT_FRONT = "Destroy enemy T1 units using an Armada Fatboy",
    META_GAUNT_FRONT = "Kill an enemy T1 unit with a Gauntlet in the first 5 minutes of a game",
    META_LT_DROP = "Move a Laser Tower using a Air transport",
    META_STUN_NAVY = "Stun an enemy Ship using an EMP Unit",
    META_MAP_MEX_CONTROL = "Control >=65% of the Metal Extractors on a map",
    META_RECLAIM_WRECK = "Reclaim a wreck",
    META_DEFCON_1 = "Detonate a Nuclear Missile on the Map",
    META_AN_REMINDER = "Shoot down a nuclear missile using an Anti-Nuke",
    META_MAX_GREED = "Build 8... 16... a lot... of Advanced Fusion Reactors",

    -- Pack "use" checks: build any unit from the pack. Key is USE_<unlock key>.
    USE_COR_HOV_UNIT_PACK_1 = "Build a unit from Cortex Hover Unit Pack 1",
    USE_COR_HOV_UNIT_PACK_2 = "Build a unit from Cortex Hover Unit Pack 2",

    USE_ARM_HOV_UNIT_PACK_1 = "Build a unit from Armada Hover Unit Pack 1",

    USE_ARM_BOT_UNIT_PACK_1 = "Build a unit from Armada Bot Unit Pack 1",
    USE_ARM_BOT_UNIT_PACK_2 = "Build a unit from Armada Bot Unit Pack 2",
    USE_ARM_BOT_UNIT_PACK_3 = "Build a unit from Armada Bot Unit Pack 3",
    USE_ARM_BOT_UNIT_PACK_4 = "Build a unit from Armada Bot Unit Pack 4",

    USE_ARM_T2_BOT_UNIT_PACK_1 = "Build a unit from Armada T2 Bot Unit Pack 1",
    USE_ARM_T2_BOT_UNIT_PACK_2 = "Build a unit from Armada T2 Bot Unit Pack 2",
    USE_ARM_T2_BOT_UNIT_PACK_3 = "Build a unit from Armada T2 Bot Unit Pack 3",
    USE_ARM_T2_BOT_UNIT_PACK_4 = "Build a unit from Armada T2 Bot Unit Pack 4",
    USE_ARM_T2_BOT_UNIT_PACK_5 = "Build a unit from Armada T2 Bot Unit Pack 5",

    USE_COR_BOT_UNIT_PACK_1 = "Build a unit from Cortex Bot Unit Pack 1",
    USE_COR_BOT_UNIT_PACK_2 = "Build a unit from Cortex Bot Unit Pack 2",
    USE_COR_BOT_UNIT_PACK_3 = "Build a unit from Cortex Bot Unit Pack 3",
    USE_COR_BOT_UNIT_PACK_4 = "Build a unit from Cortex Bot Unit Pack 4",

    USE_COR_T2_BOT_UNIT_PACK_1 = "Build a unit from Cortex T2 Bot Unit Pack 1",
    USE_COR_T2_BOT_UNIT_PACK_2 = "Build a unit from Cortex T2 Bot Unit Pack 2",
    USE_COR_T2_BOT_UNIT_PACK_3 = "Build a unit from Cortex T2 Bot Unit Pack 3",
    USE_COR_T2_BOT_UNIT_PACK_4 = "Build a unit from Cortex T2 Bot Unit Pack 4",
    USE_COR_T2_BOT_UNIT_PACK_5 = "Build a unit from Cortex T2 Bot Unit Pack 5",

    USE_ARM_VEH_UNIT_PACK_1 = "Build a unit from Armada Vehicle Unit Pack 1",
    USE_ARM_VEH_UNIT_PACK_2 = "Build a unit from Armada Vehicle Unit Pack 2",
    USE_ARM_VEH_UNIT_PACK_3 = "Build a unit from Armada Vehicle Unit Pack 3",
    USE_ARM_VEH_UNIT_PACK_4 = "Build a unit from Armada Vehicle Unit Pack 4",

    USE_ARM_T2_VEH_UNIT_PACK_1 = "Build a unit from Armada T2 Vehicle Unit Pack 1",
    USE_ARM_T2_VEH_UNIT_PACK_2 = "Build a unit from Armada T2 Vehicle Unit Pack 2",
    USE_ARM_T2_VEH_UNIT_PACK_3 = "Build a unit from Armada T2 Vehicle Unit Pack 3",
    USE_ARM_T2_VEH_UNIT_PACK_4 = "Build a unit from Armada T2 Vehicle Unit Pack 4",

    USE_COR_VEH_UNIT_PACK_1 = "Build a unit from Cortex Vehicle Unit Pack 1",
    USE_COR_VEH_UNIT_PACK_2 = "Build a unit from Cortex Vehicle Unit Pack 2",
    USE_COR_VEH_UNIT_PACK_3 = "Build a unit from Cortex Vehicle Unit Pack 3",
    USE_COR_VEH_UNIT_PACK_4 = "Build a unit from Cortex Vehicle Unit Pack 4",
    USE_COR_VEH_UNIT_PACK_5 = "Build a unit from Cortex Vehicle Unit Pack 5",

    USE_COR_T2_VEH_UNIT_PACK_1 = "Build a unit from Cortex T2 Vehicle Unit Pack 1",
    USE_COR_T2_VEH_UNIT_PACK_2 = "Build a unit from Cortex T2 Vehicle Unit Pack 2",
    USE_COR_T2_VEH_UNIT_PACK_3 = "Build a unit from Cortex T2 Vehicle Unit Pack 3",
    USE_COR_T2_VEH_UNIT_PACK_4 = "Build a unit from Cortex T2 Vehicle Unit Pack 4",

    USE_COR_AIR_UNIT_PACK_1 = "Build a unit from Cortex Air Unit Pack 1",
    USE_COR_AIR_UNIT_PACK_2 = "Build a unit from Cortex Air Unit Pack 2",
    USE_COR_AIR_UNIT_PACK_3 = "Build a unit from Cortex Air Unit Pack 3",

    USE_COR_T2_AIR_UNIT_PACK_1 = "Build a unit from Cortex T2 Air Unit Pack 1",
    USE_COR_T2_AIR_UNIT_PACK_2 = "Build a unit from Cortex T2 Air Unit Pack 2",
    USE_COR_T2_AIR_UNIT_PACK_3 = "Build a unit from Cortex T2 Air Unit Pack 3",

    USE_ARM_AIR_UNIT_PACK_1 = "Build a unit from Armada Air Unit Pack 1",
    USE_ARM_AIR_UNIT_PACK_2 = "Build a unit from Armada Air Unit Pack 2",
    USE_ARM_AIR_UNIT_PACK_3 = "Build a unit from Armada Air Unit Pack 3",

    USE_ARM_T2_AIR_UNIT_PACK_1 = "Build a unit from Armada T2 Air Unit Pack 1",
    USE_ARM_T2_AIR_UNIT_PACK_2 = "Build a unit from Armada T2 Air Unit Pack 2",
    USE_ARM_T2_AIR_UNIT_PACK_3 = "Build a unit from Armada T2 Air Unit Pack 3",

    USE_ARM_NAV_UNIT_PACK_1 = "Build a unit from Armada Ship Unit Pack 1",
    USE_ARM_NAV_UNIT_PACK_2 = "Build a unit from Armada Ship Unit Pack 2",
    USE_ARM_NAV_UNIT_PACK_3 = "Build a unit from Armada Ship Unit Pack 3",

    USE_ARM_T2_NAV_UNIT_PACK_1 = "Build a unit from Armada T2 Ship Unit Pack 1",
    USE_ARM_T2_NAV_UNIT_PACK_2 = "Build a unit from Armada T2 Ship Unit Pack 2",
    USE_ARM_T2_NAV_UNIT_PACK_3 = "Build a unit from Armada T2 Ship Unit Pack 3",
    USE_ARM_T2_NAV_UNIT_PACK_4 = "Build a unit from Armada T2 Ship Unit Pack 4",

    USE_COR_NAV_UNIT_PACK_1 = "Build a unit from Cortex Ship Unit Pack 1",
    USE_COR_NAV_UNIT_PACK_2 = "Build a unit from Cortex Ship Unit Pack 2",
    USE_COR_NAV_UNIT_PACK_3 = "Build a unit from Cortex Ship Unit Pack 3",

    USE_COR_T2_NAV_UNIT_PACK_1 = "Build a unit from Cortex T2 Ship Unit Pack 1",
    USE_COR_T2_NAV_UNIT_PACK_2 = "Build a unit from Cortex T2 Ship Unit Pack 2",
    USE_COR_T2_NAV_UNIT_PACK_3 = "Build a unit from Cortex T2 Ship Unit Pack 3",
    USE_COR_T2_NAV_UNIT_PACK_4 = "Build a unit from Cortex T2 Ship Unit Pack 4",

    USE_ARM_SEA_AIR_UNIT_PACK_1 = "Build a unit from Armada Seaplane Unit Pack 1",
    USE_ARM_SEA_AIR_UNIT_PACK_2 = "Build a unit from Armada Seaplane Unit Pack 2",
    USE_ARM_SEA_AIR_UNIT_PACK_3 = "Build a unit from Armada Seaplane Unit Pack 3",

    USE_COR_SEA_AIR_UNIT_PACK_1 = "Build a unit from Cortex Seaplane Unit Pack 1",
    USE_COR_SEA_AIR_UNIT_PACK_2 = "Build a unit from Cortex Seaplane Unit Pack 2",
    USE_COR_SEA_AIR_UNIT_PACK_3 = "Build a unit from Cortex Seaplane Unit Pack 3",

    USE_COR_T3_UNIT_PACK_1 = "Build a unit from Cortex T3 Unit Pack 1",
    USE_COR_T3_UNIT_PACK_2 = "Build a unit from Cortex T3 Unit Pack 2",
    USE_COR_T3_UNIT_PACK_3 = "Build a unit from Cortex T3 Unit Pack 3",

    USE_ARM_T3_UNIT_PACK_1 = "Build a unit from Armada T3 Unit Pack 1",
    USE_ARM_T3_UNIT_PACK_2 = "Build a unit from Armada T3 Unit Pack 2",
    USE_ARM_T3_UNIT_PACK_3 = "Build a unit from Armada T3 Unit Pack 3",

    USE_ARM_DEFENSE_PACK_1 = "Build a unit from Armada Defense Pack 1",
    USE_ARM_DEFENSE_PACK_2 = "Build a unit from Armada Defense Pack 2",

    USE_ARM_T2_DEFENSE_PACK_1 = "Build a unit from Armada T2 Defense Pack 1",
    USE_ARM_T2_DEFENSE_PACK_2 = "Build a unit from Armada T2 Defense Pack 2",

    USE_COR_DEFENSE_PACK_1 = "Build a unit from Cortex Defense Pack 1",
    USE_COR_DEFENSE_PACK_2 = "Build a unit from Cortex Defense Pack 2",

    USE_COR_T2_DEFENSE_PACK_1 = "Build a unit from Cortex T2 Defense Pack 1",
    USE_COR_T2_DEFENSE_PACK_2 = "Build a unit from Cortex T2 Defense Pack 2",

    USE_ARM_T2_ULT_BUILDING_PACK = "Build a unit from Armada T2 Ultimate Buildings Pack",

    USE_COR_T2_ULT_BULIDING_PACK = "Build a unit from Cortex T2 Ultimate Buildings Pack",

}

-- Location names are used as table keys by the goal gadgets, so two keys sharing
-- a name would silently overwrite each other. Fail loudly instead.
do
	local seen = {}
	for key, name in pairs(Locations) do
		if seen[name] then
			error("[AP] Duplicate location name '" .. name .. "' used by " .. seen[name] .. " and " .. key)
		end
		seen[name] = key
	end
end

return setmetatable(Locations, {
	__index = function(_, key)
		error("[AP] Unknown location key: " .. tostring(key), 2)
	end,
	__newindex = function()
		error("[AP] Locations table is read-only", 2)
	end,
})