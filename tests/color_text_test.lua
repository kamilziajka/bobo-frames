local harness = require("harness")
local wow = require("wow")

local test, expect = harness.test, harness.expect

local function LoadColorText()
	local ns = {}
	wow.loadFile("App/ColorText.lua", wow.ADDON, ns)

	return ns.ColorText
end

test("color text: writes hex with the opacity last", function()
	local ColorText = LoadColorText()

	expect.equal(ColorText.FormatHex({ r = 1, g = 0.5, b = 0, a = 1 }), "FF8000FF")
	expect.equal(ColorText.FormatHex({ r = 0, g = 0, b = 0, a = 0 }), "00000000")
end)

test("color text: reads 6 or 8 hex digits", function()
	local ColorText = LoadColorText()

	expect.same(ColorText.ParseHex("FF0000"), { r = 1, g = 0, b = 0, a = 1 })
	expect.same(ColorText.ParseHex(" #00ff0000 "), { r = 0, g = 1, b = 0, a = 0 })
	expect.near(ColorText.ParseHex("00008080").a, 128 / 255)
	expect.equal(ColorText.ParseHex("FF00"), nil)
	expect.equal(ColorText.ParseHex("GG0000"), nil)
	expect.equal(ColorText.ParseHex(""), nil)
end)

test("color text: hex survives a round trip", function()
	local ColorText = LoadColorText()

	for _, hex in ipairs({ "12345678", "FFFFFFFF", "00000000", "0A0B0C0D" }) do
		expect.equal(ColorText.FormatHex(ColorText.ParseHex(hex)), hex)
	end
end)

test("color text: converts 0 to 255 values", function()
	local ColorText = LoadColorText()

	expect.equal(ColorText.FormatByte(1), "255")
	expect.equal(ColorText.FormatByte(0.5), "128")
	expect.equal(ColorText.ParseByte("255"), 1)
	expect.near(ColorText.ParseByte(" 51 "), 0.2)
	expect.equal(ColorText.ParseByte("256"), nil)
	expect.equal(ColorText.ParseByte("-1"), nil)
	expect.equal(ColorText.ParseByte("red"), nil)
end)

test("color text: converts percentages", function()
	local ColorText = LoadColorText()

	expect.equal(ColorText.FormatPercent(0.5), "50")
	expect.equal(ColorText.FormatPercent(0.125), "12.5")
	expect.equal(ColorText.FormatPercent(1), "100")
	expect.equal(ColorText.ParsePercent("50%"), 0.5)
	expect.equal(ColorText.ParsePercent(" 12.5 % "), 0.125)
	expect.equal(ColorText.ParsePercent("101"), nil)
	expect.equal(ColorText.ParsePercent("half"), nil)
end)
