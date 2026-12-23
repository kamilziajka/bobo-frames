local _, ns = ...

local Store = ns.Store

local Library = {}
ns.Library = Library

local FORMULA, COLOR = "formula", "color"
local OWN_PREFIX, GAME_PREFIX = "own:", "game:"
local COLOR_TOLERANCE = 0.002

Library.LOCK_ICON = "Interface\\PetBattles\\PetBattle-LockIcon"

local BUILT_IN = {
	background = {
		["Interface\\Buttons\\WHITE8X8"] = "Plain",
		["Interface\\Tooltips\\UI-Tooltip-Background"] = "Tooltip",
		["Interface\\DialogFrame\\UI-DialogBox-Background"] = "Dialog",
		["Interface\\DialogFrame\\UI-DialogBox-Background-Dark"] = "Dialog, dark",
		["Interface\\FrameGeneral\\UI-Background-Marble"] = "Marble",
		["Interface\\FrameGeneral\\UI-Background-Rock"] = "Rock",
	},
	border = {
		["Interface\\Buttons\\WHITE8X8"] = "Plain",
		["Interface\\Tooltips\\UI-Tooltip-Border"] = "Tooltip",
		["Interface\\DialogFrame\\UI-DialogBox-Border"] = "Dialog",
		["Interface\\DialogFrame\\UI-DialogBox-Gold-Border"] = "Dialog, gold",
		["Interface\\Glues\\Common\\TextPanel-Border"] = "Text panel",
		["atlas:UI-HUD-ActionBar-Frame"] = "Action bar",
	},
	formula = {
		["targetWidth / 2"] = "Half of the width",
		["targetHeight / 2"] = "Half of the height",
		["targetWidth"] = "The width",
		["targetHeight"] = "The height",
	},
}

local BUILT_IN_COLORS = {
	{ name = "White", color = { r = 1, g = 1, b = 1, a = 1 } },
	{ name = "Black", color = { r = 0, g = 0, b = 0, a = 1 } },
	{ name = "Gold", color = { r = 1, g = 0.82, b = 0, a = 1 } },
	{ name = "Tooltip blue", color = { r = 0.09, g = 0.09, b = 0.19, a = 1 } },
	{ name = "Shadow", color = { r = 0, g = 0, b = 0, a = 0.6 } },
}

local function GetSharedTextures(kind)
	local shared = LibStub("LibSharedMedia-3.0", true)
	return shared and shared:HashTable(kind) or {}
end

local function AddSharedTextures(names, kind)
	local known = {}
	for path in pairs(names) do
		known[tostring(path):lower()] = true
	end

	for name, path in pairs(GetSharedTextures(kind)) do
		local key = tostring(path):lower()
		if key ~= "" and not known[key] then
			known[key] = true
			names[path] = name
		end
	end
end

local function DescribeUnknown(value)
	local name = tostring(value):match("([^\\]+)$") or tostring(value)
	return name .. " (not in the library)"
end

