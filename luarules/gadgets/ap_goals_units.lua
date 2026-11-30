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


if not gadgetHandler:IsSyncedCode() then return end


function gadget:UnitFinished(unitID, unitDefID, teamID)
    local Locations = VFS.Include("luarules/archipelago/locations.lua")

	if UnitDefs[unitDefID].isFactory then
        -- Ton of units to check now if they have been created or not.

        
		GG.Archipelago.SendCheck(Locations.FIRST_ARM_BOT_FACTORY)
	end
end