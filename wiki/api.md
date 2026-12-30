---
type: "API Reference"
title: "API"
description: "How another addon creates and manages panels with Bobo Frames."
---

# API

`BoboFrames.API_VERSION` is `1`. It goes up with each release that changes the API, also when a release only adds calls, so `BoboFrames.API_VERSION >= n` tells you that the calls of version `n` exist.

## Set up

Add Bobo Frames to your TOC file, so that the game loads it before your addon:

```
## Dependencies: BoboFrames
```

With `OptionalDeps` instead, your addon also loads without Bobo Frames. Check that the global `BoboFrames` exists before you use it.

```lua
local client = BoboFrames:NewClient("MyAddon")

local panel = client:CreatePanel("chat", {
	width = 400,
	height = 200,
	anchor = { point = "TOP", y = -20 },
})

panel:Update({ width = 500 })
```

Bobo Frames does not save panels. Create them each time your addon loads. A working addon is in `examples/BoboFramesExample`.

## Client

A client owns its panels. Two clients can use the same panel id.

| Call | Result |
|---|---|
| `BoboFrames:NewClient(name)` | Creates a client. The name has to be unique, so use your addon's name |
| `BoboFrames:GetBuiltInThemes()` | A copy of the built-in themes by name |
| `BoboFrames:FindFormulaProblem(formula)` | What is wrong with a formula, or `nil`. The text is written to follow a field name, such as `is not a valid formula: ...` |
| `BoboFrames:FindDefinitionProblem(definition)` | What is wrong with a panel definition, or `nil`. It runs the same checks as `CreatePanel` and creates nothing |
| `BoboFrames:FindThemeProblem(style)` | What is wrong with a theme's style, or `nil`. It runs the same checks as `SetTheme` |
| `BoboFrames:ListLibrary(kind)` | The player's library entries of one kind, see [Library](#library) |
| `BoboFrames:MergeDefinitions(base, changes)` | A new definition with the changes applied to the base. Both have to be tables |
| `BoboFrames:FillDefaults(definition)` | A copy of the definition with every default filled in, except `anchor.relativePoint`, which stays empty when it follows `point`. It does not check the fields |
| `client:GetName()` | The client's name |
| `client:CreatePanel(id, definition)` | Creates a panel. The definition is optional |
| `client:GetPanel(id)` | The panel, or `nil` |
| `client:ListPanels()` | The ids of this client's panels, sorted. A new table each time |
| `client:ReleaseAll()` | Releases all of this client's panels. Returns `false` if a protected panel had to stay |
| `client:SetTheme(name, style)` | Creates or replaces a theme and redraws the panels that use it. Returns `false` and changes nothing if one of them is protected in combat. The name of a built-in theme is an error |
| `client:GetTheme(name)` | A copy of one of this client's themes, or `nil` |
| `client:ListThemes()` | The names of this client's themes, sorted. A new table each time. The built-in themes are not in it, they come from `BoboFrames:GetBuiltInThemes()` |
| `client:RemoveTheme(name)` | Removes a theme. Its panels go back to the default look. Returns `false` and keeps the theme if one of them is protected in combat |
| `client:OnTargetFound(handler)` | Calls `handler(panel)` when a waiting panel's target appears. One handler per client, `nil` removes it. An error in the handler goes to the game's error handler |
| `client:Log(message)` | Adds a message to the log that `/bobo log` shows |

## Panel

| Call | Result |
|---|---|
| `panel:Update(changes)` | Changes the given fields and keeps the others. It cannot remove a field, see below |
| `panel:Show()`, `panel:Hide()` | Sets the `shown` field and shows or hides the panel |
| `panel:IsShown()` | Whether the panel's frame is shown right now. It is `false` while the panel waits for its target, also after `Show()` |
| `panel:IsWaiting()` | `true` while the panel's target does not exist |
| `panel:GetDefinition()` | A copy of the fields you set, without defaults. `Show()` and `Hide()` set `shown` |
| `panel:GetFullDefinition()` | A copy of all fields, including the theme and the defaults |
| `panel:GetId()` | The panel's id |
| `panel:GetFrame()` | The game frame behind the panel |
| `panel:Release()` | Removes the panel. Any later call on it is an error |

Use `GetFrame()` only to position other frames next to the panel, and do not keep it after `Release()`. The frame is then reused for another panel.

`Update` merges, so a field set to `nil` in the changes stays as it was. To drop a field, for example to make a border follow the theme again or to take the theme off, release the panel and create it again:

