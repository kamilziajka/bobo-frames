local harness = require("harness")

local wow = {}

wow.ADDON = "BoboFrames"
wow.TOC = "BoboFrames.toc"
wow.LAST_API_FILE = "Api.lua"

local SCREEN_WIDTH, SCREEN_HEIGHT = 1920, 1080

local named = {}

local function Noop() end

local Texture = {}
local TextureMeta = {
	__index = function(_, key)
		return Texture[key] or Noop
	end,
}

function Texture:SetTexture(texture)
	self.texture = texture
end

function Texture:SetAtlas(atlas)
	self.atlas = atlas
end

function Texture:SetVertexColor(r, g, b, a)
	self.color = { r = r, g = g, b = b, a = a }
end

function Texture:SetShown(shown)
	self.shown = shown and true or false
end

function Texture:Show()
	self.shown = true
end

function Texture:Hide()
	self.shown = false
end

function Texture:IsShown()
	return self.shown
end

local Frame = {}
local FrameMeta = { __index = Frame }

local function RunScript(frame, name, ...)
	if frame.scripts[name] then
		frame.scripts[name](frame, ...)
	end
end

function Frame:GetObjectType()
	return "Frame"
end

function Frame:GetName()
	return self.name
end

function Frame:SetShown(shown)
	shown = shown and true or false
	local appeared = shown and not self.shown
	self.shown = shown
	if appeared then
		RunScript(self, "OnShow")
	end
end

function Frame:Show()
	self:SetShown(true)
end

function Frame:Hide()
	self:SetShown(false)
end

function Frame:IsShown()
	return self.shown
end

function Frame:SetScript(name, handler)
	self.scripts[name] = handler
end

