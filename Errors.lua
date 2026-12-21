local addonName, ns = ...

local OWN_FILE = "AddOns[/\\]" .. addonName .. "[/\\]"
local STACK_LEVEL, STACK_LINES = 4, 8

local seen = {}
local previousHandler = geterrorhandler()

local function Record(message)
	if issecretvalue(message) or type(message) ~= "string" then
		return
	end
	if seen[message] or not message:find(OWN_FILE) then
		return
	end

	seen[message] = true
	ns.Log.Add("Error", message .. "\n" .. debugstack(STACK_LEVEL, STACK_LINES, 0))
end

seterrorhandler(function(message, ...)
	pcall(Record, message)
	return previousHandler(message, ...)
end)
