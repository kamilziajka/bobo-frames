local _, ns = ...

local Border = {}
Border.__index = Border
ns.Border = Border

local COLUMNS = 8
local COLUMN_PADDING = 1 / 128
local ROW_START = 1 / 16
local ROW_END = 1 - ROW_START
local STRETCHED = ROW_END

local CORNERS = {
	{ column = 4, point = "TOPLEFT" },
	{ column = 5, point = "TOPRIGHT" },
	{ column = 6, point = "BOTTOMLEFT" },
	{ column = 7, point = "BOTTOMRIGHT" },
}

local EDGES = {
	{ column = 0, from = "TOPLEFT", to = "BOTTOMLEFT", vertical = true },
	{ column = 1, from = "TOPRIGHT", to = "BOTTOMRIGHT", vertical = true },
	{ column = 2, from = "TOPLEFT", to = "TOPRIGHT" },
	{ column = 3, from = "BOTTOMLEFT", to = "BOTTOMRIGHT" },
}

local function ColumnBounds(column)
	return column / COLUMNS + COLUMN_PADDING, (column + 1) / COLUMNS - COLUMN_PADDING
end

local function GetRepeats(length, size, scale)
	if issecretvalue(length) then
		return STRETCHED
	end

	return math.max(0, length / size * scale - 2 - ROW_START)
end

function Border.New(frame)
	local border = setmetatable({ frame = frame, corners = {}, edges = {} }, Border)

	for index, corner in ipairs(CORNERS) do
		local texture = frame:CreateTexture(nil, "BORDER")
		local left, right = ColumnBounds(corner.column)
		texture:SetPoint(corner.point)
		texture:SetTexCoord(left, ROW_START, left, ROW_END, right, ROW_START, right, ROW_END)
		border.corners[index] = texture
	end

	for index in ipairs(EDGES) do
		border.edges[index] = frame:CreateTexture(nil, "BORDER")
	end

	border.atlas = frame:CreateTexture(nil, "BORDER")
	border.atlas:SetAllPoints()
	border.atlas:Hide()

	return border
end

function Border:ForEachTile(action)
	for _, texture in ipairs(self.corners) do
		action(texture)
	end
	for _, texture in ipairs(self.edges) do
		action(texture)
	end
end

function Border:Apply(settings)
	local atlas = settings and ns.Definition.GetAtlas(settings.texture) or nil
	local isTiled = settings and not atlas

	self.size = isTiled and settings.size or nil
	self.atlas:SetShown(atlas ~= nil)

	if atlas then
		local color = settings.color
		self.atlas:SetAtlas(atlas)
		self.atlas:SetVertexColor(color.r, color.g, color.b, color.a)
	end

	if not isTiled then
		self:ForEachTile(function(texture)
			texture:Hide()
		end)
		return
	end

	local size, color = settings.size, settings.color

	self:ForEachTile(function(texture)
		texture:SetTexture(settings.texture, "REPEAT", "REPEAT")
		texture:SetVertexColor(color.r, color.g, color.b, color.a)
		texture:SetSize(size, size)
		texture:Show()
	end)

	for index, edge in ipairs(EDGES) do
		local texture = self.edges[index]
		local x = edge.vertical and 0 or size
		local y = edge.vertical and -size or 0
		texture:ClearAllPoints()
		texture:SetPoint(edge.from, self.frame, edge.from, x, y)
		texture:SetPoint(edge.to, self.frame, edge.to, -x, -y)
	end

	self:UpdateEdges()
end

function Border:UpdateEdges()
	if not self.size then
		return
	end

	local scale = self.frame:GetEffectiveScale()
	local across = GetRepeats(self.frame:GetWidth(), self.size, scale)
	local down = GetRepeats(self.frame:GetHeight(), self.size, scale)

	for index, edge in ipairs(EDGES) do
		local left, right = ColumnBounds(edge.column)
		if edge.vertical then
			self.edges[index]:SetTexCoord(left, ROW_START, left, down, right, ROW_START, right, down)
		else
			self.edges[index]:SetTexCoord(left, across, right, across, left, ROW_START, right, ROW_START)
		end
	end
end
