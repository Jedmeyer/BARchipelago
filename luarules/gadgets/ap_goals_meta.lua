function gadget:GetInfo()
	return {
		name    = "Archipelago - Meta Goals",
		desc    = "Tracks and Reports Events for Archipelago Meta Checks",
		author  = "Jedmeyer",
		date    = "2026",
		license = "MIT",
		layer   = 5, -- AP_Core Plugin is Lvl 0
		enabled = true,
	}
end
function gadget:GetInfo()
	return {
		name    = "Archipelago - Meta Goals",
		desc    = "Tracks and Reports Events for Archipelago Meta Checks",
		author  = "Jedmeyer",
		date    = "2026",
		license = "MIT",
		layer   = 5, -- AP_Core Plugin is Lvl 0
		enabled = true,
	}
end

if not gadgetHandler:IsSyncedCode() then
	return
end

local CHECK = {
	SUPREME_FLAG         = "Build a Flagship on Supreme",
	SUPREME_MARAS        = "Build Marauders on Supreme",
	META_COM_BOMB        = "Destroy an enemy Eco building using the self-destruct ability of a Commander",
	META_COM_DROP        = "Transport a Commander using an Air Unit",
	META_GEO_BOMB        = "Destroy an enemy Geothermal building using a bomber wing",
	META_FAT_FRONT       = "Destroy enemy T1 units using an Armada Fatboy",
	META_GAUNT_FRONT     = "Kill an enemy T1 unit with a Gauntlet in the first 5 minutes of a game",
	META_LT_DROP         = "Move a Laser Tower using a Air transport",
	META_STUN_NAVY       = "Stun an enemy Ship using an EMP Unit",
	META_MAP_MEX_CONTROL = "Control >=65% of the Metal Extractors on a map",
	META_RECLAIM_WRECK   = "Reclaim a wreck",
	META_DEFCON_1        = "Detonate a Nuclear Missile on the Map",
	META_AN_REMINDER     = "Shoot down a nuclear missile using an Anti-Nuke",
	META_MAX_GREED       = "Build 8... 16... a lot... of Advanced Fusion Reactors",
}

-- Replace these placeholders with internal BAR UnitDef names.
-- Add as many names to each category as the objective should recognize.
local UNIT_NAMES = {
	FLAGSHIPS = {
		"TODO_FLAGSHIP_UNITDEF",
	},
	MARAUDERS = {
		"TODO_MARAUDER_UNITDEF",
	},
	COMMANDERS = {
		"TODO_COMMANDER_UNITDEF",
	},
	ECO_BUILDINGS = {
		"TODO_ECO_BUILDING_1_UNITDEF",
		"TODO_ECO_BUILDING_2_UNITDEF",
	},
	GEOTHERMALS = {
		"TODO_GEOTHERMAL_UNITDEF",
	},
	FATBOYS = {
		"TODO_ARMADA_FATBOY_UNITDEF",
	},
	T1_UNITS = {
		"TODO_T1_UNIT_1_UNITDEF",
		"TODO_T1_UNIT_2_UNITDEF",
	},
	GAUNTLETS = {
		"TODO_GAUNTLET_UNITDEF",
	},
	BOMBERS = {
		"TODO_BOMBER_UNITDEF",
	},
	AIR_TRANSPORTS = {
		"TODO_AIR_TRANSPORT_1_UNITDEF",
		"TODO_AIR_TRANSPORT_2_UNITDEF",
	},
	LASER_TOWERS = {
		"TODO_LASER_TOWER_UNITDEF",
	},
	EMP_UNITS = {
		"TODO_EMP_UNITDEF",
	},
	SHIPS = {
		"TODO_SHIP_UNITDEF",
	},
	METAL_EXTRACTORS = {
		"TODO_METAL_EXTRACTOR_UNITDEF",
	},
	ADVANCED_FUSIONS = {
		"TODO_ADVANCED_FUSION_UNITDEF",
	},
}

local SUPREME_MAP_NAME = "TODO_SUPREME_MAP_NAME"
local EXTRACTOR_CONTROL_PERCENT = 65
local EXTRACTOR_CHECK_FRAMES = 30 * 30 -- Approx. once per second at 30 FPS.
local ADVANCED_FUSION_TARGET = 8

local unitDefSets = {}
local sentChecks = {}
local carriedObjectives = {}
local advancedFusionBuildCount = {}
local gameStartFrame = 0

local function makeUnitDefSet(names)
	local set = {}

	for _, name in ipairs(names) do
		if name and not name:find("^TODO_") then
			local unitDef = UnitDefNames[name]

			if unitDef then
				set[unitDef.id] = true
			else
				Spring.Echo(
					"[Archipelago Meta Goals] Unknown UnitDef name: " .. name
				)
			end
		end
	end

	return set
end

for category, names in pairs(UNIT_NAMES) do
	unitDefSets[category] = makeUnitDefSet(names)
end

local function matches(unitDefID, category)
	return unitDefID ~= nil
		and unitDefSets[category] ~= nil
		and unitDefSets[category][unitDefID] == true
end

local function reportOnce(checkName, teamID)
	if teamID == nil then
		return
	end

	sentChecks[teamID] = sentChecks[teamID] or {}
	if sentChecks[teamID][checkName] then
		return
	end

	if not GG.Archipelago or not GG.Archipelago.SendCheck then
		Spring.Echo(
			"[Archipelago Meta Goals] GG.Archipelago.SendCheck is unavailable"
		)
		return
	end

	sentChecks[teamID][checkName] = true
	GG.Archipelago.SendCheck(checkName, teamID)
end

