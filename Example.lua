-- boyfinityUI example
-- Set your hosted repo before loading:
-- getgenv().BoyfinityRepo = "https://raw.githubusercontent.com/<you>/<repo>/main/"

local Repo = getgenv().BoyfinityRepo or "https://raw.githubusercontent.com/Ridhohari2002/boyfinityUI/main/"
local Boyfinity = loadstring(game:HttpGet(Repo .. "init.lua"))()
local Library = Boyfinity.Library

local Window = Boyfinity:CreateWindow({
    Title = "boyfinityUI",
    Footer = "boyfinityUI v" .. Boyfinity.Version,
    Theme = "Boyfinity",
    NotifySide = "Right",
    ShowCustomCursor = true,
})

local Tabs = {
    Combat = Window:AddTab("Combat", "crosshair"),
    Visuals = Window:AddTab("Visuals", "eye"),
    Settings = Window:AddTab("Settings", "settings"),
}

local Combat = Tabs.Combat:AddGroupbox({
    Side = "Left",
    Name = "Aimbot",
    IconName = "crosshair",
})

Combat:AddToggle("AimbotEnabled", {
    Text = "Enable aimbot",
    Default = false,
})

Combat:AddSlider("AimbotFOV", {
    Text = "FOV",
    Default = 80,
    Min = 10,
    Max = 360,
    Rounding = 0,
})

Combat:AddDropdown("AimbotBone", {
    Text = "Hitbox",
    Values = { "Head", "Neck", "Chest", "Pelvis" },
    Default = "Head",
})

local Visuals = Tabs.Visuals:AddGroupbox({
    Side = "Right",
    Name = "Player ESP",
    IconName = "scan-eye",
})

Visuals:AddToggle("ESPEnabled", {
    Text = "Enable ESP",
    Default = true,
})

Visuals:AddToggle("ESPNames", {
    Text = "Show names",
    Default = true,
    Tooltip = "The eye button in the profile bar overrides this at runtime.",
})

Visuals:AddToggle("ESPBoxes", {
    Text = "Bounding boxes",
    Default = true,
})

-- Profile bar: identity + name sensor
local Profile = Window.ProfileBar

Profile:SetUser({
    Name = "mahi",
    Premium = true, -- false renders the FREE tag
})

Profile.NameSensor:OnChanged(function(Enabled)
    -- Hook your ESP name rendering here.
    Boyfinity:Notify({
        Title = "Name sensor",
        Description = Enabled and "Names hidden." or "Names visible.",
        Time = 3,
    })
end)

-- Themes
local Settings = Tabs.Settings:AddGroupbox({
    Side = "Left",
    Name = "Appearance",
    IconName = "palette",
})

Settings:AddDropdown("ThemeSelect", {
    Text = "Theme",
    Values = { "Boyfinity", "Midnight", "Sakura", "Mint" },
    Default = "Boyfinity",
    Callback = function(Value)
        Boyfinity:SetTheme(Value)
    end,
})

Settings:AddButton({
    Text = "Unload",
    Func = function()
        Boyfinity:Unload()
    end,
})

-- Addons
Boyfinity.ThemeManager:SetLibrary(Library)
Boyfinity.SaveManager:SetLibrary(Library)
Boyfinity.SaveManager:IgnoreThemeSettings()
Boyfinity.SaveManager:SetIgnoreIndexes({ "ThemeSelect" })
Boyfinity.ThemeManager:SetFolder("boyfinityUI")
Boyfinity.SaveManager:SetFolder("boyfinityUI/settings")
Boyfinity.SaveManager:BuildConfigSection(Tabs.Settings)
Boyfinity.ThemeManager:ApplyToTab(Tabs.Settings)
Boyfinity.SaveManager:LoadAutoloadConfig()
