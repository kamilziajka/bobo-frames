local _, ns = ...

local ColorText = {}
ns.ColorText = ColorText

local function Trim(text)
	return (text:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function ToByte(value)
	return math.floor(value * 255 + 0.5)
end

function ColorText.FormatHex(color)
	return ("%02X%02X%02X%02X"):format(ToByte(color.r), ToByte(color.g), ToByte(color.b), ToByte(color.a))
end

function ColorText.ParseHex(text)
	local digits = Trim(text):gsub("^#", "")
	if not digits:find("^%x+$") or (#digits ~= 6 and #digits ~= 8) then
		return nil
	end
	if #digits == 6 then
		digits = digits .. "FF"
	end

	local function Read(start)
		return tonumber(digits:sub(start, start + 1), 16) / 255
	end

	return { r = Read(1), g = Read(3), b = Read(5), a = Read(7) }
end

function ColorText.FormatByte(value)
	return tostring(ToByte(value))
end

function ColorText.ParseByte(text)
	local number = tonumber(Trim(text))
	if not number or number < 0 or number > 255 then
		return nil
	end

	return math.floor(number + 0.5) / 255
end

function ColorText.FormatPercent(value)
	return (("%.1f"):format(value * 100):gsub("%.0$", ""))
end

function ColorText.ParsePercent(text)
	local number = tonumber((Trim(text):gsub("%s*%%$", "")))
	if not number or number < 0 or number > 100 then
		return nil
	end

	return number / 100
end
