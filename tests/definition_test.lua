local harness = require("harness")
local wow = require("wow")

local test, expect = harness.test, harness.expect

local function LoadDefinition()
	return wow.loadApi().Definition
end

test("definition: accepts valid input", function()
	local Definition = LoadDefinition()

	expect.equal(Definition.FindProblem({}), nil)
	expect.equal(
		Definition.FindProblem({
			width = 400,
			height = 200,
			widthSource = "formula",
			widthFormula = "targetWidth / 2",
			extraHeight = -4,
			shown = false,
			theme = "Flat",
			strata = "DIALOG",
			level = 3,
			anchor = { point = "TOP", relativePoint = "BOTTOM", target = "PlayerFrame.healthBar", x = 1, y = -1 },
			background = { fill = "color", texture = 12345, color = { r = 1, g = 0, b = 0, a = 0.5 }, tile = true },
			border = false,
		}),
		nil
	)
end)

test("definition: names the field that is wrong", function()
	local Definition = LoadDefinition()

	expect.equal(Definition.FindProblem("text"), "definition must be a table")
	expect.equal(Definition.FindProblem({ widht = 1 }), "widht is not a known field")
	expect.equal(Definition.FindProblem({ anchor = { offset = 1 } }), "anchor.offset is not a known field")
	expect.equal(Definition.FindProblem({ width = 0 }), "width must be a number from 1 to 10000")
	expect.equal(Definition.FindProblem({ width = "200" }), "width must be a number from 1 to 10000")
	expect.equal(Definition.FindProblem({ width = 0 / 0 }), "width must be a number from 1 to 10000")
	expect.equal(Definition.FindProblem({ level = 1.5 }), "level must be a whole number from 0 to 10000")
	expect.equal(Definition.FindProblem({ shown = 1 }), "shown must be true or false")
	expect.equal(Definition.FindProblem({ theme = "" }), "theme must be a non-empty string")
	expect.equal(Definition.FindProblem({ anchor = false }), "anchor must be a table")
	expect.equal(Definition.FindProblem({ border = true }), "border must be a table or false")
	expect.contains(Definition.FindProblem({ strata = "TOP" }), "strata must be one of BACKGROUND")
	expect.contains(Definition.FindProblem({ anchor = { point = "MIDDLE" } }), "anchor.point must be one of")
	expect.contains(Definition.FindProblem({ heightFormula = "height" }), "heightFormula is not a valid formula")
	expect.equal(
		Definition.FindProblem({ background = { color = { r = 2 } } }),
		"background.color.r must be a number from 0 to 1"
	)
	expect.equal(
		Definition.FindProblem({ border = { texture = "" } }),
		"border.texture must be a texture path, file ID or atlas:name"
	)
end)

test("definition: only a border takes an atlas", function()
	local Definition = LoadDefinition()

	expect.equal(Definition.FindProblem({ border = { texture = "atlas:Some-Frame" } }), nil)
	expect.equal(
		Definition.FindProblem({ border = { texture = "atlas:" } }),
		"border.texture must be a texture path, file ID or atlas:name"
	)
	expect.equal(
		Definition.FindProblem({ background = { texture = "atlas:Some-Frame" } }),
		"background.texture must be a texture path or file ID"
	)
	expect.equal(Definition.GetAtlas("atlas:Some-Frame"), "Some-Frame")
	expect.equal(Definition.GetAtlas("Interface\\Buttons\\WHITE8X8"), nil)
	expect.equal(Definition.GetAtlas(12345), nil)
end)

test("definition: a theme only takes background and border", function()
	local Definition = LoadDefinition()

	expect.equal(Definition.FindStyleProblem({ background = false, border = { size = 2 } }), nil)
	expect.equal(Definition.FindStyleProblem({ width = 10 }), "width is not a known field")
	expect.equal(Definition.FindStyleProblem(nil), "theme must be a table")
end)

test("definition: merging leaves both inputs alone", function()
	local Definition = LoadDefinition()
	local base = { width = 100, anchor = { point = "TOP", x = 5 }, border = { size = 8 } }
	local changes = { height = 50, anchor = { x = 9 }, border = false }

	local merged = Definition.Merge(base, changes)

	expect.same(merged, { width = 100, height = 50, anchor = { point = "TOP", x = 9 }, border = false })
	expect.same(base, { width = 100, anchor = { point = "TOP", x = 5 }, border = { size = 8 } })
	expect.same(changes, { height = 50, anchor = { x = 9 }, border = false })

	merged.anchor.x = 1
	expect.equal(base.anchor.x, 5)
	expect.same(Definition.Merge({ border = false }, { border = { size = 4 } }), { border = { size = 4 } })
end)

test("definition: resolving fills in the defaults", function()
	local Definition = LoadDefinition()

	local resolved = Definition.Resolve({ width = 300, anchor = { x = 7 } })

	expect.equal(resolved.width, 300)
	expect.equal(resolved.height, 100)
	expect.equal(resolved.widthSource, "value")
	expect.equal(resolved.strata, "BACKGROUND")
	expect.same(resolved.anchor, { point = "CENTER", target = "UIParent", x = 7, y = 0, hideWithTarget = false })
	expect.equal(resolved.border.size, 16)
	expect.equal(resolved.background.inset, 4)
end)

test("definition: the panel's values come on top of the theme", function()
	local Definition = LoadDefinition()
	local theme = { background = { inset = 9, color = { r = 1, g = 1, b = 1, a = 1 } }, border = { size = 32 } }

	local resolved = Definition.Resolve({ border = { size = 2 } }, theme)

	expect.equal(resolved.background.inset, 9)
	expect.equal(resolved.background.color.r, 1)
	expect.equal(resolved.border.size, 2)
	expect.equal(resolved.border.texture, "Interface\\Tooltips\\UI-Tooltip-Border")
	expect.equal(Definition.Resolve({ border = false }, theme).border, false)
	expect.equal(Definition.Resolve({}, { background = false }).background, false)
	expect.equal(Definition.Resolve({ background = { inset = 1 } }, { background = false }).background.fill, "texture")
end)

test("definition: a resolved definition can be changed safely", function()
	local Definition = LoadDefinition()

	local first = Definition.Resolve({})
	first.anchor.x = 99
	first.border.color.r = 0

	local second = Definition.Resolve({})
	expect.equal(second.anchor.x, 0)
	expect.equal(second.border.color.r, 0.6)
end)
