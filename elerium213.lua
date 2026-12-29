local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")

local Tween = game:GetService("TweenService")
local WHITE = Color3.new(1, 1, 1)
local BACK = Color3.fromRGB(21, 22, 23)
local FIELD = Color3.fromRGB(37, 38, 40)
local GRAB = Color3.fromRGB(70, 71, 74)

local function make(class, props, parent)
	local object = Instance.new(class)
	if object:IsA("GuiObject") then object.BorderSizePixel = 0 end
	for key, value in props do object[key] = value end
	object.Parent = parent
	return object
end

local function round(object, radius)
	make("UICorner", { CornerRadius = UDim.new(0, radius or 4) }, object)
	return object
end

local function tween(object, goal, duration)
	Tween:Create(object, TweenInfo.new(duration or 0.18, Enum.EasingStyle.Quint), goal):Play()
end

local order = 0
local function nextOrder()
	order += 1
	return order
end

local function stack(parent, horizontal)
	make("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder, FillDirection = horizontal and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical }, parent)
end

local function text(parent, value, props)
	local label = make("TextLabel", { Text = value, TextSize = 13, Font = Enum.Font.GothamMedium, TextColor3 = WHITE, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Left }, parent)
	for key, val in props or {} do label[key] = val end
	return label
end

local function box(parent, color, size)
	local b = round(make("TextButton", { Text = "", AutoButtonColor = false, BackgroundColor3 = color, BackgroundTransparency = 0.08, Size = size, LayoutOrder = nextOrder() }, parent))
	local edge = make("UIStroke", { Color = WHITE, Transparency = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
	b.MouseEnter:Connect(function() tween(edge, { Transparency = 0.75 }) end)
	b.MouseLeave:Connect(function() tween(edge, { Transparency = 1 }) end)
	return b
end

local function group(parent)
	local frame = make("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = nextOrder() }, parent)
	stack(frame)
	return frame
end

local function isPress(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end

local function drag(handle, onStart, onMove)
	handle.InputBegan:Connect(function(input)
		if not isPress(input) then return end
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

local function container(parent, accent)
	local C = {}

	local function small(holder, title, callback)
		local b = box(holder, accent, UDim2.fromOffset(0, 20))
		b.AutomaticSize = Enum.AutomaticSize.X
		make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, b)
		text(b, title, { AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromScale(0, 1) })
		b.Activated:Connect(function() if callback then callback() end end)
		return b
	end

	function C:AddLabel(value)
		return text(parent, value, { Size = UDim2.new(1, 0, 0, 18), LayoutOrder = nextOrder() })
	end

	function C:AddButton(title, callback)
		return small(parent, title, callback)
	end

	function C:AddSwitch(title, callback)
		local state = false
		local row = make("TextButton", { Text = "", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 20), LayoutOrder = nextOrder() }, parent)
		local check = box(row, FIELD, UDim2.fromOffset(20, 20))
		check.Active = false
		check.Interactable = false
		local mark = text(check, "", { TextXAlignment = Enum.TextXAlignment.Center })
		text(row, title, { Position = UDim2.fromOffset(24, 0), Size = UDim2.new(1, -24, 1, 0) })
		local Switch = {}
		function Switch:Set(value)
			state = value == true
			mark.Text = "✓"
			tween(mark, { TextTransparency = state and 0 or 1, TextSize = state and 14 or 6 })
			tween(check, { BackgroundColor3 = state and accent or FIELD })
			if callback then callback(state) end
		end
		row.Activated:Connect(function() Switch:Set(not state) end)
		return Switch
	end

	function C:AddSlider(title, callback, options)
		local min, max = options and options.min or 0, options and options.max or 100
		local bar = box(parent, FIELD, UDim2.new(1, 0, 0, 20))
		local grab = round(make("Frame", { BackgroundColor3 = GRAB, Size = UDim2.new(0, 35, 1, 0) }, bar))
		text(bar, title, { TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 2 })
		local number = text(bar, tostring(min), { TextXAlignment = Enum.TextXAlignment.Right, Size = UDim2.new(1, -22, 1, 0), ZIndex = 2 })
		local Slider = {}
		function Slider:Set(value)
			value = math.clamp(math.round(value), min, max)
			local alpha = (value - min) / math.max(max - min, 1)
			tween(grab, { Position = UDim2.new(alpha, -35 * alpha, 0, 0) }, 0.1)
			number.Text = tostring(value)
			if callback then callback(value) end
		end
		local function fromX(x)
			if not (options and options.readonly) then
				Slider:Set(min + (max - min) * math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1))
			end
		end
		bar.InputBegan:Connect(function(input) if isPress(input) then fromX(input.Position.X) end end)
		drag(bar, function() end, function(_, position) fromX(position.X) end)
		return Slider
	end

	function C:AddDropdown(title, callback)
		local holder = group(parent)
		local header = box(holder, FIELD, UDim2.new(1, -20, 0, 20))
		local label = text(header, title, { Position = UDim2.fromOffset(21, 0), Size = UDim2.new(1, -50, 1, 0), Font = Enum.Font.GothamBold })
		local arrow = text(header, "⌄", { TextSize = 20, Font = Enum.Font.GothamBold, Position = UDim2.new(1, -28, 0, -4), Size = UDim2.fromOffset(18, 20) })
		local list = group(holder)
		list.Visible = false
		header.Activated:Connect(function()
			list.Visible = not list.Visible
			tween(arrow, { Rotation = list.Visible and 180 or 0 })
		end)
		local Dropdown = {}
		function Dropdown:Add(option)
			local item = box(list, FIELD, UDim2.new(1, -20, 0, 20))
			text(item, tostring(option), { Position = UDim2.fromOffset(21, 0) })
			item.Activated:Connect(function()
				label.Text = tostring(option)
				list.Visible, arrow.Rotation = false, 0
				if callback then callback(option) end
			end)
			return Dropdown
		end
		return Dropdown
	end

	function C:AddTextBox(placeholder, callback, options)
		local input = round(make("TextBox", { Text = "", PlaceholderText = placeholder, ClearTextOnFocus = false, TextSize = 13, Font = Enum.Font.GothamMedium, TextColor3 = WHITE, BackgroundColor3 = FIELD, Size = UDim2.new(1, 0, 0, 20), LayoutOrder = nextOrder() }, parent))
		input.FocusLost:Connect(function(enter)
			if not enter then return end
			if callback then callback(input.Text) end
			if not options or options.clear ~= false then input.Text = "" end
		end)
		return input
	end

	function C:AddKeybind(title, callback, options)
		local key = options and options.standard or Enum.KeyCode.E
		local waiting = false
		local b
		b = small(parent, `{title}: {key.Name}`, function() waiting = true end)
		local label = b:FindFirstChildOfClass("TextLabel")
		UIS.InputBegan:Connect(function(input, processed)
			if waiting and input.UserInputType == Enum.UserInputType.Keyboard then
				waiting, key = false, input.KeyCode
				label.Text = `{title}: {key.Name}`
			elseif not processed and input.KeyCode == key and b.Parent and callback then
				callback()
			end
		end)
	end

	function C:AddFolder(title)
		local header = box(parent, accent, UDim2.new(1, 0, 0, 20))
		local label = text(header, "▶  " .. title, { Position = UDim2.fromOffset(6, 0) })
		local inner = group(parent)
		make("UIPadding", { PaddingLeft = UDim.new(0, 10) }, inner)
		inner.Visible = false
		header.Activated:Connect(function()
			inner.Visible = not inner.Visible
			label.Text = (inner.Visible and "▼  " or "▶  ") .. title
		end)
		return container(inner, accent)
	end

	function C:AddColorPicker(callback)
		local folder = C:AddFolder("Color")
		local rgb = { 255, 255, 255 }
		for index, name in { "R", "G", "B" } do
			folder:AddSlider(name, function(value)
				rgb[index] = value
				if callback then callback(Color3.fromRGB(rgb[1], rgb[2], rgb[3])) end
			end, { min = 0, max = 255 })
		end
	end

	function C:AddConsole(options)
		local out = round(make("TextBox", { Text = "", ClearTextOnFocus = false, MultiLine = true, TextEditable = not (options and options.readonly), TextWrapped = true, TextSize = 13, Font = Enum.Font.Code, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, BackgroundColor3 = FIELD, ClipsDescendants = true, Size = UDim2.new(1, 0, 0, options and options.y or 120), LayoutOrder = nextOrder() }, parent))
		local Console = {}
		function Console:Get() return out.Text end
		function Console:Set(value) out.Text = value end
		function Console:Log(message) out.Text ..= message .. "\n" end
		return Console
	end

	function C:AddHorizontalAlignment()
		local line = make("Frame", { Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, LayoutOrder = nextOrder() }, parent)
		stack(line, true)
		local Row = {}
		function Row:AddButton(title, callback) return small(line, title, callback) end
		return Row
	end

	return C
end

local gui = make("ScreenGui", { Name = "Elerium", ResetOnSpawn = false }, Players.LocalPlayer:WaitForChild("PlayerGui"))
local Library = {}
local count = 0

function Library:AddWindow(title, options)
	options = options or {}
	local accent = options.main_color or Color3.fromRGB(41, 74, 122)
	local minimum = options.min_size or Vector2.new(247, 336)

	local window = round(make("Frame", { Size = UDim2.fromOffset(minimum.X, minimum.Y), Position = UDim2.fromOffset(60 + count * (minimum.X + 16), 80), BackgroundColor3 = BACK, BackgroundTransparency = 0.12, ClipsDescendants = true, Active = true }, gui), 6)
	make("UIStroke", { Color = WHITE, Transparency = 0.88 }, window)
	count += 1

	local top = round(make("Frame", { Size = UDim2.new(1, 0, 0, 26), BackgroundColor3 = accent, BackgroundTransparency = 0.05, Active = true }, window), 6)
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, Color3.fromRGB(190, 190, 200)) }, top)
	local pop = make("UIScale", { Scale = 0.85 }, window)
	tween(pop, { Scale = 1 }, 0.3)
	local arrow = make("TextButton", { Text = "▼", TextSize = 12, TextColor3 = WHITE, BackgroundTransparency = 1, Size = UDim2.fromOffset(26, 26) }, top)
	text(top, title, { Font = Enum.Font.GothamBold, Position = UDim2.fromOffset(28, 0), Size = UDim2.new(1, -32, 1, 0) })

	local tabs = round(make("Frame", { Position = UDim2.fromOffset(13, 30), Size = UDim2.new(1, -27, 0, 25), BackgroundColor3 = FIELD }, window))
	stack(tabs, true)
	local line = make("Frame", { Position = UDim2.fromOffset(13, 55), Size = UDim2.new(1, -27, 0, 2), BackgroundColor3 = accent }, window)
	local body = make("Frame", { Position = UDim2.fromOffset(13, 62), Size = UDim2.new(1, -27, 1, -76), BackgroundTransparency = 1 }, window)
	local grip = make("TextButton", { Text = "◢", TextSize = 10, TextColor3 = accent, BackgroundTransparency = 1, Size = UDim2.fromOffset(12, 12), Position = UDim2.new(1, -12, 1, -12) }, window)
	local resizable = options.can_resize ~= false
	grip.Visible = resizable

	local startPosition, startSize
	drag(top, function() startPosition = window.Position end, function(delta)
		tween(window, { Position = startPosition + UDim2.fromOffset(delta.X, delta.Y) }, 0.08)
	end)
	drag(grip, function() startSize = window.Size end, function(delta)
		window.Size = UDim2.fromOffset(math.max(minimum.X, startSize.X.Offset + delta.X), math.max(minimum.Y, startSize.Y.Offset + delta.Y))
	end)

	local open, fullSize = true, window.Size
	arrow.Activated:Connect(function()
		if open then fullSize = window.Size end
		open = not open
		tween(arrow, { Rotation = open and 0 or -90 })
		grip.Visible = open and resizable
		tween(window, { Size = open and fullSize or UDim2.fromOffset(fullSize.X.Offset, 26) }, 0.25)
	end)
	UIS.InputBegan:Connect(function(input, processed)
		if not processed and input.KeyCode == (options.toggle_key or Enum.KeyCode.RightShift) then
			window.Visible = not window.Visible
		end
	end)

	local pages = {}
	local function show(page)
		for other, tab in pages do
			other.Visible = other == page
			tween(tab, { BackgroundTransparency = other == page and 0 or 1 })
		end
	end

	local Window = {}
	function Window:AddTab(name)
		local tab = box(tabs, GRAB, UDim2.fromOffset(0, 25))
		tab.AutomaticSize = Enum.AutomaticSize.X
		make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, tab)
		text(tab, name, { AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromScale(0, 1) })
		local page = make("ScrollingFrame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ScrollBarThickness = 2, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false }, body)
		stack(page)
		local first = next(pages) == nil
		pages[page] = tab
		tab.BackgroundTransparency = 1
		tab.Activated:Connect(function()
			show(page)
			page.Position = UDim2.fromOffset(12, 0)
			tween(page, { Position = UDim2.fromOffset(0, 0) })
		end)
		if first then show(page) end
		local Tab = container(page, accent)
		function Tab:Show() show(page) end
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
