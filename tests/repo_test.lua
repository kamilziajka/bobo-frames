local harness = require("harness")
local wow = require("wow")

local test, expect = harness.test, harness.expect

local EXAMPLE = "examples/BoboFramesExample/"
local COMMENT = "-" .. "-"
local SUPPORT_FILES = { "tests/run.lua", "tests/harness.lua", "tests/wow.lua" }

local function ListSourceFiles()
	local files = wow.listOwnFiles()
	for _, file in ipairs(harness.listTocFiles(EXAMPLE .. "BoboFramesExample.toc")) do
		files[#files + 1] = EXAMPLE .. file
	end
	for _, file in ipairs(SUPPORT_FILES) do
		files[#files + 1] = file
	end
	for _, file in ipairs(harness.testFiles) do
		files[#files + 1] = file
	end

	return files
end

local function CountLines(text)
	local _, count = text:gsub("\n", "")
	return count
end

local function SkipQuoted(source, position, quote)
	position = position + 1
	while position <= #source and source:sub(position, position) ~= quote do
		if source:sub(position, position) == "\\" then
			position = position + 1
		end
		position = position + 1
	end

	return position
end

local function FindCommentLine(source)
	local position, line = 1, 1

	while position <= #source do
		local char = source:sub(position, position)
		local level = source:match("^%[(=*)%[", position)

		if source:sub(position, position + 1) == COMMENT then
			return line
		elseif char == '"' or char == "'" then
			position = SkipQuoted(source, position, char)
		elseif level then
			local _, finish = source:find("]" .. level .. "]", position, true)
			finish = finish or #source
			line = line + CountLines(source:sub(position, finish))
			position = finish
		elseif char == "\n" then
			line = line + 1
		end

		position = position + 1
	end
end

test("repo: the comment check finds comments and skips strings", function()
	expect.equal(FindCommentLine("local a = 1\nlocal b = 2 " .. COMMENT .. " note\n"), 2)
	expect.equal(FindCommentLine(COMMENT .. "[[ block ]]"), 1)
	expect.equal(FindCommentLine('local a = "' .. COMMENT .. '"\nlocal b = \'' .. COMMENT .. "'\n"), nil)
	expect.equal(FindCommentLine('local a = "\\"' .. COMMENT .. '"'), nil)
	expect.equal(FindCommentLine("local a = [[\n" .. COMMENT .. "\n]]\nlocal b = [==[ ]] " .. COMMENT .. " ]==]"), nil)
	expect.equal(FindCommentLine("local a = [[\n\n]] " .. COMMENT), 3)
	expect.equal(FindCommentLine("local a = b[c[1]] - -d"), nil)
end)

test("repo: every file in the TOC exists", function()
	local files = harness.listTocFiles(wow.TOC)

	expect.equal(#files > 0, true)
	for _, file in ipairs(files) do
		if not harness.exists(file) then
			error(file .. " is listed in " .. wow.TOC .. " but does not exist")
		end
	end
end)

test("repo: the TOC has a version and an interface number", function()
	local toc = harness.read(wow.TOC)

	expect.equal(toc:match("## Version: (%d+%.%d+%.%d+)") ~= nil, true)
	expect.equal(toc:match("## Interface: (%d+)") ~= nil, true)
	expect.contains(toc, "## SavedVariables: BoboFramesDB")
end)

test("repo: the changelog covers the version in the TOC", function()
	local version = harness.read(wow.TOC):match("## Version: (%d+%.%d+%.%d+)")

	local changelog = harness.read("CHANGELOG.md"):gsub("\r", "")

	expect.contains(changelog, "\n## " .. version .. "\n")
end)

test("repo: every source file compiles", function()
	for _, file in ipairs(ListSourceFiles()) do
		local compiled, problem = loadfile(harness.path(file))
		if not compiled then
			error(problem)
		end
	end
end)

test("repo: no source file has comments", function()
	for _, file in ipairs(ListSourceFiles()) do
		local line = FindCommentLine(harness.read(file))
		if line then
			error(("%s:%d has a comment. Put the reasoning in the wiki instead"):format(file, line))
		end
	end
end)
