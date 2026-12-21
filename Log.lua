local _, ns = ...

local Log = {}
ns.Log = Log

local MAX_ENTRIES = 500

local entries = {}

function Log.Add(source, message)
	local text = issecretvalue(message) and "<secret value>" or tostring(message)
	entries[#entries + 1] = ("%s [%s] %s"):format(date("%H:%M:%S"), source, text)

	if #entries > MAX_ENTRIES then
		table.remove(entries, 1)
	end
	if Log.OnChange then
		Log.OnChange()
	end
end

function Log.Clear()
	entries = {}

	if Log.OnChange then
		Log.OnChange()
	end
end

function Log.GetText()
	local gameVersion, build, _, interface = GetBuildInfo()
	local header = ("Bobo Frames %s, API %s\nGame %s build %s, interface %s, %s\nIn combat: %s\n"):format(
		ns.version,
		BoboFrames.API_VERSION,
		gameVersion,
		build,
		interface,
		GetLocale(),
		tostring(InCombatLockdown())
	)

	return header .. "\n" .. table.concat(entries, "\n")
end
