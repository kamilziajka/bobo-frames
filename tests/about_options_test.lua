local harness = require("harness")
local wow = require("wow")

local test, expect = harness.test, harness.expect

test("about: it is the last page in the navigation", function()
	local about = wow.loadAboutOptions().AboutOptions.Build()

	expect.equal(about.name, "About")
	expect.equal(about.order < 0, true)
end)

test("about: the contact fields can be copied and not changed", function()
	local support = wow.loadAboutOptions().AboutOptions.Build().args.support.args

	expect.equal(support.author.name, "By Kamil Ziajka")
	expect.equal(support.email.get(), "k@zet.email")
	expect.equal(support.email.set, false)
	expect.equal(support.blog.get(), "https://kazet.blog")
	expect.equal(support.blog.set, false)
end)
