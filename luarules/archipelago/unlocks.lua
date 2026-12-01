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
	-- Units
	ARM_BOT_FACTORY = { name = "Armada Bot Lab",          type = UnlockTypes.UNIT_UNLOCK, units = { "armlab" } },
	ARM_PAWN        = { name = "Armada Pawn",             type = UnlockTypes.UNIT_UNLOCK, units = { "armpw" } },
	ARM_BOT_CON     = { name = "Armada Construction Bot", type = UnlockTypes.UNIT_UNLOCK, units = { "armck" } },

	-- Buildings


	-- Headstarts
	METAL_HEADSTART  = { name = "Metal Headstart",  type = UnlockTypes.RESOURCE, metal = 500 },
	ENERGY_HEADSTART = { name = "Energy Headstart", type = UnlockTypes.RESOURCE, energy = 2000 },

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
