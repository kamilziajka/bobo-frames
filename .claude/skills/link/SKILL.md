---
name: link
description: Links the current worktree into the game's AddOns folder as BoboFrames, or links the main checkout again with "reset". Use when the user runs /link or /link reset.
argument-hint: "[reset]"
disable-model-invocation: true
---

# Link the addon into the game

Arguments: `$ARGUMENTS`

Run the script with the PowerShell tool from the current worktree of this repo:

- No arguments links the current worktree:

  ```powershell
  & "${CLAUDE_SKILL_DIR}/link.ps1"
  ```

- `reset` links the main checkout:

  ```powershell
  & "${CLAUDE_SKILL_DIR}/link.ps1" -Reset
  ```

For any other argument, do not run anything. Say that only `/link` and `/link reset` exist.

If the game is in another place, add `-AddOns "<path to the AddOns folder>"`.

Afterwards, tell the user which folder is linked now, in one line. Add that the game needs a restart if it is running and the linked version has other files, and that `/reload` is enough for later edits. After linking a worktree, add that `/link reset` has to run before that worktree is removed.

If the script fails, show its message and stop. Do not delete or move anything in the AddOns folder by hand. If access is denied, tell the user to run the script in PowerShell as administrator.
