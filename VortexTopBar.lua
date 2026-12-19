--[[
	VortexTopBar.lua
	Author: @cocacolarocks19

	Creates and manages topbar icon buttons and optional dropdown menus for
	Vortex Studio UI, with hover and active states, default and selected
	"/texture/" images, color locking, and visibility/cleanup controls.

	Icon.new(): table - Creates a new topbar button and adds it to Icon.Buttons.

	Icon:SetImage(number imageID, number? size): () - Sets the default
	"/texture/" image and optional scale size for the button.

	Icon:SetSelectedImage(number imageID, number? size): () - Sets the
	"/texture/" image and optional scale size used while the button is active.

	Icon:SetColorLock(boolean locked): () - Locks or unlocks automatic
	ImageColor3 changes on hover, selection, and deselection.

	Icon:SetDropdown(table items): () - Builds or replaces a dropdown menu under
	the button with optional "/texture/" item icons and click callbacks.

	Icon:SetEnabled(boolean state): () - Shows or hides the topbar GUI and
	updates button visuals and open dropdowns.

	Icon:Destroy(): () - Disconnects button and dropdown connections, destroys
	the button UI, and removes it from Icon.Buttons.
]]

--// Services
local Players = game:GetService("Players")

--// Configuration
local STROKE_PROPS = {
	Default = {
		Color = Color3.fromRGB(96, 77, 129),
		Transparency = 0.75,
	},
	Hover = {
		Color = Color3.fromRGB(102, 49, 196),
		Transparency = 0,
	},
}

local IMAGE_PROPS = {
	Hover = {
		Color = Color3.fromRGB(255, 255, 255),
	},
	Default = {
		Color = Color3.fromRGB(169, 169, 185),
	},
	Active = {
		-- Note: Color3.fromRGB values above 255 clamp to 255
		Color = Color3.fromRGB(255, 139, 250),
	},
}

local DROPDOWN_PROPS = {
	BackgroundColor = Color3.fromRGB(9, 8, 20),
	OptionHoverColor = Color3.fromRGB(28, 22, 48),
	TextColor = Color3.fromRGB(220, 220, 235),
	OptionHeight = 28,
	Width = 156,
	Padding = 4,
	IconGap = 6,
}

--// Module State
local Icon = {}
Icon.__index = Icon
Icon.Buttons = {}

local TopbarGui: ScreenGui
local TopbarFrame: Frame

--// Private UI Helpers
local function formatTexture(imageID: number): string
	return "/texture/" .. tostring(imageID)
end

local function getButtonParts(buttonInstance: TextButton): (Frame?, ImageLabel?, UIStroke?)
	local frame = buttonInstance:FindFirstChildOfClass("Frame")
	if not frame then
		return nil, nil, nil
	end

	local imageLabel = frame:FindFirstChildOfClass("ImageLabel")
	local stroke = frame:FindFirstChildOfClass("UIStroke")
	return frame, imageLabel, stroke
end

local function refreshButtonVisual(self, isHovered: boolean)
	local _, imageLabel, _ = getButtonParts(self.ButtonInstance)
	if not imageLabel then
		return
	end

	if self.IsActive and self._selectedImage then
		imageLabel.Image = formatTexture(self._selectedImage)
		local scale = self._selectedImageSize or self._defaultImageSize
		if scale then
			imageLabel.Size = UDim2.fromScale(scale, scale)
		end
	elseif self._defaultImage then
		imageLabel.Image = formatTexture(self._defaultImage)
		if self._defaultImageSize then
			imageLabel.Size = UDim2.fromScale(self._defaultImageSize, self._defaultImageSize)
		end
	end

	if not self._lockImageColor then
		if self.IsActive then
			imageLabel.ImageColor3 = IMAGE_PROPS.Active.Color
		else
			imageLabel.ImageColor3 = isHovered and IMAGE_PROPS.Hover.Color or IMAGE_PROPS.Default.Color
		end
	end
end

local function clearDropdown(self)
	if self._dropdownConnections then
		for _, conn in self._dropdownConnections do
			conn:Disconnect()
		end
	end
	self._dropdownConnections = {}

	if self._dropdownFrame then
		self._dropdownFrame:Destroy()
		self._dropdownFrame = nil
	end
end

local function setDropdownVisible(self, visible: boolean)
	if not self._dropdownFrame then
		return
	end
	self._dropdownFrame.Visible = visible
end

