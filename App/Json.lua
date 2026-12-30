local _, ns = ...

local Json = {}
ns.Json = Json

local MAX_DEPTH = 20
local MAX_WHOLE = 2 ^ 53

local ESCAPES = {
	['"'] = '\\"',
	["\\"] = "\\\\",
	["\b"] = "\\b",
	["\f"] = "\\f",
	["\n"] = "\\n",
	["\r"] = "\\r",
	["\t"] = "\\t",
}

local UNESCAPES = {
	['"'] = '"',
	["\\"] = "\\",
	["/"] = "/",
	b = "\b",
	f = "\f",
	n = "\n",
	r = "\r",
	t = "\t",
}

local function EscapeChar(char)
	return ESCAPES[char] or ("\\u%04x"):format(char:byte())
end

local function EncodeText(text)
	return '"' .. text:gsub('[%c"\\]', EscapeChar) .. '"'
end

local function EncodeNumber(value)
	if value ~= value or value == math.huge or value == -math.huge then
		error("a number that JSON cannot hold")
	end
	if value % 1 == 0 and math.abs(value) < MAX_WHOLE then
		return ("%.0f"):format(value)
	end

	local text = ("%.14g"):format(value)
	if tonumber(text) ~= value then
		text = ("%.17g"):format(value)
	end

	return text
end

