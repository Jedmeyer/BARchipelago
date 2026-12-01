local UnlockTypes = VFS.Include("luarules/archipelago/unlock_types.lua")

---@class APUnlockDef
---@field name string        Display name (AP item name); must be unique
---@field type APUnlockType
---@field units string[]?    UNIT_UNLOCK: unit def names made buildable
---@field metal number?      RESOURCE: metal granted
---@field energy number?     RESOURCE: energy granted
---@field event string?      EVENT: id passed to the registered event handler

---@enum APUnlock
-- Yes these aren't all "unlocks", but we're still calling them that.
local Unlocks = {
	-- Armada 
	ARM_BOT_FACTORY = { name = "Armada Bot Lab",          type = UnlockTypes.UNIT_UNLOCK, units = { "armlab" } },
	ARM_BOT_UNIT_PACK_1 = { name = "Armada Bot Unit Pack 1", type = UnlockTypes.UNIT_UNLOCK, units = {"armpw", "armwar"}},
	ARM_BOT_UNIT_PACK_2 = { name = "Armada Bot Unit Pack 2", type = UnlockTypes.UNIT_UNLOCK, units = {"armham", "armrectr"}},
	ARM_BOT_UNIT_PACK_3 = { name = "Armada Bot Unit Pack 3", type = UnlockTypes.UNIT_UNLOCK, units = {"armrock", "armck"}},
	ARM_BOT_UNIT_PACK_4 = { name = "Armada Bot Unit Pack 4", type = UnlockTypes.UNIT_UNLOCK, units = {"armflea", "armjeth"}},


	ARM_T2_BOT_FACTORY = { name = "Armada T2 Bot Lab"},
	ARM_T2_BOT_UNIT_PACK_1 = { name = "Armada T2 Bot Unit Pack 1", type = UnlockTypes.UNIT_UNLOCK, units = {"armack", "armaser", "armmark"}},
	ARM_T2_BOT_UNIT_PACK_2 = { name = "Armada T2 Bot Unit Pack 2", type = UnlockTypes.UNIT_UNLOCK, units = {"armfark", "armfast", "armspy" }},
	ARM_T2_BOT_UNIT_PACK_3 = { name = "Armada T2 Bot Unit Pack 3", type = UnlockTypes.UNIT_UNLOCK, units = {"armsnipe", "armfboy", "armaak"}},
	ARM_T2_BOT_UNIT_PACK_4 = { name = "Armada T2 Bot Unit Pack 4", type = UnlockTypes.UNIT_UNLOCK, units = {"armzeus", "armfido", "armmav"}},
	ARM_T2_BOT_UNIT_PACK_5 = { name = "Armada T2 Bot Unit Pack 5", type = UnlockTypes.UNIT_UNLOCK, units = {"armvader", "armspid", "armsptk", "armscab", "armdecom"}},
	-- Buildings


	-- Headstarts
	METAL_HEADSTART  = { name = "Metal Headstart",  type = UnlockTypes.RESOURCE, metal = 500 },
	ENERGY_HEADSTART = { name = "Energy Headstart", type = UnlockTypes.RESOURCE, energy = 2000 },
	REZBOT_HEADSTART = { name = "Rezbot Headstart", type = UnlockTypes.EVENT}
	-- Custom events (see GG.Archipelago.RegisterUnlockHandler)
	-- SOME_TRAP = { name = "Some Trap", type = UnlockTypes.EVENT, event = "some_trap" },

}

-- Unlocks are looked up by name when the client sends them, so two entries sharing
-- a name would silently shadow each other. Fail loudly instead.
do
	local seen = {}
	for key, unlock in pairs(Unlocks) do
		if type(unlock.name) ~= "string" or type(unlock.type) ~= "string" then
			error("[AP] Unlock " .. key .. " needs a name and a type")
		end
		if seen[unlock.name] then
			error("[AP] Duplicate Unlock name '" .. unlock.name .. "' used by " .. seen[unlock.name] .. " and " .. key)
		end
		seen[unlock.name] = key
	end
end

return setmetatable(Unlocks, {
	__index = function(_, key)
		error("[AP] Unknown Unlock key: " .. tostring(key), 2)
	end,
	__newindex = function()
		error("[AP] Unlocks table is read-only", 2)
	end,
})
