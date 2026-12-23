local _, ns = ...

local Definition = {}
ns.Definition = Definition

local MAX_SIZE = 10000
local MAX_OFFSET = 10000
local MAX_LEVEL = 10000
local ATLAS_PATTERN = "^atlas:(.+)$"

local DEFAULTS = {
	width = 200,
	height = 100,
	widthSource = "value",
	heightSource = "value",
	widthFormula = "targetWidth / 2",
	heightFormula = "targetHeight / 2",
	extraWidth = 0,
	extraHeight = 0,
	shown = true,
	strata = "BACKGROUND",
	level = 0,
	anchor = {
		point = "CENTER",
		target = "UIParent",
		x = 0,
		y = 0,
		hideWithTarget = false,
	},
	background = {
		fill = "texture",
		texture = "Interface\\Buttons\\WHITE8X8",
		color = { r = 0.05, g = 0.05, b = 0.1, a = 0.8 },
		inset = 4,
		tile = false,
	},
	border = {
		texture = "Interface\\Tooltips\\UI-Tooltip-Border",
		color = { r = 0.6, g = 0.6, b = 0.6, a = 1 },
		size = 16,
	},
}

local function NumberBetween(minimum, maximum)
	return function(value)
		if type(value) ~= "number" or not (value >= minimum and value <= maximum) then
			return ("must be a number from %s to %s"):format(minimum, maximum)
		end
	end
end

local function WholeNumberBetween(minimum, maximum)
	return function(value)
		if type(value) ~= "number" or not (value >= minimum and value <= maximum) or value % 1 ~= 0 then
			return ("must be a whole number from %s to %s"):format(minimum, maximum)
		end
	end
end

local function OneOf(...)
	local options = { ... }
	local allowed = {}
	for _, option in ipairs(options) do
		allowed[option] = true
	end

	return function(value)
		if not allowed[value] then
			return "must be one of " .. table.concat(options, ", ")
		end
	end
end

local function Boolean(value)
	if type(value) ~= "boolean" then
		return "must be true or false"
	end
end

local function Text(value)
	if type(value) ~= "string" or value == "" then
		return "must be a non-empty string"
	end
end

function Definition.GetAtlas(texture)
	return type(texture) == "string" and texture:match(ATLAS_PATTERN) or nil
end

local function IsTextureFile(value)
	return type(value) == "number" or (type(value) == "string" and value ~= "" and not value:find("^atlas:"))
end

local function Texture(value)
	if not IsTextureFile(value) then
		return "must be a texture path or file ID"
	end
end

local function BorderTexture(value)
	if not IsTextureFile(value) and not Definition.GetAtlas(value) then
		return "must be a texture path, file ID or atlas:name"
	end
end

local Point = OneOf("TOPLEFT", "TOP", "TOPRIGHT", "LEFT", "CENTER", "RIGHT", "BOTTOMLEFT", "BOTTOM", "BOTTOMRIGHT")
local Channel = NumberBetween(0, 1)
local Offset = NumberBetween(-MAX_OFFSET, MAX_OFFSET)
local Size = NumberBetween(1, MAX_SIZE)
local SizeSource = OneOf("value", "target", "formula")

local COLOR = { fields = { r = Channel, g = Channel, b = Channel, a = Channel } }

local SCHEMA = {
	fields = {
		width = Size,
		height = Size,
		widthSource = SizeSource,
		heightSource = SizeSource,
		widthFormula = ns.Formula.FindProblem,
		heightFormula = ns.Formula.FindProblem,
		extraWidth = Offset,
		extraHeight = Offset,
		shown = Boolean,
		theme = Text,
		strata = OneOf("BACKGROUND", "LOW", "MEDIUM", "HIGH", "DIALOG", "FULLSCREEN", "FULLSCREEN_DIALOG", "TOOLTIP"),
		level = WholeNumberBetween(0, MAX_LEVEL),
		anchor = {
			fields = {
				point = Point,
				relativePoint = Point,
				target = Text,
				x = Offset,
				y = Offset,
				hideWithTarget = Boolean,
			},
		},
		background = {
			optional = true,
			fields = {
				fill = OneOf("texture", "color"),
				texture = Texture,
				color = COLOR,
				inset = NumberBetween(0, MAX_SIZE),
				tile = Boolean,
			},
		},
		border = {
			optional = true,
			fields = { texture = BorderTexture, color = COLOR, size = Size },
		},
	},
}

local STYLE_SECTIONS = { "background", "border" }

local STYLE_SCHEMA = {
	fields = { background = SCHEMA.fields.background, border = SCHEMA.fields.border },
}

local function FindProblem(value, rule, path, isRoot)
	if issecretvalue(value) then
		return path .. " must not be a secret value"
	end

	if type(rule) == "function" then
		local problem = rule(value)
		return problem and (path .. " " .. problem)
	end

	if rule.optional and value == false then
		return nil
	end

	if type(value) ~= "table" then
		return path .. (rule.optional and " must be a table or false" or " must be a table")
	end

	for key, child in pairs(value) do
		local childPath = isRoot and tostring(key) or (path .. "." .. tostring(key))
		local childRule = rule.fields[key]
		if not childRule then
			return childPath .. " is not a known field"
		end

		local problem = FindProblem(child, childRule, childPath)
		if problem then
			return problem
		end
	end
end

function Definition.FindProblem(definition)
	return FindProblem(definition, SCHEMA, "definition", true)
end

function Definition.FindStyleProblem(style)
	return FindProblem(style, STYLE_SCHEMA, "theme", true)
end

function Definition.Copy(value)
	if type(value) ~= "table" then
		return value
	end

	local copy = {}
	for key, child in pairs(value) do
		copy[key] = Definition.Copy(child)
	end

	return copy
end

function Definition.Merge(base, changes)
	local merged = Definition.Copy(base)

	for key, change in pairs(changes) do
		if type(change) == "table" and type(merged[key]) == "table" then
			merged[key] = Definition.Merge(merged[key], change)
		else
			merged[key] = Definition.Copy(change)
		end
	end

	return merged
end

function Definition.Resolve(definition, theme)
	local resolved = Definition.Merge(Definition.Merge(DEFAULTS, theme or {}), definition)

	for _, section in ipairs(STYLE_SECTIONS) do
		if resolved[section] then
			resolved[section] = Definition.Merge(DEFAULTS[section], resolved[section])
		end
	end

	return resolved
end