local function createDropdownOption(self, index: number, item, dropdownFrame: Frame)
	local hasIcon = item.Image ~= nil
	local textLeftOffset = hasIcon and (DROPDOWN_PROPS.OptionHeight + DROPDOWN_PROPS.IconGap) or 6

	local optionButton = Instance.new("TextButton")
	optionButton.Name = "Option_" .. index
	optionButton.LayoutOrder = index
	optionButton.Size = UDim2.new(1, 0, 0, DROPDOWN_PROPS.OptionHeight)
	optionButton.BackgroundColor3 = DROPDOWN_PROPS.BackgroundColor
	optionButton.BackgroundTransparency = 1
	optionButton.Text = item.Text
	optionButton.TextColor3 = DROPDOWN_PROPS.TextColor
	optionButton.TextSize = 14
	optionButton.TextXAlignment = Enum.TextXAlignment.Left
	optionButton.ZIndex = 11
	optionButton.Parent = dropdownFrame

	local textPadding = Instance.new("UIPadding")
	textPadding.PaddingLeft = UDim.new(0, textLeftOffset)
	textPadding.Parent = optionButton

	local optionCorner = Instance.new("UICorner")
	optionCorner.CornerRadius = UDim.new(0, 6)
	optionCorner.Parent = optionButton

	local optionIcon: ImageLabel?
	if hasIcon then
		local iconLabel = Instance.new("ImageLabel")
		iconLabel.Name = "Icon"
		iconLabel.AnchorPoint = Vector2.new(0, 0.5)
		iconLabel.Position = UDim2.new(0, -textLeftOffset + 2, 0.5, 0)
		iconLabel.Size = UDim2.fromOffset(18, 18)
		iconLabel.BackgroundTransparency = 1
		iconLabel.Image = formatTexture(item.Image)
		iconLabel.ImageColor3 = IMAGE_PROPS.Default.Color
		iconLabel.ZIndex = 12
		iconLabel.Parent = optionButton
		optionIcon = iconLabel
	end

	table.insert(self._dropdownConnections, optionButton.MouseEnter:Connect(function()
		optionButton.BackgroundColor3 = DROPDOWN_PROPS.OptionHoverColor
		optionButton.BackgroundTransparency = 0.2
		if optionIcon then
			optionIcon.ImageColor3 = IMAGE_PROPS.Hover.Color
		end
	end))

	table.insert(self._dropdownConnections, optionButton.MouseLeave:Connect(function()
		optionButton.BackgroundTransparency = 1
		if optionIcon then
			optionIcon.ImageColor3 = IMAGE_PROPS.Default.Color
		end
	end))

	table.insert(self._dropdownConnections, optionButton.MouseButton1Click:Connect(function()
		if item.Callback then
			item.Callback()
		end
		self.IsActive = false
		setDropdownVisible(self, false)
		refreshButtonVisual(self, false)
	end))
end

local function createButtonInstance(): (TextButton, ImageLabel)
	local button = Instance.new("TextButton")
	button.Name = "Button"
	button.Text = ""
	button.Size = UDim2.fromOffset(35, 35)
	button.BackgroundTransparency = 1

	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundTransparency = 0.1
	frame.BackgroundColor3 = Color3.fromRGB(9, 8, 20)
	frame.Parent = button

	local uiCorner = Instance.new("UICorner")
	uiCorner.CornerRadius = UDim.new(0, 8)
	uiCorner.Parent = frame

	local uiStroke = Instance.new("UIStroke")
	uiStroke.Thickness = 1
	uiStroke.Color = STROKE_PROPS.Default.Color
	uiStroke.Transparency = STROKE_PROPS.Default.Transparency
	uiStroke.Parent = frame

	local imageLabel = Instance.new("ImageLabel")
	imageLabel.Position = UDim2.fromScale(0.5, 0.5)
	imageLabel.AnchorPoint = Vector2.new(0.5, 0.5)
	imageLabel.Size = UDim2.fromScale(1, 1)
	imageLabel.BackgroundTransparency = 1
	imageLabel.ImageColor3 = IMAGE_PROPS.Default.Color
	imageLabel.Parent = frame

	button.Parent = TopbarFrame
	return button, imageLabel
end

local function createSpacerButton()
	local spacer = Icon.new()
	local frame, _, stroke = getButtonParts(spacer.ButtonInstance)
	if frame then
		frame.BackgroundTransparency = 1
	end
	if stroke then
		stroke.Transparency = 1
	end
end

local function initTopbar()
	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "VortexTopBar_Gui"
	screenGui.ResetOnSpawn = false

	local topbarFrame = Instance.new("Frame")
	topbarFrame.Size = UDim2.new(1, 0, 0, 56)
	topbarFrame.BackgroundTransparency = 1
	topbarFrame.Parent = screenGui

	local uiPadding = Instance.new("UIPadding")
	uiPadding.PaddingTop = UDim.new(0, 10)
	uiPadding.PaddingBottom = UDim.new(0, 10)
	uiPadding.PaddingLeft = UDim.new(0, 11)
	uiPadding.PaddingRight = UDim.new(0, 11)
	uiPadding.Parent = topbarFrame

	local uiListLayout = Instance.new("UIListLayout")
	uiListLayout.FillDirection = Enum.FillDirection.Horizontal
	uiListLayout.Padding = UDim.new(0, 7)
	uiListLayout.Parent = topbarFrame

	screenGui.Parent = Players.LocalPlayer.PlayerGui
	TopbarGui = screenGui
	TopbarFrame = topbarFrame

	createSpacerButton() -- MenuButton invisible space
	createSpacerButton() -- ChatButton invisible space
