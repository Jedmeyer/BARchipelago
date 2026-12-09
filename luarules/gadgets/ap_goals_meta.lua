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

if not gadgetHandler:IsSyncedCode() then return end

local Locations = VFS.Include("luarules/archipelago/locations.lua")

-- Named units. Everything else (eco, geothermals, bombers, ships, ...) is matched by
-- its unit def properties in classify() below, so new BAR units are picked up too.
local UNIT_NAMES = {
	FLAGSHIPS        = { "armepoch", "corblackhy", "leganavyflagship", "armfepocht4", "corfblackhyt4" },
	MARAUDERS        = { "armmar" },
	FATBOYS          = { "armfboy" },
	GAUNTLETS        = { "armguard" },
	LASER_TOWERS     = { "armllt", "armbeamer", "armhlt", "corllt", "corhllt", "corhllllt", "corhlt", "leglht" },
	ADVANCED_FUSIONS = { "armafus", "corafus", "legafus" },
	-- The nuke is whichever weapon of these is interceptable (targetable)
	NUKE_LAUNCHERS   = { "armsilo", "corsilo", "legsilo", "armseadragon", "cordesolator" },
}

local SUPREME_MAP                = "supreme"  -- lowercase substring of Game.mapName
local GAUNTLET_FRAMES            = 5 * 60 * Game.gameSpeed
local ADVANCED_FUSION_TARGET     = 8
local EXTRACTOR_CONTROL_FRACTION = 0.65
local EXTRACTOR_CHECK_FRAMES     = 30 * Game.gameSpeed
local SHIP_MOVE_CLASS            = 3  -- moveDef.smClass: 0 tank, 1 kbot, 2 hover, 3 ship

local SELFD = Game.envDamageTypes and Game.envDamageTypes.SelfD

local is = {}          -- is[CATEGORY][unitDefID] = true
local nukeWeapons = {} -- [weaponDefID] = true
local interceptorWeapons = {}

local advancedFusions = {}  -- [teamID] = finished count
local carried = {}          -- [unitID] = location to send on unload, for the transporter's team
local selfDCommanders = {}  -- [unitID] = frame it self-destructed
local pendingStuns = {}     -- [unitID] = attacker team, checked next frame
local nukes = {}            -- [proID] = { team, destroyedFrame }
local interceptors = {}     -- [proID] = { team, target, destroyedFrame }
local recentReclaim = {}    -- [featureID] = { team, frame }

local function send(location, teamID)
	if teamID then GG.Archipelago.SendCheck(location, teamID) end
end

local function isEnemy(teamA, teamB)
	return teamA ~= nil and teamB ~= nil and teamA ~= teamB and not Spring.AreTeamsAllied(teamA, teamB)
end

local function isMobile(ud)
	return ud.canMove and (ud.speed or 0) > 0
end

-- Same eco definition as ap_goals_combat.lua
local function isEco(ud)
	if isMobile(ud) or ud.isFactory then return false end
	local cp = ud.customParams or {}
	return (ud.extractsMetal or 0) > 0
		or (ud.energyMake or 0) > 0
		or (ud.energyUpkeep or 0) < 0
		or (ud.windGenerator or 0) > 0
		or (ud.tidalGenerator or 0) > 0
		or cp.energyconv_capacity ~= nil
		or (ud.energyStorage or 0) > 0
		or (ud.metalStorage or 0) > 0
end

local function hasWeaponType(ud, weaponType)
	for _, w in ipairs(ud.weapons or {}) do
		local wd = WeaponDefs[w.weaponDef]
		if wd and wd.type == weaponType then return true end
	end
	return false
end

local function classify(ud)
	local cp = ud.customParams or {}
	local cats = {}
	cats.COMMANDERS       = cp.iscommander ~= nil
	cats.ECO_BUILDINGS    = isEco(ud)
	cats.GEOTHERMALS      = ud.needGeo == true
	cats.METAL_EXTRACTORS = (ud.extractsMetal or 0) > 0
	cats.T1_UNITS         = isMobile(ud) and not cp.iscommander and (tonumber(cp.techlevel) or 1) <= 1
	cats.BOMBERS          = ud.canFly and hasWeaponType(ud, "AircraftBomb")
	cats.AIR_TRANSPORTS   = ud.canFly and ud.isTransport
	cats.SHIPS            = ud.moveDef ~= nil and ud.moveDef.smClass == SHIP_MOVE_CLASS
	return cats
end

-- Wrecks are "<unit>_dead"; "<unit>_heap" is what's left after a wreck is blown up
local function isWreck(featureDefID)
	local fd = FeatureDefs[featureDefID]
	return fd ~= nil and fd.name ~= nil and (fd.name:find("_dead$") or fd.name:find("_heap$")) ~= nil
end

