local _, ns = ...

local Fields = {}
ns.OptionFields = Fields

local INHERITED, CUSTOM = "inherited", "custom"
local WIDE, COMPACT = 1.5, 0.75
local EDIT_ICON = "|TInterface\\Buttons\\UI-GuildButton-PublicNote-Up:16|t"
local NO_THEME = ""
local SOURCE_ORDER = { INHERITED, CUSTOM }

local removedSections = {}
local customSections = {}
local colorModes = {}

local function NestChanges(section, key, value)
	if section then
		return { [section] = { [key] = value } }
	end

	return { [key] = value }
end

local function Field(source, section, key, option)
	option.get = option.get or function()
		local definition = source.Get()
		local values = section and definition[section] or definition
		return values[key]
	end
	option.set = option.set or function(_, value)
		source.Change(NestChanges(section, key, value))
	end

	return option
end

local function Range(source, section, key, name, order, minimum, maximum, softMinimum, softMaximum)
	return Field(source, section, key, {
		type = "range",
		name = name,
		order = order,
		min = minimum,
		max = maximum,
		softMin = softMinimum,
		softMax = softMaximum,
		step = 1,
	})
end

local function Select(source, section, key, name, order, values, sorting)
	return Field(source, section, key, {
		type = "select",
		name = name,
		order = order,
		values = values,
		sorting = sorting,
	})
end

local function Break(order)
	return { type = "description", name = "", order = order }
end

local function Color(name, order, getColor, setColor)
	return {
		type = "color",
		name = name,
		order = order,
		hasAlpha = true,
		dialogControl = ns.ColorSwatch.TYPE,
		get = function()
			local color = getColor()
			return color.r, color.g, color.b, color.a
		end,
		set = function(_, r, g, b, a)
			setColor({ r = r, g = g, b = b, a = a })
		end,
	}
end

local function Remember(memory, source, section, value)
	memory[source.key] = memory[source.key] or {}
	memory[source.key][section] = value
end

local function Recall(memory, source, section)
	return memory[source.key] and memory[source.key][section]
end

local function IsInherited(source, section)
	return source.SetSection ~= nil and source.GetOwn()[section] == nil
end

local function SourceChoice(source, section)
	return {
		type = "select",
		name = "Use",
		desc = "Follow the theme, or give this panel its own settings.",
		order = 0,
		values = function()
			return { [INHERITED] = source.GetInheritedName(), [CUSTOM] = "Custom" }
		end,
		sorting = SOURCE_ORDER,
		get = function()
			return IsInherited(source, section) and INHERITED or CUSTOM
		end,
		set = function(_, choice)
			if choice == INHERITED then
				Remember(customSections, source, section, source.GetOwn()[section])
				source.SetSection(section, nil)
			elseif IsInherited(source, section) then
				local value = Recall(customSections, source, section)
				if value == nil then
					value = source.Get()[section]
				end
				source.SetSection(section, value)
			end
		end,
	}
end

local function TextureSelect(source, section, order)
	local function GetCurrent()
		return source.Get()[section].texture
	end

	local option = Select(source, section, "texture", "Texture", order, function()
		return ns.Library.GetChoices(section, GetCurrent())
	end, function()
		return ns.Library.GetChoiceOrder(section, GetCurrent())
	end)
	option.width = WIDE

	return option
end

local function AddToLibrary(kind, order)
	return {
		type = "execute",
		name = "Add to library",
		desc = "Open the library, where you can add your own to this list.",
		order = order,
		width = COMPACT,
		func = function()
			ns.Editor.SelectLibrary(kind)
		end,
	}
end

local function SectionToggle(source, section, name)
	return {
		type = "toggle",
		name = name,
		order = 1,
		get = function()
			return source.Get()[section] ~= false
		end,
		set = function(_, enabled)
			if enabled then
				source.Change({ [section] = Recall(removedSections, source, section) or {} })
			else
				Remember(removedSections, source, section, source.GetOwn()[section])
				source.Change({ [section] = false })
			end
		end,
	}
end

local function Combine(own, base)
	if not own then
		return base
	end

	return function()
		return base() or own()
	end
end

local function ApplyToAll(args, field, check, skippedType)
	for _, option in pairs(args) do
		if option.type ~= skippedType then
			option[field] = Combine(option[field], check)
		end
	end
end

local function Group(name, order, args)
	return { type = "group", name = name, order = order, inline = true, args = args }
end

