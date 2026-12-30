local _, ns = ...

local Store, Library, Fields = ns.Store, ns.Library, ns.OptionFields

local ThemeOptions = {}
ns.ThemeOptions = ThemeOptions

local KEY = "theme:"

local function CreateReadOnlySource(name)
	return {
		key = KEY .. name,
		readOnly = true,
		Get = function()
			return Store.GetFullTheme(name)
		end,
		GetOwn = function()
			return Store.GetTheme(name)
		end,
		GetLink = function() end,
		Change = function() end,
	}
end

local function CreateSource(name)
	return {
		key = KEY .. name,
		Get = function()
			return Store.GetFullTheme(name)
		end,
		GetOwn = function()
			return Store.GetTheme(name)
		end,
		GetLink = function(key)
			return Store.GetThemeLink(name, key)
		end,
		Change = function(changes, links)
			local problem = Store.ChangeTheme(name, changes, links)
			if problem then
				ns:Print(problem .. ".")
			end
		end,
	}
end

local function BuildUsers(name)
	return {
		type = "description",
		order = 1,
		name = function()
			return ("Panels with this theme in the current profile: %d\n"):format(Store.CountThemeUsers(name))
		end,
	}
end

local function BuildDuplicate(name)
	return {
		type = "execute",
		name = "Duplicate",
		order = 3,
		func = function()
			ns.Editor.SelectTheme(Store.DuplicateTheme(name))
		end,
	}
end

local function BuildTheme(name, order)
	local source = CreateSource(name)

	return {
		type = "group",
		name = name,
		order = order,
		args = {
			users = BuildUsers(name),
			name = {
				type = "input",
				name = "Name",
				order = 2,
				get = function()
					return name
				end,
				validate = function(_, value)
					value = strtrim(value)
					return value == name or Store.FindThemeNameProblem(value) or true
				end,
				set = function(_, value)
					value = strtrim(value)
					if value ~= name then
						Store.RenameTheme(name, value)
						ns.Editor.SelectTheme(value)
					end
				end,
			},
			duplicate = BuildDuplicate(name),
			export = ns.TransferOptions.BuildExportButton("theme", name, 3.5),
			delete = {
				type = "execute",
				name = "Delete",
				order = 4,
				confirm = true,
				confirmText = ('Delete the theme "%s"? Panels that use it go back to the default look, in every profile.'):format(
					name
				),
				func = function()
					Store.RemoveTheme(name)
					ns.Editor.SelectTheme()
				end,
			},
			background = Fields.BuildBackground(source),
			border = Fields.BuildBorder(source),
		},
	}
end

local function BuildBuiltInTheme(name, order)
	local source = CreateReadOnlySource(name)

	return {
		type = "group",
		name = name,
		order = order,
		icon = Library.LOCK_ICON,
		args = {
			note = {
				type = "description",
				name = (
					"|T%s:0|t This theme comes with Bobo Frames and is read-only. "
					.. "Duplicate it to make your own version.\n"
				):format(Library.LOCK_ICON),
				order = 0,
			},
			users = BuildUsers(name),
			duplicate = BuildDuplicate(name),
			background = Fields.BuildBackground(source),
			border = Fields.BuildBorder(source),
		},
	}
end
function ThemeOptions.Build()
	local args = {
		intro = {
			type = "description",
			name = (
				"A theme is a background and border that panels share. "
				.. "Changing a theme changes every panel that uses it. Themes are available in all profiles.\n\n"
				.. "|T%s:0|t Comes with Bobo Frames and is read-only.\n"
			):format(Library.LOCK_ICON),
			order = 1,
		},
		new = {
			type = "input",
			name = "New theme",
			desc = "Type a name and press Enter.",
			order = 2,
			width = "double",
			get = function()
				return ""
			end,
			validate = function(_, value)
				return Store.FindThemeNameProblem(strtrim(value)) or true
			end,
			set = function(_, value)
				value = strtrim(value)
				Store.AddTheme(value)
				ns.Editor.SelectTheme(value)
			end,
		},
	}

	local order = 10
	for _, name in ipairs(Store.ListThemes()) do
		order = order + 1
		args[ThemeOptions.GetKey(name)] = BuildTheme(name, order)
	end
	for _, name in ipairs(Store.ListBuiltInThemes()) do
		order = order + 1
		args[ThemeOptions.GetKey(name)] = BuildBuiltInTheme(name, order)
	end

	return { type = "group", name = "Themes", order = 2, args = args }
end

function ThemeOptions.GetKey(name)
	return KEY .. name
end
