local harness = require("harness")
local wow = require("wow")

local test, expect = harness.test, harness.expect

local TAN = { r = 0.8, g = 0.69, b = 0.53, a = 1 }
local ID = "a4789f3b-0d61-4107-b1cd-56811d02e6f6"

local function Load()
	local ns = wow.loadTransfer()
	local selected = {}
	ns.Editor = {
		SelectTransfer = function(tab)
			selected[#selected + 1] = tab
		end,
	}
	wow.loadFile("App/TransferOptions.lua", wow.ADDON, ns)

	return ns, selected
end

local function Fill(ns)
	ns.Store.ImportLibraryEntry("color", ID, "Tan", TAN)
	ns.Store.AddTheme("Dark glass", { border = { color = TAN }, links = { ["border.color"] = ID } })
	ns.Store.AddPanel("Chat backdrop", { theme = "Dark glass", width = 320 })
	ns.Store.AddPanel("Map", { width = 100 })
end

local function Pages(ns)
	local page = ns.TransferOptions.Build()
	return page.args.import.args, page.args.export.args
end

local function Value(option)
	if type(option) == "function" then
		return option()
	end

	return option
end

local function ExportString()
	local ns = Load()
	Fill(ns)
	local _, export = Pages(ns)
	export.everything.func()

	return export.text.get()
end

local function Paste(ns, text)
	local import = Pages(ns)
	local valid = import.text.validate(nil, text)
	if valid == true then
		import.text.set(nil, text)
	end

	return valid
end

local function Keys(option)
	local keys = {}
	for _, key in ipairs(option.sorting) do
		keys[#keys + 1] = option.values[key]
	end

	return keys
end

test("transfer options: the export tab lists what there is and builds the string", function()
	local ns = Load()
	Fill(ns)
	local _, export = Pages(ns)

	expect.same(export["group:panel"].sorting(), { "Chat backdrop", "Map" })
	expect.same(export["group:color"].values(), { [ID] = "Tan" })
	expect.equal(export["group:color"].hidden(), false)
	expect.equal(export["group:formula"].hidden(), true)
	expect.contains(export["group:panel"].name(), "Default")
	expect.equal(export.text.get(), "")
	expect.contains(export.summary.name(), "Tick what you want")

	export["group:panel"].set(nil, "Chat backdrop", true)
	expect.equal(export["group:panel"].get(nil, "Chat backdrop"), true)
	expect.equal(export["group:panel"].get(nil, "Map"), false)

	local text = export.text.get()
	local summary = export.summary.name()
	expect.equal(#ns.Transfer.Decode(text).items, 3)
	expect.contains(summary, ("3 items, %d characters"):format(#text))
	expect.contains(summary, "Tan (color), Dark glass (theme)")

	export.includeUsed.set(nil, false)
	expect.equal(#ns.Transfer.Decode(export.text.get()).items, 1)
	expect.lacks(export.summary.name(), "Also included")

	export.everything.func()
	expect.equal(#ns.Transfer.Decode(export.text.get()).items, 4)
	export.nothing.func()
	expect.equal(export.text.get(), "")
	export.panels.func()
	expect.equal(#ns.Transfer.Decode(export.text.get()).items, 2)
end)

test("transfer options: the export button opens the export tab with one item", function()
	local ns, selected = Load()
	Fill(ns)
	local _, export = Pages(ns)
	export.everything.func()

	local button = ns.TransferOptions.BuildExportButton("theme", "Dark glass", 3)
	expect.equal(button.order, 3)
	button.func()

	expect.same(selected, { "export" })
	expect.equal(export["group:panel"].get(nil, "Map"), false)
	expect.equal(export["group:theme"].get(nil, "Dark glass"), true)
	expect.equal(#ns.Transfer.Decode(export.text.get()).items, 2)
end)

test("transfer options: a bad string stays on the first step with a reason", function()
	local ns = Load()

	expect.contains(Paste(ns, "hello"), "not a Bobo Frames string")
	local import = Pages(ns)
	expect.equal(import.text ~= nil, true)
	expect.equal(import.result.hidden(), true)
end)

test("transfer options: the list shows every item with its state", function()
	local text = ExportString()
	local ns = Load()
	ns.Store.AddPanel("Map", {})
	ns.Store.AddLibraryEntry("color", "Sand", TAN)

	expect.equal(Paste(ns, text), true)
	local import = Pages(ns)

	expect.equal(import.text, nil)
	expect.contains(import.intro.name, "4 items, made with Bobo Frames 0.0.0")
	expect.same(Keys(import["group:panel"]), { "Chat backdrop", "Map |cffffcc00(name taken)|r" })
	expect.same(Keys(import["group:color"]), { "Tan |cff999999(already in your library)|r" })
	expect.equal(import["group:formula"].hidden, true)
	expect.equal(import.other.hidden, true)
	expect.equal(import.problems.hidden, true)

	local panels = import["group:panel"]
	local map = panels.sorting[2]
	expect.equal(panels.get(nil, map), true)
	panels.set(nil, map, false)
	expect.equal(panels.get(nil, map), false)

	import.none.func()
	expect.equal(import.review.disabled(), true)
	expect.equal(import.skip.disabled(), true)
	import.all.func()
	expect.equal(import.review.disabled(), false)
	expect.equal(import["group:color"].get(nil, import["group:color"].sorting[1]), false)

	import.cancel.func()
	expect.equal(Pages(ns).text ~= nil, true)
	expect.same(ns.Store.ListPanels(), { "Map" })
end)

test("transfer options: items that cannot be imported are listed with the reason", function()
	local source = Load()
	local text = source.Transfer.Encode({
		{ type = "panel", name = "Wide", value = { width = 99999 } },
		{ type = "macro", name = "Macro", value = {} },
	}, 3)
	local ns = Load()
	Paste(ns, text)
	local import = Pages(ns)

	expect.same(Keys(import["group:panel"]), { "Wide |cffff4040(cannot be imported)|r" })
	expect.same(Keys(import.other), { "Macro |cffff4040(cannot be imported)|r" })
	expect.equal(import.problems.hidden, false)
	expect.contains(import.problems.name, 'Panel "Wide": It cannot be imported: width must be a number')
	expect.contains(import.problems.name, 'Unknown "Macro": This kind of item is not supported')
	expect.equal(import.review.disabled(), true)
end)

test("transfer options: the review goes through the ticked items one by one", function()
	local text = ExportString()
	local ns = Load()
	ns.Store.AddPanel("Map", { width = 5 })
	Paste(ns, text)
	Pages(ns).review.func()

	local review = Pages(ns)
	expect.contains(review.position.name, "Item 1 of 4: Color")
	expect.equal(review.name.get(), "Tan")
	expect.equal(review.replace.hidden(), true)
	expect.contains(review.content.name(), "|cffffd100Color:|r |TInterface\\Buttons\\WHITE8X8")
	expect.contains(review.content.name(), "#CCB087FF")
	expect.equal(review.next.name, "Next")

	review.next.func()
	review = Pages(ns)
	expect.contains(review.position.name, "Item 2 of 4: Theme")
	review.back.func()
	expect.contains(Pages(ns).position.name, "Item 1 of 4")
	Pages(ns).next.func()
	Pages(ns).skip.func()

	review = Pages(ns)
	expect.contains(review.position.name, "Item 2 of 3: Panel")
	expect.equal(review.name.get(), "Chat backdrop")
	expect.contains(review.content.name(), "copied into the panel")
	expect.contains(review.name.validate(nil, "Map"), "already exists")
	expect.equal(review.name.validate(nil, "Chat"), true)
	review.name.set(nil, " Chat ")
	expect.equal(review.name.get(), "Chat")
	expect.contains(review.clash.name(), 'It is called "Chat backdrop" in the string.')
	review.next.func()

	review = Pages(ns)
	expect.contains(review.position.name, "Item 3 of 3: Panel")
	expect.equal(review.next.name, "Finish review")
	expect.equal(review.name.get(), "Map 2")
	expect.contains(review.clash.name(), 'imported as "Map 2"')
	expect.equal(review.replace.hidden(), false)
	expect.equal(review.name.disabled(), false)
	review.replace.set(nil, true)
	expect.equal(review.replace.get(), true)
	expect.equal(review.name.disabled(), true)
	expect.equal(review.name.get(), "Map")
	expect.contains(review.clash.name(), 'This replaces your panel "Map".')
	review.next.func()

	local confirm = Pages(ns)
	local plan = confirm.plan.name()
	expect.contains(plan, "|cffffd100Color:|r Tan")
	expect.contains(plan, '|cffffd100Panel:|r Chat |cff999999(called "Chat backdrop" in the string)|r')
	expect.contains(plan, "|cffffd100Panel:|r Map |cffffcc00(replaces yours)|r")
	expect.lacks(plan, "Theme")
	expect.same(ns.Store.ListPanels(), { "Map" })

	confirm.import.func()

	local done = Pages(ns)
	expect.equal(done.result.hidden(), false)
	expect.contains(done.result.name(), "Imported 3 items.")
	expect.same(ns.Store.ListPanels(), { "Chat", "Map" })
	expect.equal(ns.Store.GetDefinition("Map").width, 100)
	expect.equal(ns.Store.GetDefinition("Chat").theme, nil)
	expect.same(ns.Store.ListThemes(), {})
	expect.same(ns.Library.List("color"), { ID })
end)

test("transfer options: the review can be skipped and left", function()
	local text = ExportString()
	local ns = Load()
	Paste(ns, text)
	Pages(ns).skip.func()

	local confirm = Pages(ns)
	expect.equal(confirm.import.disabled(), false)
	confirm.back.func()
	expect.equal(Pages(ns).review ~= nil, true)

	Pages(ns).review.func()
	Pages(ns).back.func()
	expect.equal(Pages(ns).review ~= nil, true)

	Pages(ns).review.func()
	for _ = 1, 4 do
		Pages(ns).skip.func()
	end
	local list = Pages(ns)
	expect.equal(list.review.disabled(), true)
	expect.same(ns.Store.ListPanels(), {})
end)

test("transfer options: a failed item is named in the result", function()
	local text = ExportString()
	local ns = Load()
	Paste(ns, text)
	Pages(ns).skip.func()
	ns.Store.AddPanel("Map", {})
	local confirm = Pages(ns)

	expect.contains(confirm.plan.name(), '|cffff4040A panel called "Map" already exists.|r')
	confirm.import.func()

	local result = Pages(ns).result.name()
	expect.contains(result, "Imported 3 items.")
	expect.contains(result, 'Not imported: Panel "Map". A panel called "Map" already exists.')
end)

test("transfer options: every page passes as an options table", function()
	local text = ExportString()
	local ns = Load()
	local function Check(args)
		for key, option in pairs(args) do
			expect.equal(type(key), "string")
			expect.equal(type(option.type), "string")
			expect.equal(type(option.order), "number")
			expect.equal(type(Value(option.name)), "string")
		end
	end

	local import, export = Pages(ns)
	Check(import)
	Check(export)
	Paste(ns, text)
	Check(Pages(ns))
	Pages(ns).review.func()
	Check(Pages(ns))
	Pages(ns).cancel.func()
	Paste(ns, text)
	Pages(ns).skip.func()
	Check(Pages(ns))
end)