local function AddColor(args, source, section, order)
	local function GetColor()
		return source.Get()[section].color
	end
	local function GetChoice()
		if Recall(colorModes, source, section) == CUSTOM then
			return CUSTOM
		end
		return ns.Library.FindColorKey(GetColor()) or CUSTOM
	end
	local function GetOwnName()
		return ns.Library.GetOwnColorName(GetChoice())
	end

	args.color = {
		type = "select",
		name = "Color",
		order = order,
		width = WIDE,
		values = function()
			local choices = ns.Library.GetColorChoices()
			choices[CUSTOM] = "Custom"
			return choices
		end,
		sorting = function()
			local sorted = { CUSTOM }
			for _, key in ipairs(ns.Library.GetColorOrder()) do
				sorted[#sorted + 1] = key
			end
			return sorted
		end,
		get = GetChoice,
		set = function(_, choice)
			if choice == CUSTOM then
				Remember(colorModes, source, section, CUSTOM)
			else
				Remember(colorModes, source, section, nil)
				source.Change({ [section] = { color = ns.Library.GetColor(choice) } })
			end
		end,
	}

	args.customColor = Color("Pick", order + 1, GetColor, function(color)
		source.Change({ [section] = { color = color } })
	end)
	args.customColor.desc = "Choose the color and its opacity, or type their values."
	args.customColor.width = 0.5
	args.customColor.hidden = function()
		return GetChoice() ~= CUSTOM
	end

	args.editColor = {
		type = "execute",
		name = EDIT_ICON,
		desc = "Edit this color in the library. The change reaches everything that uses it.",
		order = order + 1,
		width = 0.3,
		hidden = function()
			return GetOwnName() == nil
		end,
		func = function()
			ns.Editor.SelectLibrary("color", GetOwnName())
		end,
	}

	args.addColor = AddToLibrary("color", order + 2)
	args.colorBreak = Break(order + 3)
end

local function BuildSection(source, section, name, order, args)
	local function IsHidden()
		return source.Get()[section] == false
	end
	local function IsLocked()
		return source.readOnly or IsInherited(source, section)
	end

	ApplyToAll(args, "hidden", IsHidden)
	args.enabled = SectionToggle(source, section, "Show " .. name:lower())
	args.enabledBreak = Break(2)
	ApplyToAll(args, "disabled", IsLocked, "execute")

	if source.SetSection then
		args.source = SourceChoice(source, section)
	end

	return Group(name, order, args)
end

local function HideForSolid(source, option)
	option.hidden = function()
		return source.Get().background.fill == "color"
	end

	return option
end

function Fields.BuildBackground(source)
	local args = {
		fill = Field(source, "background", "fill", {
			type = "select",
			name = "Fill",
			order = 10,
			values = { texture = "Texture", color = "Solid color" },
			sorting = { "texture", "color" },
		}),
		fillBreak = Break(11),
		texture = HideForSolid(source, TextureSelect(source, "background", 12)),
		addTexture = HideForSolid(source, AddToLibrary("background", 13)),
		tile = HideForSolid(source, Field(source, "background", "tile", {
			type = "toggle",
			name = "Repeat the texture",
			desc = "Repeat the texture at its own size instead of stretching it.",
			order = 14,
			width = "full",
		})),
		inset = Range(source, "background", "inset", "Inset", 30, 0, 10000, 0, 32),
	}
	AddColor(args, source, "background", 20)

	return BuildSection(source, "background", "Background", 30, args)
end

function Fields.BuildBorder(source)
	local args = {
		texture = TextureSelect(source, "border", 10),
		addTexture = AddToLibrary("border", 11),
		textureBreak = Break(12),
		size = Range(source, "border", "size", "Thickness", 30, 1, 10000, 1, 64),
	}
	AddColor(args, source, "border", 20)

	return BuildSection(source, "border", "Border", 40, args)
end

function Fields.GetThemeOrder(current)
	local Store = ns.Store
	local order = { NO_THEME }
	for _, name in ipairs(Store.ListThemes()) do
		order[#order + 1] = name
	end
	for _, name in ipairs(Store.ListBuiltInThemes()) do
		order[#order + 1] = name
	end
	if current and current ~= NO_THEME and not Store.IsTheme(current) then
		order[#order + 1] = current
	end

	return order
end

function Fields.GetThemeValues(current)
	local Store = ns.Store
	local values = {}
	for _, name in ipairs(Fields.GetThemeOrder(current)) do
		if not Store.IsTheme(name) then
			values[name] = name .. " (missing)"
		else
			values[name] = name
		end
	end
	values[NO_THEME] = "None"

	return values
end

Fields.Field = Field
Fields.Range = Range
Fields.Select = Select
Fields.Color = Color
Fields.Break = Break
Fields.WIDE = WIDE
Fields.COMPACT = COMPACT
