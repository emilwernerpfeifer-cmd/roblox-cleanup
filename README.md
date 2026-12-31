# roblox-cleanup

**v1.1.0** — Lightweight Cleanup / resource manager for Roblox (Luau).

Tracks connections, instances, threads, functions and custom objects so you can clean them all up with one call. Safer and simpler alternative to classic Janitor / Trove patterns.

## Features

- Add anything that needs cleanup (Instance, connection, function, thread, table with Destroy/Disconnect)
- Custom cleanup method name
- Child scopes with `extend`
- `remove` single items
- `attachToInstance` — auto-clean when an Instance is destroyed
- `count` / `isEmpty`
- Cleanup continues even if one item errors (optional report callback)
- Pure module, no game-specific ties
- Strict typed

## Quick Start

```luau
local Cleanup = require(path.to.Cleanup)

local scope = Cleanup.new({
	report = warn, -- optional, called when a cleanup function errors
})

-- Connection
local conn = somePart.Touched:Connect(function() end)
scope:add(conn)

-- Instance
local part = Instance.new("Part")
scope:add(part)

-- Auto-clean when a character dies / is removed
scope:attachToInstance(character)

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

-- Remove one item early
scope:remove(conn)

print(scope:count()) -- number of tracked items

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

## Credits

Wenn du dieses System in deinem Spiel oder Projekt verwendest, erwähne bitte **emilwernerpfeifer** in den Credits / About / Beschreibung.

## License

MIT
