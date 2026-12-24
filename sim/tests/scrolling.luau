-- scrolling: static scroll_list spacer order, dynamic scroll_list & scroll_grid keep_gap updates

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ui = require(ReplicatedStorage.Packages.bright)
local vide = require(ReplicatedStorage.Packages.vide)

local screen = sim.screen("scrolling")

-- 1. static scroll_list inserts Top, Gap, Bottom spacers and orders items 2, 4, 6
local function row(name, order)
	return ui.card { Name = name, LayoutOrder = order, Size = UDim2.fromScale(0.9, 0), ui.ratio(5) }
end
local static_list = ui.scroll_list {
	Name = "StaticList",
	gap = 0.05,
	Size = UDim2.fromScale(0.4, 0.8),
	Parent = screen,
	row("B", 2),
	row("A", 1),
	row("C", 3),
}
assert(static_list.A.LayoutOrder == 2 and static_list.B.LayoutOrder == 4 and static_list.C.LayoutOrder == 6, "static scroll_list should reorder items 2, 4, 6")
assert(static_list:FindFirstChild("Top") and static_list:FindFirstChild("Gap") and static_list:FindFirstChild("Bottom"), "static scroll_list should insert spacers")
static_list:Destroy()

-- 2. dynamic scroll_list sets keep_gap attributes and updates UIListLayout.Padding on resize
local items = vide.source({ "One", "Two" })
local dyn_list
local destroy_list = vide.mount(function()
	dyn_list = ui.scroll_list {
		Name = "DynList",
		gap = 0.04,
		Size = UDim2.fromScale(0.4, 0.8),
		vide.indexes(items, function(name, i)
			return row(name(), i)
		end),
	}
	return dyn_list
end, screen)

local list_layout = dyn_list:FindFirstChildWhichIsA("UIListLayout")
assert(dyn_list:GetAttribute("bright_keep_gap_y") == 0.04, "dynamic scroll_list should record bright_keep_gap_y")
dyn_list.AbsoluteWindowSize = Vector2.new(500, 400)
dyn_list.AbsoluteCanvasSize = Vector2.new(500, 1000)
assert(math.abs(list_layout.Padding.Scale - 0.02) < 1e-4, `expected Padding 0.02, got {list_layout.Padding.Scale}`)
dyn_list.AbsoluteWindowSize = Vector2.new(250, 400)
assert(math.abs(list_layout.Padding.Scale - 0.01) < 1e-4, `expected Padding 0.01 after window resize, got {list_layout.Padding.Scale}`)
destroy_list()
dyn_list:Destroy()

-- 3. scroll_grid updates UIGridLayout.CellPadding.Y on canvas and window resize
local grid = ui.scroll_grid {
	Name = "Grid",
	columns = 4,
	gap_x = 0.03,
	gap_y = 0.05,
	Size = UDim2.fromScale(0.6, 0.6),
	Parent = screen,
}
local grid_layout = grid:FindFirstChildWhichIsA("UIGridLayout")
assert(grid:GetAttribute("bright_keep_gap_x") == 0.03 and grid:GetAttribute("bright_keep_gap_y") == 0.05, "scroll_grid should record gap attributes")
grid.AbsoluteWindowSize = Vector2.new(400, 300)
grid.AbsoluteCanvasSize = Vector2.new(400, 800)
assert(math.abs(grid_layout.CellPadding.X.Scale - 0.03) < 1e-4, "scroll_grid X gap stays constant")
assert(math.abs(grid_layout.CellPadding.Y.Scale - 0.025) < 1e-4, `expected CellPadding.Y 0.025, got {grid_layout.CellPadding.Y.Scale}`)
grid:Destroy()

print("scrolling ok")
