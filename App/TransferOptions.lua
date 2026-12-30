local _, ns = ...

local Store, Library, Transfer = ns.Store, ns.Library, ns.Transfer

local TransferOptions = {}
ns.TransferOptions = TransferOptions

local PASTE, LIST, REVIEW, CONFIRM = "paste", "list", "review", "confirm"
local LINES = 8
local LABEL = "|cffffd100%s:|r %s"
local WARNING = "|cffffcc00%s|r"
local FAILURE = "|cffff4040%s|r"
local MUTED = "|cff999999%s|r"

local GROUP_TITLES = {
	panel = "Panels",
	theme = "Themes",
	background = "Background textures",
	border = "Border textures",
	color = "Colors",
	formula = "Formulas",
}

local STATUS_NOTES = {
	taken = WARNING:format("(name taken)"),
	same = MUTED:format("(already in your library)"),
	invalid = FAILURE:format("(cannot be imported)"),
}

local selection = Transfer.NewSelection()
local includeUsed = true
local import = { step = PASTE }
local pending

local function ListGroup(group)
	if group == Transfer.PANEL then
		return Store.ListPanels()
	elseif group == Transfer.THEME then
		return Store.ListThemes()
	end

	return Library.List(group)
end

local function GetGroupNames(group)
	local names = {}
	for _, key in ipairs(ListGroup(group)) do
		names[key] = (group == Transfer.PANEL or group == Transfer.THEME) and key or Library.GetName(group, key)
	end

	return names
end

local function SelectAll(group)
	for _, key in ipairs(ListGroup(group)) do
		selection[group][key] = true
	end
end

local function BuildExportGroup(group, order)
	return {
		type = "multiselect",
		name = function()
			if group == Transfer.PANEL then
				return ("Panels in the profile %s"):format(Store.GetProfileName())
			end
			return GROUP_TITLES[group]
		end,
		order = order,
		width = 1.5,
		hidden = function()
			return #ListGroup(group) == 0
		end,
		values = function()
			return GetGroupNames(group)
		end,
		sorting = function()
			return ListGroup(group)
		end,
		get = function(_, key)
			return selection[group][key] == true
		end,
		set = function(_, key, state)
			selection[group][key] = state or nil
		end,
	}
end

local function IsSelected(item)
	local group = item.type == Transfer.LIBRARY and item.kind or item.type
	return selection[group][item.id or item.name] == true
end

