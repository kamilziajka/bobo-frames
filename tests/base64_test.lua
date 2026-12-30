local harness = require("harness")
local wow = require("wow")

local test, expect = harness.test, harness.expect

local function Load()
	local ns = {}
	wow.loadFile("App/Base64.lua", wow.ADDON, ns)

	return ns.Base64
end

local VECTORS = {
	{ "", "" },
	{ "f", "Zg==" },
	{ "fo", "Zm8=" },
	{ "foo", "Zm9v" },
	{ "foob", "Zm9vYg==" },
	{ "fooba", "Zm9vYmE=" },
	{ "foobar", "Zm9vYmFy" },
}

test("base64: the standard examples match", function()
	local Base64 = Load()

	for _, vector in ipairs(VECTORS) do
		expect.equal(Base64.Encode(vector[1]), vector[2])
		expect.equal(Base64.Decode(vector[2]), vector[1])
	end
end)

test("base64: every byte survives, also in long text", function()
	local Base64 = Load()
	local bytes = {}
	for index = 0, 255 do
		bytes[#bytes + 1] = string.char(index)
	end
	local text = table.concat(bytes):rep(60)

	for length = #text - 3, #text do
		local part = text:sub(1, length)
		expect.equal(Base64.Decode(Base64.Encode(part)), part)
	end
	expect.equal(Base64.Encode(text):find("[^%w+/=]"), nil)
end)

test("base64: spaces and missing padding are accepted", function()
	local Base64 = Load()

	expect.equal(Base64.Decode(" Zm9v\nYmE= \r\n"), "fooba")
	expect.equal(Base64.Decode("Zm9vYmE"), "fooba")
end)

test("base64: text that is not base64 gives nil", function()
	local Base64 = Load()

	expect.equal(Base64.Decode("Zm9v!mFy"), nil)
	expect.equal(Base64.Decode("Zm9vY"), nil)
	expect.equal(Base64.Decode("Zg=v"), nil)
	expect.equal(Base64.Decode(12), nil)
end)
