local _, ns = ...

local AceGUI = LibStub("AceGUI-3.0")

local TYPE, VERSION = "BoboFramesColorSwatch", 1
local SWATCH_TEXTURE = 130939
local CHECKERS_TEXTURE = 188523

ns.ColorSwatch = { TYPE = TYPE }

local function Report(widget, event, color)
	local alpha = widget.hasAlpha and color.a or 1
	widget:SetColor(color.r, color.g, color.b, alpha)
	widget:Fire(event, color.r, color.g, color.b, alpha)
end

local function OnClick(frame)
	local widget = frame.obj
	AceGUI:ClearFocus()
	if widget.disabled then
		return
	end

	ns.ColorPicker.Open({ r = widget.r, g = widget.g, b = widget.b, a = widget.a }, widget, function(color)
		Report(widget, "OnValueChanged", color)
	end, function(color)
		Report(widget, "OnValueConfirmed", color)
	end)
end

local methods = {}

function methods:OnAcquire()
	self:SetHeight(24)
	self:SetWidth(200)
	self:SetHasAlpha(false)
	self:SetColor(0, 0, 0, 1)
	self:SetDisabled(nil)
	self:SetLabel(nil)
end

function methods:OnRelease()
	ns.ColorPicker.Close(self)
end

function methods:SetLabel(text)
	self.text:SetText(text)
end

function methods:SetColor(r, g, b, a)
	self.r, self.g, self.b, self.a = r, g, b, a or 1
	self.colorSwatch:SetVertexColor(r, g, b, self.a)
end

function methods:SetHasAlpha(hasAlpha)
	self.hasAlpha = hasAlpha
end

function methods:SetDisabled(disabled)
	self.disabled = disabled
	if disabled then
		self.frame:Disable()
		self.text:SetTextColor(0.5, 0.5, 0.5)
	else
		self.frame:Enable()
		self.text:SetTextColor(1, 1, 1)
	end
end

local function Constructor()
	local frame = CreateFrame("Button", nil, UIParent)
	frame:Hide()
	frame:EnableMouse(true)
	frame:SetScript("OnEnter", function(self)
		self.obj:Fire("OnEnter")
	end)
	frame:SetScript("OnLeave", function(self)
		self.obj:Fire("OnLeave")
	end)
	frame:SetScript("OnClick", OnClick)

	local colorSwatch = frame:CreateTexture(nil, "OVERLAY")
	colorSwatch:SetSize(19, 19)
	colorSwatch:SetTexture(SWATCH_TEXTURE)
	colorSwatch:SetPoint("LEFT")

	local border = frame:CreateTexture(nil, "BACKGROUND")
	border:SetSize(16, 16)
	border:SetColorTexture(1, 1, 1)
	border:SetPoint("CENTER", colorSwatch)

	local checkers = frame:CreateTexture(nil, "BACKGROUND")
	checkers:SetSize(14, 14)
	checkers:SetTexture(CHECKERS_TEXTURE)
	checkers:SetTexCoord(0.25, 0, 0.5, 0.25)
	checkers:SetDesaturated(true)
	checkers:SetVertexColor(1, 1, 1, 0.75)
	checkers:SetPoint("CENTER", colorSwatch)

	local text = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	text:SetHeight(24)
	text:SetJustifyH("LEFT")
	text:SetTextColor(1, 1, 1)
	text:SetPoint("LEFT", colorSwatch, "RIGHT", 2, 0)
	text:SetPoint("RIGHT")

	local widget = { colorSwatch = colorSwatch, text = text, frame = frame, type = TYPE }
	for name, method in pairs(methods) do
		widget[name] = method
	end

	return AceGUI:RegisterAsWidget(widget)
end

AceGUI:RegisterWidgetType(TYPE, Constructor, VERSION)
