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


-- Any unit the listed factories can produce completes the goal.
-- kind = "combat" counts everything except constructors;
-- kind = "constructor" counts only constructors.
local ARM_T1_FACTORIES = { "armlab", "armvp", "armap", "armsy", "armhp", "armfhp", "armplat" }
local COR_T1_FACTORIES = { "corlab", "corvp", "corap", "corsy", "corhp", "corfhp", "corplat" }
local ARM_T2_FACTORIES = { "armalab", "armavp", "armaap", "armasy" }
local COR_T2_FACTORIES = { "coralab", "coravp", "coraap", "corasy" }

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
}

local PRODUCED_UNIT_GOALS = {
	-- Constructors
	[Locations.FIRST_ARM_T1_CONSTRUCTOR] = { factories = ARM_T1_FACTORIES, kind = "constructor" },
	[Locations.FIRST_COR_T1_CONSTRUCTOR] = { factories = COR_T1_FACTORIES, kind = "constructor" },
	[Locations.FIRST_ARM_T2_CONSTRUCTOR] = { factories = ARM_T2_FACTORIES, kind = "constructor" },
	[Locations.FIRST_COR_T2_CONSTRUCTOR] = { factories = COR_T2_FACTORIES, kind = "constructor" },
	-- T1 units
	[Locations.FIRST_ARM_BOT]      = { factories = { "armlab" }, kind = "combat" },
	[Locations.FIRST_COR_BOT]      = { factories = { "corlab" }, kind = "combat" },
	[Locations.FIRST_ARM_VEHICLE]  = { factories = { "armvp" },  kind = "combat" },
	[Locations.FIRST_COR_VEHICLE]  = { factories = { "corvp" },  kind = "combat" },
	[Locations.FIRST_ARM_AIRCRAFT] = { factories = { "armap" },  kind = "combat" },
	[Locations.FIRST_COR_AIRCRAFT] = { factories = { "corap" },  kind = "combat" },
	[Locations.FIRST_ARM_SHIP]     = { factories = { "armsy" },  kind = "combat" },
	[Locations.FIRST_COR_SHIP]     = { factories = { "corsy" },  kind = "combat" },
	[Locations.FIRST_ARM_HOVER]    = { factories = { "armhp", "armfhp" }, kind = "combat" },
	[Locations.FIRST_COR_HOVER]    = { factories = { "corhp", "corfhp" }, kind = "combat" },
	[Locations.FIRST_ARM_SEAPLANE] = { factories = { "armplat" }, kind = "combat" },
	[Locations.FIRST_COR_SEAPLANE] = { factories = { "corplat" }, kind = "combat" },
	-- T2 units
	[Locations.FIRST_ADV_ARM_BOT]      = { factories = { "armalab" }, kind = "combat" },
	[Locations.FIRST_ADV_COR_BOT]      = { factories = { "coralab" }, kind = "combat" },
	[Locations.FIRST_ADV_ARM_VEHICLE]  = { factories = { "armavp" },  kind = "combat" },
	[Locations.FIRST_ADV_COR_VEHICLE]  = { factories = { "coravp" },  kind = "combat" },
	[Locations.FIRST_ADV_ARM_AIRCRAFT] = { factories = { "armaap" },  kind = "combat" },
	[Locations.FIRST_ADV_COR_AIRCRAFT] = { factories = { "coraap" },  kind = "combat" },
	[Locations.FIRST_ADV_ARM_SHIP]     = { factories = { "armasy" },  kind = "combat" },
	[Locations.FIRST_ADV_COR_SHIP]     = { factories = { "corasy" },  kind = "combat" },
	-- Experimental
	[Locations.FIRST_ARM_EXPERIMENTAL] = { factories = { "armshltx", "armshltxuw" }, kind = "combat" },
	[Locations.FIRST_COR_EXPERIMENTAL] = { factories = { "corgant", "corgantuw" },   kind = "combat" },
}

-- Hand-picked groups of units by name, for goals that don't follow a factory
local EXTRA_UNIT_GOALS = {
	-- [Locations.SOME_GOAL] = { "armpw", "corak" },
}

local checksSent    = {}  -- avoid sending the same check twice. Just prevents bombarding the core plugin during match.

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

local function isConstructor(ud)
	return (not ud.isFactory) and ud.buildOptions ~= nil and #ud.buildOptions > 0
end

local function addNamedUnits(location, names)
	for _, name in ipairs(names) do
		local ud = defByName(name, location)
		if ud then addCheck(ud.id, location) end
	end
end

local function addProducedUnits(location, goal)
	local wantConstructor = (goal.kind == "constructor")
	for _, factoryName in ipairs(goal.factories) do
		local factoryDef = defByName(factoryName, location)
		if factoryDef then
			for _, optionDefID in ipairs(factoryDef.buildOptions or {}) do
				if isConstructor(UnitDefs[optionDefID]) == wantConstructor then
					addCheck(optionDefID, location)
				end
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
	if DEBUG_DUMP then dumpGoals() end
end


if gadgetHandler:IsSyncedCode() then 

    local function sendCheckWithStopGap(locationName)
        if not checksSent[locationName] then
            GG.Archipelago.SendCheck(locationName)
            checksSent[locationName] = true
        end
    end

    function gadget:UnitFinished(unitID, unitDefID, teamID)
        local list = checksByDefID[unitDefID]
	    if not list or not GG.Archipelago.IsHumanTeam(teamID) then return end
	    for _, location in ipairs(list) do
		    GG.Archipelago.sendCheckWithStopGap(location) -- Will add team id eventually
	    end
    end

    
    local function processUnitCompletion(unitDefID)

    end
    local function processOtherCompletion(unitDefID)

    end

end