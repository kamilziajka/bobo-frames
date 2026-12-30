# Bobo Frames

Bobo Frames is a World of Warcraft addon for decorative panels: backgrounds and borders that you place behind or around other parts of your UI. It is made for the Forever client.

You make panels in an in-game editor, and other addons can make them through a Lua API.

## Features

- **Panels with a background and a border.** Use a texture or a solid color, with any color and opacity.
- **An editor in game.** Drag panels to move them, drag a corner to resize them and change everything else in a settings window.
- **Attach a panel to any frame** by pointing at it. The panel follows the frame's size and position, or takes its size from a formula such as `targetWidth / 2 + 10`.
- **Themes.** A theme is a look that panels share. Seven come with the addon and you can make your own.
- **A library** for your own textures, colors and size formulas. Textures that other addons share through LibSharedMedia-3.0 show up too.
- **Profiles**, so characters can share a set of panels or have their own.
- **Import and export.** Share panels, themes and library entries as a string, and choose what to take from someone else's.
- **A public API**, so another addon can create and manage its own panels.
- **A log window** that makes problems easy to report.

## Install

1. Download `BoboFrames-<version>.zip` from the [Releases](../../releases) page.
2. Unpack it into the game's AddOns folder, so that you get `_forever_\Interface\AddOns\BoboFrames`.
3. Restart the game.

To run the latest code instead, clone the repo and put it into the AddOns folder under the name `BoboFrames`.

Type `/bobo` in game to open the editor.

## Use it from another addon

```lua
local client = BoboFrames:NewClient("MyAddon")

local panel = client:CreatePanel("chat", {
	width = 400,
	height = 200,
	theme = "Flat",
	anchor = { point = "TOP", y = -20 },
})

panel:Update({ width = 500 })
```

A working example addon is in [examples/BoboFramesExample](examples/BoboFramesExample).

## Documentation

| Page | Covers |
|---|---|
| [Usage](wiki/usage.md) | The editor, themes, the library, profiles and slash commands |
| [API](wiki/api.md) | Every call and definition field, and how the editor's features map to the API |
| [Architecture](wiki/architecture.md) | Layers, files, saved data and how the engine works |
| [Development](wiki/development.md) | Running the addon from a clone, running the tests and making a release |
| [Forever client notes](wiki/forever-client.md) | Client facts that matter to addon code |

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

Bobo Frames is released under the [MIT License](LICENSE).

The libraries in `Libs/` come from [Ace3](https://github.com/WoWUIDev/Ace3) and keep their own license, see [Libs/Ace3-LICENSE.txt](Libs/Ace3-LICENSE.txt).
