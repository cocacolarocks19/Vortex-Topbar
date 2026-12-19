# Vortex-Topbar

- **Inspired by TopbarPlus (https://github.com/1ForeverHD/TopbarPlus) — I hope to bring this into Vortex for everyone to use!**

A lightweight topbar icon and dropdown system built for **Vortex Studio** UI. It creates and manages topbar buttons inside `PlayerGui`, supports default and selected `/texture/` icons, color locking, dropdown menus with optional icons and callbacks, visibility toggling, and connection/instance cleanup.

---

## Features

- **Topbar Buttons:** Creates styled icon buttons inside a horizontal topbar frame (`VortexTopBar_Gui`), including invisible spacing slots at the start of the bar.
- **Selected & Default Images:** Switch between deselected and active `/texture/` images and optional scale sizes.
- **Color Locking:** Lock an icon's `ImageColor3` so hover, selection, and deselection states do not tint it.
- **Dropdown Menus:** Attach a dropdown list below any icon with optional `/texture/` icons per item, hover highlights, click callbacks, and automatic closing on selection or when disabled.
- **Clean Lifecycle:** Toggle topbar visibility with `SetEnabled` and disconnect signals / destroy UI cleanly with `Destroy`.

---

## Setup

1. Place the `VortexTopBar` module in `ReplicatedStorage` (for example, `ReplicatedStorage.VortexTopBar`).
2. Require the module from a client script (for example, inside `StarterPlayerScripts`).
3. Use `/texture/<AssetId>` paths for images (handled automatically when passing a numeric asset ID to `SetImage`, `SetSelectedImage`, or dropdown `Image` entries).

---

## Quick Example

```lua
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local VortexTopBar = require(ReplicatedStorage.VortexTopBar)

local ICON_DEFAULT_ID = 12072
local ICON_SELECTED_ID = 12073
local ICON_SCALE = 0.75
local LOCK_ICON_COLOR = true

local DROPDOWN_ITEMS = {
	{
		Text = "Option 1",
		Image = 12072, -- becomes "/texture/2781"
		Callback = function()
			print("Clicked Option 1")
		end,
	},
	{
		Text = "Option 2", -- text-only row (no Image)
		Callback = function()
			print("Clicked Option 2")
		end,
	},
}
local icon = VortexTopBar.new()
icon:SetImage(ICON_DEFAULT_ID, ICON_SCALE)
icon:SetSelectedImage(ICON_SELECTED_ID, ICON_SCALE)
icon:SetColorLock(LOCK_ICON_COLOR)
icon:SetDropdown(DROPDOWN_ITEMS)
```

---

## API Reference

- **`VortexTopBar.new()`** — Creates a new topbar icon button, connects hover/click events, and adds it to `VortexTopBar.Buttons`.
- **`icon:SetImage(imageID, size?)`** — Sets the default `/texture/` image and optional scale size for the icon.
- **`icon:SetSelectedImage(imageID, size?)`** — Sets the `/texture/` image and optional scale size used when `IsActive` is `true`.
- **`icon:SetColorLock(locked)`** — Locks (`true`) or unlocks (`false`) automatic `ImageColor3` updates on hover, active, and default states.
- **`icon:SetDropdown(items)`** — Builds or replaces a dropdown menu under the button. Each item supports `{ Text: string, Image: number?, Callback: (() -> ())? }`.
- **`VortexTopBar:SetEnabled(state)`** — Shows or hides `VortexTopBar_Gui`, refreshes button visuals, and hides/restores open dropdowns.
- **`icon:Destroy()`** — Disconnects button and dropdown connections, destroys the button UI, and removes it from `VortexTopBar.Buttons`.****
