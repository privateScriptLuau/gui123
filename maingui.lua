-- ModuleScript "MacHub" -> ReplicatedStorage (Nutzung per require aus einem LocalScript)
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local Tween = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")

local LOGO = "rbxthumb://type=Asset&id=76709341838916&w=150&h=150"
local me = Players.LocalPlayer

-- LUCIDE-ICONS (Asset-IDs aus der Fluent-Library von dawid-scripts)
local ICONS = {
	house = 10723407389,
	settings = 10734950309,
	gift = 10723396402,
	gamepad = 10723395457,
	gem = 10723396000,
	ghost = 10723396107,
	globe = 10723404337,
	hammer = 10723405360,
}
ICONS.sparkles = ICONS.gift
ICONS.user = ICONS.ghost

---------------------------------------------------------------- UI-Bibliothek
local WHITE = Color3.new(1, 1, 1)
local ACCENT = Color3.fromRGB(214, 48, 62)
local DARK = Color3.fromRGB(14, 34, 26)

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

-- Alles, was die Akzentfarbe benutzt, wird hier gemerkt
local themed = {}
local function theme(object, apply)
	themed[object] = apply
	object.Destroying:Connect(function() themed[object] = nil end)
	apply(ACCENT)
end
local function setAccent(color)
	ACCENT = color
	for _, apply in themed do
		apply(color)
	end
end

local function tween(object, goal)
	Tween:Create(object, TweenInfo.new(0.22, Enum.EasingStyle.Quint), goal):Play()
end

-- Glas: runde Ecken, Transparenz, Lichtkante
local function glass(object, radius, transparency)
	object.BackgroundColor3 = WHITE
	object.BackgroundTransparency = transparency or 0.92
	make("UICorner", { CornerRadius = UDim.new(0, radius or 10) }, object)
	local stroke = make("UIStroke", { Color = WHITE, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, object)
	make("UIGradient", { Rotation = 60, Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.45),
		NumberSequenceKeypoint.new(0.5, 0.92),
		NumberSequenceKeypoint.new(1, 0.7),
	}) }, stroke)
	return object
end

-- Weicher Leuchtschein aus mehreren Ringen
local function glow(object, layers, width, color)
	local radius = object:FindFirstChildOfClass("UICorner")
	for i = 1, layers do
		local grow = (i - 1) * width * 2
		local ring = make("Frame", { Name = "Glow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, grow, 1, grow), BackgroundTransparency = 1 }, object)
		make("UICorner", { CornerRadius = (radius and radius.CornerRadius or UDim.new(0, 8)) + UDim.new(0, (i - 1) * width) }, ring)
		local stroke = make("UIStroke", { Thickness = width, Transparency = 0.55 + 0.45 * (i - 1) / layers }, ring)
		if color then
			stroke.Color = color
		else
			theme(stroke, function(c) stroke.Color = c end)
		end
	end
end

local function text(parent, value, size, props)
	local label = make("TextLabel", {
		Text = value, TextSize = size or 14, Font = Enum.Font.BuilderSansMedium,
		TextColor3 = WHITE, BackgroundTransparency = 1,
		TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
		Size = UDim2.fromScale(1, 1),
	}, parent)
	for key, val in props or {} do
		label[key] = val
	end
	return label
end

local order = 0
local function nextOrder()
	order += 1
	return order
end

local function stack(parent, gap)
	make("UIListLayout", { Padding = UDim.new(0, gap), SortOrder = Enum.SortOrder.LayoutOrder }, parent)
end

local function pad(parent, amount)
	local size = UDim.new(0, amount)
	make("UIPadding", { PaddingTop = size, PaddingBottom = size, PaddingLeft = size, PaddingRight = size }, parent)
end

local function card(parent, height)
	local button = make("TextButton", {
		Text = "", AutoButtonColor = false,
		Size = UDim2.new(1, 0, 0, height or 38), LayoutOrder = nextOrder(),
	}, parent)
	glass(button, 6)
	button.ClipsDescendants = true
	local press = make("UIScale", {}, button)
	button.InputBegan:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		press.Scale = 0.97
		tween(press, { Scale = 1 })
		local ripple = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(0, 0), Position = UDim2.fromOffset(input.Position.X - button.AbsolutePosition.X, input.Position.Y - button.AbsolutePosition.Y), BackgroundColor3 = ACCENT, BackgroundTransparency = 0.6 }, button)
		make("UICorner", { CornerRadius = UDim.new(1, 0) }, ripple)
		local grow = Tween:Create(ripple, TweenInfo.new(0.5), { Size = UDim2.fromOffset(420, 420), BackgroundTransparency = 1 })
		grow.Completed:Connect(function() ripple:Destroy() end)
		grow:Play()
	end)
	button.MouseEnter:Connect(function() tween(button, { BackgroundTransparency = 0.85 }) end)
	button.MouseLeave:Connect(function() tween(button, { BackgroundTransparency = 0.92 }) end)
	return button
