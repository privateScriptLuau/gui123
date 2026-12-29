-- ModuleScript (require) oder Raw-Datei
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local Tween = game:GetService("TweenService")

local WHITE = Color3.new(1, 1, 1)
local ACCENT = Color3.fromRGB(110, 165, 255)
local DARK = Color3.fromRGB(20, 24, 34)

local function make(class, props, parent)
	local object = Instance.new(class)
	if object:IsA("GuiObject") then
		object.BorderSizePixel = 0
	end
	for key, value in props do
		object[key] = value
	end
	object.Parent = parent
	return object
end

local function glass(object, transparency, radius)
	object.BackgroundTransparency = transparency
	make("UICorner", { CornerRadius = UDim.new(0, radius or 6) }, object)
	make("UIStroke", { Color = WHITE, Transparency = 0.82, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, object)
	return object
end

local function stack(parent, direction)
	make("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder, FillDirection = direction or Enum.FillDirection.Vertical }, parent)
end

local order = 0
local function nextOrder()
	order += 1
	return order
end

local function button(parent, value, size)
	local object = make("TextButton", { Text = value, TextSize = 14, Font = Enum.Font.BuilderSansMedium, TextColor3 = WHITE, BackgroundColor3 = WHITE, AutoButtonColor = false, Size = size or UDim2.new(1, 0, 0, 28), LayoutOrder = nextOrder() }, parent)
	glass(object, 0.9)
	object.MouseEnter:Connect(function() object.BackgroundTransparency = 0.82 end)
	object.MouseLeave:Connect(function() object.BackgroundTransparency = 0.9 end)
	return object
end

local function isPress(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end

-- ruft onMove mit der Verschiebung auf, solange gedrückt wird
local function draggable(handle, onStart, onMove)
	handle.InputBegan:Connect(function(input)
		if not isPress(input) then
			return
		end
		local start = input.Position
		onStart()
		local move = UIS.InputChanged:Connect(function(change)
			if change.UserInputType == Enum.UserInputType.MouseMovement or change == input then
				onMove(change.Position - start, change.Position)
			end
		end)
		local stop
		stop = input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then
				move:Disconnect()
				stop:Disconnect()
			end
		end)
	end)
end

local function container(parent)
	local Container = {}

	function Container:AddLabel(value)
		return make("TextLabel", { Text = value, TextSize = 14, Font = Enum.Font.BuilderSansMedium, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 20), LayoutOrder = nextOrder() }, parent)
	end

	function Container:AddButton(title, callback)
		button(parent, title).Activated:Connect(callback)
	end

	function Container:AddSwitch(title, callback)
		local state = false
		local row = button(parent, "○  " .. title)
		row.Activated:Connect(function()
			state = not state
			row.Text = (state and "●  " or "○  ") .. title
			row.TextColor3 = state and ACCENT or WHITE
			callback(state)
		end)
	end

	function Container:AddSlider(title, min, max, callback)
		local bar = button(parent, `{title}: {min}`)
		local fill = make("Frame", { BackgroundColor3 = ACCENT, BackgroundTransparency = 0.6, Size = UDim2.fromScale(0, 1) }, bar)
		make("UICorner", { CornerRadius = UDim.new(0, 6) }, fill)
		local function set(x)
			local alpha = math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
			local value = math.round(min + (max - min) * alpha)
			fill.Size = UDim2.fromScale(alpha, 1)
			bar.Text = `{title}: {value}`
			callback(value)
		end
		bar.InputBegan:Connect(function(input)
			if isPress(input) then
				set(input.Position.X)
			end
		end)
		draggable(bar, function() end, function(_, position) set(position.X) end)
	end

	function Container:AddTextBox(placeholder, callback)
		local box = make("TextBox", { Text = "", PlaceholderText = placeholder, ClearTextOnFocus = false, TextSize = 14, Font = Enum.Font.BuilderSansMedium, TextColor3 = WHITE, BackgroundColor3 = WHITE, Size = UDim2.new(1, 0, 0, 28), LayoutOrder = nextOrder() }, parent)
		glass(box, 0.93)
		box.FocusLost:Connect(function() callback(box.Text) end)
	end

	function Container:AddFolder(title)
		local header = button(parent, "▸  " .. title)
		local inner = make("Frame", { Size = UDim2.new(1, -12, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Visible = false, LayoutOrder = nextOrder() }, parent)
		make("UIPadding", { PaddingLeft = UDim.new(0, 12) }, inner)
		stack(inner)
		header.Activated:Connect(function()
			inner.Visible = not inner.Visible
			header.Text = (inner.Visible and "▾  " or "▸  ") .. title
		end)
		return container(inner)
	end

	function Container:AddDropdown(title, values, callback)
		local folder = make("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = nextOrder() }, parent)
		stack(folder)
		local header = button(folder, title .. "  ▾")
		local list = make("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Visible = false, LayoutOrder = nextOrder() }, folder)
		stack(list)
		header.Activated:Connect(function() list.Visible = not list.Visible end)
		for _, value in values do
			button(list, tostring(value)).Activated:Connect(function()
				header.Text = `{title}: {value}  ▾`
				list.Visible = false
				callback(value)
			end)
		end
	end

	return Container
end

local gui = make("ScreenGui", { Name = "GlassWindow", ResetOnSpawn = false }, Players.LocalPlayer:WaitForChild("PlayerGui"))
local windows = 0
local Library = {}

function Library:AddWindow(title)
	local window = make("Frame", { Size = UDim2.fromOffset(340, 360), Position = UDim2.fromOffset(60 + windows * 360, 80), BackgroundColor3 = DARK, ClipsDescendants = true, Active = true }, gui)
	glass(window, 0.28, 10)
	windows += 1

	local top = make("Frame", { Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = WHITE, Active = true }, window)
	glass(top, 0.9, 10)
	local arrow = button(top, "▾", UDim2.fromOffset(24, 24))
	arrow.Position = UDim2.fromOffset(4, 4)
	make("TextLabel", { Text = title, TextSize = 15, Font = Enum.Font.BuilderSansBold, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, BackgroundTransparency = 1, Position = UDim2.fromOffset(36, 0), Size = UDim2.new(1, -70, 1, 0) }, top)
	local close = button(top, "×", UDim2.fromOffset(24, 24))
	close.Position = UDim2.new(1, -28, 0, 4)
	close.Activated:Connect(function() window:Destroy() end)

	local tabs = make("ScrollingFrame", { Position = UDim2.fromOffset(8, 38), Size = UDim2.new(1, -16, 0, 28), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X, ScrollingDirection = Enum.ScrollingDirection.X }, window)
	stack(tabs, Enum.FillDirection.Horizontal)
	local body = make("Frame", { Position = UDim2.fromOffset(8, 72), Size = UDim2.new(1, -16, 1, -88), BackgroundTransparency = 1 }, window)
	local grip = make("TextButton", { Text = "◢", TextSize = 12, TextColor3 = WHITE, TextTransparency = 0.5, BackgroundTransparency = 1, Size = UDim2.fromOffset(16, 16), Position = UDim2.new(1, -16, 1, -16) }, window)

	local startPosition, startSize
	draggable(top, function() startPosition = window.Position end, function(delta)
		window.Position = startPosition + UDim2.fromOffset(delta.X, delta.Y)
	end)
	draggable(grip, function() startSize = window.Size end, function(delta)
		window.Size = UDim2.fromOffset(math.max(260, startSize.X.Offset + delta.X), math.max(200, startSize.Y.Offset + delta.Y))
	end)

	local open, fullSize = true, window.Size
	arrow.Activated:Connect(function()
		if open then
			fullSize = window.Size
		end
		open = not open
		arrow.Text = open and "▾" or "▸"
		tabs.Visible, body.Visible, grip.Visible = open, open, open
		Tween:Create(window, TweenInfo.new(0.15), { Size = open and fullSize or UDim2.fromOffset(fullSize.X.Offset, 32) }):Play()
	end)

	local pages = {}
	local function select(page)
		for other, tab in pages do
			other.Visible = other == page
			tab.TextColor3 = other == page and ACCENT or WHITE
		end
	end

	local Window = {}
	function Window:AddTab(name)
		local tab = button(tabs, name, UDim2.fromOffset(90, 26))
		local page = make("ScrollingFrame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false }, body)
		stack(page)
		make("UIPadding", { PaddingRight = UDim.new(0, 6), PaddingLeft = UDim.new(0, 1), PaddingTop = UDim.new(0, 1) }, page)
		local first = next(pages) == nil
		pages[page] = tab
		tab.Activated:Connect(function() select(page) end)
		if first then
			select(page)
		end
		return container(page)
	end
	return Window
end

return Library
