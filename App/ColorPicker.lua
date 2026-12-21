local _, ns = ...

local ColorText = ns.ColorText

local ColorPicker = {}
ns.ColorPicker = ColorPicker

local WINDOW_NAME = "BoboFramesColorPicker"
local WIDTH, HEIGHT = 344, 330
local LEFT = 24
local FIELD_LEFT = 84
local CHANNELS = { "r", "g", "b" }
local CHANNEL_NAMES = { r = "R", g = "G", b = "B" }
local THUMBS = "Interface\\Buttons\\UI-ColorPicker-Buttons"
local TOLERANCE = 0.002

local WINDOW_BACKDROP = {
	bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
	edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
	tile = true,
	tileSize = 32,
	edgeSize = 32,
	insets = { left = 11, right = 12, top = 12, bottom = 11 },
}

local SLIDER_BACKDROP = {
	bgFile = "Interface\\Buttons\\UI-SliderBar-Background",
	edgeFile = "Interface\\Buttons\\UI-SliderBar-Border",
	tile = true,
	tileSize = 8,
	edgeSize = 8,
	insets = { left = 3, right = 3, top = 6, bottom = 6 },
}

local window, current, original, owner, onChange, onDone
local updating = false

local function Copy(color)
	return { r = color.r, g = color.g, b = color.b, a = color.a or 1 }
end

local function Refresh(fromWheel)
	updating = true

	if not fromWheel then
		window.selector:SetColorRGB(current.r, current.g, current.b)
	end
	window.slider:SetValue(current.a * 100)
	for _, channel in ipairs(CHANNELS) do
		window.boxes[channel]:SetText(ColorText.FormatByte(current[channel]))
	end
	window.opacityBox:SetText(ColorText.FormatPercent(current.a))
	window.hexBox:SetText(ColorText.FormatHex(current))
	window.hexBox:SetCursorPosition(0)
	window.newSwatch:SetColorTexture(current.r, current.g, current.b, current.a)

	updating = false
end

local function Apply(changes, fromWheel)
	for channel, value in pairs(changes) do
		current[channel] = value
	end
	Refresh(fromWheel)

	if onChange then
		onChange(Copy(current))
	end
end

local function Finish(color)
	local done = onDone
	owner, onChange, onDone = nil, nil, nil
	window:Hide()

	if done then
		done(Copy(color))
	end
	ns.Editor.Refresh()
end

local function CommitBoxes()
	for _, channel in ipairs(CHANNELS) do
		window.boxes[channel]:ClearFocus()
	end
	window.opacityBox:ClearFocus()
	window.hexBox:ClearFocus()
end

local function IsSameColor(r, g, b)
	return math.abs(r - current.r) < TOLERANCE
		and math.abs(g - current.g) < TOLERANCE
		and math.abs(b - current.b) < TOLERANCE
end

local function CreateLabel(text, x, y)
	local label = window:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	label:SetPoint("TOPLEFT", x, y)
	label:SetText(text)

	return label
end

local function CreateHint(text, anchor)
	local hint = window:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
	hint:SetPoint("LEFT", anchor, "RIGHT", 8, 0)
	hint:SetText(text)

	return hint
end

local function CreateBox(width, maxLetters, x, y, commit)
	local box = CreateFrame("EditBox", nil, window, "InputBoxTemplate")
	box:SetSize(width, 20)
	box:SetPoint("TOPLEFT", x, y)
	box:SetAutoFocus(false)
	box:SetMaxLetters(maxLetters)
	box:SetScript("OnEnterPressed", function(self)
		self:ClearFocus()
	end)
	box:SetScript("OnEscapePressed", function(self)
		self.reverting = true
		self:ClearFocus()
	end)
	box:SetScript("OnEditFocusLost", function(self)
		self:HighlightText(0, 0)
		local changes = not self.reverting and commit(self:GetText())
		self.reverting = nil
		if changes then
			Apply(changes)
		else
			Refresh()
		end
	end)

	return box
end

local function CreateSelector()
	local selector = CreateFrame("ColorSelect", nil, window)
	selector:SetSize(184, 128)
	selector:SetPoint("TOPLEFT", LEFT, -44)

	local wheel = selector:CreateTexture(nil, "ARTWORK")
	wheel:SetSize(128, 128)
	wheel:SetPoint("TOPLEFT")
	selector:SetColorWheelTexture(wheel)

	selector:SetColorWheelThumbTexture(THUMBS)
	local wheelThumb = selector:GetColorWheelThumbTexture()
	wheelThumb:SetSize(10, 10)
	wheelThumb:SetTexCoord(0, 0.15625, 0, 0.625)

	local value = selector:CreateTexture(nil, "ARTWORK")
	value:SetSize(32, 128)
	value:SetPoint("LEFT", wheel, "RIGHT", 24, 0)
	selector:SetColorValueTexture(value)

	selector:SetColorValueThumbTexture(THUMBS)
	local valueThumb = selector:GetColorValueThumbTexture()
	valueThumb:SetSize(48, 14)
	valueThumb:SetTexCoord(0.25, 1, 0, 0.875)

	selector:SetScript("OnColorSelect", function(_, r, g, b)
		if not updating and not IsSameColor(r, g, b) then
			Apply({ r = r, g = g, b = b }, true)
		end
	end)

	return selector
