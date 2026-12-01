--[[
    boyfinityUI core
    Own renderer, inspired by Obsidian (deividcomsono, MIT).
    API-compatible with the Obsidian surface documented in docs/.
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local HttpService = game:GetService("HttpService")

local FONT_ENUM = Enum.Font.Code
pcall(function()
    FONT_ENUM = Enum.Font.RobotoMono
end)
local FONT = Font.fromEnum(FONT_ENUM)

local Library = {
    Version = "2.0.0",
    Options = {},
    Toggles = {},
    Tabs = {},
    Registry = {},
    Signals = {},
    UnloadSignals = {},
    Draggables = {},
    CornerRadius = 6,
    TweenInfo = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
    IsMobile = UserInputService.TouchEnabled and not UserInputService.MouseEnabled,
    ShowCustomCursor = false,
    OriginalMouseIconEnabled = UserInputService.MouseIconEnabled,
    MenuKey = "RightShift",
    WindowVisible = true,
    DPIScale = 1,
    FontSize = 12,
    KeyPickerListening = false,
}

Library.Scheme = {
    BackgroundColor = Color3.fromRGB(10, 10, 14),
    MainColor = Color3.fromRGB(18, 18, 26),
    AccentColor = Color3.fromRGB(139, 92, 246),
    OutlineColor = Color3.fromRGB(38, 38, 54),
    FontColor = Color3.fromRGB(244, 244, 248),
    MutedColor = Color3.fromRGB(138, 138, 158),
    SidebarColor = Color3.fromRGB(11, 11, 16),
    ContentColor = Color3.fromRGB(13, 13, 19),
    GoldColor = Color3.fromRGB(245, 197, 66),
    RedColor = Color3.fromRGB(248, 113, 113),
    GreenColor = Color3.fromRGB(52, 211, 153),
    BlueColor = Color3.fromRGB(56, 189, 248),
    DarkColor = Color3.new(0, 0, 0),
    WhiteColor = Color3.new(1, 1, 1),
    Font = FONT,
}

local S = Library.Scheme

function Library:ScaleText(Size)
    return math.max(1, math.floor((tonumber(Size) or 11) * (Library.FontSize / 12) + 0.5))
end

--// helpers \\--

local function New(Class, Props)
    local Instance = Instance.new(Class)
    pcall(function()
        Instance.BorderSizePixel = 0
    end)
    local Parent
    for Key, Value in Props do
        if Key == "Parent" then
            Parent = Value
        else
            Instance[Key] = Value
        end
    end
    if Parent then
        Instance.Parent = Parent
    end
    return Instance
end

local function Corner(Object, Radius)
    return New("UICorner", {
        CornerRadius = UDim.new(0, Radius or Library.CornerRadius),
        Parent = Object,
    })
end

local function Pill(Object)
    return New("UICorner", {
        CornerRadius = UDim.new(1, 0),
        Parent = Object,
    })
end

local function Stroke(Object, Color, Thickness)
    return New("UIStroke", {
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        Color = Color or S.OutlineColor,
        Thickness = Thickness or 1,
        Parent = Object,
    })
end

local function Pad(Object, Left, Right, Top, Bottom)
    return New("UIPadding", {
        PaddingLeft = UDim.new(0, Left or 0),
        PaddingRight = UDim.new(0, Right or 0),
        PaddingTop = UDim.new(0, Top or 0),
        PaddingBottom = UDim.new(0, Bottom or 0),
        Parent = Object,
    })
end

local function List(Object, Padding, Horizontal, Align, VerticalAlign)
    return New("UIListLayout", {
        FillDirection = Horizontal and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical,
        HorizontalAlignment = Align or Enum.HorizontalAlignment.Left,
        VerticalAlignment = VerticalAlign or Enum.VerticalAlignment.Top,
        Padding = UDim.new(0, Padding or 0),
        SortOrder = Enum.SortOrder.LayoutOrder,
        Parent = Object,
    })
end

local function Line(Parent, Order)
    return New("Frame", {
        BackgroundColor3 = S.OutlineColor,
        BorderSizePixel = 0,
        LayoutOrder = Order or 0,
        Size = UDim2.new(1, 0, 0, 1),
        Parent = Parent,
    })
end

local function Text(Parent, Props)
    Props = Props or {}
    Props.BackgroundTransparency = 1
    Props.BorderSizePixel = 0
    Props.FontFace = Props.FontFace or S.Font
    Props.TextColor3 = Props.TextColor3 or S.FontColor
    local BaseSize = Props.TextSize or 11
    Props.TextSize = Library:ScaleText(BaseSize)
    Props.TextXAlignment = Props.TextXAlignment or Enum.TextXAlignment.Left
    Props.TextYAlignment = Props.TextYAlignment or Enum.TextYAlignment.Center
    Props.RichText = false
    Props.Parent = Parent
    local Label = New("TextLabel", Props)
    Label:SetAttribute("BoyfinityBaseTextSize", BaseSize)
    return Label
end

local function Bind(Instance, Props)
    Library.Registry[Instance] = Props
    return Instance
end

function Library:AddToRegistry(Instance, Properties)
    Library.Registry[Instance] = Properties
    return Instance
end

function Library:RemoveFromRegistry(Instance)
    Library.Registry[Instance] = nil
end

function Library:UpdateColorsUsingRegistry()
    for Instance, Props in Library.Registry do
        if Instance.Parent == nil then
            Library.Registry[Instance] = nil
            continue
        end

        for Prop, Key in Props do
            local Value = if typeof(Key) == "function" then Key() else Library.Scheme[Key]
            if Value ~= nil then
                Instance[Prop] = Value
            end
        end
    end
end

function Library:GiveSignal(Connection)
    table.insert(Library.Signals, Connection)
    return Connection
end

function Library:OnUnload(Callback)
    table.insert(Library.UnloadSignals, Callback)
end

local function SafeCallback(Func, ...)
    if typeof(Func) ~= "function" then
        return
    end
    local Args = table.pack(...)
    task.spawn(function()
        local Ok, Err = pcall(function()
            Func(table.unpack(Args, 1, Args.n))
        end)
        if not Ok then
            warn("[boyfinityUI] callback error: " .. tostring(Err))
        end
    end)
end

Library.SafeCallback = SafeCallback

--// icons \\--

local Icons
do
    local Ok, Module = pcall(function()
        return (loadstring(game:HttpGet("https://raw.githubusercontent.com/notpoiu/lucide-roblox-direct/refs/heads/main/source.lua")))()
    end)
    if Ok and Module then
        Icons = Module
    end
end

function Library:GetIcon(Name)
    if not Icons or not Name then
        return nil
    end
    local Ok, Icon = pcall(Icons.GetAsset, Name)
    return if Ok then Icon else nil
end

function Library:GetCustomIcon(Name)
    if not Name then
        return nil
    end
    if tonumber(Name) then
        Name = "rbxassetid://" .. tostring(Name)
    end
    if typeof(Name) == "string" and (Name:match("^rbxassetid://") or Name:match("^https?://")) then
        return { Url = Name, Custom = true }
    end
    return Library:GetIcon(Name)
end

function Library:CreateIcon(Name, Props, IsButton)
    local Icon = if typeof(Name) == "table" then Name else Library:GetCustomIcon(Name)
    if not Icon then
        return nil
    end

    Props = Props or {}
    Props.BackgroundTransparency = 1
    Props.BorderSizePixel = 0
    Props.Image = Icon.Url or Icon.Image
    Props.ImageRectOffset = Icon.ImageRectOffset or Vector2.zero
    Props.ImageRectSize = Icon.ImageRectSize or Vector2.zero
    Props.ImageColor3 = Props.ImageColor3 or S.FontColor
    local Object = New(IsButton and "ImageButton" or "ImageLabel", Props)
    if IsButton then
        Object.AutoButtonColor = false
    end
    return Object
end

local function FallbackIcon(Parent, Size)
    local Holder = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(Size, Size),
        Parent = Parent,
    })
    local Dot = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = S.MutedColor,
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(4, 4),
        Parent = Holder,
    })
    Pill(Dot)
    return Holder
end

local function IconOrFallback(Name, Parent, Props)
    Props = Props or {}
    Props.Parent = Parent
    local Icon = Library:CreateIcon(Name, Props)
    if Icon then
        return Icon
    end
    return FallbackIcon(Parent, 8)
end

--// gui root \\--

local function GetGuiParent()
    local Ok, Hui = pcall(function()
        return gethui and gethui()
    end)
    if Ok and Hui then
        return Hui
    end
    local OkCore, CoreGui = pcall(function()
        return game:GetService("CoreGui")
    end)
    if OkCore and CoreGui then
        return CoreGui
    end
    return Players.LocalPlayer:WaitForChild("PlayerGui")
end

local ScreenGui = New("ScreenGui", {
    Name = "boyfinityUI",
    IgnoreGuiInset = true,
    ResetOnSpawn = false,
    DisplayOrder = 100,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})
pcall(function()
    ScreenGui.Parent = GetGuiParent()
end)
if not ScreenGui.Parent then
    ScreenGui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end
Library.ScreenGui = ScreenGui

local NotifyLayer = New("Frame", {
    BackgroundTransparency = 1,
    Size = UDim2.fromScale(1, 1),
    ZIndex = 200,
    Parent = ScreenGui,
})
Library.NotifyLayer = NotifyLayer

local PopupLayer = New("Frame", {
    BackgroundTransparency = 1,
    Size = UDim2.fromScale(1, 1),
    Visible = false,
    ZIndex = 150,
    Parent = ScreenGui,
})
Library.PopupLayer = PopupLayer

local PopupCatcher = New("TextButton", {
    AutoButtonColor = false,
    BackgroundTransparency = 1,
    Size = UDim2.fromScale(1, 1),
    Text = "",
    ZIndex = 1,
    Parent = PopupLayer,
})

local ActivePopup

function Library:ClosePopup()
    if ActivePopup then
        ActivePopup:Destroy()
        ActivePopup = nil
    end
    PopupLayer.Visible = false
end

PopupCatcher.MouseButton1Click:Connect(function()
    Library:ClosePopup()
end)

--// tooltip \\--

local TooltipBox = New("Frame", {
    AutomaticSize = Enum.AutomaticSize.XY,
    BackgroundColor3 = S.MainColor,
    BorderSizePixel = 0,
    Visible = false,
    ZIndex = 350,
    Parent = ScreenGui,
})
Corner(TooltipBox, 4)
Stroke(TooltipBox, S.OutlineColor)
Pad(TooltipBox, 8, 8, 5, 5)
Bind(TooltipBox, { BackgroundColor3 = "MainColor" })
New("UISizeConstraint", {
    MaxSize = Vector2.new(240, 200),
    Parent = TooltipBox,
})

local TooltipLabel = Text(TooltipBox, {
    AutomaticSize = Enum.AutomaticSize.XY,
    Size = UDim2.fromOffset(0, 0),
    Text = "",
    TextSize = 10,
    TextWrapped = true,
    ZIndex = 351,
    Parent = TooltipBox,
})

local ActiveTooltipOwner

local function PositionTooltip(X, Y)
    local Viewport = ScreenGui.AbsoluteSize
    local BoxSize = TooltipBox.AbsoluteSize
    local PosX = math.clamp(X + 14, 6, math.max(6, Viewport.X - BoxSize.X - 6))
    local PosY = math.clamp(Y + 14, 6, math.max(6, Viewport.Y - BoxSize.Y - 6))
    TooltipBox.Position = UDim2.fromOffset(PosX, PosY)
end

local function HideTooltip(Owner)
    if Owner == nil or ActiveTooltipOwner == Owner then
        ActiveTooltipOwner = nil
        TooltipBox.Visible = false
    end
end

Library:GiveSignal(UserInputService.InputChanged:Connect(function(Input)
    if ActiveTooltipOwner and Input.UserInputType == Enum.UserInputType.MouseMovement then
        PositionTooltip(Input.Position.X, Input.Position.Y)
    end
end))

local function AttachTooltip(Target, Api, Info)
    local NormalText = Info and Info.Tooltip
    local DisabledText = Info and Info.DisabledTooltip

    local function ResolveText()
        if Api and Api.Disabled and DisabledText ~= nil then
            return tostring(DisabledText)
        end
        if NormalText ~= nil then
            return tostring(NormalText)
        end
        return ""
    end

    Target.MouseEnter:Connect(function()
        local Message = ResolveText()
        if Message == "" then
            return
        end
        ActiveTooltipOwner = Target
        TooltipLabel.Text = Message
        TooltipBox.Visible = true
        local Pos = UserInputService:GetMouseLocation()
        PositionTooltip(Pos.X, Pos.Y)
    end)

    Target.MouseLeave:Connect(function()
        HideTooltip(Target)
    end)

    Target.AncestryChanged:Connect(function(_, Parent)
        if not Parent then
            HideTooltip(Target)
        end
    end)

    if Api then
        Api.Tooltip = NormalText
        Api.DisabledTooltip = DisabledText
        Api.HasTooltip = NormalText ~= nil or DisabledText ~= nil
        function Api:SetTooltip(NewText, NewDisabledText)
            NormalText = NewText
            if NewDisabledText ~= nil then
                DisabledText = NewDisabledText
            end
            Api.Tooltip = NormalText
            Api.DisabledTooltip = DisabledText
            Api.HasTooltip = NormalText ~= nil or DisabledText ~= nil
            if ActiveTooltipOwner == Target then
                local Message = ResolveText()
                if Message == "" then
                    HideTooltip(Target)
                else
                    TooltipLabel.Text = Message
                end
            end
        end
    end
end

local NotifySide = "Right"

function Library:SetNotifySide(Side)
    NotifySide = Side or "Right"
end

--// notify \\--

local NotifyStack = New("Frame", {
    BackgroundTransparency = 1,
    Size = UDim2.fromScale(1, 1),
    Parent = NotifyLayer,
})
local NotifyList = List(NotifyStack, 8, false, Enum.HorizontalAlignment.Right)
Pad(NotifyStack, 12, 12, 12, 12)

local function RefreshNotifyStack()
    if NotifySide == "Left" or NotifySide == "TopLeft" or NotifySide == "BottomLeft" then
        NotifyList.HorizontalAlignment = Enum.HorizontalAlignment.Left
    elseif NotifySide == "Right" or NotifySide == "TopRight" or NotifySide == "BottomRight" then
        NotifyList.HorizontalAlignment = Enum.HorizontalAlignment.Right
    else
        NotifyList.HorizontalAlignment = Enum.HorizontalAlignment.Center
    end

    if NotifySide == "TopLeft" or NotifySide == "TopRight" then
        NotifyList.VerticalAlignment = Enum.VerticalAlignment.Top
    elseif NotifySide == "BottomLeft" or NotifySide == "BottomRight" then
        NotifyList.VerticalAlignment = Enum.VerticalAlignment.Bottom
    else
        NotifyList.VerticalAlignment = Enum.VerticalAlignment.Center
    end
end

RefreshNotifyStack()

local NotifyCount = 0

