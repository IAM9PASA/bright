-- lint fixture: verify every static rule in src/lint.luau and root boundary scoping

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ui = require(ReplicatedStorage.Packages.bright)

local function has_rule(problems, rule, level)
	for _, p in problems do
		if p.rule == rule and (level == nil or p.level == level) then
			return true
		end
	end
	return false
end

local screen = sim.screen("lint_rules")

-- 1. scale size: GuiObject offset Size, UICorner offset, UISizeConstraint, CellSize, CanvasSize, TileSize
local root = Instance.new("Frame")
root.Name = "Fixtures"
root.Size = UDim2.fromScale(1, 1)
root.BackgroundTransparency = 1
root.BorderSizePixel = 0
root.Parent = screen

local bad_size = Instance.new("Frame")
bad_size.Size = UDim2.new(0.2, 10, 0.2, 0)
bad_size.BackgroundTransparency = 1
bad_size.Parent = root
assert(has_rule(ui.lint(bad_size), "scale size", "fail"), "offset Size should fail")

local bad_corner = Instance.new("UICorner")
bad_corner.CornerRadius = UDim.new(0, 8)
bad_corner.Parent = root
assert(has_rule(ui.lint(bad_corner), "scale size", "fail"), "offset CornerRadius should fail")
bad_corner:Destroy()

local bad_limit = Instance.new("UISizeConstraint")
bad_limit.MinSize = Vector2.new(50, 0)
bad_limit.Parent = root
assert(has_rule(ui.lint(bad_limit), "scale size", "fail"), "UISizeConstraint should fail")
bad_limit:Destroy()

local bad_scroll = Instance.new("ScrollingFrame")
bad_scroll.Size = UDim2.fromScale(1, 1)
bad_scroll.CanvasSize = UDim2.fromOffset(0, 500)
bad_scroll.ScrollBarThickness = 0
bad_scroll.Parent = root
assert(has_rule(ui.lint(bad_scroll), "scale size", "fail"), "offset CanvasSize should fail")
bad_scroll:Destroy()

local bad_tile = Instance.new("ImageLabel")
bad_tile.Size = UDim2.fromScale(1, 1)
bad_tile.ScaleType = Enum.ScaleType.Tile
bad_tile.TileSize = UDim2.fromOffset(32, 32)
bad_tile.Parent = root
assert(has_rule(ui.lint(bad_tile), "scale size", "fail"), "offset TileSize on Tile image should fail")
bad_tile:Destroy()

-- 2. scale position: offset Position fails outside layout, skipped inside layout
bad_size.Size = UDim2.fromScale(0.2, 0.2)
bad_size.Position = UDim2.fromOffset(12, 0)
assert(has_rule(ui.lint(bad_size), "scale position", "fail"), "offset Position outside layout should fail")
local list_holder = Instance.new("Frame")
list_holder.Size = UDim2.fromScale(1, 1)
list_holder.BackgroundTransparency = 1
list_holder.Parent = root
local list_layout = Instance.new("UIListLayout")
list_layout.Padding = UDim.new(0, 6)
list_layout.Parent = list_holder
bad_size.Parent = list_holder
assert(has_rule(ui.lint(list_holder), "scale padding", "fail"), "offset UIListLayout Padding should fail")
assert(not has_rule(ui.lint(list_holder), "scale position", "fail"), "offset Position inside layout should be skipped")
list_holder:Destroy()

-- 3. scale padding: UIPadding and UIGridLayout
local bad_pad = Instance.new("UIPadding")
bad_pad.PaddingLeft = UDim.new(0, 4)
bad_pad.Parent = root
assert(has_rule(ui.lint(bad_pad), "scale padding", "fail"), "offset UIPadding should fail")
bad_pad:Destroy()

