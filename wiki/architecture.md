---
type: "Reference"
title: "Architecture"
description: "The addon's layers, files, load order, engine, saved data, editor and events."
generated: { by: "globu/1.4.0", at: 2026-12-23T22:55:51Z }
---

# Architecture

Bobo Frames is a World of Warcraft addon for the Forever client. Version 1.0.0 has a panel engine, a public API, saved panels with profiles, attaching to other frames, themes, a library, an editor and a log window. Import and export come after 1.0.0.

## Layers

| Layer | Files | Job |
|---|---|---|
| Engine | `Engine/` | Turns panel definitions into frames and reuses frames |
| API | `Api.lua` | Gives each addon its own panels and checks input, see [API](/api.md) |
| App | `App/` | Saved panels, profiles, editor, demo panels, log window and slash commands. It creates panels through the public API only |

The app gives the API one thing back: `App/Library.lua` hands a function that lists the library to `ns.SetLibrarySource`, and `BoboFrames:ListLibrary` calls it and copies the result. This is the only call from the app into `Api.lua` that is not public. It goes through `ns` so that no other addon can replace the library. The app also uses the log, the chat output and the version from `Core.lua` and `Log.lua` through `ns`. Without the app, `ListLibrary` returns empty lists, so the engine and the API still work on their own.

`BoboFrames.toc` lists the Lua files and the game loads them from top to bottom. Libraries come first, then `Core.lua`, `Log.lua`, `Errors.lua`, the engine, the API and the app, because each file uses what earlier files created.

| File | Role |
|---|---|
| `Libs/` | Third-party libraries, unchanged |
| `Core.lua` | Addon name, version and icon path, chat output |
| `Media/` | The addon icon as a 64x64 32-bit TGA, shown in the addon list, the editor title, the About page and the minimap button |
| `Log.lua` | Stores the last 500 log messages |
| `Errors.lua` | Copies Lua errors from this addon into the log |
| `Engine/Formula.lua` | Checks and calculates size formulas |
| `Engine/Definition.lua` | Default values, input checks, copying and merging of definitions |
| `Engine/Border.lua` | Draws a border from a border texture |
| `Engine/Themes.lua` | The built-in themes |
| `Engine/Engine.lua` | Creates, applies and reuses frames |
| `Api.lua` | The global `BoboFrames` table, clients and panels |
| `App/Migrations.lua` | The number of the saved data layout and the steps that convert a panel of an older layout |
| `App/Store.lua` | Saved panels, themes, library and profiles |
| `App/Links.lua` | Links from saved panels and themes to library entries |
| `App/Library.lua` | Lists of textures, colors and formulas: built-in, registered and shared by other addons |
| `App/ColorText.lua` | Turns colors into hex, 0 to 255 and percentage text, and back |
| `App/Json.lua` | Turns plain tables into JSON text and back |
| `App/Base64.lua` | Turns bytes into base64 text and back |
| `App/Transfer.lua` | Builds export strings, decodes them and imports the chosen items |
| `App/ColorPicker.lua` | The color window with wheel, opacity and typed values |
| `App/ColorSwatch.lua` | The swatch that opens the color window, as an AceGUI widget |
| `App/HelpBox.lua` | The blue box with an info icon that shows help, as an AceGUI widget |
| `App/OptionFields.lua` | Building blocks for settings, such as the background and border groups |
| `App/PanelOptions.lua` | Settings of a panel |
| `App/ThemeOptions.lua` | Settings of a theme |
| `App/LibraryOptions.lua` | Settings of the library |
| `App/GeneralOptions.lua` | Settings for all profiles, such as the theme for new panels and the minimap button |
| `App/TransferOptions.lua` | The Import and export page with the import steps and the export lists |
| `App/AboutHeader.lua` | The top of the About page with the addon's icon, name and version in the right corner, as an AceGUI widget |
| `App/AboutOptions.lua` | The About page with help and support |
| `App/Options.lua` | Puts the editor's pages together |
| `App/Movers.lua` | Overlays for dragging and resizing panels on screen |
| `App/Picker.lua` | Chooses a frame by pointing at it |
| `App/Editor.lua` | Opens, closes and refreshes the editor |
| `App/MinimapButton.lua` | The button at the minimap and its menu |
| `App/Demo.lua` | One demo panel for each built-in theme |
| `App/LogWindow.lua` | The window that shows the log |
| `App/Commands.lua` | Slash commands, see [Usage](/usage.md) |
| `App/Startup.lua` | Game events that start the addon |
| `examples/` | A separate example addon that uses the public API. Not part of the addon |
| `tests/` | Tests that run outside the game, see [Development](/development.md). Not part of the addon |
| `scripts/` | The scripts that build the release zip and upload it to CurseForge, see [Development](/development.md). Not part of the addon |

