-- controls: non-mutating props, disabled vs locked veil/press, icon+text button, toggle, slider, adaptive

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local ui = require(ReplicatedStorage.Packages.bright)
local vide = require(ReplicatedStorage.Packages.vide)

local screen = sim.screen("controls")

-- 1. caller props table is not mutated across calls
local shared_props = { text = "Click", palette = "blue", Size = UDim2.fromScale(0.3, 0.1) }
local b1 = ui.button(shared_props)
local b2 = ui.button(shared_props)
assert(shared_props.text == "Click" and shared_props.palette == "blue", "button must not strip caller props")
assert(#shared_props == 0, "button must not insert children into caller props")
assert(b1.Title.Text == "Click" and b2.Title.Text == "Click", "reused props table should produce identical buttons")
b1:Destroy()
b2:Destroy()

-- 2. disabled (Veil visible, Interactable false, no hover grow) vs locked (no Veil, Interactable true, no hover grow, shakes) vs active
local is_disabled = vide.source(true)
local is_locked = vide.source(true)
local activated_count = 0
local dis_btn, lock_btn, active_btn, both_btn

local destroy = vide.mount(function()
	dis_btn = ui.button { Name = "Dis", text = "Max", disabled = is_disabled, Parent = screen }
	lock_btn = ui.button {
		Name = "Lock",
		text = "$99K",
		locked = is_locked,
		Parent = screen,
		Activated = function() activated_count += 1 end,
	}
	active_btn = ui.button {
		Name = "Both",
		text = "Buy",
		image = ui.theme.asset.icon.cash,
		Parent = screen,
	}
	both_btn = ui.button {
		Name = "Mixed",
		text = "Both",
		disabled = is_disabled,
		locked = is_locked,
		Parent = screen,
	}
	return { dis_btn, lock_btn, active_btn, both_btn }
end, screen)

assert(dis_btn:FindFirstChild("Veil") and dis_btn.Veil.Visible == true, "disabled button should show Veil")
assert(dis_btn.Interactable == false, "disabled button should not be interactable")
sim.hover(dis_btn)
assert(dis_btn:FindFirstChild("press_scale") == nil or dis_btn.press_scale.Scale == 1, "disabled button should not grow on hover")

assert(lock_btn:FindFirstChild("Veil") == nil, "locked-only button should not have Veil")
assert(lock_btn.Interactable == true, "locked button must stay interactable")
sim.hover(lock_btn)
assert(lock_btn:FindFirstChild("press_scale") == nil or lock_btn.press_scale.Scale == 1, "locked button should not grow on hover")
sim.click(lock_btn)
assert(activated_count == 0, "locked click must not run Activated")

is_locked(false)
sim.click(lock_btn)
assert(activated_count == 1, "unlocked click should run Activated")

assert(active_btn:FindFirstChild("Content") and active_btn.Content:FindFirstChild("Icon") and active_btn.Content:FindFirstChild("Title"), "button with image + text should render Content row")
sim.hover(active_btn)
assert(active_btn:FindFirstChild("press_scale") and active_btn.press_scale.Scale == 1.05, "active button should grow on hover")

-- both_btn shows Veil only when disabled is true
is_disabled(false)
assert(both_btn.Veil.Visible == false, "Veil hides when disabled becomes false")

-- 3. toggle: TrackHit and Bool flip source and invoke changed; disabled blocks flips
local toggle_on = vide.source(false)
local toggle_changes = {}
local toggle_disabled = vide.source(false)
local toggle
local destroy_toggle = vide.mount(function()
	toggle = ui.toggle {
		Name = "Music",
		on = toggle_on,
		disabled = toggle_disabled,
		changed = function(v) table.insert(toggle_changes, v) end,
		Size = UDim2.fromScale(0.3, 0.12),
	}
	return toggle
end, screen)

sim.click(toggle.TrackHit)
assert(toggle_on() == true and toggle_changes[#toggle_changes] == true, "clicking TrackHit should flip toggle on")
sim.click(toggle.Bool)
assert(toggle_on() == false and toggle_changes[#toggle_changes] == false, "clicking Bool should flip toggle off")
toggle_disabled(true)
sim.click(toggle.TrackHit)
assert(toggle_on() == false, "disabled toggle should not flip")
destroy_toggle()
toggle:Destroy()

-- 4. slider: value clamping, bar/knob ratio, and disabled
local vol = vide.source(5)
local slider_disabled = vide.source(false)
local last_vol = nil
local slider
local destroy_slider = vide.mount(function()
	slider = ui.slider {
		Name = "Volume",
		value = vol,
		min = 0,
		max = 10,
		step = 2.5,
		disabled = slider_disabled,
		changed = function(v) last_vol = v end,
		Size = UDim2.fromScale(0.5, 0.06),
	}
	return slider
end, screen)

assert(slider.Fill.Bar.Size.X.Scale == 0.5 and slider.Knob.Position.X.Scale == 0.5, "slider should start at 0.5")
vol(20)
assert(slider.Fill.Bar.Size.X.Scale == 1 and slider.Knob.Position.X.Scale == 1, "slider should clamp high values to 1")
vol(-5)
assert(slider.Fill.Bar.Size.X.Scale == 0 and slider.Knob.Position.X.Scale == 0, "slider should clamp low values to 0")

slider.AbsoluteSize = Vector2.new(200, 20)
slider.AbsolutePosition = Vector2.new(100, 50)
sim.fire(slider.Hit, "InputBegan", { UserInputType = Enum.UserInputType.MouseButton1, Position = Vector2.new(172, 60) })
assert(vol() == 2.5 and last_vol == 2.5, `slider should snap drag to step 2.5, got {vol()}`)
slider_disabled(true)
sim.fire(UserInputService, "InputChanged", { UserInputType = Enum.UserInputType.MouseMovement, Position = Vector2.new(300, 60) })
assert(vol() == 2.5, "disabled slider should ignore drag")
sim.fire(UserInputService, "InputEnded", { UserInputType = Enum.UserInputType.MouseButton1, Position = Vector2.new(300, 60) })
destroy_slider()
slider:Destroy()

-- 5. adaptive: responds to camera swap/resize and cleans up on Destroy
local orig_cam = workspace.CurrentCamera
local orig_vp = orig_cam.ViewportSize
local orig_touch, orig_mouse, orig_kb = UserInputService.TouchEnabled, UserInputService.MouseEnabled, UserInputService.KeyboardEnabled
UserInputService.TouchEnabled = true
UserInputService.MouseEnabled = false
UserInputService.KeyboardEnabled = false

local adaptive = ui.adaptive { phone = 1.4, tablet = 1.1, desktop = 1.0 }
adaptive.Parent = screen
orig_cam.ViewportSize = Vector2.new(844, 390)
assert(adaptive.Scale == 1.4, `expected phone scale 1.4, got {adaptive.Scale}`)
local cam2 = Instance.new("Camera")
cam2.ViewportSize = Vector2.new(1180, 820)
workspace.CurrentCamera = cam2
assert(adaptive.Scale == 1.1, `expected tablet scale 1.1 after camera swap, got {adaptive.Scale}`)

-- touchscreen laptop with mouse enabled resolves to desktop
UserInputService.MouseEnabled = true
assert(ui.device() == "desktop", `touchscreen laptop with mouse should be desktop, got {ui.device()}`)

adaptive:Destroy()
cam2.ViewportSize = Vector2.new(844, 390)
assert(adaptive.Scale == 1.1, "destroyed adaptive scale should stop listening to ViewportSize")

workspace.CurrentCamera = orig_cam
orig_cam.ViewportSize = orig_vp
UserInputService.TouchEnabled = orig_touch
UserInputService.MouseEnabled = orig_mouse
UserInputService.KeyboardEnabled = orig_kb

-- 6. window defaults SelectionGroup = true
local win = ui.window { Name = "Modal", title = "Modal", Parent = screen }
assert(win.SelectionGroup == true, "window should default SelectionGroup = true")
win:Destroy()

destroy()
screen:ClearAllChildren()
print("controls ok")
