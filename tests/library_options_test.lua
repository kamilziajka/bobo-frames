local harness = require("harness")
local wow = require("wow")

local test, expect = harness.test, harness.expect

local KINDS = { "background", "border", "color", "formula" }

local function BuildPages()
	local ns = wow.loadLibrary()
	ns.HelpBox = { TYPE = "HelpBox" }
	ns.OptionFields = {
		Color = function()
			return {}
		end,
	}
	ns.TransferOptions = {
		BuildExportButton = function(_, _, order)
			return { type = "execute", order = order }
		end,
	}
	wow.loadFile("App/LibraryOptions.lua", wow.ADDON, ns)
	ns.Store.Open()
	for _, kind in ipairs(KINDS) do
		ns.Library.Add(kind, "Mine", "value")
	end

	return ns.LibraryOptions.Build().args
end

test("library options: help comes right after the form on every page", function()
	local pages = BuildPages()

	for _, kind in ipairs(KINDS) do
		local args = pages[kind].args
		expect.equal(args.draft.order < args.help.order, true)
		for key, option in pairs(args) do
			if key ~= "draft" and key ~= "help" then
				expect.equal(args.help.order < option.order, true)
			end
		end
	end
end)

test("library options: help uses the help box and has no blank lines around it", function()
	local pages = BuildPages()

	for _, kind in ipairs(KINDS) do
		local help = pages[kind].args.help
		expect.equal(help.dialogControl, "HelpBox")
		expect.equal(help.name, strtrim(help.name))
		expect.equal(help.name ~= "", true)
	end
end)