## Shared table

WoW passes every file the addon's folder name and a private table shared by all of the addon's files. The code calls that table `ns`. Keeping internals in it avoids global names that could clash with other addons.

The globals are `BoboFrames`, the saved data `BoboFramesDB`, the two `SLASH_BOBOFRAMES` variables, the `SlashCmdList.BOBOFRAMES` entry and the named frames. Panels are `BoboFramesPanel1`, `BoboFramesPanel2` and so on, and the app's windows are `BoboFramesLogWindow` with its scroll frame `BoboFramesLogWindowScroll`, `BoboFramesPicker` and `BoboFramesColorPicker`. The minimap button is `BoboFramesMinimapButton`. The frame names are what `/fstack` shows. The log window and the picker need a name to close on Esc through `UISpecialFrames`.

The addon also uses these names outside `_G`: the AceGUI widget types `BoboFramesColorSwatch`, `BoboFramesHelpBox` and `BoboFramesAboutHeader`, the AceConfig name `BoboFrames` and the API client names `BoboFrames` for the editor and `BoboFramesDemo` for the demo panels.

## Engine

- **Definitions** hold only the values the caller set. Defaults are added when a panel is drawn, so a stored definition stays small.
- **Frames are reused.** The game cannot delete a frame, so a released one goes into a pool and the next panel takes it. A protected frame is not reused, because another addon's secure button is still anchored to it.
- **Changes are checked first.** If the game still refuses a change, the previous definition is applied again.
- **Combat:** a protected panel is left unchanged during combat, because the game would block the change. The call returns `false` and the log gets a message.
- **Parent:** a panel's parent is `UIParent`, the root of the UI, so panels hide with it on Alt+Z. With `hideWithTarget` the target becomes the parent, and the panel hides, fades and scales with it.
- **Strata and level:** strata are the big drawing layers of the UI and the level orders frames inside one. Both are fixed, so a parent that changes its own does not change the panel's.
- **Layouts:** panels set `ignoreInLayout`, so a Blizzard frame that arranges its children skips them.

## Themes

A panel's look is built in three steps: the default values, then the theme, then the panel's own values. Each step only holds what was set, so a panel keeps following its theme for everything it does not set itself. A theme that does not exist is skipped and logged.

Themes belong to an API client, like panels. The built-in ones are shared by all clients. The app saves its themes next to the profiles in `BoboFramesDB`, so every profile can use them.

## Library

Panels and themes store the texture path or formula itself, not the name it has in the library. They keep working when an entry is deleted, and a definition can be used without the library.

Each of the player's entries has a random id, a version 4 UUID. When the player picks an entry, the saved panel or theme also gets a `links` table that maps the setting to the id, for example `["border.color"]`, `["background.texture"]` or `widthFormula`. `App/Links.lua` keeps it up to date:

- Setting a value without picking an entry removes the link of that setting.
- When an entry changes, `App/Store.lua` writes the new value to every setting that is linked to it, in all profiles and themes. Equal values without a link stay as they are.
- When an entry is deleted, its links are removed and the values stay.
- A panel that follows a theme shows the theme's links. Built-in themes have none.

The links are only for the editor. `App/Store.lua` removes them before it passes a definition to the API. Built-in and shared entries have no id: they are found by their value.

