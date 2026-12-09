function gadget:GetInfo()
	return {
		name    = "Archipelago - Unit Goals",
		desc    = "Tracks and Reports Events for Archipelago Unit Checks",
		author  = "Jedmeyer",
		date    = "2026",
		license = "MIT",
		layer   = 5, -- AP_Core Plugin is Lvl 0
		enabled = true,
	}

end

local Locations = VFS.Include("luarules/archipelago/locations.lua")
local Unlocks   = VFS.Include("luarules/archipelago/unlocks.lua")


-- Any unit the listed factories can produce completes the goal.

local BUILD_FACTORY_GOALS = {
	-- T1
	[Locations.FIRST_ARM_BOT_FACTORY]     = { "armlab" },
	[Locations.FIRST_COR_BOT_FACTORY]     = { "corlab" },
	[Locations.FIRST_ARM_VEH_FACTORY]     = { "armvp" },
	[Locations.FIRST_COR_VEH_FACTORY]     = { "corvp" },
	[Locations.FIRST_ARM_AIR_FACTORY]     = { "armap" },
	[Locations.FIRST_COR_AIR_FACTORY]     = { "corap" },
	[Locations.FIRST_ARM_SEA_FACTORY]     = { "armsy" },
	[Locations.FIRST_COR_SEA_FACTORY]     = { "corsy" },
	[Locations.FIRST_ARM_HOV_FACTORY]     = { "armhp", "armfhp" },
	[Locations.FIRST_COR_HOV_FACTORY]     = { "corhp", "corfhp" },
	[Locations.FIRST_ARM_SEA_AIR_FACTORY] = { "armplat" },
	[Locations.FIRST_COR_SEA_AIR_FACTORY] = { "corplat" },
	
	-- T2
	[Locations.FIRST_ADV_ARM_BOT_FACTORY] = { "armalab" },
	[Locations.FIRST_ADV_COR_BOT_FACTORY] = { "coralab" },
	[Locations.FIRST_ADV_ARM_VEH_FACTORY] = { "armavp" },
	[Locations.FIRST_ADV_COR_VEH_FACTORY] = { "coravp" },
	[Locations.FIRST_ADV_ARM_AIR_FACTORY] = { "armaap" },
	[Locations.FIRST_ADV_COR_AIR_FACTORY] = { "coraap" },
	[Locations.FIRST_ADV_ARM_SEA_FACTORY] = { "armasy" },
	[Locations.FIRST_ADV_COR_SEA_FACTORY] = { "corasy" },

	-- T3
	[Locations.FIRST_T3_ARM_FACTORY] = { "armshltx", "armshltxuw" },
	[Locations.FIRST_T3_COR_FACTORY] = { "corgant", "corgantuw" },
}