```lua
local definition = panel:GetDefinition()
definition.border = nil
panel:Release()
panel = client:CreatePanel("chat", definition)
```

## Secure frames and combat

Do not anchor secure frames, such as action or unit buttons, to a panel. The panel becomes protected, and the game blocks addons from moving, resizing, showing or hiding protected frames in combat. Anchor the panel to the secure frame instead.

If a panel is protected and the player is in combat, `Update`, `Show`, `Hide` and `Release` leave it unchanged and return `false`. Otherwise they return `true`.

## Themes

```lua
client:SetTheme("warning", {
	background = { color = { r = 0.4, g = 0, b = 0, a = 0.8 } },
	border = { size = 12 },
})

client:CreatePanel("alert", { theme = "warning" })
```

A theme holds `background` and `border` with the same fields as a definition. Fields it leaves out use the defaults, and a panel's own values come on top. Themes belong to the client that set them, and the built-in ones work everywhere.

A theme name that does not exist is not an error. The panel uses the default look and the log says so.

`client:ListThemes()` and `client:GetTheme(name)` only cover the client's own themes, the ones it can change or remove. A panel can use every name from `client:ListThemes()` and `BoboFrames:GetBuiltInThemes()`.

## Library

The library holds the named textures, colors and formulas that the player keeps in the editor. Another addon can read it, for example to offer the same choices in its own settings, but not change it.

```lua
for _, entry in ipairs(BoboFrames:ListLibrary("background")) do
	print(entry.name, entry.value, entry.source)
end
```

`kind` is `"background"`, `"border"`, `"color"` or `"formula"`. Any other kind is an error. The result is a list of entries sorted by name, each a table with:

| Field | Value |
|---|---|
| `name` | The entry's name |
| `value` | A texture path or file ID, for a border also an `"atlas:"` value, a color with `r`, `g`, `b` and `a`, or a formula. It fits the matching field of a definition |
| `source` | `"own"` for an entry the player added, `"built-in"` for one that comes with Bobo Frames, `"shared"` for a texture another addon shares through LibSharedMedia-3.0 |

Two entries can have the same name when they come from different sources. They are then sorted own, built-in, shared. Shared entries only exist for backgrounds and borders.

The list and its values are copies, so changing them does not change the library. Call `ListLibrary` again to see later changes.

The player's own entries are read from the saved data, which opens when Bobo Frames has loaded. Before that the list holds only the built-in and shared entries. If only the engine and the API are loaded, without the editor, every list is empty.

## Attaching to a frame

```lua
client:CreatePanel("background", {
	widthSource = "target",
	heightSource = "target",
	extraWidth = 12,
	extraHeight = 12,
	anchor = {
		target = "PlayerFrame",
	},
})
```

Width and height each have a source:

| Source | Result |
|---|---|
| `"value"` | `width` or `height` |
| `"target"` | The target's size plus `extraWidth` or `extraHeight`, half on each side. The panel follows the target |
| `"formula"` | The result of `widthFormula` or `heightFormula` |

A formula can use `targetWidth`, `targetHeight`, numbers, `+ - * / ( )`, `min`, `max` and `round`. It can be up to 200 characters long. The result is kept between 1 and 10000.

`anchor.x` and `anchor.y` move the panel with every source. When both sizes come from the target, `point` and `relativePoint` are ignored. When only the width comes from the target, only their vertical part is used, and only the horizontal part when it is the height.

If the target does not exist yet, the panel stays hidden and waits for it. A misspelled name is therefore not an error. Check `panel:IsWaiting()` or the log. A panel cannot be its own target.

## Definition

