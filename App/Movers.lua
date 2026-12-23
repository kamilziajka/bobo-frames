local _, ns = ...

local Store = ns.Store

local Movers = {}
ns.Movers = Movers

local MINIMUM_SIZE = 4
local GRIP_SIZE = 16

local movers = {}
local active = false

local function Round(value)
	return math.floor(value + 0.5)
end

local function GetCursor(scale)
	local x, y = GetCursorPosition()

	return x / scale, y / scale
end

local function GetShare(point, startSide, endSide)
	if point:find(startSide) then
		return 0
	elseif point:find(endSide) then
		return 1
	end

	return 0.5
end

local function GetMoveChanges(start, deltaX, deltaY)
	return {
		anchor = {
			x = Round(start.anchor.x + deltaX),
			y = Round(start.anchor.y + deltaY),
		},
	}
end

local function GetResizeChanges(start, deltaX, deltaY)
	local changes = { anchor = {} }
	local anchor, point = start.anchor, start.anchor.point

	if start.widthSource == "target" then
		changes.extraWidth = Round(start.extraWidth + deltaX)
		changes.anchor.x = anchor.x + (changes.extraWidth - start.extraWidth) / 2
	elseif start.widthSource == "value" then
		changes.width = math.max(MINIMUM_SIZE, Round(start.width + deltaX))
		changes.anchor.x = Round(anchor.x + (changes.width - start.width) * GetShare(point, "LEFT", "RIGHT"))
	end

	if start.heightSource == "target" then
		changes.extraHeight = Round(start.extraHeight - deltaY)
		changes.anchor.y = anchor.y - (changes.extraHeight - start.extraHeight) / 2
	elseif start.heightSource == "value" then
		changes.height = math.max(MINIMUM_SIZE, Round(start.height - deltaY))
		changes.anchor.y = Round(anchor.y - (changes.height - start.height) * GetShare(point, "TOP", "BOTTOM"))
	end

	return changes
end

local function StopDrag(mover)
	if mover.drag then
		mover.drag = nil
		mover:SetScript("OnUpdate", nil)
		ns.Editor.Refresh()
	end
end

local function UpdateDrag(mover)
	local drag = mover.drag
	local x, y = GetCursor(drag.scale)
	if x == drag.lastX and y == drag.lastY then
		return
	end
	drag.lastX, drag.lastY = x, y

	local problem = Store.ChangePanel(mover.id, drag.getChanges(drag.start, x - drag.x, y - drag.y))
	if problem then
		StopDrag(mover)
		ns:Print(problem .. ".")
	end
end

local function StartDrag(mover, getChanges)
	local scale = Store.GetPanel(mover.id):GetFrame():GetEffectiveScale()
	local x, y = GetCursor(scale)
	mover.drag = {
		scale = scale,
		getChanges = getChanges,
		start = Store.GetFullDefinition(mover.id),
		x = x,
		y = y,
		lastX = x,
		lastY = y,
	}
	mover:SetScript("OnUpdate", UpdateDrag)
end

local function CreateMover()
	local mover = CreateFrame("Frame", nil, UIParent)
	mover:SetFrameStrata("HIGH")
	mover:EnableMouse(true)

	local tint = mover:CreateTexture(nil, "BACKGROUND")
	tint:SetAllPoints()
	tint:SetColorTexture(0.2, 0.6, 1, 0.25)

	mover.label = mover:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	mover.label:SetPoint("CENTER")

	mover:SetScript("OnMouseDown", function(self, button)
		if button == "LeftButton" then
			ns.Editor.SelectPanel(self.id)
			StartDrag(self, GetMoveChanges)
		end
	end)
	mover:SetScript("OnMouseUp", StopDrag)
	mover:SetScript("OnHide", StopDrag)

	local grip = CreateFrame("Button", nil, mover)
	grip:SetSize(GRIP_SIZE, GRIP_SIZE)
	grip:SetPoint("BOTTOMRIGHT")
	grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
	grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
	grip:SetScript("OnMouseDown", function(_, button)
		if button == "LeftButton" then
			ns.Editor.SelectPanel(mover.id)
			StartDrag(mover, GetResizeChanges)
		end
	end)
	grip:SetScript("OnMouseUp", function()
		StopDrag(mover)
	end)

	return mover
end

function Movers.Refresh()
	local used = 0

	if active then
		for _, id in ipairs(Store.ListPanels()) do
			local panel = Store.GetPanel(id)
			if panel and not panel:IsWaiting() and not Store.IsPanelLocked(id) then
				used = used + 1
				movers[used] = movers[used] or CreateMover()

				local mover = movers[used]
				StopDrag(mover)
				mover.id = id
				mover.label:SetText(id)
				mover:ClearAllPoints()
				mover:SetAllPoints(panel:GetFrame())
				mover:Show()
			end
		end
	end

	for index = used + 1, #movers do
		movers[index]:Hide()
		movers[index]:ClearAllPoints()
	end
end

function Movers.SetActive(value)
	active = value
	Movers.Refresh()
end
