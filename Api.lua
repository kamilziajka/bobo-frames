local _, ns = ...

local Definition, Engine, BuiltInThemes = ns.Definition, ns.Engine, ns.BuiltInThemes

local clients = {}
local clientStates = setmetatable({}, { __mode = "k" })
local panelStates = setmetatable({}, { __mode = "k" })

local ClientMethods = {}
local PanelMethods = {}

local ClientMeta = { __index = ClientMethods, __metatable = false }
local PanelMeta = { __index = PanelMethods, __metatable = false }

local CALLER = 3
local WAIT_INTERVAL = 1

local waiting = {}
local waitTicker

local LIBRARY_KINDS = { background = true, border = true, color = true, formula = true }
local LIBRARY_SOURCES = { own = 1, ["built-in"] = 2, shared = 3 }
local librarySource

local function Fail(message, level)
	ns.Log.Add("API", message)
	error("Bobo Frames: " .. message, level or CALLER)
end

local function IsName(value)
	return type(value) == "string" and value ~= ""
end

local function Describe(clientName, id)
	return ('client "%s", panel "%s"'):format(clientName, id)
end

local function GetClientState(client)
	local state = clientStates[client]
	if not state then
		Fail("call client methods with a colon, as in client:CreatePanel(...)", CALLER + 1)
	end

	return state
end

local function GetPanelState(panel)
	local state = panelStates[panel]
	if not state then
		Fail("call panel methods with a colon, as in panel:Show()", CALLER + 1)
	end
	if not state.view then
		Fail(Describe(state.client.name, state.id) .. ": the panel has been released", CALLER + 1)
	end

	return state
end