function Library:Notify(...)
    local Info = select(1, ...)
    local Data = {}

    if typeof(Info) == "table" then
        Data.Title = Info.Title
        Data.Description = Info.Description
        Data.Time = tonumber(Info.Time) or 5
        Data.Icon = Info.Icon
        Data.TitleColor = Info.TitleColor
    else
        Data.Description = tostring(Info)
        Data.Time = tonumber(select(2, ...)) or 5
    end

    local Width = 260
    NotifyCount = NotifyCount + 1
    local Card = New("TextButton", {
        AutoButtonColor = false,
        BackgroundColor3 = S.MainColor,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        LayoutOrder = NotifyCount,
        Size = UDim2.fromOffset(Width, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Text = "",
        Parent = NotifyStack,
    })
    Corner(Card, 4)
    Stroke(Card, S.OutlineColor)
    Pad(Card, 12, 12, 10, 10)
    Bind(Card, { BackgroundColor3 = "MainColor" })

    local Bar = New("Frame", {
        BackgroundColor3 = S.AccentColor,
        BorderSizePixel = 0,
        Size = UDim2.new(0, 2, 1, 0),
        Parent = Card,
    })
    Bind(Bar, { BackgroundColor3 = "AccentColor" })

    local Inner = New("Frame", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(10, 0),
        Size = UDim2.new(1, -10, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Parent = Card,
    })
    List(Inner, 3)

    if Data.Title then
        local Title = Text(Inner, {
            AutomaticSize = Enum.AutomaticSize.Y,
            Size = UDim2.new(1, 0, 0, 0),
            Text = tostring(Data.Title),
            TextSize = 12,
            TextWrapped = true,
        })
        Title.FontFace = S.Font
        if Data.TitleColor then
            Title.TextColor3 = Data.TitleColor
        end
    end

    if Data.Description then
        local Desc = Text(Inner, {
            AutomaticSize = Enum.AutomaticSize.Y,
            Size = UDim2.new(1, 0, 0, 0),
            Text = tostring(Data.Description),
            TextSize = 11,
            TextColor3 = S.MutedColor,
            TextWrapped = true,
        })
        Bind(Desc, { TextColor3 = "MutedColor" })
    end

    local Progress = New("Frame", {
        AnchorPoint = Vector2.new(0, 1),
        BackgroundColor3 = S.AccentColor,
        BorderSizePixel = 0,
        Position = UDim2.fromScale(0, 1),
        Size = UDim2.new(1, 0, 0, 2),
        Parent = Card,
    })
    Bind(Progress, { BackgroundColor3 = "AccentColor" })

    local Closed = false
    local function Close()
        if Closed then
            return
        end
        Closed = true
        TweenService:Create(Card, Library.TweenInfo, {
            BackgroundTransparency = 1,
            Size = UDim2.fromOffset(Width, 0),
        }):Play()
        task.delay(0.18, function()
            Card:Destroy()
        end)
    end

    if Data.Time > 0 then
        TweenService:Create(Progress, TweenInfo.new(Data.Time, Enum.EasingStyle.Linear), {
            Size = UDim2.new(0, 0, 0, 2),
        }):Play()
        task.delay(Data.Time, Close)
    end

    Card.MouseButton1Click:Connect(Close)

    return {
        Frame = Card,
        Close = Close,
    }
end

--// draggable \\--

local function MakeDraggable(Object, Handle)
    Handle = Handle or Object
    local Dragging = false
    local StartMouse, StartPos

    Handle.InputBegan:Connect(function(Input)
        if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
            Dragging = true
            StartMouse = UserInputService:GetMouseLocation()
            StartPos = Object.Position
        end
    end)

    Library:GiveSignal(UserInputService.InputChanged:Connect(function(Input)
        if not Dragging then
            return
        end
        if Input.UserInputType ~= Enum.UserInputType.MouseMovement and Input.UserInputType ~= Enum.UserInputType.Touch then
            return
        end
        local Delta = UserInputService:GetMouseLocation() - StartMouse
        Object.Position = UDim2.new(
            StartPos.X.Scale,
            StartPos.X.Offset + Delta.X,
            StartPos.Y.Scale,
            StartPos.Y.Offset + Delta.Y
        )
    end))

    Library:GiveSignal(UserInputService.InputEnded:Connect(function(Input)
        if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
            Dragging = false
        end
    end))
end

function Library:AddDraggableLabel(TextValue, IconName, IconPosition)
    local Frame = New("Frame", {
        BackgroundColor3 = S.MainColor,
        Size = UDim2.fromOffset(0, 26),
        AutomaticSize = Enum.AutomaticSize.X,
        Parent = ScreenGui,
    })
    Corner(Frame, 4)
    Stroke(Frame, S.OutlineColor)
    Pad(Frame, 8, 8, 0, 0)
    Bind(Frame, { BackgroundColor3 = "MainColor" })
    List(Frame, 6, true, nil, Enum.VerticalAlignment.Center)
    MakeDraggable(Frame)

    if IconName then
        local IconHolder = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.fromOffset(14, 14),
            LayoutOrder = IconPosition == "Right" and 2 or 0,
            Parent = Frame,
        })
        IconOrFallback(IconName, IconHolder, { Size = UDim2.fromScale(1, 1) })
    end

    local Label = Text(Frame, {
        AutomaticSize = Enum.AutomaticSize.X,
        Size = UDim2.new(0, 0, 1, 0),
        Text = tostring(TextValue or ""),
        TextSize = 11,
        LayoutOrder = 1,
    })

    local Api = { Frame = Frame, TextLabel = Label }

    function Api:SetText(NewText)
        Label.Text = tostring(NewText or "")
    end

    function Api:SetVisible(Visible)
        Frame.Visible = Visible ~= false
    end

    function Api:Destroy()
        Frame:Destroy()
    end

    table.insert(Library.Draggables, Api)
    return Api
end

function Library:AddDraggableButton(TextValue, Callback, IconName)
    local Frame = New("TextButton", {
        AutoButtonColor = false,
        BackgroundColor3 = S.MainColor,
        Size = UDim2.fromOffset(0, 26),
        AutomaticSize = Enum.AutomaticSize.X,
        Text = "",
        Parent = ScreenGui,
    })
    Corner(Frame, 4)
    Stroke(Frame, S.OutlineColor)
    Pad(Frame, 8, 8, 0, 0)
    Bind(Frame, { BackgroundColor3 = "MainColor" })
    List(Frame, 6, true, nil, Enum.VerticalAlignment.Center)
    MakeDraggable(Frame)

    if IconName then
        local IconHolder = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.fromOffset(14, 14),
            Parent = Frame,
        })
        IconOrFallback(IconName, IconHolder, { Size = UDim2.fromScale(1, 1) })
    end

    local Label = Text(Frame, {
        AutomaticSize = Enum.AutomaticSize.X,
        Size = UDim2.new(0, 0, 1, 0),
        Text = tostring(TextValue or ""),
        TextSize = 11,
    })

    Frame.MouseButton1Click:Connect(function()
        SafeCallback(Callback)
    end)

    local Api = { Frame = Frame, TextLabel = Label }

    function Api:SetText(NewText)
        Label.Text = tostring(NewText or "")
    end

    function Api:SetVisible(Visible)
        Frame.Visible = Visible ~= false
    end

    function Api:Destroy()
        Frame:Destroy()
    end

    table.insert(Library.Draggables, Api)
    return Api
end

function Library:AddDraggableMenu(Name)
    local Frame = New("Frame", {
        BackgroundColor3 = S.MainColor,
        Size = UDim2.fromOffset(180, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Parent = ScreenGui,
    })
    Corner(Frame, 4)
    Stroke(Frame, S.OutlineColor)
    Bind(Frame, { BackgroundColor3 = "MainColor" })
    List(Frame, 0)
    MakeDraggable(Frame)

    local Header = New("Frame", {
        BackgroundTransparency = 1,
        LayoutOrder = 0,
        Size = UDim2.new(1, 0, 0, 34),
        Parent = Frame,
    })
    Pad(Header, 10, 10, 0, 0)

    local HeaderLabel = Text(Header, {
        Size = UDim2.fromScale(1, 1),
        Text = tostring(Name or "Menu"),
        TextSize = 11,
    })

    local Divider = Line(Frame, 1)

    local Container = New("Frame", {
        BackgroundTransparency = 1,
        LayoutOrder = 2,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Parent = Frame,
    })
    Pad(Container, 6, 6, 6, 6)
    List(Container, 4)

    return Frame, Container, Header, Divider, HeaderLabel
end

--// key state \\--

local Held = {}

UserInputService.InputBegan:Connect(function(Input, GameProcessed)
    if GameProcessed then
        return
    end
    local Name = Input.KeyCode.Name
    if Input.UserInputType == Enum.UserInputType.MouseButton1 then
        Name = "MB1"
    elseif Input.UserInputType == Enum.UserInputType.MouseButton2 then
        Name = "MB2"
    elseif Input.UserInputType == Enum.UserInputType.MouseButton3 then
        Name = "MB3"
    elseif Input.UserInputType ~= Enum.UserInputType.Keyboard then
        return
    end

    Held[Name] = true

    if Library.MenuKey and Name == Library.MenuKey and not Library.KeyPickerListening then
        Library:SetWindowVisible(not Library.WindowVisible)
    end

    for _, Option in Library.Options do
        if
            Option.Type == "KeyPicker"
            and Option.Value == Name
            and not Option.Disabled
            and (
                Option.EnabledOption == nil
                or Option.EnabledOption.Value == true
                or Option.Mode == "Toggle"
            )
        then
            if Option.Mode == "Hold" then
                Option.Held = true
                SafeCallback(Option.Callback, true)
            elseif Option.Mode == "Toggle" then
                Option.Toggled = not Option.Toggled
                SafeCallback(Option.Callback, Option.Toggled)
            else
                SafeCallback(Option.Callback, true)
            end
        end
    end
end)

UserInputService.InputEnded:Connect(function(Input)
    local Name = Input.KeyCode.Name
    if Input.UserInputType == Enum.UserInputType.MouseButton1 then
        Name = "MB1"
    elseif Input.UserInputType == Enum.UserInputType.MouseButton2 then
        Name = "MB2"
    elseif Input.UserInputType == Enum.UserInputType.MouseButton3 then
        Name = "MB3"
    elseif Input.UserInputType ~= Enum.UserInputType.Keyboard then
        return
    end

    Held[Name] = nil

    for _, Option in Library.Options do
        if Option.Type == "KeyPicker" and Option.Value == Name and Option.Mode == "Hold" then
            Option.Held = false
            SafeCallback(Option.Callback, false)
        end
    end
end)

--// element factories \\--

local ElementFactory = {}

function ElementFactory.Label(Box, TextValue, Wrapped, Tooltip)
    local Holder = New("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Parent = Box.Container,
    })
    Pad(Holder, 4, 4, 2, 2)

    local Label = Text(Holder, {
        AutomaticSize = Enum.AutomaticSize.Y,
        Size = UDim2.new(1, 0, 0, 0),
        Text = tostring(TextValue or ""),
        TextSize = 11,
        TextWrapped = Wrapped == true,
        TextColor3 = S.MutedColor,
    })
    Bind(Label, { TextColor3 = "MutedColor" })

    local Api = {
        Type = "Label",
        Holder = Holder,
        TextLabel = Label,
        FilterText = tostring(TextValue or ""),
        UserVisible = true,
        Addons = {},
    }

    function Api:SetText(NewText)
        Label.Text = tostring(NewText or "")
        Api.FilterText = Label.Text
    end

    function Api:SetVisible(Visible)
        Api.UserVisible = Visible ~= false
        Holder.Visible = Api.UserVisible
    end

    function Api:Destroy()
        Holder:Destroy()
    end

    function Api:AddKeyPicker(Idx, Info)
        return ElementFactory.KeyPicker(Box, Api, Idx, Info)
    end

    function Api:AddColorPicker(Idx, Info)
        return ElementFactory.ColorPicker(Box, Api, Idx, Info)
    end

    AttachTooltip(Holder, Api, { Tooltip = Tooltip })
    Api.Holder.LayoutOrder = #Box.Elements + 1
    table.insert(Box.Elements, Api)
    return Api
end

function ElementFactory.Divider(Box)
    local Holder = New("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 5),
        Parent = Box.Container,
    })
    local Bar = New("Frame", {
        BackgroundColor3 = S.OutlineColor,
        BorderSizePixel = 0,
        Position = UDim2.fromOffset(0, 2),
        Size = UDim2.new(1, 0, 0, 1),
        Parent = Holder,
    })
    Bind(Bar, { BackgroundColor3 = "OutlineColor" })

    local Api = { Type = "Divider", Holder = Holder, FilterText = "", UserVisible = true }
    function Api:SetVisible(Visible)
        Api.UserVisible = Visible ~= false
        Holder.Visible = Api.UserVisible
    end
    function Api:Destroy()
        Holder:Destroy()
    end

    Api.Holder.LayoutOrder = #Box.Elements + 1
    table.insert(Box.Elements, Api)
    return Api
end

local function RowBase(Box, Height, Panel)
    local Holder = New("TextButton", {
        AutoButtonColor = false,
        BackgroundColor3 = Panel and S.MainColor or S.BackgroundColor,
        BackgroundTransparency = Panel and 0 or 1,
        Size = UDim2.new(1, 0, 0, Height),
        Text = "",
        Parent = Box.Container,
    })
    if Panel then
        Corner(Holder, 3)
        Bind(Holder, { BackgroundColor3 = "MainColor" })
    end
    return Holder
end

function ElementFactory.Button(Box, Info)
    local Holder = RowBase(Box, 26, true)
    Stroke(Holder, S.OutlineColor)
    Pad(Holder, 8, 8, 0, 0)

    local Label = Text(Holder, {
        Size = UDim2.fromScale(1, 1),
        Text = tostring(Info.Text or "Button"),
        TextSize = 10,
        TextXAlignment = Enum.TextXAlignment.Center,
    })

    Holder.MouseEnter:Connect(function()
        TweenService:Create(Holder, Library.TweenInfo, { BackgroundColor3 = S.AccentColor, BackgroundTransparency = 0.86 }):Play()
    end)
    Holder.MouseLeave:Connect(function()
        TweenService:Create(Holder, Library.TweenInfo, { BackgroundColor3 = S.MainColor, BackgroundTransparency = 0 }):Play()
    end)

    local Api

    Holder.MouseButton1Click:Connect(function()
        if Api.Disabled then
            return
        end
        SafeCallback(Info.Func or Info.Callback)
    end)

    Api = {
        Type = "Button",
        Holder = Holder,
        TextLabel = Label,
        Disabled = Info.Disabled == true,
        FilterText = Label.Text,
        UserVisible = true,
    }

    function Api:SetText(NewText)
        Label.Text = tostring(NewText or "")
        Api.FilterText = Label.Text
    end

    function Api:SetDisabled(Disabled)
        Api.Disabled = Disabled == true
        Label.TextTransparency = Api.Disabled and 0.5 or 0
    end

    function Api:SetVisible(Visible)
        Api.UserVisible = Visible ~= false
        Holder.Visible = Api.UserVisible
    end

    function Api:Destroy()
        Holder:Destroy()
    end

    AttachTooltip(Holder, Api, Info)
    Api.Holder.LayoutOrder = #Box.Elements + 1
    table.insert(Box.Elements, Api)
    return Api
end

function ElementFactory.Toggle(Box, Idx, Info)
    local Holder = RowBase(Box, 30, true)
    Pad(Holder, 8, 8, 0, 0)

    local Label = Text(Holder, {
        Size = UDim2.new(1, -38, 1, 0),
        Text = tostring(Info.Text or "Toggle"),
        TextSize = 11,
    })

    local Api

    local Switch = New("Frame", {
        AnchorPoint = Vector2.new(1, 0.5),
        BackgroundColor3 = S.OutlineColor,
        Position = UDim2.new(1, 0, 0.5, 0),
        Size = UDim2.fromOffset(30, 16),
        Parent = Holder,
    })
    Pill(Switch)
    Bind(Switch, {
        BackgroundColor3 = function()
            return Api and Api.Value and Library.Scheme.AccentColor or Library.Scheme.OutlineColor
        end,
    })

    local Knob = New("Frame", {
        BackgroundColor3 = Color3.fromRGB(213, 213, 226),
        Size = UDim2.fromOffset(12, 12),
        Position = UDim2.fromOffset(2, 2),
        Parent = Switch,
    })
    Pill(Knob)

    Api = {
        Type = "Toggle",
        Holder = Holder,
        TextLabel = Label,
        Switch = Switch,
        Knob = Knob,
        Value = Info.Default == true,
        Default = Info.Default == true,
        Callback = Info.Callback,
        Changed = Info.Changed,
        Disabled = Info.Disabled == true,
        FilterText = Label.Text,
        UserVisible = Info.Visible ~= false,
    }

    function Api:Display()
        local On = Api.Value == true
        local Color = if On then S.AccentColor else S.OutlineColor
        TweenService:Create(Switch, Library.TweenInfo, { BackgroundColor3 = Color }):Play()
        TweenService:Create(Knob, Library.TweenInfo, {
            Position = UDim2.fromOffset(if On then 16 else 2, 2),
            BackgroundColor3 = if On then Color3.new(1, 1, 1) else Color3.fromRGB(213, 213, 226),
        }):Play()
        Label.TextColor3 = if On then S.FontColor else Color3.fromRGB(200, 200, 212)
    end

    function Api:SetValue(Value, Silent)
        Api.Value = Value == true
        Api:Display()
        if not Silent then
            SafeCallback(Api.Callback, Api.Value)
            SafeCallback(Api.Changed, Api.Value)
        end
    end

    function Api:GetValue()
        return Api.Value
    end

    function Api:OnChanged(Func)
        Api.Changed = Func
    end

    function Api:SetDisabled(Disabled)
        Api.Disabled = Disabled == true
        Holder.Active = not Api.Disabled
        Label.TextTransparency = Api.Disabled and 0.6 or 0
    end

    function Api:SetVisible(Visible)
        Api.UserVisible = Visible ~= false
        Holder.Visible = Api.UserVisible
    end

    function Api:SetText(NewText)
        Label.Text = tostring(NewText or "")
        Api.FilterText = Label.Text
    end

    function Api:Destroy()
        Holder:Destroy()
    end

    Holder.MouseButton1Click:Connect(function()
        if Api.Disabled then
            return
        end
        Api:SetValue(not Api.Value)
    end)

    AttachTooltip(Holder, Api, Info)
    Api:Display()
    Api.Holder.LayoutOrder = #Box.Elements + 1
    table.insert(Box.Elements, Api)
    Library.Toggles[Idx] = Api
    return Api
end

function ElementFactory.Checkbox(Box, Idx, Info)
    local Holder = RowBase(Box, 30, true)
    Pad(Holder, 8, 8, 0, 0)

    local BoxFrame = New("Frame", {
        AnchorPoint = Vector2.new(0, 0.5),
        BackgroundColor3 = S.BackgroundColor,
        Position = UDim2.new(0, 0, 0.5, 0),
        Size = UDim2.fromOffset(14, 14),
        Parent = Holder,
    })
    Corner(BoxFrame, 3)
    local BoxStroke = Stroke(BoxFrame, S.OutlineColor)

    local Mark = New("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        Parent = BoxFrame,
    })

    local CheckIcon = Library:CreateIcon("check", {
        ImageColor3 = Color3.new(1, 1, 1),
        Size = UDim2.fromScale(1, 1),
        Visible = false,
        Parent = Mark,
    })
    if not CheckIcon then
        local Tick = New("Frame", {
            BackgroundColor3 = Color3.new(1, 1, 1),
            Size = UDim2.fromOffset(6, 6),
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Visible = false,
            Parent = Mark,
        })
        Corner(Tick, 1)
        CheckIcon = Tick
    end

    local Label = Text(Holder, {
        Position = UDim2.fromOffset(22, 0),
        Size = UDim2.new(1, -22, 1, 0),
        Text = tostring(Info.Text or "Checkbox"),
        TextSize = 11,
    })

    local Api = {
        Type = "Checkbox",
        Holder = Holder,
        TextLabel = Label,
        Value = Info.Default == true,
        Default = Info.Default == true,
        Callback = Info.Callback,
        Changed = Info.Changed,
        Disabled = Info.Disabled == true,
        FilterText = Label.Text,
        UserVisible = Info.Visible ~= false,
    }

    function Api:Display()
        local On = Api.Value == true
        BoxFrame.BackgroundColor3 = if On then S.AccentColor else S.BackgroundColor
        BoxStroke.Color = if On then S.AccentColor else S.OutlineColor
        CheckIcon.Visible = On
    end

    function Api:SetValue(Value, Silent)
        Api.Value = Value == true
        Api:Display()
        if not Silent then
            SafeCallback(Api.Callback, Api.Value)
            SafeCallback(Api.Changed, Api.Value)
        end
    end

    function Api:GetValue()
        return Api.Value
    end

    function Api:OnChanged(Func)
        Api.Changed = Func
    end

    function Api:SetDisabled(Disabled)
        Api.Disabled = Disabled == true
        Holder.Active = not Api.Disabled
        Label.TextTransparency = Api.Disabled and 0.6 or 0
    end

    function Api:SetVisible(Visible)
        Api.UserVisible = Visible ~= false
        Holder.Visible = Api.UserVisible
    end

    function Api:SetText(NewText)
        Label.Text = tostring(NewText or "")
        Api.FilterText = Label.Text
    end

    function Api:Destroy()
        Holder:Destroy()
    end

    Holder.MouseButton1Click:Connect(function()
        if Api.Disabled then
            return
        end
        Api:SetValue(not Api.Value)
    end)

    AttachTooltip(Holder, Api, Info)
    Api:Display()
    Api.Holder.LayoutOrder = #Box.Elements + 1
    table.insert(Box.Elements, Api)
    Library.Toggles[Idx] = Api
    return Api
