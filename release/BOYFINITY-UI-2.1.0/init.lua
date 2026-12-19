--[[
    boyfinityUI
    A Roblox UI library inspired by Obsidian (MIT, deividcomsono).
    Repo override: getgenv().BoyfinityRepo = "https://raw.githubusercontent.com/<you>/<repo>/main/"
]]

local Repo = (getgenv and getgenv().BoyfinityRepo)
    or "https://raw.githubusercontent.com/Ridhohari2002/boyfinityUI/main/"

local Library = loadstring(game:HttpGet(Repo .. "Library.lua"))()

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Boyfinity = {
    Version = "2.1.0",
    Library = Library,
    Options = Library.Options,
    Toggles = Library.Toggles,
    Themes = {},
}

--// color helpers \\--

local function Mix(A, B, Alpha)
    return Color3.new(
        A.R + (B.R - A.R) * Alpha,
        A.G + (B.G - A.G) * Alpha,
        A.B + (B.B - A.B) * Alpha
    )
end

local function Darken(Color, Amount)
    return Mix(Color, Color3.new(0, 0, 0), Amount)
end

--// themes \\--

Boyfinity.Themes = {
    Boyfinity = {
        BackgroundColor = Color3.fromRGB(10, 10, 14),
        MainColor = Color3.fromRGB(18, 18, 26),
        AccentColor = Color3.fromRGB(139, 92, 246),
        OutlineColor = Color3.fromRGB(38, 38, 54),
        FontColor = Color3.fromRGB(244, 244, 248),
    },
    Midnight = {
        BackgroundColor = Color3.fromRGB(8, 11, 18),
        MainColor = Color3.fromRGB(15, 20, 32),
        AccentColor = Color3.fromRGB(56, 189, 248),
        OutlineColor = Color3.fromRGB(30, 41, 59),
        FontColor = Color3.fromRGB(241, 245, 249),
    },
    Sakura = {
        BackgroundColor = Color3.fromRGB(16, 11, 16),
        MainColor = Color3.fromRGB(26, 18, 26),
        AccentColor = Color3.fromRGB(244, 114, 182),
        OutlineColor = Color3.fromRGB(52, 36, 52),
        FontColor = Color3.fromRGB(255, 241, 248),
    },
    Mint = {
        BackgroundColor = Color3.fromRGB(8, 14, 12),
        MainColor = Color3.fromRGB(15, 24, 21),
        AccentColor = Color3.fromRGB(52, 211, 153),
        OutlineColor = Color3.fromRGB(30, 48, 41),
        FontColor = Color3.fromRGB(236, 253, 245),
    },
}

function Boyfinity:SetTheme(Theme)
    if typeof(Theme) == "string" then
        Theme = self.Themes[Theme]
    end

    if typeof(Theme) ~= "table" then
        return
    end

    local Scheme = Library.Scheme
    for Index, Value in Theme do
        Scheme[Index] = Value
    end

    Scheme.SidebarColor = Darken(Scheme.BackgroundColor, 0.3)
    Scheme.ContentColor = Mix(Scheme.BackgroundColor, Scheme.MainColor, 0.35)
    Scheme.MutedColor = Mix(Scheme.FontColor, Scheme.BackgroundColor, 0.55)

    Library:UpdateColorsUsingRegistry()

    local Active = Library.Window and Library.Window.ActiveTab
    if Active then
        if Active.Highlight then
            Active.Highlight.BackgroundColor3 = Scheme.AccentColor
        end
        if Active.Indicator then
            Active.Indicator.BackgroundColor3 = Scheme.AccentColor
        end
    end
end

function Boyfinity:SetAccent(Color)
    if typeof(Color) ~= "Color3" then
        return
    end
    Library.Scheme.AccentColor = Color
    Library:UpdateColorsUsingRegistry()

    local Active = Library.Window and Library.Window.ActiveTab
    if Active then
        if Active.Highlight then
            Active.Highlight.BackgroundColor3 = Color
        end
        if Active.Indicator then
            Active.Indicator.BackgroundColor3 = Color
        end
    end
end

Boyfinity.ThemeNames = { "Boyfinity", "Midnight", "Sakura", "Mint" }

--// small builders \\--

local function New(ClassName, Properties, Parent)
    local Instance = Instance.new(ClassName)
    pcall(function()
        Instance.BorderSizePixel = 0
    end)
    for Property, Value in Properties do
        Instance[Property] = Value
    end
    if Parent then
        Instance.Parent = Parent
    end
    return Instance
end

