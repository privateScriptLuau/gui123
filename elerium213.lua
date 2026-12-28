
-- E L E R I U M  G L A S S
-- Original custom Roblox UI Library

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")

local Player = Players.LocalPlayer

local Elerium = {}

Elerium.Theme = {
    Background = Color3.fromRGB(12, 12, 20),
    Sidebar = Color3.fromRGB(18, 17, 29),
    Card = Color3.fromRGB(29, 27, 44),
    CardHover = Color3.fromRGB(43, 38, 63),
    Accent = Color3.fromRGB(155, 105, 255),
    AccentDark = Color3.fromRGB(105, 65, 190),
    Text = Color3.fromRGB(245, 242, 255),
    Muted = Color3.fromRGB(155, 150, 175),
    Border = Color3.fromRGB(100, 80, 145)
}

local function Create(class, properties, parent)
    local object = Instance.new(class)

    for property, value in pairs(properties or {}) do
        object[property] = value
    end

    object.Parent = parent
    return object
end

local function Corner(parent, radius)
    Create("UICorner", {
        CornerRadius = UDim.new(0, radius or 10)
    }, parent)
end

local function Stroke(parent, color, transparency)
    return Create("UIStroke", {
        Color = color or Elerium.Theme.Border,
        Transparency = transparency or 0.65,
        Thickness = 1
    }, parent)
end

local function Gradient(parent, first, second, rotation)
    Create("UIGradient", {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, first),
            ColorSequenceKeypoint.new(1, second)
        }),
        Rotation = rotation or 45
    }, parent)
end

local function Tween(object, properties, duration)
    TweenService:Create(
        object,
        TweenInfo.new(duration or 0.2, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
        properties
    ):Play()
end

local function MakeLabel(parent, text, size, color, font)
    return Create("TextLabel", {
        BackgroundTransparency = 1,
        Text = text or "",
        TextColor3 = color or Elerium.Theme.Text,
        TextSize = size or 14,
        Font = font or Enum.Font.Gotham,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        Size = UDim2.new(1, 0, 0, 22)
    }, parent)
end

local function MakeList(parent, padding)
    local layout = Create("UIListLayout", {
        Padding = UDim.new(0, padding or 8),
        SortOrder = Enum.SortOrder.LayoutOrder
    }, parent)

    layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        if parent:IsA("ScrollingFrame") then
            parent.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + 20)
        else
            parent.Size = UDim2.new(
                parent.Size.X.Scale,
                parent.Size.X.Offset,
                0,
                layout.AbsoluteContentSize.Y + 5
            )
        end
    end)

    return layout
end

-- WINDOW

