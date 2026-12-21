local addonName, ns = ...

ns.name = addonName
ns.version = C_AddOns.GetAddOnMetadata(addonName, "Version")
ns.icon = "Interface\\AddOns\\" .. addonName .. "\\Media\\Icon"

function ns:Print(message)
	print("|cff66ccffBobo Frames:|r " .. tostring(message))
	self.Log.Add(addonName, message)
end
