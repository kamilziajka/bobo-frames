---
type: "Guide"
title: "Usage"
description: "Installing the addon, creating panels, using themes, the library, profiles and import and export in the editor, and reading the log."
generated: { by: "globu/1.4.0", at: 2026-12-23T22:55:51Z }
---

# Usage

## Install

Download `BoboFrames-<version>.zip` from the Releases page on GitHub and unpack it into the game's AddOns folder, so that you get `_forever_\Interface\AddOns\BoboFrames`. The folder has to be called `BoboFrames` and hold `BoboFrames.toc` directly. Restart the game and check that Bobo Frames is enabled in the addon list.

## Open the editor

Type `/bobo` to open the editor and again to close it. `/boboframes` does the same thing.

The button with the addon icon at the minimap works too:

- Left-click opens or closes the editor.
- Right-click opens a menu with **Hide minimap button**.
- Drag it to move it around the minimap. It starts at the top left.

To bring a hidden button back, type `/bobo`, open **General** and turn on **Show minimap button**.

The editor cannot be opened during combat and closes when combat starts. Choosing a frame is cancelled then too.

## Panels

Type a name under **New panel** and press Enter. The panel appears in the middle of the screen and its settings open.

While the editor is open, every panel has a blue overlay with its name:

- Drag the overlay to move the panel.
- Drag the bottom right corner to resize it.
- Click it to open its settings.

A panel that waits for its frame has no overlay.

Turn on **Lock panel** in a panel's settings to remove its overlay. The panel then shows its real colors and border while the editor is open, and it cannot be dragged or clicked. Its settings still work. The lock is saved for each panel, and a duplicate of a locked panel starts unlocked.

The settings have two tabs. **Placement** covers the attached frame, size, position and stacking. **Look** covers the theme, background and border. Above the tabs the panel can be hidden, locked, renamed, duplicated or deleted. A name can be up to 40 characters long and has to be unique. A problem with a name is shown at the bottom of the window.

## Attaching a panel to a frame

Press **Choose a frame** in the panel's settings. The editor hides and the frame under the mouse is highlighted.

- Click to choose the highlighted frame.
- Scroll to switch between the frames under the mouse, from the smallest to the largest. The small one is often a single button or bar and the larger one the whole window.
- Right-click or press Esc to cancel.

A panel that was not attached then wraps around the frame and follows its size and position. A panel that was already attached keeps its size sources and offsets and only changes its frame.

| Setting | Result |
|---|---|
| Hide with it | The panel hides, fades and scales together with the frame |
| Detach | The panel stays where it is and no longer follows the frame |
| Frame name | The name of the frame, for typing it by hand |

If the frame does not exist yet, the panel waits and appears once it does. Its settings then say which frame it is waiting for.

## Size

Width and height each have their own source, chosen in the **Width** and **Height** lists.

| Source | Result |
|---|---|
| Attached frame | The same as the frame the panel is attached to, plus **Extra width** or **Extra height**, split evenly over both sides. It follows the frame by itself. For a panel that is not attached this reads **Screen** |
| Formula | Worked out from the frame's size with a formula from the list |
| Custom | The value you enter under **Custom width** or **Custom height** |

Only the settings of the chosen source are shown. **Horizontal offset** and **Vertical offset** move the panel whichever source the size has. Dragging the overlay changes the offsets. Dragging its corner changes the size, or the extra when the size comes from the frame. It does not change a size that comes from a formula.

When only the width comes from the frame, the panel can still be placed above, below or over it with **Panel point** and **Target point**. The same goes for the height and the sides. When both come from the frame, the two points are not used and are locked.

**Layer** and **Order in layer** set the stacking: the layer is the game's frame strata and the order sorts panels inside it.

## Themes

A theme is a background and a border that panels share. Changing a theme changes every panel that uses it. Themes are available in all profiles.

Choose a theme on the panel's **Look** tab. Background and border then each have their own source under **Use**:

- **Theme:** the settings show the theme's values and cannot be changed here. For a panel without a theme this reads **Default look**.
- **Custom:** starts as a copy of the theme's values. The panel then keeps its own, also when the theme changes. Switching back to **Theme** and to **Custom** again in the same session brings the earlier custom values back.