| Field | Default | Values |
|---|---|---|
| `width`, `height` | `200`, `100` | 1 to 10000 |
| `widthSource`, `heightSource` | `"value"` | `"value"`, `"target"` or `"formula"` |
| `widthFormula`, `heightFormula` | Half of the target | A formula such as `"targetWidth / 2 + 10"` |
| `extraWidth`, `extraHeight` | `0` | -10000 to 10000. Added to a size that comes from the target |
| `shown` | `true` | `true` or `false` |
| `theme` | None | Name of a built-in theme or one of the client's themes |
| `strata` | `"BACKGROUND"` | Any frame strata from `BACKGROUND` to `TOOLTIP` |
| `level` | `0` | Whole number from 0 to 10000 |
| `anchor.point` | `"CENTER"` | Point on the panel, such as `"TOPLEFT"` |
| `anchor.target` | `"UIParent"` | Global name of a frame, or a path such as `"PlayerFrame.healthBar"` |
| `anchor.relativePoint` | Same as `point` | Point on the target |
| `anchor.x`, `anchor.y` | `0` | -10000 to 10000 |
| `anchor.hideWithTarget` | `false` | `true` to hide, fade and scale with the target |
| `background` | Dark blue | Table, or `false` for none |
| `background.fill` | `"texture"` | `"texture"`, or `"color"` for a solid color |
| `background.texture` | Plain white | Texture path or file ID. Not used for a solid color |
| `background.color` | | `r`, `g`, `b` and `a`, each from 0 to 1 |
| `background.inset` | `4` | 0 to 10000. Gap between the panel's edge and the background |
| `background.tile` | `false` | `true` to repeat the texture at its own size instead of stretching it |
| `border` | Grey tooltip border | Table, or `false` for none |
| `border.texture` | Tooltip border | Border texture path, file ID or `"atlas:"` and the name of an atlas, such as `"atlas:UI-HUD-ActionBar-Frame"`. See [Borders](/architecture.md#borders) |
| `border.color` | | `r`, `g`, `b` and `a`, each from 0 to 1 |
| `border.size` | `16` | 1 to 10000. Thickness of the border tiles. Not used for an atlas |

## The editor and the API

The editor creates its panels through this API, so a definition can express everything the editor can set on a panel. The editor adds saving, names and tools on top. This table shows how each editor feature maps to the API.

| In the editor | With the API |
|---|---|
| New panel, Show panel, Delete | `client:CreatePanel`, `panel:Show` and `panel:Hide` or `shown`, `panel:Release` |
| Rename a panel | Ids are fixed. Release the panel and create it again under the new id |
| Duplicate a panel | `client:CreatePanel(newId, panel:GetDefinition())` |
| Frame name, Detach, Hide with it | `anchor.target` and `anchor.hideWithTarget`. Detached is the target `"UIParent"` |
| Choose a frame by pointing at it | Not available. Pass the frame's name or path |
| Width and Height source, Custom size, Formula, Extra | `widthSource`, `heightSource`, `width`, `height`, `widthFormula`, `heightFormula`, `extraWidth`, `extraHeight` |
| Offsets, Panel point, Target point | `anchor.x`, `anchor.y`, `anchor.point`, `anchor.relativePoint` |
| Layer, Order in layer | `strata`, `level` |
| Theme | `theme` |
| Use: Theme or Custom | Leave `background` or `border` out to follow the theme. Set it to make it the panel's own |
| Show background, Show border | `background = false`, `border = false` |
| Fill, Texture, Repeat the texture, Inset, Color, Thickness | `background.fill`, `texture`, `background.tile`, `background.inset`, `color`, `border.size` |
| Save as theme | `client:SetTheme(name, style)` with `background` and `border` from `panel:GetFullDefinition()` |
| Create, change, duplicate and delete a theme | `client:SetTheme`, `client:GetTheme`, `client:RemoveTheme`. To rename one, set it under the new name, update its panels and remove the old one |
| Library of textures, colors and formulas | `BoboFrames:ListLibrary(kind)` reads it. Adding, renaming, changing and deleting entries are not available. A definition holds the path, color or formula itself, and any valid value works without a library entry |
| Textures shared through LibSharedMedia-3.0 | `BoboFrames:ListLibrary(kind)` lists them with the source `"shared"`. Pass the texture path in the definition |
| Import and export | Not available. `BoboFrames:FindDefinitionProblem` and `BoboFrames:FindThemeProblem` check a definition or style that came from outside |
| Profiles and saving | Not available. Bobo Frames does not save a client's panels or themes |
| Theme for new panels | Not available. Pass `theme` when you create the panel |
| Dragging and resizing on screen | Not available. The overlays only cover the panels made in the editor |

The panels and themes a player makes in the editor belong to the editor's own client. Another addon cannot read or change them through the API. The library is different: it is not part of any client, and every addon can read it with `BoboFrames:ListLibrary(kind)`, but only the editor can change it.

A few things in the API have no control in the editor: `client:OnTargetFound`, `client:Log` and the `false` result that tells you a protected panel was left alone in combat.

## Errors

Wrong input raises an error and leaves the panel as it was. For a definition the message names the client, the panel and the field. For a theme it names the client, the theme and the field, and for a bad id, name or handler it names the client. Unknown fields are errors too, so typing mistakes do not go unnoticed. Every error is also added to the log.
