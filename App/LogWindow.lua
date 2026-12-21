local _, ns = ...

local WINDOW_NAME = "BoboFramesLogWindow"
local WIDTH, HEIGHT = 640, 420
local TEXT_WIDTH = 590

local window

local function Refresh()
	window.editBox:SetText((ns.Log.GetText():gsub("|", "||")))
end

local function CreateButton(label, onClick)
	local button = CreateFrame("Button", nil, window, "UIPanelButtonTemplate")
	button:SetSize(100, 22)
	button:SetText(label)
	button:SetScript("OnClick", onClick)

	return button
end

local function CreateEditBox()
	local scroll = CreateFrame("ScrollFrame", WINDOW_NAME .. "Scroll", window, "UIPanelScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", 12, -32)
	scroll:SetPoint("BOTTOMRIGHT", -34, 42)

	local editBox = CreateFrame("EditBox", nil, scroll)
	editBox:SetMultiLine(true)
	editBox:SetAutoFocus(false)
	editBox:SetFontObject(ChatFontNormal)
	editBox:SetWidth(TEXT_WIDTH)
	editBox:SetScript("OnEscapePressed", function()
		window:Hide()
	end)
	editBox:SetScript("OnTextChanged", function(_, isUserInput)
		if isUserInput then
			Refresh()
		end
	end)
	scroll:SetScrollChild(editBox)

	return editBox
end

local function CreateWindow()
	window = CreateFrame("Frame", WINDOW_NAME, UIParent, "BasicFrameTemplateWithInset")
	window:Hide()
	window:SetSize(WIDTH, HEIGHT)
	window:SetPoint("CENTER")
	window:SetFrameStrata("DIALOG")
	window:SetClampedToScreen(true)
	window:EnableMouse(true)
	window:SetMovable(true)
	window:RegisterForDrag("LeftButton")
	window:SetScript("OnDragStart", window.StartMoving)
	window:SetScript("OnDragStop", window.StopMovingOrSizing)
	window:SetScript("OnShow", Refresh)
	table.insert(UISpecialFrames, WINDOW_NAME)

	local title = window:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	title:SetPoint("TOP", 0, -5)
	title:SetText("Bobo Frames log")

	window.editBox = CreateEditBox()

	local selectAll = CreateButton("Select all", function()
		window.editBox:SetFocus()
		window.editBox:HighlightText()
	end)
	selectAll:SetPoint("BOTTOMLEFT", 12, 12)

	local clear = CreateButton("Clear", ns.Log.Clear)
	clear:SetPoint("LEFT", selectAll, "RIGHT", 8, 0)

	local hint = window:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	hint:SetPoint("LEFT", clear, "RIGHT", 12, 0)
	hint:SetText("Select all, then press Ctrl+C to copy")

	ns.Log.OnChange = function()
		if window:IsShown() and not window.editBox:HasFocus() then
			Refresh()
		end
	end
end

function ns:ToggleLogWindow()
	if not window then
		CreateWindow()
	end

	window:SetShown(not window:IsShown())
end