end

local gui = make("ScreenGui", { Name = "MacPanel", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, me:WaitForChild("PlayerGui"))
local blur = make("BlurEffect", { Size = 14, Enabled = false }, Lighting)
local blurWanted = true

local window = make("Frame", {
	Size = UDim2.fromOffset(760, 560), AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5), Visible = false, Active = true,
}, gui)
glass(window, 10)
window.BackgroundColor3 = DARK
window.BackgroundTransparency = 0.08
local scale = make("UIScale", {}, window)

local top = make("Frame", { Size = UDim2.fromOffset(276, 64), BackgroundTransparency = 1, Active = true }, window)
local pill = glass(make("Frame", { Size = UDim2.fromOffset(68, 28), Position = UDim2.fromOffset(14, 18) }, top), 14, 0.95)
make("ImageLabel", { Image = LOGO, Size = UDim2.fromOffset(40, 40), Position = UDim2.fromOffset(92, 12), BackgroundTransparency = 1 }, top)
local titleLabel = text(top, "Mac Hub", 17, { Font = Enum.Font.BuilderSansBold, Position = UDim2.fromOffset(142, 13), Size = UDim2.fromOffset(130, 20) })
text(top, "🎄 Frohe Weihnachten", 13, { TextColor3 = Color3.fromRGB(232, 184, 72), Position = UDim2.fromOffset(142, 33), Size = UDim2.fromOffset(130, 18) })

local function light(x, color, symbol)
	local button = make("TextButton", { Text = "", TextSize = 13, Font = Enum.Font.BuilderSansBold, TextColor3 = Color3.fromRGB(60, 30, 20), BackgroundColor3 = color, AutoButtonColor = false, Size = UDim2.fromOffset(13, 13), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x + 6, 32), ZIndex = 3 }, top)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, button)
	local pop = make("UIScale", {}, button)
	glow(button, 3, 2, color)
	local function show(on)
		button.Text = on and symbol or ""
		tween(pop, { Scale = on and 1.35 or 1 })
	end
	button.MouseEnter:Connect(function() show(true) end)
	button.MouseLeave:Connect(function() show(false) end)
	button.MouseButton1Down:Connect(function() tween(pop, { Scale = 0.8 }) end)
	button.MouseButton1Up:Connect(function() tween(pop, { Scale = 1.35 }) end)
	return button
end
local close = light(19, Color3.fromRGB(255, 95, 87), "×")
local minimize = light(38, Color3.fromRGB(254, 188, 46), "−")
local zoom = light(57, Color3.fromRGB(40, 200, 64), "+")

local sidebar = make("Frame", { Size = UDim2.new(0, 276, 1, -64), Position = UDim2.fromOffset(0, 64), BackgroundTransparency = 1 }, window)
local searchBox = glass(make("Frame", { Size = UDim2.new(1, -28, 0, 42), Position = UDim2.fromOffset(14, 4) }, sidebar), 21, 0.93)
local search = make("TextBox", { Text = "", PlaceholderText = "🔍  Suchen", ClearTextOnFocus = false, TextSize = 15, Font = Enum.Font.BuilderSansMedium, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, BackgroundTransparency = 1, Size = UDim2.new(1, -32, 1, 0), Position = UDim2.fromOffset(16, 0) }, searchBox)

