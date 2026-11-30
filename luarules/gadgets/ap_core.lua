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

	local unlocked      = {armpw, amr}  -- [unitDefID] = true, filled by messages from the widget
	local alwaysAllowed = {         
        -- Hover start. Armada then cortex.     
        "corhp"       -- Hovercraft Platform  
        "corfhp"  -- Naval Hovercraft Platform
        "corch",      -- Construction Hovercraft   
        "corsh", -- Construction Hovercraft
        "cormex", -- COR MEX
        "corwin", -- COR Wind
        "corfrt", -- COR Floating Light AA
        "corrl", -- COR Light AA
        "cortide", -- Cor Tidals

        "armhp", -- Hovercraft Platform
        "armfhp", -- Naval Hovercraft Platform
        "armch" -- Construction Hovercraft
        "armsh" -- Construction Hovercraft
        "armmex", -- ARM Mex
        "armwin", -- ARM Wind
        "armfrt", -- ARM Light AA Floating
        "armrl", -- ARM Light AA
        "armtide", -- ARM Tidal
        }  -- commanders and anything you never want locked
	local checksSent    = {}  -- avoid sending the same check twice

	-- Only restrict human players; AI opponents keep their full roster
	local function isHumanTeam(teamID)
		if teamID == Spring.GetGaiaTeamID() then return false end
		local _, _, _, isAI = Spring.GetTeamInfo(teamID, false)
		return not isAI
	end

	local function isLocked(unitDefID)
		return not unlocked[unitDefID] and not alwaysAllowed[unitDefID]
	end

	local function sendCheck(locationName)
		if checksSent[locationName] then return end
		checksSent[locationName] = true
		SendToUnsynced("ap_check", locationName)
	end

	-- Grey out locked build buttons on a builder/factory
	local function refreshBuildButtons(unitID, unitDefID)
		local ud = UnitDefs[unitDefID]
		if not ud or not ud.buildOptions then return end
		for _, optionDefID in ipairs(ud.buildOptions) do
			local idx = Spring.FindUnitCmdDesc(unitID, -optionDefID)
			if idx then
				Spring.EditUnitCmdDesc(unitID, idx, { disabled = isLocked(optionDefID) })
			end
		end
	end

	local function refreshAllHumanUnits()
		for _, unitID in ipairs(Spring.GetAllUnits()) do
			if isHumanTeam(Spring.GetUnitTeam(unitID)) then
				refreshBuildButtons(unitID, Spring.GetUnitDefID(unitID))
			end
		end
	end

	function gadget:Initialize()
		Spring.Echo("[AP] widget loaded - Sync'd")
		for unitDefID, ud in pairs(UnitDefs) do
			if ud.customParams and ud.customParams.iscommander then
				alwaysAllowed[unitDefID] = true
			end
		end
	end

	function gadget:UnitCreated(unitID, unitDefID, teamID)
		if isHumanTeam(teamID) then
			refreshBuildButtons(unitID, unitDefID) 
			-- can optimize, runs on every unit now. Should be every 
		end
	end

	-- Build orders are negative command IDs: cmdID == -unitDefID
	-- NOTE: BAR's gadget handler may require registering which commands reach
	-- AllowCommand; check how existing BAR gadgets do it if this never fires.
	function gadget:AllowCommand(unitID, unitDefID, teamID, cmdID, cmdParams, cmdOptions)
		if cmdID < 0 and isHumanTeam(teamID) and isLocked(-cmdID) then
			return false
		end
		return true
	end

	-- Messages from the widget, e.g. "ap_unlock:armpw"
	function gadget:RecvLuaMsg(msg, playerID)
		local unitName = msg:match("^ap_unlock:(.+)$")
		if not unitName then return end
		local ud = UnitDefNames[unitName]
		if ud then
			unlocked[ud.id] = true
			refreshAllHumanUnits()
		else
			Spring.Echo("[AP] Unknown unit name: " .. unitName)
		end
	end

	-- Example milestone location: first factory built by a human
	function gadget:UnitFinished(unitID, unitDefID, teamID)
		local ud = UnitDefs[unitDefID]
		if isHumanTeam(teamID) and ud.isFactory then
			sendCheck("Build First Factory")
		end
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
