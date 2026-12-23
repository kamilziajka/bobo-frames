local _, ns = ...

local Store, Fields = ns.Store, ns.OptionFields

local GeneralOptions = {}
ns.GeneralOptions = GeneralOptions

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
			newPanelTheme = {
				type = "select",
				name = "Theme for new panels",
				desc = "New panels start with this theme. Panels you already have keep theirs.",
				order = 2,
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
			minimapButton = {
				type = "toggle",
				name = "Show minimap button",
				desc = "Left-click the button to open or close the editor. Right-click it for a menu that hides it.",
				order = 3,
				width = "full",
				get = function()
					return ns.MinimapButton.IsShown()
				end,
				set = function(_, shown)
					ns.MinimapButton.SetShown(shown)
				end,
			},
		},
	}
end