local side = make("ScrollingFrame", { Size = UDim2.new(1, -28, 1, -134), Position = UDim2.fromOffset(14, 56), BackgroundTransparency = 1, ScrollBarThickness = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y }, sidebar)
stack(side, 2)

make("Frame", { Size = UDim2.new(1, -28, 0, 1), Position = UDim2.new(0, 14, 1, -72), BackgroundColor3 = WHITE, BackgroundTransparency = 0.88 }, sidebar)
local avatar = make("ImageLabel", { Image = `rbxthumb://type=AvatarHeadShot&id={me.UserId}&w=150&h=150`, Size = UDim2.fromOffset(46, 46), Position = UDim2.new(0, 14, 1, -60), BackgroundColor3 = WHITE, BackgroundTransparency = 0.85 }, sidebar)
make("UICorner", { CornerRadius = UDim.new(1, 0) }, avatar)
local greeting = text(sidebar, "", 14, { Font = Enum.Font.BuilderSansBold, Position = UDim2.new(0, 70, 1, -57), Size = UDim2.new(1, -80, 0, 20) })
local clock = text(sidebar, "", 13, { TextTransparency = 0.45, Position = UDim2.new(0, 70, 1, -36), Size = UDim2.new(1, -80, 0, 18) })

local DAYS = { "So", "Mo", "Di", "Mi", "Do", "Fr", "Sa" }
local MONTHS = { "Jan", "Feb", "Mär", "Apr", "Mai", "Jun", "Jul", "Aug", "Sep", "Okt", "Nov", "Dez" }
task.spawn(function()
	while clock.Parent do
		local now = os.date("*t")
		local hello = if now.hour >= 5 and now.hour < 12 then "Good Morning"
			elseif now.hour >= 12 and now.hour < 18 then "Good Afternoon"
			elseif now.hour >= 18 and now.hour < 22 then "Good Evening"
			else "Good Night"
		greeting.Text = `{hello}, {me.DisplayName}`
		clock.Text = string.format("%02d:%02d  ·  %s, %d %s %d", now.hour, now.min, DAYS[now.wday], now.day, MONTHS[now.month], now.year)
		task.wait(5)
	end
end)

local body = make("Frame", { Size = UDim2.new(1, -302, 1, -28), Position = UDim2.fromOffset(288, 14), BackgroundTransparency = 1 }, window)

local toasts = make("Frame", { Size = UDim2.new(0, 260, 1, -20), Position = UDim2.new(1, -270, 0, 10), BackgroundTransparency = 1 }, gui)
make("UIListLayout", { Padding = UDim.new(0, 8), VerticalAlignment = Enum.VerticalAlignment.Top }, toasts)

local function notify(title, message)
	local box = glass(make("Frame", { Size = UDim2.new(1, 0, 0, 56) }, toasts), 12)
	box.BackgroundColor3 = DARK
	box.BackgroundTransparency = 0.2
	text(box, title, 14, { Font = Enum.Font.BuilderSansBold, TextColor3 = ACCENT, Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -24, 0, 18) })
	text(box, message, 13, { Position = UDim2.fromOffset(12, 29), Size = UDim2.new(1, -24, 0, 18) })
	local bar = make("Frame", { Size = UDim2.new(1, -24, 0, 2), Position = UDim2.new(0, 12, 1, -5) }, box)
	theme(bar, function(c) bar.BackgroundColor3 = c end)
	local pop = make("UIScale", { Scale = 0.6 }, box)
	tween(pop, { Scale = 1 })
	Tween:Create(bar, TweenInfo.new(3, Enum.EasingStyle.Linear), { Size = UDim2.fromOffset(0, 2) }):Play()
	task.delay(3, function() box:Destroy() end)
end

local pages = {}
local function showPage(page)
	for other, button in pages do
		other.Visible = other == page
		tween(button, { BackgroundTransparency = other == page and 0.92 or 1 })
		tween(button.Marker, { Size = UDim2.fromOffset(3, other == page and 20 or 0) })
	end
end

