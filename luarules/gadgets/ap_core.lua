-- Archipelago bridge GADGET for Beyond All Reason
-- Place in: <BAR .sdd folder>/luarules/gadgets/game_archipelago.lua

function gadget:GetInfo()
	return {
		name    = "Archipelago Bridge",
		desc    = "Restricts human builds to AP unlocks and reports location checks",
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

	local unlocked      = {}  -- [unitDefID] = true, filled by messages from the widget. Imported during Initialization.
	local alwaysAllowed = {
        }  -- commanders and anything you never want locked. Imported during initialization.
	local checksSent    = {}  -- avoid sending the same check twice. Imported during initialization.

	local Unlocks        = VFS.Include("luarules/archipelago/unlocks.lua")
	local UnlockTypes    = VFS.Include("luarules/archipelago/unlock_types.lua")
	-- Plain copy of the enum for lookups from messages: the enum's __index errors on
	-- unknown keys, a bad message shouldn't crash the gadget, and synced Lua has no rawget.
	local unlocksByKey   = {}
	for key, unlock in pairs(Unlocks) do unlocksByKey[key] = unlock end
	local unlockHandlers = {}  -- [APUnlockType] = function(unlock, teamIDs); [UnlockTypes.EVENT] is a table keyed by event id

	-- Only restrict human players; AI opponents keep their full roster
	local function isHumanTeam(teamID)
		if teamID == Spring.GetGaiaTeamID() then return false end
		local _, _, _, isAI = Spring.GetTeamInfo(teamID, false)
		return not isAI
	end

	local function isLocked(unitDefID)
		return not unlocked[unitDefID] and not alwaysAllowed[unitDefID]
	end

    ---@param locationName APLocation
	local function sendCheck(locationName)
		if checksSent[locationName] then return end
		checksSent[locationName] = true
		SendToUnsynced("ap_check", locationName)
	end

	local function humanTeams()
		local teams = {}
		for _, teamID in ipairs(Spring.GetTeamList()) do
			if isHumanTeam(teamID) then teams[#teams + 1] = teamID end
		end
		return teams
	end

	-- Locked units are shown greyed out ("disabled") in BAR's build menus through BAR's
	-- Build Blocking API (luarules/gadgets/api_build_blocking.lua), which also rejects
	-- build orders for them. Marking the command descriptions disabled would hide them.
	local BLOCK_REASON  = "archipelago"
	local blocksApplied = false

	local function buildBlocking()
		local api = GG.BuildBlocking
		if api and api.AddBlockedUnit and api.RemoveBlockedUnit then return api end
	end

	local function applyInitialBlocks()
		local api = buildBlocking()
		if blocksApplied or not api then return end
		blocksApplied = true

		local buildable = {}
		for _, ud in pairs(UnitDefs) do
			for _, optionDefID in ipairs(ud.buildOptions or {}) do buildable[optionDefID] = true end
		end
		local teams = humanTeams()
		local count = 0
		for unitDefID in pairs(buildable) do
			if isLocked(unitDefID) then
				count = count + 1
				for _, teamID in ipairs(teams) do api.AddBlockedUnit(unitDefID, teamID, BLOCK_REASON) end
			end
		end
		Spring.Echo("[AP] Greyed out " .. count .. " locked unit types")
	end

	local function unblock(unitDefID)
		local api = buildBlocking()
		if not (blocksApplied and api) then return end  -- not applied yet: isLocked covers it then
		for _, teamID in ipairs(humanTeams()) do api.RemoveBlockedUnit(unitDefID, teamID, BLOCK_REASON) end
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
	local function receiveUnlock(unlockKey)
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
		handler(unlock, humanTeams())
	end

	registerUnlockHandler(UnlockTypes.UNIT_UNLOCK, function(unlock)
		for _, unitName in ipairs(unlock.units or {}) do
			local ud = UnitDefNames[unitName]
			if ud then
				if isLocked(ud.id) then
					unlocked[ud.id] = true
					unblock(ud.id)
				end
			else
				Spring.Echo("[AP] Unlock '" .. unlock.name .. "': unknown unit " .. unitName)
			end
		end
	end)

	registerUnlockHandler(UnlockTypes.RESOURCE, function(unlock, teamIDs)
		for _, teamID in ipairs(teamIDs) do
			if unlock.metal  then Spring.AddTeamResource(teamID, "metal",  unlock.metal)  end
			if unlock.energy then Spring.AddTeamResource(teamID, "energy", unlock.energy) end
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
		end
        Spring.Echo("[AP] Gadget Loaded!")
        
        gadgetHandler:RegisterAllowCommand(CMD.BUILD)
        applyInitialBlocks()  -- or on the first frame, if the Build Blocking API isn't up yet

        GG.Archipelago = { 
            SendCheck = sendCheck,
            IsHumanTeam = isHumanTeam,
            RegisterUnlockHandler = registerUnlockHandler,
        }

	end

	function gadget:GameFrame()
		if not blocksApplied then
			applyInitialBlocks()
			if not blocksApplied then
				blocksApplied = true  -- old BAR without the API: AllowCommand below still enforces
				Spring.Echo("[AP] BAR's Build Blocking API not found; locked units won't be greyed out")
			end
		end
	end

	-- Backup enforcement in case the Build Blocking API is missing.
	-- Build orders are negative command IDs: cmdID == -unitDefID
	function gadget:AllowCommand(unitID, unitDefID, teamID, cmdID, cmdParams, cmdOptions)
		if cmdID < 0 and isHumanTeam(teamID) and isLocked(-cmdID) then
			return false
		end
		return true
	end

	-- Messages from the widget, e.g. "ap_unlock:ARM_PAWN" (enum keys from unlocks.lua)
	function gadget:RecvLuaMsg(msg, playerID)
		local unlockKey = msg:match("^ap_unlock:(.+)$")
		if unlockKey then receiveUnlock(unlockKey) end
	end

	-- Scenario victory location
	function gadget:GameOver(winningAllyTeams)
		for _, allyTeamID in ipairs(winningAllyTeams) do
			for _, teamID in ipairs(Spring.GetTeamList(allyTeamID)) do
				if isHumanTeam(teamID) then
					sendCheck("Scenario Victory")
					return
				end
			end
		end
	end

--------------------------------------------------------------------------------
-- UNSYNCED: forwards synced events to LuaUI (the widget)
--------------------------------------------------------------------------------
else

	local function onCheck(_, locationName)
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
