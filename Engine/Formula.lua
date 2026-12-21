local _, ns = ...

local Formula = {}
ns.Formula = Formula

local MINIMUM, MAXIMUM = 1, 10000
local MAX_LENGTH = 200
local NUMBER_PATTERNS = { "^%d+%.?%d*", "^%.%d+" }

local VARIABLES = { targetWidth = true, targetHeight = true }

local FUNCTIONS = {
	min = math.min,
	max = math.max,
	round = function(value)
		return math.floor(value + 0.5)
	end,
}

local compiled = {}

local ParseSum

local function Fail(message)
	error({ problem = message }, 0)
end

local function ReadNumber(text, position)
	for _, pattern in ipairs(NUMBER_PATTERNS) do
		local number = text:match(pattern, position)
		if number then
			return number
		end
	end
end

local function Tokenize(text)
	local tokens = {}
	local position = text:match("^%s*()")

	while position <= #text do
		local number = ReadNumber(text, position)
		local name = text:match("^%a%w*", position)
		local symbol = text:match("^[%+%-%*/%(%),]", position)
		local token = number or name or symbol
		if not token then
			Fail(('"%s" is not allowed'):format(text:sub(position, position)))
		end

		tokens[#tokens + 1] = { text = token, number = number and tonumber(number), name = name }
		position = text:match("^%s*()", position + #token)
	end

	return tokens
end

local function Peek(state)
	local token = state.tokens[state.index]
	return token and token.text
end

local function Take(state)
	local token = state.tokens[state.index]
	if not token then
		Fail("the formula ends too early")
	end
	state.index = state.index + 1

	return token
end

local function Expect(state, text)
	if Peek(state) ~= text then
		Fail(('"%s" is missing'):format(text))
	end
	state.index = state.index + 1
end

local function ParseCall(state, name)
	local run = FUNCTIONS[name]
	if not run then
		Fail(("%s is not a known function"):format(name))
	end

	Expect(state, "(")
	local arguments = { ParseSum(state) }
	while Peek(state) == "," do
		state.index = state.index + 1
		arguments[#arguments + 1] = ParseSum(state)
	end
	Expect(state, ")")

	return function(values)
		local results = {}
		for index, argument in ipairs(arguments) do
			results[index] = argument(values)
		end
		return run(unpack(results))
	end
end

local function ParseValue(state)
	local token = Take(state)

	if token.number then
		return function()
			return token.number
		end
	end

	if token.name then
		if Peek(state) == "(" then
			return ParseCall(state, token.name)
		end
		if not VARIABLES[token.name] then
			Fail(("%s is not a known value"):format(token.name))
		end
		return function(values)
			return values[token.name]
		end
	end

	if token.text == "-" then
		local value = ParseValue(state)
		return function(values)
			return -value(values)
		end
	end

	if token.text == "(" then
		local value = ParseSum(state)
		Expect(state, ")")
		return value
	end

	Fail(('"%s" is in the wrong place'):format(token.text))
end

local function ParseProduct(state)
	local left = ParseValue(state)

	while Peek(state) == "*" or Peek(state) == "/" do
		local operator = Take(state).text
		local first, second = left, ParseValue(state)
		left = function(values)
			if operator == "*" then
				return first(values) * second(values)
			end
			return first(values) / second(values)
		end
	end

	return left
end

function ParseSum(state)
	local left = ParseProduct(state)

	while Peek(state) == "+" or Peek(state) == "-" do
		local operator = Take(state).text
		local first, second = left, ParseProduct(state)
		left = function(values)
			if operator == "+" then
				return first(values) + second(values)
			end
			return first(values) - second(values)
		end
	end

	return left
end

local function Compile(text)
	if #text > MAX_LENGTH then
		Fail(("the formula is longer than %d characters"):format(MAX_LENGTH))
	end

	local state = { tokens = Tokenize(text), index = 1 }
	local run = ParseSum(state)
	if Peek(state) then
		Fail(('"%s" is in the wrong place'):format(Peek(state)))
	end

	return run
end

function Formula.FindProblem(text)
	if type(text) ~= "string" then
		return "must be text"
	end
	if compiled[text] then
		return nil
	end

	local worked, result = pcall(Compile, text)
	if not worked then
		return "is not a valid formula: " .. (type(result) == "table" and result.problem or tostring(result))
	end

	compiled[text] = result
end

function Formula.Evaluate(text, targetWidth, targetHeight)
	if Formula.FindProblem(text) then
		return nil
	end

	local result = compiled[text]({ targetWidth = targetWidth, targetHeight = targetHeight })
	if result ~= result then
		return nil
	end

	return math.max(MINIMUM, math.min(MAXIMUM, result))
end