function gadget:Initialize()
	for unitDefID, ud in pairs(UnitDefs) do
		for category, yes in pairs(classify(ud)) do
			if yes then
				is[category] = is[category] or {}
				is[category][unitDefID] = true
			end
		end
	end

	for category, names in pairs(UNIT_NAMES) do
		is[category] = is[category] or {}
		for _, name in ipairs(names) do
			local ud = UnitDefNames[name]
			if ud then
				is[category][ud.id] = true
			else
				Spring.Echo("[AP Meta] Unknown unit def: " .. name)
			end
		end
	end

	for unitDefID in pairs(is.NUKE_LAUNCHERS) do
		local found = false
		for _, w in ipairs(UnitDefs[unitDefID].weapons or {}) do
			local wd = WeaponDefs[w.weaponDef]
			if wd and (wd.targetable or 0) > 0 then nukeWeapons[wd.id] = true; found = true end
		end
		if not found then
			Spring.Echo("[AP Meta] No interceptable weapon on " .. UnitDefs[unitDefID].name .. "; nuke checks won't see it")
		end
	end
	for weaponDefID, wd in pairs(WeaponDefs) do
		if (wd.interceptor or 0) > 0 then interceptorWeapons[weaponDefID] = true end
	end
	for weaponDefID in pairs(nukeWeapons) do Script.SetWatchProjectile(weaponDefID, true) end
	for weaponDefID in pairs(interceptorWeapons) do Script.SetWatchProjectile(weaponDefID, true) end
end

local function matches(unitDefID, category)
	return unitDefID ~= nil and is[category] ~= nil and is[category][unitDefID] == true
end

-- Supreme Flagship / Marauders, and the Advanced Fusion count -------------------------

function gadget:UnitFinished(unitID, unitDefID, teamID)
	if (Game.mapName or ""):lower():find(SUPREME_MAP, 1, true) then
		if matches(unitDefID, "FLAGSHIPS") then send(Locations.SUPREME_FLAG, teamID) end
		if matches(unitDefID, "MARAUDERS") then send(Locations.SUPREME_MARAS, teamID) end
	end

	if matches(unitDefID, "ADVANCED_FUSIONS") then
		advancedFusions[teamID] = (advancedFusions[teamID] or 0) + 1
		if advancedFusions[teamID] >= ADVANCED_FUSION_TARGET then
			send(Locations.META_MAX_GREED, teamID)
		end
	end
end

-- Kills: geo bomb, Fatboy, Gauntlet, commander bomb ----------------------------------

function gadget:UnitDestroyed(unitID, unitDefID, unitTeam, attackerID, attackerDefID, attackerTeam, weaponDefID)
	carried[unitID] = nil
	pendingStuns[unitID] = nil

	-- Remember self-destructing commanders: the engine calls UnitDestroyed for the
	-- commander before its explosion destroys anything around it.
	if SELFD and weaponDefID == SELFD and matches(unitDefID, "COMMANDERS") then
		selfDCommanders[unitID] = Spring.GetGameFrame()
		return
	end

	if not isEnemy(attackerTeam, unitTeam) then return end

	if matches(unitDefID, "GEOTHERMALS") and matches(attackerDefID, "BOMBERS") then
		send(Locations.META_GEO_BOMB, attackerTeam)
	end

	if matches(unitDefID, "T1_UNITS") then
		if matches(attackerDefID, "FATBOYS") then
			send(Locations.META_FAT_FRONT, attackerTeam)
		end
		if matches(attackerDefID, "GAUNTLETS") and Spring.GetGameFrame() <= GAUNTLET_FRAMES then
			send(Locations.META_GAUNT_FRONT, attackerTeam)
		end
	end

	if attackerID and selfDCommanders[attackerID] and matches(unitDefID, "ECO_BUILDINGS") then
		send(Locations.META_COM_BOMB, attackerTeam)
	end
end

-- Air drops: commander and laser tower -----------------------------------------------

function gadget:UnitLoaded(unitID, unitDefID, unitTeam, transportID, transportTeam)
	if not transportTeam or not Spring.AreTeamsAllied(unitTeam, transportTeam) then return end
	if not matches(Spring.GetUnitDefID(transportID), "AIR_TRANSPORTS") then return end

	if matches(unitDefID, "COMMANDERS") then
		carried[unitID] = { location = Locations.META_COM_DROP, team = transportTeam }
	elseif matches(unitDefID, "LASER_TOWERS") then
		carried[unitID] = { location = Locations.META_LT_DROP, team = transportTeam }
	end
end

function gadget:UnitUnloaded(unitID)
	local drop = carried[unitID]
	if not drop then return end
	carried[unitID] = nil
	send(drop.location, drop.team)
end

-- EMP on a ship: paralyzer damage now, stun confirmed next frame ---------------------

