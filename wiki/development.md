---
type: "Guide"
title: "Development"
description: "How to run the addon from a clone, run the tests, build the zip, cut a release, reload changes and inspect frames in game."
generated: { by: "globu/1.4.0", at: 2026-12-23T22:55:51Z }
---

# Development

## Run it from a clone

Link the repo into the game's addon folder. The link has to be called `BoboFrames`, because the game only loads a TOC file whose name matches its folder. Adjust both paths to your machine:

```powershell
New-Item -ItemType Junction -Path "C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\BoboFrames" -Target "C:\path\to\bobo-frames"
```

Restart the game if it is running, so that it finds the new addon.

### Switch to a worktree

The game loads the folder the link points to. In Claude Code, two commands move the link:

| Command | Result |
|---|---|
| `/link` | Links the current git worktree |
| `/link reset` | Links the main checkout again |

Run `/link reset` before removing a linked worktree, or the game does not find the addon. The skill is in `.claude/skills/link` and runs `link.ps1`, which also works by hand from a worktree: `.claude/skills/link/link.ps1`, with `-Reset` for the main checkout and `-AddOns` for a game in another place. It only replaces a link and stops when `BoboFrames` is a real folder.

The Claude desktop app reads project skills from the main checkout, also for a session in a worktree. If `/link` is missing there, the main checkout is older than the skill. Merging on GitHub does not update it, so pull in the main checkout and start a new session:

```powershell
git -C "C:\path\to\bobo-frames" pull --ff-only
```

## Run the example addon

`examples/BoboFramesExample` is a separate addon that uses the public API. Link that folder into the AddOns folder the same way, under the name `BoboFramesExample`. It shows a panel with a gold border near the top of the screen and `/boboexample` changes its width.

## Run the tests

The tests run outside the game with plain Lua 5.1, the version the game uses. LuaJIT works too. From the repo root:

```
lua5.1 tests/run.lua
```

The command prints each failed test and ends with a count. Its exit code is 0 when all tests pass. GitHub Actions runs the same command on every pull request and on every push to `main`, see `.github/workflows/tests.yml`.

| File | Covers |
|---|---|
| `tests/formula_test.lua` | Size formulas: results, limits and error messages |
| `tests/definition_test.lua` | Input checks, merging and defaults of definitions |
| `tests/color_text_test.lua` | Hex, 0 to 255 and percentage text of colors |
| `tests/api_test.lua` | The public API: clients, panels, themes, targets, combat and the example addon |
| `tests/links_test.lua` | Links to library entries and the conversion of older saved data |
| `tests/saved_data_test.lua` | Refusing saved data of a newer version and the backup before a conversion |
| `tests/json_test.lua` | JSON text: round trips, escapes, numbers and broken input |
| `tests/base64_test.lua` | Base64 text: the standard examples, every byte and broken input |
| `tests/transfer_test.lua` | Export strings, the stored format 1 string, older data versions, name clashes, themes and links during an import, and items that are refused |
| `tests/transfer_options_test.lua` | The export lists and the steps of the import on the Import and export page |
| `tests/library_options_test.lua` | The order of the form and the help on the library pages |
| `tests/log_test.lua` | The log and the error handler |
| `tests/minimap_button_test.lua` | The minimap button's clicks, menu, dragging and position, and the setting that brings it back |
| `tests/about_options_test.lua` | The About page: its place in the navigation and its read-only contact fields |
| `tests/repo_test.lua` | The TOC file, that every source file compiles and that none has comments |

`tests/wow.lua` stands in for the game. It provides `CreateFrame`, `UIParent`, `C_Timer` and the other game functions the engine and the API call, with frames that record their size, anchors and visibility. `wow.loadApi()` runs the addon's files in TOC order up to `Api.lua`, as the game would. `wow.loadLibrary()` also loads `App/Links.lua`, `App/Store.lua` and `App/Library.lua`, with small stand-ins for `LibStub`, AceDB-3.0 and, when a test passes one, LibSharedMedia-3.0, so the library listing can be tested without Ace3. `wow.loadMinimapButton()` adds `App/GeneralOptions.lua` and `App/MinimapButton.lua`, with stand-ins for the minimap, the editor and the menu. `wow.loadAboutOptions()` adds `App/AboutOptions.lua` to the API files. `wow.tick()` fires the timers, `wow.resize()` changes a frame's size and `wow.inCombat` switches combat on.

The editor in `App/` is not loaded by the tests, apart from `App/ColorText.lua`, `App/LibraryOptions.lua`, `App/TransferOptions.lua`, `App/Editor.lua` and `App/Startup.lua` with a stand-in for the dialog, and the files named above. It needs the Ace3 libraries and real frames, so check it in game.

To add a test file, list it in `tests/run.lua`.