local function GetOwnId(key)
	if type(key) == "string" and key:find(OWN_PREFIX, 1, true) == 1 then
		return key:sub(#OWN_PREFIX + 1)
	end
end

function Library.List(kind)
	local entries = Store.GetLibrary(kind)
	local ids = {}
	for id in pairs(entries) do
		ids[#ids + 1] = id
	end
	table.sort(ids, function(first, second)
		return entries[first].name < entries[second].name
	end)

	return ids
end

function Library.Get(kind, id)
	local entry = Store.GetLibrary(kind)[id]
	return entry and entry.value
end

function Library.GetName(kind, id)
	return Store.GetLibrary(kind)[id].name
end

function Library.GetChoiceKey(kind, current, link)
	if link and Store.GetLibrary(kind)[link] then
		return OWN_PREFIX .. link
	end

	return current
end

function Library.ResolveChoice(kind, key)
	local id = GetOwnId(key)
	if id then
		return Library.Get(kind, id), id
	end

	return key
end

local function CollectChoices(kind, current, link)
	local names = CopyTable(BUILT_IN[kind])
	if kind ~= FORMULA then
		AddSharedTextures(names, kind)
	end
	for id, entry in pairs(Store.GetLibrary(kind)) do
		names[OWN_PREFIX .. id] = entry.name
	end
	local key = Library.GetChoiceKey(kind, current, link)
	names[key] = names[key] or DescribeUnknown(current)

	return names
end

function Library.IsSameColor(first, second)
	if type(first) ~= "table" or type(second) ~= "table" then
		return false
	end

	for _, channel in ipairs({ "r", "g", "b", "a" }) do
		if math.abs((first[channel] or 1) - (second[channel] or 1)) > COLOR_TOLERANCE then
			return false
		end
	end

	return true
end

function Library.Clean(kind, text)
	text = strtrim(text)
	if kind == FORMULA then
		return text
	end

	text = text:gsub('"', ""):gsub("/", "\\")
	local start = text:lower():find("interface\\", 1, true)

	return tonumber(text) or (start and text:sub(start)) or text
end

local function IsSameValue(kind, first, second)
	if kind == COLOR then
		return Library.IsSameColor(first, second)
	end

	return first == second
end

function Library.FindValueProblem(kind, value, ownId)
	if value == "" then
		return kind == FORMULA and "Enter a formula." or "Enter a path."
	end

	if kind == FORMULA then
		local problem = BoboFrames:FindFormulaProblem(value)
		if problem then
			return "This " .. problem .. "."
		end
	elseif kind ~= COLOR and type(value) == "string" and not value:lower():find("^interface\\.+") then
		return "The path has to start with Interface\\"
	end

	for id, entry in pairs(Store.GetLibrary(kind)) do
		if IsSameValue(kind, entry.value, value) and id ~= ownId then
			return ('This is already in the library as "%s".'):format(entry.name)
		end
	end
end

function Library.Add(kind, name, value)
	return Store.AddLibraryEntry(kind, name, value)
end

function Library.Rename(kind, id, newName)
	Store.GetLibrary(kind)[id].name = newName
end

function Library.Change(kind, id, value)
	Store.ChangeLibraryEntry(kind, id, value)
end

function Library.Remove(kind, id)
	Store.RemoveLibraryEntry(kind, id)
end

function Library.GetChoices(kind, current, link)
	return CollectChoices(kind, current, link)
end

function Library.GetChoiceOrder(kind, current, link)
	local names = CollectChoices(kind, current, link)
	local order = {}
	for value in pairs(names) do
		order[#order + 1] = value
	end

	table.sort(order, function(first, second)
		if names[first] == names[second] then
			return tostring(first) < tostring(second)
		end
		return names[first] < names[second]
	end)

	return order
end

local function Swatch(color)
	local function Byte(channel)
		return math.floor(color[channel] * 255 + 0.5)
	end

	return ("|TInterface\\Buttons\\WHITE8X8:12:12:0:0:8:8:0:8:0:8:%d:%d:%d|t"):format(Byte("r"), Byte("g"), Byte("b"))
end

function Library.GetColorChoices()
	local choices = {}
	for _, entry in ipairs(BUILT_IN_COLORS) do
		choices[GAME_PREFIX .. entry.name] = Swatch(entry.color) .. " " .. entry.name
	end
	for id, entry in pairs(Store.GetLibrary(COLOR)) do
		choices[OWN_PREFIX .. id] = Swatch(entry.value) .. " " .. entry.name
	end

	return choices
end

function Library.GetColorOrder()
	local order = {}
	for _, entry in ipairs(BUILT_IN_COLORS) do
		order[#order + 1] = GAME_PREFIX .. entry.name
	end
	for _, id in ipairs(Library.List(COLOR)) do
		order[#order + 1] = OWN_PREFIX .. id
	end

	return order
end

function Library.GetColor(key)
	local id = GetOwnId(key)
	if id then
		return CopyTable(Library.Get(COLOR, id)), id
	end

	local name = key:sub(#GAME_PREFIX + 1)
	for _, entry in ipairs(BUILT_IN_COLORS) do
		if entry.name == name then
			return CopyTable(entry.color)
		end
	end
end

function Library.GetOwnColorId(key)
	return GetOwnId(key)
end

function Library.FindBuiltInColorKey(color)
	for _, entry in ipairs(BUILT_IN_COLORS) do
		if Library.IsSameColor(entry.color, color) then
			return GAME_PREFIX .. entry.name
		end
	end
end

local function ListEntries(kind)
	local entries = {}
	if Store.IsOpen() then
		for _, entry in pairs(Store.GetLibrary(kind)) do
			entries[#entries + 1] = { name = entry.name, value = entry.value, source = "own" }
		end
	end

	if kind == COLOR then
		for _, entry in ipairs(BUILT_IN_COLORS) do
			entries[#entries + 1] = { name = entry.name, value = entry.color, source = "built-in" }
		end
	else
		for value, name in pairs(BUILT_IN[kind]) do
			entries[#entries + 1] = { name = name, value = value, source = "built-in" }
		end
	end

	if kind ~= FORMULA and kind ~= COLOR then
		for name, value in pairs(GetSharedTextures(kind)) do
			entries[#entries + 1] = { name = name, value = value, source = "shared" }
		end
	end

	return entries
end

ns.SetLibrarySource(ListEntries)
