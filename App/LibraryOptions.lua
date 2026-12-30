local _, ns = ...

local Store, Library, Fields = ns.Store, ns.Library, ns.OptionFields

local LibraryOptions = {}
ns.LibraryOptions = LibraryOptions

local TEXTURE_HELP = [[
1. Make a folder inside the game's AddOns folder, for example:
|cffffcc00_forever_\Interface\AddOns\MyTextures|r
2. Put a TGA or BLP file in it. Its width and height should each be 32, 64, 128, 256, 512 or 1024.
3. Restart the game. It only finds new files when it starts, so /reload is not enough.
4. Enter the path from Interface onwards, for example:
|cffffcc00Interface\AddOns\MyTextures\wood.tga|r

Do not use the BoboFrames folder, because an update can replace it.
]]

local BORDER_HELP = [[
A border file is a row of eight equal squares, for example 256 wide and 32 high. From left to right: left edge, right edge, top edge, bottom edge, then the top left, top right, bottom left and bottom right corners. The top and bottom edges are stored on their side.
]]

local FORMULA_HELP = [[
A formula works out a width or height from the frame the panel is attached to.

Values: |cffffcc00targetWidth|r and |cffffcc00targetHeight|r
Signs: |cffffcc00+ - * / ( )|r
Functions: |cffffcc00min(a, b)|r, |cffffcc00max(a, b)|r and |cffffcc00round(a)|r

Examples:
|cffffcc00targetWidth / 2 + 10|r
|cffffcc00max(targetHeight, 120)|r
]]

local KINDS = {
	{
		key = "background",
		title = "Backgrounds",
		single = "background",
		valueName = "Path",
		help = TEXTURE_HELP,
		previewWidth = 64,
		previewHeight = 64,
	},
	{
		key = "border",
		title = "Borders",
		single = "border",
		valueName = "Path",
		help = TEXTURE_HELP .. "\n" .. BORDER_HELP,
		previewWidth = 256,
		previewHeight = 32,
	},
	{
		key = "color",
		title = "Colors",
		single = "color",
		valueName = "Color",
		help = "Colors you use often. They appear in the color list of every panel and theme.",
		isColor = true,
	},
	{
		key = "formula",
		title = "Size formulas",
		single = "size formula",
		valueName = "Formula",
		help = FORMULA_HELP,
	},
}

local WHITE = { r = 1, g = 1, b = 1, a = 1 }

local drafts = {}

local function ColorValue(args, getValue, setValue)
	args.value = Fields.Color("Color", 2, function()
		return getValue() or WHITE
	end, setValue)
	args.value.desc = "Choose the color and its opacity, or type their values."
end

local function AddPreview(args, kind, order, getValue)
	if not kind.previewWidth then
		return
	end

	args.preview = {
		type = "description",
		name = "",
		order = order,
		hidden = function()
			return getValue() == nil
		end,
		image = getValue,
		imageWidth = kind.previewWidth,
		imageHeight = kind.previewHeight,
	}
end

local function BuildDraft(kind)
	drafts[kind.key] = drafts[kind.key] or {}
	local draft = drafts[kind.key]

	local args = {
		name = {
			type = "input",
			name = "Name",
			order = 1,
			get = function()
				return draft.name
			end,
			validate = function(_, text)
				return Store.FindLibraryNameProblem(kind.key, strtrim(text)) or true
			end,
			set = function(_, text)
				draft.name = strtrim(text)
			end,
		},
		value = {
			type = "input",
			name = kind.valueName,
			order = 2,
			width = "double",
			get = function()
				return draft.value and tostring(draft.value)
			end,
			validate = function(_, text)
				return Library.FindValueProblem(kind.key, Library.Clean(kind.key, text)) or true
			end,
			set = function(_, text)
				draft.value = Library.Clean(kind.key, text)
			end,
		},
		add = {
			type = "execute",
			name = "Add",
			order = 4,
			disabled = function()
				return not draft.name or not (draft.value or kind.isColor)
			end,
			func = function()
				local id = Library.Add(kind.key, draft.name, draft.value or CopyTable(WHITE))
				drafts[kind.key] = nil
				ns.Editor.SelectLibrary(kind.key, id)
			end,
		},
	}
	AddPreview(args, kind, 3, function()
		return draft.value
	end)
	if kind.isColor then
		ColorValue(args, function()
			return draft.value
		end, function(color)
			draft.value = color
		end)
	end

	return { type = "group", name = "Add a " .. kind.single, order = 1, inline = true, args = args }
end

local function BuildEntry(kind, id, order)
	local name = Library.GetName(kind.key, id)
	local function GetValue()
		return Library.Get(kind.key, id)
	end

	local args = {
		name = {
			type = "input",
			name = "Name",
			order = 1,
			get = function()
				return name
			end,
			validate = function(_, text)
				text = strtrim(text)
				return text == name or Store.FindLibraryNameProblem(kind.key, text) or true
			end,
			set = function(_, text)
				text = strtrim(text)
				if text ~= name then
					Library.Rename(kind.key, id, text)
					ns.Editor.SelectLibrary(kind.key, id)
				end
			end,
		},
		value = {
			type = "input",
			name = kind.valueName,
			order = 2,
			width = "double",
			get = function()
				return tostring(GetValue())
			end,
			validate = function(_, text)
				return Library.FindValueProblem(kind.key, Library.Clean(kind.key, text), id) or true
			end,
			set = function(_, text)
				Library.Change(kind.key, id, Library.Clean(kind.key, text))
			end,
		},
		export = ns.TransferOptions.BuildExportButton(kind.key, id, 3.5),
		delete = {
			type = "execute",
			name = "Delete",
			order = 4,
			confirm = true,
			confirmText = ('Delete "%s" from the library? Panels and themes that use it keep it.'):format(name),
			func = function()
				Library.Remove(kind.key, id)
				ns.Editor.SelectLibrary(kind.key)
			end,
		},
	}
	AddPreview(args, kind, 3, GetValue)
	if kind.isColor then
		ColorValue(args, GetValue, function(color)
			Library.Change(kind.key, id, color)
		end)
	end

	return { type = "group", name = name, order = order, args = args }
end

local function BuildKind(kind, order)
	local args = {
		draft = BuildDraft(kind),
		help = {
			type = "description",
			name = strtrim(kind.help),
			order = 2,
			dialogControl = ns.HelpBox.TYPE,
		},
	}
	for index, id in ipairs(Library.List(kind.key)) do
		args[LibraryOptions.GetKey(id)] = BuildEntry(kind, id, 10 + index)
	end

	return { type = "group", name = kind.title, order = order, args = args }
end

function LibraryOptions.Build()
	local args = {
		intro = {
			type = "description",
			name = "Add your own textures, colors and size formulas here. "
				.. "They then appear in the lists of every panel and theme, in all profiles.",
			order = 1,
		},
	}
	for index, kind in ipairs(KINDS) do
		args[kind.key] = BuildKind(kind, 10 + index)
	end

	return { type = "group", name = "Library", order = 3, args = args }
end

function LibraryOptions.GetKey(id)
	return "entry:" .. id
end
