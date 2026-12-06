-- Archipelago relay WIDGET
-- Bridges the game and the Archipelago client (BARClient), which runs alongside BAR:
--   * Checks out: the gadget calls APLocationCheck, which appends "[AP_CHECK] <name>"
--     to CHECKS_FILE and flushes it right away (infolog.txt is buffered and can lag
--     by minutes), and also echoes it to infolog.txt as a fallback. The client tails
--     both and sends each check once.
--   * Session: while connected to a slot, the client rewrites SESSION_FILE every few
--     seconds ("seed=", "slot=", "heartbeat="). If the heartbeat stops changing (client
--     closed, crashed or disconnected), no more unlocks are applied.
--   * Unlocks in: the client keeps UNLOCKS_FILE up to date with every unlock received
--     so far: a "seed=<seed>" line, then APUnlock enum keys, one per line, in the order
--     received. This widget forwards each key it hasn't sent yet this match, but only
--     while the session is active and its seed matches the file's.
--   * Multiplayer: everything applies to this player's team only. Once this machine has
--     Archipelago files, the widget sends "ap_hello" so the gadget locks this team down;
--     players without them keep the full roster. The gadget only passes this widget the
--     checks this player's team earned.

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

-- Relative to BAR's data folder (next to infolog.txt). Must match the client (bridge.py).
local UNLOCKS_FILE  = "archipelago/received_unlocks.txt"
local SESSION_FILE  = "archipelago/session.txt"
local CHECKS_FILE   = "archipelago/checks.txt"
local POLL_SECONDS  = 1.0
local STALE_SECONDS = 10.0  -- client heartbeats every 2s
local TEXT_FROM_TOP = 110   -- status line position, in pixels below the top of the screen

local sentCount     = 0    -- unlock keys already forwarded this match
local helloSent     = false  -- told the gadget this team plays with Archipelago
local sentSeed             -- seed those keys came from
local sinceLastPoll = POLL_SECONDS
local readMethod           -- which reader worked, logged once

local session = {
	seed = nil,
	slot = nil,
	heartbeat = nil,
	sinceChange = math.huge,  -- seconds since the heartbeat value last changed
	active = false,
}

local checksFile           -- open handle to CHECKS_FILE, nil if io isn't available

-- Starts this match's checks file. The header line differs every match so the client
-- can tell a new file from the old one.
local function openChecksFile()
	if not (io and io.open) then return end
	if Spring.CreateDir then Spring.CreateDir("archipelago") end
	local ok, file = pcall(io.open, CHECKS_FILE, "w")
	if not (ok and file) then
		Spring.Echo("[AP] Couldn't write " .. CHECKS_FILE .. "; checks will reach the client through infolog.txt (slower)")
		return
	end
	file:write("# match " .. os.date("%Y-%m-%d %H:%M:%S") .. " " .. tostring(math.random(1, 1e9)) .. "\n")
	file:flush()
	checksFile = file
end

-- Called by the gadget's unsynced half
local function APLocationCheck(locationName)
	local line = "[AP_CHECK] " .. locationName
	if checksFile then
		checksFile:write(line .. "\n")
		checksFile:flush()
	end
	Spring.Echo(line)
end

local function readFile(path)
	-- Raw VFS reads the file from disk each call, not from the game archive
	local text = VFS.LoadFile(path, VFS.RAW)
	if text then
		readMethod = readMethod or "VFS.RAW"
		return text
	end
	-- Fallback for setups where raw VFS can't see the data folder
	if io and io.open then
		local ok, file = pcall(io.open, path, "r")
		if ok and file then
			text = file:read("*a")
			file:close()
			readMethod = readMethod or "io.open"
			return text
		end
	end
	return nil
end

-- Returns seed, keys
local function parseUnlocks(text)
	local seed
	local keys = {}
	for line in text:gmatch("[^\r\n]+") do
		local value = line:match("^seed=(.*)$")
		if value then
			seed = value
		else
			local key = line:match("^%s*([%w_]+)%s*$")
			if key then keys[#keys + 1] = key end
		end
	end
	return seed, keys
end

local function updateSession(elapsed)
	local text = readFile(SESSION_FILE)
	local fields = {}
	if text then
		for name, value in text:gmatch("(%w+)=([^\r\n]*)") do fields[name] = value end
	end

	if fields.heartbeat and fields.heartbeat ~= session.heartbeat then
		session.heartbeat = fields.heartbeat
		session.sinceChange = 0
	else
		session.sinceChange = session.sinceChange + elapsed
	end
	session.seed = fields.seed
	session.slot = fields.slot

	local active = text ~= nil and session.seed ~= nil and session.sinceChange <= STALE_SECONDS
	if active ~= session.active then
		session.active = active
		if active then
			Spring.Echo("[AP] Archipelago client connected: " .. tostring(session.slot) .. " (seed " .. session.seed .. ")")
		else
			Spring.Echo("[AP] Archipelago client not connected; unlocks paused until it reconnects")
		end
	end
end

local function forwardNewUnlocks()
	if not session.active then return end
	local text = readFile(UNLOCKS_FILE)
	if not text then return end

	local seed, keys = parseUnlocks(text)
	if seed ~= session.seed then return end  -- file from another seed; the client will replace it

	if seed ~= sentSeed then
		-- Different seed than what this match got so far; unit unlocks can't be taken
		-- back, but everything from the new seed is sent from the start.
		sentSeed = seed
		sentCount = 0
	elseif #keys < sentCount then
		sentCount = #keys  -- shouldn't happen within a seed; don't resend (resources would double)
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
	openChecksFile()
	widgetHandler:RegisterGlobal("APLocationCheck", APLocationCheck)
	Spring.Echo("[AP] Relay widget loaded; waiting for the Archipelago client (" .. SESSION_FILE .. ")")
end

function widget:Shutdown()
	widgetHandler:DeregisterGlobal("APLocationCheck")
	if checksFile then
		checksFile:close()
		checksFile = nil
	end
end

function widget:Update(dt)
	if Spring.GetSpectatingState() then return end

	sinceLastPoll = sinceLastPoll + dt
	if sinceLastPoll < POLL_SECONDS then return end
	local elapsed = sinceLastPoll
	sinceLastPoll = 0

	updateSession(elapsed)
	-- Wait for the match to start so the gadget is ready and teams exist
	if Spring.GetGameFrame() > 0 then
		-- An unlocks file (kept between runs) or a live session means this player uses
		-- Archipelago, even while the client is closed: their units stay locked.
		if not helloSent and (session.active or readFile(UNLOCKS_FILE)) then
			Spring.SendLuaRulesMsg("ap_hello")
			helloSent = true
		end
		forwardNewUnlocks()
	end
end

function widget:DrawScreen()
	if Spring.GetSpectatingState() then return end
	local vsx, vsy = Spring.GetViewGeometry()
	local text
	if session.active then
		text = "\255\120\220\120AP: " .. tostring(session.slot) .. " - " .. sentCount .. " unlocks"
	else
		text = "\255\255\170\080AP: client not connected - unlocks paused"
	end
	gl.Text(text, vsx * 0.5, vsy - TEXT_FROM_TOP, 14, "oc")
end
