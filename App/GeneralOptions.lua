local _, ns = ...

local Store, Fields = ns.Store, ns.OptionFields

local GeneralOptions = {}
ns.GeneralOptions = GeneralOptions

local function BuildNewPanels()
	return {
		type = "group",
		name = "New panels",
		order = 10,
		inline = true,
		args = {
			theme = {
				type = "select",
				name = "Theme for new panels",
				order = 1,
				width = "double",
				values = function()
					return Fields.GetThemeValues(Store.GetNewPanelThemeSetting())
				end,
				sorting = function()
					return Fields.GetThemeOrder(Store.GetNewPanelThemeSetting())
				end,
				get = function()
					return Store.GetNewPanelThemeSetting()
				end,
				set = function(_, name)
					Store.SetNewPanelTheme(name)
				end,
			},
			help = {
				type = "description",
				name = "New panels start with this theme. Panels you already have keep theirs.",
				order = 2,
			},
		},
	}
end

local function BuildMinimap()
	return {
		type = "group",
		name = "Minimap",
		order = 20,
		inline = true,
		args = {
			button = {
				type = "toggle",
				name = "Show minimap button",
				order = 1,
				width = "full",
				get = function()
					return ns.MinimapButton.IsShown()
				end,
				set = function(_, shown)
					ns.MinimapButton.SetShown(shown)
				end,
			},
			help = {
				type = "description",
				name = "Left-click the button to open or close the editor. Right-click it for a menu that hides it. "
					.. "Drag it to move it around the minimap.",
				order = 2,
			},
		},
	}
end

function GeneralOptions.Build()
	return {
		type = "group",
		name = "General",
		order = 0,
		args = {
			intro = {
				type = "description",
				name = "Settings that apply to all profiles.\n",
				order = 1,
			},
			newPanels = BuildNewPanels(),
			minimap = BuildMinimap(),
		},
	}
end