local PRODUCED_UNIT_GOALS = {	
	-- T1 units
	[Locations.FIRST_ARM_BOT_UNIT]      = { factories = { "armlab" }, kind = "combat" },
	[Locations.FIRST_COR_BOT_UNIT]      = { factories = { "corlab" }, kind = "combat" },
	[Locations.FIRST_ARM_VEH_UNIT]  = { factories = { "armvp" },  kind = "combat" },
	[Locations.FIRST_COR_VEH_UNIT]  = { factories = { "corvp" },  kind = "combat" },
	[Locations.FIRST_ARM_AIR_UNIT] = { factories = { "armap" },  kind = "combat" },
	[Locations.FIRST_COR_AIR_UNIT] = { factories = { "corap" },  kind = "combat" },
	[Locations.FIRST_ARM_SEA_UNIT]     = { factories = { "armsy" },  kind = "combat" },
	[Locations.FIRST_COR_SEA_UNIT]     = { factories = { "corsy" },  kind = "combat" },
	[Locations.FIRST_ARM_HOV_UNIT]    = { factories = { "armhp", "armfhp" }, kind = "combat" },
	[Locations.FIRST_COR_HOV_UNIT]    = { factories = { "corhp", "corfhp" }, kind = "combat" },
	[Locations.FIRST_ARM_SEA_AIR_UNIT] = { factories = { "armplat" }, kind = "combat" },
	[Locations.FIRST_COR_SEA_AIR_UNIT] = { factories = { "corplat" }, kind = "combat" },
	
	-- T2 units
	[Locations.FIRST_ARM_T2_BOT_UNIT]      = { factories = { "armalab" }, kind = "combat" },
	[Locations.FIRST_COR_T2_BOT_UNIT]      = { factories = { "coralab" }, kind = "combat" },
	[Locations.FIRST_ARM_T2_VEH_UNIT]  = { factories = { "armavp" },  kind = "combat" },
	[Locations.FIRST_COR_T2_VEH_UNIT]  = { factories = { "coravp" },  kind = "combat" },
	[Locations.FIRST_ARM_T2_AIR_UNIT] = { factories = { "armaap" },  kind = "combat" },
	[Locations.FIRST_COR_T2_AIR_UNIT] = { factories = { "coraap" },  kind = "combat" },
	[Locations.FIRST_ARM_T2_SEA_UNIT]     = { factories = { "armasy" },  kind = "combat" },
	[Locations.FIRST_COR_T2_SEA_UNIT]     = { factories = { "corasy" },  kind = "combat" },
	
	-- Experimental
	[Locations.FIRST_ARM_T3_UNIT] = { factories = { "armshltx", "armshltxuw" }, kind = "combat" },
	[Locations.FIRST_COR_T3_UNIT] = { factories = { "corgant", "corgantuw" },   kind = "combat" },
}

