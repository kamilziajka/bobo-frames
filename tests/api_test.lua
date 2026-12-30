local harness = require("harness")
local wow = require("wow")

local test, expect = harness.test, harness.expect

local function NewClient(name)
	local ns = wow.loadApi()

	return BoboFrames:NewClient(name or "Tests"), ns
end

local function Protect(panel)
	panel:GetFrame().protected = true
	wow.inCombat = true
end

test("api: only adds the documented globals", function()
	wow.install()
	local before = {}
	for key in pairs(_G) do
		before[key] = true
	end

	wow.loadApi()
	BoboFrames:NewClient("Tests"):CreatePanel("one")

	local added = {}
	for key in pairs(_G) do
		if not before[key] then
			added[#added + 1] = key
		end
	end
	table.sort(added)

	expect.same(added, { "BoboFrames", "BoboFramesPanel1" })
	expect.equal(BoboFrames.API_VERSION, 1)
end)

test("api: checks the client name", function()
	local client = NewClient("Tests")

	expect.equal(client:GetName(), "Tests")
	expect.fails(function()
		BoboFrames:NewClient("Tests")
	end, 'client "Tests" already exists')
	expect.fails(function()
		BoboFrames:NewClient("")
	end, "the client name must be a non-empty string")
	expect.fails(function()
		BoboFrames.NewClient("Other")
	end, "call NewClient with a colon")
	expect.fails(function()
		client.GetName()
	end, "call client methods with a colon")
end)

test("api: creates a panel with the default look", function()
	local client = NewClient()

	local panel = client:CreatePanel("chat")
	local frame = panel:GetFrame()

	expect.equal(panel:GetId(), "chat")
	expect.equal(client:GetPanel("chat"), panel)
	expect.equal(panel:IsShown(), true)
	expect.equal(panel:IsWaiting(), false)
	expect.same(panel:GetDefinition(), {})
	expect.equal(panel:GetFullDefinition().width, 200)
	expect.equal(frame:GetName(), "BoboFramesPanel1")
	expect.equal(frame:GetWidth(), 200)
	expect.equal(frame:GetHeight(), 100)
	expect.equal(frame.strata, "BACKGROUND")
	expect.equal(frame.level, 0)
	expect.equal(frame:GetParent(), UIParent)
	expect.same(frame.points, { { point = "CENTER", target = UIParent, relativePoint = "CENTER", x = 0, y = 0 } })
end)

test("api: applies the definition to the frame", function()
	local client = NewClient()

	local frame = client
		:CreatePanel("chat", {
			width = 400,
			height = 150,
			strata = "HIGH",
			level = 5,
			shown = false,
			anchor = { point = "TOPLEFT", relativePoint = "BOTTOMLEFT", x = 10, y = -20 },
			background = false,
			border = { color = { r = 1, g = 0, b = 0, a = 1 } },
		})
		:GetFrame()

	expect.equal(frame:GetWidth(), 400)
	expect.equal(frame:GetHeight(), 150)
	expect.equal(frame.strata, "HIGH")
	expect.equal(frame.level, 5)
	expect.equal(frame:IsShown(), false)
	expect.same(frame.points, { { point = "TOPLEFT", target = UIParent, relativePoint = "BOTTOMLEFT", x = 10, y = -20 } })
	expect.equal(frame.textures[1]:IsShown(), false)
	expect.same(frame.textures[2].color, { r = 1, g = 0, b = 0, a = 1 })
end)

test("api: rejects wrong input and names the client, panel and field", function()
	local client = NewClient("Tests")

	expect.fails(function()
		client:CreatePanel("")
	end, "the panel id must be a non-empty string")
	expect.fails(function()
		client:CreatePanel("chat", { widht = 400 })
	end, 'client "Tests", panel "chat": widht is not a known field')
	expect.equal(client:GetPanel("chat"), nil)

	local panel = client:CreatePanel("chat", { width = 400 })
	expect.equal(panel:GetFrame():GetName(), "BoboFramesPanel1")
	expect.fails(function()
		client:CreatePanel("chat")
	end, "the panel already exists")
	expect.fails(function()
		panel:Update({ width = 0 })
	end, "width must be a number from 1 to 10000")
	expect.fails(function()
		panel:Update()
	end, "definition must be a table")
	expect.fails(function()
		panel:Update({ anchor = { target = "BoboFramesPanel1" } })
	end, "anchor.target must not be the panel itself")
	expect.fails(function()
		panel.Update({ width = 1 })
	end, "call panel methods with a colon")

	expect.same(panel:GetDefinition(), { width = 400 })
	expect.equal(panel:GetFrame():GetWidth(), 400)
end)

test("api: updates the given fields and keeps the others", function()
	local client = NewClient()
	local panel = client:CreatePanel("chat", { width = 400, anchor = { point = "TOP", y = -20 } })

	expect.equal(panel:Update({ height = 50, anchor = { y = -40 } }), true)

	expect.same(panel:GetDefinition(), { width = 400, height = 50, anchor = { point = "TOP", y = -40 } })
	expect.equal(panel:GetFrame():GetHeight(), 50)

	panel:GetDefinition().width = 1
	panel:GetFullDefinition().anchor.y = 1
	expect.equal(panel:GetDefinition().width, 400)
	expect.equal(panel:GetFullDefinition().anchor.y, -40)
end)

test("api: shows and hides a panel", function()
	local panel = NewClient():CreatePanel("chat")

	expect.equal(panel:Hide(), true)
	expect.equal(panel:IsShown(), false)
	expect.equal(panel:GetDefinition().shown, false)
	expect.equal(panel:Show(), true)
	expect.equal(panel:IsShown(), true)
end)

test("api: a released panel cannot be used and its frame is reused", function()
	local client = NewClient("Tests")
	local panel = client:CreatePanel("chat")
	local frame = panel:GetFrame()

	expect.equal(panel:Release(), true)

	expect.equal(frame:IsShown(), false)
	expect.equal(client:GetPanel("chat"), nil)
	expect.fails(function()
		panel:Show()
	end, 'client "Tests", panel "chat": the panel has been released')
	expect.equal(client:CreatePanel("other"):GetFrame(), frame)
end)

test("api: clients do not see each other's panels and themes", function()
	local first = NewClient("First")
	local second = BoboFrames:NewClient("Second")
	first:SetTheme("mine", { border = { size = 2 } })

	local firstPanel = first:CreatePanel("chat", { theme = "mine" })
	local secondPanel = second:CreatePanel("chat", { theme = "mine" })

	expect.equal(firstPanel:GetFullDefinition().border.size, 2)
	expect.equal(secondPanel:GetFullDefinition().border.size, 16)
	expect.equal(second:GetTheme("mine"), nil)
	expect.equal(first:ReleaseAll(), true)
	expect.equal(first:GetPanel("chat"), nil)
	expect.equal(second:GetPanel("chat"), secondPanel)
end)

test("api: lists a client's panels and themes", function()
	local client = NewClient()

	expect.same(client:ListPanels(), {})
	expect.same(client:ListThemes(), {})

	client:CreatePanel("chat")
	client:CreatePanel("bar")
	client:CreatePanel("action")
	client:SetTheme("warning", {})
	client:SetTheme("calm", {})

	expect.same(client:ListPanels(), { "action", "bar", "chat" })
	expect.same(client:ListThemes(), { "calm", "warning" })
	expect.fails(function()
		client.ListPanels()
	end, "call client methods with a colon")
	expect.fails(function()
		client.ListThemes()
	end, "call client methods with a colon")
end)

test("api: the lists are copies", function()
	local client = NewClient()
	client:CreatePanel("chat")
	client:SetTheme("calm", {})

	local panels = client:ListPanels()
	local themes = client:ListThemes()
	panels[1] = "other"
	panels[2] = "more"
	themes[1] = nil

	expect.same(client:ListPanels(), { "chat" })
	expect.same(client:ListThemes(), { "calm" })
	expect.equal(client:ListPanels() == client:ListPanels(), false)
end)

test("api: the lists leave out built-in themes and other clients", function()
	local first = NewClient("First")
	local second = BoboFrames:NewClient("Second")
	first:CreatePanel("chat")
	first:SetTheme("mine", {})
	second:CreatePanel("bar")

	expect.same(first:ListPanels(), { "chat" })
	expect.same(first:ListThemes(), { "mine" })
	expect.same(second:ListPanels(), { "bar" })
	expect.same(second:ListThemes(), {})
end)

test("api: released panels and removed themes drop out of the lists", function()
	local client = NewClient()
	local chat = client:CreatePanel("chat")
	client:CreatePanel("bar")
	client:SetTheme("calm", {})
	client:SetTheme("warning", {})

	chat:Release()
	client:RemoveTheme("calm")
	expect.same(client:ListPanels(), { "bar" })
	expect.same(client:ListThemes(), { "warning" })

	client:ReleaseAll()
	expect.same(client:ListPanels(), {})
end)

test("api: a protected panel stays in the list", function()
	local client = NewClient()
	Protect(client:CreatePanel("chat"))
	client:CreatePanel("bar")

	expect.equal(client:ReleaseAll(), false)
	expect.same(client:ListPanels(), { "chat" })
end)

test("api: a panel waits for a target that does not exist yet", function()
	local client, ns = NewClient()
	local found = {}
	client:OnTargetFound(function(panel)
		found[#found + 1] = panel
	end)

	local panel = client:CreatePanel("bar", { anchor = { target = "LateFrame" } })

	expect.equal(panel:IsWaiting(), true)
	expect.equal(panel:IsShown(), false)
	expect.contains(ns.Log.GetText(), "waiting for the frame LateFrame")

	wow.tick()
	expect.equal(panel:IsWaiting(), true)

	local target = wow.newFrame("LateFrame")
	wow.tick()

	expect.equal(panel:IsWaiting(), false)
	expect.equal(panel:IsShown(), true)
	expect.equal(panel:GetFrame().points[1].target, target)
	expect.same(found, { panel })
	expect.equal(wow.tickers[1].cancelled, true)
	expect.fails(function()
		client:OnTargetFound("handler")
	end, "the target handler must be a function or nil")
end)

test("api: a hidden panel stays hidden when its target appears", function()
	local panel = NewClient():CreatePanel("bar", { shown = false, anchor = { target = "LateFrame" } })

	wow.newFrame("LateFrame")
	wow.tick()

	expect.equal(panel:IsWaiting(), false)
	expect.equal(panel:IsShown(), false)
end)

test("api: finds a target by a path through its children", function()
	local client = NewClient()
	local parent = wow.newFrame("ParentFrame")
	parent.healthBar = wow.newFrame(nil, parent)

	local panel = client:CreatePanel("bar", { anchor = { target = "ParentFrame.healthBar", hideWithTarget = true } })

	expect.equal(panel:IsWaiting(), false)
	expect.equal(panel:GetFrame().points[1].target, parent.healthBar)
	expect.equal(panel:GetFrame():GetParent(), parent.healthBar)
	expect.equal(client:CreatePanel("lost", { anchor = { target = "ParentFrame.manaBar" } }):IsWaiting(), true)
end)

test("api: a size from the target pins the panel around it", function()
	local client = NewClient()
	local target = wow.newFrame("TargetFrame")

	local both = client:CreatePanel("both", {
		widthSource = "target",
		heightSource = "target",
		extraWidth = 12,
		extraHeight = 8,
		anchor = { target = "TargetFrame", x = 1, y = 2 },
	})
	local wide = client:CreatePanel("wide", {
		widthSource = "target",
		anchor = { target = "TargetFrame", point = "TOP", relativePoint = "BOTTOM" },
	})

	expect.same(both:GetFrame().points, {
		{ point = "TOPLEFT", target = target, relativePoint = "TOPLEFT", x = -5, y = 6 },
		{ point = "BOTTOMRIGHT", target = target, relativePoint = "BOTTOMRIGHT", x = 7, y = -2 },
	})
	expect.same(wide:GetFrame().points, {
		{ point = "TOPLEFT", target = target, relativePoint = "BOTTOMLEFT", x = 0, y = 0 },
		{ point = "TOPRIGHT", target = target, relativePoint = "BOTTOMRIGHT", x = 0, y = 0 },
	})
end)

test("api: a size from a formula follows the target", function()
	local client = NewClient()
	local target = wow.newFrame("TargetFrame")
	target:SetSize(100, 40)

	local frame = client
		:CreatePanel("half", {
			widthSource = "formula",
			widthFormula = "targetWidth * 2",
			height = 30,
			anchor = { target = "TargetFrame" },
		})
		:GetFrame()

	expect.equal(frame:GetWidth(), 200)
	expect.equal(frame:GetHeight(), 30)

	wow.resize(target, 300, 40)
	expect.equal(frame:GetWidth(), 600)

	client:GetPanel("half"):Update({ widthSource = "value", width = 50 })
	wow.resize(target, 400, 40)
	expect.equal(frame:GetWidth(), 50)
end)

test("api: themes sit between the defaults and the panel", function()
	local client = NewClient()
	expect.equal(client:SetTheme("warning", { background = { inset = 9 }, border = { size = 12 } }), true)

	local plain = client:CreatePanel("plain", { theme = "warning" })
	local custom = client:CreatePanel("custom", { theme = "warning", border = { size = 3 } })

	expect.equal(plain:GetFullDefinition().border.size, 12)
	expect.equal(plain:GetFullDefinition().background.inset, 9)
	expect.equal(custom:GetFullDefinition().border.size, 3)
	expect.same(plain:GetDefinition(), { theme = "warning" })

	client:SetTheme("warning", { border = { size = 20 } })
	expect.equal(plain:GetFullDefinition().border.size, 20)
	expect.equal(plain:GetFullDefinition().background.inset, 4)
	expect.equal(custom:GetFullDefinition().border.size, 3)

	client:GetTheme("warning").border.size = 1
	expect.equal(client:GetTheme("warning").border.size, 20)

	expect.equal(client:RemoveTheme("warning"), true)
	expect.equal(client:GetTheme("warning"), nil)
	expect.equal(plain:GetFullDefinition().border.size, 16)
end)

test("api: built-in themes work everywhere and cannot be replaced", function()
	local client, ns = NewClient("Tests")

	local panel = client:CreatePanel("flat", { theme = "Flat" })
	expect.equal(panel:GetFullDefinition().background.fill, "color")
	expect.equal(panel:GetFullDefinition().border.size, 1)

	BoboFrames:GetBuiltInThemes().Flat.border.size = 50
	expect.equal(BoboFrames:GetBuiltInThemes().Flat.border.size, 1)

	expect.fails(function()
		client:SetTheme("Flat", {})
	end, 'client "Tests", theme "Flat": a built-in theme has this name')
	expect.fails(function()
		client:SetTheme("mine", { width = 10 })
	end, "width is not a known field")
	expect.fails(function()
		client:SetTheme("", {})
	end, "the theme name must be a non-empty string")

	for name, style in pairs(BoboFrames:GetBuiltInThemes()) do
		expect.equal(ns.Definition.FindStyleProblem(style), nil)
		expect.equal(type(name), "string")
	end
end)

test("api: a border switches between tiles, an atlas and none", function()
	local client = NewClient()
	local panel = client:CreatePanel("one", { theme = "Forever Brown UI" })
	local textures = panel:GetFrame().textures
	local atlas = textures[#textures]

	local function CountTiles()
		local count = 0
		for index = 2, #textures - 1 do
			count = count + (textures[index]:IsShown() and 1 or 0)
		end
		return count
	end

	expect.equal(atlas.atlas, "UI-HUD-ActionBar-Frame")
	expect.same(atlas.color, { r = 1, g = 1, b = 1, a = 1 })
	expect.equal(atlas:IsShown(), true)
	expect.equal(CountTiles(), 0)
	wow.resize(panel:GetFrame(), 300, 200)

	panel:Update({ border = { texture = "Interface\\Tooltips\\UI-Tooltip-Border" } })
	expect.equal(atlas:IsShown(), false)
	expect.equal(CountTiles(), 8)

	panel:Update({ border = { texture = "atlas:Other" } })
	expect.equal(atlas.atlas, "Other")
	expect.equal(atlas:IsShown(), true)
	expect.equal(CountTiles(), 0)

	panel:Update({ border = false })
	expect.equal(atlas:IsShown(), false)
	expect.equal(CountTiles(), 0)
end)

test("api: a missing theme gives the default look and a log message", function()
	local client, ns = NewClient()

	local panel = client:CreatePanel("lost", { theme = "nowhere" })

	expect.equal(panel:GetFullDefinition().border.size, 16)
	expect.contains(ns.Log.GetText(), "the theme nowhere does not exist")
end)

test("api: a protected panel is left alone in combat", function()
	local client, ns = NewClient()
	client:SetTheme("mine", { border = { size = 2 } })
	local panel = client:CreatePanel("bar", { width = 300, theme = "mine" })
	Protect(panel)

	expect.equal(panel:Update({ width = 500 }), false)
	expect.equal(panel:Hide(), false)
	expect.equal(panel:Release(), false)
	expect.equal(client:ReleaseAll(), false)
	expect.equal(client:SetTheme("mine", { border = { size = 9 } }), false)
	expect.equal(client:RemoveTheme("mine"), false)

	expect.same(panel:GetDefinition(), { width = 300, theme = "mine" })
	expect.equal(panel:GetFrame():GetWidth(), 300)
	expect.equal(panel:IsShown(), true)
	expect.equal(client:GetPanel("bar"), panel)
	expect.equal(client:GetTheme("mine").border.size, 2)
	expect.contains(ns.Log.GetText(), "not changed, the panel is protected in combat")

	wow.inCombat = false
	expect.equal(panel:Update({ width = 500 }), true)
	expect.equal(panel:GetFrame():GetWidth(), 500)
end)

test("api: a protected frame is not reused", function()
	local client = NewClient()
	local panel = client:CreatePanel("bar")
	local frame = panel:GetFrame()
	frame.protected = true

	expect.equal(panel:Release(), true)
	expect.equal(client:CreatePanel("next"):GetFrame() ~= frame, true)
end)

test("api: the helper functions check and copy their input", function()
	NewClient()
	local base = { width = 100, anchor = { x = 1 } }

	local merged = BoboFrames:MergeDefinitions(base, { anchor = { y = 2 } })
	expect.same(merged, { width = 100, anchor = { x = 1, y = 2 } })
	expect.same(base, { width = 100, anchor = { x = 1 } })
	expect.equal(BoboFrames:FillDefaults({}).height, 100)
	expect.equal(BoboFrames:FindFormulaProblem("targetWidth"), nil)
	expect.contains(BoboFrames:FindFormulaProblem("width"), "is not a known value")
	expect.equal(BoboFrames:FindDefinitionProblem({ width = 10, border = false }), nil)
	expect.contains(BoboFrames:FindDefinitionProblem({ width = 0 }), "width must be a number")
	expect.contains(BoboFrames:FindDefinitionProblem("text"), "must be a table")
	expect.equal(BoboFrames:FindThemeProblem({ border = { size = 8 } }), nil)
	expect.contains(BoboFrames:FindThemeProblem({ width = 10 }), "width is not a known field")

	expect.fails(function()
		BoboFrames:FillDefaults()
	end, "the definition must be a table")
	expect.fails(function()
		BoboFrames:MergeDefinitions({})
	end, "the changes must be a table")
	expect.fails(function()
		BoboFrames:MergeDefinitions(nil, {})
	end, "the base definition must be a table")
end)

test("api: the example addon works", function()
	NewClient()

	wow.loadFile("examples/BoboFramesExample/Example.lua", "BoboFramesExample", {})
	local frame = _G.BoboFramesPanel1

	expect.equal(frame:GetWidth(), 260)
	SlashCmdList.BOBOFRAMESEXAMPLE()
	expect.equal(frame:GetWidth(), 420)
	SlashCmdList.BOBOFRAMESEXAMPLE()
	expect.equal(frame:GetWidth(), 260)

	_G.SLASH_BOBOFRAMESEXAMPLE1 = nil
end)

local function FindEntry(entries, name, source)
	for _, entry in ipairs(entries) do
		if entry.name == name and entry.source == source then
			return entry
		end
	end
end

local function NewSharedMedia(textures)
	local shared = {}

	function shared:HashTable(kind)
		return textures[kind]
	end

	return shared
end

test("api: the library is empty without the editor", function()
	NewClient()

	for _, kind in ipairs({ "background", "border", "color", "formula" }) do
		expect.same(BoboFrames:ListLibrary(kind), {})
	end
	expect.fails(function()
		BoboFrames:ListLibrary("sound")
	end, 'the library kind must be "background", "border", "color" or "formula"')
	expect.fails(function()
		BoboFrames.ListLibrary("color")
	end, "call ListLibrary with a colon")
end)

test("api: the library lists built-in entries before the saved data is open", function()
	wow.loadLibrary()

	local formulas = BoboFrames:ListLibrary("formula")
	local width = FindEntry(formulas, "The width", "built-in")
	expect.same(width, { name = "The width", value = "targetWidth", source = "built-in" })
	for _, entry in ipairs(formulas) do
		expect.equal(entry.source, "built-in")
	end
	expect.same(FindEntry(BoboFrames:ListLibrary("color"), "Gold", "built-in").value, { r = 1, g = 0.82, b = 0, a = 1 })
end)

test("api: the library lists own, built-in and shared entries in order", function()
	local ns = wow.loadLibrary(NewSharedMedia({
		background = { Marble = "Interface\\Shared\\Marble", Clouds = "Interface\\Shared\\Clouds" },
	}))
	ns.Store.Open()
	ns.Library.Add("background", "Marble", "Interface\\Own\\Marble")
	ns.Library.Add("color", "Sky", { r = 0.2, g = 0.4, b = 1, a = 1 })

	local backgrounds = BoboFrames:ListLibrary("background")
	local names = {}
	for _, entry in ipairs(backgrounds) do
		names[#names + 1] = entry.name .. " " .. entry.source
	end

	expect.same(names, {
		"Clouds shared",
		"Dialog built-in",
		"Dialog, dark built-in",
		"Marble own",
		"Marble built-in",
		"Marble shared",
		"Plain built-in",
		"Rock built-in",
		"Tooltip built-in",
	})
	expect.equal(FindEntry(backgrounds, "Marble", "own").value, "Interface\\Own\\Marble")
	expect.equal(FindEntry(backgrounds, "Clouds", "shared").value, "Interface\\Shared\\Clouds")
	expect.same(FindEntry(BoboFrames:ListLibrary("color"), "Sky", "own").value, { r = 0.2, g = 0.4, b = 1, a = 1 })
	expect.equal(FindEntry(BoboFrames:ListLibrary("border"), "Marble", "shared"), nil)
end)

test("api: the library is a copy", function()
	local ns = wow.loadLibrary()
	ns.Store.Open()
	local id = ns.Library.Add("color", "Sky", { r = 0.2, g = 0.4, b = 1, a = 1 })

	local colors = BoboFrames:ListLibrary("color")
	local sky = FindEntry(colors, "Sky", "own")
	sky.value.r = 0
	FindEntry(colors, "Gold", "built-in").value.g = 0
	colors[1] = nil

	expect.same(ns.Library.Get("color", id), { r = 0.2, g = 0.4, b = 1, a = 1 })
	expect.equal(FindEntry(BoboFrames:ListLibrary("color"), "Sky", "own").value.r, 0.2)
	expect.equal(FindEntry(BoboFrames:ListLibrary("color"), "Gold", "built-in").value.g, 0.82)
end)

test("api: a failing library source is logged and lists nothing", function()
	local _, ns = NewClient()
	ns.SetLibrarySource(function()
		error("broken")
	end)

	expect.same(BoboFrames:ListLibrary("border"), {})
	expect.contains(ns.Log.GetText(), "the library could not be listed")
end)
