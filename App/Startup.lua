local addonName, ns = ...

local eventFrame = CreateFrame("Frame")

eventFrame:SetScript("OnEvent", function(self, event, loadedAddon)
	if event == "ADDON_LOADED" then
		if loadedAddon == addonName then
			self:UnregisterEvent("ADDON_LOADED")
			ns.Store.Open()
			if ns.Store.IsOpen() then
				ns.Editor.Register()
			end
		end
	elseif event == "PLAYER_LOGIN" then
		if not ns.Store.IsOpen() then
			ns.Store.PrintNotOpen()
			return
		end
		ns:Print("version " .. ns.version .. " loaded. Type /bobo to open the editor.")
		ns.Store:Rebuild()
		ns.MinimapButton.Create()
	elseif event == "PLAYER_REGEN_DISABLED" then
		ns.Editor.CloseForCombat()
	end
end)

eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:RegisterEvent("PLAYER_REGEN_DISABLED")