local function isEnemy(teamA, teamB)
	return teamA ~= nil
		and teamB ~= nil
		and teamA ~= teamB
		and not Spring.AreTeamsAllied(teamA, teamB)
end

local function isSupremeMap()
	return string.lower(Game.mapName or "") ==
		string.lower(SUPREME_MAP_NAME)
end

function gadget:Initialize()
	gameStartFrame = Spring.GetGameFrame()
end

function gadget:UnitFinished(unitID, unitDefID, teamID)
	if isSupremeMap() then
		if matches(unitDefID, "FLAGSHIPS") then
			reportOnce(CHECK.SUPREME_FLAG, teamID)
		end

		if matches(unitDefID, "MARAUDERS") then
			reportOnce(CHECK.SUPREME_MARAS, teamID)
		end
	end

	if matches(unitDefID, "ADVANCED_FUSIONS") then
		advancedFusionBuildCount[teamID] =
			(advancedFusionBuildCount[teamID] or 0) + 1

		if advancedFusionBuildCount[teamID] >= ADVANCED_FUSION_TARGET then
			reportOnce(CHECK.META_MAX_GREED, teamID)
		end
	end
end

function gadget:UnitDestroyed(
	unitID,
	unitDefID,
	unitTeam,
	attackerID,
	attackerDefID,
	attackerTeam,
	weaponDefID
)
	if not attackerID or not attackerDefID or not attackerTeam then
		return
	end

	if not isEnemy(attackerTeam, unitTeam) then
		return
	end

	-- Destroy a geothermal using a bomber.
	if matches(unitDefID, "GEOTHERMALS")
		and matches(attackerDefID, "BOMBERS") then
		reportOnce(CHECK.META_GEO_BOMB, attackerTeam)
	end

	-- Destroy enemy T1 units using the listed unit types.
	if matches(unitDefID, "T1_UNITS") then
		if matches(attackerDefID, "FATBOYS") then
			reportOnce(CHECK.META_FAT_FRONT, attackerTeam)
		end

		local elapsedFrames = Spring.GetGameFrame() - gameStartFrame
		local framesPerSecond = Game.gameSpeed or 30
		local fiveMinutesInFrames = 5 * 60 * framesPerSecond

		if elapsedFrames <= fiveMinutesInFrames
			and matches(attackerDefID, "GAUNTLETS") then
			reportOnce(CHECK.META_GAUNT_FRONT, attackerTeam)
		end
	end

	-- TODO: META_COM_BOMB
	-- A Commander destroying an eco building is not sufficient proof that
	-- the Commander used self-destruct. Add a reliable self-destruct signal
	-- or weapon-definition check before reporting this objective.

	-- TODO: META_STUN_NAVY
	-- A damage event alone does not prove that an EMP effect stunned a ship.
	-- Add a reliable stun/disable signal and check the source unit category.

	-- TODO: META_AN_REMINDER
	-- Add a reliable anti-nuke interception event and verify the interceptor's
	-- team before reporting this objective.
end

function gadget:UnitLoaded(
	unitID,
	unitDefID,
	unitTeam,
	transporterID,
	transporterTeam
)
	if not transporterID or not transporterTeam or unitTeam ~= transporterTeam then
		return
	end

	local transporterDefID = Spring.GetUnitDefID(transporterID)
	if not transporterDefID or not matches(transporterDefID, "AIR_TRANSPORTS") then
		return
	end

	if matches(unitDefID, "COMMANDERS") then
		carriedObjectives[unitID] = {
			kind = "commander",
			teamID = unitTeam,
		}
	elseif matches(unitDefID, "LASER_TOWERS") then
		carriedObjectives[unitID] = {
			kind = "laser_tower",
			teamID = unitTeam,
		}
	end
end

function gadget:UnitUnloaded(
	unitID,
	unitDefID,
	unitTeam,
	transporterID,
	transporterTeam
)
	local objective = carriedObjectives[unitID]
	if not objective then
		return
	end

	if objective.kind == "commander" then
		reportOnce(CHECK.META_COM_DROP, objective.teamID)
	elseif objective.kind == "laser_tower" then
		reportOnce(CHECK.META_LT_DROP, objective.teamID)
	end

	carriedObjectives[unitID] = nil
end

local function checkExtractorControl()
	local extractorCountByTeam = {}
	local totalExtractors = 0

	for _, unitID in ipairs(Spring.GetAllUnits()) do
		local unitDefID = Spring.GetUnitDefID(unitID)

		if matches(unitDefID, "METAL_EXTRACTORS") then
			local teamID = Spring.GetUnitTeam(unitID)

			if teamID ~= nil then
				totalExtractors = totalExtractors + 1
				extractorCountByTeam[teamID] =
					(extractorCountByTeam[teamID] or 0) + 1
			end
		end
	end

	if totalExtractors == 0 then
		return
	end

	for teamID, count in pairs(extractorCountByTeam) do
		local controlPercent = count / totalExtractors * 100
		if controlPercent >= EXTRACTOR_CONTROL_PERCENT then
			reportOnce(CHECK.META_MAP_MEX_CONTROL, teamID)
		end
	end
end

function gadget:GameFrame(frame)
	if frame > 0 and frame % EXTRACTOR_CHECK_FRAMES == 0 then
		checkExtractorControl()
	end
end

-- TODO: META_RECLAIM_WRECK
-- Add a reclaim event handler that confirms the reclaimed feature was a
-- wreck, then report CHECK.META_RECLAIM_WRECK to the reclaiming team's ID.

-- TODO: META_DEFCON_1
-- Add a reliable nuclear-missile detonation/projectile-impact event handler,
-- then report CHECK.META_DEFCON_1 to the responsible team's ID.