local function NewText(Properties, Parent)
    local Label = New("TextLabel", Properties, Parent)
    local BaseSize = Properties.TextSize or 11
    Label.BackgroundTransparency = 1
    Label.BorderSizePixel = 0
    Label.FontFace = Library.Scheme.Font
    Label.TextColor3 = Library.Scheme.FontColor
    Label.TextSize = Library:ScaleText(BaseSize)
    Label:SetAttribute("BoyfinityBaseTextSize", BaseSize)
    return Label
end

local function NewLine(Parent)
    local Line = New("Frame", {
        BackgroundColor3 = Library.Scheme.OutlineColor,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 1),
        Parent = Parent,
    })
    Library:AddToRegistry(Line, { BackgroundColor3 = "OutlineColor" })
    return Line
end

--// drawn eye icon \\--

local function CreateEyeIcon(Parent, Off)
    local Holder = New("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(18, 18),
        Parent = Parent,
    })

    local Shape = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(15, 9),
        Parent = Holder,
    })
    New("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = Shape })
    local Stroke = New("UIStroke", {
        Color = Library.Scheme.FontColor,
        Thickness = 1.4,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        Parent = Shape,
    })
    Library:AddToRegistry(Stroke, { Color = "FontColor" })

    local Pupil = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = Library.Scheme.FontColor,
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(4, 4),
        Parent = Shape,
    })
    New("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = Pupil })
    Library:AddToRegistry(Pupil, { BackgroundColor3 = "FontColor" })

    if Off then
        local Slash = New("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = Library.Scheme.FontColor,
            BorderSizePixel = 0,
            Position = UDim2.fromScale(0.5, 0.5),
            Rotation = -45,
            Size = UDim2.fromOffset(19, 1.5),
            Parent = Holder,
        })
        Library:AddToRegistry(Slash, { BackgroundColor3 = "FontColor" })
    end

    return Holder
end

--// profile card \\--

