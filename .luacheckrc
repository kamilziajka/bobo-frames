std = "lua51"
max_line_length = 120
self = false

exclude_files = {
	"Libs/**",
}

globals = {
	"BoboFrames",
	"SLASH_BOBOFRAMES1",
	"SLASH_BOBOFRAMES2",
	"SLASH_BOBOFRAMESEXAMPLE1",
	"SlashCmdList",
}

read_globals = {
	"BoboFramesDB",
	"C_AddOns",
	"C_Timer",
	"ChatFontNormal",
	"CopyTable",
	"CreateFrame",
	"EnumerateFrames",
	"GameTooltip",
	"GetBindingFromClick",
	"GetBuildInfo",
	"GetCursorPosition",
	"GetLocale",
	"GetMinimapShape",
	"InCombatLockdown",
	"LibStub",
	"MenuUtil",
	"Minimap",
	"UIParent",
	"UISpecialFrames",
	"date",
	"debugstack",
	"geterrorhandler",
	"issecretvalue",
	"seterrorhandler",
	"strlenutf8",
	"strtrim",
	"tinsert",
}

files["App/LibraryOptions.lua"] = {
	max_string_line_length = false,
}

files["tests/"] = {
	new_globals = {},
	new_read_globals = {
		"BoboFrames",
		"SlashCmdList",
		"UIParent",
		"geterrorhandler",
		"strtrim",
		table = {
			fields = {
				"unpack",
			},
		},
	},
}
