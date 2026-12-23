local _, ns = ...

local AceGUI = LibStub("AceGUI-3.0")

local TYPE, VERSION = "BoboFramesHelpBox", 1
local ICON = "Interface\\FriendsFrame\\InformationIcon"
local ICON_SIZE = 16
local TITLE_HEIGHT, PADDING, BOTTOM_GAP = 18, 10, 3
local BACKDROP = {
	bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
	edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
	tile = true,
	tileSize = 16,
	edgeSize = 16,
	insets = { left = 3, right = 3, top = 5, bottom = 3 },
}

ns.HelpBox = { TYPE = TYPE }

local function UpdateHeight(widget)
	local height = TITLE_HEIGHT + PADDING + widget.text:GetStringHeight() + PADDING + BOTTOM_GAP
	widget.frame.height = height
	widget.frame:SetHeight(height)
end

local methods = {}

function methods:OnAcquire()
	self:SetText("")
	self:SetWidth(300)
end

function methods:OnWidthSet(width)
	self.text:SetWidth(math.max(width - 2 * PADDING - 1, 1))
	UpdateHeight(self)
end

function methods:SetText(text)
	self.text:SetText(text)
	UpdateHeight(self)
end

function methods:SetFontObject(font)
	self.text:SetFontObject(font)
	UpdateHeight(self)
end

local function Constructor()
	local frame = CreateFrame("Frame", nil, UIParent)
	frame:Hide()

	local icon = frame:CreateTexture(nil, "ARTWORK")
	icon:SetTexture(ICON)
	icon:SetSize(ICON_SIZE, ICON_SIZE)
	icon:SetPoint("TOPLEFT", 12, 0)

	local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	title:SetText("Help")
	title:SetTextColor(0.45, 0.75, 1)
	title:SetPoint("LEFT", icon, "RIGHT", 4, 0)

	local box = CreateFrame("Frame", nil, frame, "BackdropTemplate")
	box:SetPoint("TOPLEFT", 0, -TITLE_HEIGHT)
	box:SetPoint("BOTTOMRIGHT", -1, BOTTOM_GAP)
	box:SetBackdrop(BACKDROP)
	box:SetBackdropColor(0.05, 0.16, 0.3, 0.5)
	box:SetBackdropBorderColor(0.2, 0.5, 0.85)

	local text = box:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	text:SetPoint("TOPLEFT", PADDING, -PADDING)
	text:SetJustifyH("LEFT")
	text:SetJustifyV("TOP")
	text:SetSpacing(2)

	local widget = { text = text, frame = frame, type = TYPE }
	for name, method in pairs(methods) do
		widget[name] = method
	end

	return AceGUI:RegisterAsWidget(widget)
end

AceGUI:RegisterWidgetType(TYPE, Constructor, VERSION)