end

--// Public Methods
function Icon:SetColorLock(locked: boolean)
	self._lockImageColor = locked
	if not locked then
		refreshButtonVisual(self, false)
	end
end

function Icon:SetDropdown(items: { { Text: string, Image: number?, Callback: (() -> ())? } })
	clearDropdown(self)

	if not items or #items == 0 then
		return
	end

	local totalHeight = (#items * DROPDOWN_PROPS.OptionHeight) + (DROPDOWN_PROPS.Padding * 2)

	local dropdownFrame = Instance.new("Frame")
	dropdownFrame.Name = "Dropdown"
	dropdownFrame.Size = UDim2.fromOffset(DROPDOWN_PROPS.Width, totalHeight)
	dropdownFrame.Position = UDim2.new(0, 0, 1, 6)
	dropdownFrame.BackgroundColor3 = DROPDOWN_PROPS.BackgroundColor
	dropdownFrame.BackgroundTransparency = 0.08
	dropdownFrame.Visible = self.IsActive
	dropdownFrame.ZIndex = 10
	dropdownFrame.Parent = self.ButtonInstance

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = dropdownFrame

	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 1
	stroke.Color = STROKE_PROPS.Default.Color
	stroke.Transparency = 0.35
	stroke.Parent = dropdownFrame

	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, DROPDOWN_PROPS.Padding)
	padding.PaddingBottom = UDim.new(0, DROPDOWN_PROPS.Padding)
	padding.PaddingLeft = UDim.new(0, DROPDOWN_PROPS.Padding)
	padding.PaddingRight = UDim.new(0, DROPDOWN_PROPS.Padding)
	padding.Parent = dropdownFrame

	local listLayout = Instance.new("UIListLayout")
	listLayout.SortOrder = Enum.SortOrder.LayoutOrder
	listLayout.Padding = UDim.new(0, 2)
	listLayout.Parent = dropdownFrame

	for index, item in ipairs(items) do
		createDropdownOption(self, index, item, dropdownFrame)
	end

	self._dropdownFrame = dropdownFrame
end

function Icon:SetImage(imageID: number, size: number?)
	self._defaultImage = imageID
	if size then
		self._defaultImageSize = size
	end

	local _, imageLabel, _ = getButtonParts(self.ButtonInstance)
	if imageLabel then
		imageLabel.Image = formatTexture(imageID)
		if size then
			imageLabel.Size = UDim2.fromScale(size, size)
		end
	end

	refreshButtonVisual(self, false)
end

function Icon:SetSelectedImage(imageID: number, size: number?)
	self._selectedImage = imageID
	self._selectedImageSize = size

	if self.IsActive then
		refreshButtonVisual(self, false)
	end
end

function Icon:SetEnabled(state: boolean)
	TopbarGui.Enabled = state
	for _, button in Icon.Buttons do
		local _, _, stroke = getButtonParts(button.ButtonInstance)
		if stroke then
			stroke.Color = STROKE_PROPS.Default.Color
			stroke.Transparency = STROKE_PROPS.Default.Transparency
		end

		refreshButtonVisual(button, false)
		setDropdownVisible(button, state and button.IsActive or false)
	end
end

function Icon:Destroy()
	for _, connection in self._connections do
		connection:Disconnect()
	end
	clearDropdown(self)

	self.ButtonInstance:Destroy()

	local index = table.find(Icon.Buttons, self)
	if index then
		table.remove(Icon.Buttons, index)
	end
end

--// Constructor
function Icon.new()
	local self = setmetatable({}, Icon)
	local button, _ = createButtonInstance()
	local _, _, uiStroke = getButtonParts(button)

	self.ButtonInstance = button
	self.IsActive = false
	self._lockImageColor = false
	self._connections = {}
	self._dropdownConnections = {}

	table.insert(self._connections, button.MouseEnter:Connect(function()
		if uiStroke then
			uiStroke.Color = STROKE_PROPS.Hover.Color
			uiStroke.Transparency = STROKE_PROPS.Hover.Transparency
		end
		refreshButtonVisual(self, true)
	end))

	table.insert(self._connections, button.MouseLeave:Connect(function()
		if uiStroke then
			uiStroke.Color = STROKE_PROPS.Default.Color
			uiStroke.Transparency = STROKE_PROPS.Default.Transparency
		end
		refreshButtonVisual(self, false)
	end))

	table.insert(self._connections, button.MouseButton1Click:Connect(function()
		self.IsActive = not self.IsActive
		refreshButtonVisual(self, true)
		setDropdownVisible(self, self.IsActive)
	end))

	table.insert(Icon.Buttons, self)
	return self
end

--// Initialization
initTopbar()

return Icon
