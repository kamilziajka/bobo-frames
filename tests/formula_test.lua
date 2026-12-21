local harness = require("harness")
local wow = require("wow")

local test, expect = harness.test, harness.expect

local function LoadFormula()
	return wow.loadApi().Formula
end

test("formula: calculates with the target's size", function()
	local Formula = LoadFormula()

	expect.equal(Formula.Evaluate("targetWidth / 2 + 10", 100, 40), 60)
	expect.equal(Formula.Evaluate("targetHeight * 3", 100, 40), 120)
	expect.equal(Formula.Evaluate("  targetWidth  ", 100, 40), 100)
end)

test("formula: follows the usual order of operations", function()
	local Formula = LoadFormula()

	expect.equal(Formula.Evaluate("1 + 2 * 3", 0, 0), 7)
	expect.equal(Formula.Evaluate("(1 + 2) * 3", 0, 0), 9)
	expect.equal(Formula.Evaluate("20 - 4 - 6", 0, 0), 10)
	expect.equal(Formula.Evaluate("100 / 5 / 2", 0, 0), 10)
	expect.equal(Formula.Evaluate("-(5) + 10", 0, 0), 5)
	expect.equal(Formula.Evaluate("10 - -5", 0, 0), 15)
	expect.equal(Formula.Evaluate(".5 * 8 + 1.5", 0, 0), 5.5)
end)

test("formula: has min, max and round", function()
	local Formula = LoadFormula()

	expect.equal(Formula.Evaluate("min(targetWidth, 50)", 100, 40), 50)
	expect.equal(Formula.Evaluate("max(targetWidth, targetHeight, 300)", 100, 40), 300)
	expect.equal(Formula.Evaluate("round(targetWidth / 3)", 100, 40), 33)
	expect.equal(Formula.Evaluate("max(min(targetWidth, 80), 60) + 1", 100, 40), 81)
end)

test("formula: keeps the result between 1 and 10000", function()
	local Formula = LoadFormula()

	expect.equal(Formula.Evaluate("targetWidth - 500", 100, 40), 1)
	expect.equal(Formula.Evaluate("targetWidth * 1000", 100, 40), 10000)
	expect.equal(Formula.Evaluate("1 / 0", 0, 0), 10000)
	expect.equal(Formula.Evaluate("0 / 0", 0, 0), nil)
end)

test("formula: reports what is wrong", function()
	local Formula = LoadFormula()

	expect.equal(Formula.FindProblem("targetWidth / 2"), nil)
	expect.equal(Formula.FindProblem(12), "must be text")
	expect.contains(Formula.FindProblem(""), "the formula ends too early")
	expect.contains(Formula.FindProblem("targetWidth +"), "the formula ends too early")
	expect.contains(Formula.FindProblem("width / 2"), "width is not a known value")
	expect.contains(Formula.FindProblem("floor(2)"), "floor is not a known function")
	expect.contains(Formula.FindProblem("(1 + 2"), '")" is missing')
	expect.contains(Formula.FindProblem("1 2"), '"2" is in the wrong place')
	expect.contains(Formula.FindProblem("1 $ 2"), '"$" is not allowed')
	expect.contains(Formula.FindProblem("1.2.3"), "is in the wrong place")
	expect.contains(Formula.FindProblem(("1+"):rep(100) .. "1"), "longer than 200 characters")
end)

test("formula: is never run as Lua code", function()
	local Formula = LoadFormula()

	expect.contains(Formula.FindProblem("os.exit()"), '"." is not allowed')
	expect.contains(Formula.FindProblem('print("x")'), "is not allowed")
	expect.contains(Formula.FindProblem("targetWidth; x = 1"), "is not allowed")
	expect.equal(Formula.Evaluate("os.exit()", 100, 40), nil)
end)

test("formula: survives deep nesting", function()
	local Formula = LoadFormula()

	expect.equal(Formula.Evaluate(("("):rep(90) .. "7" .. (")"):rep(90), 0, 0), 7)
	expect.equal(Formula.Evaluate(("-"):rep(100) .. "7", 0, 0), 7)
end)