end

function ElementFactory.Slider(Box, Idx, Info)
    local Holder = New("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 46),
        Parent = Box.Container,
    })
    Pad(Holder, 4, 4, 4, 4)

    local Label = Text(Holder, {
        Size = UDim2.new(1, -60, 0, 14),
        Text = tostring(Info.Text or "Slider"),
        TextSize = 11,
    })

    local ValueLabel = Text(Holder, {
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, 0, 0, 0),
        Size = UDim2.fromOffset(56, 14),
        Text = "",
        TextSize = 10,
        TextColor3 = S.MutedColor,
        TextXAlignment = Enum.TextXAlignment.Right,
    })
    Bind(ValueLabel, { TextColor3 = "MutedColor" })

    local Track = New("TextButton", {
        AutoButtonColor = false,
        AnchorPoint = Vector2.new(0, 0.5),
        BackgroundColor3 = S.OutlineColor,
        Position = UDim2.new(0, 0, 0, 26),
        Size = UDim2.new(1, 0, 0, 4),
        Text = "",
        Parent = Holder,
    })
    Pill(Track)
    Bind(Track, { BackgroundColor3 = "OutlineColor" })

    local Fill = New("Frame", {
        BackgroundColor3 = S.AccentColor,
        BorderSizePixel = 0,
        Size = UDim2.fromScale(0, 1),
        Parent = Track,
    })
    Pill(Fill)
    Bind(Fill, { BackgroundColor3 = "AccentColor" })

    local Knob = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = Color3.new(1, 1, 1),
        Position = UDim2.fromScale(0, 0.5),
        Size = UDim2.fromOffset(10, 10),
        ZIndex = 3,
        Parent = Track,
    })
    Pill(Knob)
    New("UIStroke", {
        Color = S.AccentColor,
        Thickness = 2,
        Parent = Knob,
    })

    local Api = {
        Type = "Slider",
        Holder = Holder,
        TextLabel = Label,
        Value = tonumber(Info.Default) or tonumber(Info.Min) or 0,
        Default = tonumber(Info.Default) or tonumber(Info.Min) or 0,
        Min = tonumber(Info.Min) or 0,
        Max = tonumber(Info.Max) or 100,
        Rounding = tonumber(Info.Rounding) or 0,
        Prefix = Info.Prefix or "",
        Suffix = Info.Suffix or "",
        Callback = Info.Callback,
        Changed = Info.Changed,
        Disabled = Info.Disabled == true,
        FilterText = Label.Text,
        UserVisible = Info.Visible ~= false,
    }

    local function Round(Value)
        local Mult = 10 ^ Api.Rounding
        return math.floor(Value * Mult + 0.5) / Mult
    end

    function Api:Display()
        local Alpha = 0
        if Api.Max ~= Api.Min then
            Alpha = math.clamp((Api.Value - Api.Min) / (Api.Max - Api.Min), 0, 1)
        end
        Fill.Size = UDim2.fromScale(Alpha, 1)
        Knob.Position = UDim2.fromScale(Alpha, 0.5)
        ValueLabel.Text = string.format("%s%s%s", Api.Prefix, tostring(Api.Value), Api.Suffix)
    end

    function Api:SetValue(Value, Silent)
        Value = Round(math.clamp(tonumber(Value) or Api.Min, Api.Min, Api.Max))
        if Api.Value == Value and Silent ~= true then
            return
        end
        Api.Value = Value
        Api:Display()
        if not Silent then
            SafeCallback(Api.Callback, Api.Value)
            SafeCallback(Api.Changed, Api.Value)
        end
    end

    function Api:GetValue()
        return Api.Value
    end

    function Api:OnChanged(Func)
        Api.Changed = Func
    end

    function Api:SetDisabled(Disabled)
        Api.Disabled = Disabled == true
        Label.TextTransparency = Api.Disabled and 0.6 or 0
    end

    function Api:SetVisible(Visible)
        Api.UserVisible = Visible ~= false
        Holder.Visible = Api.UserVisible
    end

    function Api:SetText(NewText)
        Label.Text = tostring(NewText or "")
        Api.FilterText = Label.Text
    end

    function Api:Destroy()
        Holder:Destroy()
    end

    local function FromX(X)
        local Alpha = math.clamp((X - Track.AbsolutePosition.X) / math.max(1, Track.AbsoluteSize.X), 0, 1)
        Api:SetValue(Api.Min + (Api.Max - Api.Min) * Alpha)
    end

    local Dragging = false
    Track.InputBegan:Connect(function(Input)
        if Api.Disabled then
            return
        end
        if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
            Dragging = true
            FromX(Input.Position.X)
        end
    end)
    Library:GiveSignal(UserInputService.InputChanged:Connect(function(Input)
        if not Dragging then
            return
        end
        if Input.UserInputType == Enum.UserInputType.MouseMovement or Input.UserInputType == Enum.UserInputType.Touch then
            FromX(Input.Position.X)
        end
    end))
    Library:GiveSignal(UserInputService.InputEnded:Connect(function(Input)
        if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
            Dragging = false
        end
    end))

    AttachTooltip(Holder, Api, Info)
    Api:Display()
    Api.Holder.LayoutOrder = #Box.Elements + 1
    table.insert(Box.Elements, Api)
    Library.Options[Idx] = Api
    return Api
end

function ElementFactory.Input(Box, Idx, Info)
    local Holder = RowBase(Box, 26, true)
    Pad(Holder, 8, 8, 0, 0)

    local Label = Text(Holder, {
        Size = UDim2.new(1, -116, 1, 0),
        Text = tostring(Info.Text or "Input"),
        TextSize = 11,
    })

    local TextBox = New("TextBox", {
        AnchorPoint = Vector2.new(1, 0.5),
        BackgroundColor3 = S.BackgroundColor,
        ClearTextOnFocus = false,
        FontFace = S.Font,
        PlaceholderColor3 = S.MutedColor,
        PlaceholderText = tostring(Info.Placeholder or ""),
        Position = UDim2.new(1, 0, 0.5, 0),
        Size = UDim2.fromOffset(108, 22),
        Text = tostring(Info.Default or ""),
        TextColor3 = S.FontColor,
        TextSize = Library:ScaleText(10),
        TextTruncate = Enum.TextTruncate.AtEnd,
        Parent = Holder,
    })
    TextBox:SetAttribute("BoyfinityBaseTextSize", 10)
    Corner(TextBox, 3)
    Stroke(TextBox, S.OutlineColor)
    Bind(TextBox, { BackgroundColor3 = "BackgroundColor", TextColor3 = "FontColor" })

    local Api = {
        Type = "Input",
        Holder = Holder,
        TextLabel = Label,
        TextBox = TextBox,
        Value = tostring(Info.Default or ""),
        Default = tostring(Info.Default or ""),
        Callback = Info.Callback,
        Changed = Info.Changed,
        Numeric = Info.Numeric == true,
        Finished = Info.Finished == true,
        Disabled = Info.Disabled == true,
        FilterText = Label.Text,
        UserVisible = Info.Visible ~= false,
    }

    local function Commit(Value)
        if Api.Numeric then
            Value = tostring(tonumber(Value) or 0)
        end
        Api.Value = Value
        SafeCallback(Api.Callback, Value)
        SafeCallback(Api.Changed, Value)
    end

    local Updating = false

    function Api:SetValue(Value, Silent)
        Updating = true
        Api.Value = tostring(Value or "")
        TextBox.Text = Api.Value
        Updating = false
        if not Silent then
            Commit(Api.Value)
        end
    end

    function Api:GetValue()
        return Api.Value
    end

    function Api:OnChanged(Func)
        Api.Changed = Func
    end

    function Api:SetDisabled(Disabled)
        Api.Disabled = Disabled == true
        TextBox.Active = not Api.Disabled
        Label.TextTransparency = Api.Disabled and 0.6 or 0
    end

    function Api:SetVisible(Visible)
        Api.UserVisible = Visible ~= false
        Holder.Visible = Api.UserVisible
    end

    function Api:SetText(NewText)
        Label.Text = tostring(NewText or "")
        Api.FilterText = Label.Text
    end

    function Api:Destroy()
        Holder:Destroy()
    end

    TextBox.FocusLost:Connect(function()
        Api.Value = TextBox.Text
        Commit(TextBox.Text)
    end)

    if not Api.Finished then
        TextBox:GetPropertyChangedSignal("Text"):Connect(function()
            if Updating then
                return
            end
            Api.Value = TextBox.Text
            SafeCallback(Api.Changed, TextBox.Text)
        end)
    end

    AttachTooltip(Holder, Api, Info)
    Api.Holder.LayoutOrder = #Box.Elements + 1
    table.insert(Box.Elements, Api)
    Library.Options[Idx] = Api
    return Api
end

function ElementFactory.Dropdown(Box, Idx, Info)
    local Holder = RowBase(Box, 26, true)
    Pad(Holder, 8, 8, 0, 0)

    local Label = Text(Holder, {
        Size = UDim2.new(1, -96, 1, 0),
        Text = tostring(Info.Text or "Dropdown"),
        TextSize = 11,
    })

    local Select = New("TextButton", {
        AutoButtonColor = false,
        AnchorPoint = Vector2.new(1, 0.5),
        BackgroundColor3 = S.BackgroundColor,
        Position = UDim2.new(1, 0, 0.5, 0),
        Size = UDim2.fromOffset(88, 22),
        Text = "",
        Parent = Holder,
    })
    Corner(Select, 3)
    local SelectStroke = Stroke(Select, S.OutlineColor)
    Bind(Select, { BackgroundColor3 = "BackgroundColor" })

    local SelectLabel = Text(Select, {
        Size = UDim2.new(1, -20, 1, 0),
        Position = UDim2.fromOffset(7, 0),
        Text = "",
        TextSize = 10,
        TextTruncate = Enum.TextTruncate.AtEnd,
    })

    local ChevronHolder = New("Frame", {
        AnchorPoint = Vector2.new(1, 0.5),
        BackgroundTransparency = 1,
        Position = UDim2.new(1, -6, 0.5, 0),
        Size = UDim2.fromOffset(10, 10),
        Parent = Select,
    })
    IconOrFallback("chevron-down", ChevronHolder, { Size = UDim2.fromScale(1, 1) })

    local Api = {
        Type = "Dropdown",
        Holder = Holder,
        TextLabel = Label,
        Select = Select,
        Value = Info.Default,
        Default = Info.Default,
        Values = Info.Values or {},
        Multi = Info.Multi == true,
        Callback = Info.Callback,
        Changed = Info.Changed,
        Disabled = Info.Disabled == true,
        FilterText = Label.Text,
        UserVisible = Info.Visible ~= false,
        Options = {},
    }

    if Api.Multi and typeof(Api.Value) ~= "table" then
        Api.Value = {}
        if Info.Default ~= nil then
            if typeof(Info.Default) == "table" then
                Api.Value = Info.Default
            else
                Api.Value[Info.Default] = true
            end
        end
    end

    local function DisplayValue()
        if Api.Multi then
            local List = {}
            for Name, Enabled in Api.Value do
                if Enabled then
                    table.insert(List, Name)
                end
            end
            table.sort(List)
            SelectLabel.Text = #List == 0 and "None" or (#List > 2 and (#List .. " selected") or table.concat(List, ", "))
        else
            SelectLabel.Text = tostring(Api.Value or "None")
        end
    end

    local function OpenPopup()
        if Api.Disabled then
            return
        end

        Library:ClosePopup()
        PopupLayer.Visible = true

        local Position = Select.AbsolutePosition - PopupLayer.AbsolutePosition
        local Width = math.max(120, Select.AbsoluteSize.X)
        local RowHeight = 24
        local MaxRows = math.clamp(#Api.Options, 1, 8)

        local Popup = New("Frame", {
            BackgroundColor3 = S.MainColor,
            Position = UDim2.fromOffset(Position.X + Select.AbsoluteSize.X - Width, Position.Y + Select.AbsoluteSize.Y + 4),
            Size = UDim2.fromOffset(Width, MaxRows * RowHeight + 8),
            ZIndex = 2,
            Parent = PopupLayer,
        })
        Corner(Popup, 4)
        Stroke(Popup, S.OutlineColor)
        Pad(Popup, 4, 4, 4, 4)
        Bind(Popup, { BackgroundColor3 = "MainColor" })

        local Scroll = New("ScrollingFrame", {
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            CanvasSize = UDim2.fromOffset(0, 0),
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            ScrollBarThickness = 2,
            ScrollBarImageColor3 = S.OutlineColor,
            Size = UDim2.fromScale(1, 1),
            ZIndex = 2,
            Parent = Popup,
        })
        List(Scroll, 2)

        if #Api.Options == 0 then
            local Empty = Text(Scroll, {
                Size = UDim2.new(1, -4, 0, RowHeight - 2),
                Text = "No options",
                TextSize = 10,
                TextColor3 = S.MutedColor,
                TextXAlignment = Enum.TextXAlignment.Center,
                ZIndex = 2,
            })
            Bind(Empty, { TextColor3 = "MutedColor" })
        end

        local function IsSelected(Option)
            if Api.Multi then
                return Api.Value[Option] == true
            end
            return Api.Value == Option
        end

        local Entries = {}

        local function RefreshEntries()
            for _, Entry in Entries do
                Entry:Refresh()
            end
        end

        for _, Option in Api.Options do
            local Entry = New("TextButton", {
                AutoButtonColor = false,
                BackgroundColor3 = S.MainColor,
                Size = UDim2.new(1, -4, 0, RowHeight - 2),
                Text = "",
                ZIndex = 2,
                Parent = Scroll,
            })
            Corner(Entry, 3)

            local EntryLabel = Text(Entry, {
                Position = UDim2.fromOffset(6, 0),
                Size = UDim2.new(1, -22, 1, 0),
                Text = tostring(Option),
                TextSize = 10,
                ZIndex = 2,
            })

            local TickHolder = New("Frame", {
                AnchorPoint = Vector2.new(1, 0.5),
                BackgroundTransparency = 1,
                Position = UDim2.new(1, -4, 0.5, 0),
                Size = UDim2.fromOffset(10, 10),
                Visible = IsSelected(Option),
                ZIndex = 2,
                Parent = Entry,
            })
            IconOrFallback("check", TickHolder, { Size = UDim2.fromScale(1, 1), ImageColor3 = S.AccentColor })

            local function RefreshEntry()
                local Selected = IsSelected(Option)
                Entry.BackgroundColor3 = Selected and S.AccentColor or S.MainColor
                Entry.BackgroundTransparency = Selected and 0.86 or 0
                TickHolder.Visible = Selected
            end

            RefreshEntry()
            table.insert(Entries, { Refresh = RefreshEntry })

            Entry.MouseEnter:Connect(function()
                if not IsSelected(Option) then
                    Entry.BackgroundColor3 = S.BackgroundColor
                end
            end)
            Entry.MouseLeave:Connect(function()
                if not IsSelected(Option) then
                    Entry.BackgroundColor3 = S.MainColor
                end
            end)

            Entry.MouseButton1Click:Connect(function()
                if Api.Multi then
                    Api.Value[Option] = not Api.Value[Option]
                    DisplayValue()
                    SafeCallback(Api.Callback, Api.Value)
                    SafeCallback(Api.Changed, Api.Value)
                else
                    Api:SetValue(Option)
                end
                RefreshEntries()
            end)
        end

        ActivePopup = Popup
    end

    function Api:SetValue(Value, Silent)
        if Api.Multi then
            if typeof(Value) == "table" then
                Api.Value = Value
            else
                Api.Value = {}
                if Value ~= nil then
                    Api.Value[Value] = true
                end
            end
        else
            Api.Value = Value
        end
        DisplayValue()
        if not Silent then
            SafeCallback(Api.Callback, Api.Value)
            SafeCallback(Api.Changed, Api.Value)
        end
    end

    function Api:GetValue()
        return Api.Value
    end

    function Api:OnChanged(Func)
        Api.Changed = Func
    end

    function Api:SetDisabled(Disabled)
        Api.Disabled = Disabled == true
        Label.TextTransparency = Api.Disabled and 0.6 or 0
        SelectStroke.Transparency = Api.Disabled and 0.6 or 0
    end

    function Api:SetVisible(Visible)
        Api.UserVisible = Visible ~= false
        Holder.Visible = Api.UserVisible
    end

    function Api:SetText(NewText)
        Label.Text = tostring(NewText or "")
        Api.FilterText = Label.Text
    end

    function Api:Destroy()
        Holder:Destroy()
    end

    function Api:Refresh(Values, KeepValue)
        if typeof(Values) ~= "table" then
            Values = Api.Values
        end
        if typeof(Values) ~= "table" then
            Values = {}
        end

        Api.Values = Values
        Api.Options = {}
        for _, Value in Values do
            table.insert(Api.Options, Value)
        end

        if not KeepValue then
            Api:SetValue(Api.Multi and {} or Api.Options[1], true)
        end

        DisplayValue()
        return Api.Options
    end

    AttachTooltip(Holder, Api, Info)
    Api:Refresh(Api.Values, true)
    Select.MouseButton1Click:Connect(OpenPopup)
    DisplayValue()

    Api.Holder.LayoutOrder = #Box.Elements + 1
    table.insert(Box.Elements, Api)
    Library.Options[Idx] = Api
    return Api
end

function ElementFactory.KeyPicker(Box, LabelApi, Idx, Info)
    local Holder = LabelApi.Holder
    for _, Child in Holder:GetChildren() do
        if Child:IsA("UIPadding") then
            Child:Destroy()
        end
    end
    Holder.BackgroundColor3 = S.MainColor
    Holder.BackgroundTransparency = 0
    Holder.AutomaticSize = Enum.AutomaticSize.None
    Holder.Size = UDim2.new(1, 0, 0, 30)
    Corner(Holder, 3)
    Bind(Holder, { BackgroundColor3 = "MainColor" })
    Pad(Holder, 8, 8, 0, 0)

    LabelApi.TextLabel.Size = UDim2.new(1, -64, 1, 0)
    LabelApi.TextLabel.TextColor3 = S.FontColor
    Library.Registry[LabelApi.TextLabel] = nil
    LabelApi.TextLabel.TextSize = Library:ScaleText(11)
    LabelApi.TextLabel:SetAttribute("BoyfinityBaseTextSize", 11)

    local KeyButton = New("TextButton", {
        AutoButtonColor = false,
        AnchorPoint = Vector2.new(1, 0.5),
        BackgroundColor3 = S.BackgroundColor,
        Position = UDim2.new(1, 0, 0.5, 0),
        Size = UDim2.fromOffset(52, 22),
        Text = "",
        Parent = Holder,
    })
    Corner(KeyButton, 3)
    local KeyStroke = Stroke(KeyButton, S.OutlineColor)
    Bind(KeyButton, { BackgroundColor3 = "BackgroundColor" })

    local KeyLabel = Text(KeyButton, {
        Size = UDim2.fromScale(1, 1),
        Text = "None",
        TextSize = 9,
        TextXAlignment = Enum.TextXAlignment.Center,
    })

    local Api = {
        Type = "KeyPicker",
        Holder = Holder,
        TextLabel = LabelApi.TextLabel,
        KeyButton = KeyButton,
        Value = Info.Default or "None",
        Default = Info.Default or "None",
        Mode = Info.Mode or "Toggle",
        Callback = Info.Callback,
        Changed = Info.Changed,
        Toggled = false,
        Held = false,
        Disabled = false,
        FilterText = LabelApi.TextLabel.Text,
        UserVisible = true,
    }

    local Listening = false

    local function Display()
        KeyLabel.Text = Listening and "..." or tostring(Api.Value or "None")
        KeyStroke.Color = if Listening then S.AccentColor else S.OutlineColor
    end

    function Api:SetValue(Value, Silent)
        Api.Value = tostring(Value or "None")
        Display()
        if not Silent then
            SafeCallback(Api.Changed, Api.Value)
        end
    end

    function Api:GetValue()
        return Api.Value
    end

    function Api:GetState()
        if Api.Mode == "Hold" then
            return Api.Held == true
        end
        return Api.Toggled == true
    end

    function Api:OnChanged(Func)
        Api.Changed = Func
    end

    function Api:SetMode(Mode)
        Api.Mode = Mode
        SafeCallback(Api.Changed, Api.Value)
    end

    function Api:SetVisible(Visible)
        Api.UserVisible = Visible ~= false
        Holder.Visible = Api.UserVisible
    end

    function Api:SetDisabled(Disabled)
        Api.Disabled = Disabled == true
        KeyStroke.Transparency = Api.Disabled and 0.6 or 0
    end

    function Api:Destroy()
        Holder:Destroy()
    end

    KeyButton.MouseButton1Click:Connect(function()
        Listening = true
        Library.KeyPickerListening = true
        Display()

        local Connection
        Connection = UserInputService.InputBegan:Connect(function(Input, GameProcessed)
            if GameProcessed then
                return
            end
            local Name = Input.KeyCode.Name
            if Input.UserInputType == Enum.UserInputType.MouseButton1 then
                Name = "MB1"
            elseif Input.UserInputType == Enum.UserInputType.MouseButton2 then
                Name = "MB2"
            elseif Input.UserInputType == Enum.UserInputType.MouseButton3 then
                Name = "MB3"
            elseif Input.UserInputType ~= Enum.UserInputType.Keyboard then
                return
            end
            Listening = false
            Library.KeyPickerListening = false
            Connection:Disconnect()
            Api:SetValue(Name)
        end)
    end)

    KeyButton.MouseButton2Click:Connect(function()
        local Modes = { "Toggle", "Hold", "Always" }
        local Index = table.find(Modes, Api.Mode) or 1
        Api.Mode = Modes[(Index % #Modes) + 1]
        Api.Toggled = false
        Api.Held = false
        SafeCallback(Api.Changed, Api.Value)
    end)

    if Info.Tooltip ~= nil or Info.DisabledTooltip ~= nil then
        AttachTooltip(LabelApi.HasTooltip and KeyButton or Holder, Api, Info)
    else
        AttachTooltip(KeyButton, Api, Info)
    end
    Display()
    Library.Options[Idx] = Api

    if Library.KeybindMenuContainer then
        local Row = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 18),
            Parent = Library.KeybindMenuContainer,
        })
        local RowLabel = Text(Row, {
            Size = UDim2.new(1, -40, 1, 0),
            Text = string.format("%s  [%s]", Api.TextLabel.Text, Api.Value),
            TextSize = 10,
        })
        local RowKey = Text(Row, {
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, 0, 0.5, 0),
            Size = UDim2.fromOffset(38, 14),
            Text = Api.Mode,
            TextSize = 9,
            TextColor3 = S.MutedColor,
            TextXAlignment = Enum.TextXAlignment.Right,
        })
        Api.KeybindRow = Row
        Api.KeybindRowLabel = RowLabel
        Api.KeybindRowKey = RowKey
    end

    return Api
