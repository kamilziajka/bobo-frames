local harness = require("harness")
local wow = require("wow")

local test, expect = harness.test, harness.expect

local TAN = { r = 0.8, g = 0.69, b = 0.53, a = 1 }
local RED = { r = 1, g = 0, b = 0, a = 1 }
local ID = "a4789f3b-0d61-4107-b1cd-56811d02e6f6"
local OTHER_ID = "0b6f3a52-7c1d-4e8a-9f20-3d5c1a7e4b99"

local GOLDEN = "BF1:eyJhZGRvbiI6IjAuMC4wIiwiZGF0YSI6MywiaXRlbXMiOlt7ImlkIjoiYTQ3ODlmM2ItMGQ2MS00MTA3LWIxY2QtNTY4MTFk"
	.. "MDJlNmY2Iiwia2luZCI6ImNvbG9yIiwibmFtZSI6IlRhbiIsInR5cGUiOiJsaWJyYXJ5IiwidmFsdWUiOnsiYSI6MSwiYiI6MC41"
	.. "MywiZyI6MC42OSwiciI6MC44fX0seyJsaW5rcyI6eyJib3JkZXIuY29sb3IiOiJhNDc4OWYzYi0wZDYxLTQxMDctYjFjZC01Njgx"
	.. "MWQwMmU2ZjYifSwibmFtZSI6IkRhcmsgZ2xhc3MiLCJ0eXBlIjoidGhlbWUiLCJ2YWx1ZSI6eyJiYWNrZ3JvdW5kIjp7ImNvbG9y"
	.. "Ijp7ImEiOjAuNSwiYiI6MCwiZyI6MCwiciI6MH0sImZpbGwiOiJjb2xvciJ9LCJib3JkZXIiOnsiY29sb3IiOnsiYSI6MSwiYiI6"
	.. "MC41MywiZyI6MC42OSwiciI6MC44fX19fSx7Im5hbWUiOiJDaGF0IGJhY2tkcm9wIiwidHlwZSI6InBhbmVsIiwidmFsdWUiOnsi"
	.. "YW5jaG9yIjp7InRhcmdldCI6IkNoYXRGcmFtZTEiLCJ4Ijo0LCJ5IjotMn0sImhlaWdodCI6MTgwLCJ0aGVtZSI6IkRhcmsgZ2xh"
	.. "c3MiLCJ3aWR0aCI6MzIwfX1dfQ=="

local function Theme()
	return {
		background = { fill = "color", color = { r = 0, g = 0, b = 0, a = 0.5 } },
		border = { color = { r = 0.8, g = 0.69, b = 0.53, a = 1 } },
	}
end

local function Panel()
	return { theme = "Dark glass", width = 320, height = 180, anchor = { target = "ChatFrame1", x = 4, y = -2 } }
end

local function Load()
	local ns = wow.loadTransfer()

	return ns.Transfer, ns.Store, ns.Library, ns
end

local function LoadSource()
	local Transfer, Store, Library, ns = Load()
	Store.ImportLibraryEntry("color", ID, "Tan", TAN)
	local theme = Theme()
	theme.links = { ["border.color"] = ID }
	Store.AddTheme("Dark glass", theme)
	local panel = Panel()
	panel.locked = true
	Store.AddPanel("Chat backdrop", panel)

	return Transfer, Store, Library, ns
end

local function Select(Transfer, group, key)
	local selection = Transfer.NewSelection()
	selection[group][key] = true

	return selection
end

local function ExportPanel(includeUsed)
	local Transfer = LoadSource()

	return (Transfer.Export(Select(Transfer, "panel", "Chat backdrop"), includeUsed))
end

local function Find(session, name)
	for _, item in ipairs(session.items) do
		if item.name == name then
			return item
		end
	end
end

local function Encode(items, data)
	local Transfer = Load()

	return Transfer.Encode(items, data or 3)
end