local function SortedKeys(value)
	local keys = {}
	for key in pairs(value) do
		if type(key) ~= "string" then
			error("a table key that is not text")
		end
		keys[#keys + 1] = key
	end
	table.sort(keys)

	return keys
end

local EncodeValue

local function EncodeList(value, depth)
	local parts = {}
	local count = 0
	for _ in pairs(value) do
		count = count + 1
	end
	if count ~= #value then
		error("a list with gaps or names")
	end
	for index = 1, count do
		parts[index] = EncodeValue(value[index], depth)
	end

	return "[" .. table.concat(parts, ",") .. "]"
end

local function EncodeObject(value, depth)
	local parts = {}
	for _, key in ipairs(SortedKeys(value)) do
		parts[#parts + 1] = EncodeText(key) .. ":" .. EncodeValue(value[key], depth)
	end

	return "{" .. table.concat(parts, ",") .. "}"
end

function EncodeValue(value, depth)
	local kind = type(value)
	if kind == "string" then
		return EncodeText(value)
	elseif kind == "number" then
		return EncodeNumber(value)
	elseif kind == "boolean" then
		return value and "true" or "false"
	elseif kind ~= "table" then
		error("a value of type " .. kind)
	end
	if depth >= MAX_DEPTH then
		error("tables nested too deep")
	end

	if value[1] ~= nil then
		return EncodeList(value, depth + 1)
	end

	return EncodeObject(value, depth + 1)
end

function Json.Encode(value)
	return EncodeValue(value, 0)
end

local function Fail(position, message)
	error({ problem = ("%s at character %d"):format(message, position) }, 0)
end

local function SkipSpace(text, position)
	return text:find("[^ \t\r\n]", position) or #text + 1
end

local function ToUtf8(code)
	if code < 0x80 then
		return string.char(code)
	elseif code < 0x800 then
		return string.char(0xC0 + math.floor(code / 0x40), 0x80 + code % 0x40)
	elseif code < 0x10000 then
		return string.char(0xE0 + math.floor(code / 0x1000), 0x80 + math.floor(code / 0x40) % 0x40, 0x80 + code % 0x40)
	end

	return string.char(
		0xF0 + math.floor(code / 0x40000),
		0x80 + math.floor(code / 0x1000) % 0x40,
		0x80 + math.floor(code / 0x40) % 0x40,
		0x80 + code % 0x40
	)
end

local function ReadCodePoint(text, position)
	local hex = text:match("^%x%x%x%x", position)
	if not hex then
		Fail(position, "a broken \\u escape")
	end

	return tonumber(hex, 16), position + 4
end

local function ReadUnicode(text, position)
	local code, after = ReadCodePoint(text, position)
	if code >= 0xD800 and code < 0xDC00 and text:sub(after, after + 1) == "\\u" then
		local low, afterLow = ReadCodePoint(text, after + 2)
		if low >= 0xDC00 and low < 0xE000 then
			return ToUtf8(0x10000 + (code - 0xD800) * 0x400 + (low - 0xDC00)), afterLow
		end
	end

	return ToUtf8(code), after
end

local function DecodeText(text, position)
	local parts = {}
	position = position + 1

	while true do
		local stop = text:find('["\\]', position)
		if not stop then
			Fail(position, "text without an end")
		end
		parts[#parts + 1] = text:sub(position, stop - 1)
		if text:sub(stop, stop) == '"' then
			return table.concat(parts), stop + 1
		end

		local escape = text:sub(stop + 1, stop + 1)
		if escape == "u" then
			parts[#parts + 1], position = ReadUnicode(text, stop + 2)
		elseif UNESCAPES[escape] then
			parts[#parts + 1] = UNESCAPES[escape]
			position = stop + 2
		else
			Fail(stop, "an unknown escape")
		end
	end
end

local function DecodeNumber(text, position)
	local number = text:match("^-?%d+%.?%d*[eE]?[+-]?%d*", position)
	local value = number and tonumber(number)
	if not value then
		Fail(position, "a broken number")
	end

	return value, position + #number
end

local DecodeValue

local function DecodeList(text, position, depth)
	local list = {}
	position = SkipSpace(text, position + 1)
	if text:sub(position, position) == "]" then
		return list, position + 1
	end

	while true do
		local value
		value, position = DecodeValue(text, position, depth)
		list[#list + 1] = value
		position = SkipSpace(text, position)

		local char = text:sub(position, position)
		if char == "]" then
			return list, position + 1
		elseif char ~= "," then
			Fail(position, "a list without an end")
		end
		position = position + 1
	end
end

local function DecodeObject(text, position, depth)
	local object = {}
	position = SkipSpace(text, position + 1)
	if text:sub(position, position) == "}" then
		return object, position + 1
	end

	while true do
		if text:sub(position, position) ~= '"' then
			Fail(position, "a name was expected")
		end

		local key, value
		key, position = DecodeText(text, position)
		position = SkipSpace(text, position)
		if text:sub(position, position) ~= ":" then
			Fail(position, "a colon was expected")
		end
		value, position = DecodeValue(text, position + 1, depth)
		object[key] = value
		position = SkipSpace(text, position)

		local char = text:sub(position, position)
		if char == "}" then
			return object, position + 1
		elseif char ~= "," then
			Fail(position, "an object without an end")
		end
		position = SkipSpace(text, position + 1)
	end
end

local WORDS = { ["true"] = true, ["false"] = false }

function DecodeValue(text, position, depth)
	position = SkipSpace(text, position)
	local char = text:sub(position, position)

	if char == "{" or char == "[" then
		if depth >= MAX_DEPTH then
			Fail(position, "tables nested too deep")
		end
		if char == "{" then
			return DecodeObject(text, position, depth + 1)
		end

		return DecodeList(text, position, depth + 1)
	elseif char == '"' then
		return DecodeText(text, position)
	elseif char == "-" or char:find("%d") then
		return DecodeNumber(text, position)
	end

	local word = text:match("^%a+", position)
	if word == "null" then
		return nil, position + 4
	elseif word and WORDS[word] ~= nil then
		return WORDS[word], position + #word
	end

	Fail(position, "an unexpected character")
end

local function DecodeAll(text)
	local value, position = DecodeValue(text, 1, 0)
	position = SkipSpace(text, position)
	if position <= #text then
		Fail(position, "text after the end")
	end

	return value
end

function Json.Decode(text)
	if type(text) ~= "string" then
		return nil, "not text"
	end

	local decoded, result = pcall(DecodeAll, text)
	if decoded then
		return result
	end

	return nil, type(result) == "table" and result.problem or tostring(result)
end
