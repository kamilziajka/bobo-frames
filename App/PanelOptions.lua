local _, ns = ...

local Store, Fields = ns.Store, ns.OptionFields
local Field, Range, Select = Fields.Field, Fields.Range, Fields.Select

local PanelOptions = {}
ns.PanelOptions = PanelOptions

local KEY = "panel:"
local NO_THEME = ""

local POINTS = {
	TOPLEFT = "Top left",
	TOP = "Top",
	TOPRIGHT = "Top right",
	LEFT = "Left",
	CENTER = "Center",
	RIGHT = "Right",
	BOTTOMLEFT = "Bottom left",
	BOTTOM = "Bottom",
	BOTTOMRIGHT = "Bottom right",
}
local POINT_ORDER = { "TOPLEFT", "TOP", "TOPRIGHT", "LEFT", "CENTER", "RIGHT", "BOTTOMLEFT", "BOTTOM", "BOTTOMRIGHT" }

local STRATA = {
	BACKGROUND = "Background",
	LOW = "Low",
	MEDIUM = "Medium",
	HIGH = "High",
	DIALOG = "Dialog",
	FULLSCREEN = "Fullscreen",
	FULLSCREEN_DIALOG = "Fullscreen dialog",
	TOOLTIP = "Tooltip",
}
local STRATA_ORDER = { "BACKGROUND", "LOW", "MEDIUM", "HIGH", "DIALOG", "FULLSCREEN", "FULLSCREEN_DIALOG", "TOOLTIP" }

local function CreateSource(id)
	return {
		key = KEY .. id,
		Get = function()
			return Store.GetFullDefinition(id)
		end,
		GetOwn = function()
			return Store.GetDefinition(id)
		end,
		GetInheritedName = function()
			local theme = Store.GetDefinition(id).theme
			return theme and "Theme" or "Default look"
		end,
		GetLink = function(key)
			return Store.GetPanelLink(id, key)
		end,
		SetSection = function(section, value, links)
			Store.SetPanelSection(id, section, value, links)
		end,
		Change = function(changes, links)
			local problem = Store.ChangePanel(id, changes, links)
			if problem then
				ns:Print(problem .. ".")
			end
		end,
	}
end

local function IsDetached(id)
	return function()
		return not Store.IsAttached(id)
	end
end

local function Extra(source, dimension, name, order)
	local option = Range(source, nil, "extra" .. name, "Extra " .. dimension, order, -10000, 10000, -100, 100)
	option.desc = "Added to the size of the frame, half on each side. Use a negative number for a smaller panel."
	option.hidden = function()
		return source.Get()[dimension .. "Source"] ~= "target"
	end

	return option
end

local function BuildAttachment(id, source)
	local hidden = IsDetached(id)

	return {
		type = "group",
		name = "Attach to a frame",
		order = 15,
		inline = true,
		args = {
			status = {
				type = "description",
				order = 1,
				name = function()
					if not Store.IsAttached(id) then
						return "Not attached. The panel is placed on the screen."
					end

					local target = source.Get().anchor.target
					if Store.IsWaiting(id) then
						return ("|cffffcc00Waiting for %s. The panel appears once that frame exists.|r"):format(target)
					end

					return ("Attached to |cff66ccff%s|r."):format(target)
				end,
			},
			pick = {
				type = "execute",
				name = "Choose a frame",
				desc = "Point at a frame on the screen and click it.",
				order = 2,
				func = function()
					ns.Editor.PickTarget(id)
				end,
			},
			detach = {
				type = "execute",
				name = "Detach",
				desc = "Keep the panel where it is, without the frame.",
				order = 3,
				hidden = hidden,
				func = function()
					local problem = Store.DetachPanel(id)
					if problem then
						ns:Print(problem .. ".")
					end
				end,
			},
			hideWithTarget = Field(source, "anchor", "hideWithTarget", {
				type = "toggle",
				name = "Hide with it",
				desc = "The panel hides, fades and scales together with the frame.",
				order = 5,
				hidden = hidden,
			}),
			target = Field(source, "anchor", "target", {
				type = "input",
				name = "Frame name",
				desc = "The name of the frame, if you would rather type it.",
				order = 10,
				width = "double",
				hidden = hidden,
			}),
		},
	}