local bad_grid = Instance.new("UIGridLayout")
bad_grid.CellSize = UDim2.fromOffset(100, 100)
bad_grid.CellPadding = UDim2.fromOffset(4, 4)
bad_grid.Parent = root
local grid_problems = ui.lint(bad_grid)
assert(has_rule(grid_problems, "scale size", "fail"), "offset CellSize should fail")
assert(has_rule(grid_problems, "scale padding", "fail"), "offset CellPadding should fail")
bad_grid:Destroy()

-- 4. scaled stroke: FixedSize, Contextual on empty TextButton, TextStrokeTransparency, BorderSizePixel warn
local bad_stroke_frame = Instance.new("Frame")
bad_stroke_frame.Size = UDim2.fromScale(0.2, 0.2)
bad_stroke_frame.BorderSizePixel = 2
bad_stroke_frame.BackgroundTransparency = 0
bad_stroke_frame.Parent = root
local fixed_stroke = Instance.new("UIStroke")
fixed_stroke.StrokeSizingMode = Enum.StrokeSizingMode.FixedSize
fixed_stroke.Parent = bad_stroke_frame
local stroke_probs = ui.lint(bad_stroke_frame)
assert(has_rule(stroke_probs, "scaled stroke", "warn"), "BorderSizePixel > 0 should warn")
assert(has_rule(stroke_probs, "scaled stroke", "fail"), "FixedSize UIStroke should fail")
bad_stroke_frame:Destroy()

local bad_btn = Instance.new("TextButton")
bad_btn.Size = UDim2.fromScale(0.2, 0.1)
bad_btn.Text = ""
bad_btn.BorderSizePixel = 0
bad_btn.Parent = root
local ctx_stroke = Instance.new("UIStroke")
ctx_stroke.StrokeSizingMode = Enum.StrokeSizingMode.ScaledSize
ctx_stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
ctx_stroke.Parent = bad_btn
assert(has_rule(ui.lint(bad_btn), "scaled stroke", "fail"), "Contextual UIStroke on empty TextButton should fail")
bad_btn:Destroy()

local bad_text = Instance.new("TextLabel")
bad_text.Size = UDim2.fromScale(0.3, 0.1)
bad_text.Text = "Hi"
bad_text.TextScaled = true
bad_text.TextStrokeTransparency = 0
bad_text.BorderSizePixel = 0
bad_text.Parent = root
assert(has_rule(ui.lint(bad_text), "scaled stroke", "fail"), "TextStrokeTransparency < 1 should fail")

-- 5. scaled text: TextScaled off + UITextSizeConstraint
bad_text.TextStrokeTransparency = 1
bad_text.TextScaled = false
assert(has_rule(ui.lint(bad_text), "scaled text", "fail"), "TextScaled = false should fail")
bad_text.TextScaled = true
local bad_tsc = Instance.new("UITextSizeConstraint")
bad_tsc.Parent = bad_text
assert(has_rule(ui.lint(bad_text), "scaled text", "fail"), "UITextSizeConstraint should fail")
bad_text:Destroy()

-- 6. one ui scale: nested layout scales warn, but lint stops at root boundary
local outer = Instance.new("Frame")
outer.Size = UDim2.fromScale(1, 1)
outer.BackgroundTransparency = 1
outer.Parent = root
local outer_scale = Instance.new("UIScale")
outer_scale.Name = "adaptive_scale"
outer_scale.Parent = outer
local inner = Instance.new("Frame")
inner.Size = UDim2.fromScale(0.5, 0.5)
inner.BackgroundTransparency = 1
inner.Parent = outer
local inner_scale = Instance.new("UIScale")
inner_scale.Name = "adaptive_scale"
inner_scale.Parent = inner
assert(has_rule(ui.lint(outer), "one ui scale", "warn"), "nested layout UIScales should warn")
assert(not has_rule(ui.lint(inner), "one ui scale", "warn"), "layout_scale_above must stop at root boundary")
outer:Destroy()

root:Destroy()
assert(#ui.lint(screen) == 0, "clean test screen should have no lint problems")
print("lint_rules ok")
