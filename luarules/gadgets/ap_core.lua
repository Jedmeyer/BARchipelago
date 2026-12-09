-- Archipelago bridge GADGET for Beyond All Reason
-- Place in: <BAR .sdd folder>/luarules/gadgets/game_archipelago.lua
--
-- Multiplayer: every player runs their own Archipelago client and relay widget. Each
-- team is tracked on its own: unlocks, build blocks, head starts and checks belong to
-- the team of the player whose widget sent them. A team only counts as an Archipelago
-- team once its widget says so ("ap_hello", or its first unlock); every other team,
-- AIs and players without Archipelago included, keeps the full roster.

function gadget:GetInfo()
	return {
		name    = "Archipelago Bridge",
		desc    = "Restricts Archipelago players' builds to their unlocks and reports their location checks",
		author  = "Jedmeyer",
		date    = "2026",
		license = "MIT",
		layer   = 0,
		enabled = true,
	}
end

--------------------------------------------------------------------------------
-- SYNCED: enforces rules, must be deterministic
--------------------------------------------------------------------------------
if gadgetHandler:IsSyncedCode() then

	local apTeams       = {}  -- [teamID] = true once that team's widget has checked in
	local unlocked      = {}  -- [teamID][unitDefID] = true, from that team's unlock messages
	local alwaysAllowed = {}  -- [unitDefID] = true: commanders and always_allowed.lua. Filled in Initialize.
	local checksSent    = {}  -- [teamID][locationName] = true, so each check goes out once per team
	local buildable     = {}  -- [unitDefID] = true for anything some unit can build. Filled in Initialize.

	local Unlocks        = VFS.Include("luarules/archipelago/unlocks.lua")
	local UnlockTypes    = VFS.Include("luarules/archipelago/unlock_types.lua")
	-- Plain copy of the enum for lookups from messages: the enum's __index errors on
	-- unknown keys, a bad message shouldn't crash the gadget, and synced Lua has no rawget.
	local unlocksByKey   = {}
	for key, unlock in pairs(Unlocks) do unlocksByKey[key] = unlock end
	local unlockHandlers = {}  -- [APUnlockType] = function(unlock, teamIDs); [UnlockTypes.EVENT] is a table keyed by event id

	local function isAPTeam(teamID)
		return apTeams[teamID] == true
	end

	local function isLocked(teamID, unitDefID)
		if alwaysAllowed[unitDefID] then return false end
		local teamUnlocks = unlocked[teamID]
		return not (teamUnlocks and teamUnlocks[unitDefID])
	end

	---@param locationName APLocation
	---@param teamID integer The team that earned it; only that team's client sends it
	local function sendCheck(locationName, teamID)
		if teamID == nil then
			Spring.Echo("[AP] SendCheck(" .. tostring(locationName) .. ") needs a teamID")
			return
		end
		if not isAPTeam(teamID) then return end
		checksSent[teamID] = checksSent[teamID] or {}
		if checksSent[teamID][locationName] then return end
		checksSent[teamID][locationName] = true
		SendToUnsynced("ap_check", teamID, locationName)
	end

	-- Locked units are shown greyed out ("disabled") in BAR's build menus through BAR's
	-- Build Blocking API (luarules/gadgets/api_build_blocking.lua), which also rejects
	-- build orders for them. Marking the command descriptions disabled would hide them.
	-- Without the API, AllowCommand below still rejects them.
	local BLOCK_REASON = "archipelago"
	local warnedNoAPI  = false

	local function buildBlocking()
		local api = GG.BuildBlocking
		if api and api.AddBlockedUnit and api.RemoveBlockedUnit then return api end
		if not warnedNoAPI then
			warnedNoAPI = true
			Spring.Echo("[AP] BAR's Build Blocking API not found; locked units won't be greyed out")
		end
	end

	local function blockLockedUnits(teamID)
		local api = buildBlocking()
		if not api then return end
		local count = 0
		for unitDefID in pairs(buildable) do
			if isLocked(teamID, unitDefID) then
				count = count + 1
				api.AddBlockedUnit(unitDefID, teamID, BLOCK_REASON)
			end
		end
		Spring.Echo("[AP] Team " .. teamID .. ": greyed out " .. count .. " locked unit types")
	end

	local function unblock(teamID, unitDefID)
		local api = buildBlocking()
		if api then api.RemoveBlockedUnit(unitDefID, teamID, BLOCK_REASON) end
	end

	-- Called when a team's widget first checks in
	local function addAPTeam(teamID)
		if apTeams[teamID] or teamID == Spring.GetGaiaTeamID() then return end
		apTeams[teamID] = true
		unlocked[teamID] = unlocked[teamID] or {}
		blockLockedUnits(teamID)
	end

	-- The team a message came from, or nil for spectators
	local function teamOfPlayer(playerID)
		local _, _, spectator, teamID = Spring.GetPlayerInfo(playerID, false)
		if spectator then return nil end
		return teamID
	end

	---Register what happens when an unlock of `unlockType` is received.
	---For UnlockTypes.EVENT pass the event id as well: RegisterUnlockHandler(UnlockTypes.EVENT, handler, "some_trap")
	---@param unlockType APUnlockType
	---@param handler fun(unlock: APUnlockDef, teamIDs: integer[])
	---@param eventID string?
	local function registerUnlockHandler(unlockType, handler, eventID)
		if unlockType == UnlockTypes.EVENT then
			if not eventID then error("[AP] EVENT handlers need an event id", 2) end
			unlockHandlers[unlockType] = unlockHandlers[unlockType] or {}
			unlockHandlers[unlockType][eventID] = handler
		else
			unlockHandlers[unlockType] = handler
		end
	end

	---@param unlockKey string An APUnlock enum key, e.g. "ARM_PAWN"
	---@param teamID integer The team of the player whose client received it
	local function receiveUnlock(unlockKey, teamID)
		local unlock = unlocksByKey[unlockKey]
		if not unlock then
			Spring.Echo("[AP] Unknown unlock: " .. unlockKey)
			return
		end
		local handler = unlockHandlers[unlock.type]
		if unlock.type == UnlockTypes.EVENT then
			handler = handler and handler[unlock.event]
		end
		if not handler then
			Spring.Echo("[AP] No handler for unlock " .. unlockKey .. " (" .. unlock.type .. (unlock.event and (":" .. unlock.event) or "") .. ")")
			return
		end
		handler(unlock, { teamID })
	end

	registerUnlockHandler(UnlockTypes.UNIT_UNLOCK, function(unlock, teamIDs)
		for _, unitName in ipairs(unlock.units or {}) do
			local ud = UnitDefNames[unitName]
			if ud then
				for _, teamID in ipairs(teamIDs) do
					if isLocked(teamID, ud.id) then
						unlocked[teamID][ud.id] = true
						unblock(teamID, ud.id)
					end
				end
			else
				Spring.Echo("[AP] Unlock '" .. unlock.name .. "': unknown unit " .. unitName)
			end
		end
	end)

	-- Head start buildings: a RESOURCE unlock with `spawn = "mstor"` spawns the team's
	-- faction version of that unit (armmstor, cormstor, legmstor) by its commander. A
	-- storage is then filled: its capacity plus any metal/energy the unlock lists.
	-- `max` caps how many one team gets per match; copies past it are skipped.
	local SPAWN_WAIT_FRAMES = 30 * 10  -- no commander by then: use the start position
	local pendingSpawns = {}  -- { teamID =, unlock =, waited = }
	local pendingFill   = {}  -- { teamID =, metal =, energy = }, applied the frame after spawning
	local spawnCounts   = {}  -- [teamID][unlock name] = head starts used this match

	local function findCommander(teamID)
		for _, unitID in ipairs(Spring.GetTeamUnits(teamID) or {}) do
			local ud = UnitDefs[Spring.GetUnitDefID(unitID)]
			if ud and ud.customParams and ud.customParams.iscommander then return unitID, ud end
		end
	end

	-- First open build spot on rings spreading out from (x, z), so repeated head starts
	-- line up around the commander instead of stacking.
	-- TestBuildOrder reports an open square as 2, the same as "a feature is in the way"
	-- (it maps 3 down to 2 for old callers); only the feature case returns a feature id.
	local BUILD_SQUARE_FREE = 2
	local function findBuildSpot(unitDefID, x, z)
		for radius = 96, 1200, 48 do
			local steps = math.max(8, math.floor(radius / 24))
			for i = 0, steps - 1 do
				local angle = (i / steps) * 2 * math.pi
				local bx, by, bz = Spring.Pos2BuildPos(unitDefID, x + radius * math.cos(angle), 0, z + radius * math.sin(angle))
				local result, featureID = Spring.TestBuildOrder(unitDefID, bx, by, bz, 0)
				if result >= BUILD_SQUARE_FREE and not featureID then
					return bx, by, bz
				end
			end
		end
	end

	local function grantResources(teamID, metal, energy)
		if metal  and metal  > 0 then Spring.AddTeamResource(teamID, "metal",  metal)  end
		if energy and energy > 0 then Spring.AddTeamResource(teamID, "energy", energy) end
	end

	-- Returns false to retry next frame (commander not spawned yet)
	local function spawnHeadStart(job)
		local commanderID, commanderDef = findCommander(job.teamID)
		local x, z
		if commanderID then
			x, _, z = Spring.GetUnitPosition(commanderID)
		elseif job.waited >= SPAWN_WAIT_FRAMES then
			x, _, z = Spring.GetTeamStartPosition(job.teamID)
		else
			job.waited = job.waited + 1
			return false
		end

		local unlock = job.unlock
		local faction = commanderDef and commanderDef.name:sub(1, 3) or "arm"
		local unitDef
		if type(unlock.spawn) == "table" then  -- { arm = "armrectr", cor = "cornecro", ... }
			unitDef = UnitDefNames[unlock.spawn[faction] or ""] or UnitDefNames[unlock.spawn.arm or ""]
		else                                   -- suffix: "mstor" -> armmstor / cormstor / legmstor
			unitDef = UnitDefNames[faction .. unlock.spawn] or UnitDefNames["arm" .. unlock.spawn]
		end
		local bx, by, bz
		if unitDef and x then bx, by, bz = findBuildSpot(unitDef.id, x, z) end
		if not bx then
			Spring.Echo("[AP] " .. unlock.name .. ": no room to place it; granting its resources only")
			grantResources(job.teamID, unlock.metal, unlock.energy)
			return true
		end

		Spring.CreateUnit(unitDef.id, bx, by, bz, 0, job.teamID)
		-- Next frame, once a new storage counts toward the team's capacity
		pendingFill[#pendingFill + 1] = {
			teamID = job.teamID,
			metal  = (unitDef.metalStorage  or 0) + (unlock.metal  or 0),
			energy = (unitDef.energyStorage or 0) + (unlock.energy or 0),
		}
		return true
	end

	local function updateHeadStarts()
		if #pendingFill > 0 then
			local fills = pendingFill
			pendingFill = {}
			for _, fill in ipairs(fills) do grantResources(fill.teamID, fill.metal, fill.energy) end
		end
		if #pendingSpawns > 0 then
			local waiting = {}
			for _, job in ipairs(pendingSpawns) do
				if not spawnHeadStart(job) then waiting[#waiting + 1] = job end
			end
			pendingSpawns = waiting
		end
	end

	registerUnlockHandler(UnlockTypes.RESOURCE, function(unlock, teamIDs)
		for _, teamID in ipairs(teamIDs) do
			if unlock.spawn then
				spawnCounts[teamID] = spawnCounts[teamID] or {}
				local used = (spawnCounts[teamID][unlock.name] or 0) + 1
				spawnCounts[teamID][unlock.name] = used
				if not unlock.max or used <= unlock.max then
					pendingSpawns[#pendingSpawns + 1] = { teamID = teamID, unlock = unlock, waited = 0 }
				elseif used == unlock.max + 1 then
					Spring.Echo("[AP] " .. unlock.name .. ": " .. unlock.max .. " per match reached for team " .. teamID .. "; skipping the rest")
				end
			else
				grantResources(teamID, unlock.metal, unlock.energy)
			end
		end
	end)

	function gadget:Initialize()
		Spring.Echo("[AP] Gadget Loading...")

		local names = VFS.Include("luarules/archipelago/always_allowed.lua")
		for _, name in ipairs(names) do
			local ud = UnitDefNames[name]
			if ud then
				alwaysAllowed[ud.id] = true
			else
				Spring.Echo("[AP] always_allowed: unknown unit " .. name)
			end
		end
		for unitDefID, ud in pairs(UnitDefs) do
			if ud.customParams and ud.customParams.iscommander then
				alwaysAllowed[unitDefID] = true
			end
			for _, optionDefID in ipairs(ud.buildOptions or {}) do buildable[optionDefID] = true end
		end
		Spring.Echo("[AP] Gadget Loaded!")

		gadgetHandler:RegisterAllowCommand(CMD.BUILD)

		GG.Archipelago = {
			SendCheck = sendCheck,
			IsAPTeam = isAPTeam,
			RegisterUnlockHandler = registerUnlockHandler,
		}
	end

	function gadget:GameFrame()
		updateHeadStarts()
	end

	-- Backup enforcement in case the Build Blocking API is missing.
	-- Build orders are negative command IDs: cmdID == -unitDefID
	function gadget:AllowCommand(unitID, unitDefID, teamID, cmdID, cmdParams, cmdOptions)
		if cmdID < 0 and isAPTeam(teamID) and isLocked(teamID, -cmdID) then
			return false
		end
		return true
	end

	-- Messages from a player's widget: "ap_hello" (this player uses Archipelago) and
	-- "ap_unlock:ARM_PAWN" (enum keys from unlocks.lua). Both apply to the sender's team.
	function gadget:RecvLuaMsg(msg, playerID)
		if msg:sub(1, 3) ~= "ap_" then return end
		local teamID = teamOfPlayer(playerID)
		if not teamID then return end

		if msg == "ap_hello" then
			addAPTeam(teamID)
			return
		end
		local unlockKey = msg:match("^ap_unlock:(.+)$")
		if unlockKey then
			addAPTeam(teamID)
			receiveUnlock(unlockKey, teamID)
		end
	end

	-- No victory check here: the goal is the set of map wins in ap_goals_match.lua,
	-- tracked by the client across matches.

--------------------------------------------------------------------------------
-- UNSYNCED: forwards this player's checks to LuaUI (the widget)
--------------------------------------------------------------------------------
else

	-- Every machine runs the synced code, so every check reaches every machine. Only
	-- the player on that team passes it on, so it goes to their own Archipelago slot.
	local function onCheck(_, teamID, locationName)
		if Spring.GetSpectatingState() or teamID ~= Spring.GetMyTeamID() then return end
		if Script.LuaUI("APLocationCheck") then
			Script.LuaUI.APLocationCheck(locationName)
		end
	end

	function gadget:Initialize()
		gadgetHandler:AddSyncAction("ap_check", onCheck)
	end

	function gadget:Shutdown()
		gadgetHandler:RemoveSyncAction("ap_check")
	end

end