Other addons read the library through `BoboFrames:ListLibrary`, see [API](/api.md#library). Entries keep their source: the player's own, built-in or shared through LibSharedMedia-3.0. The player's own entries are left out until `ADDON_LOADED` has opened the saved data.

Formulas are parsed by `Engine/Formula.lua` and are never run as Lua code, so one from another person cannot do anything except calculate a number.

## Attaching

- **Matching size** pins two opposite corners or sides of the panel to the target. The game then keeps size and position in sync without any addon code, also in combat.
- **Formulas** need the target's size as numbers. An invisible frame covers the target, and its `OnSizeChanged` event triggers the calculation. If the game hides the size, the panel keeps the size it had. If the panel is protected, the calculation waits until combat ends.
- **Targets** are global names such as `PlayerFrame`, or a path through named children such as `PlayerFrame.healthBar`.
- **Waiting:** a panel whose target does not exist stays hidden. `Api.lua` looks for missing targets once a second and stops when none are left.
- **Picking:** `App/Picker.lua` goes through all frames and keeps the visible ones under the mouse. It skips frames that cover most of the screen, frames without a name or path, the addon's own frames, forbidden frames and frames whose position the game hides.

## Borders

A border texture is a strip of eight square tiles: left, right, top and bottom edge, then the four corners. The top and bottom tiles are stored on their side. Corners are drawn once and edges repeat along the panel.

The repeat count uses the same formula as Blizzard's `BackdropTemplate` and depends on the panel's size. The game can hide that size from addons, see [Forever client notes](/forever-client.md). The edge is then stretched instead of repeated.

A border can also be an atlas, a named part of one of the game's textures. The value is `atlas:` and the atlas name, so the library, themes and definitions keep one value per border. It is drawn as one texture over the whole panel. The game stretches it and is expected to keep the corners intact with the slice data of the atlas, so the addon does not calculate with the panel's size. The thickness is part of the art, which is why `border.size` is not used. Only borders take an atlas. The editor offers the built-in one, and its library accepts only paths.

## Saved data

`App/Store.lua` uses AceDB-3.0, the library many addons use for profiles. The game loads and saves the `BoboFramesDB` table named in the TOC file. Each profile has a `panels` table with one definition per panel name. The `global` table is shared by all profiles and holds the user's themes, the library (`background`, `border`, `color` and `formula`, each a table from id to an entry with `name` and `value`), the theme for new panels and `minimap`, which holds the minimap button's `hide` flag and its `angle` in degrees, counted counterclockwise from the right. The default is 135, the top left.

`global.version` says which layout the saved panels use. An older one is converted once at loading, step by step. Version 2 replaced `anchor.matchSize` with `widthSource` and `heightSource`, and the padding per side with `extraWidth`, `extraHeight` and offsets. Offsets that the old layout ignored are cleared, so no panel moves. Version 3 gave library entries their ids and linked every setting that had the same value as an entry, because that is how they were matched before. An addon version from before version 3 cannot read the new library.

The library step does not go by `global.version`. An addon version from before version 3 writes its own lower number back, for example when `/link` switches the game to an older branch, while the library already has ids. So `ConvertLibrary` in `App/Store.lua` looks at each entry at every load: a table with `name` and `value` is kept, anything else gets an id. An entry inside another entry, left by a version that converted twice, is unwrapped and keeps the outer id. Settings are linked by equal value only when an entry was converted or unwrapped.

Two safeguards protect the saved data:

- **Newer data is refused.** When `global.version` is higher than `SAVED_VERSION`, `Store.Open` returns before it creates the AceDB database, so the game writes the table back unchanged at logout. `Store.IsOpen` is then false. `App/Startup.lua` creates no panels, editor settings or minimap button, and a chat message says why. `/bobo` prints it again. The public API still works for other addons. This only protects against addon versions that have the check.
- **A backup is made before a conversion.** `global.backup` holds the `version`, `profiles`, `themes` and `library` from just before the last conversion that had something to convert. There is one copy, and a load that converts nothing leaves it alone. The addon never reads it. To restore it, close the game and copy its parts back in the saved data file by hand.

A new saved data version needs a higher `Migrations.VERSION` in `App/Migrations.lua`, which `SAVED_VERSION` follows, and a step in `ConvertSavedData` that also triggers the backup. A step that changes one panel belongs in `Migrations.ConvertPanel`, because imports run it too, see [Import and export](#import-and-export). Running a step twice must do no harm, and each step needs a test with data of the previous version.

AceDB fills in defaults when it loads the saved table. A value set to `nil` while playing gets its default back only at the next load, so code that needs the default sets it directly.

When the profile changes, is copied or is reset, all saved panels are released and created again. A saved panel that cannot be shown stays in the profile and the reason is printed.

The libraries come from [Ace3](https://github.com/WoWUIDev/Ace3) at commit `10daff5`, with its license in `Libs/Ace3-LICENSE.txt`: LibStub, CallbackHandler-1.0, AceDB-3.0, AceDBOptions-3.0, AceGUI-3.0, AceConfigRegistry-3.0 and AceConfigDialog-3.0. When several addons bring the same library, LibStub uses the newest version that was loaded.

## Import and export

An export string is the text `BF1:` followed by base64 of JSON. The JSON is one object:

| Field | Value |
|---|---|
| `data` | The saved data version the items were written with, see [Saved data](#saved-data) |
| `addon` | The addon version that made the string. It is only shown to the player |
| `items` | A list of items, library entries first, then themes, then panels |

Every item has a `type` and a `name`. A `panel` and a `theme` have a `value`, which is the saved definition or style without `links` and `locked`, and an optional `links` table. A `library` item has a `kind`, the entry's `id` and its `value`.

Two numbers version the format, and each has one job:

- **The number after `BF`** says how the text becomes a table. A change to the encoding, such as compression, gets a new number, and the reader for `BF1` stays.
- **`data`** says which layout the items use. `Transfer.Decode` passes every panel through `Migrations.ConvertPanel`, the same steps the saved data uses, so a string of an older layout is converted while it is read. A string whose `data` or prefix number is higher than the addon knows is refused.

`tests/transfer_test.lua` holds a `BF1` string with data version 3 that has to keep decoding to the same items.

`App/Json.lua` and `App/Base64.lua` are written for this addon and use no game functions. The JSON reader is a parser and never runs the text as code. It stops at 20 levels of nesting, and `Transfer.Decode` refuses text over 500000 characters and strings with more than 500 items. Whole numbers are written with `%.0f`, because `%d` overflows above 2^31 on Windows.

`Transfer.Decode` saves nothing. It returns a session: the items, each with its problem if it has one, whether it is ticked, its new name and whether it replaces an existing one. Items are checked with `BoboFrames:FindDefinitionProblem`, `BoboFrames:FindThemeProblem` and `BoboFrames:FindFormulaProblem`. An item of an unknown type or with a problem stays in the session and cannot be ticked. The import pages only change the session.

`Transfer.Apply` writes the ticked items through `App/Store.lua`, in the order library, themes, panels:

- **Library:** an entry that the player has under the same id with the same value, or under another id with the same value, is not added. The imported id is mapped to the player's id. Any other entry is added under its own id, or under a new one when the id is taken.
- **Names:** each name is checked again against the saved data and the other ticked items. An item with a name problem is reported and skipped, and the rest goes on.
- **Themes of panels:** the panel's `theme` becomes the theme's final name. If the theme is not imported, the panel keeps a theme of that name that the player has. Otherwise the theme's sections are merged into the panel together with their links, or the `theme` field is removed when the string does not hold the theme.
- **Links:** `Links.Remap` replaces each linked id with the mapped one and drops links without a mapped id, with an unknown setting or without a value.

The Import and export page keeps its state in `App/TransferOptions.lua`: the export selection, and the import's session, step and position. The options table is built again on every refresh, like the other pages, so each step is the table for the current state. The lists are `multiselect` options. An Export button on an entity's page replaces the export selection with that entity and selects the Export tab through `Editor.SelectTransfer`.

## Editor

The options files do not create buttons or sliders. They return a table that describes each setting: its type, its name and the functions that read and change it. AceConfigDialog-3.0 builds the window from that table and AceGUI-3.0 draws the controls. The table is built again on every refresh, so it always matches the saved panels. AceConfigDialog redraws the window one frame after a change or `SelectGroup`, not at once.

A panel's page sets `childGroups = "tab"`, so its Placement and Look groups are drawn as tabs and not as entries in the navigation. Background and border are each one inline group. Choices are dropdowns, because AceConfigDialog draws a radio select as a titled box of its own. A description with an empty name ends a row. Color settings name the widget `BoboFramesColorSwatch` in `dialogControl`, so AceConfigDialog draws that swatch in place of AceGUI's own. It is registered with `AceGUI:RegisterWidgetType` and reports like AceGUI's swatch: `OnValueChanged` for every change and `OnValueConfirmed` when the color window closes. `Editor.Refresh` does nothing while the color window is open, because a redraw releases the swatch that the window reports to. The window asks for the refresh when it closes, and a swatch that is released closes its window.

A setting that is locked, because it follows a theme or belongs to a built-in theme, gets a `disabled` function on every control in the section, except the buttons that open the library. AceConfig passes `disabled` down from a group, but a control with its own `disabled`, such as one that hides for a solid fill, does not take the group's.

The editor opens on Panels the first time in a session, although General comes first in the list.

The About page has the order `-1`, which AceConfigDialog sorts after every positive order, so it stays last. Its email and blog fields are inputs with `set = false`. AceConfigDialog makes those read-only, and AceGUI selects the whole text on a click. An addon cannot open a browser, so copying is the only way to follow a link.

The profile screen comes from AceDBOptions-3.0. Bobo Frames adds a confirmation to copying and resetting.

The overlays are separate frames on top of the panels, so panels themselves never catch the mouse. A locked panel gets no overlay. The lock is a `locked` field in the saved panel. It is only for the editor, so `App/Store.lua` removes it before it passes a definition to the API and keeps it when the panel changes. Dragging changes the saved offsets, size or extra size instead of using the game's `StartMoving`, which would replace the panel's anchor. Resizing keeps the top left corner in place, whichever point the panel is anchored by.

## Minimap button

Ace3 has no minimap button, so `App/MinimapButton.lua` draws one from the game's own minimap textures. The saved angle decides where it sits: on a circle around a round minimap and on the edge of any other shape. Addons that change the shape tell others through the global function `GetMinimapShape`, so the button is created at `PLAYER_LOGIN`, when they have loaded. Dragging turns the cursor's position into a new angle.

The menu comes from the game's `MenuUtil.CreateContextMenu`. The menu and the setting in General both change the same `hide` flag.

## Events

Only frames can listen for game events, so `App/Startup.lua` creates one that has no size and draws nothing.

- `ADDON_LOADED` fires for every addon. The handler ignores the others and stops listening after its own. An addon's saved settings are ready to read from this point on, so the handler opens the saved data and registers the editor's settings, unless the data is from a newer version.
- `PLAYER_LOGIN` fires once per login or `/reload`, when character data is available and the addons that load at startup have finished. The handler creates the saved panels, because frames from other addons are more likely to exist by now, creates the minimap button and prints the version in chat.
- `PLAYER_REGEN_DISABLED` fires when combat starts, just before the game restricts addons. The handler closes the editor and the frame picker.

## Errors

The game has one global error handler. `Errors.lua` wraps it: errors from a Bobo Frames file are added to the log once each, and every error is passed on to the previous handler unchanged.

## Slash commands

The game finds commands by name: `SLASH_<KEY>1`, `SLASH_<KEY>2` and so on hold the text to type, and `SlashCmdList.<KEY>` holds the function to run. These have to be global, so the key is the full addon name. The commands are short because panels and profiles are managed in the editor. They are listed in [Usage](/usage.md).
