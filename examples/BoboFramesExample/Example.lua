local addonName = ...

local client = BoboFrames:NewClient(addonName)

local panel = client:CreatePanel("dark", {
	width = 260,
	height = 80,
	anchor = { point = "TOP", y = -60 },
	border = { color = { r = 1, g = 0.8, b = 0.2 } },
})

local wide = false

SLASH_BOBOFRAMESEXAMPLE1 = "/boboexample"

SlashCmdList.BOBOFRAMESEXAMPLE = function()
	wide = not wide
	panel:Update({ width = wide and 420 or 260 })
end
