local _, ns = ...

local HELP = {
	"/bobo - open or close the editor",
	"/bobo demo - show or hide one panel for each built-in theme",
	"/bobo log - show or hide the log window",
	"/bobo version - print the addon version",
}

local function PrintHelp()
	ns:Print("commands:")
	for _, line in ipairs(HELP) do
		print("  " .. line)
	end
end

local Commands = {
	[""] = ns.Editor.Toggle,
	demo = function()
		ns:Print(ns:ToggleDemo() and "demo panels shown." or "demo panels hidden.")
	end,
	log = function()
		ns:ToggleLogWindow()
	end,
	version = function()
		ns:Print("version " .. ns.version)
	end,
}

SLASH_BOBOFRAMES1 = "/bobo"
SLASH_BOBOFRAMES2 = "/boboframes"

SlashCmdList.BOBOFRAMES = function(message)
	local command = Commands[strtrim(message):lower()] or PrintHelp
	command()
end
