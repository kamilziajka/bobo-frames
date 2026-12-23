local _, ns = ...

local Store = ns.Store

local MinimapButton = {}
ns.MinimapButton = MinimapButton

local FRAME_NAME = "BoboFramesMinimapButton"
local TITLE = "Bobo Frames"
local BUTTON_SIZE, ICON_SIZE, BACKGROUND_SIZE, RING_SIZE = 31, 18, 24, 50
local EDGE_DISTANCE = 5
local ICON_CROP = 0.05

local button
local dragging = false

local function GetOffsets(angle)
	local x, y = math.cos(math.rad(angle)), math.sin(math.rad(angle))
	if GetMinimapShape and GetMinimapShape() ~= "ROUND" then
		local longest = math.max(math.abs(x), math.abs(y))
		x, y = x / longest, y / longest
	end

	return x * (Minimap:GetWidth() / 2 + EDGE_DISTANCE), y * (Minimap:GetHeight() / 2 + EDGE_DISTANCE)
end

local function Place()
	local x, y = GetOffsets(Store.GetMinimapSettings().angle)
	button:ClearAllPoints()
	button:SetPoint("CENTER", Minimap, "CENTER", x, y)
end

local function FollowCursor()
	local scale = Minimap:GetEffectiveScale()
	local cursorX, cursorY = GetCursorPosition()
	local centerX, centerY = Minimap:GetCenter()
	local angle = math.deg(math.atan2(cursorY / scale - centerY, cursorX / scale - centerX))
	Store.GetMinimapSettings().angle = angle % 360
	Place()
end

local function StopDragging(self)
	dragging = false
	self:SetScript("OnUpdate", nil)
end

local function StartDragging(self)
	dragging = true
	GameTooltip:Hide()
	self:SetScript("OnUpdate", FollowCursor)
end

local function ShowTooltip(self)
	if dragging then
		return
	end

	GameTooltip:SetOwner(self, "ANCHOR_LEFT")
	GameTooltip:AddLine(TITLE)
	GameTooltip:AddLine("Left-click to open or close the editor.", 1, 1, 1)
	GameTooltip:AddLine("Right-click for the menu.", 1, 1, 1)
	GameTooltip:AddLine("Drag to move this button.", 1, 1, 1)
	GameTooltip:Show()
end

local function HideTooltip()
	GameTooltip:Hide()
end

local function HideFromMenu()
	MinimapButton.SetShown(false)
	ns.Editor.Refresh()
	ns:Print("minimap button hidden. To bring it back, type /bobo and open General.")
end

local function OnClick(self, mouseButton)
	if mouseButton == "RightButton" then
		GameTooltip:Hide()
		MenuUtil.CreateContextMenu(self, function(_, menu)
			menu:CreateTitle(TITLE)
			menu:CreateButton("Hide minimap button", HideFromMenu)
		end)
	else
		ns.Editor.Toggle()
	end
end

local function AddTextures()
	local background = button:CreateTexture(nil, "BACKGROUND")
	background:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
	background:SetSize(BACKGROUND_SIZE, BACKGROUND_SIZE)
	background:SetPoint("CENTER")

	local icon = button:CreateTexture(nil, "ARTWORK")
	icon:SetTexture(ns.icon)
	icon:SetTexCoord(ICON_CROP, 1 - ICON_CROP, ICON_CROP, 1 - ICON_CROP)
	icon:SetSize(ICON_SIZE, ICON_SIZE)
	icon:SetPoint("CENTER")

	local ring = button:CreateTexture(nil, "OVERLAY")
	ring:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
	ring:SetSize(RING_SIZE, RING_SIZE)
	ring:SetPoint("TOPLEFT")

	button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
end

function MinimapButton.Create()
	button = CreateFrame("Button", FRAME_NAME, Minimap)
	button:SetSize(BUTTON_SIZE, BUTTON_SIZE)
	button:SetFrameStrata("MEDIUM")
	button:SetFrameLevel(8)
	button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	button:RegisterForDrag("LeftButton")
	AddTextures()

	button:SetScript("OnClick", OnClick)
	button:SetScript("OnEnter", ShowTooltip)
	button:SetScript("OnLeave", HideTooltip)
	button:SetScript("OnDragStart", StartDragging)
	button:SetScript("OnDragStop", StopDragging)
	button:SetScript("OnHide", StopDragging)

	Place()
	button:SetShown(MinimapButton.IsShown())
end

function MinimapButton.IsShown()
	return not Store.GetMinimapSettings().hide
end

function MinimapButton.SetShown(shown)
	Store.GetMinimapSettings().hide = not shown
	button:SetShown(shown)
end
