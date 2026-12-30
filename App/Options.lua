local _, ns = ...

local Options = {}
ns.Options = Options

function Options.Build()
	return {
		type = "group",
		name = "|T" .. ns.icon .. ":16:16|t Bobo Frames",
		args = {
			general = ns.GeneralOptions.Build(),
			panels = ns.PanelOptions.Build(),
			themes = ns.ThemeOptions.Build(),
			library = ns.LibraryOptions.Build(),
			profiles = ns.Store.GetProfileOptions(),
			transfer = ns.TransferOptions.Build(),
			about = ns.AboutOptions.Build(),
		},
	}
end
