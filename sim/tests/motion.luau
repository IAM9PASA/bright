-- motion: loops run, pause holds them, presence pauses loops while closed, shake can't drift

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ui = require(ReplicatedStorage.Packages.bright)
local vide = require(ReplicatedStorage.Packages.vide)

local screen = sim.screen("motion")
local open = vide.source(true)
local spinner, bobber, inner

vide.mount(function()
	spinner = ui.icon { Name = "Spinner", Size = UDim2.fromScale(0.1, 0.1), ui.motion.spin(90) }
	bobber = ui.icon { Name = "Bobber", Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.1, 0.1), ui.motion.bob(0.02, 3, 0, 4) }
	inner = ui.icon { Name = "Inner", Size = UDim2.fromScale(0.2, 0.2), ui.motion.spin(180) }
	return {
		spinner,
		bobber,
		ui.presence { Name = "Popup", open = open, Size = UDim2.fromScale(0.4, 0.4), inner },
	}
end, screen)

sim.step(1)
assert(math.abs(spinner.Rotation - 90) < 3, `spin should turn 90 deg in 1s, got {spinner.Rotation}`)
assert(bobber.Position ~= UDim2.fromScale(0.5, 0.5), "bob should move")

-- pausing the screen holds every loop
ui.motion.pause(screen, true)
local held = spinner.Rotation
sim.step(0.5)
assert(spinner.Rotation == held, "paused screen should hold loops")
ui.motion.pause(screen, false)

-- a closed presence pauses loops inside it but not outside
open(false)
sim.step(0.05)
local popup = screen.Popup
assert(popup.Fade.Size == UDim2.fromScale(1.6, 1.6), `Fade should overscan at 1.6x, got {popup.Fade.Size.X.Scale}`)
assert(popup.Still.Size == UDim2.fromScale(1.6, 1.6), `Still should overscan at 1.6x, got {popup.Still.Size.X.Scale}`)
local content = popup:FindFirstChild("Content", true)
assert(content and content.Size == UDim2.fromScale(0.625, 0.625), "Content should invert Fade/Still overscan at 0.625x")
sim.step(1)
local inner_held, outer_before = inner.Rotation, spinner.Rotation
sim.step(0.5)
assert(inner.Rotation == inner_held, "loops in a closed presence should stop")
assert(spinner.Rotation ~= outer_before, "loops outside should keep running")
open(true)
sim.step(0.5)
assert(inner.Rotation ~= inner_held, "loops resume when the presence opens")

-- a presence destroyed while its root lives on (ResetOnSpawn gui) must not touch its locked Parent
local doomed_open = vide.source(true)
local doomed
local destroy_doomed = vide.mount(function()
	doomed = ui.presence { Name = "Doomed", open = doomed_open, Size = UDim2.fromScale(0.2, 0.2) }
	return doomed
end, screen)
sim.step(1)
doomed:Destroy()
doomed_open(false)
sim.step(1)
destroy_doomed()

-- spam shake: always back to the resting rotation
local button = ui.button { Name = "Shaky", text = "No", Parent = screen, Rotation = 5 }
for _ = 1, 6 do
	ui.motion.shake(button)
	sim.step(0.03)
end
sim.step(1)
assert(button.Rotation == 5, `shake should land on rest (5), got {button.Rotation}`)

-- bob with sway + shake: shake snapshots resting rotation and pauses sway without drift
local swayer
local destroy_sway = vide.mount(function()
	swayer = ui.icon { Name = "Swayer", Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.1, 0.1), Rotation = 3, ui.motion.bob(0.02, 4, 0, 6) }
	return swayer
end, screen)
sim.step(0.25)
assert(swayer:GetAttribute("bright_rest_rotation") == 3, `bob should save rest rotation 3, got {swayer:GetAttribute("bright_rest_rotation")}`)
ui.motion.shake(swayer)
sim.step(0.4)
assert(swayer:GetAttribute("bright_rest_rotation") == 3, "shake should keep bob's saved rest rotation")
assert(math.abs(swayer.Rotation - 3) <= 6.01, `swayer rotation should stay centered on rest (3), got {swayer.Rotation}`)
destroy_sway()
swayer:Destroy()
print("motion ok")
