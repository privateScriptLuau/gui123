-- ModuleScript (require) oder Raw-Datei
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local Tween = game:GetService("TweenService")

local WHITE = Color3.new(1, 1, 1)
local ACCENT = Color3.fromRGB(41, 74, 122)
local DARK = Color3.fromRGB(15, 15, 18)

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
	make("UICorner", { CornerRadius = UDim.new(0, radius or 3) }, object)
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
	local object = make("TextButton", { Text = value, TextSize = 14, Font = Enum.Font.Code, TextColor3 = WHITE, AutoButtonColor = false, Size = size or UDim2.new(1, 0, 0, 28), LayoutOrder = nextOrder() }, parent)
	object.BackgroundColor3 = ACCENT
	glass(object, 0.35)
	object.MouseEnter:Connect(function() object.BackgroundTransparency = 0.15 end)
	object.MouseLeave:Connect(function() object.BackgroundTransparency = 0.35 end)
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
		return make("TextLabel", { Text = value, TextSize = 14, Font = Enum.Font.Code, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 20), LayoutOrder = nextOrder() }, parent)
	end

	function Container:AddButton(title, callback)
		button(parent, title).Activated:Connect(callback)
	end

	function Container:AddSwitch(title, callback)
		local state = false
		local row = button(parent, "[  ]  " .. title)
		row.TextXAlignment = Enum.TextXAlignment.Left
		make("UIPadding", { PaddingLeft = UDim.new(0, 8) }, row)
		local Switch = {}
		function Switch:Set(value)
			state = value == true
			row.Text = (state and "[✓]  " or "[  ]  ") .. title
			if callback then callback(state) end
		end
		row.Activated:Connect(function() Switch:Set(not state) end)
		return Switch
	end

	function Container:AddSlider(title, callback, options)
		local min, max = options and options.min or 0, options and options.max or 100
		local bar = button(parent, `{title}: {min}`)
		local fill = make("Frame", { BackgroundColor3 = WHITE, BackgroundTransparency = 0.75, Size = UDim2.fromScale(0, 1) }, bar)
		local Slider = {}
		function Slider:Set(value)
			value = math.clamp(math.round(value), min, max)
			fill.Size = UDim2.fromScale((value - min) / math.max(max - min, 1), 1)
			bar.Text = `{title}: {value}`
			if callback then callback(value) end
		end
		local function fromX(x)
			if not (options and options.readonly) then
				Slider:Set(min + (max - min) * math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1))
			end
		end
		bar.InputBegan:Connect(function(input)
			if isPress(input) then fromX(input.Position.X) end
		end)
		draggable(bar, function() end, function(_, position) fromX(position.X) end)
		return Slider
	end

	function Container:AddTextBox(placeholder, callback, options)
		local box = make("TextBox", { Text = "", PlaceholderText = placeholder, ClearTextOnFocus = false, TextSize = 14, Font = Enum.Font.Code, TextColor3 = WHITE, BackgroundColor3 = WHITE, Size = UDim2.new(1, 0, 0, 28), LayoutOrder = nextOrder() }, parent)
		glass(box, 0.93)
		box.FocusLost:Connect(function(enter)
			if not enter then return end
			if callback then callback(box.Text) end
			if not options or options.clear ~= false then box.Text = "" end
		end)
		return box
	end

	function Container:AddKeybind(title, callback, options)
		local key = options and options.standard or Enum.KeyCode.E
		local waiting = false
		local row = button(parent, `{title}: {key.Name}`)
		row.Activated:Connect(function()
			waiting = true
			row.Text = title .. ": ..."
		end)
		UIS.InputBegan:Connect(function(input, processed)
			if waiting and input.UserInputType == Enum.UserInputType.Keyboard then
				waiting, key = false, input.KeyCode
				row.Text = `{title}: {key.Name}`
			elseif not processed and input.KeyCode == key and row.Parent and callback then
				callback()
			end
		end)
	end

	function Container:AddDropdown(title, callback)
		local folder = make("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = nextOrder() }, parent)
		stack(folder)
		local header = button(folder, title .. "  ▼")
		local list = make("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Visible = false, LayoutOrder = nextOrder() }, folder)
		stack(list)
		header.Activated:Connect(function() list.Visible = not list.Visible end)
		local Dropdown = {}
		function Dropdown:Add(option)
			button(list, tostring(option)).Activated:Connect(function()
				header.Text = `{title}: {option}  ▼`
				list.Visible = false
				if callback then callback(option) end
			end)
			return Dropdown
		end
		return Dropdown
	end

	function Container:AddColorPicker(callback)
		local inner = Container:AddFolder("Farbe")
		local rgb = { 255, 255, 255 }
		for index, name in { "R", "G", "B" } do
			inner:AddSlider(name, function(value)
				rgb[index] = value
				if callback then callback(Color3.fromRGB(rgb[1], rgb[2], rgb[3])) end
			end, { min = 0, max = 255 })
		end
	end

	function Container:AddConsole(options)
		local box = make("TextBox", { Text = "", ClearTextOnFocus = false, MultiLine = true, TextEditable = not (options and options.readonly), TextWrapped = true, TextSize = 13, Font = Enum.Font.Code, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, BackgroundColor3 = Color3.new(), Size = UDim2.new(1, 0, 0, options and options.y or 120), ClipsDescendants = true, LayoutOrder = nextOrder() }, parent)
		glass(box, 0.6)
		local Console = {}
		function Console:Get() return box.Text end
		function Console:Set(value) box.Text = value end
		function Console:Log(message) box.Text ..= message .. "\n" end
		return Console
	end

	function Container:AddHorizontalAlignment()
		local line = make("Frame", { Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1, LayoutOrder = nextOrder() }, parent)
		stack(line, Enum.FillDirection.Horizontal)
		local Row = {}
		function Row:AddButton(title, callback)
			button(line, title, UDim2.fromOffset(100, 28)).Activated:Connect(callback)
		end
		return Row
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

function Library:AddWindow(title, options)
	options = options or {}
	ACCENT = options.main_color or Color3.fromRGB(41, 74, 122)
	local minimum = options.min_size or Vector2.new(260, 200)
	local window = make("Frame", { Size = UDim2.fromOffset(math.max(340, minimum.X), math.max(360, minimum.Y)), Position = UDim2.fromOffset(60 + windows * 360, 80), BackgroundColor3 = DARK, ClipsDescendants = true, Active = true }, gui)
	glass(window, 0.28, 10)
	windows += 1

	local top = make("Frame", { Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = ACCENT, Active = true }, window)
	glass(top, 0.15, 6)
	local arrow = button(top, "▾", UDim2.fromOffset(24, 24))
	arrow.Position = UDim2.fromOffset(4, 4)
	make("TextLabel", { Text = title, TextSize = 15, Font = Enum.Font.Code, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, BackgroundTransparency = 1, Position = UDim2.fromOffset(36, 0), Size = UDim2.new(1, -70, 1, 0) }, top)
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
		window.Size = UDim2.fromOffset(math.max(minimum.X, startSize.X.Offset + delta.X), math.max(minimum.Y, startSize.Y.Offset + delta.Y))
	end)

	if options.can_resize == false then grip:Destroy() end
	UIS.InputBegan:Connect(function(input, processed)
		if not processed and input.KeyCode == (options.toggle_key or Enum.KeyCode.RightShift) and window.Parent then
			window.Visible = not window.Visible
		end
	end)

	local open, fullSize = true, window.Size
	arrow.Activated:Connect(function()
		if open then
			fullSize = window.Size
		end
		open = not open
		arrow.Text = open and "▾" or "▸"
		tabs.Visible, body.Visible, grip.Visible = open, open, open and options.can_resize ~= false
		Tween:Create(window, TweenInfo.new(0.15), { Size = open and fullSize or UDim2.fromOffset(fullSize.X.Offset, 32) }):Play()
	end)

	local pages = {}
	local function select(page)
		for other, tab in pages do
			other.Visible = other == page
			tab.TextTransparency = other == page and 0 or 0.45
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
		local Tab = container(page)
		function Tab:Show() select(page) end
		return Tab
	end
	return Window
end

function Library:FormatWindows()
	local x = 40
	for _, window in gui:GetChildren() do
		window.Position = UDim2.fromOffset(x, 80)
		x += window.Size.X.Offset + 16
	end
end

return Library