end

function ElementFactory.KeyToggle(Box, KeyIdx, ToggleIdx, Info)
    ToggleIdx = ToggleIdx or (tostring(KeyIdx) .. "Enabled")
    Info = Info or {}

    local Label = ElementFactory.Label(Box, Info.Text or tostring(KeyIdx), false)
    local KeyApi = ElementFactory.KeyPicker(Box, Label, KeyIdx, Info)
    local Api

    KeyApi.KeyButton.Position = UDim2.new(1, -42, 0.5, 0)
    KeyApi.KeyButton.Size = UDim2.fromOffset(48, 22)
    KeyApi.TextLabel.Size = UDim2.new(1, -102, 1, 0)

    local KeySetValue = KeyApi.SetValue
    function KeyApi:SetValue(Value, Silent)
        KeySetValue(self, Value, Silent)
        if Api then
            Api.Value = self.Value
            Api.Default = self.Default
        end
    end

    local KeySetMode = KeyApi.SetMode
    function KeyApi:SetMode(Mode)
        KeySetMode(self, Mode)
        if Api then
            Api.Mode = self.Mode
        end
    end

    local ToggleApi

    local Switch = New("TextButton", {
        Active = true,
        AutoButtonColor = false,
        AnchorPoint = Vector2.new(1, 0.5),
        BackgroundColor3 = S.OutlineColor,
        Position = UDim2.new(1, -4, 0.5, 0),
        Size = UDim2.fromOffset(30, 16),
        Text = "",
        ZIndex = 5,
        Parent = KeyApi.Holder,
    })
    Pill(Switch)
    Bind(Switch, {
        BackgroundColor3 = function()
            return ToggleApi and ToggleApi.Value and Library.Scheme.AccentColor or Library.Scheme.OutlineColor
        end,
    })

    local Knob = New("Frame", {
        BackgroundColor3 = Color3.fromRGB(213, 213, 226),
        Size = UDim2.fromOffset(12, 12),
        Position = UDim2.fromOffset(2, 2),
        Parent = Switch,
    })
    Pill(Knob)

    ToggleApi = {
        Type = "Toggle",
        Holder = Switch,
        TextLabel = KeyApi.TextLabel,
        Switch = Switch,
        Knob = Knob,
        Value = Info.ToggleDefault == true,
        Default = Info.ToggleDefault == true,
        Callback = Info.ToggleCallback or Info.EnabledCallback,
        Changed = Info.ToggleChanged,
        Disabled = Info.ToggleDisabled == true or Info.Disabled == true,
        FilterText = KeyApi.FilterText,
        UserVisible = Info.ToggleVisible ~= false,
    }

    function ToggleApi:Display()
        local On = ToggleApi.Value == true
        local Color = if On then S.AccentColor else S.OutlineColor
        TweenService:Create(Switch, Library.TweenInfo, { BackgroundColor3 = Color }):Play()
        TweenService:Create(Knob, Library.TweenInfo, {
            Position = UDim2.fromOffset(if On then 16 else 2, 2),
            BackgroundColor3 = if On then Color3.new(1, 1, 1) else Color3.fromRGB(213, 213, 226),
        }):Play()
        KeyApi.TextLabel.TextColor3 = if On then S.FontColor else Color3.fromRGB(200, 200, 212)
    end

    function ToggleApi:SetValue(Value, Silent)
        ToggleApi.Value = Value == true
        ToggleApi:Display()
        if not Silent then
            SafeCallback(ToggleApi.Callback, ToggleApi.Value)
            SafeCallback(ToggleApi.Changed, ToggleApi.Value)
        end
        if Api then
            Api.Enabled = ToggleApi.Value
        end
        if KeyApi.Mode == "Toggle" then
            KeyApi.Toggled = ToggleApi.Value
        end
    end

    function ToggleApi:GetValue()
        return ToggleApi.Value
    end

    function ToggleApi:GetState()
        return ToggleApi.Value == true
    end

    function ToggleApi:OnChanged(Func)
        ToggleApi.Changed = Func
    end

    function ToggleApi:SetDisabled(Disabled)
        ToggleApi.Disabled = Disabled == true
        Switch.Active = not ToggleApi.Disabled
        if Api then
            Api.Disabled = ToggleApi.Disabled
        end
    end

    function ToggleApi:SetVisible(Visible)
        ToggleApi.UserVisible = Visible ~= false
        Switch.Visible = ToggleApi.UserVisible
    end

    function ToggleApi:Destroy()
        Switch:Destroy()
    end

    local KeyCallback = KeyApi.Callback
    KeyApi.Callback = function(State)
        if ToggleApi and KeyApi.Mode == "Toggle" then
            ToggleApi:SetValue(State == true)
        end
        SafeCallback(KeyCallback, State)
    end

    Switch.MouseButton1Click:Connect(function()
        if ToggleApi.Disabled then
            return
        end
        ToggleApi:SetValue(not ToggleApi.Value)
    end)

    Api = {
        Type = "KeyToggle",
        Holder = KeyApi.Holder,
        TextLabel = KeyApi.TextLabel,
        KeyButton = KeyApi.KeyButton,
        Switch = Switch,
        Knob = Knob,
        Key = KeyApi,
        Toggle = ToggleApi,
        KeyApi = KeyApi,
        ToggleApi = ToggleApi,
        Value = KeyApi.Value,
        Default = KeyApi.Default,
        Mode = KeyApi.Mode,
        Enabled = ToggleApi.Value,
        Disabled = false,
        FilterText = KeyApi.FilterText,
        UserVisible = true,
    }

    KeyApi.EnabledOption = ToggleApi

    function Api:SetValue(Value, Silent)
        KeyApi:SetValue(Value, Silent)
    end

    function Api:GetValue()
        return KeyApi:GetValue()
    end

    function Api:GetState()
        return KeyApi:GetState()
    end

    function Api:OnChanged(Func)
        KeyApi:OnChanged(Func)
    end

    function Api:SetMode(Mode)
        KeyApi:SetMode(Mode)
    end

    function Api:SetEnabled(Value, Silent)
        ToggleApi:SetValue(Value, Silent)
    end

    function Api:GetEnabled()
        return ToggleApi:GetValue()
    end

    function Api:SetDisabled(Disabled)
        Api.Disabled = Disabled == true
        KeyApi:SetDisabled(Api.Disabled)
        ToggleApi:SetDisabled(Api.Disabled)
    end

    function Api:SetVisible(Visible)
        Api.UserVisible = Visible ~= false
        KeyApi:SetVisible(Api.UserVisible)
        ToggleApi:SetVisible(Api.UserVisible)
    end

    function Api:SetText(NewText)
        KeyApi.TextLabel.Text = tostring(NewText or "")
        Api.FilterText = KeyApi.TextLabel.Text
        ToggleApi.FilterText = Api.FilterText
    end

    function Api:Destroy()
        KeyApi:Destroy()
    end

    AttachTooltip(KeyApi.Holder, Api, {
        Tooltip = Info.ToggleTooltip or Info.Tooltip,
        DisabledTooltip = Info.ToggleDisabledTooltip or Info.DisabledTooltip,
    })

    ToggleApi:Display()
    Library.Toggles[ToggleIdx] = ToggleApi
    return Api
end