**Save as theme** makes a new theme from the panel's current look, named after the panel, and switches the panel to it.

Open **Themes** in the editor to create, change, rename, duplicate or delete a theme. The built-in themes are Blizzard Dialog, Blizzard Gold, Blizzard Tooltip, Flat, Forever Brown Tooltip, Forever Brown UI and Marble. A lock next to a theme marks it as built-in. Their pages show all their settings, locked, and a duplicate can be changed. `/bobo demo` shows one panel for each of them, in that order.

Two themes match the brown frames of the Forever client. Both have a solid black background with 50% opacity:

- **Forever Brown UI** uses the border of the action bar, the micro menu and the bag bar. It has cut corners, and its thickness is fixed.
- **Forever Brown Tooltip** is the tooltip border with a tan color, `#CCB087`. The tooltip border texture is plain grey, so it stays grey with a white color. The tan is an approximation, measured from the player frame in a screenshot.

Deleting a theme returns its panels to the default look, in every profile.

Background and border each have these settings:

| Setting | Result |
|---|---|
| Show background, Show border | Turns the background or the border off |
| Fill (background only) | **Texture** or **Solid color** |
| Texture | The texture. A background can also repeat it |
| Inset (background only) | The gap between the panel's edge and the background |
| Thickness (border only) | The size of the border. Not shown for the **Action bar** border, which has a fixed thickness |
| Color | **Custom** or one of the saved colors |

With **Custom**, the swatch next to the list opens the color window. With one of your own saved colors, the pencil button opens that color in the library. **Add to library** opens the library to add a new entry.

The list shows one of your saved colors only where you picked it. It shows a built-in color, such as Black, when the color in use matches it, and **Custom** otherwise. After you choose **Custom** it stays on **Custom** for the rest of the session.

## Color window

Every color swatch, also the ones in the library, opens the same window. The panels on screen follow each change at once.

| Part | Use |
|---|---|
| Wheel and bar | Pick the color and its brightness |
| R, G and B | Type a number from 0 to 255 |
| Opacity | Drag the slider or type a percentage. 0% is invisible |
| Hex | Type 6 or 8 hex digits in the order `RRGGBBAA`, with the opacity last. 6 digits make the color fully opaque. A leading `#` is allowed |
| New and Old | Compare the color with the one the window opened with |

Press Enter or leave the field to apply a typed value, and press Esc in a field to undo it. **OK** keeps the new color. **Cancel** or Esc brings the old color back.

The game's own color codes for text, such as `|cAARRGGBB`, put the opacity first. The Hex field does not.

## General settings

**General** in the editor holds settings for all profiles, in two sections.

Under **New panels**, **Theme for new panels** is the theme a new panel starts with, Blizzard Tooltip unless you change it. **None** starts new panels with the default look. Panels you already have keep theirs. Deleting the chosen theme sets it back to Blizzard Tooltip.

Under **Minimap**, **Show minimap button** shows or hides the button at the minimap.

## Library

The library holds your own backgrounds, borders, colors and size formulas. They appear in the lists of every panel and theme, in all profiles. Changing an entry changes everything that uses it, which means every panel and theme where you picked it from a list. A panel or theme that only happens to have the same value is left alone. Deleting an entry only removes it from the lists, and whatever used it keeps its last value.

Each kind has a page with a form to add an entry at the top. A blue **Help** box below it explains what to enter.

To add a texture:

1. Make a folder inside the game's AddOns folder, for example `_forever_\Interface\AddOns\MyTextures`. Do not use the `BoboFrames` folder, because an update can replace it.
2. Put a TGA or BLP file in it. Its width and height should each be a power of two from 32 to 1024.
3. Restart the game. It only finds new files when it starts.
4. Open **Library**, enter a name and the path from `Interface` onwards, for example `Interface\AddOns\MyTextures\wood.tga`, and press **Add**. Pasting the full Windows path works too, and so does a file ID. A preview shows whether the game found the file.

A border file is a row of eight equal squares: left, right, top and bottom edge, then the top left, top right, bottom left and bottom right corners. The top and bottom edges are stored on their side.