function Elerium:CreateWindow(options)
    options = options or {}

    local Window = {}
    local Tabs = {}

    local Screen = Create("ScreenGui", {
        Name = "EleriumGlass",
        ResetOnSpawn = false,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    })

    local parent
    pcall(function()
        if gethui then
            parent = gethui()
        end
    end)

    if not parent then
        parent = CoreGui
    end

    local existing = parent:FindFirstChild("EleriumGlass")
    if existing then
        existing:Destroy()
    end

    Screen.Parent = parent

    local Main = Create("Frame", {
        Name = "Main",
        Size = UDim2.fromOffset(720, 475),
        Position = UDim2.new(0.5, -360, 0.5, -237),
        BackgroundColor3 = Elerium.Theme.Background,
        BackgroundTransparency = 0.08,
        BorderSizePixel = 0,
        ClipsDescendants = true
    }, Screen)

    Corner(Main, 16)
    Stroke(Main, Elerium.Theme.Accent, 0.35)
    Gradient(Main, Color3.fromRGB(25, 20, 42), Elerium.Theme.Background, 35)

    -- TOP BAR

    local Topbar = Create("Frame", {
        Size = UDim2.new(1, 0, 0, 55),
        BackgroundColor3 = Color3.fromRGB(23, 20, 37),
        BackgroundTransparency = 0.12,
        BorderSizePixel = 0
    }, Main)

    local Logo = Create("Frame", {
        Size = UDim2.fromOffset(34, 34),
        Position = UDim2.fromOffset(15, 10),
        BackgroundColor3 = Elerium.Theme.Accent,
        BorderSizePixel = 0
    }, Topbar)

    Corner(Logo, 10)
    Gradient(Logo, Elerium.Theme.Accent, Elerium.Theme.AccentDark)

    local LogoText = Create("TextLabel", {
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        Text = "E",
        TextColor3 = Color3.new(1, 1, 1),
        Font = Enum.Font.GothamBold,
        TextSize = 21
    }, Logo)

    local Title = MakeLabel(
        Topbar,
        options.Title or "ELERIUM",
        16,
        Elerium.Theme.Text,
        Enum.Font.GothamBold
    )

    Title.Position = UDim2.fromOffset(60, 7)
    Title.Size = UDim2.new(0, 250, 0, 23)

    local Subtitle = MakeLabel(
        Topbar,
        options.Subtitle or "GLASS INTERFACE",
        9,
        Elerium.Theme.Muted,
        Enum.Font.GothamMedium
    )

    Subtitle.Position = UDim2.fromOffset(61, 29)
    Subtitle.Size = UDim2.new(0, 250, 0, 15)

    local Close = Create("TextButton", {
        Size = UDim2.fromOffset(32, 32),
        Position = UDim2.new(1, -45, 0, 11),
        BackgroundColor3 = Color3.fromRGB(60, 38, 70),
        Text = "×",
        TextSize = 23,
        Font = Enum.Font.Gotham,
        TextColor3 = Elerium.Theme.Text,
        AutoButtonColor = false
    }, Topbar)

    Corner(Close, 9)

    Close.MouseButton1Click:Connect(function()
        Screen:Destroy()
    end)

    -- DRAGGING

    local dragging = false
    local dragStart
    local startPosition

    Topbar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true
            dragStart = input.Position
            startPosition = Main.Position
        end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
            local delta = input.Position - dragStart

            Main.Position = UDim2.new(
                startPosition.X.Scale,
                startPosition.X.Offset + delta.X,
                startPosition.Y.Scale,
                startPosition.Y.Offset + delta.Y
            )
        end
    end)

    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = false
        end
    end)

    -- SIDEBAR

    local Sidebar = Create("Frame", {
        Position = UDim2.fromOffset(0, 55),
        Size = UDim2.new(0, 165, 1, -55),
        BackgroundColor3 = Elerium.Theme.Sidebar,
        BackgroundTransparency = 0.08,
        BorderSizePixel = 0
    }, Main)

    local TabList = Create("ScrollingFrame", {
        Position = UDim2.fromOffset(10, 15),
        Size = UDim2.new(1, -20, 1, -30),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 2,
        ScrollBarImageColor3 = Elerium.Theme.Accent,
        CanvasSize = UDim2.new()
    }, Sidebar)

    MakeList(TabList, 7)

    -- CONTENT

    local Content = Create("Frame", {
        Position = UDim2.fromOffset(165, 55),
        Size = UDim2.new(1, -165, 1, -55),
        BackgroundTransparency = 1,
        BorderSizePixel = 0
    }, Main)

    local function SelectTab(tab)
        for _, other in ipairs(Tabs) do
            other.Page.Visible = false
            Tween(other.Button, {
                BackgroundColor3 = Elerium.Theme.Sidebar,
                TextColor3 = Elerium.Theme.Muted
            })
        end

        tab.Page.Visible = true

        Tween(tab.Button, {
            BackgroundColor3 = Elerium.Theme.CardHover,
            TextColor3 = Elerium.Theme.Text
        })
    end

    -- TAB CREATION

    function Window:Tab(name)
        local Tab = {}

        local TabButton = Create("TextButton", {
            Size = UDim2.new(1, 0, 0, 39),
            BackgroundColor3 = Elerium.Theme.Sidebar,
            BackgroundTransparency = 0.1,
            Text = "   " .. name,
            TextColor3 = Elerium.Theme.Muted,
            TextSize = 12,
            Font = Enum.Font.GothamSemibold,
            TextXAlignment = Enum.TextXAlignment.Left,
            AutoButtonColor = false
        }, TabList)

        Corner(TabButton, 9)

        local Page = Create("ScrollingFrame", {
            Size = UDim2.new(1, -30, 1, -30),
            Position = UDim2.fromOffset(15, 15),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ScrollBarThickness = 3,
            ScrollBarImageColor3 = Elerium.Theme.Accent,
            CanvasSize = UDim2.new(),
            Visible = false
        }, Content)

        MakeList(Page, 12)

        Tab.Button = TabButton
        Tab.Page = Page

        table.insert(Tabs, Tab)

        TabButton.MouseButton1Click:Connect(function()
            SelectTab(Tab)
        end)

        function Tab:Show()
            SelectTab(Tab)
        end

        -- SECTION

        function Tab:Section(sectionName)
            local Section = {}

            local Container = Create("Frame", {
                Size = UDim2.new(1, 0, 0, 50),
                BackgroundColor3 = Elerium.Theme.Card,
                BackgroundTransparency = 0.17,
                BorderSizePixel = 0,
                AutomaticSize = Enum.AutomaticSize.Y
            }, Page)

            Corner(Container, 12)
            Stroke(Container, Elerium.Theme.Border, 0.75)

            local Padding = Create("UIPadding", {
                PaddingTop = UDim.new(0, 12),
                PaddingBottom = UDim.new(0, 12),
                PaddingLeft = UDim.new(0, 12),
                PaddingRight = UDim.new(0, 12)
            }, Container)

            local SectionTitle = MakeLabel(
                Container,
                sectionName,
                13,
                Elerium.Theme.Accent,
                Enum.Font.GothamBold
            )

            SectionTitle.Size = UDim2.new(1, 0, 0, 23)

            local Elements = Create("Frame", {
                Position = UDim2.fromOffset(0, 30),
                Size = UDim2.new(1, 0, 0, 0),
                BackgroundTransparency = 1
            }, Container)

            MakeList(Elements, 8)

            function Section:AddLabel(text)
                local Label = MakeLabel(
                    Elements,
                    text,
                    12,
                    Elerium.Theme.Muted
                )

                Label.Size = UDim2.new(1, 0, 0, 24)
                return Label
            end

            function Section:AddButton(text, callback)
                local Button = Create("TextButton", {
                    Size = UDim2.new(1, 0, 0, 38),
                    BackgroundColor3 = Elerium.Theme.CardHover,
                    Text = text,
                    TextColor3 = Elerium.Theme.Text,
                    TextSize = 12,
                    Font = Enum.Font.GothamSemibold,
                    AutoButtonColor = false
                }, Elements)

                Corner(Button, 9)
                Stroke(Button, Elerium.Theme.Accent, 0.75)

                Button.MouseEnter:Connect(function()
                    Tween(Button, {
                        BackgroundColor3 = Elerium.Theme.AccentDark
                    })
                end)

                Button.MouseLeave:Connect(function()
                    Tween(Button, {
                        BackgroundColor3 = Elerium.Theme.CardHover
                    })
                end)

                Button.MouseButton1Click:Connect(function()
                    if callback then
                        task.spawn(callback)
                    end
                end)

                return Button
            end

            function Section:AddToggle(text, default, callback)
                local Enabled = default or false

                local Holder = Create("Frame", {
                    Size = UDim2.new(1, 0, 0, 38),
                    BackgroundTransparency = 1
                }, Elements)

                MakeLabel(
                    Holder,
                    text,
                    12,
                    Elerium.Theme.Text
                ).Size = UDim2.new(1, -60, 1, 0)

                local Switch = Create("TextButton", {
                    Size = UDim2.fromOffset(39, 21),
                    Position = UDim2.new(1, -42, 0.5, -10),
                    BackgroundColor3 = Enabled and Elerium.Theme.Accent or Color3.fromRGB(65, 62, 80),
                    Text = "",
                    AutoButtonColor = false
                }, Holder)

                Corner(Switch, 20)

                local Dot = Create("Frame", {
                    Size = UDim2.fromOffset(15, 15),
                    Position = Enabled and UDim2.new(1, -18, 0.5, -7) or UDim2.fromOffset(3, 3),
                    BackgroundColor3 = Color3.new(1, 1, 1),
                    BorderSizePixel = 0
                }, Switch)

                Corner(Dot, 20)

                local function Update()
                    Tween(Switch, {
                        BackgroundColor3 = Enabled and Elerium.Theme.Accent or Color3.fromRGB(65, 62, 80)
                    })

                    Tween(Dot, {
                        Position = Enabled and UDim2.new(1, -18, 0.5, -7) or UDim2.fromOffset(3, 3)
                    })

                    if callback then
                        task.spawn(callback, Enabled)
                    end
                end

                Switch.MouseButton1Click:Connect(function()
                    Enabled = not Enabled
                    Update()
                end)

                return {
                    Set = function(_, value)
                        Enabled = value
                        Update()
                    end,
                    Get = function()
                        return Enabled
                    end
                }
            end

            function Section:AddInput(text, placeholder, callback)
                local Holder = Create("Frame", {
                    Size = UDim2.new(1, 0, 0, 58),
                    BackgroundTransparency = 1
                }, Elements)

                MakeLabel(Holder, text, 11, Elerium.Theme.Muted)

                local Input = Create("TextBox", {
                    Position = UDim2.fromOffset(0, 25),
                    Size = UDim2.new(1, 0, 0, 31),
                    BackgroundColor3 = Elerium.Theme.Background,
                    BackgroundTransparency = 0.1,
                    Text = "",
                    PlaceholderText = placeholder or "Enter text...",
                    PlaceholderColor3 = Elerium.Theme.Muted,
                    TextColor3 = Elerium.Theme.Text,
                    TextSize = 11,
                    Font = Enum.Font.Gotham,
                    ClearTextOnFocus = false
                }, Holder)

                Corner(Input, 8)
                Stroke(Input, Elerium.Theme.Border, 0.8)

                Input.FocusLost:Connect(function()
                    if callback then
                        task.spawn(callback, Input.Text)
                    end
                end)

                return Input
            end

            function Section:AddDropdown(text, values, callback)
                local Holder = Create("Frame", {
                    Size = UDim2.new(1, 0, 0, 58),
                    BackgroundTransparency = 1
                }, Elements)

                MakeLabel(Holder, text, 11, Elerium.Theme.Muted)

                local Drop = Create("TextButton", {
                    Position = UDim2.fromOffset(0, 25),
                    Size = UDim2.new(1, 0, 0, 31),
                    BackgroundColor3 = Elerium.Theme.Background,
                    Text = "Select option  ▼",
                    TextColor3 = Elerium.Theme.Text,
                    TextSize = 11,
                    Font = Enum.Font.Gotham,
                    AutoButtonColor = false
                }, Holder)

                Corner(Drop, 8)
                Stroke(Drop, Elerium.Theme.Border, 0.8)

                local Menu = Create("Frame", {
                    Position = UDim2.fromOffset(0, 60),
                    Size = UDim2.new(1, 0, 0, 0),
                    BackgroundColor3 = Elerium.Theme.Sidebar,
                    Visible = false,
                    ZIndex = 5,
                    ClipsDescendants = true
                }, Holder)

                Corner(Menu, 8)
                Stroke(Menu, Elerium.Theme.Accent, 0.6)

                local MenuList = Create("UIListLayout", {
                    Padding = UDim.new(0, 3)
                }, Menu)

                local Open = false

                for _, value in ipairs(values or {}) do
                    local Option = Create("TextButton", {
                        Size = UDim2.new(1, -8, 0, 27),
                        BackgroundColor3 = Elerium.Theme.Card,
                        BackgroundTransparency = 0.1,
                        Text = tostring(value),
                        TextColor3 = Elerium.Theme.Text,
                        TextSize = 11,
                        Font = Enum.Font.Gotham,
                        AutoButtonColor = false,
                        ZIndex = 6
                    }, Menu)

                    Option.MouseButton1Click:Connect(function()
                        Drop.Text = tostring(value) .. "  ▼"
                        Open = false
                        Menu.Visible = false
                        Holder.Size = UDim2.new(1, 0, 0, 58)

                        if callback then
                            task.spawn(callback, value)
                        end
                    end)
                end

                Drop.MouseButton1Click:Connect(function()
                    Open = not Open
                    Menu.Visible = Open

                    if Open then
                        local height = math.min(#values * 30 + 5, 120)
                        Menu.Size = UDim2.new(1, 0, 0, height)
                        Holder.Size = UDim2.new(1, 0, 0, 65 + height)
                    else
                        Holder.Size = UDim2.new(1, 0, 0, 58)
                    end
                end)

                return Drop
            end

            function Section:AddSlider(text, min, max, default, callback)
                local Value = default or min

                local Holder = Create("Frame", {
                    Size = UDim2.new(1, 0, 0, 58),
                    BackgroundTransparency = 1
                }, Elements)

                local Name = MakeLabel(Holder, text, 11, Elerium.Theme.Muted)
                Name.Size = UDim2.new(0.75, 0, 0, 20)

                local Number = Create("TextLabel", {
                    Position = UDim2.new(0.75, 0, 0, 0),
                    Size = UDim2.new(0.25, 0, 0, 20),
                    BackgroundTransparency = 1,
                    Text = tostring(Value),
                    TextColor3 = Elerium.Theme.Accent,
                    TextSize = 11,
                    Font = Enum.Font.GothamBold,
                    TextXAlignment = Enum.TextXAlignment.Right
                }, Holder)

                local Bar = Create("TextButton", {
                    Position = UDim2.fromOffset(0, 29),
                    Size = UDim2.new(1, 0, 0, 7),
                    BackgroundColor3 = Color3.fromRGB(60, 55, 75),
                    Text = "",
                    AutoButtonColor = false
                }, Holder)

                Corner(Bar, 10)

                local Fill = Create("Frame", {
                    Size = UDim2.new((Value - min) / (max - min), 0, 1, 0),
                    BackgroundColor3 = Elerium.Theme.Accent,
                    BorderSizePixel = 0
                }, Bar)

                Corner(Fill, 10)

                local function Set(value)
                    Value = math.clamp(value, min, max)
                    local percent = (Value - min) / (max - min)

                    Fill.Size = UDim2.new(percent, 0, 1, 0)
                    Number.Text = tostring(math.floor(Value))

                    if callback then
                        task.spawn(callback, Value)
                    end
                end

                local sliding = false

                Bar.MouseButton1Down:Connect(function()
                    sliding = true
                end)

                UserInputService.InputChanged:Connect(function(input)
                    if sliding and input.UserInputType == Enum.UserInputType.MouseMovement then
                        local percent = math.clamp(
                            (input.Position.X - Bar.AbsolutePosition.X) / Bar.AbsoluteSize.X,
                            0,
                            1
                        )

                        Set(min + (max - min) * percent)
                    end
                end)

                UserInputService.InputEnded:Connect(function(input)
                    if input.UserInputType == Enum.UserInputType.MouseButton1 then
                        sliding = false
                    end
                end)

                return {
                    Set = function(_, value)
                        Set(value)
                    end,
                    Get = function()
                        return Value
                    end
                }
            end

            return Section
        end

        return Tab
    end

    -- FIRST TAB
    Window:Tab("Home"):Show()

    function Window:Destroy()
        Screen:Destroy()
    end

    return Window
end

return Elerium
