function gadget:GetInfo()
	return {
		name    = "Archipelago - Unit Goals",
		desc    = "Tracks and Reports Events for Archipelago Unit Checks",
		author  = "Jedmeyer",
		date    = "2026",
		license = "MIT",
		layer   = 5,
		enabled = true,
	}

end

local Locations = VFS.Include("luarules/archipelago/locations.lua")

-- Internal unit name -> location. Looking up Locations.* here means a
-- mistyped key errors as soon as the gadget loads, not mid-match.
local FACTORY_CHECKS = {
	-- T1
	armlab  = Locations.FIRST_ARM_BOT_FACTORY,
	corlab  = Locations.FIRST_COR_BOT_FACTORY,
	armvp   = Locations.FIRST_ARM_VEH_FACTORY,
	corvp   = Locations.FIRST_COR_VEH_FACTORY,
	armap   = Locations.FIRST_ARM_AIR_FACTORY,
	corap   = Locations.FIRST_COR_AIR_FACTORY,
	armsy   = Locations.FIRST_ARM_SEA_FACTORY,
	corsy   = Locations.FIRST_COR_SEA_FACTORY,
	armhp   = Locations.FIRST_ARM_HOV_FACTORY,
	armfhp  = Locations.FIRST_ARM_HOV_FACTORY,
	corhp   = Locations.FIRST_COR_HOV_FACTORY,
	corfhp  = Locations.FIRST_COR_HOV_FACTORY,
	armplat = Locations.FIRST_ARM_SEA_AIR_FACTORY,
	corplat = Locations.FIRST_COR_SEA_AIR_FACTORY,
	-- T2
	armalab = Locations.FIRST_ADV_ARM_BOT_FACTORY,
	coralab = Locations.FIRST_ADV_COR_BOT_FACTORY,
	armavp  = Locations.FIRST_ADV_ARM_VEH_FACTORY,
	coravp  = Locations.FIRST_ADV_COR_VEH_FACTORY,
	armaap  = Locations.FIRST_ADV_ARM_AIR_FACTORY,
	coraap  = Locations.FIRST_ADV_COR_AIR_FACTORY,
	armasy  = Locations.FIRST_ADV_ARM_SEA_FACTORY,
	corasy  = Locations.FIRST_ADV_COR_SEA_FACTORY,
}

-- unitDefID -> location, built once at startup
local checkByDefID = {}
local checksSent    = {}  -- avoid sending the same check twice. Just prevents bombarding the core plugin during match.


function gadget:Initialize()
	for unitName, location in pairs(FACTORY_CHECKS) do
		local ud = UnitDefNames[unitName]
		if ud then
			checkByDefID[ud.id] = location
		else
			Spring.Echo("[AP_ERR] ap_goals_units: unknown unit " .. unitName)
		end
	end
end


if gadgetHandler:IsSyncedCode() then 


    function gadget:UnitFinished(unitID, unitDefID, teamID)


        if GG.Archipelago.IsHumanTeam(teamID) then
        
            sendCheckWithStopGap(unitDefID)
            end
        
        end

    end

    local function sendCheckWithStopGap(locationName)
        if not checksSent[locationName] then
            GG.Archipelago.SendCheck(locationName)
            checksSent[locationName] = true
        end


    end
    local function processUnitCompletion(unitDefID)

    end
    local function processOtherCompletion(unitDefID)

    end

end