local _, ns = ...

local Migrations = {}
ns.Migrations = Migrations

Migrations.VERSION = 3

local function ConvertMatchSize(definition)
	local anchor = definition.anchor
	if type(anchor) ~= "table" or anchor.matchSize == nil then
		return
	end

	if anchor.matchSize then
		definition.widthSource = "target"
		definition.heightSource = "target"
	end
	anchor.matchSize = nil
end

local function ConvertPadding(definition)
	local anchor = definition.anchor
	if type(anchor) ~= "table" then
		return
	end

	local padding = type(anchor.padding) == "table" and anchor.padding or {}
	local left, right = tonumber(padding.left) or 0, tonumber(padding.right) or 0
	local top, bottom = tonumber(padding.top) or 0, tonumber(padding.bottom) or 0
	if definition.widthSource == "target" then
		definition.extraWidth = left + right
		anchor.x = (right - left) / 2
	end
	if definition.heightSource == "target" then
		definition.extraHeight = top + bottom
		anchor.y = (top - bottom) / 2
	end
	anchor.padding = nil
end

function Migrations.ConvertPanel(definition, version)
	if version < 2 then
		ConvertMatchSize(definition)
		ConvertPadding(definition)
	end
end
