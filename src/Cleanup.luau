--!strict
-- Lightweight Cleanup / resource manager for Roblox (Luau).
-- Tracks objects that need cleanup and disposes them safely.
-- Continues cleaning even if one item errors.

export type CleanupMethod = string | true | nil

export type Scope = {
	add: (self: Scope, object: any, method: CleanupMethod?) -> any,
	clean: (self: Scope) -> (),
	destroy: (self: Scope) -> (),
	extend: (self: Scope) -> Scope,
}

local Cleanup = {}

local function getCleanup(object: any, method: CleanupMethod?): (() -> ())?
	if object == nil then
		return nil
	end

	if typeof(object) == "Instance" then
		return function()
			object:Destroy()
		end
	end

	if typeof(object) == "RBXScriptConnection" then
		return function()
			object:Disconnect()
		end
	end

	if type(object) == "function" then
		return object
	end

	if type(object) == "thread" then
		return function()
			task.cancel(object)
		end
	end

	if type(object) == "table" then
		if method == true then
			-- treat table as callable
			return function()
				object()
			end
		end

		local methodName = if type(method) == "string" then method else "Destroy"
		local fn = object[methodName]
		if type(fn) == "function" then
			return function()
				fn(object)
			end
		end

		-- fallback to Disconnect if present
		if type(object.Disconnect) == "function" then
			return function()
				object:Disconnect()
			end
		end
	end

	return nil
end

function Cleanup.new(): Scope
	local items: { { object: any, cleanup: () -> () } } = {}
	local children: { Scope } = {}
	local cleaning = false

	local scope = {} :: Scope

	function scope:add(object: any, method: CleanupMethod?): any
		if cleaning then
			warn("[Cleanup] Cannot add during cleanup")
			return object
		end

		local cleanupFn = getCleanup(object, method)
		if cleanupFn then
			table.insert(items, { object = object, cleanup = cleanupFn })
		end

		return object
	end

	function scope:clean()
		if cleaning then
			return
		end
		cleaning = true

		-- clean children first
		for _, child in children do
			pcall(function()
				child:clean()
			end)
		end
		table.clear(children)

		-- clean own items (reverse order, like stack)
		for i = #items, 1, -1 do
			local entry = items[i]
			pcall(entry.cleanup)
		end
		table.clear(items)

		cleaning = false
	end

	function scope:destroy()
		self:clean()
		-- prevent further use
		setmetatable(self, nil)
	end

	function scope:extend(): Scope
		local child = Cleanup.new()
		table.insert(children, child)
		return child
	end

	return scope
end

return Cleanup
