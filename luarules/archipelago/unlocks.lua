local UnlockTypes = VFS.Include("luarules/archipelago/unlock_types.lua")

---@class APUnlockDef
---@field name string        Display name (AP item name); must be unique
---@field type APUnlockType
---@field units string[]?    UNIT_UNLOCK: unit def names made buildable
---@field metal number?      RESOURCE: metal granted
---@field energy number?     RESOURCE: energy granted
---@field spawn string|table<string,string>?  RESOURCE: unit spawned by the commander, matching its faction (storages get filled).
---                          A suffix ("mstor" -> armmstor/cormstor/legmstor) or a table by faction prefix ({ arm = "armrectr", ... })
---@field max number?        RESOURCE with spawn: at most this many per team per match
---@field event string?      EVENT: id passed to the registered event handler

---@enum APUnlock
-- Yes these aren't all "unlocks", but we're still calling them that.
local Unlocks = {

	-- Factions. Armada is the starting faction (its start set is in always_allowed.lua).
	COR_FACTION = { name = "Cortex Faction", type = UnlockTypes.UNIT_UNLOCK, units = {
		"corhp",   -- Hovercraft Platform
		"corfhp",  -- Naval Hovercraft Platform
		"corch",   -- Construction Hovercraft
		"corsh",   -- Goon (Fast Attack Hovercraft)
		"cormex",  -- Metal Extractor
		"corwin",  -- Wind Turbine
		"cortide", -- Tidal Generator
		"corllt",  -- Guard (Light Laser Tower)
		"corrl",   -- Thistle (Light Anti-Air Tower)
		"corfrt",  -- Slingshot (Floating Anti-Air Tower)
		"cordrag", -- Dragon's Teeth (Wall)
	}},

	-- Hovers. Only 3 packs.
	COR_HOV_UNIT_PACK_1 = { name = "Cortex Hover Unit Pack 1", type = UnlockTypes.UNIT_UNLOCK, units = {"corsnap", "corah"}},
	COR_HOV_UNIT_PACK_2 = { name = "Cortex Hover Unit Pack 2", type = UnlockTypes.UNIT_UNLOCK, units = {"cormh", "corhal"}},
	ARM_HOV_UNIT_PACK_1 = { name = "Armada Hover Unit Pack 1", type = UnlockTypes.UNIT_UNLOCK, units = {"armanac", "armah", "armmh"}},

	-- Cortex Bots
	ARM_BOT_FACTORY = { name = "Armada Bot Lab",          type = UnlockTypes.UNIT_UNLOCK, units = { "armlab" } },
	ARM_BOT_UNIT_PACK_1 = { name = "Armada Bot Unit Pack 1", type = UnlockTypes.UNIT_UNLOCK, units = {"armpw", "armwar"}},
	ARM_BOT_UNIT_PACK_2 = { name = "Armada Bot Unit Pack 2", type = UnlockTypes.UNIT_UNLOCK, units = {"armham", "armrectr"}},
	ARM_BOT_UNIT_PACK_3 = { name = "Armada Bot Unit Pack 3", type = UnlockTypes.UNIT_UNLOCK, units = {"armrock", "armck"}},
	ARM_BOT_UNIT_PACK_4 = { name = "Armada Bot Unit Pack 4", type = UnlockTypes.UNIT_UNLOCK, units = {"armflea", "armjeth"}},

	ARM_T2_BOT_FACTORY = { name = "Armada T2 Bot Lab", type = UnlockTypes.UNIT_UNLOCK, units = { "armalab" }},
	ARM_T2_BOT_UNIT_PACK_1 = { name = "Armada T2 Bot Unit Pack 1", type = UnlockTypes.UNIT_UNLOCK, units = {"armack", "armaser", "armmark"}},
	ARM_T2_BOT_UNIT_PACK_2 = { name = "Armada T2 Bot Unit Pack 2", type = UnlockTypes.UNIT_UNLOCK, units = {"armfark", "armfast", "armspy" }},
	ARM_T2_BOT_UNIT_PACK_3 = { name = "Armada T2 Bot Unit Pack 3", type = UnlockTypes.UNIT_UNLOCK, units = {"armsnipe", "armfboy", "armaak"}},
	ARM_T2_BOT_UNIT_PACK_4 = { name = "Armada T2 Bot Unit Pack 4", type = UnlockTypes.UNIT_UNLOCK, units = {"armzeus", "armfido", "armmav"}},
	ARM_T2_BOT_UNIT_PACK_5 = { name = "Armada T2 Bot Unit Pack 5", type = UnlockTypes.UNIT_UNLOCK, units = {"armvader", "armspid", "armsptk", "armscab", "armdecom"}},
	
	-- Cortex Bots
	COR_BOT_FACTORY = { name = "Cortex Bot Lab",          type = UnlockTypes.UNIT_UNLOCK, units = { "corlab" } },
	COR_BOT_UNIT_PACK_1 = { name = "Cortex Bot Unit Pack 1", type = UnlockTypes.UNIT_UNLOCK, units = {"corstorm", "corcrash"}},
	COR_BOT_UNIT_PACK_2 = { name = "Cortex Bot Unit Pack 2", type = UnlockTypes.UNIT_UNLOCK, units = {"corak", "cornecro"}},
	COR_BOT_UNIT_PACK_3 = { name = "Cortex Bot Unit Pack 3", type = UnlockTypes.UNIT_UNLOCK, units = {"corthud" }},
	COR_BOT_UNIT_PACK_4 = { name = "Cortex Bot Unit Pack 4", type = UnlockTypes.UNIT_UNLOCK, units = {"corck"}},

	COR_T2_BOT_FACTORY = { name = "Cortex T2 Bot Lab", type = UnlockTypes.UNIT_UNLOCK, units = { "coralab" }},
	COR_T2_BOT_UNIT_PACK_1 = { name = "Cortex T2 Bot Unit Pack 1", type = UnlockTypes.UNIT_UNLOCK, units = {"corack", "corvoyr", "corspec"}},
	COR_T2_BOT_UNIT_PACK_2 = { name = "Cortex T2 Bot Unit Pack 2", type = UnlockTypes.UNIT_UNLOCK, units = {"corfast", "corpyro", "corspy" }},
	COR_T2_BOT_UNIT_PACK_3 = { name = "Cortex T2 Bot Unit Pack 3", type = UnlockTypes.UNIT_UNLOCK, units = {"corsumo", "corcan", "cortermite"}},
	COR_T2_BOT_UNIT_PACK_4 = { name = "Cortex T2 Bot Unit Pack 4", type = UnlockTypes.UNIT_UNLOCK, units = {"coramph", "cormort", "corhrk"}},
	COR_T2_BOT_UNIT_PACK_5 = { name = "Cortex T2 Bot Unit Pack 5", type = UnlockTypes.UNIT_UNLOCK, units = {"corsktl", "coraak", "cordecom", "cormando", "corroach"}},
	
	-- Armada VEH
	ARM_VEH_FACTORY = { name = "Armada Vehicle Factory",          type = UnlockTypes.UNIT_UNLOCK, units = { "armvp" } },
	ARM_VEH_UNIT_PACK_1 = { name = "Armada Vehicle Unit Pack 1", type = UnlockTypes.UNIT_UNLOCK, units = {"armbeaver", "armpincer"}},
	ARM_VEH_UNIT_PACK_2 = { name = "Armada Vehicle Unit Pack 2", type = UnlockTypes.UNIT_UNLOCK, units = {"armart", "armfav", "armflash"}},
	ARM_VEH_UNIT_PACK_3 = { name = "Armada Vehicle Unit Pack 3", type = UnlockTypes.UNIT_UNLOCK, units = {"armsam", "armjanus" }},
	ARM_VEH_UNIT_PACK_4 = { name = "Armada Vehicle Unit Pack 4", type = UnlockTypes.UNIT_UNLOCK, units = {"armstump" }},


	ARM_T2_VEH_FACTORY = { name = "Armada T2 Vehicle Factory", type = UnlockTypes.UNIT_UNLOCK, units = { "armavp" }},
	ARM_T2_VEH_UNIT_PACK_1 = { name = "Armada T2 Vehicle Unit Pack 1", type = UnlockTypes.UNIT_UNLOCK, units = {"armconsul", "armcroc", "armlatnk"}},
	ARM_T2_VEH_UNIT_PACK_2 = { name = "Armada T2 Vehicle Unit Pack 2", type = UnlockTypes.UNIT_UNLOCK, units = {"armacv", "armseer", "armjam" }},
	ARM_T2_VEH_UNIT_PACK_3 = { name = "Armada T2 Vehicle Unit Pack 3", type = UnlockTypes.UNIT_UNLOCK, units = {"armmart", "armmanni", "armyork"}},
	ARM_T2_VEH_UNIT_PACK_4 = { name = "Armada T2 Vehicle Unit Pack 4", type = UnlockTypes.UNIT_UNLOCK, units = {"armbull", "armmerl", "armgremlin"}},
	
	-- Cortex VEH
	COR_VEH_FACTORY = { name = "Cortex Vehicle Factory",          type = UnlockTypes.UNIT_UNLOCK, units = { "corvp" } },
	COR_VEH_UNIT_PACK_1 = { name = "Cortex Vehicle Unit Pack 1", type = UnlockTypes.UNIT_UNLOCK, units = {"cormuskrat", "corgarp"}},
	COR_VEH_UNIT_PACK_2 = { name = "Cortex Vehicle Unit Pack 2", type = UnlockTypes.UNIT_UNLOCK, units = {"cormlv", "corcv"}},
	COR_VEH_UNIT_PACK_3 = { name = "Cortex Vehicle Unit Pack 3", type = UnlockTypes.UNIT_UNLOCK, units = {"corwolv", "corfav", "corgator"}},
	COR_VEH_UNIT_PACK_4 = { name = "Cortex Vehicle Unit Pack 4", type = UnlockTypes.UNIT_UNLOCK, units = {"cormist", "corlevlr" }},
	COR_VEH_UNIT_PACK_5 = { name = "Cortex Vehicle Unit Pack 5", type = UnlockTypes.UNIT_UNLOCK, units = {"corraid" }},
	
	COR_T2_VEH_FACTORY = { name = "Cortex T2 Vehicle Factory", type = UnlockTypes.UNIT_UNLOCK, units = { "coravp" }},
	COR_T2_VEH_UNIT_PACK_1 = { name = "Cortex T2 Vehicle Unit Pack 1", type = UnlockTypes.UNIT_UNLOCK, units = {"cortrem", "corparrow", "corsala"}},
	COR_T2_VEH_UNIT_PACK_2 = { name = "Cortex T2 Vehicle Unit Pack 2", type = UnlockTypes.UNIT_UNLOCK, units = {"coracv", "corvrad", "coreter" }},
	COR_T2_VEH_UNIT_PACK_3 = { name = "Cortex T2 Vehicle Unit Pack 3", type = UnlockTypes.UNIT_UNLOCK, units = {"cormart", "corban", "corsent"}},
	COR_T2_VEH_UNIT_PACK_4 = { name = "Cortex T2 Vehicle Unit Pack 4", type = UnlockTypes.UNIT_UNLOCK, units = {"correap", "corvroc", "corgol", "cormabm"}},
	

	-- Cortex Air
	COR_AIR_FACTORY = { name = "Cortex Air Factory",         type = UnlockTypes.UNIT_UNLOCK, units = { "corap" } },
	COR_AIR_UNIT_PACK_1 = { name = "Cortex Air Unit Pack 1", type = UnlockTypes.UNIT_UNLOCK, units = {"corca", "corfink"}},
	COR_AIR_UNIT_PACK_2 = { name = "Cortex Air Unit Pack 2", type = UnlockTypes.UNIT_UNLOCK, units = {"corshad", "corvalk"}},
	COR_AIR_UNIT_PACK_3 = { name = "Cortex Air Unit Pack 3", type = UnlockTypes.UNIT_UNLOCK, units = {"corbw", "corhvytrans", "corveng"}},	
	
	COR_T2_AIR_FACTORY = { name = "Cortex T2 Air Factory" ,   type = UnlockTypes.UNIT_UNLOCK, units = { "coraap" }},
	COR_T2_AIR_UNIT_PACK_1 = { name = "Cortex T2 Air Unit Pack 1", type = UnlockTypes.UNIT_UNLOCK, units = {"coraca", "corawac", "corape"}},
	COR_T2_AIR_UNIT_PACK_2 = { name = "Cortex T2 Air Unit Pack 2", type = UnlockTypes.UNIT_UNLOCK, units = {"cortitan", "corseah", "corhurc" }},
	COR_T2_AIR_UNIT_PACK_3 = { name = "Cortex T2 Air Unit Pack 3", type = UnlockTypes.UNIT_UNLOCK, units = {"corvamp", "corcrw"}},

	-- Armada Air
	ARM_AIR_FACTORY = { name = "Armada Air Factory",          type = UnlockTypes.UNIT_UNLOCK, units = { "armap" } },
	ARM_AIR_UNIT_PACK_1 = { name = "Armada Air Unit Pack 1", type = UnlockTypes.UNIT_UNLOCK, units = {"armca", "armpeep"}},     -- Construction Aircraft, Blink
	ARM_AIR_UNIT_PACK_2 = { name = "Armada Air Unit Pack 2", type = UnlockTypes.UNIT_UNLOCK, units = {"armfig", "armkam"}},     -- Falcon, Banshee
	ARM_AIR_UNIT_PACK_3 = { name = "Armada Air Unit Pack 3", type = UnlockTypes.UNIT_UNLOCK, units = {"armthund", "armatlas"}}, -- Stormbringer, Stork

	ARM_T2_AIR_FACTORY = { name = "Armada T2 Air Factory",    type = UnlockTypes.UNIT_UNLOCK, units = { "armaap" } },
	ARM_T2_AIR_UNIT_PACK_1 = { name = "Armada T2 Air Unit Pack 1", type = UnlockTypes.UNIT_UNLOCK, units = {"armaca", "armawac", "armbrawl"}},              -- Adv. Construction Aircraft, Oracle, Roughneck
	ARM_T2_AIR_UNIT_PACK_2 = { name = "Armada T2 Air Unit Pack 2", type = UnlockTypes.UNIT_UNLOCK, units = {"armlance", "armpnix", "armstil", "armdfly"}}, -- Cormorant, Blizzard, Stiletto, Abductor
	ARM_T2_AIR_UNIT_PACK_3 = { name = "Armada T2 Air Unit Pack 3", type = UnlockTypes.UNIT_UNLOCK, units = {"armliche", "armhawk", "armblade"}},          -- Liche, Highwind, Hornet

	-- Armada Naval
	ARM_NAV_FACTORY = { name = "Armada Ship Factory",          type = UnlockTypes.UNIT_UNLOCK, units = { "armsy" } },
	ARM_NAV_UNIT_PACK_1 = { name = "Armada Ship Unit Pack 1", type = UnlockTypes.UNIT_UNLOCK, units = {"armsub", "armrecl"}},
	ARM_NAV_UNIT_PACK_2 = { name = "Armada Ship Unit Pack 2", type = UnlockTypes.UNIT_UNLOCK, units = {"armcs", "armdecade", "armpt"}},
	ARM_NAV_UNIT_PACK_3 = { name = "Armada Ship Unit Pack 3", type = UnlockTypes.UNIT_UNLOCK, units = {"armpship", "armroy"}},		

	ARM_T2_NAV_FACTORY = { name = "Armada T2 Ship Factory",    type = UnlockTypes.UNIT_UNLOCK, units = { "armasy" } },
	ARM_T2_NAV_UNIT_PACK_1 = { name = "Armada T2 Ship Unit Pack 1", type = UnlockTypes.UNIT_UNLOCK, units = {"armacsub", "armserpent", "armbats"}},
	ARM_T2_NAV_UNIT_PACK_2 = { name = "Armada T2 Ship Unit Pack 2", type = UnlockTypes.UNIT_UNLOCK, units = {"armhacs", "armaas", "armship" }},
	ARM_T2_NAV_UNIT_PACK_3 = { name = "Armada T2 Ship Unit Pack 3", type = UnlockTypes.UNIT_UNLOCK, units = {"armcrus", "armsjam", "armepoch"}},
	ARM_T2_NAV_UNIT_PACK_4 = { name = "Armada T2 Ship Unit Pack 4", type = UnlockTypes.UNIT_UNLOCK, units = {"armsubk", "armantiship", "armlship"}},

	
	-- Cortex Naval
	COR_NAV_FACTORY = { name = "Cortex Ship Factory",          type = UnlockTypes.UNIT_UNLOCK, units = { "corsy" } },
	COR_NAV_UNIT_PACK_1 = { name = "Cortex Ship Unit Pack 1", type = UnlockTypes.UNIT_UNLOCK, units = {"corsub", "correcl"}},
	COR_NAV_UNIT_PACK_2 = { name = "Cortex Ship Unit Pack 2", type = UnlockTypes.UNIT_UNLOCK, units = {"corcs", "coresupp", "corpt"}},
	COR_NAV_UNIT_PACK_3 = { name = "Cortex Ship Unit Pack 3", type = UnlockTypes.UNIT_UNLOCK, units = {"corpship", "corroy"}},		
	
	COR_T2_NAV_FACTORY = { name = "Cortex T2 Ship Factory",    type = UnlockTypes.UNIT_UNLOCK, units = { "corasy" } },
	COR_T2_NAV_UNIT_PACK_1 = { name = "Cortex T2 Ship Unit Pack 1", type = UnlockTypes.UNIT_UNLOCK, units = {"coracsub", "corssub", "corbats"}},
	COR_T2_NAV_UNIT_PACK_2 = { name = "Cortex T2 Ship Unit Pack 2", type = UnlockTypes.UNIT_UNLOCK, units = {"corhacs", "corarch", "cormship" }},
	COR_T2_NAV_UNIT_PACK_3 = { name = "Cortex T2 Ship Unit Pack 3", type = UnlockTypes.UNIT_UNLOCK, units = {"corcrus", "corsjam", "corblackhy"}},
	COR_T2_NAV_UNIT_PACK_4 = { name = "Cortex T2 Ship Unit Pack 4", type = UnlockTypes.UNIT_UNLOCK, units = {"corfship", "corantiship", "corshark"}},

	-- Armada Seaplanes
	ARM_SEA_AIR_FACTORY = { name = "Armada Seaplane Platform", type = UnlockTypes.UNIT_UNLOCK, units = { "armplat" } },
	ARM_SEA_AIR_UNIT_PACK_1 = { name = "Armada Seaplane Unit Pack 1", type = UnlockTypes.UNIT_UNLOCK, units = {"armcsa", "armsfig"}},   -- Construction Seaplane, Cyclone
	ARM_SEA_AIR_UNIT_PACK_2 = { name = "Armada Seaplane Unit Pack 2", type = UnlockTypes.UNIT_UNLOCK, units = {"armseap", "armsaber"}}, -- Puffin, Sabre
	ARM_SEA_AIR_UNIT_PACK_3 = { name = "Armada Seaplane Unit Pack 3", type = UnlockTypes.UNIT_UNLOCK, units = {"armsb", "armsehak"}},   -- Tsunami, Horizon

	-- Cortex Seaplanes
	COR_SEA_AIR_FACTORY = { name = "Cortex Seaplane Platform", type = UnlockTypes.UNIT_UNLOCK, units = { "corplat" } },
	COR_SEA_AIR_UNIT_PACK_1 = { name = "Cortex Seaplane Unit Pack 1", type = UnlockTypes.UNIT_UNLOCK, units = {"corcsa", "corsfig"}},   -- Construction Seaplane, Bat
	COR_SEA_AIR_UNIT_PACK_2 = { name = "Cortex Seaplane Unit Pack 2", type = UnlockTypes.UNIT_UNLOCK, units = {"corseap", "corcut"}},   -- Monsoon, Cutlass
	COR_SEA_AIR_UNIT_PACK_3 = { name = "Cortex Seaplane Unit Pack 3", type = UnlockTypes.UNIT_UNLOCK, units = {"corsb", "corhunt"}},     -- Dam Buster, Watcher

	-- Cortex T3
	COR_GANTRY = { name = "Cortex Experimental Gantry",          type = UnlockTypes.UNIT_UNLOCK, units = { "corgant", "corgantuw" } },
	COR_T3_UNIT_PACK_1 = { name = "Cortex T3 Unit Pack 1", type = UnlockTypes.UNIT_UNLOCK, units = {"corsok", "corkarg", "cordemon"}},
	COR_T3_UNIT_PACK_2 = { name = "Cortex T3 Unit Pack 2", type = UnlockTypes.UNIT_UNLOCK, units = {"corshiva", "corcat"}},
	COR_T3_UNIT_PACK_3 = { name = "Cortex T3 Unit Pack 3", type = UnlockTypes.UNIT_UNLOCK, units = {"corkorg", "corjugg"}},

	-- Armada T3
	ARM_GANTRY = { name = "Armada Experimental Gantry",          type = UnlockTypes.UNIT_UNLOCK, units = { "armshltx", "armshltxuw" } },
	ARM_T3_UNIT_PACK_1 = { name = "Armada T3 Unit Pack 1", type = UnlockTypes.UNIT_UNLOCK, units = {"armmar", "armvang"}},
	ARM_T3_UNIT_PACK_2 = { name = "Armada T3 Unit Pack 2", type = UnlockTypes.UNIT_UNLOCK, units = {"armlun", "armraz"}},
	ARM_T3_UNIT_PACK_3 = { name = "Armada T3 Unit Pack 3", type = UnlockTypes.UNIT_UNLOCK, units = {"armthor", "armbanth"}},

	-- Defensive Units and Buildings
	ARM_DEFENSE_PACK_1 = { name = "Armada Defense Pack 1", type = UnlockTypes.UNIT_UNLOCK, units = {"armbeamer", "armtl", "armguard", "armferret"}},
	ARM_DEFENSE_PACK_2 = { name = "Armada Defense Pack 2", type = UnlockTypes.UNIT_UNLOCK, units = {"armclaw", "armdl", "armhlt", "armcir"}},

	ARM_T2_DEFENSE_PACK_1 = { name = "Armada T2 Defense Pack 1", type = UnlockTypes.UNIT_UNLOCK, units = {"armpb", "armamb", "armmercury"}},
	ARM_T2_DEFENSE_PACK_2 = { name = "Armada T2 Defense Pack 2", type = UnlockTypes.UNIT_UNLOCK, units = {"armflak", "armanni", "armemp"}},
	
	COR_DEFENSE_PACK_1 = { name = "Cortex Defense Pack 1", type = UnlockTypes.UNIT_UNLOCK, units = {"corhllt", "cortl", "corpun", "cormadsam"}},
	COR_DEFENSE_PACK_2 = { name = "Cortex Defense Pack 2", type = UnlockTypes.UNIT_UNLOCK, units = {"cormaw", "cordl", "corhlt", "corerad"}},

	COR_T2_DEFENSE_PACK_1 = { name = "Cortex T2 Defense Pack 1", type = UnlockTypes.UNIT_UNLOCK, units = {"corvipe", "cortoast", "corscreamer"}},
	COR_T2_DEFENSE_PACK_2 = { name = "Cortex T2 Defense Pack 2", type = UnlockTypes.UNIT_UNLOCK, units = {"corflak", "cordoom", "cortron"}},

	ARM_CON_TURRET = { name = "Armada Construction Turret", type = UnlockTypes.UNIT_UNLOCK, units = {"armnanotc", "armnanotcplat"}},
	COR_CON_TURRET = { name = "Cortex Construction Turret", type = UnlockTypes.UNIT_UNLOCK, units = {"cornanotc", "cornanotcplat"}},

	ARM_T2_ULT_BUILDING_PACK = { name = "Armada T2 Ultimate Buildings Pack", type = UnlockTypes.UNIT_UNLOCK, units = {"armbrtha", "armvulc", "armsilo"}},
	COR_T2_ULT_BULIDING_PACK = { name = "Cortex T2 Ultimate Buildings Pack", type = UnlockTypes.UNIT_UNLOCK, units = {"corbuzz", "corint", "corsilo"}},

	AMEX = { name = "Advanced Metal Extractors", type = UnlockTypes.UNIT_UNLOCK, units = { "cormoho", "armmoho", "coruwmme", "armuwmme"}},

	-- Eco: both factions in each, like AMEX
	STORAGE_T1 = { name = "Storage 1", type = UnlockTypes.UNIT_UNLOCK, units = {
		"armmstor", "armestor", "armuwms", "armuwes",           -- Metal / Energy Storage, naval versions
		"cormstor", "corestor", "coruwms", "coruwes" }},
	STORAGE_T2 = { name = "Storage 2", type = UnlockTypes.UNIT_UNLOCK, units = {
		"armuwadvms", "armuwadves",                             -- Hardened Metal / Energy Storage
		"coruwadvms", "coruwadves" }},
	ECO_T2 = { name = "Eco T2", type = UnlockTypes.UNIT_UNLOCK, units = {
		"armfus", "armdf", "armckfus", "armuwfus",              -- Fusion, Decoy, Cloakable, Naval Fusion
		"corfus", "coruwfus" }},
	ECO_T3 = { name = "Eco T3", type = UnlockTypes.UNIT_UNLOCK, units = { "armafus", "corafus" }},  -- Advanced Fusion Reactor
	-- Headstarts
	
	-- spawn = "mstor": spawns <faction>mstor by the commander and fills it (see ap_core.lua)
	METAL_HEADSTART  = { name = "Metal Headstart",  type = UnlockTypes.RESOURCE, spawn = "mstor", max = 10 },
	CON_TURRET_HEADSTART = { name = "Construction Turret Headstart", type = UnlockTypes.RESOURCE, spawn = "nanotc", max = 10 },
	ENERGY_HEADSTART = { name = "Energy Headstart", type = UnlockTypes.RESOURCE, spawn = "estor", max = 10 },
	REZBOT_HEADSTART = { name = "Rezbot Headstart", type = UnlockTypes.RESOURCE, max = 10,
		spawn = { arm = "armrectr", cor = "cornecro", leg = "legrezbot" } },
	-- Custom events (see GG.Archipelago.RegisterUnlockHandler)
	-- SOME_TRAP = { name = "Some Trap", type = UnlockTypes.EVENT, event = "some_trap" },

}

-- Unlocks are looked up by name when the client sends them, so two entries sharing
-- a name would silently shadow each other. Fail loudly instead.
do
	local seen = {}
	for key, unlock in pairs(Unlocks) do
		if type(unlock.name) ~= "string" or type(unlock.type) ~= "string" then
			error("[AP] Unlock " .. key .. " needs a name and a type")
		end
		if seen[unlock.name] then
			error("[AP] Duplicate Unlock name '" .. unlock.name .. "' used by " .. seen[unlock.name] .. " and " .. key)
		end
		seen[unlock.name] = key
	end
end

return setmetatable(Unlocks, {
	__index = function(_, key)
		error("[AP] Unknown Unlock key: " .. tostring(key), 2)
	end,
	__newindex = function()
		error("[AP] Unlocks table is read-only", 2)
	end,
})