function ElementFactory.ColorPicker(Box, LabelApi, Idx, Info)
    local Holder = LabelApi.Holder
    for _, Child in Holder:GetChildren() do
        if Child:IsA("UIPadding") then
            Child:Destroy()
        end
    end
    Holder.BackgroundColor3 = S.MainColor
    Holder.BackgroundTransparency = 0
    Holder.AutomaticSize = Enum.AutomaticSize.None
    Holder.Size = UDim2.new(1, 0, 0, 30)
    Corner(Holder, 3)
    Bind(Holder, { BackgroundColor3 = "MainColor" })
    Pad(Holder, 8, 8, 0, 0)

    LabelApi.TextLabel.Size = UDim2.new(1, -34, 1, 0)
    LabelApi.TextLabel.TextColor3 = S.FontColor
    Library.Registry[LabelApi.TextLabel] = nil
    LabelApi.TextLabel.TextSize = Library:ScaleText(11)
    LabelApi.TextLabel:SetAttribute("BoyfinityBaseTextSize", 11)

    local Swatch = New("TextButton", {
        AutoButtonColor = false,
        AnchorPoint = Vector2.new(1, 0.5),
        BackgroundColor3 = Info.Default or Color3.new(1, 1, 1),
        Position = UDim2.new(1, 0, 0.5, 0),
        Size = UDim2.fromOffset(22, 22),
        Text = "",
        Parent = Holder,
    })
    Corner(Swatch, 3)
    Stroke(Swatch, S.OutlineColor)

    local Api = {
        Type = "ColorPicker",
        Holder = Holder,
        TextLabel = LabelApi.TextLabel,
        Swatch = Swatch,
        Value = Info.Default or Color3.new(1, 1, 1),
        Default = Info.Default or Color3.new(1, 1, 1),
        Callback = Info.Callback,
        Changed = Info.Changed,
        Transparency = 0,
        FilterText = LabelApi.TextLabel.Text,
        UserVisible = true,
    }

    local function ToHex(Color)
        return string.format(
            "%02X%02X%02X",
            math.floor(Color.R * 255 + 0.5),
            math.floor(Color.G * 255 + 0.5),
            math.floor(Color.B * 255 + 0.5)
        )
    end

    local function FromHex(Hex)
        Hex = Hex:gsub("#", "")
        if #Hex ~= 6 then
            return nil
        end
        local R = tonumber(Hex:sub(1, 2), 16)
        local G = tonumber(Hex:sub(3, 4), 16)
        local B = tonumber(Hex:sub(5, 6), 16)
        if not (R and G and B) then
            return nil
        end
        return Color3.fromRGB(R, G, B)
    end

    local function OpenPopup()
        Library:ClosePopup()
        PopupLayer.Visible = true

        local Position = Swatch.AbsolutePosition - PopupLayer.AbsolutePosition
        local Panel = New("Frame", {
            BackgroundColor3 = S.MainColor,
            Position = UDim2.fromOffset(
                math.clamp(Position.X - 150, 8, PopupLayer.AbsoluteSize.X - 200),
                Position.Y + Swatch.AbsoluteSize.Y + 6
            ),
            Size = UDim2.fromOffset(190, 190),
            ZIndex = 2,
            Parent = PopupLayer,
        })
        Corner(Panel, 4)
        Stroke(Panel, S.OutlineColor)
        Pad(Panel, 8, 8, 8, 8)
        Bind(Panel, { BackgroundColor3 = "MainColor" })

        local H, Sv, Vv = Api.Value:ToHSV()

        local Square = New("Frame", {
            BackgroundColor3 = Color3.fromHSV(H, 1, 1),
            Size = UDim2.fromOffset(174, 120),
            ZIndex = 2,
            Parent = Panel,
        })
        Corner(Square, 3)

        local White = New("Frame", {
            BackgroundColor3 = Color3.new(1, 1, 1),
            Size = UDim2.fromScale(1, 1),
            ZIndex = 3,
            Parent = Square,
        })
        Corner(White, 3)
        New("UIGradient", {
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0),
                NumberSequenceKeypoint.new(1, 1),
            }),
            Parent = White,
        })

        local Black = New("Frame", {
            BackgroundColor3 = Color3.new(0, 0, 0),
            Size = UDim2.fromScale(1, 1),
            ZIndex = 4,
            Parent = Square,
        })
        Corner(Black, 3)
        New("UIGradient", {
            Rotation = 90,
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 1),
                NumberSequenceKeypoint.new(1, 0),
            }),
            Parent = Black,
        })

        local Cursor = New("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundTransparency = 1,
            Size = UDim2.fromOffset(10, 10),
            Position = UDim2.fromScale(Sv, 1 - Vv),
            ZIndex = 5,
            Parent = Square,
        })
        Pill(Cursor)
        Stroke(Cursor, Color3.new(1, 1, 1), 2)

        local HueBar = New("Frame", {
            BackgroundColor3 = Color3.new(1, 1, 1),
            Position = UDim2.fromOffset(0, 130),
            Size = UDim2.new(1, 0, 0, 12),
            ZIndex = 2,
            Parent = Panel,
        })
        Pill(HueBar)
        New("UIGradient", {
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 0, 0)),
                ColorSequenceKeypoint.new(1 / 6, Color3.fromRGB(255, 255, 0)),
                ColorSequenceKeypoint.new(2 / 6, Color3.fromRGB(0, 255, 0)),
                ColorSequenceKeypoint.new(3 / 6, Color3.fromRGB(0, 255, 255)),
                ColorSequenceKeypoint.new(4 / 6, Color3.fromRGB(0, 0, 255)),
                ColorSequenceKeypoint.new(5 / 6, Color3.fromRGB(255, 0, 255)),
                ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 0, 0)),
            }),
            Parent = HueBar,
        })

        local HueCursor = New("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundTransparency = 1,
            Position = UDim2.fromScale(H / 360, 0.5),
            Size = UDim2.fromOffset(8, 16),
            ZIndex = 3,
            Parent = HueBar,
        })
        Pill(HueCursor)
        Stroke(HueCursor, Color3.new(1, 1, 1), 2)

        local Preview = New("Frame", {
            Position = UDim2.fromOffset(0, 152),
            Size = UDim2.fromOffset(30, 22),
            ZIndex = 2,
            Parent = Panel,
        })
        Corner(Preview, 3)
        Stroke(Preview, S.OutlineColor)

        local HexBox = New("TextBox", {
            BackgroundColor3 = S.BackgroundColor,
            FontFace = S.Font,
            Position = UDim2.fromOffset(38, 152),
            Size = UDim2.new(1, -38, 0, 22),
            Text = "#" .. ToHex(Api.Value),
            TextColor3 = S.FontColor,
            TextSize = Library:ScaleText(10),
            ZIndex = 2,
            Parent = Panel,
        })
        HexBox:SetAttribute("BoyfinityBaseTextSize", 10)
        Corner(HexBox, 3)
        Stroke(HexBox, S.OutlineColor)

        local function Apply(Commit)
            local Color = Color3.fromHSV(H, Sv, Vv)
            Api.Value = Color
            Swatch.BackgroundColor3 = Color
            Square.BackgroundColor3 = Color3.fromHSV(H, 1, 1)
            Cursor.Position = UDim2.fromScale(Sv, 1 - Vv)
            HueCursor.Position = UDim2.fromScale(H / 360, 0.5)
            Preview.BackgroundColor3 = Color
            HexBox.Text = "#" .. ToHex(Color)
            if Commit then
                SafeCallback(Api.Callback, Color)
                SafeCallback(Api.Changed, Color)
            end
        end

        local DraggingSquare = false
        local DraggingHue = false

        local function UpdateSquare(Input)
            local X = math.clamp((Input.Position.X - Square.AbsolutePosition.X) / Square.AbsoluteSize.X, 0, 1)
            local Y = math.clamp((Input.Position.Y - Square.AbsolutePosition.Y) / Square.AbsoluteSize.Y, 0, 1)
            Sv, Vv = X, 1 - Y
            Apply(true)
        end

        local function UpdateHue(Input)
            local X = math.clamp((Input.Position.X - HueBar.AbsolutePosition.X) / HueBar.AbsoluteSize.X, 0, 1)
            H = X * 360
            Apply(true)
        end

        Square.InputBegan:Connect(function(Input)
            if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
                DraggingSquare = true
                UpdateSquare(Input)
            end
        end)
        HueBar.InputBegan:Connect(function(Input)
            if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
                DraggingHue = true
                UpdateHue(Input)
            end
        end)
        Library:GiveSignal(UserInputService.InputChanged:Connect(function(Input)
            if Input.UserInputType ~= Enum.UserInputType.MouseMovement and Input.UserInputType ~= Enum.UserInputType.Touch then
                return
            end
            if DraggingSquare then
                UpdateSquare(Input)
            elseif DraggingHue then
                UpdateHue(Input)
            end
        end))
        Library:GiveSignal(UserInputService.InputEnded:Connect(function()
            DraggingSquare = false
            DraggingHue = false
        end))

        HexBox.FocusLost:Connect(function()
            local Color = FromHex(HexBox.Text)
            if Color then
                H, Sv, Vv = Color:ToHSV()
                Apply(true)
            else
                HexBox.Text = "#" .. ToHex(Api.Value)
            end
        end)

        Apply(false)
        ActivePopup = Panel
    end

    function Api:SetValue(Color, Silent)
        Api.Value = Color
        Swatch.BackgroundColor3 = Color
        if not Silent then
            SafeCallback(Api.Callback, Color)
            SafeCallback(Api.Changed, Color)
        end
    end

    function Api:SetValueRGB(R, G, B)
        Api:SetValue(Color3.fromRGB(R, G, B))
    end

    function Api:GetValue()
        return Api.Value
    end

    function Api:OnChanged(Func)
        Api.Changed = Func
    end

    function Api:SetVisible(Visible)
        Api.UserVisible = Visible ~= false
        Holder.Visible = Api.UserVisible
    end

    function Api:SetDisabled(Disabled)
        Swatch.Active = Disabled ~= true
        Swatch.BackgroundTransparency = Disabled and 0.6 or 0
    end

    function Api:Destroy()
        Holder:Destroy()
    end

    if Info.Tooltip ~= nil or Info.DisabledTooltip ~= nil then
        AttachTooltip(LabelApi.HasTooltip and Swatch or Holder, Api, Info)
    else
        AttachTooltip(Swatch, Api, Info)
    end
    Swatch.MouseButton1Click:Connect(OpenPopup)
    Library.Options[Idx] = Api
    return Api
end

--// groupbox api \\--

local function GroupboxAPI(Box)
    function Box:AddLabel(TextValue, Wrapped, Tooltip)
        if typeof(TextValue) == "table" then
            Tooltip = TextValue.Tooltip
            Wrapped = TextValue.DoesWrap == true or TextValue.Wrapped == true
            TextValue = TextValue.Text or TextValue.Name
        end
        return ElementFactory.Label(Box, TextValue, Wrapped, Tooltip)
    end

    function Box:AddDivider()
        return ElementFactory.Divider(Box)
    end

    function Box:AddButton(Info)
        if typeof(Info) == "string" then
            Info = { Text = Info }
        end
        return ElementFactory.Button(Box, Info or {})
    end

    function Box:AddToggle(Idx, Info)
        Info = Info or {}
        if typeof(Idx) == "table" then
            Idx, Info = Info.Text or Info.Text, Idx
        end
        return ElementFactory.Toggle(Box, Idx, Info)
    end

    function Box:AddCheckbox(Idx, Info)
        Info = Info or {}
        if typeof(Idx) == "table" then
            Idx, Info = Info.Text or Info.Text, Idx
        end
        return ElementFactory.Checkbox(Box, Idx, Info)
    end

    function Box:AddSlider(Idx, Info)
        Info = Info or {}
        if typeof(Idx) == "table" then
            Idx, Info = Info.Text or Info.Text, Idx
        end
        return ElementFactory.Slider(Box, Idx, Info)
    end

    function Box:AddInput(Idx, Info)
        Info = Info or {}
        if typeof(Idx) == "table" then
            Idx, Info = Info.Text or Info.Text, Idx
        end
        return ElementFactory.Input(Box, Idx, Info)
    end

    function Box:AddDropdown(Idx, Info)
        Info = Info or {}
        if typeof(Idx) == "table" then
            Idx, Info = Info.Text or Info.Text, Idx
        end
        return ElementFactory.Dropdown(Box, Idx, Info)
    end

    function Box:AddKeyPicker(Idx, Info)
        Info = Info or {}
        local Label = ElementFactory.Label(Box, Info.Text or Info.Text or tostring(Idx), false)
        return ElementFactory.KeyPicker(Box, Label, Idx, Info)
    end

    function Box:AddKeyToggle(KeyIdx, ToggleIdx, Info)
        if typeof(ToggleIdx) == "table" then
            Info, ToggleIdx = ToggleIdx, nil
        end
        Info = Info or {}
        ToggleIdx = ToggleIdx or (tostring(KeyIdx) .. "Enabled")
        return ElementFactory.KeyToggle(Box, KeyIdx, ToggleIdx, Info)
    end

    function Box:AddColorPicker(Idx, Info)
        Info = Info or {}
        local Label = ElementFactory.Label(Box, Info.Text or tostring(Idx), false)
        return ElementFactory.ColorPicker(Box, Label, Idx, Info)
    end

    function Box:AddImage(Idx, Info)
        Info = Info or {}
        local Holder = New("Frame", {
            BackgroundColor3 = S.MainColor,
            Size = UDim2.new(1, 0, 0, Info.Height or 140),
            Parent = Box.Container,
        })
        Corner(Holder, 3)
        Stroke(Holder, S.OutlineColor)
        Bind(Holder, { BackgroundColor3 = "MainColor" })

        local Image = New("ImageLabel", {
            BackgroundTransparency = 1,
            Image = Info.Image or "",
            ImageColor3 = Info.Color or Color3.new(1, 1, 1),
            ImageTransparency = Info.Transparency or 0,
            ScaleType = Info.ScaleType or Enum.ScaleType.Fit,
            Size = UDim2.fromScale(1, 1),
            Parent = Holder,
        })
        Corner(Image, 3)

        local Api = { Type = "Image", Holder = Holder, ImageLabel = Image, FilterText = "", UserVisible = true }
        function Api:SetImage(ImageId)
            Image.Image = ImageId
        end
        function Api:SetVisible(Visible)
            Api.UserVisible = Visible ~= false
            Holder.Visible = Api.UserVisible
        end
        function Api:Destroy()
            Holder:Destroy()
        end
        AttachTooltip(Holder, Api, Info)
        Api.Holder.LayoutOrder = #Box.Elements + 1
        table.insert(Box.Elements, Api)
        return Api
    end

    function Box:SetVisible(Visible)
        Box.Visible = Visible ~= false
        Box.Holder.Visible = Box.Visible
    end

    function Box:SetCollapsed(Collapsed)
        Box.Collapsed = Collapsed == true
        Box.Body.Visible = not Box.Collapsed
        if Box.Chevron then
            Box.Chevron.Rotation = Box.Collapsed and 90 or -90
        end
    end

    function Box:ToggleCollapsed()
        Box:SetCollapsed(not Box.Collapsed)
    end

    function Box:SetDescription(Description)
        if Box.DescriptionLabel then
            Box.DescriptionLabel.Text = tostring(Description or "")
            Box.DescriptionLabel.Visible = Description ~= nil
        end
    end

    function Box:Destroy()
        Box.Holder:Destroy()
    end

    return Box
end

local function MakeGroupbox(Parent, Info)
    Info = Info or {}

    local Holder = New("Frame", {
        BackgroundColor3 = S.BackgroundColor,
        LayoutOrder = #Parent:GetChildren(),
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Parent = Parent,
    })
    Corner(Holder, 4)
    Stroke(Holder, S.OutlineColor)
    Bind(Holder, { BackgroundColor3 = "BackgroundColor" })
    List(Holder, 0)

    local Header = New("TextButton", {
        AutoButtonColor = false,
        BackgroundTransparency = 1,
        LayoutOrder = 0,
        Size = UDim2.new(1, 0, 0, 34),
        Text = "",
        Parent = Holder,
    })
    Pad(Header, 10, 10, 0, 0)

    local TitleHolder = New("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        Parent = Header,
    })
    List(TitleHolder, 6, true, nil, Enum.VerticalAlignment.Center)

    local IconHolder
    if Info.IconName then
        IconHolder = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.fromOffset(13, 13),
            LayoutOrder = 0,
            Parent = TitleHolder,
        })
        IconOrFallback(Info.IconName, IconHolder, { Size = UDim2.fromScale(1, 1), ImageColor3 = S.AccentColor })
    end

    local Title = Text(TitleHolder, {
        AutomaticSize = Enum.AutomaticSize.X,
        Size = UDim2.new(0, 0, 1, 0),
        Text = tostring(Info.Name or "Groupbox"),
        TextSize = 11,
        LayoutOrder = 1,
    })
    Title.FontFace = S.Font

    local Description = Text(TitleHolder, {
        AutomaticSize = Enum.AutomaticSize.X,
        Size = UDim2.new(0, 0, 1, 0),
        Text = tostring(Info.Description or ""),
        TextSize = 9,
        TextColor3 = S.MutedColor,
        Visible = Info.Description ~= nil,
        LayoutOrder = 2,
    })
    Bind(Description, { TextColor3 = "MutedColor" })

    local ChevronHolder = New("Frame", {
        AnchorPoint = Vector2.new(1, 0.5),
        BackgroundTransparency = 1,
        Position = UDim2.new(1, 0, 0.5, 0),
        Size = UDim2.fromOffset(12, 12),
        Parent = Header,
    })
    local Chevron = Library:CreateIcon("chevron-down", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        ImageColor3 = S.MutedColor,
        Position = UDim2.fromScale(0.5, 0.5),
        Rotation = -90,
        Size = UDim2.fromScale(1, 1),
        Parent = ChevronHolder,
    })
    if not Chevron then
        Chevron = FallbackIcon(ChevronHolder, 8)
    end

    local Divider = Line(Holder, 1)

    local Body = New("Frame", {
        BackgroundTransparency = 1,
        LayoutOrder = 2,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Parent = Holder,
    })
    Pad(Body, 6, 6, 6, 6)
    List(Body, 4)

    local Box = {
        Type = "Groupbox",
        Holder = Holder,
        Container = Body,
        Body = Body,
        Elements = {},
        Visible = true,
        Collapsed = false,
        DescriptionLabel = Description,
        Chevron = Chevron,
        TitleLabel = Title,
        Header = Header,
    }

    GroupboxAPI(Box)

    Header.MouseButton1Click:Connect(function()
        Box:SetCollapsed(not Box.Collapsed)
    end)
    Header.MouseEnter:Connect(function()
        Description.TextTransparency = 0.2
    end)
    Header.MouseLeave:Connect(function()
        Description.TextTransparency = 0
    end)

    return Box
end

--// tabbox \\--

local function MakeTabbox(Parent)
    local Holder = New("Frame", {
        BackgroundColor3 = S.BackgroundColor,
        LayoutOrder = #Parent:GetChildren(),
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Parent = Parent,
    })
    Corner(Holder, 4)
    Stroke(Holder, S.OutlineColor)
    Bind(Holder, { BackgroundColor3 = "BackgroundColor" })
    List(Holder, 0)

    local Bar = New("Frame", {
        BackgroundTransparency = 1,
        LayoutOrder = 0,
        Size = UDim2.new(1, 0, 0, 34),
        Parent = Holder,
    })
    Pad(Bar, 6, 6, 6, 6)
    List(Bar, 4, true, nil, Enum.VerticalAlignment.Center)

    Line(Holder, 1)

    local Body = New("Frame", {
        BackgroundTransparency = 1,
        LayoutOrder = 2,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Parent = Holder,
    })

    local Tabs = {}
    local Active

    local function Select(Tab)
        for _, Other in Tabs do
            Other.Container.Visible = Other == Tab
            Other.Button.BackgroundTransparency = Other == Tab and 0.86 or 1
            Other.Label.TextColor3 = Other == Tab and S.FontColor or S.MutedColor
        end
        Active = Tab
    end

    local Tabbox = { Holder = Holder, Tabs = Tabs }

    function Tabbox:AddTab(Name)
        local Button = New("TextButton", {
            AutoButtonColor = false,
            BackgroundColor3 = S.AccentColor,
            BackgroundTransparency = 1,
            LayoutOrder = #Tabs + 1,
            Size = UDim2.fromOffset(0, 22),
            AutomaticSize = Enum.AutomaticSize.X,
            Text = "",
            Parent = Bar,
        })
        Corner(Button, 3)
        Pad(Button, 8, 8, 0, 0)

        local Label = Text(Button, {
            Size = UDim2.fromScale(1, 1),
            Text = tostring(Name or "Tab"),
            TextSize = 10,
            TextColor3 = S.MutedColor,
        })

        local Container = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            Visible = false,
            Parent = Body,
        })
        Pad(Container, 6, 6, 6, 6)
        List(Container, 4)

        local Box = {
            Type = "Groupbox",
            Holder = Container,
            Container = Container,
            Body = Container,
            Elements = {},
            Visible = true,
            Collapsed = false,
        }
        GroupboxAPI(Box)

        local Tab = { Button = Button, Label = Label, Container = Container, Box = Box }
        table.insert(Tabs, Tab)

        Button.MouseButton1Click:Connect(function()
            Select(Tab)
        end)

        if not Active then
            Select(Tab)
        end

        return Box
    end

    return Tabbox
end

--// window \\--

local function ViewportScale()
    local Camera = workspace.CurrentCamera
    local Size = Camera and Camera.ViewportSize or Vector2.new(1280, 720)
    local Scale = math.min(1, (Size.X - 48) / 720, (Size.Y - 48) / 600)
    return math.clamp(Scale, 0.55, 1)
end

