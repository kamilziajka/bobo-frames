local _, ns = ...

local AboutOptions = {}
ns.AboutOptions = AboutOptions

local LAST = -1

local function CopyField(name, value, order)
	return {
		type = "input",
		name = name,
		order = order,
		width = 1.25,
		get = function()
			return value
		end,
		set = false,
	}
end

local function BuildSupport()
	return {
		type = "group",
		name = "Help and support",
		order = 10,
		inline = true,
		args = {
			author = {
				type = "description",
				name = "By Kamil Ziajka",
				fontSize = "medium",
				order = 1,
			},
			help = {
				type = "description",
				name = "Found a problem or have a question? Send an email. "
					.. "For a problem, type /bobo log and include the log.\n",
				order = 2,
			},
			email = CopyField("Email", "k@zet.email", 3),
			blog = CopyField("Blog", "https://kazet.blog", 4),
			copyHelp = {
				type = "description",
				name = "The game cannot open links. Click a field and press Ctrl+C to copy it.",
				order = 5,
			},
		},
	}
end

function AboutOptions.Build()
	return {
		type = "group",
		name = "About",
		order = LAST,
		args = {
			header = {
				type = "description",
				name = "Decorative panels, backgrounds and borders for your UI.",
				order = 1,
				dialogControl = ns.AboutHeader.TYPE,
			},
			support = BuildSupport(),
		},
	}
end
