local _, ns = ...

local Store, Library, Links, Migrations = ns.Store, ns.Library, ns.Links, ns.Migrations
local Json, Base64, ColorText = ns.Json, ns.Base64, ns.ColorText

local Transfer = {}
ns.Transfer = Transfer

local CONTAINER = 1
local PREFIX = "BF" .. CONTAINER .. ":"
local MAX_LENGTH = 500000
local MAX_ITEMS = 500
local MAX_NAME_TRIES = 99
local SCREEN = "UIParent"

local PANEL, THEME, LIBRARY = "panel", "theme", "library"
local KINDS = { "background", "border", "color", "formula" }
local SECTIONS = { "background", "border" }
local CHANNELS = { "r", "g", "b", "a" }

local TYPE_NAMES = {
	panel = "Panel",
	theme = "Theme",
	background = "Background texture",
	border = "Border texture",
	color = "Color",
	formula = "Formula",
}

local NOT_OURS = "This is not a Bobo Frames string."
local DAMAGED = "The string is damaged or incomplete. Copy it again."
local NEWER = "This string is from a newer version of Bobo Frames. Update the addon to import it."
local UNSUPPORTED = "This kind of item is not supported by this version of Bobo Frames."

Transfer.PANEL, Transfer.THEME, Transfer.LIBRARY = PANEL, THEME, LIBRARY
Transfer.KINDS = KINDS
Transfer.GROUPS = { PANEL, THEME, "background", "border", "color", "formula" }

local function CopyValue(value)
	return type(value) == "table" and CopyTable(value) or value
end

local function IsKind(kind)
	for _, known in ipairs(KINDS) do
		if known == kind then
			return true
		end
	end

	return false
end

local function GetGroup(item)
	return item.type == LIBRARY and item.kind or item.type
end

function Transfer.NewSelection()
	local selection = {}
	for _, group in ipairs(Transfer.GROUPS) do
		selection[group] = {}
	end

	return selection
end

local function AddLinked(selection, record)
	Links.Visit(record, function(kind, id)
		if Store.GetLibrary(kind)[id] then
			selection[kind][id] = true
		end
	end)
end

