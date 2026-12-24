-- counter: 1450 -> 1390 rolls through the NumberValue and ends on the formatted target

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ui = require(ReplicatedStorage.Packages.bright)
local vide = require(ReplicatedStorage.Packages.vide)

local screen = sim.screen("counter")
local gems = vide.source(1450)
local label

vide.mount(function()
	label = ui.counter { Name = "Gems", value = gems, style = "gems", Size = UDim2.fromScale(0.3, 0.1) }
	return label
end, screen)

assert(label.Text == "1,450", `start should read 1,450, got {label.Text}`)
gems(1390)
sim.step(1)
assert(label.Text == "1,390", `should roll to 1,390, got {label.Text}`)
assert(ui.thousands(1234567) == "1,234,567" and ui.thousands(-1500) == "-1,500" and ui.thousands(12) == "12", "thousands format")

-- realtime tween mode: rolls through intermediate values and cancels cleanly on retarget
sim.realtime_tweens(true)
local coins = vide.source(0)
local roll_label
local destroy = vide.mount(function()
	roll_label = ui.counter { Name = "Coins", value = coins, time = 0.6, Size = UDim2.fromScale(0.3, 0.1) }
	return roll_label
end, screen)
assert(roll_label.Text == "0", `coins start should read 0, got {roll_label.Text}`)
coins(1000)
sim.step(0.1)
local mid = tonumber((roll_label.Text:gsub(",", "")))
assert(mid and mid > 0 and mid < 1000, `counter should roll mid-tween, got {roll_label.Text}`)
-- retarget mid-roll: cancels previous tween and ends cleanly on 250
coins(250)
sim.step(0.8)
assert(roll_label.Text == "250", `retargeted counter should land on 250, got {roll_label.Text}`)
destroy()
roll_label:Destroy()
sim.realtime_tweens(false)
print("counter ok")
