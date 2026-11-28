-- boyfinityUI example
-- Set your hosted repo before loading:
-- getgenv().BoyfinityRepo = "https://raw.githubusercontent.com/<you>/<repo>/main/"

local Repo = getgenv().BoyfinityRepo or "https://raw.githubusercontent.com/Ridhohari2002/boyfinityUI/main/"
local Boyfinity = loadstring(game:HttpGet(Repo .. "init.lua"))()

local Window = Boyfinity:CreateWindow({
    Title = "boyfinityUI",
    Footer = "boyfinityUI v" .. Boyfinity.Version,
    Theme = "Boyfinity",
    NotifySide = "Right",
    ShowCustomCursor = true,
})

local CombatTab = Window:AddTab("Combat", "crosshair")
local VisualsTab = Window:AddTab("Visuals", "eye")
local SettingsTab = Window:AddTab("Settings", "settings")

-- Combat
local Aimbot = CombatTab:AddGroupbox({
    Side = "Left",
    Name = "Aimbot",
    IconName = "crosshair",
})

Aimbot:AddToggle("AimbotEnabled", {
    Text = "Enable aimbot",
    Default = false,
})

Aimbot:AddSlider("AimbotFOV", {
    Text = "FOV",
    Default = 80,
    Min = 10,
    Max = 360,
    Rounding = 0,
})

Aimbot:AddDropdown("AimbotBone", {
    Text = "Hitbox",
    Values = { "Head", "Neck", "Chest", "Pelvis" },
    Default = "Head",
})

Aimbot:AddLabel("Aim key"):AddKeyPicker("AimbotKey", {
    Default = "MB2",
    Mode = "Hold",
})

local Trigger = CombatTab:AddGroupbox({
    Side = "Right",
    Name = "Triggerbot",
    IconName = "mouse-pointer-click",
})

Trigger:AddCheckbox("TriggerEnabled", {
    Text = "Enabled",
    Default = false,
})

Trigger:AddDropdown("TriggerDelay", {
    Text = "Delay",
    Values = { "0 ms", "60 ms", "120 ms", "180 ms" },
    Default = "120 ms",
})

-- Visuals
local ESP = VisualsTab:AddGroupbox({
    Side = "Left",
    Name = "Player ESP",
    IconName = "scan-eye",
})

ESP:AddToggle("ESPEnabled", {
    Text = "Enable ESP",
    Default = true,
})

ESP:AddToggle("ESPNames", {
    Text = "Show names",
    Default = true,
})

ESP:AddToggle("ESPBoxes", {
    Text = "Bounding boxes",
    Default = true,
})

ESP:AddLabel("Box color"):AddColorPicker("ESPColor", {
    Default = Color3.fromRGB(139, 92, 246),
})

local Theme = VisualsTab:AddGroupbox({
    Side = "Right",
    Name = "Theme",
    IconName = "palette",
})

Theme:AddDropdown("ThemeSelect", {
    Text = "Accent",
    Values = { "Boyfinity", "Midnight", "Sakura", "Mint" },
    Default = "Boyfinity",
    Callback = function(Value)
        Boyfinity:SetTheme(Value)
    end,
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

-- Settings
local Config = SettingsTab:AddGroupbox({
    Side = "Left",
    Name = "Config",
    IconName = "save",
})

Config:AddInput("ConfigName", {
    Text = "Name",
    Default = "default",
    Placeholder = "default",
})

Config:AddButton({
    Text = "Save config",
    Func = function()
        local Ok = Boyfinity:SaveConfig(Boyfinity.Options.ConfigName.Value)
        Boyfinity:Notify({
            Title = "Config",
            Description = Ok and "Saved." or "Save failed.",
            Time = 3,
        })
    end,
})

Config:AddButton({
    Text = "Load config",
    Func = function()
        local Ok = Boyfinity:LoadConfig(Boyfinity.Options.ConfigName.Value)
        Boyfinity:Notify({
            Title = "Config",
            Description = Ok and "Loaded." or "Load failed.",
            Time = 3,
        })
    end,
})

Config:AddButton({
    Text = "Unload UI",
    Func = function()
        Boyfinity:Unload()
    end,
})

local Info = SettingsTab:AddGroupbox({
    Side = "Right",
    Name = "About",
    IconName = "info",
})

Info:AddLabel("boyfinityUI v" .. Boyfinity.Version)
Info:AddLabel("Built on ideas from Obsidian (MIT).", true)
Info:AddDivider()
Info:AddButton({
    Text = "Show notification",
    Func = function()
        Boyfinity:Notify({
            Title = "Hello",
            Description = "This is a notification.",
            Time = 4,
        })
    end,
})
