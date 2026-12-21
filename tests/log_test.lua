local harness = require("harness")
local wow = require("wow")

local test, expect = harness.test, harness.expect

local OWN_ERROR = "Interface/AddOns/BoboFrames/Api.lua:10: boom"
local OTHER_ERROR = "Interface/AddOns/OtherAddon/Core.lua:3: crash"

test("log: starts with the versions and the combat state", function()
	local ns = wow.loadApi()

	BoboFrames:NewClient("Tests"):Log("hello")
	local text = ns.Log.GetText()

	expect.contains(text, "Bobo Frames 0.0.0, API 1")
	expect.contains(text, "interface 16001")
	expect.contains(text, "In combat: false")
	expect.contains(text, "[Tests] hello")
end)

test("log: keeps the last 500 messages", function()
	local ns = wow.loadApi()

	for index = 1, 600 do
		ns.Log.Add("Tests", "message " .. index .. ".")
	end
	local text = ns.Log.GetText()

	expect.lacks(text, "message 100.")
	expect.contains(text, "message 101.")
	expect.contains(text, "message 600.")

	ns.Log.Clear()
	expect.lacks(ns.Log.GetText(), "message 600.")
end)

test("log: tells its listener about changes", function()
	local ns = wow.loadApi()
	local changes = 0
	ns.Log.OnChange = function()
		changes = changes + 1
	end

	ns.Log.Add("Tests", "one")
	ns.Log.Clear()

	expect.equal(changes, 2)
end)

test("errors: records this addon's errors once and passes all of them on", function()
	local ns = wow.loadApi()
	local handler = geterrorhandler()

	handler(OWN_ERROR)
	handler(OWN_ERROR)
	handler(OTHER_ERROR)
	handler({ code = 1 })

	local _, count = ns.Log.GetText():gsub("boom", "")
	expect.equal(count, 1)
	expect.contains(ns.Log.GetText(), "[Error] " .. OWN_ERROR)
	expect.lacks(ns.Log.GetText(), "crash")
	expect.equal(#wow.errors, 4)
	expect.equal(wow.errors[3], OTHER_ERROR)
end)

test("errors: an error in a target handler reaches the error handler", function()
	wow.loadApi()
	local client = BoboFrames:NewClient("Tests")
	client:OnTargetFound(function()
		error("handler failed", 0)
	end)
	local panel = client:CreatePanel("bar", { anchor = { target = "LateFrame" } })

	wow.newFrame("LateFrame")
	wow.tick()

	expect.equal(panel:IsWaiting(), false)
	expect.same(wow.errors, { "handler failed" })
end)
