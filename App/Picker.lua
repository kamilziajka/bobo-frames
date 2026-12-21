local _, ns = ...

local Picker = {}
ns.Picker = Picker

local FRAME_NAME = "BoboFramesPicker"
local OWN_FRAMES = "^BoboFrames"
local CHECK_INTERVAL = 0.1
local FULLSCREEN_SHARE = 0.9
local HINT = "Click to choose this frame. Scroll to reach the frames around it. Right-click to cancel."
local NOTHING_FOUND = "Point at a frame"

local window
local callback
local candidates = {}
local selected = 1
local pinnedPath

local function FindPath(frame)
	local name = frame:GetName()
	if name and _G[name] == frame then
		return name
	end

	local parent, key = frame:GetParent(), frame:GetParentKey()
	if not parent or not key or key == "" or key:find(".", 1, true) or parent[key] ~= frame then
		return nil
	end

	local parentPath = FindPath(parent)
	return parentPath and (parentPath .. "." .. key)
end

local function GetArea(frame)
	local scale = frame:GetEffectiveScale()
	return frame:GetWidth() * frame:GetHeight() * scale * scale
end

local function Inspect(frame, maximumArea)
	if frame:IsForbidden() or not frame:IsVisible() or not frame:IsMouseOver() then
		return nil
	end

	local area = GetArea(frame)
	if area <= 0 or area >= maximumArea then
		return nil
	end

	local path = FindPath(frame)
	if path and not path:find(OWN_FRAMES) then
		return { frame = frame, path = path, area = area }
	end
end

local function SortByArea(first, second)
	if first.area == second.area then
		return first.path < second.path
	end

	return first.area < second.area
end

local function FindCandidates()
	local found = {}
	local maximumArea = GetArea(UIParent) * FULLSCREEN_SHARE

	local frame = EnumerateFrames()
	while frame do
		local inspected, candidate = pcall(Inspect, frame, maximumArea)
		if inspected and candidate then
			found[#found + 1] = candidate
		end
		frame = EnumerateFrames(frame)
	end
	table.sort(found, SortByArea)

	return found
end

local function ShowSelection()
	local candidate = candidates[selected]

	window.highlight:ClearAllPoints()
	window.highlight:SetShown(candidate ~= nil)
	if candidate then
		window.highlight:SetAllPoints(candidate.frame)
		window.title:SetText(("%s (%d of %d)"):format(candidate.path, selected, #candidates))
	else
		window.title:SetText(NOTHING_FOUND)
	end
end

local function Refresh()
	candidates = FindCandidates()
	selected = 1

	for index, candidate in ipairs(candidates) do
		if candidate.path == pinnedPath then
			selected = index
		end
	end
	if not candidates[selected] or candidates[selected].path ~= pinnedPath then
		pinnedPath = nil
	end

	ShowSelection()
end

local function OnUpdate(self, elapsed)
	self.elapsed = self.elapsed + elapsed
	if self.elapsed < CHECK_INTERVAL then
		return
	end
	self.elapsed = 0

	local x, y = GetCursorPosition()
	if x ~= self.lastX or y ~= self.lastY then
		self.lastX, self.lastY = x, y
		Refresh()
	end
end

local function OnMouseWheel(_, direction)
	if #candidates == 0 then
		return
	end

	selected = math.max(1, math.min(#candidates, selected + direction))
	pinnedPath = candidates[selected].path
	ShowSelection()
end

local function Finish(path)
	local finished = callback
	Picker.Stop()

	if finished then
		finished(path)
	end
end

local function OnClick(_, button)
	if button == "RightButton" then
		Finish(nil)
		return
	end

	Refresh()
	if candidates[selected] then
		Finish(candidates[selected].path)
	end
end

local function CreateWindow()
	local frame = CreateFrame("Button", FRAME_NAME, UIParent)
	frame:Hide()
	frame:SetAllPoints(UIParent)
	frame:SetFrameStrata("TOOLTIP")
	frame:EnableMouseWheel(true)
	frame:RegisterForClicks("LeftButtonUp", "RightButtonUp")

	local highlight = CreateFrame("Frame", nil, frame)
	local tint = highlight:CreateTexture(nil, "OVERLAY")
	tint:SetAllPoints()
	tint:SetColorTexture(0.2, 1, 0.4, 0.3)
	frame.highlight = highlight

	frame.title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	frame.title:SetPoint("TOP", frame, "TOP", 0, -90)

	local hint = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	hint:SetPoint("TOP", frame.title, "BOTTOM", 0, -8)
	hint:SetText(HINT)

	local shade = frame:CreateTexture(nil, "BACKGROUND")
	shade:SetColorTexture(0, 0, 0, 0.8)
	shade:SetPoint("TOP", frame.title, "TOP", 0, 12)
	shade:SetPoint("LEFT", hint, "LEFT", -16, 0)
	shade:SetPoint("RIGHT", hint, "RIGHT", 16, 0)
	shade:SetPoint("BOTTOM", hint, "BOTTOM", 0, -12)

	frame:SetScript("OnUpdate", OnUpdate)
	frame:SetScript("OnMouseWheel", OnMouseWheel)
	frame:SetScript("OnClick", OnClick)
	frame:SetScript("OnHide", function()
		Finish(nil)
	end)
	tinsert(UISpecialFrames, FRAME_NAME)

	return frame
end

function Picker.Start(onFinished)
	window = window or CreateWindow()
	callback = onFinished
	candidates = {}
	selected = 1
	pinnedPath = nil
	window.elapsed = 0
	window.lastX, window.lastY = nil, nil
	ShowSelection()
	window:Show()
end

function Picker.Stop()
	callback = nil

	if window then
		window.highlight:ClearAllPoints()
		window:Hide()
	end
end

function Picker.IsActive()
	return callback ~= nil
end
