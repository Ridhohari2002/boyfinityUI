-- boyfinityUI example
-- Set your hosted repo before loading:
-- getgenv().BoyfinityRepo = "https://raw.githubusercontent.com/<you>/<repo>/main/"

local Repo = getgenv().BoyfinityRepo or "https://raw.githubusercontent.com/Ridhohari2002/boyfinityUI/main/"
local Boyfinity = loadstring(game:HttpGet(Repo .. "init.lua"))()
local Library = Boyfinity.Library
local RunService = game:GetService("RunService")

local Window = Boyfinity:CreateWindow({
    Title = "boyfinityUI",
    Subtitle = "Example map",
    ConfigFolder = "boyfinityUI/Example",
    Icon = 120508213351603,
    Footer = "boyfinityUI v" .. Boyfinity.Version,
    Theme = "Boyfinity",
    Font = "Enum.Font.Gotham",
    FontSize = 12,
    NotifySide = "Right",
    ShowCustomCursor = true,
    ShowMobileButtons = true,
    MobileButtonsSide = "Left",
})

-- Overlay: watermark (draggable label, optional)
local Watermark = Library:SetWatermark("boyfinityUI")

local Frames, Elapsed, FPS = 0, 0, 60

RunService.RenderStepped:Connect(function(DT)
    Frames += 1
    Elapsed += DT
    if Elapsed >= 1 then
        FPS = Frames
        Frames = 0
        Elapsed = 0
    end
    Watermark:SetText(("boyfinityUI | %d fps"):format(FPS))
end)

local CombatTab = Window:AddTab("Combat", "crosshair")
local VisualsTab = Window:AddTab("Visuals", "eye")
local SettingsTab = Window:AddTab("Settings", "settings")

-- Combat
local Aimbot = CombatTab:AddLeftGroupbox("Aimbot", "crosshair")

Aimbot:AddToggle("AimbotEnabled", {
    Text = "Enable aimbot",
    Default = false,
    Tooltip = "Locks aim onto valid targets inside your FOV.",
})

Aimbot:AddSlider("AimbotFOV", {
    Text = "FOV",
    Default = 80,
    Min = 10,
    Max = 360,
    Rounding = 0,
    Tooltip = "Maximum target radius around the crosshair.",
})

Aimbot:AddDropdown("AimbotBone", {
    Text = "Hitbox",
    Values = { "Head", "Neck", "Chest", "Pelvis" },
    Default = "Head",
    Tooltip = "Body part targeted by aimbot.",
})

Aimbot:AddLabel("Aim key"):AddKeyPicker("AimbotKey", {
    Default = "MB2",
    Mode = "Hold",
    Tooltip = "Key used to activate aimbot.",
})

local Trigger = CombatTab:AddRightGroupbox("Triggerbot", "mouse-pointer-click")

Trigger:AddCheckbox("TriggerEnabled", {
    Text = "Enabled",
    Default = false,
    Tooltip = "Automatically fires when crosshair is on a target.",
})

Trigger:AddDropdown("TriggerDelay", {
    Text = "Delay",
    Values = { "0 ms", "60 ms", "120 ms", "180 ms" },
    Default = "120 ms",
    Tooltip = "Reaction delay before firing.",
})

-- Visuals
local ESP = VisualsTab:AddLeftGroupbox("Player ESP", "scan-eye")

ESP:AddToggle("ESPEnabled", {
    Text = "Enable ESP",
    Default = true,
    Tooltip = "Master toggle for player visuals.",
})

ESP:AddToggle("ESPNames", {
    Text = "Show names",
    Default = true,
    Tooltip = "Displays player names above characters.",
})

ESP:AddToggle("ESPBoxes", {
    Text = "Bounding boxes",
    Default = true,
    Tooltip = "Draws 2D boxes around players.",
})

ESP:AddLabel("Box color"):AddColorPicker("ESPColor", {
    Default = Color3.fromRGB(139, 92, 246),
    Tooltip = "Color used for ESP boxes and accents.",
})

-- Profile bar: identity + name sensor
local Profile = Window.ProfileBar

Profile:SetUser({
    Name = "mahi",
    Premium = true, -- false renders the FREE tag
})