local function addTab(name, icon)
	local button = make("TextButton", { Name = name, Text = "", AutoButtonColor = false, BackgroundColor3 = WHITE, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 46), LayoutOrder = nextOrder() }, side)
	make("UICorner", { CornerRadius = UDim.new(0, 6) }, button)
	local marker = make("Frame", { Name = "Marker", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 1, 0.5, 0), Size = UDim2.fromOffset(3, 0) }, button)
	make("UICorner", {}, marker)
	theme(marker, function(c) marker.BackgroundColor3 = c end)
	local tile = make("Frame", { Size = UDim2.fromOffset(28, 28), Position = UDim2.fromOffset(12, 9) }, button)
	make("UICorner", { CornerRadius = UDim.new(0, 8) }, tile)
	theme(tile, function(c) tile.BackgroundColor3 = c end)
	glow(tile, 3, 2)
	local id = type(icon) == "number" and icon or ICONS[icon] or 0
	local source = ICONS[icon] and `rbxassetid://{id}` or `rbxthumb://type=Asset&id={id}&w=150&h=150`
	if id > 0 then
		make("ImageLabel", { Image = source, BackgroundTransparency = 1, Size = UDim2.fromOffset(20, 20), Position = UDim2.fromOffset(4, 4) }, tile)
	else
		text(tile, string.sub(name, 1, 1), 16, { Font = Enum.Font.BuilderSansBold, TextXAlignment = Enum.TextXAlignment.Center })
	end
	button.MouseEnter:Connect(function()
		tween(tile, { Position = UDim2.fromOffset(16, 9), Rotation = 8 })
	end)
	button.MouseLeave:Connect(function()
		tween(tile, { Position = UDim2.fromOffset(12, 9), Rotation = 0 })
	end)
	text(button, name, 15, { Position = UDim2.fromOffset(50, 0), Size = UDim2.new(1, -58, 1, 0) })
	local page = make("ScrollingFrame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ScrollBarThickness = 2, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false }, body)
	stack(page, 8)
	pad(page, 2)
	text(page, name, 22, { Font = Enum.Font.BuilderSansBold, Size = UDim2.new(1, 0, 0, 34), LayoutOrder = nextOrder() })
	pages[page] = button
	button.Activated:Connect(function()
		showPage(page)
		page.Position = UDim2.fromOffset(0, 24)
		tween(page, { Position = UDim2.fromOffset(0, 0) })
	end)
	return page
end

search:GetPropertyChangedSignal("Text"):Connect(function()
	local query = string.lower(search.Text)
	for _, button in pages do
		button.Visible = string.find(string.lower(button.Name), query, 1, true) ~= nil
	end
end)

local function section(page, title)
	local box = make("Frame", { Size = UDim2.new(1, -6, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = nextOrder() }, page)
	stack(box, 6)
	local heading = text(box, title, 13, { Font = Enum.Font.BuilderSansBold, Size = UDim2.new(1, 0, 0, 20), LayoutOrder = nextOrder() })
	theme(heading, function(c) heading.TextColor3 = c end)
	return box
end

local function addLabel(parent, value)
	local row = card(parent)
	return text(row, value, 14, { Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -24, 1, 0) })
end

local function titles(row, title, desc, right)
	if desc then
		row.Size = UDim2.new(1, 0, 0, 56)
		text(row, title, 14, { Position = UDim2.fromOffset(14, 9), Size = UDim2.new(1, -right, 0, 20) })
		text(row, desc, 12, { TextTransparency = 0.45, Position = UDim2.fromOffset(14, 29), Size = UDim2.new(1, -right, 0, 18) })
	else
		row.Size = UDim2.new(1, 0, 0, 44)
		text(row, title, 14, { Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -right, 1, 0) })
	end
end

local function addButton(parent, title, callback, desc)
	local row = card(parent)
	titles(row, title, desc, 44)
	local arrow = text(row, "›", 20, { Position = UDim2.new(1, -24, 0, -1) })
	theme(arrow, function(c) arrow.TextColor3 = c end)
	row.Activated:Connect(callback)
end