local function DescribeExport()
	local text, count = Transfer.Export(selection, includeUsed)
	if count == 0 then
		return "Tick what you want to export. The string then appears in the box below.\n"
	end

	local added = {}
	for _, item in ipairs(Transfer.ListExported(selection, includeUsed)) do
		if not IsSelected(item) then
			added[#added + 1] = ("%s (%s)"):format(item.name, Transfer.GetTypeName(item):lower())
		end
	end

	local lines = {
		("%d items, %d characters. Click into the box, press Ctrl+A and then Ctrl+C."):format(count, #text),
	}
	if #added > 0 then
		lines[#lines + 1] = "Also included, because the selection uses them: " .. table.concat(added, ", ") .. "."
	end

	return table.concat(lines, "\n") .. "\n"
end

local function BuildExport()
	local args = {
		intro = {
			type = "description",
			name = "Build a string that holds panels, themes and library entries. "
				.. "Someone else, or you on another account, can paste it on the Import tab.\n",
			order = 1,
		},
		everything = {
			type = "execute",
			name = "Tick everything",
			order = 2,
			func = function()
				for _, group in ipairs(Transfer.GROUPS) do
					SelectAll(group)
				end
			end,
		},
		panels = {
			type = "execute",
			name = "Tick all panels",
			order = 3,
			func = function()
				SelectAll(Transfer.PANEL)
			end,
		},
		nothing = {
			type = "execute",
			name = "Untick everything",
			order = 4,
			func = function()
				selection = Transfer.NewSelection()
			end,
		},
		includeUsed = {
			type = "toggle",
			name = "Include what the selection uses",
			desc = "Also export the themes of the ticked panels, "
				.. "and the library entries that the ticked panels and themes are linked to.",
			order = 5,
			width = "full",
			get = function()
				return includeUsed
			end,
			set = function(_, value)
				includeUsed = value
			end,
		},
		summary = { type = "description", name = DescribeExport, order = 30 },
		text = {
			type = "input",
			name = "Export string",
			order = 31,
			multiline = LINES,
			width = "full",
			get = function()
				return (Transfer.Export(selection, includeUsed))
			end,
			set = function() end,
		},
	}
	for index, group in ipairs(Transfer.GROUPS) do
		args["group:" .. group] = BuildExportGroup(group, 10 + index)
	end

	return { type = "group", name = "Export", order = 2, args = args }
end

local function Swatch(color)
	local function Byte(channel)
		return math.floor(color[channel] * 255 + 0.5)
	end

	return ("|TInterface\\Buttons\\WHITE8X8:12:12:0:0:8:8:0:8:0:8:%d:%d:%d|t #%s"):format(
		Byte("r"),
		Byte("g"),
		Byte("b"),
		ns.ColorText.FormatHex(color)
	)
end

local function Reset(result)
	import = { step = PASTE, result = result }
	pending = nil
end

local function Cancel(order)
	return {
		type = "execute",
		name = "Cancel",
		desc = "Leave the import. Nothing is imported.",
		order = order,
		func = function()
			Reset()
		end,
	}
end

local function DescribeItem(item)
	return ('%s "%s"'):format(Transfer.GetTypeName(item), item.name)
end

local function FormatResult(result)
	local lines = { ("Imported %d items."):format(#result.imported) }
	for _, failure in ipairs(result.failed) do
		lines[#lines + 1] = FAILURE:format(("Not imported: %s. %s"):format(DescribeItem(failure.item), failure.problem))
	end

	return table.concat(lines, "\n") .. "\n"
end

local function BuildPaste()
	return {
		result = {
			type = "description",
			name = function()
				return import.result or ""
			end,
			order = 1,
			fontSize = "medium",
			hidden = function()
				return import.result == nil
			end,
		},
		intro = {
			type = "description",
			name = "Paste a Bobo Frames string into the box and press Accept. "
				.. "You then see what it holds and choose what to import. Nothing is saved before the last step.\n",
			order = 2,
		},
		text = {
			type = "input",
			name = "Import string",
			order = 3,
			multiline = LINES,
			width = "full",
			get = function()
				return ""
			end,
			validate = function(_, value)
				local session, problem = Transfer.Decode(value)
				pending = session

				return problem or true
			end,
			set = function()
				if pending then
					import = { step = LIST, session = pending }
					pending = nil
				end
			end,
		},
	}
end

local function ListSessionGroup(session, group)
	local keys, names = {}, {}
	for index, item in ipairs(session.items) do
		local itemGroup = item.type == Transfer.LIBRARY and item.kind or item.type
		if (GROUP_TITLES[itemGroup] and itemGroup or "other") == group then
			local key = ("%04d"):format(index)
			local note = STATUS_NOTES[Transfer.GetStatus(item)]
			keys[#keys + 1] = key
			names[key] = (item.name ~= "" and item.name or "No name") .. (note and (" " .. note) or "")
		end
	end

	return keys, names
end

local function BuildImportGroup(session, group, title, order)
	local keys, names = ListSessionGroup(session, group)

	return {
		type = "multiselect",
		name = title,
		order = order,
		width = "full",
		hidden = #keys == 0,
		values = names,
		sorting = keys,
		get = function(_, key)
			return session.items[tonumber(key)].selected
		end,
		set = function(_, key, state)
			Transfer.SetSelected(session, session.items[tonumber(key)], state)
		end,
	}
end

local function DescribeProblems(session)
	local lines = {}
	for _, item in ipairs(session.items) do
		if item.problem then
			lines[#lines + 1] = FAILURE:format(("%s: %s"):format(DescribeItem(item), item.problem))
		end
	end

	return table.concat(lines, "\n")
end

local function HasNoSelection()
	return #Transfer.ListSelected(import.session) == 0
end

local function BuildList()
	local session = import.session
	local problems = DescribeProblems(session)

	local args = {
		intro = {
			type = "description",
			name = ("This string holds %d items%s. Nothing is imported yet. Untick what you do not want.\n"):format(
				#session.items,
				session.addon and (", made with Bobo Frames " .. session.addon) or ""
			),
			order = 1,
		},
		all = {
			type = "execute",
			name = "Tick everything",
			order = 2,
			func = function()
				for _, item in ipairs(session.items) do
					Transfer.SetSelected(session, item, true)
				end
			end,
		},
		none = {
			type = "execute",
			name = "Untick everything",
			order = 3,
			func = function()
				for _, item in ipairs(session.items) do
					Transfer.SetSelected(session, item, false)
				end
			end,
		},
		other = BuildImportGroup(session, "other", "Not supported", 20),
		problems = { type = "description", name = problems .. "\n", order = 30, hidden = problems == "" },
		review = {
			type = "execute",
			name = "Review one by one",
			desc = "Go through the ticked items, read what each one holds and change its name.",
			order = 40,
			disabled = HasNoSelection,
			func = function()
				import.step, import.index = REVIEW, 1
			end,
		},
		skip = {
			type = "execute",
			name = "Import without review",
			desc = "Go straight to the summary.",
			order = 41,
			disabled = HasNoSelection,
			func = function()
				import.step = CONFIRM
			end,
		},
		cancel = Cancel(42),
	}
	for index, group in ipairs(Transfer.GROUPS) do
		args["group:" .. group] = BuildImportGroup(session, group, GROUP_TITLES[group], 10 + index)
	end

	return args
end

local function DescribeClash(session, item)
	local kind = Transfer.GetTypeName(item):lower()
	if item.replace then
		return WARNING:format(('This replaces your %s "%s".'):format(kind, item.name))
	end

	local status = Transfer.GetStatus(item)
	if status == "taken" then
		return WARNING:format(
			('You already have a %s called "%s", so this one is imported as "%s".'):format(kind, item.name, item.newName)
		)
	elseif item.newName ~= item.name then
		return ('It is called "%s" in the string.'):format(item.name)
	end

	local problem = Transfer.FindNameProblem(session, item, item.newName)
	return problem and FAILURE:format(problem) or ""
end

local function DescribeContent(session, item)
	local lines = {}
	for _, row in ipairs(Transfer.Describe(item, Swatch)) do
		lines[#lines + 1] = LABEL:format(row.label, row.text)
	end
	for _, note in ipairs(Transfer.GetNotes(session, item)) do
		lines[#lines + 1] = WARNING:format(note)
	end

	return table.concat(lines, "\n") .. "\n"
end

local function LeaveReview(selected)
	if #selected == 0 then
		import.step = LIST
	elseif import.index > #selected then
		import.step = CONFIRM
	end
end

local function BuildReview()
	local session = import.session
	local selected = Transfer.ListSelected(session)
	local item = selected[import.index]
	if not item then
		import.step = #selected == 0 and LIST or CONFIRM
		return TransferOptions.BuildImportArgs()
	end

	local isLast = import.index == #selected

	return {
		position = {
			type = "description",
			name = ("Item %d of %d: %s\n"):format(import.index, #selected, Transfer.GetTypeName(item)),
			order = 1,
			fontSize = "large",
		},
		name = {
			type = "input",
			name = "Name",
			desc = "The name it gets when it is imported.",
			order = 2,
			width = "double",
			disabled = function()
				return item.replace
			end,
			get = function()
				return Transfer.GetFinalName(item)
			end,
			validate = function(_, value)
				return Transfer.FindNameProblem(session, item, value) or true
			end,
			set = function(_, value)
				item.newName = strtrim(value)
			end,
		},
		replace = {
			type = "toggle",
			name = "Replace the existing one",
			desc = "Overwrite the one you have with this name, instead of importing this one under a new name.",
			order = 3,
			hidden = function()
				return not Transfer.CanReplace(item)
			end,
			get = function()
				return item.replace
			end,
			set = function(_, value)
				Transfer.SetReplace(session, item, value)
			end,
		},
		clash = {
			type = "description",
			name = function()
				return DescribeClash(session, item) .. "\n"
			end,
			order = 4,
		},
		content = {
			type = "description",
			name = function()
				return DescribeContent(session, item)
			end,
			order = 5,
			fontSize = "medium",
		},
		back = {
			type = "execute",
			name = "Back",
			order = 10,
			func = function()
				if import.index == 1 then
					import.step = LIST
				else
					import.index = import.index - 1
				end
			end,
		},
		skip = {
			type = "execute",
			name = "Skip this one",
			desc = "Untick this item and go on.",
			order = 11,
			func = function()
				Transfer.SetSelected(session, item, false)
				LeaveReview(Transfer.ListSelected(session))
			end,
		},
		next = {
			type = "execute",
			name = isLast and "Finish review" or "Next",
			order = 12,
			func = function()
				import.index = import.index + 1
				LeaveReview(selected)
			end,
		},
		cancel = Cancel(13),
	}
end

local function DescribePlan(session)
	local lines = {}
	for _, item in ipairs(Transfer.ListSelected(session)) do
		local name = Transfer.GetFinalName(item)
		local line = LABEL:format(Transfer.GetTypeName(item), name)
		if item.replace then
			line = line .. " " .. WARNING:format("(replaces yours)")
		elseif name ~= item.name then
			line = line .. " " .. MUTED:format(('(called "%s" in the string)'):format(item.name))
		end

		local problem = Transfer.FindNameProblem(session, item, name)
		if problem then
			line = line .. " " .. FAILURE:format(problem)
		end
		lines[#lines + 1] = line
		for _, note in ipairs(Transfer.GetNotes(session, item)) do
			lines[#lines + 1] = "    " .. WARNING:format(note)
		end
	end

	return table.concat(lines, "\n") .. "\n"
end

local function BuildConfirm()
	local session = import.session

	return {
		intro = {
			type = "description",
			name = "This is what gets imported. Panels go into the current profile.\n",
			order = 1,
		},
		plan = {
			type = "description",
			name = function()
				return DescribePlan(session)
			end,
			order = 2,
			fontSize = "medium",
		},
		import = {
			type = "execute",
			name = "Import",
			order = 10,
			disabled = HasNoSelection,
			func = function()
				Reset(FormatResult(Transfer.Apply(session)))
			end,
		},
		back = {
			type = "execute",
			name = "Back to the list",
			order = 11,
			func = function()
				import.step = LIST
			end,
		},
		cancel = Cancel(12),
	}
end

local BUILDERS = { [LIST] = BuildList, [REVIEW] = BuildReview, [CONFIRM] = BuildConfirm }

function TransferOptions.BuildImportArgs()
	local build = import.session and BUILDERS[import.step] or BuildPaste
	return build()
end

function TransferOptions.ExportOnly(group, key)
	selection = Transfer.NewSelection()
	selection[group][key] = true
	includeUsed = true
	ns.Editor.SelectTransfer("export")
end

function TransferOptions.BuildExportButton(group, key, order)
	return {
		type = "execute",
		name = "Export",
		desc = "Open the Export tab with only this one ticked, ready to copy.",
		order = order,
		func = function()
			TransferOptions.ExportOnly(group, key)
		end,
	}
end

function TransferOptions.Build()
	return {
		type = "group",
		name = "Import and export",
		order = 5,
		childGroups = "tab",
		args = {
			import = { type = "group", name = "Import", order = 1, args = TransferOptions.BuildImportArgs() },
			export = BuildExport(),
		},
	}
end
