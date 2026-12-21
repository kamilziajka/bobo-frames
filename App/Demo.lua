local _, ns = ...

local client = BoboFrames:NewClient(ns.name .. "Demo")

local WIDTH, HEIGHT, GAP = 220, 130, 20
local COLUMNS = 3

local function CreatePanels()
	local names = {}
	for name in pairs(BoboFrames:GetBuiltInThemes()) do
		names[#names + 1] = name
	end
	table.sort(names)

	for index, name in ipairs(names) do
		local column = (index - 1) % COLUMNS
		local row = math.floor((index - 1) / COLUMNS)
		client:CreatePanel(name, {
			width = WIDTH,
			height = HEIGHT,
			theme = name,
			anchor = {
				x = (column - (COLUMNS - 1) / 2) * (WIDTH + GAP),
				y = -row * (HEIGHT + GAP),
			},
		})
	end
end

function ns:ToggleDemo()
	if client:ListPanels()[1] then
		client:ReleaseAll()
	else
		CreatePanels()
	end

	return client:ListPanels()[1] ~= nil
end
