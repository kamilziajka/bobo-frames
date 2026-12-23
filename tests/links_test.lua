local harness = require("harness")
local wow = require("wow")

local test, expect = harness.test, harness.expect

local TAN = { r = 0.8, g = 0.69, b = 0.53, a = 1 }
local RED = { r = 1, g = 0, b = 0, a = 1 }
local WOOD = "Interface\\Own\\Wood"

local function Load(saved)
	local ns = wow.loadLibrary(nil, saved)
	ns.Store.Open()

	return ns.Store, ns.Library, ns
end

local function FindId(Library, kind, name)
	for _, id in ipairs(Library.List(kind)) do
		if Library.GetName(kind, id) == name then
			return id
		end
	end
end

test("links: a new entry gets a random version 4 id", function()
	local _, Library = Load()
	local first = Library.Add("color", "Tan", TAN)
	local second = Library.Add("color", "Red", RED)
	local parts = { ("%x"):rep(8), ("%x"):rep(4), "4%x%x%x", "[89ab]%x%x%x", ("%x"):rep(12) }

	expect.equal(first ~= second, true)
	expect.equal(first:match("^" .. table.concat(parts, "%-") .. "$"), first)
	expect.equal(Library.GetName("color", first), "Tan")
	expect.same(Library.List("color"), { second, first })
end)

test("links: a changed entry only reaches what is linked to it", function()
	local Store, Library = Load()
	local id = Library.Add("color", "Tan", TAN)
	Store.AddPanel("linked")
	Store.AddPanel("equal")
	Store.ChangePanel("linked", { border = { color = TAN } }, { ["border.color"] = id })
	Store.ChangePanel("equal", { border = { color = TAN } })

	expect.equal(Store.GetPanelLink("linked", "border.color"), id)
	expect.equal(Store.GetPanelLink("equal", "border.color"), nil)

	Library.Change("color", id, RED)

	expect.same(Store.GetFullDefinition("linked").border.color, RED)
	expect.same(Store.GetFullDefinition("equal").border.color, TAN)
end)

test("links: a built-in theme has no links", function()
	local Store, Library = Load()
	Library.Add("color", "Tan", TAN)
	Store.AddPanel("one", { theme = "Forever Brown Tooltip" })

	expect.equal(Store.GetThemeLink("Forever Brown Tooltip", "border.color"), nil)
	expect.equal(Store.GetPanelLink("one", "border.color"), nil)
end)

test("links: setting a value ends its link and leaves the others", function()
	local Store, Library = Load()
	local color = Library.Add("color", "Tan", TAN)
	local texture = Library.Add("border", "Wood", WOOD)
	Store.AddPanel("one")
	Store.ChangePanel("one", { border = { color = TAN, texture = WOOD } }, {
		["border.color"] = color,
		["border.texture"] = texture,
	})

	Store.ChangePanel("one", { width = 300 })
	expect.equal(Store.GetPanelLink("one", "border.color"), color)

	Store.ChangePanel("one", { border = { color = RED } })
	expect.equal(Store.GetPanelLink("one", "border.color"), nil)
	expect.equal(Store.GetPanelLink("one", "border.texture"), texture)

	Store.ChangePanel("one", { border = false })
	expect.equal(Store.GetPanelLink("one", "border.texture"), nil)
end)

test("links: a panel shows the links of its theme until it has its own value", function()
	local Store, Library = Load()
	local id = Library.Add("color", "Tan", TAN)
	Store.AddTheme("Mine")
	Store.ChangeTheme("Mine", { border = { color = TAN } }, { ["border.color"] = id })
	Store.AddPanel("one", { theme = "Mine" })
	expect.equal(Store.GetPanelLink("one", "border.color"), id)

	Library.Change("color", id, RED)
	expect.same(Store.GetFullDefinition("one").border.color, RED)

	Store.SetPanelSection("one", "border", { color = TAN })
	expect.equal(Store.GetPanelLink("one", "border.color"), nil)

	Store.SetPanelSection("one", "border", { color = RED }, { ["border.color"] = id })
	expect.equal(Store.GetPanelLink("one", "border.color"), id)
end)

