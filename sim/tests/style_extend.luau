-- style.extend: deep merge, base immutability, list replacement, clearing optional fields with false, and ui.with isolation

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local bright = require(ReplicatedStorage.Packages.bright)

local glass = bright.styles.glass
assert(glass.surface.glow ~= nil, "glass style should define glow")
assert(glass.surface.gradient ~= nil, "glass style should define gradient")

local flat_glass = bright.extend(glass, {
	surface = {
		glow = false,
		gradient = false,
		corner = UDim.new(0.1, 0),
	},
	button = { studs = false },
	palette = {
		green = { face = { Color3.new(0, 1, 0), Color3.new(0, 0.5, 0) } },
	},
})

-- optional non-boolean fields clear to nil, boolean fields stay false
assert(flat_glass.surface.glow == nil, "false on non-boolean glow should clear to nil")
assert(flat_glass.surface.gradient == nil, "false on non-boolean gradient should clear to nil")
assert(flat_glass.button.studs == false, "false on boolean studs should stay false")
assert(flat_glass.surface.corner == UDim.new(0.1, 0), "override corner should apply")
assert(flat_glass.surface.stroke == glass.surface.stroke, "unspecified sibling keys should merge from base")
assert(#flat_glass.palette.green.face == 2 and flat_glass.palette.green.face[1] == Color3.new(0, 1, 0), "list override should replace")

-- empty table replaces a list instead of silently merging/keeping it
local cleared_list = bright.extend(glass, {
	surface = { gradient = {} },
})
assert(type(cleared_list.surface.gradient) == "table" and #cleared_list.surface.gradient == 0, "empty table should replace inherited list")

-- base style must remain untouched
assert(glass.surface.glow ~= nil, "base glass glow must not be mutated")
assert(glass.surface.gradient ~= nil, "base glass gradient must not be mutated")
assert(glass.surface.corner ~= UDim.new(0.1, 0), "base glass corner must not be mutated")

-- nil overrides returns an independent clone
local clone_glass = bright.extend(glass, nil)
clone_glass.name = "clone"
assert(glass.name == "glass", "nil overrides clone must not mutate base")

-- ui.with isolates theme instances
local ui_a = bright.with(flat_glass)
local ui_b = bright.with(bright.styles.scifi)
assert(ui_a.theme.name == "glass" and ui_b.theme.name == "scifi", "ui.with should keep styles separate")

sim.screen("style_extend")
print("style_extend ok")