Profile.NameSensor:OnChanged(function(Enabled)
    Boyfinity:Notify({
        Title = "Name sensor",
        Description = Enabled and "Names hidden." or "Names visible.",
        Time = 3,
    })
end)

-- Settings (required in every build)
local MenuBox = SettingsTab:AddLeftGroupbox("Menu", "menu")

MenuBox:AddToggle("MenuKeybindMenu", {
    Text = "Keybind menu",
    Default = false,
    Tooltip = "Shows or hides the floating keybind list.",
    Callback = function(Value)
        Library.KeybindMenu:SetVisible(Value)
        if Value then
            Library.KeybindMenu:SetCollapsed(false)
        end
    end,
})

MenuBox:AddToggle("MenuCursor", {
    Text = "Custom cursor",
    Default = true,
    Tooltip = "Replaces the system cursor while the menu is open.",
    Callback = function(Value)
        Boyfinity:SetCustomCursor(Value)
    end,
})

MenuBox:AddDropdown("MenuNotifySide", {
    Text = "Notification side",
    Values = { "Left", "Right" },
    Default = "Right",
    Tooltip = "Screen side where toast notifications appear.",
    Callback = function(Value)
        Library:SetNotifySide(Value)
    end,
})

MenuBox:AddSlider("MenuDPI", {
    Text = "DPI scale",
    Min = 50,
    Max = 150,
    Default = 100,
    Rounding = 0,
    Suffix = "%",
    Tooltip = "Scales the window size from 50% to 150%.",
    Callback = function(Value)
        Boyfinity:SetDPIScale(Value / 100)
    end,
})

local MenuBind = MenuBox:AddLabel("Menu bind"):AddKeyPicker("MenuKey", {
    Default = Library.MenuKey,
    Mode = "Toggle",
    Tooltip = "Key used to open and close the UI.",
})

MenuBind:OnChanged(function()
    Boyfinity:SetMenuKey(MenuBind.Value)
end)

MenuBox:AddToggle("MenuWatermark", {
    Text = "Show watermark",
    Default = true,
    Tooltip = "Shows or hides the floating watermark overlay.",
    Callback = function(Value)
        Library:SetWatermarkVisibility(Value)
    end,
})

local ThemesBox = SettingsTab:AddRightGroupbox("Themes", "palette")

ThemesBox:AddDropdown("ThemePreset", {
    Text = "Theme",
    Values = Boyfinity.ThemeNames,
    Default = "Boyfinity",
    Tooltip = "Switches the UI color preset.",
    Callback = function(Value)
        Boyfinity:SetTheme(Value)
    end,
})

ThemesBox:AddLabel("Accent"):AddColorPicker("ThemeAccent", {
    Default = Library.Scheme.AccentColor,
    Tooltip = "Overrides the accent color.",
    Callback = function(Color)
        Boyfinity:SetAccent(Color)
    end,
})

local ConfigBox = SettingsTab:AddRightGroupbox("Config", "save")

local function ConfigName()
    local Name = tostring(Boyfinity.Options.ConfigName.Value or ""):match("^%s*(.-)%s*$")
    if Name == "" or string.lower(Name) == "none" then
        return nil
    end
    return Name
end

local function ConfigNotify(Text)
    Boyfinity:Notify({ Title = "Config", Description = Text, Time = 3 })
end

ConfigBox:AddInput("ConfigName", {
    Text = "Config name",
    Default = "default",
    Placeholder = "default",
    Tooltip = "File name used when saving or loading a config.",
})

ConfigBox:AddDropdown("ConfigList", {
    Text = "Saved configs",
    Values = Boyfinity:ListConfigs(),
    Tooltip = "Select a saved config to fill the name input.",
    Callback = function(Value)
        Boyfinity.Options.ConfigName:SetValue(Value)
    end,
})

ConfigBox:AddButton({
    Text = "Save config",
    Tooltip = "Saves current settings under Config name.",
    Func = function()
        local Name = ConfigName()
        if not Name then
            ConfigNotify("Choose a config name first.")
            return
        end
        local Ok, Err = Boyfinity:SaveConfig(Name)
        ConfigNotify(Ok and ("Saved: " .. Name) or ("Save failed: " .. tostring(Err)))
    end,
})

