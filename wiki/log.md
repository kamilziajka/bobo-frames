# Knowledge base update log

## 2026-12-30

* **Update**: Documented import and export: the page in the editor, the `BF1` string format with its two version numbers, how an import treats names, themes and links, the new files and tests, and `BoboFrames:FindDefinitionProblem` and `BoboFrames:FindThemeProblem`.

## 2026-12-25

* **Update**: Documented the CurseForge upload in the release workflow, `scripts/curseforge.py` and `CHANGELOG.md`.

## 2026-12-24

* **Update**: Set the version to 1.0.0 and removed the wording that called the API experimental.

## 2026-12-23

* **Update**: Documented that saved data of a newer version is refused and that a backup is kept before a conversion.
* **Update**: Documented how the library is converted by the shape of its entries, and how one that was converted twice is repaired.
* **Update**: Documented the lock that removes a panel's overlay in the editor and its saved field.
* **Update**: Documented why `/link` can be missing in the Claude desktop app and how to get it back.
* **Update**: Documented the help box below the form on the library pages, its widget and its info icon.
* **Update**: Documented the About page and the two sections of the general settings.
* **Update**: Documented the ids of library entries, the links from panels and themes to them and saved data version 3.
* **Update**: Documented the `/link` skill that switches the game between a worktree and the main checkout.
* **Update**: Documented the minimap button, its setting, its saved data and the client's menu function.
* **Update**: Documented the built-in themes Forever Brown Tooltip and Forever Brown UI, borders that use an atlas and where the brown of the client's frames comes from.

## 2026-12-21

* **Update**: Checked every page against the code and corrected the API, usage and architecture pages: the full list of global names, what `IsShown`, `GetDefinition` and `FillDefaults` return, what error messages name, and editor details such as saving a theme, the color list and the library.
* **Update**: Set the version to 0.1.0 for the first public release, because the API is experimental until version 1.0. Removed the earlier internal version numbers from this log.
* **Update**: Documented the luacheck lint, its settings in `.luacheckrc` and the lint job in CI.
* **Update**: Documented the zip build in `scripts/build.py` and the tag based release workflow.
* **Update**: Documented `client:ListPanels`, `client:ListThemes` and `BoboFrames:ListLibrary`, how the app hands its library to the API and when `API_VERSION` goes up.
* **Update**: Documented the tests and how to run them, installing the addon, how the editor's features map to the API, and that `Update` cannot remove a field.
* **Update**: Documented the color window, its files and the ColorSelect facts of the Forever client.

## 2026-12-20

* **Update**: Documented the addon icon in `Media/Icon.tga`.
* **Update**: Recorded the saved data layout and its conversion, AceDB default behaviour, editor redraw timing and section locking, and the lock icon on the Forever client.
* **Update**: Documented the panel tabs, the single color list with its picker and edit button, and the shorter setting names.
* **Update**: Documented the color and texture sections, typed opacity, library pages and the attached frame name.
* **Update**: Documented solid color backgrounds, read-only built-in theme pages, list icons, library colors and general settings.
* **Update**: Replaced the padding per side with extra width and height, and documented that offsets always apply.
* **Update**: Documented size sources, formulas, the library and the theme or custom choice.
* **Update**: Documented themes, shared textures and background tiling.
* **Update**: Documented attaching, the frame picker and error logging.
* **Update**: Rewrote the usage guide for the editor and documented the editor and two API calls.

## 2026-12-19

* **Update**: Added to the Forever client notes that anchoring to a protected frame does not protect a panel.
* **Creation**: Added the usage guide and documented saved panels, profiles and the log.
* **Update**: Added the observed backdrop failure and frame protection to the Forever client notes, and a warning about secure frames to the API docs.
* **Update**: Documented the panel engine and the public API.
* **Creation**: Added the architecture, development and Forever client docs.
* **Update**: Defined this base as public documentation that holds facts only.
