local _, ns = ...

local Store = {}
ns.Store = Store

local NEW_PANEL_THEME = "Blizzard Tooltip"

local DEFAULTS = {
	profile = { panels = {} },
	global = {
		themes = {},
		library = { background = {}, border = {}, formula = {}, color = {} },
		newPanelTheme = NEW_PANEL_THEME,
		minimap = { hide = false, angle = 135 },
	},
}
local MAX_NAME_LENGTH = 40
local DUPLICATE_OFFSET = 20
local ATTACH_EXTRA = 12
local SCREEN = "UIParent"
local SAVED_VERSION = 2

local client = BoboFrames:NewClient(ns.name)
local builtInThemes = BoboFrames:GetBuiltInThemes()
local db

local function Round(value)
	return math.floor(value + 0.5)
end

local function CleanMessage(message)
	message = tostring(message)
	return message:match("Bobo Frames: (.*)$") or message
end

local function NotifyPanelsChanged()
	if Store.OnPanelsChanged then
		Store.OnPanelsChanged()
	end
end

local function GetScreenPlacement(frame)
	local x, y = frame:GetCenter()
	local width, height = frame:GetWidth(), frame:GetHeight()
	if not x or issecretvalue(x) or issecretvalue(width) then
		return 0, 0
	end

	local scale = frame:GetEffectiveScale() / UIParent:GetEffectiveScale()
	local centerX, centerY = UIParent:GetCenter()

	return Round(x * scale - centerX),
		Round(y * scale - centerY),
		math.max(1, Round(width * scale)),
		math.max(1, Round(height * scale))
end

local function ShowPanel(id)
	local created, message = pcall(client.CreatePanel, client, id, db.profile.panels[id])
	if not created then
		ns:Print("could not show a saved panel. " .. CleanMessage(message))
	end
end

local function RegisterTheme(name)
	local registered, message = pcall(client.SetTheme, client, name, db.global.themes[name])
	if not registered then
		ns:Print("could not load a saved theme. " .. CleanMessage(message))
	end
end