function gadget:UnitDamaged(unitID, unitDefID, unitTeam, damage, paralyzer, weaponDefID, projectileID, attackerID, attackerDefID, attackerTeam)
	if paralyzer and matches(unitDefID, "SHIPS") and isEnemy(attackerTeam, unitTeam) then
		pendingStuns[unitID] = attackerTeam
	end
end

local function checkStuns()
	for unitID, attackerTeam in pairs(pendingStuns) do
		local _, stunned = Spring.GetUnitIsStunned(unitID)
		if stunned then send(Locations.META_STUN_NAVY, attackerTeam) end
	end
	pendingStuns = {}
end

-- Nukes: detonated or intercepted ----------------------------------------------------

function gadget:ProjectileCreated(proID, ownerID, weaponDefID)
	local team = Spring.GetProjectileTeamID(proID)
	if nukeWeapons[weaponDefID] then
		nukes[proID] = { team = team }
	elseif interceptorWeapons[weaponDefID] then
		local targetType, target = Spring.GetProjectileTarget(proID)
		interceptors[proID] = { team = team, target = (targetType == string.byte("p")) and target or nil }
	end
end

function gadget:ProjectileDestroyed(proID)
	local frame = Spring.GetGameFrame()
	if nukes[proID] then
		nukes[proID].destroyedFrame = frame
	elseif interceptors[proID] then
		interceptors[proID].destroyedFrame = frame
	end
end

-- An interceptor hitting a nuke destroys both in the same frame. A nuke that ends
-- without one hit it detonated (on the ground, the water or a unit).
local function interceptorOf(nukeID, nuke)
	for _, icp in pairs(interceptors) do
		if icp.destroyedFrame and math.abs(icp.destroyedFrame - nuke.destroyedFrame) <= 1
			and (icp.target == nukeID or icp.target == nil) and isEnemy(icp.team, nuke.team) then
			return icp
		end
	end
end

local function resolveNukes(frame)
	for nukeID, nuke in pairs(nukes) do
		if nuke.destroyedFrame and frame - nuke.destroyedFrame >= 2 then
			local icp = interceptorOf(nukeID, nuke)
			if icp then
				send(Locations.META_AN_REMINDER, icp.team)
			else
				send(Locations.META_DEFCON_1, nuke.team)
			end
			nukes[nukeID] = nil
		end
	end
	for proID, icp in pairs(interceptors) do
		if icp.destroyedFrame and frame - icp.destroyedFrame > 2 then interceptors[proID] = nil end
	end
end

-- Reclaiming a wreck: reclaim steps (part < 0), then the feature disappears ----------

function gadget:AllowFeatureBuildStep(builderID, builderTeam, featureID, featureDefID, part)
	if part < 0 and isWreck(featureDefID) then
		recentReclaim[featureID] = { team = builderTeam, frame = Spring.GetGameFrame() }
	end
	return true
end

function gadget:FeatureDestroyed(featureID)
	local reclaim = recentReclaim[featureID]
	recentReclaim[featureID] = nil
	if reclaim and Spring.GetGameFrame() - reclaim.frame <= 1 then
		send(Locations.META_RECLAIM_WRECK, reclaim.team)
	end
end

-- Metal extractor control, per ally team, against the map's metal spots --------------

local function metalSpotCount()
	local finder = GG.resource_spot_finder
	if not finder or finder.isMetalMap or not finder.metalSpotsList then return 0 end
	return #finder.metalSpotsList
end

local function checkExtractorControl()
	local spots = metalSpotCount()
	if spots == 0 then return end

	local byAllyTeam = {}
	for _, unitID in ipairs(Spring.GetAllUnits()) do
		if matches(Spring.GetUnitDefID(unitID), "METAL_EXTRACTORS") and not Spring.GetUnitIsBeingBuilt(unitID) then
			local allyTeam = Spring.GetUnitAllyTeam(unitID)
			byAllyTeam[allyTeam] = (byAllyTeam[allyTeam] or 0) + 1
		end
	end

	for allyTeam, count in pairs(byAllyTeam) do
		if count >= spots * EXTRACTOR_CONTROL_FRACTION then
			for _, teamID in ipairs(Spring.GetTeamList(allyTeam)) do
				send(Locations.META_MAP_MEX_CONTROL, teamID)
			end
		end
	end
end

function gadget:GameFrame(frame)
	if next(pendingStuns) then checkStuns() end
	if next(nukes) or next(interceptors) then resolveNukes(frame) end

	for featureID, reclaim in pairs(recentReclaim) do
		if frame - reclaim.frame > 30 then recentReclaim[featureID] = nil end
	end
	for unitID, diedAt in pairs(selfDCommanders) do
		if frame - diedAt > 1 then selfDCommanders[unitID] = nil end
	end

	if frame > 0 and frame % EXTRACTOR_CHECK_FRAMES == 0 then checkExtractorControl() end
end