local function ListSelectedPanels(selection)
	local panels = {}
	for _, id in ipairs(Store.ListPanels()) do
		if selection.panel[id] then
			panels[#panels + 1] = id
		end
	end

	return panels
end

local function ListSelectedThemes(selection)
	local themes = {}
	for _, name in ipairs(Store.ListThemes()) do
		if selection.theme[name] then
			themes[#themes + 1] = name
		end
	end

	return themes
end

function Transfer.WithUsed(selection)
	local full = CopyTable(selection)
	for _, id in ipairs(ListSelectedPanels(selection)) do
		local record = Store.GetPanelRecord(id)
		if record.theme and Store.IsOwnTheme(record.theme) then
			full.theme[record.theme] = true
		end
		AddLinked(full, record)
	end
	for _, name in ipairs(ListSelectedThemes(full)) do
		AddLinked(full, Store.GetThemeRecord(name))
	end

	return full
end

local function SplitRecord(record)
	local links = record.links
	record.links = nil

	return record, links
end

local function BuildItems(selection)
	local items = {}
	for _, kind in ipairs(KINDS) do
		for _, id in ipairs(Library.List(kind)) do
			if selection[kind][id] then
				items[#items + 1] = {
					type = LIBRARY,
					kind = kind,
					id = id,
					name = Library.GetName(kind, id),
					value = CopyValue(Library.Get(kind, id)),
				}
			end
		end
	end
	for _, name in ipairs(ListSelectedThemes(selection)) do
		local value, links = SplitRecord(Store.GetThemeRecord(name))
		items[#items + 1] = { type = THEME, name = name, value = value, links = links }
	end
	for _, id in ipairs(ListSelectedPanels(selection)) do
		local value, links = SplitRecord(Store.GetPanelRecord(id))
		items[#items + 1] = { type = PANEL, name = id, value = value, links = links }
	end

	return items
end

function Transfer.ListExported(selection, includeUsed)
	return BuildItems(includeUsed and Transfer.WithUsed(selection) or selection)
end

function Transfer.Encode(items, data)
	return PREFIX .. Base64.Encode(Json.Encode({ data = data, addon = ns.version, items = items }))
end

function Transfer.Export(selection, includeUsed)
	local items = Transfer.ListExported(selection, includeUsed)
	if #items == 0 then
		return "", 0
	end

	return Transfer.Encode(items, Migrations.VERSION), #items
end

local function IsSameValue(kind, first, second)
	if kind == "color" then
		return Library.IsSameColor(first, second)
	end

	return first == second
end

local function FindLocalEntry(item)
	local entries = Store.GetLibrary(item.kind)
	local own = entries[item.id]
	if own and IsSameValue(item.kind, own.value, item.value) then
		return item.id
	end

	for _, id in ipairs(Library.List(item.kind)) do
		if IsSameValue(item.kind, entries[id].value, item.value) then
			return id
		end
	end
end

local function Exists(item, name)
	if item.type == PANEL then
		for _, id in ipairs(Store.ListPanels()) do
			if id == name then
				return true
			end
		end
		return false
	elseif item.type == THEME then
		return Store.IsTheme(name)
	end

	for _, entry in pairs(Store.GetLibrary(item.kind)) do
		if entry.name == name then
			return true
		end
	end

	return false
end

local function FindStoreNameProblem(item, name)
	if item.type == PANEL then
		return Store.FindPanelNameProblem(name)
	elseif item.type == THEME then
		return Store.FindThemeNameProblem(name)
	end

	return Store.FindLibraryNameProblem(item.kind, name)
end

function Transfer.GetFinalName(item)
	return item.replace and item.name or item.newName
end

local function IsUsedInSession(session, item, name)
	for _, other in ipairs(session.items) do
		local sameGroup = other ~= item and other.selected and GetGroup(other) == GetGroup(item)
		if sameGroup and Transfer.GetFinalName(other) == name then
			return true
		end
	end

	return false
end

function Transfer.CanReplace(item)
	if item.type == PANEL then
		return Exists(item, item.name)
	end

	return item.type == THEME and Store.IsOwnTheme(item.name)
end

function Transfer.FindNameProblem(session, item, name)
	name = strtrim(name)
	if IsUsedInSession(session, item, name) then
		return ('Another item in this import is already called "%s".'):format(name)
	end
	if item.replace and name == item.name and Transfer.CanReplace(item) then
		return nil
	end

	return FindStoreNameProblem(item, name)
end

local function FindFreeName(session, item)
	if not Transfer.FindNameProblem(session, item, item.name) then
		return item.name
	end

	for number = 2, MAX_NAME_TRIES do
		local name = item.name .. " " .. number
		if not Transfer.FindNameProblem(session, item, name) then
			return name
		end
	end

	return item.name
end

function Transfer.GetStatus(item)
	if item.problem then
		return "invalid"
	elseif item.type == LIBRARY and FindLocalEntry(item) then
		return "same"
	elseif Exists(item, item.name) then
		return "taken"
	end

	return "new"
end

function Transfer.CanSelect(item)
	local status = Transfer.GetStatus(item)
	return status ~= "invalid" and status ~= "same"
end

function Transfer.SetSelected(session, item, selected)
	selected = selected and Transfer.CanSelect(item) or false
	if selected and not item.selected then
		item.replace = false
		item.newName = FindFreeName(session, item)
	end
	item.selected = selected
end

function Transfer.SetReplace(session, item, replace)
	item.replace = replace and Transfer.CanReplace(item) or false
	if not item.replace and Transfer.FindNameProblem(session, item, item.newName) then
		item.newName = FindFreeName(session, item)
	end
end

function Transfer.ListSelected(session)
	local selected = {}
	for _, item in ipairs(session.items) do
		if item.selected then
			selected[#selected + 1] = item
		end
	end

	return selected
end

function Transfer.GetTypeName(item)
	return TYPE_NAMES[GetGroup(item)] or "Unknown"
end

local function FindLibraryValueProblem(kind, value)
	if kind == "formula" then
		return BoboFrames:FindFormulaProblem(value)
	elseif kind == "color" then
		if type(value) ~= "table" then
			return "must be a color"
		end
		for _, channel in ipairs(CHANNELS) do
			if value[channel] == nil then
				return "must have the channels r, g, b and a"
			end
		end
		return BoboFrames:FindThemeProblem({ background = { color = value } })
	end

	return BoboFrames:FindThemeProblem({ [kind] = { texture = value } })
end

local function FindItemProblem(item, data)
	if item.type ~= PANEL and item.type ~= THEME and item.type ~= LIBRARY then
		return UNSUPPORTED
	end
	if item.name == "" then
		return "It has no name."
	end

	local problem
	if item.type == LIBRARY then
		if not IsKind(item.kind) then
			return UNSUPPORTED
		end
		if type(item.id) ~= "string" or item.id == "" then
			return "It has no id."
		end
		problem = FindLibraryValueProblem(item.kind, item.value)
	elseif type(item.value) ~= "table" then
		problem = "it holds no settings"
	elseif item.type == PANEL then
		Migrations.ConvertPanel(item.value, data)
		problem = BoboFrames:FindDefinitionProblem(item.value)
	else
		problem = BoboFrames:FindThemeProblem(item.value)
	end

	return problem and ("It cannot be imported: %s."):format(problem)
end

local function ReadItem(raw, data)
	if type(raw) ~= "table" then
		return { name = "", selected = false, problem = UNSUPPORTED }
	end

	local item = {
		type = raw.type,
		kind = raw.kind,
		id = raw.id,
		name = type(raw.name) == "string" and strtrim(raw.name) or "",
		value = raw.value,
		links = type(raw.links) == "table" and raw.links or nil,
		selected = false,
		replace = false,
	}
	item.newName = item.name
	item.problem = FindItemProblem(item, data)

	return item
end

function Transfer.Decode(text)
	if type(text) ~= "string" then
		return nil, NOT_OURS
	end

	text = text:gsub("%s+", "")
	if text == "" then
		return nil, "Paste a string first."
	end
	if #text > MAX_LENGTH then
		return nil, "This string is too long."
	end

	local container, body = text:match("^BF(%d+):(.*)$")
	if not container then
		return nil, NOT_OURS
	end
	if tonumber(container) > CONTAINER then
		return nil, NEWER
	end

	local json = Base64.Decode(body)
	local root = json and Json.Decode(json)
	if type(root) ~= "table" or type(root.items) ~= "table" or type(root.data) ~= "number" then
		return nil, DAMAGED
	end
	if root.data > Migrations.VERSION then
		return nil, NEWER
	end
	if #root.items == 0 then
		return nil, "This string holds nothing to import."
	end
	if #root.items > MAX_ITEMS then
		return nil, ("This string holds more than %d items."):format(MAX_ITEMS)
	end

	local session = { data = root.data, addon = type(root.addon) == "string" and root.addon or nil, items = {} }
	for index = 1, #root.items do
		session.items[index] = ReadItem(root.items[index], root.data)
	end
	for _, item in ipairs(session.items) do
		Transfer.SetSelected(session, item, true)
	end

	return session
end

local function FindThemeItem(session, name)
	for _, item in ipairs(session.items) do
		if item.type == THEME and item.name == name and not item.problem then
			return item
		end
	end
end

local function PlanTheme(session, item)
	local theme = item.value.theme
	if not theme or Store.IsBuiltInTheme(theme) then
		return "keep"
	end

	local themeItem = FindThemeItem(session, theme)
	if themeItem and themeItem.selected and not themeItem.failed then
		return "rename", Transfer.GetFinalName(themeItem)
	elseif Store.IsTheme(theme) then
		return "own"
	elseif themeItem then
		return "bake", themeItem
	end

	return "drop"
end

function Transfer.GetNotes(session, item)
	local notes = {}
	if item.type ~= PANEL or item.problem then
		return notes
	end

	local theme = item.value.theme
	local plan, name = PlanTheme(session, item)
	if plan == "rename" and name ~= theme then
		notes[#notes + 1] = ('It will use the theme under its new name, "%s".'):format(name)
	elseif plan == "own" then
		notes[#notes + 1] = ('It will use the theme "%s" that you already have.'):format(theme)
	elseif plan == "bake" then
		notes[#notes + 1] = ('The theme "%s" is not ticked, so its look is copied into the panel.'):format(theme)
	elseif plan == "drop" then
		notes[#notes + 1] = (
			'The theme "%s" is not in this string and you do not have it. '
			.. "The panel gets the default look where it has no settings of its own."
		):format(theme)
	end

	return notes
end

local function BuildRecord(item)
	local record = CopyTable(item.value)
	record.links = item.links and CopyTable(item.links) or nil

	return record
end

local function Bake(record, themeItem)
	local theme = BuildRecord(themeItem)
	for _, section in ipairs(SECTIONS) do
		local links = Links.CollectSection(section, function(key)
			return Links.Find(record, theme, key)
		end)
		local own, inherited = record[section], theme[section]
		if own == nil then
			record[section] = CopyValue(inherited)
		elseif type(own) == "table" and type(inherited) == "table" then
			record[section] = BoboFrames:MergeDefinitions(inherited, own)
		end
		Links.SetSection(record, section, links)
	end
	record.theme = nil
end

local function ApplyTheme(session, item, record)
	local plan, target = PlanTheme(session, item)
	if plan == "rename" then
		record.theme = target
	elseif plan == "bake" then
		Bake(record, target)
	elseif plan == "drop" then
		record.theme = nil
	end
end

local function ListByType(session, kind)
	local items = {}
	for _, item in ipairs(session.items) do
		if item.type == kind and not item.problem then
			items[#items + 1] = item
		end
	end

	return items
end

function Transfer.Apply(session)
	local result = { imported = {}, failed = {} }
	local ids = Transfer.NewSelection()

	local function FindId(kind, id)
		return ids[kind][id]
	end

	local function Import(item, put)
		local name = strtrim(Transfer.GetFinalName(item))
		local problem = Transfer.FindNameProblem(session, item, name)
		if problem then
			item.failed = true
			result.failed[#result.failed + 1] = { item = item, problem = problem }
			return
		end

		local replaced = Exists(item, name)
		put(name)
		result.imported[#result.imported + 1] = { item = item, name = name, replaced = replaced }
	end

	for _, item in ipairs(ListByType(session, LIBRARY)) do
		local existing = FindLocalEntry(item)
		if existing then
			ids[item.kind][item.id] = existing
		elseif item.selected then
			Import(item, function(name)
				ids[item.kind][item.id] = Store.ImportLibraryEntry(item.kind, item.id, name, CopyValue(item.value))
			end)
		end
	end

	for _, item in ipairs(ListByType(session, THEME)) do
		if item.selected then
			Import(item, function(name)
				local record = BuildRecord(item)
				Links.Remap(record, FindId)
				Store.AddTheme(name, record)
			end)
		end
	end

	for _, item in ipairs(ListByType(session, PANEL)) do
		if item.selected then
			Import(item, function(name)
				local record = BuildRecord(item)
				ApplyTheme(session, item, record)
				Links.Remap(record, FindId)
				Store.ReplacePanel(name, record)
			end)
		end
	end

	ns.Log.Add(ns.name, ("import: %d items imported, %d failed"):format(#result.imported, #result.failed))

	return result
end

local function FormatColor(color)
	return "#" .. ColorText.FormatHex(color)
end

local function FillColor(color)
	return { r = color.r or 1, g = color.g or 1, b = color.b or 1, a = color.a or 1 }
end

local function DescribeSection(value, inherited, formatColor)
	if value == nil then
		return inherited
	elseif value == false then
		return "Off"
	end

	local parts = {}
	if value.fill then
		parts[#parts + 1] = value.fill == "color" and "Solid color" or "Texture"
	end
	if value.texture ~= nil then
		parts[#parts + 1] = tostring(value.texture)
	end
	if value.color then
		parts[#parts + 1] = formatColor(FillColor(value.color))
	end
	if value.inset then
		parts[#parts + 1] = "inset " .. value.inset
	end
	if value.size then
		parts[#parts + 1] = "thickness " .. value.size
	end
	if value.tile then
		parts[#parts + 1] = "repeated"
	end

	return #parts > 0 and table.concat(parts, ", ") or "Custom, with the default values"
end

local function DescribeSize(full, dimension, extra)
	local source = full[dimension .. "Source"]
	if source == "formula" then
		return full[dimension .. "Formula"]
	elseif source ~= "target" then
		return tostring(full[dimension])
	end

	local text = full.anchor.target == SCREEN and "Same as the screen" or "Same as the frame"
	return extra ~= 0 and ("%s, plus %s"):format(text, extra) or text
end

local function DescribePanel(rows, value, formatColor)
	local full = BoboFrames:FillDefaults(value)
	local anchor = full.anchor
	local inherited = value.theme and "From the theme" or "Default look"

	rows[#rows + 1] = { label = "Theme", text = value.theme or "None" }
	rows[#rows + 1] = { label = "Attached to", text = anchor.target == SCREEN and "The screen" or anchor.target }
	rows[#rows + 1] = { label = "Width", text = DescribeSize(full, "width", full.extraWidth) }
	rows[#rows + 1] = { label = "Height", text = DescribeSize(full, "height", full.extraHeight) }
	rows[#rows + 1] = { label = "Position", text = ("%s, %s, %s"):format(anchor.point, anchor.x, anchor.y) }
	rows[#rows + 1] = { label = "Layer", text = ("%s, %s"):format(full.strata, full.level) }
	if full.shown == false then
		rows[#rows + 1] = { label = "Shown", text = "No" }
	end
	rows[#rows + 1] = { label = "Background", text = DescribeSection(value.background, inherited, formatColor) }
	rows[#rows + 1] = { label = "Border", text = DescribeSection(value.border, inherited, formatColor) }
end

function Transfer.Describe(item, formatColor)
	formatColor = formatColor or FormatColor

	local rows = {}
	if item.problem then
		return rows
	end

	if item.type == PANEL then
		DescribePanel(rows, item.value, formatColor)
	elseif item.type == THEME then
		rows[#rows + 1] = { label = "Background", text = DescribeSection(item.value.background, "Default", formatColor) }
		rows[#rows + 1] = { label = "Border", text = DescribeSection(item.value.border, "Default", formatColor) }
	elseif item.kind == "color" then
		rows[#rows + 1] = { label = "Color", text = formatColor(item.value) }
	else
		rows[#rows + 1] = { label = item.kind == "formula" and "Formula" or "Path", text = tostring(item.value) }
	end

	return rows
end