local function SortedKeys(values)
	local keys = {}
	for key in pairs(values) do
		keys[#keys + 1] = key
	end
	table.sort(keys)

	return keys
end

local function FindNameProblem(name, kind, isTaken)
	if strtrim(name) == "" then
		return "Enter a name."
	end
	if strlenutf8(name) > MAX_NAME_LENGTH then
		return ("A name can have at most %d characters."):format(MAX_NAME_LENGTH)
	end
	if isTaken(name) then
		return ('A %s called "%s" already exists.'):format(kind, name)
	end
end

local function FindFreeName(name, isTaken)
	local number = 2
	while isTaken(name .. " " .. number) do
		number = number + 1
	end

	return name .. " " .. number
end

local function IsPanel(id)
	return db.profile.panels[id] ~= nil
end

local function IsTheme(name)
	return builtInThemes[name] ~= nil or db.global.themes[name] ~= nil
end

local function ReleasePanel(id)
	local panel = client:GetPanel(id)
	if panel then
		panel:Release()
	end
end

local function VisitSavedPanels(visit)
	for _, profile in pairs(db.profiles) do
		for _, definition in pairs(profile.panels or {}) do
			visit(definition)
		end
	end
end

local function ConvertMatchSize(definition)
	local anchor = definition.anchor
	if not anchor or anchor.matchSize == nil then
		return
	end

	if anchor.matchSize then
		definition.widthSource = "target"
		definition.heightSource = "target"
	end
	anchor.matchSize = nil
end

local function ConvertPadding(definition)
	local anchor = definition.anchor
	if not anchor then
		return
	end

	local padding = anchor.padding or {}
	local left, right = padding.left or 0, padding.right or 0
	local top, bottom = padding.top or 0, padding.bottom or 0
	if definition.widthSource == "target" then
		definition.extraWidth = left + right
		anchor.x = (right - left) / 2
	end
	if definition.heightSource == "target" then
		definition.extraHeight = top + bottom
		anchor.y = (top - bottom) / 2
	end
	anchor.padding = nil
end

local function ConvertSavedPanels()
	if db.global.version ~= SAVED_VERSION then
		VisitSavedPanels(ConvertMatchSize)
		VisitSavedPanels(ConvertPadding)
		db.global.version = SAVED_VERSION
	end
end

function Store.Open()
	db = LibStub("AceDB-3.0"):New("BoboFramesDB", DEFAULTS, true)
	ConvertSavedPanels()
	db.RegisterCallback(Store, "OnProfileChanged", "Rebuild")
	db.RegisterCallback(Store, "OnProfileCopied", "Rebuild")
	db.RegisterCallback(Store, "OnProfileReset", "Rebuild")
	client:OnTargetFound(NotifyPanelsChanged)

	for _, name in ipairs(Store.ListThemes()) do
		RegisterTheme(name)
	end
end

function Store.IsOpen()
	return db ~= nil
end

function Store:Rebuild()
	client:ReleaseAll()

	for _, id in ipairs(Store.ListPanels()) do
		ShowPanel(id)
	end

	client:Log(("profile %s loaded"):format(db:GetCurrentProfile()))
	NotifyPanelsChanged()
end

function Store.ListPanels()
	return SortedKeys(db.profile.panels)
end

function Store.GetPanel(id)
	return client:GetPanel(id)
end

function Store.GetDefinition(id)
	return CopyTable(db.profile.panels[id])
end

function Store.GetFullDefinition(id)
	local panel = client:GetPanel(id)
	if panel then
		return panel:GetFullDefinition()
	end

	return BoboFrames:FillDefaults(db.profile.panels[id])
end

function Store.FindPanelNameProblem(id)
	return FindNameProblem(id, "panel", IsPanel)
end

function Store.NewPanel(id)
	Store.AddPanel(id, { theme = Store.GetNewPanelTheme() })
end

function Store.AddPanel(id, definition)
	db.profile.panels[id] = definition or {}
	ShowPanel(id)
	NotifyPanelsChanged()
end

function Store.RemovePanel(id)
	ReleasePanel(id)
	db.profile.panels[id] = nil
	NotifyPanelsChanged()
end

function Store.RenamePanel(id, newId)
	local definition = Store.GetDefinition(id)
	ReleasePanel(id)
	db.profile.panels[id] = nil
	Store.AddPanel(newId, definition)
end

function Store.DuplicatePanel(id)
	local newId = FindFreeName(id, IsPanel)
	local anchor = Store.GetFullDefinition(id).anchor
	Store.AddPanel(newId, BoboFrames:MergeDefinitions(db.profile.panels[id], {
		anchor = { x = anchor.x + DUPLICATE_OFFSET, y = anchor.y - DUPLICATE_OFFSET },
	}))

	return newId
end

function Store.ChangePanel(id, changes)
	local panel = client:GetPanel(id)
	local wasWaiting = not panel or panel:IsWaiting()
	local worked, result
	if panel then
		worked, result = pcall(panel.Update, panel, changes)
	else
		local definition = BoboFrames:MergeDefinitions(db.profile.panels[id], changes)
		worked, result = pcall(client.CreatePanel, client, id, definition)
		panel = result
	end
	if not worked then
		return CleanMessage(result)
	end

	db.profile.panels[id] = panel:GetDefinition()

	if panel:IsWaiting() ~= wasWaiting then
		NotifyPanelsChanged()
	end
end

function Store.IsWaiting(id)
	local panel = client:GetPanel(id)
	return panel ~= nil and panel:IsWaiting()
end

function Store.IsAttached(id)
	return Store.GetFullDefinition(id).anchor.target ~= SCREEN
end

function Store.GetCurrentSize(id, dimension)
	local panel = client:GetPanel(id)
	if panel and not panel:IsWaiting() then
		local frame = panel:GetFrame()
		local size = dimension == "width" and frame:GetWidth() or frame:GetHeight()
		if not issecretvalue(size) then
			return math.max(1, Round(size))
		end
	end

	return Store.GetFullDefinition(id)[dimension]
end

function Store.AttachPanel(id, target)
	local anchor = { target = target }
	local changes = { anchor = anchor }
	if not Store.IsAttached(id) then
		anchor.point = "CENTER"
		anchor.relativePoint = "CENTER"
		anchor.x = 0
		anchor.y = 0
		changes.widthSource = "target"
		changes.heightSource = "target"
		changes.extraWidth = ATTACH_EXTRA
		changes.extraHeight = ATTACH_EXTRA
	end

	return Store.ChangePanel(id, changes)
end

function Store.DetachPanel(id)
	local panel = client:GetPanel(id)
	local x, y, width, height = 0, 0
	if panel and not panel:IsWaiting() then
		x, y, width, height = GetScreenPlacement(panel:GetFrame())
	end

	return Store.ChangePanel(id, {
		width = width,
		height = height,
		widthSource = "value",
		heightSource = "value",
		extraWidth = 0,
		extraHeight = 0,
		anchor = {
			target = SCREEN,
			point = "CENTER",
			relativePoint = "CENTER",
			x = x,
			y = y,
			hideWithTarget = false,
		},
	})
end

local function ReplaceDefinition(id, definition)
	ReleasePanel(id)
	Store.AddPanel(id, definition)
end

function Store.SetPanelTheme(id, name)
	local definition = Store.GetDefinition(id)
	definition.theme = name
	ReplaceDefinition(id, definition)
end

function Store.SetPanelSection(id, section, value)
	local definition = Store.GetDefinition(id)
	definition[section] = value
	ReplaceDefinition(id, definition)
end

function Store.SavePanelStyle(id)
	local full = Store.GetFullDefinition(id)
	local name = IsTheme(id) and FindFreeName(id, IsTheme) or id
	Store.AddTheme(name, { background = full.background, border = full.border })

	local definition = Store.GetDefinition(id)
	definition.theme = name
	definition.background = nil
	definition.border = nil
	ReplaceDefinition(id, definition)

	return name
end

function Store.ListThemes()
	return SortedKeys(db.global.themes)
end

function Store.ListBuiltInThemes()
	return SortedKeys(builtInThemes)
end

function Store.IsBuiltInTheme(name)
	return builtInThemes[name] ~= nil
end

function Store.GetNewPanelThemeSetting()
	return db.global.newPanelTheme
end

function Store.GetNewPanelTheme()
	local name = db.global.newPanelTheme
	return IsTheme(name) and name or nil
end

function Store.SetNewPanelTheme(name)
	db.global.newPanelTheme = name
end

function Store.GetMinimapSettings()
	return db.global.minimap
end

function Store.IsTheme(name)
	return IsTheme(name)
end

function Store.FindThemeNameProblem(name)
	return FindNameProblem(name, "theme", IsTheme)
end

function Store.GetTheme(name)
	return CopyTable(db.global.themes[name] or builtInThemes[name])
end

function Store.GetFullTheme(name)
	return BoboFrames:FillDefaults(Store.GetTheme(name))
end

function Store.CountThemeUsers(name)
	local count = 0
	for _, definition in pairs(db.profile.panels) do
		if definition.theme == name then
			count = count + 1
		end
	end

	return count
end

function Store.AddTheme(name, style)
	db.global.themes[name] = style or {}
	RegisterTheme(name)
	NotifyPanelsChanged()
end

function Store.ChangeTheme(name, changes)
	local style = BoboFrames:MergeDefinitions(db.global.themes[name], changes)
	local worked, message = pcall(client.SetTheme, client, name, style)
	if not worked then
		return CleanMessage(message)
	end

	db.global.themes[name] = style
end

function Store.DuplicateTheme(name)
	local newName = FindFreeName(name, IsTheme)
	Store.AddTheme(newName, Store.GetTheme(name))

	return newName
end

local function ReplaceThemeInProfiles(name, newName)
	VisitSavedPanels(function(definition)
		if definition.theme == name then
			definition.theme = newName
		end
	end)
end

function Store.RenameTheme(name, newName)
	db.global.themes[newName] = db.global.themes[name]
	db.global.themes[name] = nil
	RegisterTheme(newName)
	ReplaceThemeInProfiles(name, newName)
	if db.global.newPanelTheme == name then
		db.global.newPanelTheme = newName
	end
	Store:Rebuild()
	client:RemoveTheme(name)
end

function Store.RemoveTheme(name)
	db.global.themes[name] = nil
	ReplaceThemeInProfiles(name, nil)
	if db.global.newPanelTheme == name then
		db.global.newPanelTheme = NEW_PANEL_THEME
	end
	Store:Rebuild()
	client:RemoveTheme(name)
end

function Store.GetLibrary(kind)
	return db.global.library[kind]
end

function Store.FindLibraryNameProblem(kind, name)
	return FindNameProblem(name, "library entry", function(candidate)
		return db.global.library[kind][candidate] ~= nil
	end)
end

local function ReplaceTexture(style, section, value, newValue)
	if style[section] and style[section].texture == value then
		style[section].texture = newValue
	end
end

local function ReplaceColor(style, value, newValue)
	for _, section in ipairs({ "background", "border" }) do
		local settings = style[section]
		if settings and ns.Library.IsSameColor(settings.color, value) then
			settings.color = CopyTable(newValue)
		end
	end
end

local function ReplaceInStyle(kind, style, value, newValue)
	if kind == "color" then
		ReplaceColor(style, value, newValue)
	else
		ReplaceTexture(style, kind, value, newValue)
	end
end

local function ReplaceFormula(definition, value, newValue)
	for _, field in ipairs({ "widthFormula", "heightFormula" }) do
		if definition[field] == value then
			definition[field] = newValue
		end
	end
end

function Store.ReplaceValue(kind, value, newValue)
	if kind == "formula" then
		VisitSavedPanels(function(definition)
			ReplaceFormula(definition, value, newValue)
		end)
	else
		VisitSavedPanels(function(definition)
			ReplaceInStyle(kind, definition, value, newValue)
		end)
		for name, style in pairs(db.global.themes) do
			ReplaceInStyle(kind, style, value, newValue)
			RegisterTheme(name)
		end
	end

	Store:Rebuild()
end

function Store.GetProfileOptions()
	local options = LibStub("AceDBOptions-3.0"):GetOptionsTable(db)
	local args = {}
	for key, option in pairs(options.args) do
		args[key] = option
	end

	args.reset = CopyTable(args.reset)
	args.reset.confirm = true
	args.reset.confirmText = "Remove all panels from this profile?"

	args.copyfrom = CopyTable(args.copyfrom)
	args.copyfrom.confirm = true
	args.copyfrom.confirmText = "Replace the panels in this profile?"

	return {
		type = "group",
		name = options.name,
		desc = options.desc,
		handler = options.handler,
		order = 4,
		args = args,
	}
end
