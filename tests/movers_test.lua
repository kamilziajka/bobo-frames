local harness = require("harness")
local wow = require("wow")

local test, expect = harness.test, harness.expect

local function HasOverlay(ns, id)
	local target = ns.Store.GetPanel(id):GetFrame()
	for _, frame in ipairs(wow.frames) do
		if frame.id == id and frame.filled == target and frame:IsShown() then
			return true
		end
	end

	return false
end

local function LoadPanels()
	local ns = wow.loadMovers()
	ns.Store.AddPanel("one")
	ns.Store.AddPanel("two")
	ns.Movers.SetActive(true)

	return ns, ns.Store
end

test("movers: locking a panel removes only its overlay", function()
	local ns, Store = LoadPanels()
	expect.equal(HasOverlay(ns, "one"), true)
	expect.equal(HasOverlay(ns, "two"), true)

	Store.SetPanelLocked("one", true)
	expect.equal(HasOverlay(ns, "one"), false)
	expect.equal(HasOverlay(ns, "two"), true)

	Store.SetPanelLocked("one", false)
	expect.equal(HasOverlay(ns, "one"), true)
end)

test("movers: a panel stays locked when it is changed or renamed", function()
	local ns, Store = LoadPanels()
	Store.SetPanelLocked("one", true)

	Store.ChangePanel("one", { width = 300 })
	expect.equal(Store.IsPanelLocked("one"), true)

	Store.SetPanelTheme("one", "Flat")
	expect.equal(Store.IsPanelLocked("one"), true)

	Store.RenamePanel("one", "three")
	expect.equal(Store.IsPanelLocked("three"), true)
	expect.equal(HasOverlay(ns, "three"), false)
end)

test("movers: a duplicate of a locked panel is unlocked", function()
	local ns, Store = LoadPanels()
	Store.SetPanelLocked("one", true)

	local copy = Store.DuplicatePanel("one")
	expect.equal(Store.IsPanelLocked(copy), false)
	expect.equal(Store.IsPanelLocked("one"), true)
	expect.equal(HasOverlay(ns, copy), true)
end)

test("movers: a saved lock is loaded and kept out of the definition", function()
	local ns = wow.loadMovers({
		global = { version = 3 },
		profiles = { Default = { panels = { one = { locked = true } } } },
	})
	ns.Movers.SetActive(true)

	expect.equal(HasOverlay(ns, "one"), false)
	expect.same(ns.Store.GetDefinition("one"), {})
end)
