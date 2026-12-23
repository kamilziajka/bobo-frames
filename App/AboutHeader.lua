local _, ns = ...

local AceGUI = LibStub("AceGUI-3.0")

local TYPE, VERSION = "BoboFramesAboutHeader", 1
local ICON_SIZE = 32
local TEXT_GAP = 8
local INTRO_GAP = 24
local BOTTOM_SPACE = 8

ns.AboutHeader = { TYPE = TYPE }

local function UpdateLayout(widget, width)
	local textWidth = math.max(widget.name:GetStringWidth(), widget.version:GetStringWidth())
	widget.intro:SetWidth(math.max(1, width - ICON_SIZE - TEXT_GAP - textWidth - INTRO_GAP))
	widget:SetHeight(math.max(ICON_SIZE, widget.intro:GetStringHeight()) + BOTTOM_SPACE)
end

local methods = {}

function methods:OnAcquire()
	self:SetWidth(400)
	self:SetText("")
end

function methods:OnWidthSet(width)
	UpdateLayout(self, width)
end

function methods:SetText(text)
	self.intro:SetText(text)
	UpdateLayout(self, self.frame.width or self.frame:GetWidth())
end

function methods:SetFontObject(font)
	self.intro:SetFontObject(font)
	UpdateLayout(self, self.frame.width or self.frame:GetWidth())
end

local function Constructor()
	local frame = CreateFrame("Frame", nil, UIParent)
	frame:Hide()

	local icon = frame:CreateTexture(nil, "ARTWORK")
	icon:SetSize(ICON_SIZE, ICON_SIZE)
	icon:SetTexture(ns.icon)
	icon:SetPoint("TOPRIGHT")

	local name = frame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	name:SetPoint("TOPRIGHT", icon, "TOPLEFT", -TEXT_GAP, -2)
	name:SetText("Bobo Frames")

	local version = frame:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
	version:SetPoint("BOTTOMRIGHT", icon, "BOTTOMLEFT", -TEXT_GAP, 2)
	version:SetText("Version " .. ns.version)

	local intro = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	intro:SetPoint("TOPLEFT")
	intro:SetJustifyH("LEFT")
	intro:SetJustifyV("TOP")

	local widget = { name = name, version = version, intro = intro, frame = frame, type = TYPE }
	for method, run in pairs(methods) do
		widget[method] = run
	end

	return AceGUI:RegisterAsWidget(widget)
end

AceGUI:RegisterWidgetType(TYPE, Constructor, VERSION)