ConfigBox:AddButton({
    Text = "Save as autoload",
    Tooltip = "Saves Config name and loads it automatically on start.",
    Func = function()
        local Name = ConfigName()
        if not Name then
            ConfigNotify("Choose a config name first.")
            return
        end
        local Ok, Err = Boyfinity:SaveConfig(Name)
        if Ok then
            local Set = Boyfinity:SetAutoload(Name)
            ConfigNotify(Set and ("Autoload set: " .. Name) or ("Autoload failed: " .. tostring(Boyfinity.Library.LastConfigError)))
        else
            ConfigNotify("Save failed: " .. tostring(Err))
        end
    end,
})

ConfigBox:AddButton({
    Text = "Overwrite autoload",
    Tooltip = "Updates the active autoload config with current settings.",
    Func = function()
        local Name = Boyfinity:GetAutoload()
        if not Name then
            ConfigNotify("No autoload config. Save one first.")
            return
        end
        local Ok, Err = Boyfinity:SaveConfig(Name)
        if Ok then
            local Set = Boyfinity:SetAutoload(Name)
            ConfigNotify(Set and ("Autoload overwritten: " .. Name) or ("Autoload failed: " .. tostring(Boyfinity.Library.LastConfigError)))
        else
            ConfigNotify("Save failed: " .. tostring(Err))
        end
    end,
})

ConfigBox:AddButton({
    Text = "Load config",
    Tooltip = "Loads the config specified in Config name.",
    Func = function()
        local Ok, Err = Boyfinity:LoadConfig(Boyfinity.Options.ConfigName.Value)
        Boyfinity:Notify({
            Title = "Config",
            Description = Ok and "Loaded." or ("Load failed: " .. tostring(Err)),
            Time = 3,
        })
    end,
})

ConfigBox:AddButton({
    Text = "Delete config",
    Tooltip = "Deletes the config specified in Config name.",
    Func = function()
        local Ok, Err = Boyfinity:DeleteConfig(Boyfinity.Options.ConfigName.Value)
        Boyfinity:Notify({
            Title = "Config",
            Description = Ok and "Deleted." or ("Delete failed: " .. tostring(Err)),
            Time = 3,
        })
    end,
})

ConfigBox:AddInput("ImportData", {
    Text = "Import string",
    Default = "",
    Placeholder = "paste exported JSON",
    Tooltip = "Paste exported config JSON here if clipboard is unavailable.",
})

ConfigBox:AddButton({
    Text = "Export config",
    Tooltip = "Copies current config JSON to clipboard.",
    Func = function()
        local Encoded = Boyfinity:ExportConfig()
        if not Encoded then
            return
        end
        if setclipboard then
            setclipboard(Encoded)
            Boyfinity:Notify({ Title = "Config", Description = "Copied to clipboard.", Time = 3 })
        else
            Boyfinity.Options.ImportData:SetValue(Encoded)
        end
    end,
})

ConfigBox:AddButton({
    Text = "Import config",
    Tooltip = "Imports config JSON from input or clipboard.",
    Func = function()
        local Data = Boyfinity.Options.ImportData.Value
        if Data == "" and getclipboard then
            Data = getclipboard()
        end
        local Ok, Err = Boyfinity:ImportConfig(Data)
        Boyfinity:Notify({
            Title = "Config",
            Description = Ok and "Imported." or ("Import failed: " .. tostring(Err)),
            Time = 3,
        })
    end,
})

local AboutBox = SettingsTab:AddRightGroupbox("About", "info")

AboutBox:AddLabel("boyfinityUI v" .. Boyfinity.Version)
AboutBox:AddLabel("Own renderer, API modeled after Obsidian (MIT).", true)
AboutBox:AddDivider()
AboutBox:AddButton({
    Text = "Show notification",
    Tooltip = "Triggers a sample toast notification.",
    Func = function()
        Boyfinity:Notify({
            Title = "Hello",
            Description = "This is a notification.",
            Time = 4,
        })
    end,
})
AboutBox:AddButton({
    Text = "Unload UI",
    Tooltip = "Destroys the UI and disconnects library signals.",
    Func = function()
        Boyfinity:Unload()
    end,
})

-- Apply the autoload config last, after every element exists.
Boyfinity:LoadAutoloadConfig()
