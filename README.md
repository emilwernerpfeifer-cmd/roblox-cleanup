# roblox-cleanup

**v1.0.0** — Lightweight Cleanup / resource manager for Roblox (Luau).

Tracks connections, instances, threads, functions and custom objects so you can clean them all up with one call. Safer and simpler alternative to classic Janitor / Trove patterns.

## Features

- Add anything that needs cleanup (Instance, connection, function, thread, table with Destroy/Disconnect)
- Custom cleanup method name
- Child scopes with `extend`
- Cleanup continues even if one item errors
- Pure module, no game-specific ties
- Strict typed

## Quick Start

```luau
local Cleanup = require(path.to.Cleanup)

local scope = Cleanup.new()

-- Connection
local conn = somePart.Touched:Connect(function() end)
scope:add(conn)

-- Instance
local part = Instance.new("Part")
scope:add(part)

-- Function
scope:add(function()
	print("cleaned")
end)

-- Custom object
local obj = { value = 1 }
function obj:Destroy()
	self.value = 0
end
scope:add(obj)

-- Clean everything
scope:clean()

-- Or destroy the scope itself
scope:destroy()
```

## Child scopes

```luau
local child = scope:extend()
child:add(someOtherConnection)

-- Cleaning the parent also cleans the child
scope:clean()
```

## License

MIT
