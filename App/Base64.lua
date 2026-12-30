local _, ns = ...

local Base64 = {}
ns.Base64 = Base64

local ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local PAD = "="
local CHUNK = 3000

local letters, values = {}, {}
for index = 1, #ALPHABET do
	local letter = ALPHABET:sub(index, index)
	letters[index - 1] = letter
	values[letter:byte()] = index - 1
end

local function EncodeGroup(first, second, third)
	local number = first * 65536 + (second or 0) * 256 + (third or 0)
	local a = letters[math.floor(number / 262144)]
	local b = letters[math.floor(number / 4096) % 64]
	local c = second and letters[math.floor(number / 64) % 64] or PAD
	local d = third and letters[number % 64] or PAD

	return a .. b .. c .. d
end

function Base64.Encode(text)
	local parts, groups = {}, {}
	for position = 1, #text, 3 do
		groups[#groups + 1] = EncodeGroup(text:byte(position, position + 2))
		if #groups == CHUNK then
			parts[#parts + 1] = table.concat(groups)
			groups = {}
		end
	end
	parts[#parts + 1] = table.concat(groups)

	return table.concat(parts)
end

local function DecodeGroup(a, b, c, d)
	local number = a * 262144 + b * 4096 + (c or 0) * 64 + (d or 0)
	local first = string.char(math.floor(number / 65536))
	if not c then
		return first
	end

	local second = string.char(math.floor(number / 256) % 256)
	if not d then
		return first .. second
	end

	return first .. second .. string.char(number % 256)
end

function Base64.Decode(text)
	if type(text) ~= "string" then
		return nil
	end

	text = text:gsub("%s+", ""):gsub("=+$", "")
	if #text % 4 == 1 then
		return nil
	end

	local parts, groups = {}, {}
	for position = 1, #text, 4 do
		local a, b, c, d = text:byte(position, position + 3)
		local first, second, third, fourth = values[a], values[b], c and values[c], d and values[d]
		if not first or not second or (c and not third) or (d and not fourth) then
			return nil
		end

		groups[#groups + 1] = DecodeGroup(first, second, third, fourth)
		if #groups == CHUNK then
			parts[#parts + 1] = table.concat(groups)
			groups = {}
		end
	end
	parts[#parts + 1] = table.concat(groups)

	return table.concat(parts)
end
