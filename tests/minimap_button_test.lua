local harness = require("harness")
local wow = require("wow")

local test, expect = harness.test, harness.expect

local HIDE = "Hide minimap button"

local function ExpectPosition(button, x, y)
	expect.equal(#button.points, 1)
	expect.near(button.points[1].x, x)
	expect.near(button.points[1].y, y)
end

test("minimap button: it starts shown with the addon icon", function()
	local ns, minimap = wow.loadMinimapButton()
	local hasIcon = false
	for _, texture in ipairs(minimap.button.textures) do
		hasIcon = hasIcon or texture.texture == ns.icon
	end

	expect.equal(hasIcon, true)
	expect.equal(minimap.button:IsShown(), true)
end)

test("minimap button: it starts at the top left, at half past ten", function()
	local _, minimap = wow.loadMinimapButton()
	local offset = 75 * math.sqrt(0.5)

	ExpectPosition(minimap.button, -offset, offset)
end)

test("minimap button: it stays hidden after a reload", function()
	local ns, minimap = wow.loadMinimapButton({ hide = true })

	expect.equal(minimap.button:IsShown(), false)
	expect.equal(ns.MinimapButton.IsShown(), false)
end)

test("minimap button: left click toggles the editor and opens no menu", function()
	local _, minimap = wow.loadMinimapButton()

	minimap.button.scripts.OnClick(minimap.button, "LeftButton")

	expect.equal(minimap.toggles, 1)
	expect.equal(minimap.menu[HIDE], nil)
end)

test("minimap button: the right click menu hides it and General brings it back", function()
	local ns, minimap = wow.loadMinimapButton()
	local button = minimap.button
	local option = ns.GeneralOptions.Build().args.minimap.args.button

	button.scripts.OnClick(button, "RightButton")
	expect.equal(minimap.toggles, 0)
	expect.equal(button:IsShown(), true)

	minimap.menu[HIDE]()
	expect.equal(button:IsShown(), false)
	expect.equal(ns.Store.GetMinimapSettings().hide, true)
	expect.equal(option.get(), false)
	expect.equal(minimap.refreshes, 1)

	option.set(nil, true)
	expect.equal(button:IsShown(), true)
	expect.equal(ns.Store.GetMinimapSettings().hide, false)
	expect.equal(option.get(), true)
end)

test("minimap button: dragging moves it around the edge and saves the angle", function()
	local ns, minimap = wow.loadMinimapButton()
	local button = minimap.button

	button.scripts.OnDragStart(button)
	minimap.cursorX, minimap.cursorY = 1000, 1300
	button.scripts.OnUpdate(button)
	button.scripts.OnDragStop(button)

	expect.near(ns.Store.GetMinimapSettings().angle, 90)
	ExpectPosition(button, 0, 75)
	expect.equal(button.scripts.OnUpdate, nil)
end)

test("minimap button: it follows the edge of a square minimap", function()
	local _, minimap = wow.loadMinimapButton({ angle = 45 }, "SQUARE")

	ExpectPosition(minimap.button, 75, 75)
end)