end

local function SizeSource(id, source, dimension, name, order)
	local field = dimension .. "Source"

	return Field(source, nil, field, {
		type = "select",
		name = name,
		desc = "Where the size comes from.",
		order = order,
		values = function()
			return {
				target = Store.IsAttached(id) and "Attached frame" or "Screen",
				formula = "Formula",
				value = "Custom",
			}
		end,
		sorting = { "target", "formula", "value" },
		set = function(_, choice)
			local changes = { [field] = choice }
			if choice == "value" then
				changes[dimension] = Store.GetCurrentSize(id, dimension)
			end
			source.Change(changes)
		end,
	})
end

local function HideUnlessSource(source, dimension, kind, option)
	option.hidden = function()
		return source.Get()[dimension .. "Source"] ~= kind
	end

	return option
end

local function SizeValue(source, dimension, order)
	return HideUnlessSource(
		source,
		dimension,
		"value",
		Range(source, nil, dimension, "Custom " .. dimension, order, 1, 10000, 1, 1200)
	)
end

local function SizeFormula(source, dimension, order)
	local field = dimension .. "Formula"

	local formula = HideUnlessSource(
		source,
		dimension,
		"formula",
		Fields.LibrarySelect(source, nil, field, "formula", "Formula", order)
	)
	formula.width = 1.1

	return formula
end

local function AddFormula(source, dimension, order)
	return HideUnlessSource(source, dimension, "formula", {
		type = "execute",
		name = "Add to library",
		desc = "Open the library, where you can add formulas to this list.",
		order = order,
		width = Fields.COMPACT,
		func = function()
			ns.Editor.SelectLibrary("formula")
		end,
	})
end

local function BuildSize(id, source)
	return {
		type = "group",
		name = "Size",
		order = 20,
		inline = true,
		args = {
			widthSource = SizeSource(id, source, "width", "Width", 1),
			width = SizeValue(source, "width", 2),
			widthFormula = SizeFormula(source, "width", 3),
			addWidthFormula = AddFormula(source, "width", 4),
			extraWidth = Extra(source, "width", "Width", 5),
			widthBreak = Fields.Break(6),
			heightSource = SizeSource(id, source, "height", "Height", 11),
			height = SizeValue(source, "height", 12),
			heightFormula = SizeFormula(source, "height", 13),
			addHeightFormula = AddFormula(source, "height", 14),
			extraHeight = Extra(source, "height", "Height", 15),
		},
	}
end

local function BuildPosition(source)
	local function IsFullyMatched()
		local definition = source.Get()
		return definition.widthSource == "target" and definition.heightSource == "target"
	end

	local args = {
		x = Range(source, "anchor", "x", "Horizontal offset", 1, -10000, 10000, -1000, 1000),
		y = Range(source, "anchor", "y", "Vertical offset", 2, -10000, 10000, -1000, 1000),
		offsetBreak = Fields.Break(3),
		point = Select(source, "anchor", "point", "Panel point", 4, POINTS, POINT_ORDER),
		relativePoint = Field(source, "anchor", "relativePoint", {
			type = "select",
			name = "Target point",
			order = 5,
			values = POINTS,
			sorting = POINT_ORDER,
			get = function()
				local anchor = source.Get().anchor
				return anchor.relativePoint or anchor.point
			end,
		}),
	}
	args.point.disabled = IsFullyMatched
	args.relativePoint.disabled = IsFullyMatched

	return { type = "group", name = "Position", order = 22, inline = true, args = args }
end

local function BuildLayer(source)
	return {
		type = "group",
		name = "Stacking",
		order = 25,
		inline = true,
		args = {
			strata = Select(source, nil, "strata", "Layer", 1, STRATA, STRATA_ORDER),
			level = Range(source, nil, "level", "Order in layer", 2, 0, 10000, 0, 100),
		},
	}
end

