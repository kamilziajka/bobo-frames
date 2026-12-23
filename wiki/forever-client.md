---
type: "Reference"
title: "Forever client notes"
description: "Facts about the WoW Forever client that matter to addon code, with their sources."
generated: { by: "globu/1.4.0", at: 2026-12-23T22:39:44Z }
---

# Forever client notes

Checked in December 2026 against client 1.60.1.

- **Interface number:** `16001`.
- **Game type:** the client's internal name is `camelot`. Other addons use it as a TOC suffix, as in `_Camelot.toc`.
- **Realm names:** addon authors [report](https://github.com/HizurosWoWAddOns/Broker_Everything/issues/88) that the game no longer gives addons the realm name. [AceDB-3.0](https://github.com/WoWUIDev/Ace3/blob/master/AceDB-3.0/AceDB-3.0.lua) minor 40 builds its character key from name and surname on this client.
- **Secret anchors:** the game can hide a frame's position data from addons, and that [spreads to frames anchored to it](https://warcraft.wiki.gg/wiki/Patch_12.0.0/Planned_API_changes). Addon code cannot do arithmetic on [secret values](https://warcraft.wiki.gg/wiki/Secret_Values).
- **Protected frames:** anchoring a secure button to an ordinary frame makes that frame protected, as `IsProtected()` shows in game. The game blocks addons from moving, resizing, showing or hiding protected frames in combat. The other direction is safe: a frame anchored to a protected one, such as `PlayerFrame`, stays unprotected.
- **Icons:** the client's shared templates use `Interface\PetBattles\PetBattle-LockIcon` in [UIPanelSpellButtonFrame.xml](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_UIPanelTemplates/Shared/UIPanelSpellButtonFrame.xml), so the file exists on this client. The blue info icon `Interface\FriendsFrame\InformationIcon` is used at 16x16 in [SharedUIPanelTemplates.xml](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.xml).
- **Color selection:** the client's own picker in [ColorPickerFrame.xml](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_ColorPickerFrame/Mainline/ColorPickerFrame.xml) is built on a `ColorSelect` frame, with `Interface\Buttons\UI-ColorPicker-Buttons` for the thumbs and the atlas `colorpicker-checkerboard` behind transparent colors. The [generated API docs](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/SimpleColorSelectAPIDocumentation.lua) list `SetColorRGB`, `GetColorRGB`, `SetColorHSV`, `SetColorAlpha` and the setters for the wheel, value and alpha textures and their thumbs. Its hex field takes 6 digits and has no opacity.
- **Templates:** `InputBoxTemplate` is defined in [InputBoxTemplates.xml](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_SharedXML/Shared/InputBox/InputBoxTemplates.xml) and the client's picker uses `UIPanelButtonTemplate`.
- **Menus:** `MenuUtil.CreateContextMenu(ownerRegion, generator)` in [MenuUtil.lua](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_Menu/MenuUtil.lua) opens a menu at the cursor. The generator adds entries with `CreateTitle` and `CreateButton`.
- **Brown frames:** the micro menu in [MainMenuBarMicroMenu.xml](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_MicroMenu/Camelot/MainMenuBarMicroMenu.xml), the bag bar and the main action bar all draw their border with the atlas `UI-HUD-ActionBar-Frame`, as one texture without a color. The brown is painted into the game's textures and there is no color constant for it. The [texture mirror](https://github.com/Gethe/wow-ui-textures/tree/forever/HUD) has a grey version of this atlas, while a screenshot of the client shows it brown.
- **Backdrops:** [`BackdropTemplate`](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_SharedXML/Backdrop.lua) calculates its border from the frame's width and height when the frame changes size. Blizzard's API docs mark `GetWidth` as secret when the frame's anchors are secret. In game, an addon's backdrop anchored to text that shows the target's health fails with `attempt to perform arithmetic on local 'width' (a secret number value)`, also out of combat.