function Library:CreateWindow(Info)
    Info = Info or {}
    Library:ClosePopup()

    local Title = Info.Title or "boyfinityUI"
    local Footer = Info.Footer or "boyfinityUI v" .. Library.Version
    local Width = Info.Size and Info.Size.X.Offset or 720
    local Height = Info.Size and Info.Size.Y.Offset or 600
    local Radius = Info.CornerRadius or 6
    local SidebarWidth = Info.SidebarWidth or 216
    local Subtitle = Info.Subtitle ~= nil and tostring(Info.Subtitle) or ""
    local HasSubtitle = Subtitle ~= ""

    Library:SetFont(Info.Font)
    Library:SetFontSize(Info.FontSize)
    if Info.ConfigFolder then
        Library:SetConfigFolder(Info.ConfigFolder)
    end
    Library.CornerRadius = Radius
    Library:SetNotifySide(Info.NotifySide or "Right")
    Library:SetCustomCursor(Info.ShowCustomCursor ~= false)

    local Main = New("TextButton", {
        AutoButtonColor = false,
        BackgroundColor3 = S.BackgroundColor,
        ClipsDescendants = true,
        Name = "Main",
        Position = UDim2.fromOffset(120, 60),
        Size = UDim2.fromOffset(Width, Height),
        Text = "",
        Visible = true,
        Parent = ScreenGui,
    })
    Corner(Main, Radius)
    Stroke(Main, S.OutlineColor)
    Bind(Main, { BackgroundColor3 = "BackgroundColor" })

    local Scale = New("UIScale", {
        Scale = ViewportScale() * Library.DPIScale,
        Parent = Main,
    })
    Library.ScaleObject = Scale
    local Camera = workspace.CurrentCamera
    if Camera then
        Library:GiveSignal(Camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
            Scale.Scale = ViewportScale() * Library.DPIScale
        end))
    end

    if Info.Center ~= false then
        Main.Position = UDim2.new(0.5, -Width / 2, 0.5, -Height / 2)
    end

    -- topbar
    local TopBar = New("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 49),
        Parent = Main,
    })

    local Logo = New("Frame", {
        BackgroundColor3 = S.AccentColor,
        Position = UDim2.fromOffset(12, 9),
        Size = UDim2.fromOffset(30, 30),
        Parent = TopBar,
    })
    Corner(Logo, 8)
    New("UIGradient", {
        Color = ColorSequence.new(S.AccentColor, S.BlueColor),
        Rotation = 35,
        Parent = Logo,
    })

    local LogoText = Text(Logo, {
        Size = UDim2.fromScale(1, 1),
        Text = Title:sub(1, 1):upper(),
        TextSize = 17,
        TextXAlignment = Enum.TextXAlignment.Center,
        TextColor3 = Color3.new(1, 1, 1),
    })

    if Info.Icon ~= nil then
        local LogoIcon = Library:CreateIcon(Info.Icon, {
            AnchorPoint = Vector2.new(0.5, 0.5),
            ImageColor3 = Color3.new(1, 1, 1),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(20, 20),
            ZIndex = 2,
            Parent = Logo,
        })
        if LogoIcon then
            LogoText.Visible = false
        end
    end

    local TitleLabel = Text(TopBar, {
        Position = UDim2.fromOffset(52, HasSubtitle and 7 or 0),
        Size = HasSubtitle and UDim2.new(1, -300, 0, 17) or UDim2.new(1, -300, 1, 0),
        Text = Title,
        TextSize = 15,
        TextTruncate = Enum.TextTruncate.AtEnd,
    })

    local SubtitleLabel
    if HasSubtitle then
        SubtitleLabel = Text(TopBar, {
            Position = UDim2.fromOffset(52, 25),
            Size = UDim2.new(1, -300, 0, 13),
            Text = Subtitle,
            TextSize = 9,
            TextColor3 = S.MutedColor,
            TextTruncate = Enum.TextTruncate.AtEnd,
        })
        Bind(SubtitleLabel, { TextColor3 = "MutedColor" })
    end

    local SearchFrame = New("Frame", {
        AnchorPoint = Vector2.new(1, 0.5),
        BackgroundColor3 = S.MainColor,
        Position = UDim2.new(1, -46, 0.5, 0),
        Size = UDim2.fromOffset(232, 30),
        Parent = TopBar,
    })
    Corner(SearchFrame, 4)
    Stroke(SearchFrame, S.OutlineColor)
    Bind(SearchFrame, { BackgroundColor3 = "MainColor" })

    local SearchIconHolder = New("Frame", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(10, 0),
        Size = UDim2.fromOffset(13, 30),
        Parent = SearchFrame,
    })
    local SearchIcon = Library:CreateIcon("search", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        ImageColor3 = S.MutedColor,
        ImageTransparency = 0.25,
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(13, 13),
        Parent = SearchIconHolder,
    })

    local SearchBox = New("TextBox", {
        BackgroundTransparency = 1,
        ClearTextOnFocus = false,
        FontFace = S.Font,
        PlaceholderColor3 = S.MutedColor,
        PlaceholderText = "Search",
        Position = UDim2.fromOffset(32, 0),
        Size = UDim2.new(1, -40, 1, 0),
        Text = "",
        TextColor3 = S.FontColor,
        TextSize = Library:ScaleText(11),
        Parent = SearchFrame,
    })
    SearchBox:SetAttribute("BoyfinityBaseTextSize", 11)
    Bind(SearchBox, { TextColor3 = "FontColor" })

    local MoveHolder = New("Frame", {
        AnchorPoint = Vector2.new(1, 0.5),
        BackgroundTransparency = 1,
        Position = UDim2.new(1, -12, 0.5, 0),
        Size = UDim2.fromOffset(26, 26),
        Parent = TopBar,
    })
    IconOrFallback("move", MoveHolder, {
        AnchorPoint = Vector2.new(0.5, 0.5),
        ImageColor3 = S.MutedColor,
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(15, 15),
    })

    Line(Main, 0).Position = UDim2.fromOffset(0, 48)

    -- sidebar
    local Sidebar = New("Frame", {
        BackgroundColor3 = S.SidebarColor,
        Position = UDim2.fromOffset(0, 49),
        Size = UDim2.new(0, SidebarWidth, 1, -69),
        Parent = Main,
    })
    Bind(Sidebar, { BackgroundColor3 = "SidebarColor" })

    local SidebarDivider = New("Frame", {
        BackgroundColor3 = S.OutlineColor,
        BorderSizePixel = 0,
        Position = UDim2.fromOffset(SidebarWidth, 49),
        Size = UDim2.new(0, 1, 1, -69),
        Parent = Main,
    })
    Bind(SidebarDivider, { BackgroundColor3 = "OutlineColor" })

    local Tabs = New("ScrollingFrame", {
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        CanvasSize = UDim2.fromOffset(0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollBarThickness = 0,
        Size = UDim2.fromScale(1, 1),
        Parent = Sidebar,
    })
    List(Tabs, 0)
    Pad(Tabs, 0, 0, 6, 6)

    -- content
    local Content = New("Frame", {
        BackgroundColor3 = S.ContentColor,
        ClipsDescendants = true,
        Position = UDim2.fromOffset(SidebarWidth + 1, 49),
        Size = UDim2.new(1, -SidebarWidth - 1, 1, -69),
        Parent = Main,
    })
    Bind(Content, { BackgroundColor3 = "ContentColor" })
    Pad(Content, 6, 6, 6, 6)

    local TabHolder = New("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        Parent = Content,
    })

    -- footer
    local FooterBar = New("Frame", {
        AnchorPoint = Vector2.new(0, 1),
        BackgroundColor3 = S.SidebarColor,
        Position = UDim2.fromScale(0, 1),
        Size = UDim2.new(1, 0, 0, 20),
        Parent = Main,
    })
    Bind(FooterBar, { BackgroundColor3 = "SidebarColor" })

    local FooterLine = New("Frame", {
        AnchorPoint = Vector2.new(0, 1),
        BackgroundColor3 = S.OutlineColor,
        Position = UDim2.new(0, 0, 1, -20),
        Size = UDim2.new(1, 0, 0, 1),
        Parent = Main,
    })
    Bind(FooterLine, { BackgroundColor3 = "OutlineColor" })

    local FooterLabel = Text(FooterBar, {
        Position = UDim2.fromOffset(8, 0),
        Size = UDim2.new(1, -40, 1, 0),
        Text = Footer,
        TextSize = 9,
        TextColor3 = S.MutedColor,
    })
    Bind(FooterLabel, { TextColor3 = "MutedColor" })

    local GripHolder = New("Frame", {
        AnchorPoint = Vector2.new(1, 0.5),
        BackgroundTransparency = 1,
        Position = UDim2.new(1, -8, 0.5, 0),
        Size = UDim2.fromOffset(10, 10),
        Parent = FooterBar,
    })
    IconOrFallback("move-diagonal-2", GripHolder, {
        AnchorPoint = Vector2.new(0.5, 0.5),
        ImageColor3 = S.MutedColor,
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromScale(1, 1),
    })

    MakeDraggable(Main, TopBar)

    -- resize
    if Info.Resizable ~= false then
        local ResizeButton = New("TextButton", {
            AnchorPoint = Vector2.new(1, 1),
            AutoButtonColor = false,
            BackgroundTransparency = 1,
            Position = UDim2.fromScale(1, 1),
            Size = UDim2.fromOffset(18, 18),
            Text = "",
            ZIndex = 5,
            Parent = Main,
        })

        local Resizing = false
        local StartMouse, StartSize

        ResizeButton.InputBegan:Connect(function(Input)
            if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
                Resizing = true
                StartMouse = UserInputService:GetMouseLocation()
                StartSize = Main.AbsoluteSize / Scale.Scale
            end
        end)
        Library:GiveSignal(UserInputService.InputChanged:Connect(function(Input)
            if not Resizing then
                return
            end
            if Input.UserInputType ~= Enum.UserInputType.MouseMovement and Input.UserInputType ~= Enum.UserInputType.Touch then
                return
            end
            local Delta = (UserInputService:GetMouseLocation() - StartMouse) / Scale.Scale
            Main.Size = UDim2.fromOffset(
                math.max(480, StartSize.X + Delta.X),
                math.max(320, StartSize.Y + Delta.Y)
            )
        end))
        Library:GiveSignal(UserInputService.InputEnded:Connect(function(Input)
            if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
                Resizing = false
            end
        end))
    end

    -- keybind menu
    local KeybindFrame, KeybindContainer = Library:AddDraggableMenu("Keybinds")
    KeybindFrame.AnchorPoint = Vector2.new(0, 0.5)
    KeybindFrame.Position = UDim2.new(0, 6, 0.5, 0)
    KeybindFrame.Visible = false
    Library.KeybindFrame = KeybindFrame
    Library.KeybindContainer = KeybindContainer
    Library.KeybindMenuContainer = KeybindContainer
    Library.KeybindMenu = {
        Frame = KeybindFrame,
        Container = KeybindContainer,
        Collapsed = false,
        SetCollapsed = function(_, Collapsed)
            KeybindContainer.Visible = not Collapsed
            Library.KeybindMenu.Collapsed = Collapsed == true
        end,
        ToggleCollapsed = function(self)
            self:SetCollapsed(not self.Collapsed)
        end,
        SetVisible = function(_, Visible)
            KeybindFrame.Visible = Visible ~= false
        end,
        SetVisibilityControl = function()
            return
        end,
        SetSettingsOpen = function()
            return
        end,
    }

    local Window = {
        MainFrame = Main,
        TopBar = TopBar,
        Sidebar = Sidebar,
        SidebarDivider = SidebarDivider,
        Tabs = Tabs,
        Content = Content,
        TabHolder = TabHolder,
        Footer = FooterBar,
        FooterLabel = FooterLabel,
        Scale = Scale,
        Tabs_ = {},
        ActiveTab = nil,
        Dialogs = {},
        KeybindMenu = Library.KeybindMenu,
        Options = Library.Options,
        Toggles = Library.Toggles,
        SearchBox = SearchBox,
        TitleLabel = TitleLabel,
        SubtitleLabel = SubtitleLabel,
    }
    Library.Window = Window

    local MobileButton
    if Library.IsMobile and Info.ShowMobileButtons ~= false then
        local IsRight = string.lower(tostring(Info.MobileButtonsSide or "Left")) == "right"

        MobileButton = New("TextButton", {
            AnchorPoint = Vector2.new(IsRight and 1 or 0, 0.5),
            AutoButtonColor = false,
            BackgroundColor3 = S.AccentColor,
            Position = UDim2.new(IsRight and 1 or 0, IsRight and -12 or 12, 0.5, 0),
            Size = UDim2.fromOffset(44, 44),
            Text = "",
            ZIndex = 250,
            Parent = ScreenGui,
        })
        Corner(MobileButton, 12)
        Stroke(MobileButton, S.OutlineColor)
        Bind(MobileButton, { BackgroundColor3 = "AccentColor" })

        local MobileIcon = Library:CreateIcon(Info.Icon, {
            AnchorPoint = Vector2.new(0.5, 0.5),
            ImageColor3 = Color3.new(1, 1, 1),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(24, 24),
            ZIndex = 251,
            Parent = MobileButton,
        })
        if not MobileIcon then
            Text(MobileButton, {
                Size = UDim2.fromScale(1, 1),
                Text = tostring(Title):sub(1, 1):upper(),
                TextSize = 16,
                TextXAlignment = Enum.TextXAlignment.Center,
                TextColor3 = Color3.new(1, 1, 1),
                ZIndex = 251,
            })
        end

        MobileButton.Activated:Connect(function()
            Library:ToggleWindow()
        end)

        Window.MobileButton = MobileButton
    end

    function Window:SetMobileButtonVisible(Visible)
        if MobileButton then
            MobileButton.Visible = Visible ~= false
        end
    end

    function Window:ChangeTitle(NewTitle)
        TitleLabel.Text = tostring(NewTitle or "")
        LogoText.Text = tostring(NewTitle or "?"):sub(1, 1):upper()
    end

    function Window:SetFooter(NewFooter)
        FooterLabel.Text = tostring(NewFooter or "")
    end

    function Window:SetCornerRadius(NewRadius)
        Library.CornerRadius = NewRadius
        Corner(Main, NewRadius)
    end

    function Window:SetSidebarWidth(NewWidth)
        Sidebar.Size = UDim2.new(0, NewWidth, 1, -69)
        SidebarDivider.Position = UDim2.fromOffset(NewWidth, 49)
        Content.Position = UDim2.fromOffset(NewWidth + 1, 49)
        Content.Size = UDim2.new(1, -NewWidth - 1, 1, -69)
    end

    function Window:SetAnimations()
        return
    end

    function Window:ShowTabInfo()
        return
    end

    function Window:HideTabInfo()
        return
    end

    function Window:AddTab(Name, IconName, Description)
        local Button = New("TextButton", {
            AutoButtonColor = false,
            BackgroundColor3 = S.AccentColor,
            BackgroundTransparency = 1,
            LayoutOrder = #Window.Tabs_ + 1,
            Size = UDim2.new(1, 0, 0, 36),
            Text = "",
            Parent = Tabs,
        })

        local Highlight = New("Frame", {
            BackgroundColor3 = S.AccentColor,
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(8, 0),
            Size = UDim2.new(1, -16, 1, 0),
            Parent = Button,
        })
        Corner(Highlight, 4)
        Bind(Highlight, { BackgroundColor3 = "AccentColor" })

        local Indicator = New("Frame", {
            AnchorPoint = Vector2.new(0, 0.5),
            BackgroundColor3 = S.AccentColor,
            BackgroundTransparency = 1,
            Position = UDim2.new(0, 0, 0.5, 0),
            Size = UDim2.fromOffset(2, 20),
            Parent = Button,
        })
        Pill(Indicator)
        Bind(Indicator, { BackgroundColor3 = "AccentColor" })

        local IconHolder = New("Frame", {
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(14, 0),
            Size = UDim2.fromOffset(15, 36),
            Parent = Button,
        })
        local TabIcon
        if IconName then
            TabIcon = Library:CreateIcon(IconName, {
                AnchorPoint = Vector2.new(0.5, 0.5),
                ImageColor3 = S.MutedColor,
                Position = UDim2.fromScale(0.5, 0.5),
                Size = UDim2.fromOffset(15, 15),
                Parent = IconHolder,
            })
        end
        if not TabIcon then
            TabIcon = FallbackIcon(IconHolder, 8)
        end

        local Label = Text(Button, {
            Position = UDim2.fromOffset(38, 0),
            Size = UDim2.new(1, -46, 1, 0),
            Text = tostring(Name or "Tab"),
            TextSize = 12,
            TextColor3 = S.MutedColor,
        })
        Bind(Label, { TextColor3 = "MutedColor" })

        local Container = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            Visible = false,
            Parent = TabHolder,
        })

        local Warning = New("Frame", {
            BackgroundColor3 = S.RedColor,
            BackgroundTransparency = 0.86,
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            Visible = false,
            ZIndex = 4,
            Parent = Container,
        })
        Corner(Warning, 4)
        Stroke(Warning, S.RedColor)
        Pad(Warning, 8, 8, 6, 6)
        List(Warning, 2)

        local WarningTitle = Text(Warning, {
            AutomaticSize = Enum.AutomaticSize.Y,
            Size = UDim2.new(1, 0, 0, 0),
            Text = "WARNING",
            TextSize = 10,
            TextColor3 = S.RedColor,
            TextWrapped = true,
        })
        local WarningText = Text(Warning, {
            AutomaticSize = Enum.AutomaticSize.Y,
            Size = UDim2.new(1, 0, 0, 0),
            Text = "",
            TextSize = 10,
            TextWrapped = true,
        })

        local Left = New("ScrollingFrame", {
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            CanvasSize = UDim2.fromOffset(0, 0),
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            Position = UDim2.fromOffset(0, 0),
            ScrollBarThickness = 2,
            ScrollBarImageColor3 = S.OutlineColor,
            Size = UDim2.new(0.5, -3, 1, 0),
            Parent = Container,
        })
        List(Left, 6)

        local Right = New("ScrollingFrame", {
            AnchorPoint = Vector2.new(1, 0),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            CanvasSize = UDim2.fromOffset(0, 0),
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            Position = UDim2.fromScale(1, 0),
            ScrollBarThickness = 2,
            ScrollBarImageColor3 = S.OutlineColor,
            Size = UDim2.new(0.5, -3, 1, 0),
            Parent = Container,
        })
        List(Right, 6)

        local Tab = {
            Type = "Tab",
            Name = Name,
            Button = Button,
            Label = Label,
            Icon = TabIcon,
            Indicator = Indicator,
            Highlight = Highlight,
            Container = Container,
            Left = Left,
            Right = Right,
            Groupboxes = {},
            Tabboxes = {},
            Window = Window,
        }

        function Tab:AddGroupbox(Info)
            Info = Info or {}
            local Side = Info.Side or 1
            if typeof(Side) == "string" then
                Side = string.lower(Side) == "right" and 2 or 1
            end
            local Box = MakeGroupbox(Side == 2 and Right or Left, Info)
            table.insert(Tab.Groupboxes, Box)
            return Box
        end

        function Tab:AddLeftGroupbox(GroupName, GroupIcon, GroupDescription)
            return Tab:AddGroupbox({ Side = "Left", Name = GroupName, IconName = GroupIcon, Description = GroupDescription })
        end

        function Tab:AddRightGroupbox(GroupName, GroupIcon, GroupDescription)
            return Tab:AddGroupbox({ Side = "Right", Name = GroupName, IconName = GroupIcon, Description = GroupDescription })
        end

        function Tab:AddLeftTabbox()
            local Tabbox = MakeTabbox(Left)
            table.insert(Tab.Tabboxes, Tabbox)
            return Tabbox
        end

        function Tab:AddRightTabbox()
            local Tabbox = MakeTabbox(Right)
            table.insert(Tab.Tabboxes, Tabbox)
            return Tabbox
        end

        function Tab:AddTabbox(Info)
            Info = Info or {}
            local Side = Info.Side or 1
            if typeof(Side) == "string" then
                Side = string.lower(Side) == "right" and 2 or 1
            end
            local Tabbox = MakeTabbox(Side == 2 and Right or Left)
            table.insert(Tab.Tabboxes, Tabbox)
            return Tabbox
        end

        function Tab:UpdateWarningBox(Info)
            Info = Info or {}
            local Visible = Info.Visible ~= false and (Info.Text ~= nil or Info.Title ~= nil)
            Warning.Visible = Visible
            WarningTitle.Text = tostring(Info.Title or "WARNING")
            WarningTitle.Visible = Info.Title ~= nil
            WarningText.Text = tostring(Info.Text or "")

            local function ApplyOffset()
                local Offset = 0
                if Visible then
                    Offset = Warning.AbsoluteSize.Y + 6
                end
                Left.Position = UDim2.fromOffset(0, Offset)
                Left.Size = UDim2.new(0.5, -3, 1, -Offset)
                Right.Position = UDim2.new(1, 0, 0, Offset)
                Right.Size = UDim2.new(0.5, -3, 1, -Offset)
            end

            ApplyOffset()
            task.defer(ApplyOffset)
        end

        function Tab:AddKeyBox(Callback)
            local Box = Tab:AddGroupbox({ Side = "Left", Name = "Key", IconName = "key" })
            local Input = Box:AddInput("__KeyBox", { Text = "Key", Placeholder = "Enter key" })
            Box:AddButton({
                Text = "Submit",
                Func = function()
                    local Accepted = false
                    if typeof(Callback) == "function" then
                        Accepted = Callback(Input.Value) == true
                    end
                    Library:Notify({
                        Title = "Key system",
                        Description = Accepted and "Key accepted." or "Invalid key.",
                        Time = 3,
                    })
                end,
            })
            return Box
        end

        function Tab:Show()
            if Window.ActiveTab == Tab then
                return
            end
            if Window.ActiveTab then
                Window.ActiveTab:Hide()
            end
            Window.ActiveTab = Tab
            Container.Visible = true
            TweenService:Create(Highlight, Library.TweenInfo, { BackgroundTransparency = 0.86 }):Play()
            TweenService:Create(Indicator, Library.TweenInfo, { BackgroundTransparency = 0 }):Play()
            Label.TextColor3 = S.FontColor
            if TabIcon and TabIcon:IsA("ImageLabel") then
                TabIcon.ImageColor3 = S.AccentColor
            end
        end

        function Tab:Hide()
            Container.Visible = false
            TweenService:Create(Highlight, Library.TweenInfo, { BackgroundTransparency = 1 }):Play()
            TweenService:Create(Indicator, Library.TweenInfo, { BackgroundTransparency = 1 }):Play()
            Label.TextColor3 = S.MutedColor
            if TabIcon and TabIcon:IsA("ImageLabel") then
                TabIcon.ImageColor3 = S.MutedColor
            end
            if Window.ActiveTab == Tab then
                Window.ActiveTab = nil
            end
        end

        function Tab:SetVisible(Visible)
            Button.Visible = Visible ~= false
        end

        Button.MouseButton1Click:Connect(function()
            Tab:Show()
        end)
        Button.MouseEnter:Connect(function()
            if Window.ActiveTab ~= Tab then
                Label.TextColor3 = Color3.fromRGB(200, 200, 212)
            end
        end)
        Button.MouseLeave:Connect(function()
            if Window.ActiveTab ~= Tab then
                Label.TextColor3 = S.MutedColor
            end
        end)

        table.insert(Library.Tabs, Tab)
        table.insert(Window.Tabs_, Tab)

        if #Window.Tabs_ == 1 then
            Tab:Show()
        end

        return Tab
    end

    function Window:AddKeyTab(Name, IconName)
        return Window:AddTab(Name or "Key System", IconName or "key")
    end

    function Window:AddDialog(Idx, DialogInfo)
        DialogInfo = DialogInfo or {}

        local Overlay = New("Frame", {
            BackgroundColor3 = Color3.new(0, 0, 0),
            BackgroundTransparency = 0.45,
            Size = UDim2.fromScale(1, 1),
            Visible = true,
            ZIndex = 300,
            Parent = ScreenGui,
        })

        local Card = New("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = S.BackgroundColor,
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(360, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            ZIndex = 301,
            Parent = Overlay,
        })
        Corner(Card, 6)
        Stroke(Card, S.OutlineColor)
        Bind(Card, { BackgroundColor3 = "BackgroundColor" })
        Pad(Card, 14, 14, 12, 12)
        List(Card, 8)

        local TitleLabel = Text(Card, {
            AutomaticSize = Enum.AutomaticSize.Y,
            LayoutOrder = 0,
            Size = UDim2.new(1, 0, 0, 0),
            Text = tostring(DialogInfo.Title or "Dialog"),
            TextSize = 13,
            TextWrapped = true,
        })

        local DescLabel = Text(Card, {
            AutomaticSize = Enum.AutomaticSize.Y,
            LayoutOrder = 1,
            Size = UDim2.new(1, 0, 0, 0),
            Text = tostring(DialogInfo.Description or ""),
            TextSize = 11,
            TextColor3 = S.MutedColor,
            TextWrapped = true,
        })
        Bind(DescLabel, { TextColor3 = "MutedColor" })

        local Body = New("Frame", {
            BackgroundTransparency = 1,
            LayoutOrder = 2,
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            Parent = Card,
        })
        List(Body, 4)

        local Dialog = {
            Type = "Groupbox",
            Holder = Card,
            Container = Body,
            Body = Body,
            Elements = {},
            Visible = true,
            Collapsed = false,
            Overlay = Overlay,
            Frame = Card,
        }
        GroupboxAPI(Dialog)

        local Buttons = New("Frame", {
            BackgroundTransparency = 1,
            LayoutOrder = 3,
            Size = UDim2.new(1, 0, 0, 26),
            Parent = Card,
        })
        List(Buttons, 6, true, Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Center)

        local function Close()
            Overlay:Destroy()
        end

        local FooterButtons = DialogInfo.FooterButtons or {}
        local Ordered = {}
        for Key, Data in FooterButtons do
            table.insert(Ordered, { Key = Key, Data = Data })
        end
        table.sort(Ordered, function(A, B)
            return (A.Data.Order or 0) < (B.Data.Order or 0)
        end)

        for _, Entry in Ordered do
            local Data = Entry.Data
            local Button = New("TextButton", {
                AutoButtonColor = false,
                BackgroundColor3 = if Data.Variant == "Primary" then S.AccentColor else S.MainColor,
                Size = UDim2.fromOffset(0, 26),
                AutomaticSize = Enum.AutomaticSize.X,
                Text = "",
                Parent = Buttons,
            })
            Corner(Button, 3)
            Stroke(Button, if Data.Variant == "Primary" then S.AccentColor else S.OutlineColor)
            Pad(Button, 12, 12, 0, 0)

            local Label = Text(Button, {
                Size = UDim2.fromScale(1, 1),
                Text = tostring(Data.Title or Entry.Key),
                TextSize = 10,
                TextXAlignment = Enum.TextXAlignment.Center,
            })

            Button.MouseButton1Click:Connect(function()
                SafeCallback(Data.Callback)
                if DialogInfo.AutoDismiss ~= false then
                    Close()
                end
            end)
        end

        if DialogInfo.OutsideClickDismiss ~= false then
            local Catcher = New("TextButton", {
                AutoButtonColor = false,
                BackgroundTransparency = 1,
                Size = UDim2.fromScale(1, 1),
                Text = "",
                ZIndex = 300,
                Parent = Overlay,
            })
            Catcher.MouseButton1Click:Connect(Close)
            Card.ZIndex = 301
        end

        function Dialog:Close()
            Close()
        end

        function Dialog:Dismiss()
            Close()
        end

        function Dialog:Show()
            Overlay.Visible = true
        end

        Window.Dialogs[Idx] = Dialog
        Library.Dialogues = Window.Dialogs
        return Dialog
    end

    -- search
    SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
        local Query = string.lower(SearchBox.Text)
        for _, Tab in Window.Tabs_ do
            local TabMatch = Query == "" or string.find(string.lower(tostring(Tab.Name)), Query, 1, true) ~= nil
            local AnyVisible = false

            for _, Box in Tab.Groupboxes do
                local BoxMatch = TabMatch or string.find(string.lower(tostring(Box.TitleLabel.Text)), Query, 1, true) ~= nil
                local BoxVisible = false

                for _, Element in Box.Elements do
                    local TextValue = Element.FilterText or ""
                    local Match = Query == "" or BoxMatch or string.find(string.lower(TextValue), Query, 1, true) ~= nil
                    Element.Holder.Visible = Match and Element.UserVisible ~= false
                    if Match then
                        BoxVisible = true
                    end
                end

                if #Box.Elements == 0 then
                    BoxVisible = Query == ""
                end

                Box.Holder.Visible = BoxVisible
                if BoxVisible then
                    AnyVisible = true
                end
            end

            Tab:SetVisible(Query == "" or AnyVisible)
        end

        if Query ~= "" then
            for _, Tab in Window.Tabs_ do
                if Tab.Button.Visible then
                    Tab:Show()
                    break
                end
            end
        end
    end)

    return Window
