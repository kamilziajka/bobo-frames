local _, ns = ...

local PLAIN = "Interface\\Buttons\\WHITE8X8"
local TOOLTIP_BORDER = "Interface\\Tooltips\\UI-Tooltip-Border"
local ACTION_BAR_BORDER = "atlas:UI-HUD-ActionBar-Frame"
local DIALOG_BACKGROUND = "Interface\\DialogFrame\\UI-DialogBox-Background"

local function White()
	return { r = 1, g = 1, b = 1, a = 1 }
end

local function HalfBlack()
	return { r = 0, g = 0, b = 0, a = 0.5 }
end

ns.BuiltInThemes = {
	["Blizzard Tooltip"] = {
		background = {
			texture = "Interface\\Tooltips\\UI-Tooltip-Background",
			color = { r = 0.09, g = 0.09, b = 0.19, a = 1 },
			inset = 4,
			tile = true,
		},
		border = { texture = TOOLTIP_BORDER, color = White(), size = 16 },
	},
	["Forever Brown Tooltip"] = {
		background = { fill = "color", color = HalfBlack(), inset = 4 },
		border = { texture = TOOLTIP_BORDER, color = { r = 0.8, g = 0.69, b = 0.53, a = 1 }, size = 16 },
	},
	["Forever Brown UI"] = {
		background = { fill = "color", color = HalfBlack(), inset = 7 },
		border = { texture = ACTION_BAR_BORDER, color = White() },
	},
	["Blizzard Dialog"] = {
		background = { texture = DIALOG_BACKGROUND, color = White(), inset = 11, tile = true },
		border = { texture = "Interface\\DialogFrame\\UI-DialogBox-Border", color = White(), size = 32 },
	},
	["Blizzard Gold"] = {
		background = { texture = DIALOG_BACKGROUND, color = White(), inset = 11, tile = true },
		border = { texture = "Interface\\DialogFrame\\UI-DialogBox-Gold-Border", color = White(), size = 32 },
	},
	["Marble"] = {
		background = {
			texture = "Interface\\FrameGeneral\\UI-Background-Marble",
			color = White(),
			inset = 4,
			tile = true,
		},
		border = { texture = TOOLTIP_BORDER, color = { r = 0.6, g = 0.6, b = 0.6, a = 1 }, size = 16 },
	},
	["Flat"] = {
		background = { fill = "color", color = { r = 0.06, g = 0.06, b = 0.06, a = 0.85 }, inset = 1 },
		border = { texture = PLAIN, color = { r = 0, g = 0, b = 0, a = 1 }, size = 1 },
	},
}
