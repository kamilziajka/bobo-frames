local _, ns = ...

local SOLID_TEXTURE = "Interface\\Buttons\\WHITE8X8"

local Engine = {}
ns.Engine = Engine

local FRAME_NAME = "BoboFramesPanel"

local pool = {}
local created = 0

local function CreateView()
	created = created + 1

	local frame = CreateFrame("Frame", FRAME_NAME .. created, UIParent)
	frame:Hide()

	local view = {
		frame = frame,
		background = frame:CreateTexture(nil, "BACKGROUND"),
		border = ns.Border.New(frame),
	}

	frame.ignoreInLayout = true

	local function UpdateEdges()
		view.border:UpdateEdges()
	end
	frame:SetScript("OnSizeChanged", UpdateEdges)
	frame:SetScript("OnShow", UpdateEdges)

	return view
end

local function ApplyBackground(view, settings)
	local background = view.background

	background:SetShown(settings ~= false)
	if not settings then
		return
	end

	local color, inset = settings.color, settings.inset
	local solid = settings.fill == "color"
	local tile = settings.tile and not solid
	local wrap = tile and "REPEAT" or "CLAMP"
	background:SetTexture(solid and SOLID_TEXTURE or settings.texture, wrap, wrap)
	background:SetHorizTile(tile)
	background:SetVertTile(tile)
	background:SetVertexColor(color.r, color.g, color.b, color.a)
	background:ClearAllPoints()
	background:SetPoint("TOPLEFT", inset, -inset)
	background:SetPoint("BOTTOMRIGHT", -inset, inset)
end

local function ResolvePath(path)
	local value = _G[path]
	if value == nil then
		value = _G
		for key in path:gmatch("[^.]+") do
			if type(value) ~= "table" then
				return nil
			end
			value = value[key]
		end
	end

	if type(value) == "table" and type(value.GetObjectType) == "function" then
		return value
	end
end

local function SplitPoint(point)
	local vertical = point:match("^TOP") or point:match("^BOTTOM") or ""
	local horizontal = point:match("LEFT$") or point:match("RIGHT$") or ""

	return vertical, horizontal
end

local function ApplyParent(frame, anchor, target)
	local parent = anchor.hideWithTarget and target or UIParent
	if frame:GetParent() ~= parent then
		frame:SetParent(parent)
	end
end

local function ApplyAnchor(frame, definition, target)
	local anchor = definition.anchor
	local x, y = anchor.x, anchor.y
	local sideways, upward = definition.extraWidth / 2, definition.extraHeight / 2
	local relativePoint = anchor.relativePoint or anchor.point
	local vertical, horizontal = SplitPoint(anchor.point)
	local targetVertical, targetHorizontal = SplitPoint(relativePoint)
	local matchWidth = definition.widthSource == "target"
	local matchHeight = definition.heightSource == "target"

	if matchWidth and matchHeight then
		frame:SetPoint("TOPLEFT", target, "TOPLEFT", x - sideways, y + upward)
		frame:SetPoint("BOTTOMRIGHT", target, "BOTTOMRIGHT", x + sideways, y - upward)
	elseif matchWidth then
		frame:SetPoint(vertical .. "LEFT", target, targetVertical .. "LEFT", x - sideways, y)
		frame:SetPoint(vertical .. "RIGHT", target, targetVertical .. "RIGHT", x + sideways, y)
	elseif matchHeight then
		frame:SetPoint("TOP" .. horizontal, target, "TOP" .. targetHorizontal, x, y + upward)
		frame:SetPoint("BOTTOM" .. horizontal, target, "BOTTOM" .. targetHorizontal, x, y - upward)
	else
		frame:SetPoint(anchor.point, target, relativePoint, x, y)
	end
end

local function EvaluateSize(definition, dimension, targetWidth, targetHeight)
	local size
	if definition[dimension .. "Source"] == "formula" then
		size = ns.Formula.Evaluate(definition[dimension .. "Formula"], targetWidth, targetHeight)
	end

	return size or definition[dimension]
end

local function UpdateFormulaSize(view)
	local definition, probe = view.formulaDefinition, view.probe
	if not definition then
		return
	end
	if Engine.IsLocked(view) then
		probe:RegisterEvent("PLAYER_REGEN_ENABLED")
		return
	end

	local targetWidth, targetHeight = probe:GetWidth(), probe:GetHeight()
	if issecretvalue(targetWidth) or issecretvalue(targetHeight) then
		return
	end

	view.frame:SetSize(
		EvaluateSize(definition, "width", targetWidth, targetHeight),
		EvaluateSize(definition, "height", targetWidth, targetHeight)
	)
end

local function CreateProbe(view)
	local probe = CreateFrame("Frame", nil, view.frame)

	local function Update()
		UpdateFormulaSize(view)
	end
	probe:SetScript("OnSizeChanged", Update)
	probe:SetScript("OnShow", Update)
	probe:SetScript("OnEvent", function(self, event)
		self:UnregisterEvent(event)
		Update()
	end)

	return probe
end

local function StopFormula(view)
	view.formulaDefinition = nil

	if view.probe then
		view.probe:ClearAllPoints()
		view.probe:UnregisterEvent("PLAYER_REGEN_ENABLED")
	end
end

local function ApplySize(view, definition, target)
	StopFormula(view)
	view.frame:SetSize(definition.width, definition.height)

	if target and (definition.widthSource == "formula" or definition.heightSource == "formula") then
		view.probe = view.probe or CreateProbe(view)
		view.probe:SetAllPoints(target)
		view.formulaDefinition = definition
		UpdateFormulaSize(view)
	end
end

local function ApplyLayer(frame, definition)
	frame:SetFixedFrameStrata(false)
	frame:SetFixedFrameLevel(false)
	frame:SetFrameStrata(definition.strata)
	frame:SetFrameLevel(definition.level)
	frame:SetFixedFrameStrata(true)
	frame:SetFixedFrameLevel(true)
end

function Engine.FindTarget(path)
	local resolved, target = pcall(ResolvePath, path)
	return resolved and target or nil
end

function Engine.Acquire()
	return table.remove(pool) or CreateView()
end

function Engine.Release(view)
	StopFormula(view)
	view.frame:Hide()
	view.frame:ClearAllPoints()
	view.frame:SetParent(UIParent)

	if not view.frame:IsProtected() then
		pool[#pool + 1] = view
	end
end

function Engine.IsLocked(view)
	return InCombatLockdown() and (view.frame:IsProtected())
end

function Engine.Apply(view, definition)
	local frame = view.frame
	local target = Engine.FindTarget(definition.anchor.target)

	frame:ClearAllPoints()
	ApplyParent(frame, definition.anchor, target)
	if target then
		ApplyAnchor(frame, definition, target)
	end
	ApplySize(view, definition, target)
	ApplyLayer(frame, definition)

	ApplyBackground(view, definition.background)
	view.border:Apply(definition.border)

	frame:SetShown(definition.shown and target ~= nil)

	return target ~= nil
end
