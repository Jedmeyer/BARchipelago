-- Archipelago relay WIDGET
-- Place in: <BAR .sdd folder>/luaui/widgets/archipelago_relay.lua
-- (or your user widgets folder while prototyping)

function widget:GetInfo()
	return {
		name    = "Archipelago Relay",
		desc    = "Passes AP items into the game and AP checks out to the client",
		author  = "Jedmeyer",
		date    = "2026",
		license = "GNU GPL, v2 or later",
		layer   = 0,
		enabled = true,
	}
end

-- Placeholder: in the real mod these come from the Python client
-- (via a file it writes or a socket). Hardcoded here for testing.
-- APUnlock enum keys from luarules/archipelago/unlocks.lua.
local receivedUnlocks = { "ARM_BOT_FACTORY", "ARM_PAWN", "ARM_BOT_CON" }

-- Called by the gadget's unsynced half
local function APLocationCheck(locationName)
	-- Tagged line the Python client can pick up by tailing infolog.txt
	Spring.Echo("[AP_CHECK] " .. locationName)
end

function widget:Initialize()
	Spring.Echo("[AP] widget loaded - Unsync'd")
	widgetHandler:RegisterGlobal("APLocationCheck", APLocationCheck)
end

function widget:Shutdown()
	widgetHandler:DeregisterGlobal("APLocationCheck")
end

-- Send everything received so far once the match starts
function widget:GameStart()
	for _, unlockKey in ipairs(receivedUnlocks) do
		Spring.SendLuaRulesMsg("ap_unlock:" .. unlockKey)
	end
end