local function SortedKeys(values)
	local keys = {}
	for key in pairs(values) do
		keys[#keys + 1] = key
	end
	table.sort(keys)

	return keys
end

local function FindTheme(state, name)
	return name and (state.client.themes[name] or BuiltInThemes[name])
end

local function Resolve(state, definition)
	return Definition.Resolve(definition, FindTheme(state, definition.theme))
end

local function LogMissingTheme(state, name)
	if name and name ~= state.definition.theme and not FindTheme(state, name) then
		ns.Log.Add("API", ("%s: the theme %s does not exist"):format(Describe(state.client.name, state.id), name))
	end
end

local function StopWaiting(state)
	waiting[state] = nil

	if waitTicker and not next(waiting) then
		waitTicker:Cancel()
		waitTicker = nil
	end
end

local function FinishWaiting(state)
	StopWaiting(state)

	local name = Describe(state.client.name, state.id)
	local applied, message = pcall(Engine.Apply, state.view, Resolve(state, state.definition))
	if not applied then
		state.view.frame:Hide()
		ns.Log.Add("API", name .. ": " .. tostring(message))
		return
	end

	ns.Log.Add("API", name .. ": the target appeared")
	local handler = state.client.targetHandler
	if handler then
		xpcall(function()
			handler(state.panel)
		end, geterrorhandler())
	end
end

local function CheckWaiting()
	local ready = {}
	for state in pairs(waiting) do
		local target = Resolve(state, state.definition).anchor.target
		if Engine.FindTarget(target) and not Engine.IsLocked(state.view) then
			ready[#ready + 1] = state
		end
	end

	for _, state in ipairs(ready) do
		if waiting[state] then
			FinishWaiting(state)
		end
	end
end

local function StartWaiting(state, target)
	if not waiting[state] then
		ns.Log.Add("API", ("%s: waiting for the frame %s"):format(Describe(state.client.name, state.id), target))
	end

	waiting[state] = true
	waitTicker = waitTicker or C_Timer.NewTicker(WAIT_INTERVAL, CheckWaiting)
end

local function ApplyChanges(state, changes)
	local problem = Definition.FindProblem(changes)
	if problem then
		return problem
	end

	local definition = Definition.Merge(state.definition, changes)
	local resolved = Resolve(state, definition)
	if Engine.FindTarget(resolved.anchor.target) == state.view.frame then
		return "anchor.target must not be the panel itself"
	end

	local applied, result = pcall(Engine.Apply, state.view, resolved)
	if not applied then
		pcall(Engine.Apply, state.view, Resolve(state, state.definition))
		return tostring(result)
	end

	LogMissingTheme(state, definition.theme)
	state.definition = definition
	if result then
		StopWaiting(state)
	else
		StartWaiting(state, resolved.anchor.target)
	end
end

local function IsLocked(state)
	if not Engine.IsLocked(state.view) then
		return false
	end

	ns.Log.Add("API", Describe(state.client.name, state.id) .. ": not changed, the panel is protected in combat")
	return true
end

local function FindThemeUsers(client, name)
	local users = {}
	for _, panel in pairs(client.panels) do
		local state = panelStates[panel]
		if state.definition.theme == name then
			users[#users + 1] = state
		end
	end

	return users
end

local function ReplaceTheme(client, name, style)
	local users = FindThemeUsers(client, name)
	for _, state in ipairs(users) do
		if IsLocked(state) then
			return false
		end
	end

	client.themes[name] = style
	for _, state in ipairs(users) do
		local applied, message = pcall(Engine.Apply, state.view, Resolve(state, state.definition))
		if not applied then
			ns.Log.Add("API", Describe(client.name, state.id) .. ": " .. tostring(message))
		end
	end

	return true
end

local function SetShown(state, shown)
	if IsLocked(state) then
		return false
	end

	state.definition.shown = shown
	state.view.frame:SetShown(shown and not waiting[state])

	return true
end

local function ReleasePanel(state)
	if IsLocked(state) then
		return false
	end

	StopWaiting(state)
	Engine.Release(state.view)
	state.view = nil
	state.client.panels[state.id] = nil

	return true
end

function ClientMethods:GetName()
	return GetClientState(self).name
end

function ClientMethods:CreatePanel(id, definition)
	local client = GetClientState(self)
	if not IsName(id) then
		Fail(('client "%s": the panel id must be a non-empty string'):format(client.name))
	end
	if client.panels[id] then
		Fail(Describe(client.name, id) .. ": the panel already exists")
	end

	local state = { client = client, id = id, definition = {}, view = Engine.Acquire() }
	local problem = ApplyChanges(state, definition == nil and {} or definition)
	if problem then
		Engine.Release(state.view)
		Fail(Describe(client.name, id) .. ": " .. problem)
	end

	local panel = setmetatable({}, PanelMeta)
	panelStates[panel] = state
	state.panel = panel
	client.panels[id] = panel

	return panel
end

function ClientMethods:GetPanel(id)
	return GetClientState(self).panels[id]
end

function ClientMethods:ListPanels()
	return SortedKeys(GetClientState(self).panels)
end

function ClientMethods:ReleaseAll()
	local complete = true
	for _, panel in pairs(GetClientState(self).panels) do
		complete = ReleasePanel(panelStates[panel]) and complete
	end

	return complete
end

function ClientMethods:SetTheme(name, style)
	local client = GetClientState(self)
	if not IsName(name) then
		Fail(('client "%s": the theme name must be a non-empty string'):format(client.name))
	end

	local problem = BuiltInThemes[name] and "a built-in theme has this name" or Definition.FindStyleProblem(style)
	if problem then
		Fail(('client "%s", theme "%s": %s'):format(client.name, name, problem))
	end

	return ReplaceTheme(client, name, Definition.Copy(style))
end

function ClientMethods:RemoveTheme(name)
	return ReplaceTheme(GetClientState(self), name, nil)
end

function ClientMethods:GetTheme(name)
	return Definition.Copy(GetClientState(self).themes[name])
end

function ClientMethods:ListThemes()
	return SortedKeys(GetClientState(self).themes)
end

function ClientMethods:OnTargetFound(handler)
	local client = GetClientState(self)
	if handler ~= nil and type(handler) ~= "function" then
		Fail(('client "%s": the target handler must be a function or nil'):format(client.name))
	end

	client.targetHandler = handler
end

function ClientMethods:Log(message)
	ns.Log.Add(GetClientState(self).name, message)
end

function PanelMethods:GetId()
	return GetPanelState(self).id
end

function PanelMethods:GetDefinition()
	return Definition.Copy(GetPanelState(self).definition)
end

function PanelMethods:GetFullDefinition()
	local state = GetPanelState(self)
	return Resolve(state, state.definition)
end

function PanelMethods:GetFrame()
	return GetPanelState(self).view.frame
end

function PanelMethods:Update(changes)
	local state = GetPanelState(self)
	if IsLocked(state) then
		return false
	end

	local problem = ApplyChanges(state, changes)
	if problem then
		Fail(Describe(state.client.name, state.id) .. ": " .. problem)
	end

	return true
end

function PanelMethods:Show()
	return SetShown(GetPanelState(self), true)
end

function PanelMethods:Hide()
	return SetShown(GetPanelState(self), false)
end

function PanelMethods:IsShown()
	return GetPanelState(self).view.frame:IsShown()
end

function PanelMethods:IsWaiting()
	return waiting[GetPanelState(self)] ~= nil
end

function PanelMethods:Release()
	return ReleasePanel(GetPanelState(self))
end

BoboFrames = { API_VERSION = 1 }

local function RequireTable(value, name)
	if type(value) ~= "table" then
		Fail(name .. " must be a table", CALLER + 1)
	end
end

function BoboFrames:MergeDefinitions(base, changes)
	RequireTable(base, "the base definition")
	RequireTable(changes, "the changes")

	return Definition.Merge(base, changes)
end

function BoboFrames:FillDefaults(definition)
	RequireTable(definition, "the definition")

	return Definition.Resolve(definition)
end

function BoboFrames:FindFormulaProblem(formula)
	return ns.Formula.FindProblem(formula)
end

function BoboFrames:FindDefinitionProblem(definition)
	return Definition.FindProblem(definition)
end

function BoboFrames:FindThemeProblem(style)
	return Definition.FindStyleProblem(style)
end

function BoboFrames:GetBuiltInThemes()
	return Definition.Copy(BuiltInThemes)
end

local function CompareEntries(first, second)
	if first.name == second.name then
		return LIBRARY_SOURCES[first.source] < LIBRARY_SOURCES[second.source]
	end

	return first.name < second.name
end

local function CollectLibrary(kind)
	if not librarySource then
		return {}
	end

	local listed, result = pcall(librarySource, kind)
	if not listed then
		ns.Log.Add("API", "the library could not be listed: " .. tostring(result))
		return {}
	end

	return result
end

function BoboFrames:ListLibrary(kind)
	if self ~= BoboFrames then
		Fail("call ListLibrary with a colon, as in BoboFrames:ListLibrary(...)")
	end
	if not LIBRARY_KINDS[kind] then
		Fail('the library kind must be "background", "border", "color" or "formula"')
	end

	local entries = {}
	for _, entry in ipairs(CollectLibrary(kind)) do
		if IsName(entry.name) and LIBRARY_SOURCES[entry.source] and entry.value ~= nil then
			entries[#entries + 1] = { name = entry.name, value = Definition.Copy(entry.value), source = entry.source }
		end
	end
	table.sort(entries, CompareEntries)

	return entries
end

function ns.SetLibrarySource(source)
	librarySource = source
end

function BoboFrames:NewClient(name)
	if self ~= BoboFrames then
		Fail("call NewClient with a colon, as in BoboFrames:NewClient(...)")
	end
	if not IsName(name) then
		Fail("the client name must be a non-empty string")
	end
	if clients[name] then
		Fail(('client "%s" already exists'):format(name))
	end

	local client = setmetatable({}, ClientMeta)
	clientStates[client] = { name = name, panels = {}, themes = {} }
	clients[name] = client

	return client
end
