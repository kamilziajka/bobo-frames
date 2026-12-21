# Bobo Frames

A World of Warcraft addon for decorative panels. The docs are in `wiki/`, start at `wiki/index.md`.

## Code

- No comments in code: no `--` notes, no block comments, no commented-out code. This covers the addon, the example and the tests. Put the reasoning in `wiki/` or in the reply instead. `tests/repo_test.lua` fails when a source file has a comment.
- Do not edit `Libs/`. Those files are third-party and stay unchanged.
- Keep internals in the shared `ns` table. The only globals are the ones listed in `wiki/architecture.md`.
- Files in `App/` use the public `BoboFrames` API only, never `ns.Engine` or `ns.Definition`.
- A new Lua file has to be added to `BoboFrames.toc`, in load order.

## Tests

Run `lua5.1 tests/run.lua` from the repo root before calling a change done. Add or update tests in `tests/` when the engine, the API or other pure logic changes. See `wiki/development.md`.

Run `luacheck .` from the repo root too. It must report no warnings. Fix the code rather than adding ignores to `.luacheckrc`, and add a new game function to `read_globals` there.

## Docs

Update `wiki/` in the same change when behavior, the API or the saved data changes, and add a line to `wiki/log.md`.
