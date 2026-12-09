function gadget:GetInfo()
	return {
		name    = "Archipelago - Match Goals",
		desc    = "Tracks and Reports Events for Archipelago Match Win Checks",
		author  = "Jedmeyer",
		date    = "2026",
		license = "MIT",
		layer   = 5, -- AP_Core Plugin is Lvl 0
		enabled = true,
	}
end

if not gadgetHandler:IsSyncedCode() then return end

local Locations = VFS.Include("luarules/archipelago/locations.lua")

-- Win as the faction your commander started as
local FACTION_WINS = {
	arm = Locations.MATCH_ARM_WIN,
	cor = Locations.MATCH_COR_WIN,
}

-- Win on a specific map with a lobby of a given shape. `map` is matched as a
-- lowercase substring of Game.mapName; check it against the real map names.
-- `allyTeams` = 2 means two sides (NvN); `minAllyTeams` = 16 means a 16-way FFA.
local MAP_WINS = {
	{ location = Locations.MATCH_SUPREME_8V8_WIN,          map = "supreme",   minCommanders = 16, allyTeams = 2 },
	{ location = Locations.MATCH_SALMIAKKI_8V8_WIN,        map = "salmiakki", minCommanders = 16, allyTeams = 2 },
	{ location = Locations.MATCH_MEDDITERRANEAN_16FFA_WIN, map = "mediterr",  minCommanders = 16, minAllyTeams = 16 },
}

local startFaction = {}  -- [teamID] = "arm" / "cor" / "leg", from the first commander the team gets

function gadget:UnitCreated(unitID, unitDefID, teamID)
	if startFaction[teamID] then return end
	local ud = UnitDefs[unitDefID]
	if ud and ud.customParams and ud.customParams.iscommander then
		startFaction[teamID] = ud.name:sub(1, 3)
	end
end

-- Teams (one commander each) and ally teams in the match, without Gaia
local function countPlayers()
	local gaiaTeam = Spring.GetGaiaTeamID()
	local _, _, _, _, _, gaiaAllyTeam = Spring.GetTeamInfo(gaiaTeam, false)
	local teams, allyTeams = 0, 0
	for _, teamID in ipairs(Spring.GetTeamList()) do
		if teamID ~= gaiaTeam then teams = teams + 1 end
	end
	for _, allyTeamID in ipairs(Spring.GetAllyTeamList()) do
		if allyTeamID ~= gaiaAllyTeam then allyTeams = allyTeams + 1 end
	end
	return teams, allyTeams
end

-- 1v3: the winning side is just you, against 3 commanders (one team of 3 or a 4-way FFA)
local function isOneVsThree(winningAllyTeam, commanders)
	return #Spring.GetTeamList(winningAllyTeam) == 1 and commanders == 4
end

local function mapWinMatches(goal, mapName, commanders, allyTeams)
	if not mapName:find(goal.map, 1, true) then return false end
	if commanders < goal.minCommanders then return false end
	if goal.allyTeams and allyTeams ~= goal.allyTeams then return false end
	if goal.minAllyTeams and allyTeams < goal.minAllyTeams then return false end
	return true
end

function gadget:GameOver(winningAllyTeams)
	local mapName = (Game.mapName or ""):lower()
	local commanders, allyTeams = countPlayers()

	for _, allyTeamID in ipairs(winningAllyTeams) do
		for _, teamID in ipairs(Spring.GetTeamList(allyTeamID)) do
			if GG.Archipelago.IsAPTeam(teamID) then
				local factionWin = FACTION_WINS[startFaction[teamID] or ""]
				if factionWin then GG.Archipelago.SendCheck(factionWin, teamID) end

				if isOneVsThree(allyTeamID, commanders) then
					GG.Archipelago.SendCheck(Locations.MATCH_1V3_WIN, teamID)
				end

				for _, goal in ipairs(MAP_WINS) do
					if mapWinMatches(goal, mapName, commanders, allyTeams) then
						GG.Archipelago.SendCheck(goal.location, teamID)
					end
				end
			end
		end
	end
end
