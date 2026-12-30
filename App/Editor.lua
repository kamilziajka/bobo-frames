local _, ns = ...

local Editor = {}
ns.Editor = Editor

local APP_NAME = ns.name
local WIDTH, HEIGHT = 800, 620

local Dialog = LibStub("AceConfigDialog-3.0")
local Registry = LibStub("AceConfigRegistry-3.0")

local closeWatcher = CreateFrame("Frame")

closeWatcher:SetScript("OnHide", function(self)
	local window = self:GetParent()
	if window and not window:IsShown() then
		self:SetParent(nil)
		ns.Movers.SetActive(false)
	end
end)

function Editor.Register()
	Registry:RegisterOptionsTable(APP_NAME, ns.Options.Build)
	Dialog:SetDefaultSize(APP_NAME, WIDTH, HEIGHT)

	ns.Store.OnPanelsChanged = function()
		ns.Movers.Refresh()
		Editor.Refresh()
	end
end

function Editor.IsOpen()
	return Dialog.OpenFrames[APP_NAME] ~= nil
end

function Editor.Refresh()
	if Editor.IsOpen() and not ns.ColorPicker.IsOpen() then
		Registry:NotifyChange(APP_NAME)
	end
end

function Editor.SelectTheme(name)
	if name then
		Dialog:SelectGroup(APP_NAME, "themes", ns.ThemeOptions.GetKey(name))
	else
		Dialog:SelectGroup(APP_NAME, "themes")
	end
end

function Editor.SelectLibrary(kind, id)
	if id then
		Dialog:SelectGroup(APP_NAME, "library", kind, ns.LibraryOptions.GetKey(id))
	else
		Dialog:SelectGroup(APP_NAME, "library", kind)
	end
end

function Editor.SelectTransfer(tab)
	Dialog:SelectGroup(APP_NAME, "transfer", tab)
end

function Editor.SelectPanel(id)
	if id then
		Dialog:SelectGroup(APP_NAME, "panels", ns.PanelOptions.GetKey(id))
	else
		Dialog:SelectGroup(APP_NAME, "panels")
	end
end

local openedBefore = false

function Editor.Open()
	if not ns.Store.IsOpen() then
		ns.Store.PrintNotOpen()
		return
	end
	if InCombatLockdown() then
		ns:Print("the editor cannot be opened during combat.")
		return
	end

	Dialog:Open(APP_NAME)
	if not openedBefore then
		openedBefore = true
		Dialog:SelectGroup(APP_NAME, "panels")
	end
	closeWatcher:SetParent(Dialog.OpenFrames[APP_NAME].frame)
	closeWatcher:Show()
	ns.Movers.SetActive(true)
end

function Editor.Close()
	Dialog:Close(APP_NAME)
end

function Editor.PickTarget(id)
	ns.Movers.SetActive(false)
	Editor.Close()

	ns.Picker.Start(function(target)
		local problem = target and ns.Store.AttachPanel(id, target)
		if problem then
			ns:Print(problem .. ".")
		end

		C_Timer.After(0, function()
			Editor.Open()
			if Editor.IsOpen() then
				Editor.SelectPanel(id)
			end
		end)
	end)
end

function Editor.Toggle()
	if Editor.IsOpen() then
		Editor.Close()
	else
		Editor.Open()
	end
end

function Editor.CloseForCombat()
	if Editor.IsOpen() or ns.Picker.IsActive() then
		ns.Picker.Stop()
		ns.Movers.SetActive(false)
		Editor.Close()
		ns:Print("the editor was closed because combat started.")
	end
end