-- Hand-picked groups of units by name, for goals that don't follow a factory
local EXTRA_UNIT_GOALS = {

	[Locations.FIRST_ARM_T1_DEFENSE] = { 
		"armllt",    -- Sentry (Light Laser Tower)
		"armbeamer", -- Beamer (Beam Laser Turret)
		"armhlt",    -- Overwatch (Area Control Laser Tower)
		"armclaw",   -- Dragon's Claw (Pop-up Lightning Turret)
		"armguard",  -- Gauntlet (Area Control Plasma Artillery)
		"armrl",     -- Nettle (Light Anti-Air Tower)
		"armferret", -- Ferret (Pop-Up Anti-Air Missile Battery)
		"armcir",    -- Chainsaw (Medium-Range Anti-Air Missile Battery)
		"armdl",     -- Anemone (Coastal Torpedo Launcher)
		-- Naval
		"armtl",     -- Harpoon (Offshore Torpedo Launcher)
		"armfhlt",   -- Manta (Floating Heavy Laser Tower)
		"armfrt",    -- Naval Nettle (Floating Anti-Air Tower) 
	},

	[Locations.FIRST_COR_T1_DEFENSE] = {  
		"corllt",    -- Guard (Light Laser Tower)
		"corhllt",   -- Twin Guard (Anti-Swarm Double Guard)
		"corhlt",    -- Warden (Area Control Laser Tower)
		"cormaw",    -- Dragon's Maw (Pop-up Flamethrower Turret)
		"corpun",    -- Agitator (Area Control Plasma Artillery)
		"corrl",     -- Thistle (Light Anti-Air Tower)
		"cormadsam", -- SAM (Hardened Anti-Air Missile Battery)
		"corerad",   -- Eradicator (Medium-Range Anti-Air Missile Battery)
		"cordl",     -- Jellyfish (Coastal Torpedo Launcher)
		-- Naval
		"cortl",     -- Urchin (Offshore Torpedo Launcher)
		"corfhlt",   -- Coral (Floating Heavy Laser Tower)
		"corfrt",    -- Slingshot (Floating Anti-Air Tower)
	},

	[Locations.FIRST_ARM_T1_ECO] = {
	
		"armmex",    -- Metal Extractor
		"armmakr",   -- Energy Converter
		"armmstor",  -- Metal Storage

		-- Energy
		"armsolar",  -- Solar Collector
		"armadvsol", -- Advanced Solar Collector
		"armwin",    -- Wind Turbine
		"armgeo",    -- Geothermal Powerplant
		"armestor",  -- Energy Storage

		-- Naval
		"armtide",   -- Tidal Generator
		"armfmkr",   -- Naval Energy Converter
		"armuwms",   -- Naval Metal Storage
		"armuwes",   -- Naval Energy Storage 
	},
	[Locations.FIRST_COR_T1_ECO] = { -- Metal
		"cormex",    -- Metal Extractor
		"cormakr",   -- Energy Converter 
		"cormstor",  -- Metal Storage

		-- Energy
		"corsolar",  -- Solar Collector
		"coradvsol", -- Advanced Solar Collector
		"corwin",    -- Wind Turbine
		"corgeo",    -- Geothermal Powerplant
		"corestor",  -- Energy Storage
		-- Naval
		"cortide",   -- Tidal Generator
		"corfmkr",   -- Naval Energy Converter
		"coruwms",   -- Naval Metal Storage
		"coruwes",   -- Naval Energy Storage
 	},

	[Locations.FIRST_ARM_T2_ECO] = { -- Metal
		"armmoho",    -- Advanced Metal Extractor
		"armmmkr",    -- Advanced Energy Converter (600 E -> 10.3 M)
		"armuwadvms", -- Hardened Metal Storage

		-- Energy
		"armfus",     -- Fusion Reactor
		"armckfus",   -- Cloakable Fusion Reactor
		"armafus",    -- Advanced Fusion Reactor
		"armageo",    -- Advanced Geothermal Powerplant
		"armgmm",     -- Prude (Safe Geothermal Powerplant)
		"armuwadves", -- Hardened Energy Storage

		-- Naval
		"armuwfus",   -- Naval Fusion Reactor
		"armuwmme",   -- Naval Advanced Metal Extractor
		"armuwmmm",   -- Naval Advanced Energy Converter
	},
	[Locations.FIRST_COR_T2_ECO] = {
		-- Metal
		"cormoho",    -- Advanced Metal Extractor
		"cormmkr",    -- Advanced Energy Converter 
		"coruwadvms", -- Hardened Metal Storage

		-- Energy
		"corfus",     -- Fusion Reactor
		"corafus",    -- Advanced Fusion Reactor
		"corageo",    -- Advanced Geothermal Powerplant
		"coruwadves", -- Hardened Energy Storage

		-- Naval
		"coruwfus",   -- Naval Fusion Reactor
		"coruwmme",   -- Naval Advanced Metal Extractor
		"coruwmmm",   -- Naval Advanced Energy Converter
	},
	
	[Locations.FIRST_ARM_AFUS] = { "armafus" },
	[Locations.FIRST_COR_AFUS] = { "corafus" },
	[Locations.FIRST_ARM_FUS] = { "armfus", "armckfus", "armuwfus" },  -- not the Decoy, which makes no energy
	[Locations.FIRST_COR_FUS] = { "corfus", "coruwfus" },

	[Locations.FIRST_ARM_T2_DEFENSE] = { 
		"armpb",      -- Pit Bull (Pop-up Gauss Cannon)
		"armamb",     -- Rattlesnake (Cloakable Pop-up Plasma Artillery)
		"armanni",    -- Pulsar (Tachyon Accelerator)
		"armflak",    -- Arbalest (Anti-Air Flak Gun)
		"armmercury", -- Mercury (Long Range Anti-Air Tower)

		"armbrtha",   -- Basilica (Long Range Plasma Cannon)
		"armemp",     -- Paralyzer (EMP Missile Launcher)
		"armsilo",    -- Armageddon (Nuclear ICBM Launcher)
		"armamd",     -- Citadel (Anti-Nuke System)
		"armgate",    -- Keeper (Plasma Shield)
		"armfort",    -- Fortification Wall
		-- Naval
		"armatl",     -- Moray (Advanced Torpedo Launcher)
		"armkraken",  -- Gorgon (Floating Rapid-fire Plasma Tower)
		"armfflak",   -- Naval Arbalest (Anti-Air Flak Gun, Naval)
	},
	[Locations.FIRST_COR_T2_DEFENSE] = {
		-- Land
		"corvipe",     -- Scorpion (Pop-up Sabot Battery)
		"cortoast",    -- Persecutor (Pop-up Plasma Artillery)
		"cordoom",     -- Bulwark (Energy Weapon)

		-- Anti-air
		"corflak",     -- Birdshot (Anti-Air Flak Gun)
		"corscreamer", -- Screamer (Long Range Anti-Air Tower)

		-- Long range / strategic
		"corint",      -- Basilisk (Long Range Plasma Cannon)
		"cortron",     -- Catalyst (Tactical Missile Launcher)
		"corsilo",     -- Apocalypse (Nuclear ICBM Launcher)
		"corfmd",      -- Prevailer (Anti-Nuke System)
		"corgate",     -- Overseer (Plasma Shield)
		"corfort",     -- Fortification Wall

		-- Naval
		"coratl",      -- Lamprey (Advanced Torpedo Launcher)
		"corfdoom",    -- Devastator (Floating Multi-Weapon Platform)
		"corenaa",     -- Naval Birdshot (Anti-Air Flak Gun, Naval)
	},
}