end

--// loading \\--

function Library:CreateLoading(Info)
    Info = Info or {}

    local Overlay = New("Frame", {
        BackgroundColor3 = Color3.new(0, 0, 0),
        BackgroundTransparency = 0.35,
        Size = UDim2.fromScale(1, 1),
        ZIndex = 400,
        Parent = ScreenGui,
    })

    local Card = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = S.BackgroundColor,
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(450, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        ZIndex = 401,
        Parent = Overlay,
    })
    Corner(Card, 6)
    Stroke(Card, S.OutlineColor)
    Bind(Card, { BackgroundColor3 = "BackgroundColor" })
    Pad(Card, 18, 18, 18, 18)
    List(Card, 10)

    local Header = New("Frame", {
        BackgroundTransparency = 1,
        LayoutOrder = 0,
        Size = UDim2.new(1, 0, 0, 30),
        Parent = Card,
    })
    List(Header, 10, true, nil, Enum.VerticalAlignment.Center)

    local IconHolder = New("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(30, 30),
        Parent = Header,
    })
    if Info.Icon then
        Library:CreateIcon(Info.Icon, { Size = UDim2.fromScale(1, 1), Parent = IconHolder })
    else
        FallbackIcon(IconHolder, 10)
    end

    local TitleLabel = Text(Header, {
        AutomaticSize = Enum.AutomaticSize.X,
        Size = UDim2.new(0, 0, 1, 0),
        Text = tostring(Info.Title or "boyfinityUI"),
        TextSize = 14,
    })

    local Message = Text(Card, {
        LayoutOrder = 1,
        Size = UDim2.new(1, 0, 0, 16),
        Text = "Initializing...",
        TextSize = 11,
    })

    local Description = Text(Card, {
        LayoutOrder = 2,
        Size = UDim2.new(1, 0, 0, 14),
        Text = "",
        TextSize = 10,
        TextColor3 = S.MutedColor,
    })
    Bind(Description, { TextColor3 = "MutedColor" })

    local Track = New("Frame", {
        BackgroundColor3 = S.OutlineColor,
        LayoutOrder = 3,
        Size = UDim2.new(1, 0, 0, 4),
        Parent = Card,
    })
    Pill(Track)
    Bind(Track, { BackgroundColor3 = "OutlineColor" })

    local Fill = New("Frame", {
        BackgroundColor3 = S.AccentColor,
        Size = UDim2.fromScale(0, 1),
        Parent = Track,
    })
    Pill(Fill)
    Bind(Fill, { BackgroundColor3 = "AccentColor" })

    local TotalSteps = math.max(1, tonumber(Info.TotalSteps) or 1)
    local CurrentStep = 0

    local Sidebar = New("Frame", {
        BackgroundColor3 = S.MainColor,
        LayoutOrder = 4,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Visible = false,
        Parent = Card,
    })
    Corner(Sidebar, 4)
    Stroke(Sidebar, S.OutlineColor)
    Bind(Sidebar, { BackgroundColor3 = "MainColor" })
    Pad(Sidebar, 10, 10, 10, 10)
    List(Sidebar, 4)

    function Sidebar:AddLabel(TextValue, Wrapped)
        local Label = Text(Sidebar, {
            AutomaticSize = Enum.AutomaticSize.Y,
            Size = UDim2.new(1, 0, 0, 0),
            Text = tostring(TextValue or ""),
            TextSize = 10,
            TextWrapped = Wrapped == true,
            TextColor3 = S.MutedColor,
        })
        Bind(Label, { TextColor3 = "MutedColor" })
        return Label
    end

    local Api = { Frame = Card, Overlay = Overlay, Sidebar = Sidebar }

    function Api:SetTitle(NewTitle)
        TitleLabel.Text = tostring(NewTitle or "")
    end

    function Api:SetMessage(NewMessage)
        Message.Text = tostring(NewMessage or "")
    end

    function Api:SetDescription(NewDescription)
        Description.Text = tostring(NewDescription or "")
    end

    function Api:SetTotalSteps(NewTotal)
        TotalSteps = math.max(1, tonumber(NewTotal) or 1)
        Api:SetCurrentStep(CurrentStep)
    end

    function Api:SetCurrentStep(Step)
        CurrentStep = math.clamp(tonumber(Step) or 0, 0, TotalSteps)
        Fill.Size = UDim2.fromScale(CurrentStep / TotalSteps, 1)
    end

    local ErrorFrame = New("Frame", {
        BackgroundTransparency = 1,
        LayoutOrder = 5,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Visible = false,
        Parent = Card,
    })
    List(ErrorFrame, 6)

    local ErrorMessage = Text(ErrorFrame, {
        AutomaticSize = Enum.AutomaticSize.Y,
        Size = UDim2.new(1, 0, 0, 0),
        Text = "",
        TextSize = 10,
        TextColor3 = S.RedColor,
        TextWrapped = true,
    })

    local ErrorButtons = New("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 26),
        Parent = ErrorFrame,
    })
    List(ErrorButtons, 6, true, nil, Enum.VerticalAlignment.Center)

    function Api:ShowErrorPage(Visible)
        ErrorFrame.Visible = Visible == true
        Message.Visible = Visible ~= true
        Description.Visible = Visible ~= true
        Track.Visible = Visible ~= true
    end

    function Api:SetErrorMessage(MessageText)
        ErrorMessage.Text = tostring(MessageText or "")
    end

    function Api:SetErrorButtons(Buttons)
        for _, Child in ErrorButtons:GetChildren() do
            if Child:IsA("TextButton") then
                Child:Destroy()
            end
        end

        for _, Data in Buttons or {} do
            local Button = New("TextButton", {
                AutoButtonColor = false,
                BackgroundColor3 = if Data.Variant == "Primary" then S.AccentColor else S.MainColor,
                Size = UDim2.fromOffset(0, 26),
                AutomaticSize = Enum.AutomaticSize.X,
                Text = "",
                Parent = ErrorButtons,
            })
            Corner(Button, 3)
            Stroke(Button, if Data.Variant == "Primary" then S.AccentColor else S.OutlineColor)
            Pad(Button, 12, 12, 0, 0)
            Text(Button, {
                Size = UDim2.fromScale(1, 1),
                Text = tostring(Data.Title or "OK"),
                TextSize = 10,
                TextXAlignment = Enum.TextXAlignment.Center,
            })
            Button.MouseButton1Click:Connect(function()
                SafeCallback(Data.Callback)
            end)
        end
    end

    function Api:ShowSidebarPage(Visible)
        Sidebar.Visible = Visible == true
        Description.Visible = Visible ~= true
    end

    function Api:Finish()
        TweenService:Create(Overlay, Library.TweenInfo, { BackgroundTransparency = 1 }):Play()
        task.delay(0.2, function()
            Overlay:Destroy()
        end)
    end

    Api.Destroy = Api.Finish

    return Api