end

local function CreateSwatch(text, y)
	local label = window:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
	label:SetPoint("TOPLEFT", 228, y)
	label:SetText(text)

	local checkers = window:CreateTexture(nil, "ARTWORK")
	checkers:SetSize(92, 40)
	checkers:SetPoint("TOPLEFT", label, "BOTTOMLEFT", 0, -4)
	checkers:SetAtlas("colorpicker-checkerboard")

	local swatch = window:CreateTexture(nil, "OVERLAY")
	swatch:SetAllPoints(checkers)

	return swatch
end

local function CreateSlider(x, y)
	local slider = CreateFrame("Slider", nil, window, "BackdropTemplate")
	slider:SetOrientation("HORIZONTAL")
	slider:SetSize(150, 15)
	slider:SetPoint("TOPLEFT", x, y)
	slider:SetHitRectInsets(0, 0, -6, -6)
	slider:SetBackdrop(SLIDER_BACKDROP)
	slider:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
	slider:SetMinMaxValues(0, 100)
	slider:SetValueStep(1)
	slider:SetScript("OnValueChanged", function(_, value)
		if not updating then
			Apply({ a = math.floor(value + 0.5) / 100 })
		end
	end)

	return slider
end

local function CreateButton(text, point, x, onClick)
	local button = CreateFrame("Button", nil, window, "UIPanelButtonTemplate")
	button:SetSize(142, 22)
	button:SetPoint(point, x, 20)
	button:SetText(text)
	button:SetScript("OnClick", onClick)

	return button
end

local function CreateChannelBoxes(y)
	local boxes = {}
	for index, channel in ipairs(CHANNELS) do
		local x = LEFT + (index - 1) * 72
		CreateLabel(CHANNEL_NAMES[channel], x, y - 4)
		boxes[channel] = CreateBox(40, 3, x + 22, y, function(text)
			local value = ColorText.ParseByte(text)
			return value and { [channel] = value }
		end)
	end
	CreateHint("0 to 255", boxes.b)

	return boxes
end

local function Build()
	window = CreateFrame("Frame", WINDOW_NAME, UIParent, "BackdropTemplate")
	window:Hide()
	window:SetSize(WIDTH, HEIGHT)
	window:SetPoint("CENTER")
	window:SetBackdrop(WINDOW_BACKDROP)
	window:SetFrameStrata("FULLSCREEN_DIALOG")
	window:SetToplevel(true)
	window:SetClampedToScreen(true)
	window:EnableMouse(true)
	window:SetMovable(true)
	window:RegisterForDrag("LeftButton")
	window:SetScript("OnDragStart", window.StartMoving)
	window:SetScript("OnDragStop", window.StopMovingOrSizing)
	window:EnableKeyboard(true)
	window:SetScript("OnKeyDown", function(self, key)
		local closes = GetBindingFromClick(key) == "TOGGLEGAMEMENU"
		self:SetPropagateKeyboardInput(not closes)
		if closes then
			Finish(original)
		end
	end)

	local title = window:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
	title:SetPoint("TOP", 0, -18)
	title:SetText("Color")

	window.selector = CreateSelector()
	window.newSwatch = CreateSwatch("New", -44)
	window.oldSwatch = CreateSwatch("Old", -108)

	window.boxes = CreateChannelBoxes(-186)

	CreateLabel("Opacity", LEFT, -220)
	window.slider = CreateSlider(FIELD_LEFT, -219)
	window.opacityBox = CreateBox(44, 6, 250, -216, function(text)
		local value = ColorText.ParsePercent(text)
		return value and { a = value }
	end)
	CreateHint("%", window.opacityBox)

	CreateLabel("Hex", LEFT, -250)
	window.hexBox = CreateBox(84, 9, FIELD_LEFT + 6, -246, ColorText.ParseHex)
	CreateHint("RRGGBBAA, opacity last", window.hexBox)

	CreateButton("OK", "BOTTOMLEFT", LEFT, function()
		CommitBoxes()
		Finish(current)
	end)
	CreateButton("Cancel", "BOTTOMRIGHT", -LEFT, function()
		Finish(original)
	end)
end

function ColorPicker.IsOpen()
	return window ~= nil and window:IsShown()
end

function ColorPicker.Open(color, newOwner, changed, done)
	if ColorPicker.IsOpen() then
		Finish(current)
	end
	if not window then
		Build()
	end

	original, current = Copy(color), Copy(color)
	owner, onChange, onDone = newOwner, changed, done

	window.oldSwatch:SetColorTexture(original.r, original.g, original.b, original.a)
	Refresh()
	window:Show()
	window:Raise()
end

function ColorPicker.Close(closingOwner)
	if ColorPicker.IsOpen() and owner == closingOwner then
		owner, onChange, onDone = nil, nil, nil
		window:Hide()
	end
end
