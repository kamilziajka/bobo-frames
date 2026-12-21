# Contributing to Bobo Frames

Thanks for helping. Bug reports, ideas and pull requests are all welcome.

## Report a problem

Open an issue and include:

- What you did, what you expected and what happened.
- The log. Type `/bobo log` in game, press **Select all** and copy it with Ctrl+C. It holds the addon version, the game version and any Lua errors from Bobo Frames.

## Set up

1. Clone the repo.
2. Link it into the game's AddOns folder under the name `BoboFrames`. The command is in [Development](wiki/development.md).
3. Install Lua 5.1 or LuaJIT to run the tests.

Type `/reload` in game to see a change.

## Make a change

- **Keep the layers apart.** `Engine/` draws panels, `Api.lua` checks input and owns clients and `App/` is the editor. Files in `App/` use the public `BoboFrames` API only. [Architecture](wiki/architecture.md) explains each file.
- **No comments in code.** Use names that explain themselves and put the reasoning in `wiki/`. A test fails when a source file has a comment.
- **No new globals.** Keep internals in the shared `ns` table.
- **Do not edit `Libs/`.** Those files are third-party.
- **Follow the style of the code around you:** tabs, double quotes, `PascalCase` functions and lines up to 120 characters.
- **Add a new Lua file to `BoboFrames.toc`** in load order.
- **Avoid the comma before "and"** in lists, and use plain hyphens instead of long dashes. The docs and messages are written that way throughout.

## Test

Run the tests from the repo root:

```
lua5.1 tests/run.lua
```

Run [luacheck](https://github.com/lunarmodules/luacheck) with `luacheck .` from the repo root too. It must report no warnings, the settings are in `.luacheckrc`.

Add or update a test when you change the engine, the API or other logic that runs without the game. [Development](wiki/development.md) describes the test files and the stand-in for the game.

The editor is not covered by the tests. Check a change to it in game: open `/bobo`, try the setting you touched, then `/reload` and confirm it was saved.

## Update the docs

The docs in `wiki/` describe how the addon works today. When a change alters behavior, the API or the saved data, update the matching page in the same pull request and add a line to `wiki/log.md`.

## Releases

Releases are made by pushing a version tag that matches the TOC version. [Development](wiki/development.md#release) has the steps and shows how to build the zip locally with `python scripts/build.py`.

## Open a pull request

- Keep it to one topic.
- Say what changed and how you checked it, in game or with tests.
- Make sure the Tests check is green.

By contributing you agree that your work is released under the [MIT License](LICENSE).