## Lint

[luacheck](https://github.com/lunarmodules/luacheck) finds unused variables, unknown globals, shadowed names and lines over 120 characters. Install it with `luarocks install luacheck`, then run it from the repo root:

```
luacheck .
```

`.luacheckrc` holds the settings. It skips `Libs/`, lists the game functions the code reads as read-only globals and lists the globals the addon and the example write, see [Architecture](/architecture.md). When the code starts to use another game function, add it to `read_globals`. `tests/` gets its own list, so a test can only read the stand-ins that `tests/wow.lua` puts into `_G`. Lines inside the long help texts of `App/LibraryOptions.lua` may be longer than 120 characters, because a line break there would show in the editor. Split any other long string with `..`.

GitHub Actions runs luacheck next to the tests, and any warning fails the build.

## Build a zip

`scripts/build.py` builds the plain addon zip with Python 3 and no other tools. From the repo root:

```
python scripts/build.py
```

It writes `dist/BoboFrames-<version>.zip`, with the version taken from the `## Version:` line of `BoboFrames.toc`. `dist/` is ignored by git. The zip holds one folder, `BoboFrames`, so it can be unpacked straight into the AddOns folder.

The script packs an allow list, not the whole repo: `BoboFrames.toc`, `LICENSE`, `Core.lua`, `Log.lua`, `Errors.lua`, `Api.lua` and the folders `Engine/`, `App/`, `Libs/` and `Media/`. Of those it takes only files tracked by git, so untracked files never ship. Anything else, such as `tests/`, `examples/` or `wiki/`, stays out until it is added to the lists at the top of the script. A new Lua file at the repo root has to be added there as well as to the TOC. The build fails when a file listed in the TOC is not in the zip, or when `LICENSE` or `Libs/Ace3-LICENSE.txt` is missing.

With `--tag v0.1.0` the script also checks that the tag matches the TOC version and fails when it does not.

## Release

Releases are built from version tags. Pushing a tag such as `v0.1.0` runs `.github/workflows/release.yml`, which runs the tests, builds the zip with `python3 scripts/build.py --tag <tag>` and attaches it to a new GitHub release for that tag, with notes generated from the pull requests. A second job, `curseforge`, then downloads that zip and uploads it to [CurseForge](https://www.curseforge.com/wow/addons/bobo-frames) with `scripts/curseforge.py`, so both places serve the same file.

The upload takes everything from the repo:

| Value | Source |
|---|---|
| Project | `## X-Curse-Project-ID:` in `BoboFrames.toc` |
| Game versions | `## Interface:` in `BoboFrames.toc`, so `16001` becomes 1.60.1. Several numbers are separated by commas |
| Changelog | The section of `CHANGELOG.md` for the version, written for players |
| Token | The repository secret `CURSEFORGE_TOKEN`, an API token made in the author settings on CurseForge |

The file is uploaded as a release and goes live after CurseForge approves it. To see what would be sent without contacting CurseForge, build the zip and run `python scripts/curseforge.py --dry-run`.

The version lives in `BoboFrames.toc` and the tag has to repeat it. The build does not rewrite the TOC: a tag that disagrees with `## Version:` fails the workflow before any release is made, so the tagged commit always holds the version that ships.

To cut a release:

1. Set `## Version: X.Y.Z` in `BoboFrames.toc`, add a `## X.Y.Z` section to `CHANGELOG.md` and a line to `wiki/log.md`. Merge that into `main`. A test fails when the changelog section is missing.
2. Run `lua5.1 tests/run.lua`, `luacheck .` and `python scripts/build.py`, and check the zip.
3. Tag that commit and push the tag:

   ```
   git tag vX.Y.Z
   git push origin vX.Y.Z
   ```

4. Watch the Release workflow on GitHub. When it is green, the release with `BoboFrames-X.Y.Z.zip` is on the Releases page and the file is waiting for approval on CurseForge.

If only the `curseforge` job fails, for example because the token has expired, fix the cause and re-run the failed job on GitHub. The release on GitHub stays as it is. Do not re-run it after the file was uploaded, because that uploads it a second time.

If the workflow fails on the version check, delete the tag (`git push origin :refs/tags/vX.Y.Z` and `git tag -d vX.Y.Z`), fix the TOC and tag again.

## See a change

Save the file, then type `/reload` in game. It reloads the whole UI and runs every addon file again.

## Inspect frames

`/fstack` shows the names of the frames under the cursor, including those of other addons.

## Check an API name

Blizzard's UI code for Forever is on the `forever` branch of [Gethe/wow-ui-source](https://github.com/Gethe/wow-ui-source/tree/forever). `Interface/AddOns/Blizzard_APIDocumentationGenerated` lists functions and events.