local function addSwitch(parent, title, default, callback, desc)
	local row, state = card(parent), default
	titles(row, title, desc, 76)
	local track = make("Frame", { Size = UDim2.fromOffset(40, 20), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0) }, row)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, track)
	local outline = make("UIStroke", { Color = Color3.fromRGB(160, 160, 160) }, track)
	local knob = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(12, 12) }, track)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, knob)
	local function set(value)
		state = value
		tween(track, { BackgroundColor3 = ACCENT, BackgroundTransparency = state and 0 or 1 })
		tween(outline, { Transparency = state and 1 or 0 })
		tween(knob, { Position = UDim2.fromOffset(state and 30 or 10, 10), BackgroundColor3 = state and Color3.fromRGB(20, 20, 20) or Color3.fromRGB(200, 200, 200) })
	end
	theme(track, function() set(state) end)
	row.MouseEnter:Connect(function() tween(knob, { Size = UDim2.fromOffset(14, 14) }) end)
	row.MouseLeave:Connect(function() tween(knob, { Size = UDim2.fromOffset(12, 12) }) end)
	row.Activated:Connect(function()
		set(not state)
		callback(state)
	end)
	return set
end

local function addSlider(parent, title, min, max, default, callback)
	local row = card(parent, 52)
	local label = text(row, `{title}: {default}`, 14, { Position = UDim2.fromOffset(12, 6), Size = UDim2.new(1, -24, 0, 20) })
	local bar = make("TextButton", { Text = "", AutoButtonColor = false, BackgroundColor3 = WHITE, BackgroundTransparency = 0.8, Size = UDim2.new(1, -24, 0, 8), Position = UDim2.fromOffset(12, 34) }, row)
	local fill = make("Frame", { BackgroundColor3 = ACCENT, Size = UDim2.fromScale((default - min) / (max - min), 1) }, bar)
	make("UICorner", {}, bar)
	make("UICorner", {}, fill)
	theme(fill, function(c) fill.BackgroundColor3 = c end)
	local thumb = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(1, 0.5), Size = UDim2.fromOffset(18, 18), BackgroundColor3 = Color3.fromRGB(69, 69, 69) }, fill)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, thumb)
	local core = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(9, 9) }, thumb)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, core)
	theme(core, function(c) core.BackgroundColor3 = c end)
	local dragging = false
	local function update(input)
		local alpha = math.clamp((input.Position.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
		local value = math.round(min + (max - min) * alpha)
		fill.Size = UDim2.fromScale(alpha, 1)
		label.Text = `{title}: {value}`
		callback(value)
	end
	local function isPress(input)
		return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
	end
	bar.InputBegan:Connect(function(input)
		if isPress(input) then
			dragging = true
			update(input)
		end
	end)
	UIS.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			update(input)
		end
	end)
	UIS.InputEnded:Connect(function(input)
		if isPress(input) then
			dragging = false
		end
	end)
end

local function addDropdown(parent, title, getValues, callback)
	local row = card(parent)
	local label = text(row, title .. "  ▾", 14, { Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -24, 1, 0) })
	local list = make("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Visible = false, LayoutOrder = nextOrder() }, parent)
	stack(list, 3)
	row.Activated:Connect(function()
		list.Visible = not list.Visible
		for _, child in list:GetChildren() do
			if child:IsA("TextButton") then
				child:Destroy()
			end
		end
		if not list.Visible then
			return
		end
		for _, item in getValues() do
			addButton(list, item.Name, function()
				label.Text = `{title}: {item.Name}  ▾`
				list.Visible = false
				callback(item)
			end)
		end
	end)
	return function() label.Text = title .. "  ▾" end
end

---------------------------------------------------------------- Fenstersteuerung
local opener = make("ImageButton", { Image = LOGO, Visible = false, AutoButtonColor = false, Size = UDim2.fromOffset(58, 58), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 1, -110) }, gui)
glass(opener, 16, 0.8)
glow(opener, 5, 3)
local openerScale = make("UIScale", {}, opener)
opener.MouseEnter:Connect(function() tween(openerScale, { Scale = 1.15 }) end)
opener.MouseLeave:Connect(function() tween(openerScale, { Scale = 1 }) end)

local isOpen, dead, token = false, false, 0
local toggleKey = Enum.KeyCode.RightShift
local savedPosition = window.Position
local zoomed = false

local function fitScale()
	local view = workspace.CurrentCamera.ViewportSize
	local width, height = window.Size.X.Offset, window.Size.Y.Offset
	return math.min(1, view.X / (width + 40), view.Y / (height + 40))
