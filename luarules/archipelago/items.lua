---@enum APItem
-- Yes these aren't all "items", but we're still calling them that.
local Items = {        
    -- Units
    

    -- Buildings


    -- Headstarts



}


do
	local seen = {}
	for key, name in pairs(Items) do
		if seen[name] then
			error("[AP] Duplicate Item name '" .. name .. "' used by " .. seen[name] .. " and " .. key)
		end
		seen[name] = key
	end
end

return setmetatable(Items, {
	__index = function(_, key)
		error("[AP] Unknown Item key: " .. tostring(key), 2)
	end,
	__newindex = function()
		error("[AP] Items table is read-only", 2)
	end,
})