function gadget:GetInfo()
	return {
		name    = "Archipelago - Combat Goals",
		desc    = "Tracks and Reports Events for Archipelago Kill Checks",
		author  = "Jedmeyer",
		date    = "2026",
		license = "MIT",
		layer   = 5, -- AP_Core Plugin is Lvl 0
		enabled = true,
	}
end

if not gadgetHandler:IsSyncedCode() then return end

local Locations = VFS.Include("luarules/archipelago/locations.lua")

-- Faction is the unit def name's prefix (armpw -> arm). Scav variants share it.
local KILL_CHECKS = {
	arm = {
		unit      = Locations.KILL_ARM_UNIT,
		mex       = Locations.KILL_ARM_MEX,
		eco       = Locations.KILL_ARM_ECO,
		factory   = Locations.KILL_ARM_FACTORY,
		commander = Locations.KILL_ARM_COM,
	},
	cor = {
		unit      = Locations.KILL_COR_UNIT,
		mex       = Locations.KILL_COR_MEX,
		eco       = Locations.KILL_COR_ECO,
		factory   = Locations.KILL_COR_FACTORY,
		commander = Locations.KILL_COR_COM,
	},
	leg = {
		unit      = Locations.KILL_LEG_UNIT,
		factory   = Locations.KILL_LEG_FACTORY,
		commander = Locations.KILL_LEG_COM,
	},
}

local checksByDefID = {}  -- [unitDefID] = { location, ... } for killing one of these

local function isMobile(ud)
	return ud.canMove and (ud.speed or 0) > 0
end

local function isEco(ud)
	if isMobile(ud) or ud.isFactory then return false end
	local cp = ud.customParams or {}
	return (ud.extractsMetal or 0) > 0
		or (ud.energyMake or 0) > 0
		or (ud.energyUpkeep or 0) < 0       -- older-style producers (negative upkeep)
		or (ud.windGenerator or 0) > 0
		or (ud.tidalGenerator or 0) > 0
		or cp.energyconv_capacity ~= nil    -- energy converters
		or (ud.energyStorage or 0) > 0
		or (ud.metalStorage or 0) > 0
end

local function classify(ud)
	local checks = KILL_CHECKS[ud.name:sub(1, 3)]
	if not checks then return nil end
	local cp = ud.customParams or {}
	local list = {}
	local function add(location)
		if location then list[#list + 1] = location end
	end
	if isMobile(ud)             then add(checks.unit) end
	if cp.iscommander           then add(checks.commander) end
	if ud.isFactory             then add(checks.factory) end
	if (ud.extractsMetal or 0) > 0 then add(checks.mex) end
	if isEco(ud)                then add(checks.eco) end
	return #list > 0 and list or nil
end

function gadget:Initialize()
	for unitDefID, ud in pairs(UnitDefs) do
		checksByDefID[unitDefID] = classify(ud)
	end
end

function gadget:UnitDestroyed(unitID, unitDefID, unitTeam, attackerID, attackerDefID, attackerTeam)
	local list = checksByDefID[unitDefID]
	if not list or not attackerTeam or attackerTeam == unitTeam then return end
	if not GG.Archipelago.IsAPTeam(attackerTeam) then return end
	if Spring.AreTeamsAllied(unitTeam, attackerTeam) then return end
	for _, location in ipairs(list) do
		GG.Archipelago.SendCheck(location, attackerTeam)
	end
end
