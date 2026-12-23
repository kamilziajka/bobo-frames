local harness = require("harness")
local wow = require("wow")

local test, expect = harness.test, harness.expect

local TAN = { r = 0.8, g = 0.69, b = 0.53, a = 1 }
local ID = "a4789f3b-0d61-4107-b1cd-56811d02e6f6"

local function Library(colors)
	return { background = {}, border = {}, formula = {}, color = colors }
end

local function Load(saved)
	local ns = wow.loadLibrary(nil, saved)
	ns.Store.Open()

	return ns.Store, ns.Library
end

local function Start(saved)
	local ns = wow.loadLibrary(nil, saved)
	local started = { registered = 0, minimapButtons = 0, printed = {} }
	local dialog = { OpenFrames = {}, opened = 0 }
	function dialog:SetDefaultSize() end
	function dialog:SelectGroup() end
	function dialog:Open(name)
		self.opened = self.opened + 1
		self.OpenFrames[name] = { frame = wow.newFrame() }
	end
	local registry = {}
	function registry:RegisterOptionsTable()
		started.registered = started.registered + 1
	end
	function registry:NotifyChange() end

	local findLibrary = _G.LibStub
	function _G.LibStub(name, silent)
		if name == "AceConfigDialog-3.0" then
			return dialog
		elseif name == "AceConfigRegistry-3.0" then
			return registry
		end

		return findLibrary(name, silent)
	end
	ns.Options = {}
	ns.ColorPicker = {
		IsOpen = function()
			return false
		end,
	}
	ns.Movers = { Refresh = function() end, SetActive = function() end }
	ns.MinimapButton = {
		Create = function()
			started.minimapButtons = started.minimapButtons + 1
		end,
	}
	function ns:Print(message)
		table.insert(started.printed, message)
	end

	wow.loadFile("App/Editor.lua", wow.ADDON, ns)
	wow.loadFile("App/Startup.lua", wow.ADDON, ns)
	local events = wow.frames[#wow.frames]
	events.scripts.OnEvent(events, "ADDON_LOADED", wow.ADDON)
	events.scripts.OnEvent(events, "PLAYER_LOGIN")
	started.dialog = dialog

	return ns, started
end

test("saved data: data of a newer version is not loaded or changed", function()
	local function Saved()
		return { global = { version = 4, library = { shape = "new" } }, profiles = { Default = { panels = { one = {} } } } }
	end
	local saved = Saved()
	local ns, started = Start(saved)

	expect.equal(ns.Store.IsOpen(), false)
	expect.equal(wow.db, nil)
	expect.same(saved, Saved())
	expect.equal(started.registered, 0)
	expect.equal(started.minimapButtons, 0)
	expect.equal(#started.printed, 1)
	expect.contains(started.printed[1], "newer version of Bobo Frames")

	ns.Editor.Toggle()

	expect.equal(started.dialog.opened, 0)
	expect.equal(#started.printed, 2)
	expect.contains(started.printed[2], "newer version of Bobo Frames")
	expect.equal(#_G.BoboFrames:ListLibrary("color") > 0, true)
end)

test("saved data: data of the current version loads and the editor opens", function()
	local ns, started = Start({ global = { version = 3 } })

	expect.equal(ns.Store.IsOpen(), true)
	expect.equal(started.registered, 1)
	expect.equal(started.minimapButtons, 1)

	ns.Editor.Toggle()

	expect.equal(started.dialog.opened, 1)
end)

test("saved data: nothing is backed up when nothing is converted", function()
	Load()
	expect.equal(wow.db.global.version, 3)
	expect.equal(wow.db.global.backup, nil)

	local kept = { version = 1 }
	Load({ global = { version = 2, backup = kept, library = Library({ [ID] = { name = "Tan", value = TAN } }) } })
	expect.same(wow.db.global.backup, kept)
end)

test("saved data: a converted library is backed up as it was", function()
	local profiles = { Default = { panels = { one = { border = { color = TAN } } } }, Raid = {} }
	local themes = { Mine = { background = { color = TAN } } }
	local Store, Entries = Load({
		global = { version = 2, library = Library({ Tan = TAN }), themes = themes },
		profiles = profiles,
	})
	local id = Entries.List("color")[1]
	expect.equal(Store.GetPanelLink("one", "border.color"), id)

	Entries.Change("color", id, { r = 1, g = 0, b = 0, a = 1 })

	expect.same(wow.db.global.backup, {
		version = 2,
		profiles = profiles,
		themes = themes,
		library = Library({ Tan = TAN }),
	})
end)

test("saved data: panels of version 1 are backed up before they are converted", function()
	local profiles = { Default = { panels = { one = { anchor = { target = "PlayerFrame", matchSize = true } } } } }
	Load({ global = {}, profiles = profiles })

	expect.equal(wow.db.profile.panels.one.widthSource, "target")
	expect.equal(wow.db.global.backup.version, 1)
	expect.same(wow.db.global.backup.profiles, profiles)
end)
