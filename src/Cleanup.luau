--!strict
-- Lightweight Cleanup / resource manager for Roblox (Luau).
-- Tracks objects that need cleanup and disposes them safely.
-- Continues cleaning even if one item errors.

export type CleanupMethod = string | true | nil

export type Options = {
	report: ((message: string) -> ())?, -- called when a cleanup function errors
}

export type Scope = {
	add: (self: Scope, object: any, method: CleanupMethod?) -> any,
	remove: (self: Scope, object: any) -> boolean,
	clean: (self: Scope) -> (),
	destroy: (self: Scope) -> (),
	extend: (self: Scope) -> Scope,
	attachToInstance: (self: Scope, instance: Instance) -> RBXScriptConnection,
	count: (self: Scope) -> number,
	isEmpty: (self: Scope) -> boolean,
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

		if type(object.Disconnect) == "function" then
			return function()
				object:Disconnect()
			end
		end
	end

	return nil
end

function Cleanup.new(options: Options?): Scope
	local report = if options then options.report else nil

	local items: { { object: any, cleanup: () -> () } } = {}
	local children: { Scope } = {}
	local cleaning = false

	local scope = {} :: Scope

	function scope:add(object: any, method: CleanupMethod?): any
		if cleaning then
			if report then
				report("[Cleanup] Cannot add during cleanup")
			end
			return object
		end

		local cleanupFn = getCleanup(object, method)
		if cleanupFn then
			table.insert(items, { object = object, cleanup = cleanupFn })
		end

		return object
	end

	function scope:remove(object: any): boolean
		if cleaning then
			return false
		end

		for i, entry in items do
			if entry.object == object then
				table.remove(items, i)
				pcall(entry.cleanup)
				return true
			end
		end
		return false
	end

	function scope:clean()
		if cleaning then
			return
		end
		cleaning = true

		for _, child in children do
			pcall(function()
				child:clean()
			end)
		end
		table.clear(children)

		for i = #items, 1, -1 do
			local entry = items[i]
			local ok, err = pcall(entry.cleanup)
			if not ok and report then
				report(`[Cleanup] cleanup error: {tostring(err)}`)
			end
		end
		table.clear(items)

		cleaning = false
	end

	function scope:destroy()
		self:clean()
		setmetatable(self, nil)
	end

	function scope:extend(): Scope
		local child = Cleanup.new(options)
		table.insert(children, child)
		return child
	end

	function scope:attachToInstance(instance: Instance): RBXScriptConnection
		local conn = instance.Destroying:Connect(function()
			self:clean()
		end)
		self:add(conn)
		return conn
	end

	function scope:count(): number
		return #items
	end

	function scope:isEmpty(): boolean
		return #items == 0 and #children == 0
	end

	return scope
end

return Cleanup