end

local function setOpen(open)
	if dead or open == isOpen then
		return
	end
	isOpen = open
	token += 1
	local mine = token
	blur.Enabled = open and blurWanted
	if open then
		opener.Visible = false
		window.Visible = true
		window.Position = opener.Position
		scale.Scale = 0.05
		tween(window, { Position = savedPosition })
		tween(scale, { Scale = fitScale() })
	else
		savedPosition = window.Position
		tween(window, { Position = opener.Position })
		tween(scale, { Scale = 0.05 })
		task.delay(0.22, function()
			if mine == token and not dead then
				window.Visible = false
				opener.Visible = true
				openerScale.Scale = 0.3
				tween(openerScale, { Scale = 1 })
			end
		end)
	end
end

-- Gelb: zum Icon minimieren
minimize.Activated:Connect(function() setOpen(false) end)

-- Gruen: vergroessern
zoom.Activated:Connect(function()
	zoomed = not zoomed
	local size = zoomed and UDim2.fromOffset(880, 640) or UDim2.fromOffset(760, 560)
	tween(window, { Size = size })
	local view = workspace.CurrentCamera.ViewportSize
	tween(scale, { Scale = math.min(1, view.X / (size.X.Offset + 40), view.Y / (size.Y.Offset + 40)) })
end)

-- Rot: komplett schliessen
close.Activated:Connect(function()
	if dead then
		return
	end
	dead = true
	blur:Destroy()
	tween(scale, { Scale = 0 })
	tween(window, { Rotation = 6 })
	task.delay(0.25, function() gui:Destroy() end)
end)

UIS.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == toggleKey then
		setOpen(not isOpen)
	end
end)

-- Icon verschieben; kurzer Klick oeffnet
local iconStart, iconOrigin, moved = nil, nil, false
opener.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		iconStart, iconOrigin, moved = input.Position, opener.Position, false
		input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End and iconStart then
				iconStart = nil
				if not moved then
					setOpen(true)
				end
			end
		end)
	end
end)
UIS.InputChanged:Connect(function(input)
	if iconStart and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		local d = input.Position - iconStart
		if math.abs(d.X) + math.abs(d.Y) > 6 then
			moved = true
		end
		if moved then
			opener.Position = iconOrigin + UDim2.fromOffset(d.X, d.Y)
		end
	end
end)

local dragStart, startPosition
top.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragStart, startPosition = input.Position, window.Position
		input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then
				dragStart = nil
			end
		end)
	end
end)
UIS.InputChanged:Connect(function(input)
	if dragStart and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		local d = input.Position - dragStart
		window.Position = startPosition + UDim2.fromOffset(d.X, d.Y)
	end
end)

---------------------------------------------------------------- Test-Inhalt
local function addInput(parent, placeholder, callback)
	local row = card(parent)
	local box = make("TextBox", {
		Text = "", PlaceholderText = placeholder, ClearTextOnFocus = false,
		TextSize = 14, Font = Enum.Font.BuilderSansMedium, TextColor3 = WHITE,
		TextXAlignment = Enum.TextXAlignment.Left, BackgroundTransparency = 1,
		Size = UDim2.new(1, -24, 1, 0), Position = UDim2.fromOffset(12, 0),
	}, row)
	box.FocusLost:Connect(function()
		callback(box.Text)
	end)
end

local settingsPage = addTab("Einstellungen", "settings")
pages[settingsPage].LayoutOrder = 10000

local look = section(settingsPage, "Design")
addSlider(look, "Transparenz", 0, 60, 8, function(value)
	window.BackgroundTransparency = value / 100
end)
addSwitch(look, "Hintergrund-Blur", true, function(on)
	blurWanted = on
	blur.Enabled = on and window.Visible
end)

local colors = section(settingsPage, "Farben")
for _, preset in {
	{ "Weihnachtsrot", Color3.fromRGB(214, 48, 62) }, { "Gold", Color3.fromRGB(232, 184, 72) }, { "Fluent", Color3.fromRGB(96, 205, 255) }, { "Orange", Color3.fromRGB(255, 146, 48) }, { "Blau", Color3.fromRGB(10, 132, 255) },
	{ "Lila", Color3.fromRGB(175, 82, 222) }, { "Pink", Color3.fromRGB(255, 55, 95) },
	{ "Grün", Color3.fromRGB(48, 209, 88) },
} do
	addButton(colors, preset[1], function() setAccent(preset[2]) end)
