--[[
	topbarClient.client.lua
	Author: @cocacolarocks19

	Client test script for VortexTopBar (ReplicatedStorage.Icon), demonstrating
	how to create an icon button, configure default/selected images and color
	locking, and attach a dropdown menu with callbacks.

	VortexTopBar.new(): table - Creates a topbar icon button.
	icon:SetImage(imageID, size): () - Sets the default "/texture/" icon.
	icon:SetSelectedImage(imageID, size): () - Sets the active "/texture/" icon.
	icon:SetColorLock(locked): () - Prevents automatic ImageColor3 changes.
	icon:SetDropdown(items): () - Configures dropdown options and callbacks.
]]

--// Services
local ReplicatedStorage = game:GetService("ReplicatedStorage")

--// Modules
local VortexTopBar = require(ReplicatedStorage.VortexTopBar)

--// Configuration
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

--// Initialization
task.wait(1)

local icon = VortexTopBar.new()
icon:SetImage(ICON_DEFAULT_ID, ICON_SCALE)
icon:SetSelectedImage(ICON_SELECTED_ID, ICON_SCALE)
icon:SetColorLock(LOCK_ICON_COLOR)
icon:SetDropdown(DROPDOWN_ITEMS)