test("transfer: a panel is exported with its theme and library entry", function()
	local Transfer = LoadSource()
	local selection = Select(Transfer, "panel", "Chat backdrop")

	local text, count = Transfer.Export(selection, true)
	expect.equal(count, 3)
	expect.equal(text, GOLDEN)
	expect.same(selection, Select(Transfer, "panel", "Chat backdrop"))

	local alone, aloneCount = Transfer.Export(selection, false)
	expect.equal(aloneCount, 1)
	expect.equal(#alone < #text, true)

	expect.same({ Transfer.Export(Transfer.NewSelection(), true) }, { "", 0 })
end)

test("transfer: a library entry and a theme can be exported alone", function()
	local Transfer = LoadSource()

	local items = Transfer.ListExported(Select(Transfer, "color", ID), true)
	expect.same(items, { { type = "library", kind = "color", id = ID, name = "Tan", value = TAN } })

	items = Transfer.ListExported(Select(Transfer, "theme", "Dark glass"), true)
	expect.equal(#items, 2)
	expect.equal(items[2].type, "theme")
	expect.same(items[2].links, { ["border.color"] = ID })
	expect.equal(items[2].value.links, nil)
end)

test("transfer: the format 1 string still decodes", function()
	local Transfer = Load()
	local session = Transfer.Decode(GOLDEN)

	expect.equal(session.data, 3)
	expect.equal(session.addon, "0.0.0")
	expect.equal(#session.items, 3)
	expect.same(Find(session, "Tan").value, TAN)
	expect.same(Find(session, "Dark glass").value, Theme())
	expect.same(Find(session, "Dark glass").links, { ["border.color"] = ID })
	expect.same(Find(session, "Chat backdrop").value, Panel())
	for _, item in ipairs(session.items) do
		expect.equal(item.problem, nil)
		expect.equal(item.selected, true)
		expect.equal(item.newName, item.name)
	end
end)

test("transfer: decoding saves nothing", function()
	local Transfer, Store, Library = Load()
	Transfer.Decode(GOLDEN)

	expect.same(Store.ListPanels(), {})
	expect.same(Store.ListThemes(), {})
	expect.same(Library.List("color"), {})
end)

test("transfer: an import brings panels, themes, library entries and links", function()
	local Transfer, Store, Library = Load()
	local result = Transfer.Apply(Transfer.Decode(GOLDEN))

	expect.equal(#result.imported, 3)
	expect.equal(#result.failed, 0)
	expect.same(Library.List("color"), { ID })
	expect.same(Library.Get("color", ID), TAN)
	expect.same(Store.GetTheme("Dark glass"), Theme())
	expect.equal(Store.GetThemeLink("Dark glass", "border.color"), ID)
	expect.same(Store.GetDefinition("Chat backdrop"), Panel())
	expect.equal(Store.IsPanelLocked("Chat backdrop"), false)
	expect.equal(Store.GetPanel("Chat backdrop") ~= nil, true)
	expect.equal(Store.GetPanelLink("Chat backdrop", "border.color"), ID)
end)

test("transfer: spaces and line breaks in a pasted string are ignored", function()
	local Transfer = Load()
	local session = Transfer.Decode("  " .. GOLDEN:sub(1, 80) .. "\r\n " .. GOLDEN:sub(81) .. "\n")

	expect.equal(#session.items, 3)
end)

test("transfer: text that is not a usable string is refused with a reason", function()
	local Transfer, _, _, ns = Load()
	local function Problem(text)
		local session, problem = Transfer.Decode(text)
		expect.equal(session, nil)

		return problem
	end
	local function Wrap(json)
		return "BF1:" .. ns.Base64.Encode(json)
	end

	expect.contains(Problem(""), "Paste a string")
	expect.contains(Problem("hello there"), "not a Bobo Frames string")
	expect.contains(Problem(nil), "not a Bobo Frames string")
	expect.contains(Problem("BF1:!!!!"), "damaged")
	expect.contains(Problem(GOLDEN:sub(1, #GOLDEN - 40)), "damaged")
	expect.contains(Problem(Wrap("[1,2]")), "damaged")
	expect.contains(Problem(Wrap('{"data":3}')), "damaged")
	expect.contains(Problem(Wrap('{"data":3,"items":[]}')), "nothing to import")
	expect.contains(Problem(Wrap('{"data":4,"items":[{}]}')), "newer version")
	expect.contains(Problem("BF2:" .. GOLDEN:sub(5)), "newer version")
	expect.contains(Problem("BF1:" .. ("A"):rep(600000)), "too long")
end)

test("transfer: a string of an older data version is converted", function()
	local text = Encode({
		{
			type = "panel",
			name = "Old",
			value = { anchor = { target = "PlayerFrame", matchSize = true, padding = { left = 2, right = 6, top = 4 } } },
		},
	}, 1)
	local Transfer, Store = Load()
	local session = Transfer.Decode(text)

	expect.equal(session.items[1].problem, nil)
	Transfer.Apply(session)
	expect.same(Store.GetDefinition("Old"), {
		widthSource = "target",
		heightSource = "target",
		extraWidth = 8,
		extraHeight = 4,
		anchor = { target = "PlayerFrame", x = 2, y = 2 },
	})
end)

test("transfer: a taken name gets a free one and can be changed", function()
	local text = ExportPanel(false)
	local Transfer, Store = Load()
	Store.AddPanel("Chat backdrop", { width = 50 })
	Store.AddPanel("Chat backdrop 2", {})
	local session = Transfer.Decode(text)
	local item = session.items[1]

	expect.equal(Transfer.GetStatus(item), "taken")
	expect.equal(item.newName, "Chat backdrop 3")
	expect.contains(Transfer.FindNameProblem(session, item, "Chat backdrop"), "already exists")
	expect.contains(Transfer.FindNameProblem(session, item, "  "), "Enter a name")
	expect.contains(Transfer.FindNameProblem(session, item, ("x"):rep(41)), "at most 40")
	expect.equal(Transfer.FindNameProblem(session, item, "Mine"), nil)

	item.newName = "Mine"
	local result = Transfer.Apply(session)

	expect.same(result.imported, { { item = item, name = "Mine", replaced = false } })
	expect.same(Store.ListPanels(), { "Chat backdrop", "Chat backdrop 2", "Mine" })
	expect.equal(Store.GetDefinition("Chat backdrop").width, 50)
	expect.equal(Store.GetDefinition("Mine").width, 320)
end)

test("transfer: an existing panel or theme can be replaced", function()
	local text = ExportPanel(true)
	local Transfer, Store = Load()
	Store.AddTheme("Dark glass", { border = false })
	Store.AddPanel("Chat backdrop", { width = 50 })
	local session = Transfer.Decode(text)
	local theme, panel = Find(session, "Dark glass"), Find(session, "Chat backdrop")

	expect.equal(Transfer.CanReplace(theme), true)
	expect.equal(Transfer.CanReplace(Find(session, "Tan")), false)
	Transfer.SetReplace(session, theme, true)
	Transfer.SetReplace(session, panel, true)
	expect.equal(Transfer.GetFinalName(panel), "Chat backdrop")
	expect.equal(Transfer.FindNameProblem(session, panel, "Chat backdrop"), nil)
	expect.same(Transfer.GetNotes(session, panel), {})

	local result = Transfer.Apply(session)

	expect.equal(#result.failed, 0)
	expect.equal(result.imported[3].replaced, true)
	expect.same(Store.ListPanels(), { "Chat backdrop" })
	expect.same(Store.ListThemes(), { "Dark glass" })
	expect.same(Store.GetTheme("Dark glass"), Theme())
	expect.same(Store.GetDefinition("Chat backdrop"), Panel())

	Transfer.SetReplace(session, panel, false)
	expect.equal(panel.newName, "Chat backdrop 2")
end)

test("transfer: a built-in theme name cannot be replaced", function()
	local text = Encode({ { type = "theme", name = "Flat", value = {} } })
	local Transfer = Load()
	local session = Transfer.Decode(text)

	expect.equal(Transfer.CanReplace(session.items[1]), false)
	expect.equal(session.items[1].newName, "Flat 2")
end)

test("transfer: a renamed theme is followed by the panels of the same import", function()
	local text = ExportPanel(true)
	local Transfer, Store = Load()
	Store.AddTheme("Dark glass", {})
	local session = Transfer.Decode(text)
	local panel = Find(session, "Chat backdrop")

	expect.equal(Find(session, "Dark glass").newName, "Dark glass 2")
	expect.contains(Transfer.GetNotes(session, panel)[1], '"Dark glass 2"')
	Transfer.Apply(session)

	expect.equal(Store.GetDefinition("Chat backdrop").theme, "Dark glass 2")
	expect.same(Store.GetTheme("Dark glass"), {})
end)

test("transfer: a panel takes over the look of a theme that is not imported", function()
	local text = ExportPanel(true)
	local Transfer, Store = Load()
	local session = Transfer.Decode(text)
	local panel = Find(session, "Chat backdrop")
	panel.value.border = { size = 8 }
	Transfer.SetSelected(session, Find(session, "Dark glass"), false)

	expect.contains(Transfer.GetNotes(session, panel)[1], "copied into the panel")
	Transfer.Apply(session)

	local definition = Store.GetDefinition("Chat backdrop")
	expect.same(Store.ListThemes(), {})
	expect.equal(definition.theme, nil)
	expect.same(definition.background, Theme().background)
	expect.same(definition.border, { size = 8, color = TAN })
	expect.equal(Store.GetPanelLink("Chat backdrop", "border.color"), ID)
end)

test("transfer: a panel uses a theme the player already has when it is not ticked", function()
	local text = ExportPanel(true)
	local Transfer, Store = Load()
	Store.AddTheme("Dark glass", { border = false })
	local session = Transfer.Decode(text)
	Transfer.SetSelected(session, Find(session, "Dark glass"), false)

	expect.contains(Transfer.GetNotes(session, Find(session, "Chat backdrop"))[1], "you already have")
	Transfer.Apply(session)

	expect.equal(Store.GetDefinition("Chat backdrop").theme, "Dark glass")
	expect.same(Store.GetTheme("Dark glass"), { border = false })
end)

test("transfer: a theme that is nowhere is dropped from the panel", function()
	local text = ExportPanel(false)
	local Transfer, Store = Load()
	local session = Transfer.Decode(text)

	expect.contains(Transfer.GetNotes(session, session.items[1])[1], "not in this string")
	Transfer.Apply(session)

	expect.equal(Store.GetDefinition("Chat backdrop").theme, nil)
end)

test("transfer: a built-in theme stays on the panel", function()
	local text = Encode({ { type = "panel", name = "One", value = { theme = "Flat" } } })
	local Transfer, Store = Load()
	local session = Transfer.Decode(text)

	expect.same(Transfer.GetNotes(session, session.items[1]), {})
	Transfer.Apply(session)

	expect.equal(Store.GetDefinition("One").theme, "Flat")
end)

test("transfer: a library entry the player already has is not added again", function()
	local text = ExportPanel(true)
	local Transfer, Store, Library = Load()
	local own = Store.AddLibraryEntry("color", "Sand", { r = 0.8, g = 0.69, b = 0.53, a = 1 })
	local session = Transfer.Decode(text)
	local entry = Find(session, "Tan")

	expect.equal(Transfer.GetStatus(entry), "same")
	expect.equal(entry.selected, false)
	Transfer.SetSelected(session, entry, true)
	expect.equal(entry.selected, false)

	local result = Transfer.Apply(session)

	expect.equal(#result.imported, 2)
	expect.same(Library.List("color"), { own })
	expect.equal(Store.GetThemeLink("Dark glass", "border.color"), own)
end)

test("transfer: an id that is taken by another value gets a new id and the links follow", function()
	local text = ExportPanel(true)
	local Transfer, Store, Library = Load()
	Store.ImportLibraryEntry("color", ID, "Tan", RED)
	local session = Transfer.Decode(text)
	local entry = Find(session, "Tan")

	expect.equal(Transfer.GetStatus(entry), "taken")
	expect.equal(entry.newName, "Tan 2")
	Transfer.Apply(session)

	local ids = Library.List("color")
	local added = ids[1] == ID and ids[2] or ids[1]
	expect.equal(#ids, 2)
	expect.same(Library.Get("color", ID), RED)
	expect.same(Library.Get("color", added), TAN)
	expect.equal(Library.GetName("color", added), "Tan 2")
	expect.equal(Store.GetThemeLink("Dark glass", "border.color"), added)
end)

test("transfer: links to a library entry that is not imported are removed", function()
	local text = ExportPanel(true)
	local Transfer, Store, Library = Load()
	local session = Transfer.Decode(text)
	Transfer.SetSelected(session, Find(session, "Tan"), false)
	Transfer.Apply(session)

	expect.same(Library.List("color"), {})
	expect.equal(Store.GetThemeLink("Dark glass", "border.color"), nil)
	expect.same(Store.GetTheme("Dark glass").border.color, TAN)
end)

test("transfer: items that cannot be used are reported and the rest is imported", function()
	local text = Encode({
		{ type = "panel", name = "Good", value = { width = 10 } },
		{ type = "panel", name = "Wide", value = { width = 99999 } },
		{ type = "panel", name = "Odd", value = { run = "code" } },
		{ type = "panel", name = "", value = {} },
		{ type = "panel", name = "Empty" },
		{ type = "theme", name = "Bad theme", value = { width = 10 } },
		{ type = "library", kind = "formula", id = OTHER_ID, name = "Bad formula", value = "os.exit()" },
		{ type = "library", kind = "color", id = OTHER_ID, name = "Bad color", value = { r = 1 } },
		{ type = "library", kind = "border", id = OTHER_ID, name = "Bad path", value = "" },
		{ type = "library", kind = "sound", id = OTHER_ID, name = "Sound", value = "x" },
		{ type = "library", kind = "color", name = "No id", value = RED },
		{ type = "macro", name = "Macro", value = {} },
		"text",
	})
	local Transfer, Store, Library = Load()
	local session = Transfer.Decode(text)

	expect.equal(#session.items, 13)
	expect.equal(session.items[1].problem, nil)
	expect.contains(Find(session, "Wide").problem, "width must be a number")
	expect.contains(Find(session, "Odd").problem, "run is not a known field")
	expect.contains(session.items[4].problem, "no name")
	expect.contains(Find(session, "Empty").problem, "holds no settings")
	expect.contains(Find(session, "Bad theme").problem, "width is not a known field")
	expect.contains(Find(session, "Bad formula").problem, "cannot be imported")
	expect.contains(Find(session, "Bad color").problem, "channels")
	expect.contains(Find(session, "Bad path").problem, "cannot be imported")
	expect.contains(Find(session, "Sound").problem, "not supported")
	expect.contains(Find(session, "No id").problem, "no id")
	expect.contains(Find(session, "Macro").problem, "not supported")
	expect.contains(session.items[13].problem, "not supported")
	expect.equal(Transfer.GetTypeName(session.items[13]), "Unknown")

	for index = 2, 13 do
		local item = session.items[index]
		expect.equal(Transfer.GetStatus(item), "invalid")
		Transfer.SetSelected(session, item, true)
		expect.equal(item.selected, false)
		expect.same(Transfer.Describe(item), {})
	end

	local result = Transfer.Apply(session)

	expect.equal(#result.imported, 1)
	expect.same(Store.ListPanels(), { "Good" })
	expect.same(Store.ListThemes(), {})
	expect.same(Library.List("color"), {})
end)

test("transfer: broken links in a string are dropped", function()
	local text = Encode({
		{
			type = "panel",
			name = "One",
			value = { border = { color = RED } },
			links = { ["border.color"] = 5, ["background.color"] = ID, nonsense = ID },
		},
		{ type = "panel", name = "Two", value = {}, links = "text" },
	})
	local Transfer, Store = Load()
	local result = Transfer.Apply(Transfer.Decode(text))

	expect.equal(#result.imported, 2)
	expect.equal(wow.db.profile.panels.One.links, nil)
	expect.equal(Store.GetPanelLink("One", "border.color"), nil)
end)

test("transfer: two items of one import cannot end up with one name", function()
	local text = Encode({
		{ type = "panel", name = "One", value = { width = 10 } },
		{ type = "panel", name = "One", value = { width = 20 } },
	})
	local Transfer, Store = Load()
	local session = Transfer.Decode(text)
	local first, second = session.items[1], session.items[2]

	expect.equal(second.newName, "One 2")
	expect.contains(Transfer.FindNameProblem(session, second, "One"), "Another item")

	second.newName = "One"
	local result = Transfer.Apply(session)

	expect.equal(#result.imported, 0)
	expect.equal(#result.failed, 2)
	expect.same(Store.ListPanels(), {})

	second.newName = "Two"
	result = Transfer.Apply(session)
	expect.equal(#result.imported, 2)
	expect.equal(Store.GetDefinition("One").width, first.value.width)
	expect.equal(Store.GetDefinition("Two").width, 20)
end)

test("transfer: only ticked items are imported", function()
	local Transfer, Store, Library = Load()
	local session = Transfer.Decode(GOLDEN)
	for _, item in ipairs(session.items) do
		Transfer.SetSelected(session, item, false)
	end
	Transfer.SetSelected(session, Find(session, "Tan"), true)

	expect.equal(#Transfer.ListSelected(session), 1)
	Transfer.Apply(session)

	expect.same(Library.List("color"), { ID })
	expect.same(Store.ListPanels(), {})
	expect.same(Store.ListThemes(), {})
end)

test("transfer: the content of an item is described in words", function()
	local Transfer = Load()
	local session = Transfer.Decode(GOLDEN)
	local function Rows(name)
		local rows = {}
		for _, row in ipairs(Transfer.Describe(Find(session, name))) do
			rows[row.label] = row.text
		end

		return rows
	end

	expect.same(Rows("Tan"), { Color = "#CCB087FF" })
	expect.same(Rows("Dark glass"), { Background = "Solid color, #00000080", Border = "#CCB087FF" })
	expect.same(Rows("Chat backdrop"), {
		Theme = "Dark glass",
		["Attached to"] = "ChatFrame1",
		Width = "320",
		Height = "180",
		Position = "CENTER, 4, -2",
		Layer = "BACKGROUND, 0",
		Background = "From the theme",
		Border = "From the theme",
	})
	expect.equal(Transfer.GetTypeName(Find(session, "Tan")), "Color")
	expect.equal(Transfer.GetTypeName(Find(session, "Chat backdrop")), "Panel")
end)

test("transfer: sizes that follow a frame or a formula are described", function()
	local text = Encode({
		{
			type = "panel",
			name = "One",
			value = {
				shown = false,
				widthSource = "target",
				extraWidth = 12,
				heightSource = "formula",
				heightFormula = "targetHeight / 3",
				background = false,
				border = { texture = "Interface\\Mine\\edge", size = 8 },
			},
		},
	})
	local Transfer = Load()
	local rows = {}
	for _, row in ipairs(Transfer.Describe(Transfer.Decode(text).items[1])) do
		rows[row.label] = row.text
	end

	expect.equal(rows.Width, "Same as the screen, plus 12")
	expect.equal(rows.Height, "targetHeight / 3")
	expect.equal(rows.Shown, "No")
	expect.equal(rows.Background, "Off")
	expect.equal(rows.Border, "Interface\\Mine\\edge, thickness 8")
	expect.equal(rows.Theme, "None")
end)