A formula can use `targetWidth`, `targetHeight`, numbers, `+ - * / ( )` and the functions `min`, `max` and `round`. For example `targetWidth / 2 + 10`.

The lists also hold a few game textures, four ready-made formulas and the textures other installed addons share through LibSharedMedia-3.0. A shared texture stops working when the addon it belongs to is removed.

Every entry has its own page in the navigation, under its kind. Colors from the library and a few built-in ones can be picked in every color section. Picking one of your own keeps the link to it, so changing it in the library changes everything that uses it. Choosing **Custom** or picking another color ends the link.

**Repeat the texture** repeats a background at its own size instead of stretching it.

## Profiles

A profile holds a set of panels. All characters share the profile `Default` until you switch one to another profile.

Open **Profiles** in the editor to create, choose, copy, reset or delete a profile. Copying and resetting replace the panels in the current profile, so the editor asks first.

The game writes saved settings to disk at logout and `/reload`.

If you go back to an older version of Bobo Frames, it may say that your saved data is from a newer version. It then shows no panels and does not open the editor, and your data stays as it is. Update the addon to use it again.

## Import and export

**Import and export** in the editor turns panels, themes and library entries into a string of text and back. Use it to share a layout with someone else or to copy it to another account.

### Export

Open the **Export** tab and tick what you want. The lists show the panels of the current profile, your own themes and your library entries. The string appears in the box at the bottom. Click into the box, press Ctrl+A and then Ctrl+C.

| Control | Result |
|---|---|
| Tick everything, Tick all panels, Untick everything | Change all checkboxes at once |
| Include what the selection uses | Also exports the themes of the ticked panels and the library entries that the ticked panels and themes are linked to. It is on by default, and the line above the box names what was added |

Every panel, every theme of your own and every library entry also has an **Export** button on its page. It opens the Export tab with only that one ticked.

Built-in themes are not exported, because everyone has them. General settings, the minimap button and the lock of a panel are not exported either.

### Import

Open the **Import** tab, paste a string into the box and press **Accept**. Nothing is saved until you press **Import** on the last step, and **Cancel** leaves at any point.

1. **The list** shows every item in the string, ticked. Untick what you do not want. A note next to a name tells you that the name is taken, that you already have that library entry or that the item cannot be imported, with the reason below the list.
2. **Review one by one** goes through the ticked items. Each page shows the kind of item, its name and what it holds. Change the name here if you like. **Skip this one** unticks the item. **Import without review** on the list goes straight to the next step.
3. **The summary** lists what will be imported and under which names. Press **Import**. Panels go into the current profile.

When a name is already taken, the item gets a free name such as `Chat backdrop 2`. For a panel or a theme of your own you can turn on **Replace the existing one** instead, which overwrites yours.

Themes and library entries follow the panels that use them:

- A panel follows its theme when the theme gets a new name during the import.
- When the theme is in the string but not ticked, the panel uses your own theme of that name. If you have none, the theme's look is copied into the panel.
- When the theme is neither in the string nor one of yours, the panel gets the default look where it has no settings of its own.
- A library entry you already have, with the same value, is not added again. Panels and themes from the string are linked to yours.
- A link to a library entry that is not imported is dropped. The panel or theme keeps the value.

A string from an older version of Bobo Frames is converted during the import. A string from a newer version is refused, so update the addon first. The result of the import is shown on the Import tab and written to the log.

## Commands

| Command | Result |
|---|---|
| `/bobo` | Open or close the editor |
| `/bobo demo` | Show or hide one panel for each built-in theme. They are not saved |
| `/bobo log` | Show or hide the log window |
| `/bobo version` | Print the addon version |

Any other word after `/bobo` prints this list.

## Reporting a problem

**About**, at the bottom of the editor's navigation, shows the addon version, the email address for help and the author's blog. The game cannot open links, so click a field and press Ctrl+C to copy it.

For a problem, include the log. Type `/bobo log`, press **Select all** and then Ctrl+C to copy the log. It starts with the addon version, the game version and whether you are in combat. **Clear** empties it. It includes Lua errors from Bobo Frames. It keeps the last 500 messages and is cleared by `/reload` and logout.