function Frame:CreateTexture()
	local texture = setmetatable({ shown = true }, TextureMeta)
	self.textures[#self.textures + 1] = texture

	return texture
end

function Frame:GetParent()
	return self.parent
end

function Frame:SetParent(parent)
	self.parent = parent
end

function Frame:ClearAllPoints()
	self.points = {}
	self.filled = nil
end

function Frame:SetPoint(point, target, relativePoint, x, y)
	self.points[#self.points + 1] = {
		point = point,
		target = target,
		relativePoint = relativePoint,
		x = x or 0,
		y = y or 0,
	}
end

function Frame:SetAllPoints(target)
	self.points = {}
	self.filled = target
end

function Frame:SetSize(width, height)
	local changed = width ~= self.width or height ~= self.height
	self.width, self.height = width, height
	if changed then
		RunScript(self, "OnSizeChanged", width, height)
	end
end

function Frame:GetWidth()
	return self.filled and self.filled:GetWidth() or self.width
end

function Frame:GetHeight()
	return self.filled and self.filled:GetHeight() or self.height
end

function Frame:GetCenter()
	return self.centerX, self.centerY
end

function Frame:RegisterForClicks() end

function Frame:RegisterForDrag() end

function Frame:SetHighlightTexture() end

function Frame:SetNormalTexture() end

function Frame:EnableMouse() end

function Frame:CreateFontString()
	return setmetatable({}, TextureMeta)
end

function Frame:GetEffectiveScale()
	return 1
end

function Frame:SetFrameStrata(strata)
	self.strata = strata
end

function Frame:SetFrameLevel(level)
	self.level = level
end

function Frame:SetFixedFrameStrata() end

function Frame:SetFixedFrameLevel() end

function Frame:IsProtected()
	return self.protected, self.protected
end

function Frame:RegisterEvent(event)
	self.events[event] = true
end

function Frame:UnregisterEvent(event)
	self.events[event] = nil
end

function wow.newFrame(name, parent)
	local frame = setmetatable({
		name = name,
		parent = parent,
		shown = true,
		width = 0,
		height = 0,
		protected = false,
		points = {},
		scripts = {},
		textures = {},
		events = {},
	}, FrameMeta)

	wow.frames[#wow.frames + 1] = frame
	if name then
		_G[name] = frame
		named[#named + 1] = name
	end

	return frame
end

function wow.resize(target, width, height)
	target:SetSize(width, height)
	for _, frame in ipairs(wow.frames) do
		if frame.filled == target then
			RunScript(frame, "OnSizeChanged", width, height)
		end
	end
end

function wow.tick()
	for _, ticker in ipairs(wow.tickers) do
		if not ticker.cancelled then
			ticker.run()
		end
	end
end

function wow.install()
	for _, name in ipairs(named) do
		_G[name] = nil
	end
	named = {}

	wow.frames = {}
	wow.tickers = {}
	wow.errors = {}
	wow.inCombat = false

	local errorHandler = function(message)
		wow.errors[#wow.errors + 1] = message
	end

	_G.BoboFrames = nil
	_G.LibStub = nil
	_G.MenuUtil = nil
	_G.GameTooltip = nil
	_G.GetCursorPosition = nil
	_G.GetMinimapShape = nil
	_G.CopyTable = nil
	_G.BoboFramesDB = nil
	_G.strtrim = nil
	_G.unpack = unpack or table.unpack
	_G.UIParent = wow.newFrame("UIParent")
	_G.UIParent:SetSize(SCREEN_WIDTH, SCREEN_HEIGHT)
	_G.SlashCmdList = {}
	_G.date = os.date
	_G.C_AddOns = {
		GetAddOnMetadata = function()
			return "0.0.0"
		end,
	}
	_G.C_Timer = {
		NewTicker = function(_, run)
			local ticker = { run = run }
			function ticker:Cancel()
				self.cancelled = true
			end
			wow.tickers[#wow.tickers + 1] = ticker

			return ticker
		end,
	}

	function _G.CreateFrame(_, name, parent)
		return wow.newFrame(name, parent)
	end

	function _G.issecretvalue()
		return false
	end

	function _G.GetBuildInfo()
		return "1.60.1", "1", "", 16001
	end

	function _G.GetLocale()
		return "enUS"
	end

	function _G.InCombatLockdown()
		return wow.inCombat
	end

	function _G.geterrorhandler()
		return errorHandler
	end

	function _G.seterrorhandler(handler)
		errorHandler = handler
	end

	function _G.debugstack()
		return "stack"
	end
end

function wow.loadFile(file, addonName, ns)
	return assert(loadfile(harness.path(file)))(addonName, ns)
end

function wow.listOwnFiles()
	local files = {}
	for _, file in ipairs(harness.listTocFiles(wow.TOC)) do
		if file:find("%.lua$") and not file:find("^Libs/") then
			files[#files + 1] = file
		end
	end

	return files
end

function wow.loadApi()
	wow.install()

	local ns = {}
	for _, file in ipairs(wow.listOwnFiles()) do
		wow.loadFile(file, wow.ADDON, ns)
		if file == wow.LAST_API_FILE then
			break
		end
	end

	return ns
end

local function DeepCopy(value)
	if type(value) ~= "table" then
		return value
	end

	local copy = {}
	for key, child in pairs(value) do
		copy[key] = DeepCopy(child)
	end

	return copy
end

local function NewAceDB(saved)
	local AceDB = {}

	function AceDB:New(_, defaults)
		local db = { global = DeepCopy(defaults.global), profile = DeepCopy(defaults.profile), profiles = {} }
		db.profiles.Default = db.profile
		for key, value in pairs(saved and saved.global or {}) do
			db.global[key] = DeepCopy(value)
		end
		for name, profile in pairs(saved and saved.profiles or {}) do
			db.profiles[name] = DeepCopy(profile)
		end
		db.profile = db.profiles.Default
		wow.db = db
		db.RegisterCallback = Noop

		function db:GetCurrentProfile()
			return "Default"
		end

		return db
	end

	return AceDB
end

function wow.loadLibrary(sharedMedia, saved)
	local ns = wow.loadApi()
	local libraries = { ["AceDB-3.0"] = NewAceDB(saved), ["LibSharedMedia-3.0"] = sharedMedia }

	function _G.LibStub(name, silent)
		local library = libraries[name]
		if not library and not silent then
			error("missing library " .. name)
		end

		return library
	end

	_G.CopyTable = DeepCopy
	_G.BoboFramesDB = saved
	wow.db = nil

	function _G.strtrim(text)
		return (text:gsub("^%s+", ""):gsub("%s+$", ""))
	end

	function _G.strlenutf8(text)
		return #text
	end

	wow.loadFile("App/Migrations.lua", wow.ADDON, ns)
	wow.loadFile("App/Links.lua", wow.ADDON, ns)
	wow.loadFile("App/Store.lua", wow.ADDON, ns)
	wow.loadFile("App/Library.lua", wow.ADDON, ns)

	return ns
end

function wow.loadTransfer(saved)
	local ns = wow.loadLibrary(nil, saved)
	for _, file in ipairs({ "ColorText", "Json", "Base64", "Transfer" }) do
		wow.loadFile("App/" .. file .. ".lua", wow.ADDON, ns)
	end
	ns.Store.Open()

	return ns
end

function wow.loadMovers(saved)
	local ns = wow.loadLibrary(nil, saved)
	wow.loadFile("App/Movers.lua", wow.ADDON, ns)
	ns.Store.Open()
	ns.Store.OnPanelsChanged = ns.Movers.Refresh
	ns.Store:Rebuild()

	return ns
end

function wow.loadAboutOptions()
	local ns = wow.loadApi()
	ns.AboutHeader = { TYPE = "AboutHeader" }
	wow.loadFile("App/AboutOptions.lua", wow.ADDON, ns)

	return ns
end

function wow.loadMinimapButton(settings, shape)
	local ns = wow.loadLibrary()
	local minimap = { toggles = 0, refreshes = 0, cursorX = 0, cursorY = 0, menu = {} }

	_G.Minimap = wow.newFrame("Minimap")
	_G.Minimap:SetSize(140, 140)
	_G.Minimap.centerX, _G.Minimap.centerY = 1000, 900
	_G.GameTooltip = setmetatable({}, {
		__index = function()
			return Noop
		end,
	})

	function _G.GetCursorPosition()
		return minimap.cursorX, minimap.cursorY
	end

	_G.GetMinimapShape = shape and function()
		return shape
	end

	_G.MenuUtil = {
		CreateContextMenu = function(owner, build)
			local menu = { CreateTitle = Noop }
			function menu:CreateButton(text, run)
				minimap.menu[text] = run
			end
			build(owner, menu)
		end,
	}

	ns.Editor = {
		Toggle = function()
			minimap.toggles = minimap.toggles + 1
		end,
		Refresh = function()
			minimap.refreshes = minimap.refreshes + 1
		end,
	}

	wow.loadFile("App/GeneralOptions.lua", wow.ADDON, ns)
	wow.loadFile("App/MinimapButton.lua", wow.ADDON, ns)
	ns.Store.Open()
	for key, value in pairs(settings or {}) do
		ns.Store.GetMinimapSettings()[key] = value
	end
	ns.MinimapButton.Create()
	minimap.button = _G.BoboFramesMinimapButton

	return ns, minimap
end

return wow