end
local rgb = { 214, 48, 62 }
for index, name in { "Rot", "Grün", "Blau" } do
	addSlider(colors, name, 0, 255, rgb[index], function(value)
		rgb[index] = value
		setAccent(Color3.fromRGB(rgb[1], rgb[2], rgb[3]))
	end)
end
local rainbow = false
addSwitch(colors, "Regenbogen", false, function(on) rainbow = on end)

local border = window:FindFirstChildOfClass("UIStroke")
border.Thickness = 2
local borderGradient = border:FindFirstChildOfClass("UIGradient")
theme(border, function(c) border.Color = c end)
game:GetService("RunService").RenderStepped:Connect(function(delta)
	if window.Visible then
		borderGradient.Rotation = (borderGradient.Rotation + delta * 90) % 360
	end
	if rainbow then
		setAccent(Color3.fromHSV(os.clock() * 0.15 % 1, 0.75, 1))
	end
end)

glow(window, 6, 4)

notify("Mac Hub", "Gelb = minimieren, Rot = schliessen")
---------------------------------------------------------------- Extra-Effekte
local backdrop = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 0 }, window)

-- Farbverlauf, der von unten leuchtet
local shine = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0.82 }, backdrop)
make("UICorner", { CornerRadius = UDim.new(0, 10) }, shine)
make("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.55, 0.9), NumberSequenceKeypoint.new(1, 0) }) }, shine)
theme(shine, function(c) shine.BackgroundColor3 = c end)

-- Schwebende Partikel
local particles = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, backdrop)
local random = Random.new()
for _ = 1, 55 do
	local size = random:NextInteger(2, 6)
	local dot = make("Frame", { Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1 }, particles)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, dot)
	dot.BackgroundColor3 = WHITE
	task.spawn(function()
		task.wait(random:NextNumber(0, 5))
		while dot.Parent do
			local x = random:NextNumber(0.03, 0.97)
			local duration = random:NextNumber(5, 11)
			dot.Position = UDim2.fromScale(x, 0)
			dot.BackgroundTransparency = 0.25
			Tween:Create(dot, TweenInfo.new(duration, Enum.EasingStyle.Sine), { Position = UDim2.fromScale(x + random:NextNumber(-0.1, 0.1), 1), BackgroundTransparency = 0.8 }):Play()
			task.wait(duration)
		end
	end)
end

-- FPS- und Ping-Anzeige
local hud = make("Frame", { Size = UDim2.fromOffset(250, 34), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 10) }, gui)
glass(hud, 17)
hud.BackgroundColor3 = DARK
hud.BackgroundTransparency = 0.15
glow(hud, 3, 3)
local hudText = text(hud, "Mac Hub", 13, { TextXAlignment = Enum.TextXAlignment.Center })
toasts.Position = UDim2.new(1, -270, 0, 56)
toasts.Size = UDim2.new(0, 260, 1, -70)

local frames, elapsed = 0, 0
local fpsConnection
fpsConnection = game:GetService("RunService").RenderStepped:Connect(function(delta)
	if not gui.Parent then
		fpsConnection:Disconnect()
		return
	end
	frames += 1
	elapsed += delta
	if elapsed >= 0.5 then
		hudText.Text = `Mac Hub  |  {math.round(frames / elapsed)} FPS  |  {math.round(me:GetNetworkPing() * 1000)} ms`
		frames, elapsed = 0, 0
	end
end)

-- Effekte-Tab
local fxPage = addTab("Effekte", "sparkles")
pages[fxPage].LayoutOrder = 10001
local fx = section(fxPage, "An / Aus")
addSwitch(fx, "Schnee", true, function(on) particles.Visible = on end)
addSwitch(fx, "Farbverlauf", true, function(on) shine.Visible = on end)
addSwitch(fx, "FPS-Anzeige", true, function(on) hud.Visible = on end)

