local harness = {}

local expect = {}
harness.expect = expect

local TOLERANCE = 1e-9

local root = "."
local tests = {}

local function Describe(value, depth)
	depth = depth or 0
	if type(value) == "string" then
		return ("%q"):format(value)
	end
	if type(value) ~= "table" or depth > 4 then
		return tostring(value)
	end

	local keys = {}
	for key in pairs(value) do
		keys[#keys + 1] = key
	end
	table.sort(keys, function(first, second)
		return tostring(first) < tostring(second)
	end)

	local parts = {}
	for _, key in ipairs(keys) do
		parts[#parts + 1] = tostring(key) .. " = " .. Describe(value[key], depth + 1)
	end

	return "{ " .. table.concat(parts, ", ") .. " }"
end

local function IsSame(first, second)
	if type(first) ~= "table" or type(second) ~= "table" then
		return first == second
	end

	for key, value in pairs(first) do
		if not IsSame(value, second[key]) then
			return false
		end
	end
	for key in pairs(second) do
		if first[key] == nil then
			return false
		end
	end

	return true
end

local function Mismatch(actual, expected)
	error(("expected %s, got %s"):format(Describe(expected), Describe(actual)), 3)
end

function expect.equal(actual, expected)
	if actual ~= expected then
		Mismatch(actual, expected)
	end
end

function expect.same(actual, expected)
	if not IsSame(actual, expected) then
		Mismatch(actual, expected)
	end
end

function expect.near(actual, expected)
	if type(actual) ~= "number" or math.abs(actual - expected) > TOLERANCE then
		Mismatch(actual, expected)
	end
end

function expect.contains(text, part)
	if type(text) ~= "string" or not text:find(part, 1, true) then
		error(("expected %s to contain %s"):format(Describe(text), Describe(part)), 2)
	end
end

function expect.lacks(text, part)
	if type(text) ~= "string" or text:find(part, 1, true) then
		error(("expected %s not to contain %s"):format(Describe(text), Describe(part)), 2)
	end
end

function expect.fails(run, part)
	local worked, message = pcall(run)
	if worked then
		error("expected an error, got none", 2)
	end
	if part and not tostring(message):find(part, 1, true) then
		error(("expected an error with %s, got %s"):format(Describe(part), Describe(tostring(message))), 2)
	end
end

function harness.setRoot(path)
	root = path
end

function harness.path(relative)
	return root .. "/" .. relative
end

function harness.read(relative)
	local file = assert(io.open(harness.path(relative), "rb"))
	local text = file:read("*a")
	file:close()

	return text
end

function harness.exists(relative)
	local file = io.open(harness.path(relative), "rb")
	if file then
		file:close()
	end

	return file ~= nil
end

function harness.listTocFiles(toc)
	local files = {}
	for line in harness.read(toc):gmatch("[^\r\n]+") do
		if not line:find("^#") and line:find("%S") then
			files[#files + 1] = (line:gsub("\\", "/"):gsub("%s+$", ""))
		end
	end

	return files
end

function harness.test(name, run)
	tests[#tests + 1] = { name = name, run = run }
end

function harness.run()
	local failures = 0
	for _, test in ipairs(tests) do
		local worked, message = xpcall(test.run, debug.traceback)
		if not worked then
			failures = failures + 1
			print("FAIL " .. test.name)
			print("  " .. tostring(message):gsub("\n", "\n  "))
		end
	end

	print(("%d tests, %d failed"):format(#tests, failures))

	return failures
end

return harness