local function BuildTheme(id)
	return {
		type = "select",
		name = "Theme",
		width = Fields.WIDE,
		desc = "The background and border follow the theme, unless they are set to custom below.",
		order = 1,
		values = function()
			return Fields.GetThemeValues(Store.GetDefinition(id).theme)
		end,
		sorting = function()
			return Fields.GetThemeOrder(Store.GetDefinition(id).theme)
		end,
		get = function()
			return Store.GetDefinition(id).theme or NO_THEME
		end,
		set = function(_, name)
			Store.SetPanelTheme(id, name ~= NO_THEME and name or nil)
		end,
	}
end

local function BuildSaveTheme(id)
	return {
		type = "execute",
		name = "Save as theme",
		desc = "Make a theme from this panel's look, to use on other panels.",
		order = 2,
		func = function()
			ns.Editor.SelectTheme(Store.SavePanelStyle(id))
		end,
	}
end

local function BuildPlacement(id, source)
	return {
		type = "group",
		name = "Placement",
		order = 10,
		args = {
			attachment = BuildAttachment(id, source),
			size = BuildSize(id, source),
			position = BuildPosition(source),
			layer = BuildLayer(source),
		},
	}
end

local function BuildLook(id, source)
	return {
		type = "group",
		name = "Look",
		order = 20,
		args = {
			theme = BuildTheme(id),
			saveTheme = BuildSaveTheme(id),
			background = Fields.BuildBackground(source),
			border = Fields.BuildBorder(source),
		},
	}
end

local function BuildPanel(id, order)
	local source = CreateSource(id)

	return {
		type = "group",
		name = id,
		order = order,
		childGroups = "tab",
		args = {
			name = {
				type = "input",
				name = "Name",
				order = 2,
				get = function()
					return id
				end,
				validate = function(_, value)
					value = strtrim(value)
					return value == id or Store.FindPanelNameProblem(value) or true
				end,
				set = function(_, value)
					value = strtrim(value)
					if value ~= id then
						Store.RenamePanel(id, value)
						ns.Editor.SelectPanel(value)
					end
				end,
			},
			shown = Field(source, nil, "shown", { type = "toggle", name = "Show panel", order = 3 }),
			locked = {
				type = "toggle",
				name = "Lock panel",
				desc = "Remove the blue overlay, so the panel shows its real colors and cannot be dragged.",
				order = 4,
				get = function()
					return Store.IsPanelLocked(id)
				end,
				set = function(_, locked)
					Store.SetPanelLocked(id, locked)
				end,
			},
			duplicate = {
				type = "execute",
				name = "Duplicate",
				order = 5,
				func = function()
					ns.Editor.SelectPanel(Store.DuplicatePanel(id))
				end,
			},
			export = ns.TransferOptions.BuildExportButton("panel", id, 5.5),
			delete = {
				type = "execute",
				name = "Delete",
				order = 6,
				confirm = true,
				confirmText = ('Delete the panel "%s"?'):format(id),
				func = function()
					Store.RemovePanel(id)
					ns.Editor.SelectPanel()
				end,
			},
			placement = BuildPlacement(id, source),
			look = BuildLook(id, source),
		},
	}
end

function PanelOptions.Build()
	local args = {
		intro = {
			type = "description",
			name = "Drag a panel on the screen to move it, or drag its bottom right corner to resize it. "
				.. "Click one to open its settings. Lock a panel to see it without the blue overlay.\n",
			order = 1,
		},
		new = {
			type = "input",
			name = "New panel",
			desc = "Type a name and press Enter.",
			order = 2,
			width = "double",
			get = function()
				return ""
			end,
			validate = function(_, value)
				return Store.FindPanelNameProblem(strtrim(value)) or true
			end,
			set = function(_, value)
				value = strtrim(value)
				Store.NewPanel(value)
				ns.Editor.SelectPanel(value)
			end,
		},
	}

	for index, id in ipairs(Store.ListPanels()) do
		args[PanelOptions.GetKey(id)] = BuildPanel(id, 10 + index)
	end

	return { type = "group", name = "Panels", order = 1, args = args }
end

function PanelOptions.GetKey(id)
	return KEY .. id
end
