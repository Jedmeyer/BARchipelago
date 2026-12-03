-- Archipelago relay WIDGET
-- Bridges the game and the Archipelago client (BARClient), which runs alongside BAR:
--   * Checks out: the gadget calls APLocationCheck, which echoes "[AP_CHECK] <name>"
--     to infolog.txt. The client tails infolog.txt and sends the check.
--   * Unlocks in: the client keeps UNLOCKS_FILE up to date with every unlock received
--     so far (APUnlock enum keys, one per line, in the order received). This widget
--     polls it and forwards each line it hasn't sent yet this match to the gadget.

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

-- Relative to BAR's data folder (next to infolog.txt). Must match the client.
local UNLOCKS_FILE  = "archipelago/received_unlocks.txt"
local POLL_SECONDS  = 1.0

local sentCount     = 0    -- lines of UNLOCKS_FILE already forwarded this match
local sinceLastPoll = POLL_SECONDS
local readMethod           -- which reader worked, logged once

-- Called by the gadget's unsynced half
local function APLocationCheck(locationName)
	Spring.Echo("[AP_CHECK] " .. locationName)
end

local function readUnlocksFile()
	-- Raw VFS reads the file from disk each call, not from the game archive
	local text = VFS.LoadFile(UNLOCKS_FILE, VFS.RAW)
	if text then
		readMethod = readMethod or "VFS.RAW"
		return text
	end
	-- Fallback for setups where raw VFS can't see the data folder
	if io and io.open then
		local ok, file = pcall(io.open, UNLOCKS_FILE, "r")
		if ok and file then
			text = file:read("*a")
			file:close()
			readMethod = readMethod or "io.open"
			return text
		end
	end
	return nil
end

local function parseKeys(text)
	local keys = {}
	for line in text:gmatch("[^\r\n]+") do
		local key = line:match("^%s*([%w_]+)%s*$")
		if key then keys[#keys + 1] = key end
	end
	return keys
end

local function forwardNewUnlocks()
	local text = readUnlocksFile()
	if not text then return end

	local keys = parseKeys(text)
	if #keys < sentCount then
		-- File got shorter: new slot or seed. Start over (unit unlocks are idempotent).
		Spring.Echo("[AP] " .. UNLOCKS_FILE .. " shrank; resending all unlocks")
		sentCount = 0
	end
	for i = sentCount + 1, #keys do
		Spring.SendLuaRulesMsg("ap_unlock:" .. keys[i])
	end
	if #keys > sentCount then
		Spring.Echo("[AP] Received " .. (#keys - sentCount) .. " unlock(s) via " .. tostring(readMethod))
	end
	sentCount = #keys
end

function widget:Initialize()
	if Spring.IsReplay() then
		widgetHandler:RemoveWidget(self)
		return
	end
	widgetHandler:RegisterGlobal("APLocationCheck", APLocationCheck)
	Spring.Echo("[AP] Relay widget loaded; reading unlocks from " .. UNLOCKS_FILE)
end

function widget:Shutdown()
	widgetHandler:DeregisterGlobal("APLocationCheck")
end

function widget:Update(dt)
	-- Wait for the match to start so the gadget is ready and teams exist
	if Spring.GetGameFrame() <= 0 then return end
	if Spring.GetSpectatingState() then return end

	sinceLastPoll = sinceLastPoll + dt
	if sinceLastPoll < POLL_SECONDS then return end
	sinceLastPoll = 0
	forwardNewUnlocks()
end