test("links: they survive copies, new names and saving as a theme", function()
	local Store, Library = Load()
	local id = Library.Add("color", "Tan", TAN)
	Store.AddPanel("one")
	Store.ChangePanel("one", { border = { color = TAN } }, { ["border.color"] = id })

	local copy = Store.DuplicatePanel("one")
	Store.RenamePanel("one", "two")
	expect.equal(Store.GetPanelLink(copy, "border.color"), id)
	expect.equal(Store.GetPanelLink("two", "border.color"), id)

	local theme = Store.SavePanelStyle("two")
	expect.equal(Store.GetThemeLink(theme, "border.color"), id)
	expect.equal(Store.GetThemeLink(Store.DuplicateTheme(theme), "border.color"), id)
	expect.equal(Store.GetPanelLink("two", "border.color"), id)
	expect.equal(wow.db.profile.panels.two.links, nil)
end)

test("links: a renamed entry stays linked and a deleted one leaves its value", function()
	local Store, Library = Load()
	local id = Library.Add("formula", "Third", "targetWidth / 3")
	Store.AddPanel("one")
	Store.ChangePanel("one", { widthFormula = "targetWidth / 3" }, { widthFormula = id })

	Library.Rename("formula", id, "A third")
	expect.equal(Store.GetPanelLink("one", "widthFormula"), id)
	expect.equal(Library.GetName("formula", id), "A third")

	Library.Remove("formula", id)
	expect.equal(Store.GetPanelLink("one", "widthFormula"), nil)
	expect.equal(Store.GetFullDefinition("one").widthFormula, "targetWidth / 3")
end)

test("links: definitions and themes are returned without links", function()
	local Store, Library = Load()
	local id = Library.Add("color", "Tan", TAN)
	Store.AddPanel("one")
	Store.ChangePanel("one", { border = { color = TAN } }, { ["border.color"] = id })
	Store.AddTheme("Mine", { border = { color = TAN }, links = { ["border.color"] = id } })

	expect.same(Store.GetDefinition("one"), { border = { color = TAN } })
	expect.same(Store.GetTheme("Mine"), { border = { color = TAN } })
end)

test("links: a remembered section gets the entry's current value", function()
	local _, Library, ns = Load()
	local id = Library.Add("color", "Tan", TAN)
	Library.Change("color", id, RED)
	local links = { ["border.color"] = id, ["border.texture"] = "gone" }

	local value, current = ns.Links.Refresh("border", { color = TAN, texture = WOOD }, links, Library.Get)

	expect.same(value, { color = RED, texture = WOOD })
	expect.same(current, { ["border.color"] = id })
end)

test("links: a list choice keeps own entries apart from equal values", function()
	local _, Library = Load()
	local tooltip = "Interface\\Tooltips\\UI-Tooltip-Border"
	local id = Library.Add("border", "Mine", tooltip)
	local own = "own:" .. id

	expect.equal(Library.GetChoiceKey("border", tooltip), tooltip)
	expect.equal(Library.GetChoiceKey("border", tooltip, id), own)
	expect.equal(Library.GetChoiceKey("border", tooltip, "gone"), tooltip)
	expect.equal(Library.GetChoices("border", tooltip)[tooltip], "Tooltip")
	expect.equal(Library.GetChoices("border", tooltip)[own], "Mine")

	local value, link = Library.ResolveChoice("border", own)
	expect.equal(value, tooltip)
	expect.equal(link, id)
end)

test("links: saved data of version 2 is converted without other changes", function()
	local panel = { extraWidth = 12, widthSource = "target", anchor = { x = 5 }, border = { color = TAN } }
	local Store, Library = Load({
		global = {
			version = 2,
			library = { background = {}, border = {}, formula = {}, color = { Tan = TAN, Red = RED } },
			themes = { Mine = { background = { color = RED } } },
		},
		profiles = { Default = { panels = { one = panel } }, Raid = {} },
	})
	local tan, red = FindId(Library, "color", "Tan"), FindId(Library, "color", "Red")

	expect.same(Library.Get("color", tan), TAN)
	expect.equal(Store.GetPanelLink("one", "border.color"), tan)
	expect.equal(Store.GetThemeLink("Mine", "background.color"), red)
	expect.same(Store.GetDefinition("one"), panel)
	expect.equal(wow.db.global.version, 3)
end)