local function BuildProfileBar(Window, Info)
    local Sidebar = Window.Sidebar
    if not Sidebar then
        return nil
    end

    local CardHeight = 58
    local Radius = Library.CornerRadius

    local Card = New("Frame", {
        Name = "BoyfinityProfile",
        AnchorPoint = Vector2.new(0, 1),
        BackgroundColor3 = Library.Scheme.MainColor,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        Position = UDim2.new(0, 0, 1, 0),
        Size = UDim2.new(1, 0, 0, CardHeight),
        ZIndex = 6,
    }, Sidebar)
    Library:AddToRegistry(Card, { BackgroundColor3 = "MainColor" })
    NewLine(Card)

    -- avatar
    local AvatarFrame = New("Frame", {
        BackgroundColor3 = Library.Scheme.MainColor,
        Position = UDim2.new(0, 8, 0.5, 0),
        AnchorPoint = Vector2.new(0, 0.5),
        Size = UDim2.fromOffset(36, 36),
        ClipsDescendants = true,
        Parent = Card,
    })
    New("UICorner", { CornerRadius = UDim.new(0, 10), Parent = AvatarFrame })

    local AvatarGradient = New("Frame", {
        BackgroundColor3 = Color3.new(1, 1, 1),
        Size = UDim2.fromScale(1, 1),
        ZIndex = 1,
        Parent = AvatarFrame,
    })
    New("UICorner", { CornerRadius = UDim.new(0, 10), Parent = AvatarGradient })
    New("UIGradient", {
        Color = ColorSequence.new(Color3.fromRGB(139, 92, 246), Color3.fromRGB(56, 189, 248)),
        Rotation = 35,
        Parent = AvatarGradient,
    })

    local Initial = NewText({
        Size = UDim2.fromScale(1, 1),
        Text = "?",
        TextSize = 15,
        ZIndex = 2,
        Parent = AvatarFrame,
    })
    Initial.TextColor3 = Color3.new(1, 1, 1)

    local Avatar = New("ImageLabel", {
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        Image = "",
        ScaleType = Enum.ScaleType.Crop,
        ZIndex = 3,
        Parent = AvatarFrame,
    })
    New("UICorner", { CornerRadius = UDim.new(0, 10), Parent = Avatar })

    local Status = New("Frame", {
        AnchorPoint = Vector2.new(1, 1),
        BackgroundColor3 = Color3.fromRGB(52, 211, 153),
        Position = UDim2.fromScale(1, 1),
        Size = UDim2.fromOffset(9, 9),
        ZIndex = 4,
        Parent = AvatarFrame,
    })
    New("UICorner", { CornerRadius = UDim.new(1, 0), Parent = Status })
    New("UIStroke", {
        Color = Library.Scheme.MainColor,
        Thickness = 2,
        Parent = Status,
    })

    -- name + tag
    local NameLabel = NewText({
        Position = UDim2.fromOffset(52, 9),
        Size = UDim2.new(1, -52 - 36, 0, 16),
        Text = "Player",
        TextSize = 12,
        TextTruncate = Enum.TextTruncate.AtEnd,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = Card,
    })

    local Tag = New("Frame", {
        BackgroundColor3 = Color3.fromRGB(38, 42, 54),
        Position = UDim2.fromOffset(52, 29),
        Size = UDim2.fromOffset(0, 15),
        AutomaticSize = Enum.AutomaticSize.X,
        Parent = Card,
    })
    New("UICorner", { CornerRadius = UDim.new(0, 4), Parent = Tag })
    New("UIPadding", {
        PaddingLeft = UDim.new(0, 5),
        PaddingRight = UDim.new(0, 6),
        Parent = Tag,
    })
    New("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 4),
        SortOrder = Enum.SortOrder.LayoutOrder,
        Parent = Tag,
    })

    local TagIcon = New("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(9, 9),
        LayoutOrder = 0,
        Parent = Tag,
    })

    local TagLabel = NewText({
        AutomaticSize = Enum.AutomaticSize.X,
        Size = UDim2.new(0, 0, 1, 0),
        Text = "FREE",
        TextSize = 8,
        LayoutOrder = 1,
        Parent = Tag,
    })

    -- eye button
    local EyeButton = New("TextButton", {
        AnchorPoint = Vector2.new(1, 0.5),
        AutoButtonColor = false,
        BackgroundColor3 = Library.Scheme.MainColor,
        BackgroundTransparency = 1,
        Position = UDim2.new(1, -8, 0.5, 0),
        Size = UDim2.fromOffset(28, 28),
        Text = "",
        Parent = Card,
    })
    New("UICorner", { CornerRadius = UDim.new(0, 6), Parent = EyeButton })

    local EyeHolder = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(18, 18),
        Parent = EyeButton,
    })

    local Sensor = {
        Value = Info.NameSensor == true,
        Callbacks = {},
    }

    function Sensor:OnChanged(Callback)
        table.insert(self.Callbacks, Callback)
        return {
            Disconnect = function()
                local Index = table.find(self.Callbacks, Callback)
                if Index then
                    table.remove(self.Callbacks, Index)
                end
            end,
        }
    end

    local function Mask(Name)
        if #Name <= 2 then
            return Name:sub(1, 1) .. "••"
        end
        return Name:sub(1, 1) .. string.rep("•", math.min(#Name - 1, 6))
    end

    local Profile = {
        Card = Card,
        NameLabel = NameLabel,
        Tag = Tag,
        EyeButton = EyeButton,
        NameSensor = Sensor,
        User = {},
    }

    local function RefreshName()
        local Name = Profile.User.Name or "Player"
        NameLabel.Text = Sensor.Value and Mask(Name) or Name
        NameLabel.TextColor3 = Sensor.Value and Library.Scheme.MutedColor or Library.Scheme.FontColor
    end

    local function RefreshTag()
        local Premium = Profile.User.Premium == true
        Tag.BackgroundColor3 = Premium and Color3.fromRGB(245, 197, 66) or Color3.fromRGB(38, 42, 54)
        TagLabel.Text = Premium and "PREMIUM" or "FREE"
        TagLabel.TextColor3 = Premium and Color3.fromRGB(26, 20, 5) or Color3.fromRGB(154, 163, 181)

        for _, Child in TagIcon:GetChildren() do
            Child:Destroy()
        end

        local Icon = Library:GetIcon(Premium and "crown" or "user-round")
        if Icon then
            Library:CreateIcon(Icon, {
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(0.5, 0.5),
                Size = UDim2.fromScale(1, 1),
                ImageColor3 = TagLabel.TextColor3,
                Parent = TagIcon,
            })
        else
            local Dot = New("Frame", {
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundColor3 = TagLabel.TextColor3,
                Position = UDim2.fromScale(0.5, 0.5),
                Size = UDim2.fromOffset(4, 4),
                Parent = TagIcon,
            })
            New("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = Dot })
        end
    end

    local function RefreshEye()
        for _, Child in EyeHolder:GetChildren() do
            Child:Destroy()
        end
        CreateEyeIcon(EyeHolder, Sensor.Value)
        EyeButton.BackgroundColor3 = Sensor.Value and Library.Scheme.AccentColor or Library.Scheme.MainColor
        EyeButton.BackgroundTransparency = Sensor.Value and 0.86 or 1
    end

    function Sensor:SetValue(Value)
        Value = Value == true
        if self.Value == Value then
            return
        end
        self.Value = Value
        RefreshName()
        RefreshEye()
        for _, Callback in self.Callbacks do
            task.spawn(Callback, Value)
        end
    end

    EyeButton.MouseEnter:Connect(function()
        if not Sensor.Value then
            TweenService:Create(EyeButton, Library.TweenInfo, { BackgroundTransparency = 0.92 }):Play()
        end
    end)
    EyeButton.MouseLeave:Connect(function()
        if not Sensor.Value then
            TweenService:Create(EyeButton, Library.TweenInfo, { BackgroundTransparency = 1 }):Play()
        end
    end)
    EyeButton.MouseButton1Click:Connect(function()
        Sensor:SetValue(not Sensor.Value)
    end)

    function Profile:SetUser(User)
        User = User or {}
        local LocalPlayer = Players.LocalPlayer

        self.User.Name = User.Name or (LocalPlayer and LocalPlayer.DisplayName) or "Player"
        self.User.Premium = if User.Premium ~= nil
            then User.Premium == true
            else (LocalPlayer and LocalPlayer.MembershipType == Enum.MembershipType.Premium) or false

        local AvatarId = User.Avatar or (LocalPlayer and LocalPlayer.UserId)
        if AvatarId then
            Avatar.Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(AvatarId) .. "&w=48&h=48"
        end

        Initial.Text = self.User.Name:sub(1, 1):upper()

        RefreshName()
        RefreshTag()
    end

    function Profile:SetPremium(Premium)
        self.User.Premium = Premium == true
        RefreshTag()
    end

    -- reserve space for the card inside the sidebar
    local Tabs = Window.Tabs
    if Tabs then
        Tabs.Size = UDim2.new(1, 0, 1, -CardHeight)
    end

    RefreshEye()
    Profile:SetUser(Info.User)
    Window.ProfileBar = Profile

    return Profile
end

--// window \\--

function Boyfinity:CreateWindow(Info)
    Info = Info or {}
    Info.Title = Info.Title or "boyfinityUI"
    Info.Footer = Info.Footer or ("boyfinityUI v" .. self.Version)

    if Info.Theme ~= false then
        self:SetTheme(Info.Theme or "Boyfinity")
    end

    local Window = Library:CreateWindow(Info)
    BuildProfileBar(Window, Info)

    return Window
end

function Boyfinity:Notify(...)
    return Library:Notify(...)
end

function Boyfinity:SetCustomCursor(Enabled)
    return Library:SetCustomCursor(Enabled)
end

function Boyfinity:SetDPIScale(Scale)
    return Library:SetDPIScale(Scale)
end

function Boyfinity:SetMenuKey(Key)
    return Library:SetMenuKey(Key)
end

function Boyfinity:SetWindowVisible(Visible)
    return Library:SetWindowVisible(Visible)
end

function Boyfinity:ToggleWindow()
    return Library:ToggleWindow()
end

function Boyfinity:ExportConfig()
    return Library:ExportConfig()
end

function Boyfinity:ImportConfig(Encoded, FireCallbacks)
    return Library:ImportConfig(Encoded, FireCallbacks)
end

function Boyfinity:OnConfigLoaded(Func)
    return Library:OnConfigLoaded(Func)
end

function Boyfinity:ListConfigs()
    return Library:ListConfigs()
end

function Boyfinity:DeleteConfig(Name)
    return Library:DeleteConfig(Name)
end

function Boyfinity:SetAutoload(Name)
    return Library:SetAutoload(Name)
end

function Boyfinity:SetConfigFolder(Folder)
    return Library:SetConfigFolder(Folder)
end

function Boyfinity:GetAutoload()
    return Library:GetAutoload()
end

function Boyfinity:ClearAutoload()
    return Library:ClearAutoload()
end

function Boyfinity:LoadAutoloadConfig(FireCallbacks)
    return Library:LoadAutoloadConfig(FireCallbacks)
end

function Boyfinity:Unload()
    return Library:Unload()
end

function Boyfinity:SaveConfig(Name)
    return Library:SaveConfig(Name)
end

function Boyfinity:LoadConfig(Name, FireCallbacks)
    return Library:LoadConfig(Name, FireCallbacks)
end

if getgenv then
    getgenv().boyfinityUI = Boyfinity
end

return Boyfinity
