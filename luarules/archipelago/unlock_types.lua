---@enum APUnlockType
-- What happens when an unlock is received. ap_core dispatches each received unlock
-- to the handler registered for its type (GG.Archipelago.RegisterUnlockHandler).
local UnlockTypes = {
	UNIT_UNLOCK = "unit_unlock", -- units = { "unitname", ... } become buildable
	RESOURCE    = "resource",    -- metal = n, energy = n granted on receipt
	EVENT       = "event",       -- event = "id"; behaviour lives in whichever gadget registers it
}

return setmetatable(UnlockTypes, {
	__index = function(_, key)
		error("[AP] Unknown unlock type: " .. tostring(key), 2)
	end,
	__newindex = function()
		error("[AP] UnlockTypes table is read-only", 2)
	end,
})