end

--// config \\--

local function SerializeValue(Option)
    if Option.Type == "ColorPicker" then
        local Color = Option.Value
        return { __type = "Color3", R = Color.R, G = Color.G, B = Color.B }
    end
    return Option.Value
end

local function DeserializeValue(Option, Value)
    if Option.Type == "ColorPicker" and typeof(Value) == "table" and Value.__type == "Color3" then
        return Color3.new(Value.R, Value.G, Value.B)
    end
    return Value
end

function Library:GetConfig()
    local Data = { Options = {}, Toggles = {} }
    for Index, Option in Library.Options do
        Data.Options[Index] = SerializeValue(Option)
    end
    for Index, Option in Library.Toggles do
        Data.Toggles[Index] = SerializeValue(Option)
    end
    return Data
end

function Library:ApplyConfig(Data)
    if typeof(Data) ~= "table" then
        return false
    end

    local SavedOptions = Data.Options or {}
    local SavedToggles = Data.Toggles or {}

    for Index, Value in SavedOptions do
        local Option = Library.Options[Index]
        if Option and Option.SetValue then
            Option:SetValue(DeserializeValue(Option, Value), true)
        end
    end

    for Index, Value in SavedToggles do
        local Option = Library.Toggles[Index]
        if Option and Option.SetValue then
            Option:SetValue(Value, true)
        end
    end

    return true
end

function Library:SetConfigFolder(Folder)
    Folder = tostring(Folder or "boyfinityUI"):match("^%s*(.-)%s*$")
    if Folder == "" then
        Folder = "boyfinityUI"
    end
    -- Normalize trailing and leading slashes
    Folder = Folder:gsub("\\", "/"):gsub("^/+", ""):gsub("/+$", "")
    if Folder == "" then
        Folder = "boyfinityUI"
    end
    Library.ConfigFolder = Folder
    return Library.ConfigFolder
end

Library.ConfigFolder = "boyfinityUI"
Library.LastConfigError = nil

local function UseFileStorage()
    return writefile ~= nil and readfile ~= nil and isfile ~= nil and isfolder ~= nil and listfiles ~= nil and makefolder ~= nil and delfile ~= nil
end

local function ConfigStore()
    if not getgenv then
        return nil
    end
    local All = getgenv().boyfinityUI_Configs
    if typeof(All) ~= "table" then
        All = {}
        getgenv().boyfinityUI_Configs = All
    end
    local Store = All[Library.ConfigFolder]
    if typeof(Store) ~= "table" then
        Store = {}
        All[Library.ConfigFolder] = Store
    end
    return Store
end

local function AutoloadStore()
    if not getgenv then
        return nil
    end
    local All = getgenv().boyfinityUI_Autoload
    if typeof(All) ~= "table" then
        All = {}
        getgenv().boyfinityUI_Autoload = All
    end
    return All
end

local function ConfigPath(Name)
    return Library.ConfigFolder .. "/" .. tostring(Name) .. ".json"
end

local function AutoloadPath()
    return Library.ConfigFolder .. "/autoload.txt"
end

local function EnsureConfigFolder()
    if UseFileStorage() then
        local Parts = Library.ConfigFolder:split("/")
        local Current = ""
        for _, Part in Parts do
            if Part ~= "" then
                Current = (Current == "" and Part) or (Current .. "/" .. Part)
                if not isfolder(Current) then
                    pcall(makefolder, Current)
                end
            end
        end
    end
end

local RefreshConfigLists

function Library:SaveConfig(Name)
    Name = Name or "default"
    Library.LastConfigError = nil

    local Ok, Encoded = pcall(function()
        return HttpService:JSONEncode(Library:GetConfig())
    end)
    if not Ok then
        Library.LastConfigError = tostring(Encoded)
        return false, Encoded
    end

    if UseFileStorage() then
        EnsureConfigFolder()
        local Success, Err = pcall(writefile, ConfigPath(Name), Encoded)
        if not Success then
            Library.LastConfigError = tostring(Err)
            return false, Err
        end
        RefreshConfigLists(Name)
        return true
    end

    local Store = ConfigStore()
    if not Store then
        Library.LastConfigError = "no config storage available"
        return false, Library.LastConfigError
    end

    Store[Name] = Encoded
    RefreshConfigLists(Name)
    return true
end

function Library:LoadConfig(Name)
    Name = Name or "default"
    Library.LastConfigError = nil

    local Encoded
    if UseFileStorage() then
        if not isfile(ConfigPath(Name)) then
            Library.LastConfigError = "config not found"
            return false, Library.LastConfigError
        end
        local ReadOk, Content = pcall(readfile, ConfigPath(Name))
        if not ReadOk then
            Library.LastConfigError = tostring(Content)
            return false, Content
        end
        Encoded = Content
    else
        local Store = ConfigStore()
        Encoded = Store and Store[Name] or nil
    end

    if not Encoded then
        Library.LastConfigError = "config not found"
        return false, Library.LastConfigError
    end

    local Ok, Data = pcall(function()
        return HttpService:JSONDecode(Encoded)
    end)
    if not Ok then
        Library.LastConfigError = tostring(Data)
        return false, Data
    end

    return Library:ApplyConfig(Data)
end

function Library:ExportConfig()
    local Ok, Encoded = pcall(function()
        return HttpService:JSONEncode(Library:GetConfig())
    end)
    if Ok then
        return Encoded
    end
    return nil
end

function Library:ImportConfig(Encoded)
    Library.LastConfigError = nil
    if typeof(Encoded) ~= "string" or Encoded == "" then
        Library.LastConfigError = "empty string"
        return false, Library.LastConfigError
    end

    local Ok, Data = pcall(function()
        return HttpService:JSONDecode(Encoded)
    end)
    if not Ok then
        Library.LastConfigError = "invalid json"
        return false, Library.LastConfigError
    end

    if typeof(Data) ~= "table" then
        Library.LastConfigError = "invalid payload"
        return false, Library.LastConfigError
    end

    return Library:ApplyConfig(Data)
end

function Library:ListConfigs()
    local Out = {}

    if UseFileStorage() then
        if not isfolder(Library.ConfigFolder) then
            return Out
        end
        for _, Path in listfiles(Library.ConfigFolder) do
            local Name = tostring(Path):match("([^/\\]+)%.json$")
            if Name then
                table.insert(Out, Name)
            end
        end
    else
        local Store = ConfigStore()
        for Name in Store or {} do
            table.insert(Out, Name)
        end
    end

    table.sort(Out)
    return Out
end

RefreshConfigLists = function(Selected)
    for Idx, Option in Library.Options do
        if Idx == "ConfigList" and typeof(Option.Refresh) == "function" then
            pcall(function()
                Option:Refresh(Library:ListConfigs(), true)
                if Selected ~= nil and typeof(Option.SetValue) == "function" then
                    Option:SetValue(Selected, true)
                end
            end)
        end
    end
end

function Library:DeleteConfig(Name)
    if not Name then
        Library.LastConfigError = "invalid config name"
        return false, Library.LastConfigError
    end
    Library.LastConfigError = nil

    if UseFileStorage() then
        local Ok, Err = pcall(delfile, ConfigPath(Name))
        if not Ok then
            Library.LastConfigError = tostring(Err)
            return false, Err
        end
        RefreshConfigLists()
        return true
    end

    local Store = ConfigStore()
    if not Store or Store[Name] == nil then
        Library.LastConfigError = "config not found"
        return false, Library.LastConfigError
    end

    Store[Name] = nil
    RefreshConfigLists()
    return true
end

local function NormalizeConfigName(Name)
    Name = tostring(Name or ""):match("^%s*(.-)%s*$")
    if Name == "" or string.lower(Name) == "none" then
        return nil
    end
    return Name
end

function Library:SetAutoload(Name)
    Name = NormalizeConfigName(Name)
    Library.LastConfigError = nil

    if not Name then
        Library.LastConfigError = "invalid config name"
        return false, Library.LastConfigError
    end

    local Store = AutoloadStore()
    if Store then
        Store[Library.ConfigFolder] = Name
    end

    if UseFileStorage() then
        EnsureConfigFolder()
        local Ok, Err = pcall(writefile, AutoloadPath(), Name)
        if not Ok then
            Library.LastConfigError = tostring(Err)
            return false, Err
        end
    end

    return true
end

function Library:GetAutoload()
    if UseFileStorage() and isfile(AutoloadPath()) then
        local Ok, Content = pcall(readfile, AutoloadPath())
        if Ok and Content then
            local Name = NormalizeConfigName(Content)
            if Name then
                return Name
            end
        end
    end

    local Store = AutoloadStore()
    if Store then
        return NormalizeConfigName(Store[Library.ConfigFolder])
    end
    return nil
end

function Library:ClearAutoload()
    Library.LastConfigError = nil

    local Store = AutoloadStore()
    if Store then
        Store[Library.ConfigFolder] = nil
    end

    if UseFileStorage() and isfile(AutoloadPath()) then
        pcall(delfile, AutoloadPath())
    end
    return true
end

function Library:LoadAutoloadConfig()
    local Name = Library:GetAutoload()
    if not Name or Name == "" then
        return false, "no autoload"
    end
    return Library:LoadConfig(Name)
end

--// unload \\--

function Library:Unload()
    if Library.Unloaded then
        return
    end
    Library.Unloaded = true

    for _, Connection in Library.Signals do
        pcall(function()
            Connection:Disconnect()
        end)
    end
    Library.Signals = {}

    for _, Callback in Library.UnloadSignals do
        pcall(Callback)
    end
    Library.UnloadSignals = {}

    pcall(function()
        ScreenGui:Destroy()
    end)

    Library.ShowCustomCursor = false
    pcall(function()
        UserInputService.MouseIconEnabled = true
    end)

    for Index in Library.Options do
        Library.Options[Index] = nil
    end
    for Index in Library.Toggles do
        Library.Toggles[Index] = nil
    end

    Library.Tabs = {}
    Library.Registry = {}
end

--// color helpers \\--

function Library:GetBetterColor(Color, Add)
    local H, S, V = Color:ToHSV()
    return Color3.fromHSV(H, S, math.clamp(V + (Add or 0) / 255, 0, 1))
end

function Library:GetLighterColor(Color)
    return Color:Lerp(Color3.new(1, 1, 1), 0.25)
end

function Library:GetDarkerColor(Color)
    return Color:Lerp(Color3.new(0, 0, 0), 0.25)
end

--// cursor \\--

local CursorHolder = New("Frame", {
    BackgroundTransparency = 1,
    Size = UDim2.fromScale(1, 1),
    Visible = false,
    ZIndex = 999,
    Parent = ScreenGui,
})

local CrossHolder = New("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5),
    BackgroundTransparency = 1,
    Size = UDim2.fromOffset(20, 20),
    Parent = CursorHolder,
})

local CrossParts = {}
for Index = 1, 4 do
    local Part = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0,
        Size = if Index <= 2 then UDim2.fromOffset(1.5, 6) else UDim2.fromOffset(6, 1.5),
        Position = if Index == 1
            then UDim2.fromScale(0.5, 0.15)
            elseif Index == 2 then UDim2.fromScale(0.5, 0.85)
            elseif Index == 3 then UDim2.fromScale(0.15, 0.5)
            else UDim2.fromScale(0.85, 0.5),
        Parent = CrossHolder,
    })
    table.insert(CrossParts, Part)
end

local CursorIcon = New("ImageLabel", {
    AnchorPoint = Vector2.new(0.5, 0.5),
    BackgroundTransparency = 1,
    Image = "",
    Size = UDim2.fromOffset(24, 24),
    Visible = false,
    Parent = CursorHolder,
})

Library.Cursor = {}

function Library.Cursor:ChangeCrossColor(Color)
    for _, Part in CrossParts do
        Part.BackgroundColor3 = Color
    end
end

function Library.Cursor:ResetCross()
    Library.Cursor:ChangeCrossColor(Color3.new(1, 1, 1))
    CrossHolder.Visible = true
end

function Library.Cursor:ChangeIcon(Name)
    if Name == nil or Name == "" then
        return Library.Cursor:ResetIcon()
    end
    local Icon = Library:GetCustomIcon(Name)
    if not Icon then
        return
    end
    CursorIcon.Image = Icon.Url or Icon.Image
    CursorIcon.ImageRectOffset = Icon.ImageRectOffset or Vector2.zero
    CursorIcon.ImageRectSize = Icon.ImageRectSize or Vector2.zero
    CursorIcon.Visible = true
    CrossHolder.Visible = false
end

function Library.Cursor:ChangeIconColor(Color)
    CursorIcon.ImageColor3 = Color
end

function Library.Cursor:ChangeIconSize(Size)
    CursorIcon.Size = Size
end

function Library.Cursor:ResetIcon()
    CursorIcon.Image = ""
    CursorIcon.Visible = false
    CrossHolder.Visible = true
end

function Library.Cursor:ResetCursor()
    Library.Cursor:ResetCross()
    Library.Cursor:ResetIcon()
end

Library.Cursor.setCross = Library.Cursor.ChangeCrossColor
Library.Cursor.setIcon = Library.Cursor.ChangeIcon
Library.Cursor.setCursor = Library.Cursor.ChangeIcon

function Library:SetCustomCursor(Enabled)
    Library.ShowCustomCursor = Enabled ~= false
    pcall(function()
        UserInputService.MouseIconEnabled = not Library.ShowCustomCursor
    end)
    CursorHolder.Visible = Library.ShowCustomCursor and UserInputService.MouseEnabled
    return Library.ShowCustomCursor
end

Library:GiveSignal(RunService.RenderStepped:Connect(function()
    if not Library.ShowCustomCursor then
        return
    end
    local Enabled = UserInputService.MouseEnabled
    if CursorHolder.Visible ~= Enabled then
        CursorHolder.Visible = Enabled
    end
    if not Enabled then
        return
    end
    local Position = UserInputService:GetMouseLocation()
    CursorHolder.Position = UDim2.fromOffset(Position.X, Position.Y)
end))

--// misc surface \\--

function Library:SetFont(FontValue)
    local Face
    if typeof(FontValue) == "Font" then
        Face = FontValue
    elseif typeof(FontValue) == "EnumItem" then
        Face = Font.fromEnum(FontValue)
    elseif typeof(FontValue) == "string" then
        local Name = FontValue:match("Enum%.Font%.([%w_]+)") or FontValue
        local Ok, EnumValue = pcall(function()
            return Enum.Font[Name]
        end)
        if Ok and EnumValue then
            Face = Font.fromEnum(EnumValue)
        end
    end

    if not Face then
        return Library.Scheme.Font
    end

    Library.Scheme.Font = Face
    for _, Object in ScreenGui:GetDescendants() do
        if Object:IsA("TextLabel") or Object:IsA("TextBox") then
            Object.FontFace = Face
        end
    end
    return Face
end

function Library:SetFontSize(Size)
    Library.FontSize = math.clamp(tonumber(Size) or 12, 8, 24)
    for _, Object in ScreenGui:GetDescendants() do
        if Object:IsA("TextLabel") or Object:IsA("TextBox") then
            local BaseSize = Object:GetAttribute("BoyfinityBaseTextSize")
            if BaseSize then
                Object.TextSize = Library:ScaleText(BaseSize)
            end
        end
    end
    return Library.FontSize
end

function Library:SetDPIScale(Scale)
    Library.DPIScale = math.clamp(tonumber(Scale) or 1, 0.5, 2)
    if Library.ScaleObject then
        Library.ScaleObject.Scale = ViewportScale() * Library.DPIScale
    end
    return Library.DPIScale
end

function Library:SetMenuKey(Key)
    Library.MenuKey = tostring(Key or "RightShift")
    return Library.MenuKey
end

function Library:SetWindowVisible(Visible)
    Library.WindowVisible = Visible ~= false
    if not Library.WindowVisible then
        HideTooltip()
    end
    local Window = Library.Window
    if Window and Window.MainFrame then
        Window.MainFrame.Visible = Library.WindowVisible
    end
    return Library.WindowVisible
end

function Library:ToggleWindow()
    return Library:SetWindowVisible(not Library.WindowVisible)
end

function Library:SetIconModule(Module)
    Icons = Module
end

function Library:SetNotifySide(Side)
    NotifySide = Side or "Right"
    RefreshNotifyStack()
end

function Library:SetBackgroundImage()
    return
end

function Library:SetAlwaysOnTop()
    return
end

function Library:SetSnapping()
    return
end

function Library:SetWatermark(TextValue)
    TextValue = tostring(TextValue or Library.WatermarkText or "boyfinityUI")
    Library.WatermarkText = TextValue

    if not Library.Watermark then
        Library.Watermark = Library:AddDraggableLabel(TextValue)
        Library.Watermark.Frame.Position = UDim2.fromOffset(12, 12)
    else
        Library.Watermark:SetText(TextValue)
    end

    if Library.WatermarkVisible == false then
        Library.Watermark:SetVisible(false)
    end

    return Library.Watermark
end

function Library:RegisterWatermark(LabelApi)
    if not LabelApi or not LabelApi.SetVisible then
        return nil
    end

    Library.Watermark = LabelApi
    LabelApi:SetVisible(Library.WatermarkVisible ~= false)
    return LabelApi
end

function Library:SetWatermarkVisibility(Visible)
    Library.WatermarkVisible = Visible ~= false

    if not Library.Watermark then
        return false
    end

    Library.Watermark:SetVisible(Library.WatermarkVisible)
    return Library.WatermarkVisible
end

return Library