local themes = section(fxPage, "Hintergrund")
for _, entry in {
	{ "Tannengrün", DARK }, { "Dunkel", Color3.fromRGB(32, 32, 32) }, { "Mitternacht", Color3.fromRGB(14, 20, 44) },
	{ "Schwarz", Color3.fromRGB(6, 6, 8) }, { "Weinrot", Color3.fromRGB(40, 12, 20) },
} do
	addButton(themes, entry[1], function()
		tween(window, { BackgroundColor3 = entry[2] })
	end)
end

-- Taste zum Öffnen ändern
local keys = section(fxPage, "Steuerung")
local waiting = false
local keyText
addButton(keys, "Öffnen-Taste ändern", function()
	waiting = true
	keyText.Text = "Drücke eine Taste..."
end)
keyText = addLabel(keys, "Taste: RightShift")
UIS.InputBegan:Connect(function(input)
	if waiting and input.UserInputType == Enum.UserInputType.Keyboard then
		waiting = false
		keyText.Text = "Taste: " .. input.KeyCode.Name
		task.defer(function() toggleKey = input.KeyCode end)
	end
end)

-- Intro mit Ladebalken
local intro = make("Frame", { Size = UDim2.fromOffset(260, 170), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) }, gui)
glass(intro, 22)
intro.BackgroundColor3 = DARK
intro.BackgroundTransparency = 0.1
glow(intro, 6, 4)
local introLogo = make("ImageLabel", { Image = LOGO, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 60), Size = UDim2.fromOffset(20, 20) }, intro)
text(intro, "Mac Hub lädt...", 15, { Position = UDim2.fromOffset(0, 108), Size = UDim2.new(1, 0, 0, 20), TextXAlignment = Enum.TextXAlignment.Center })
local track = make("Frame", { Size = UDim2.new(1, -50, 0, 6), Position = UDim2.fromOffset(25, 142), BackgroundColor3 = WHITE, BackgroundTransparency = 0.85 }, intro)
make("UICorner", {}, track)
local load = make("Frame", { Size = UDim2.fromScale(0, 1) }, track)
make("UICorner", {}, load)
theme(load, function(c) load.BackgroundColor3 = c end)

Tween:Create(introLogo, TweenInfo.new(0.8, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(74, 74), Rotation = 360 }):Play()
Tween:Create(load, TweenInfo.new(1.8, Enum.EasingStyle.Quad), { Size = UDim2.fromScale(1, 1) }):Play()
task.delay(2, function()
	intro:Destroy()
	setOpen(true)
end)

---------------------------------------------------------------- Oeffentliche API
local Library = {}
local hasTab = false

local function wrapSection(box)
	local Section = {}
	function Section:Button(o)
		addButton(box, o.Title, o.Callback or function() end, o.Desc)
	end
	function Section:Switch(o)
		addSwitch(box, o.Title, o.Default == true, o.Callback or function() end, o.Desc)
	end
	function Section:Slider(o)
		local min, max = o.Min or 0, o.Max or 100
		addSlider(box, o.Title, min, max, o.Default or min, o.Callback or function() end)
	end
	function Section:Dropdown(o)
		addDropdown(box, o.Title, function()
			local items = {}
			for _, value in o.Values do
				table.insert(items, { Name = tostring(value), Value = value })
			end
			return items
		end, function(item)
			if o.Callback then
				o.Callback(item.Value)
			end
		end)
	end
	function Section:Input(o)
		addInput(box, o.Title, o.Callback or function() end)
	end
	function Section:Label(o)
		local label = addLabel(box, o.Title)
		return { Set = function(_, value) label.Text = value end }
	end
	return Section
end

function Library:CreateWindow(options)
	titleLabel.Text = options and options.Title or "Mac Hub"
	local Window = {}
	function Window:Tab(o)
		local page = addTab(o.Title, o.Icon)
		if not hasTab then
			hasTab = true
			showPage(page)
		end
		local Tab = {}
		function Tab:Section(info)
			return wrapSection(section(page, info.Title))
		end
		return Tab
	end
	function Window:Notify(o)
		notify(o.Title, o.Text)
	end
	return Window
end

return Library