local checksSent    = {}  -- [teamID][location] = true. Avoids sending the same check twice; just prevents bombarding the core plugin during a match.

local checksByDefID = {}

local function addCheck(unitDefID, location)
	local list = checksByDefID[unitDefID]
	if not list then
		list = {}
		checksByDefID[unitDefID] = list
	end
	for _, existing in ipairs(list) do
		if existing == location then return end
	end
	list[#list + 1] = location
end

local function defByName(name, location)
	local ud = UnitDefNames[name]
	if not ud then
		Spring.Echo("[AP] ap_goals_units: unknown unit " .. name .. " (for " .. location .. ")")
	end
	return ud
end

local function addNamedUnits(location, names)
	for _, name in ipairs(names) do
		local ud = defByName(name, location)
		if ud then addCheck(ud.id, location) end
	end
end

local function addProducedUnits(location, goal)
	for _, factoryName in ipairs(goal.factories) do
		local factoryDef = defByName(factoryName, location)
		if factoryDef then
			for _, optionDefID in ipairs(factoryDef.buildOptions or {}) do
					addCheck(optionDefID, location)				
			end
		end
	end
end

local function dumpGoals()
	local byLocation = {}
	for unitDefID, list in pairs(checksByDefID) do
		for _, location in ipairs(list) do
			byLocation[location] = byLocation[location] or {}
			table.insert(byLocation[location], UnitDefs[unitDefID].name)
		end
	end
	for location, names in pairs(byLocation) do
		table.sort(names)
		Spring.Echo("[AP goal] " .. location .. ": " .. table.concat(names, ", "))
	end
end

function gadget:Initialize()
	for location, names in pairs(BUILD_FACTORY_GOALS) do
		addNamedUnits(location, names)
	end
	for location, goal in pairs(PRODUCED_UNIT_GOALS) do
		addProducedUnits(location, goal)
	end
	for location, names in pairs(EXTRA_UNIT_GOALS) do
		addNamedUnits(location, names)
	end
	-- Pack "use" checks: locations.lua adds USE_<unlock key> for every unit pack
	for key, location in pairs(Locations) do
		if key:sub(1, 4) == "USE_" then
			addNamedUnits(location, Unlocks[key:sub(5)].units)
		end
	end
	if 1 then dumpGoals() end
end


if gadgetHandler:IsSyncedCode() then 

    local function sendCheckWithStopGap(locationName, teamID)
        checksSent[teamID] = checksSent[teamID] or {}
        if not checksSent[teamID][locationName] then
            GG.Archipelago.SendCheck(locationName, teamID)
            checksSent[teamID][locationName] = true
        end
    end

    function gadget:UnitFinished(unitID, unitDefID, teamID)
        local list = checksByDefID[unitDefID]
	    if not list or not GG.Archipelago.IsAPTeam(teamID) then return end
	    for _, location in ipairs(list) do
		    sendCheckWithStopGap(location, teamID)
	    end
    end

    
    local function processUnitCompletion(unitDefID)

    end
    local function processOtherCompletion(unitDefID)

    end

end