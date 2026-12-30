local harness = require("harness")
local wow = require("wow")

local test, expect = harness.test, harness.expect

local function Load()
	local ns = {}
	wow.loadFile("App/Json.lua", wow.ADDON, ns)

	return ns.Json
end

test("json: values survive encoding and decoding", function()
	local Json = Load()
	local value = {
		name = 'A "quoted" name',
		path = "Interface\\AddOns\\Mine\\wood.tga",
		lines = "one\ntwo\tthree",
		letters = "zażółć",
		whole = 16,
		negative = -4.5,
		small = 0.05,
		third = 1 / 3,
		big = 123456789012,
		yes = true,
		no = false,
		color = { r = 0.8, g = 0.69, b = 0.53, a = 1 },
		list = { "a", { b = 1 }, 3 },
		empty = {},
	}

	expect.same(Json.Decode(Json.Encode(value)), value)
end)

test("json: the output is sorted and compact", function()
	local Json = Load()

	expect.equal(Json.Encode({ b = 1, a = { 2, "x" }, c = false }), '{"a":[2,"x"],"b":1,"c":false}')
	expect.equal(Json.Encode("a\\b\1"), '"a\\\\b\\u0001"')
	expect.equal(Json.Encode(0.1), "0.1")
end)

test("json: what JSON cannot hold is refused", function()
	local Json = Load()
	local loop = {}
	loop.loop = loop

	expect.fails(function()
		Json.Encode({ [1] = "a", name = "b" })
	end, "gaps or names")
	expect.fails(function()
		Json.Encode({ [5] = "a" })
	end, "not text")
	expect.fails(function()
		Json.Encode({ value = 1 / 0 })
	end, "cannot hold")
	expect.fails(function()
		Json.Encode({ run = print })
	end, "function")
	expect.fails(function()
		Json.Encode(loop)
	end, "too deep")
end)

test("json: text from other tools is read", function()
	local Json = Load()
	local value = Json.Decode(' { "a" : [ 1 , 2.5e1 , -3 ] ,\n "b" : null , "c" : "\\u017c\\ud83d\\ude00\\/" } ')

	expect.same(value, { a = { 1, 25, -3 }, c = "ż😀/" })
end)

test("json: broken text gives a problem and no error", function()
	local Json = Load()
	local broken = { "", "{", '{"a":1,}', '{"a" 1}', "[1,2", '"open', "tru", "{} x", '"\\q"', '"\\u12"', "01x", "-" }

	for _, text in ipairs(broken) do
		local value, problem = Json.Decode(text)
		expect.equal(value, nil)
		expect.equal(type(problem), "string")
	end
	expect.equal(select(2, Json.Decode(42)), "not text")
	expect.contains(select(2, Json.Decode(("["):rep(50))), "too deep")
end)
