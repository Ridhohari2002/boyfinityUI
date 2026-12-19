# AGENTS.md — boyfinityUI usage and migration guide

This file is for coding agents working in this repository or migrating another Roblox script to boyfinityUI.

Read this before touching any script. The short version: **boyfinityUI is a UI library only. Migrating means replacing UI construction and state reads. Game logic must not change.**

---

## 1. What boyfinityUI is

- A Roblox UI library. Own renderer, API modeled after Obsidian (MIT) and LinoriaLib.
- Loader: `init.lua`, which fetches `Library.lua` from the same repo.
- API shape: `Window → Tab → Groupbox → Element`.
- State lives in two global tables: `Boyfinity.Options` and `Boyfinity.Toggles`.
- Extras: profile card (`Window.ProfileBar`), name sensor, tier tag, themes, built-in config save/load, window subtitle/icon/font, floating tooltips, and a mobile open/close button.

Repo layout:

```
init.lua          wrapper: themes, window, profile card
Library.lua       renderer and element API
Library.d.luau    type definitions — authoritative when this file is silent
Example.lua       full demo
docs/             documentation site
preview/          interactive UI mockup
```

No `addons/` folder. ThemeManager and SaveManager are gone; themes and config are first-class.

Load:

```lua
local Boyfinity = loadstring(game:HttpGet(
    "https://raw.githubusercontent.com/Ridhohari2002/boyfinityUI/main/init.lua"
))()

Boyfinity:SetConfigFolder("boyfinityUI/MyMap") -- required: isolate configs and autoload per game/map

local Window = Boyfinity:CreateWindow({
    Title = "boyfinityUI",
    Theme = "Boyfinity",
})
```

---

## 2. Hard rules for migrations

These are not style preferences. Breaking them changes behavior.

1. **Do not rewrite logic.** Do not rename functions, change loops, alter remotes, reorder service calls, or "clean up" game code. The diff must be UI-only.
2. **Keep every flag string.** If the old script used `"AutoFarm"`, the new index is `"AutoFarm"`. Renaming breaks saved configs and logic reads.
3. **Keep every default value.** A toggle that started `true` still starts `true`. A slider default of `16` stays `16`.
4. **Keep callback timing.** If the old library fired a callback on change, use `Callback` or `:OnChanged`; do not convert it to a polling loop.
5. **Keep keybind semantics.** `HoldToInteract = true` becomes `Mode = "Hold"`, not `"Toggle"`.
6. **Do not change data shapes silently.** Multi-dropdown values are `{ [option] = true }` in boyfinityUI. If the old library returned an array, adapt at the read site only.
7. **Do not delete logic that looks unused.** It may be referenced by a keybind, config, or another function.
8. **Do not invent APIs.** If a mapping is not in this file, inspect `Library.d.luau` or `Example.lua` before writing code.
9. **Keep the logic section intact.** If the script has a `-- Services`, `-- Functions`, `-- Logic` block, leave it byte-for-byte identical unless a UI value read must be renamed.
10. **No feature creep.** Do not add new toggles, new features, or new notifications during migration.
11. **Ship the required Settings tab.** Every build includes the Menu / Themes / Config tab from section 3, even when the old script had no settings page. This is the one exception to rule 10.
12. **Isolate config per game/map.** Always call `Boyfinity:SetConfigFolder("boyfinityUI/<MapName>")` before creating the Settings tab (or pass `ConfigFolder = "boyfinityUI/<MapName>"` in `CreateWindow`) so each game has its own saved configs and `autoload.txt`.
13. **Require tooltips on every interactive element.** Every button, toggle, checkbox, slider, input, dropdown, keypicker, and colorpicker must include a concise `Tooltip` describing what it does.
14. **Feature keybinds are one row with their toggle.** Every user-facing feature keybind must use `Box:AddKeyToggle(keyIndex, toggleIndex, info)`. Never split a feature into a separate `AddToggle` row plus `AddLabel(...):AddKeyPicker(...)` row. Standalone `AddKeyPicker` is only for system/menu binds that truly have no enable toggle, such as `MenuKey`.
15. **Register every state-backed element in the post-load sync.** Whenever you add a UI toggle, slider, dropdown, or keybind backed by state `S`, always register its flag in the post-`LoadAutoloadConfig()` sync table (`flags` / `numbers`) and apply any side-effect (e.g. `panel.Visible`, `applyForceTpp`) immediately after autoload. A widget value changing is not the same as the script's own state variable changing.
16. **Config loads are silent by default.** `LoadConfig(name)`, `LoadAutoloadConfig()`, `ImportConfig(json)` and `ApplyConfig(data)` do NOT fire element `Callback`/`Changed` unless you pass `true` (`LoadConfig(name, true)`, `ApplyConfig(data, true)`). To react to a load without per-element callbacks, use `Boyfinity:OnConfigLoaded(function(data, firedCallbacks) end)`. Never assume a `Callback` ran just because a config loaded.

---

## 3. Canonical boyfinityUI API

### Window

```lua
local Window = Boyfinity:CreateWindow({
    Title = "My Script",
    Subtitle = "My Map",
    ConfigFolder = "boyfinityUI/MyMap", -- per-map config & autoload folder
    Icon = 120508213351603,   -- Roblox asset id, or a Lucide name
    Footer = "v2.0.0",
    Theme = "Boyfinity",       -- or false to skip
    Font = "Enum.Font.Gotham", -- Enum.Font.*, Font, or a string name
    FontSize = 12,             -- base 12; scales every label
    Size = UDim2.fromOffset(720, 600),
    Center = true,
    Resizable = true,
    NotifySide = "Right",      -- Left, Right, TopLeft, TopRight, BottomLeft, BottomRight
    SidebarWidth = 216,
    CornerRadius = 6,
    ShowMobileButtons = true,  -- touch devices only; default true
    MobileButtonsSide = "Left",-- Left or Right
})
```

### Tabs and groupboxes

```lua
local Tab = Window:AddTab("Main", "user")          -- icon: Lucide name or asset id
local Box = Tab:AddGroupbox({ Side = "Left", Name = "General" })

-- shortcuts
local Left = Tab:AddLeftGroupbox("General", "settings")
local Right = Tab:AddRightGroupbox("Visuals", "eye")
local TabBox = Tab:AddLeftTabbox()
local Inner = TabBox:AddTab("Extra")
```

### Elements

```lua
Box:AddLabel("Status: idle")
Box:AddLabel("Wrapped text", true)
Box:AddDivider()

Box:AddButton({ Text = "Run", Func = function() end, Tooltip = "Starts feature" })          -- Func, not Callback
Box:AddToggle("Enabled", { Text = "Enable", Default = false, Tooltip = "Enables feature" })
Box:AddCheckbox("VisibleCheck", { Text = "Visible check", Default = true, Tooltip = "Checks visibility" })
Box:AddInput("Webhook", { Text = "Webhook", Default = "", Placeholder = "https://...", Tooltip = "Discord webhook URL" })
Box:AddSlider("FOV", { Text = "FOV", Min = 10, Max = 360, Default = 80, Rounding = 0, Tooltip = "Field of view radius" })
Box:AddDropdown("Hitbox", { Text = "Hitbox", Values = { "Head", "Chest" }, Default = "Head", Tooltip = "Target bone" })
Box:AddDropdown("Flags", { Text = "Flags", Values = { "A", "B" }, Multi = true, Tooltip = "Active flags" })

-- Feature keybind: key + toggle in one row. This is the default and mandatory shape.
Box:AddKeyToggle("AimKey", "AimEnabled", {
    Text = "Aimbot",
    Default = "MB2",
    ToggleDefault = false,
    Mode = "Hold",
    Tooltip = "Activation key",
    ToggleTooltip = "Enables or disables aimbot.",
})

-- Standalone keypicker: system/menu binds only, never a normal feature row.
Box:AddLabel("Menu bind", false, "Keybind tooltip"):AddKeyPicker("MenuKey", { Default = "RightShift", Mode = "Toggle", Tooltip = "Opens or closes the menu" })
Box:AddLabel("Color", false, "Color tooltip"):AddColorPicker("Accent", { Default = Color3.fromRGB(139, 92, 246), Tooltip = "Color picker" })
```

### State

```lua
Boyfinity.Options.FOV.Value            -- number
Boyfinity.Options.Hitbox.Value         -- string
Boyfinity.Options.Flags.Value          -- { A = true, B = false }
Boyfinity.Toggles.Enabled.Value        -- boolean

Boyfinity.Options.FOV:OnChanged(function(value) end)
Boyfinity.Toggles.Enabled:OnChanged(function() end)
Boyfinity.Options.FOV:SetValue(120)
Boyfinity.Options.AimKey:GetState()    -- true while held (Hold mode)
Boyfinity.Toggles.AimEnabled.Value     -- combined KeyToggle enabled state

local Aim = Box:AddKeyToggle("AimKey", "AimEnabled", { Text = "Aimbot", Default = "MB2" })
Aim:GetState()                         -- live key state
Aim:GetEnabled()                       -- master toggle state
Aim:SetEnabled(true)                   -- silent false; fires toggle callbacks
```

### Notifications, unload, theme

```lua
Boyfinity:Notify({ Title = "Loaded", Description = "Ready.", Time = 4 })
Boyfinity:Notify("Plain string also works", 4)
Boyfinity:SetTheme("Midnight")
Boyfinity:Unload()

local Library = Boyfinity.Library      -- alias if old code calls Library:Notify / Library:Unload
```

### Config

```lua
Boyfinity:SetConfigFolder("boyfinityUI/MyMap") -- required per game/map; call before CreateWindow or Settings tab

Boyfinity:SaveConfig("main")           -- returns ok, err
Boyfinity:LoadConfig("main")
Boyfinity:ListConfigs()
Boyfinity:DeleteConfig("main")

Boyfinity:SetAutoload("main")          -- this config loads on start
Boyfinity:LoadAutoloadConfig()         -- call once, after every element exists (silent)
Boyfinity:LoadAutoloadConfig(true)     -- same, fires Callback/Changed for changed values
Boyfinity:GetAutoload()
Boyfinity:ClearAutoload()

-- Optional: one hook after any successful load, silent or not.
local ConfigHook = Boyfinity:OnConfigLoaded(function(Data, FiredCallbacks)
    -- sync script state here; Data is the applied table
end)
ConfigHook:Disconnect()

local data = Boyfinity.Library:GetConfig()
Boyfinity.Library:ApplyConfig(data)        -- silent
Boyfinity.Library:ApplyConfig(data, true)  -- with callbacks
```

`LoadConfig` / `LoadAutoloadConfig` / `ImportConfig` / `ApplyConfig` accept a trailing `true` to fire
element callbacks. With `nil` or `false` they only move values. `OnConfigLoaded` runs in both cases.

And a script that keeps its own state variables does not rely on `OnConfigLoaded` alone. Register
every widget you add in one sync table and apply it right after autoload. This is required whenever
you add a UI toggle, slider, dropdown, or keybind backed by state `S`:

```lua
-- Keyed by the field name on S. flags = booleans, numbers = slider values.
local flags, numbers = {}, {}

-- Example: toggle whose state lives in S.spawnSteal, with a side-effect.
local SpawnToggle = Box:AddToggle("SpawnSteal", {
    Text = "Spawn steal",
    Default = false,
    Callback = function(v) S.spawnSteal = v; panel.Visible = v end,
})
flags.spawnSteal = {
    option = SpawnToggle,
    apply = function(v) S.spawnSteal = v; panel.Visible = v end,
}

local SpeedSlider = Box:AddSlider("WalkSpeed", {
    Text = "Walk speed", Min = 8, Max = 100, Default = 16, Rounding = 0,
    Callback = function(v) S.speed = v end,
})
numbers.speed = {
    option = SpeedSlider,
    apply = function(v) S.speed = v end,
}

local function syncStateFromUI()
    for field, entry in pairs(flags) do
        local v = entry.option.Value == true
        if S[field] ~= v then
            S[field] = v
            entry.apply(v)
        end
    end
    for field, entry in pairs(numbers) do
        local v = entry.option.Value
        if S[field] ~= v then
            S[field] = v
            entry.apply(v)
        end
    end
end

-- after every element exists, once:
Boyfinity:LoadAutoloadConfig()
syncStateFromUI()
```

`LoadAutoloadConfig()` is silent, so nothing else sets `S` for you. Any toggle, slider, dropdown or
keybind you add MUST be registered in this sync table; an entry missing from it means the feature
runs on its old state after autoload while the widget shows the loaded value.

With `writefile`: `<ConfigFolder>/<name>.json` (default `boyfinityUI/<name>.json`), autoload name in `<ConfigFolder>/autoload.txt`. Nested paths (e.g. `boyfinityUI/ChessDuels`) create parent folders automatically. Without `writefile`: `getgenv().boyfinityUI_Configs[ConfigFolder]` and `getgenv().boyfinityUI_Autoload[ConfigFolder]`.

### Dialogs

```lua
local Dialog = Window:AddDialog("confirm", {
    Title = "Delete config?",
    Description = "This cannot be undone.",
    AutoDismiss = true,
    OutsideClickDismiss = true,
    FooterButtons = {
        Cancel = { Title = "Cancel" },
        Delete = { Title = "Delete", Variant = "Primary", Order = 2, Callback = function() end },
    },
})
```

Dialogs inherit every Groupbox method, so `Dialog:AddToggle` / `AddLabel` / `AddInput` work. Also `Dialog:Dismiss()`, `Dialog:Close()`, `Window.Dialogs["confirm"]`, `Library.Dialogues`.

### Loading screen

```lua
local Loading = Library:CreateLoading({ Title = "My Script", TotalSteps = 3 })
Loading:SetMessage("Loading modules...")
Loading:SetDescription("step 1 of 3")
Loading:SetCurrentStep(1)

-- error state
Loading:ShowErrorPage(true)
Loading:SetErrorMessage("Key expired.")
Loading:SetErrorButtons({ { Title = "Retry", Variant = "Primary", Callback = function() end } })

Loading:Finish()   -- or Loading:Destroy()
```

### Overlays

Floating, draggable pieces that live above the game. The watermark is one of these — the script creates it, the Settings toggle only flips its visibility.

```lua
local Watermark = Library:AddDraggableLabel("My Script", "user", "Left")
Library:RegisterWatermark(Watermark)   -- lets the Settings toggle control it

Watermark:SetText("fps 60")
Watermark:SetVisible(false)

Library:AddDraggableButton("Copy link", function() end, "copy")
local Frame, Container = Library:AddDraggableMenu("Menu")
```

FPS watermark, matching the docs:

```lua
local Watermark = Library:SetWatermark("My Script")   -- create + register in one call
local Frames, Elapsed, FPS = 0, 0, 60

RunService.RenderStepped:Connect(function(DT)
    Frames += 1
    Elapsed += DT
    if Elapsed >= 1 then
        FPS = Frames
        Frames = 0
        Elapsed = 0
    end
    Watermark:SetText(("My Script | %d fps"):format(FPS))
end)
```

### Key system tab and warnings

```lua
local KeyTab = Window:AddKeyTab("Key System", "key")
KeyTab:AddKeyBox(function(key) return key == "expected" end)

Tab:UpdateWarningBox({ Title = "Note", Text = "Use at your own risk." })
Tab:UpdateWarningBox({ Visible = false })
```

### Keybind menu

```lua
Library.KeybindMenu:SetVisible(true)
Library.KeybindMenu:SetCollapsed(false)
Library.KeybindMenu:ToggleCollapsed()
Library.KeybindMenu:SetVisibilityControl(true)
```

### Cursor

The custom crosshair cursor turns on with every window. Disable it per window with `ShowCustomCursor = false`, or at runtime:

```lua
Boyfinity:SetCustomCursor(false)       -- back to the system cursor
Library:SetCustomCursor(true)

Library.Cursor:ChangeCrossColor(Color3.fromRGB(255, 255, 255))
Library.Cursor:ChangeIcon("crosshair")
Library.Cursor:ResetCursor()
```

### Profile card (optional)

```lua
local Profile = Window.ProfileBar
Profile:SetUser({ Name = "mahi", Premium = true })
Profile:SetPremium(false)
Profile.NameSensor:OnChanged(function(hidden) end)
```

### Required Settings tab (mandatory)

**Every build ships a Settings tab.** New script or migration, old library or none — it goes in. Copy this block as-is, then change only the watermark text.

`Library:SetWatermark("My Script")` runs once after `CreateWindow`. The menu key toggles window visibility inside the core; do not add a second callback that toggles it again.

```lua
local SettingsTab = Window:AddTab("Settings", "settings")

-- Left: Menu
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

local MenuBind = MenuBox:AddLabel("Menu bind", false, "Key used to open and close the UI."):AddKeyPicker("MenuKey", {
    Default = Library.MenuKey,     -- RightShift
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

-- Right: Themes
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

ThemesBox:AddLabel("Accent", false, "Overrides the accent color."):AddColorPicker("ThemeAccent", {
    Default = Library.Scheme.AccentColor,
    Tooltip = "Overrides the accent color.",
    Callback = function(Color)
        Boyfinity:SetAccent(Color)
    end,
})

-- Right: Config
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
        Boyfinity:Notify({ Title = "Config", Description = Ok and "Loaded." or ("Load failed: " .. tostring(Err)), Time = 3 })
    end,
})

ConfigBox:AddButton({
    Text = "Delete config",
    Tooltip = "Deletes the config specified in Config name.",
    Func = function()
        local Ok, Err = Boyfinity:DeleteConfig(Boyfinity.Options.ConfigName.Value)
        Boyfinity:Notify({ Title = "Config", Description = Ok and "Deleted." or ("Delete failed: " .. tostring(Err)), Time = 3 })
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
        Boyfinity:Notify({ Title = "Config", Description = Ok and "Imported." or ("Import failed: " .. tostring(Err)), Time = 3 })
    end,
})
```

Rules for this block:

- **Keep the flag names.** `MenuKeybindMenu`, `MenuCursor`, `MenuNotifySide`, `MenuDPI`, `MenuKey`, `MenuWatermark`, `ThemePreset`, `ThemeAccent`, `ConfigName`, `ConfigList`, `ImportData`. Configs must stay portable between builds.
- **Left box is `Menu`, right boxes are `Themes` then `Config`.** Do not move rows into other tabs.
- **DPI is a multiplier.** Slider is percent; pass `Value / 100`. Range 0.5–2.0.
- **`MenuKey` is bound in the core.** The keypicker only stores the key and forwards it with `Boyfinity:SetMenuKey`. No callback that hides the window.
- **Themes are wrapper-level.** `Boyfinity:SetTheme` for presets, `Boyfinity:SetAccent` for a custom accent. There is no `Library:SetTheme`.
- **Config is built in.** `SaveConfig` / `LoadConfig` / `DeleteConfig` / `ListConfigs` / `SetAutoload` / `LoadAutoloadConfig` / `ExportConfig` / `ImportConfig` / `OnConfigLoaded`. No addon file.
- **Config names are validated.** Empty and `"none"` are rejected with `Choose a config name first.` `SetAutoload` and `GetAutoload` also reject the `none` sentinel.
- **The `ConfigList` dropdown auto-refreshes.** `SaveConfig` and `DeleteConfig` rebuild every `ConfigList` dropdown and select the newly saved name. Do not call `:Refresh` manually in the Settings block.
- **Storage is unified.** All config and autoload operations use file storage only when `writefile`, `readfile`, `isfile`, `isfolder`, `listfiles`, `makefolder`, and `delfile` all exist. Otherwise every operation uses `getgenv()` so `ListConfigs()` matches `SaveConfig()`.
- **Autoload is a name, not a copy.** `Save as autoload` writes the config, then stores the name in `<ConfigFolder>/autoload.txt`. `Overwrite autoload` saves the current values back to the stored name, so the user does not create a second config. Call `Boyfinity:LoadAutoloadConfig()` once at the end of the build, after every element exists.
- **Per-map config folder.** Always set `Boyfinity:SetConfigFolder("boyfinityUI/<MapName>")` (or `ConfigFolder` in `CreateWindow`) before building the Settings tab so `ListConfigs()` and `autoload.txt` never collide across games.
- **Watermark is an overlay, not a library feature.** The script creates it: `Library:SetWatermark("My Script")` or `Library:AddDraggableLabel(...)` plus `Library:RegisterWatermark(label)`. The Settings toggle only flips its visibility. If the script never creates one, the toggle does nothing and nothing appears.

---

## 4. Migration strategy

### Step 1 — inventory the old UI

Find every UI call. Example patterns:

```text
CreateWindow, CreateTab, MakeWindow, MakeTab, Tab, Section
CreateToggle, CreateButton, CreateSlider, CreateInput, CreateDropdown, CreateKeybind, CreateColorPicker
AddToggle, AddButton, AddSlider, AddInput, AddDropdown, AddKeyPicker, AddColorPicker
Notify, MakeNotification, Dialog
Flags, Options, Toggles
```

Record for each: label text, flag/index, default value, callback body, and mode (toggle/hold/press).

### Step 2 — freeze the logic

Identify the logic boundary: services, functions, loops, remotes, config handling. Do not edit below it. If a value is read inside logic (`Flags.AutoFarm`), keep the expression working with an alias or adapter (section 5), or mechanically rename only that read.

### Step 3 — choose one path

- **Path A — adapter shim** (best for "do not touch logic"): implement the old library's surface over boyfinityUI. The script keeps calling `Rayfield.Flags.X` / `Tab:CreateToggle`. Only the loader line changes.
- **Path B — rewrite UI block**: replace UI construction calls with boyfinityUI calls. Logic stays; only `Flags.X` reads become `Options.X.Value`.

Use Path A when the script is large, obfuscated, or you cannot safely touch call sites. Use Path B when the UI block is small and readable.

### Step 4 — map elements

Use section 6 tables. Always map:

| Old concept | boyfinityUI |
|---|---|
| Toggle value | `Options.Flag.Value` |
| Button | `AddButton({ Text, Func })` |
| Slider | `AddSlider(Flag, { Min, Max, Default, Rounding, Suffix })` |
| Input | `AddInput(Flag, { Default, Placeholder, Numeric, Finished })` |
| Single dropdown | `AddDropdown(Flag, { Values, Default })` |
| Multi dropdown | `AddDropdown(Flag, { Values, Multi = true })`, value is a set |
| Feature keybind | `AddKeyToggle(KeyFlag, ToggleFlag, { Text, Default, ToggleDefault, Mode })` |
| System/menu keybind | `AddLabel(Text):AddKeyPicker(Flag, { Default, Mode })` only when there is no feature toggle |
| Color | `AddColorPicker(Flag, { Default, Transparency })` |
| Notification | `Boyfinity:Notify({ Title, Description, Time })` |
| Dialog | `Window:AddDialog(Idx, { Title, Description, FooterButtons })` |

For every feature keybind, pass the existing toggle flag as `ToggleFlag`. Do not create a second toggle row.

### Step 5 — verify

Run the checklist in section 8. A migration is not done until every item passes.

---

## 5. Path A — adapter shim

The point: the logic never changes. The shim exposes the old API and stores values in boyfinityUI.

```lua
-- compat.lua — old-library-shaped facade over boyfinityUI
local REPO = "https://raw.githubusercontent.com/Ridhohari2002/boyfinityUI/main/"
local Boyfinity = loadstring(game:HttpGet(REPO .. "init.lua"))()
local Library = Boyfinity.Library

local Old = {}

-- Old code reads Old.Flags.AutoFarm as a value, not an object.
Old.Flags = setmetatable({}, {
    __index = function(_, key)
        local option = Boyfinity.Options[key] or Boyfinity.Toggles[key]
        return option and option.Value
    end,
})

local function element(option)
    return {
        Set = function(_, value) option:SetValue(value) end,
        SetValue = function(_, value) option:SetValue(value) end,
        Get = function() return option.Value end,
    }
end

function Old:CreateWindow(info)
    local window = Boyfinity:CreateWindow({ Title = info.Name or info.Title })
    local windowApi = {}

    function windowApi:CreateTab(name, icon)
        local tab = window:AddTab(name, icon)
        local box = tab:AddGroupbox({ Side = "Left", Name = name })
        local tabApi = {}

        function tabApi:CreateToggle(o)
            local option = box:AddToggle(o.Flag, {
                Text = o.Name,
                Default = o.CurrentValue,
                Callback = o.Callback,
            })
            return element(option)
        end

        function tabApi:CreateButton(o)
            box:AddButton({ Text = o.Name, Func = o.Callback })
        end

        -- Repeat for CreateSlider, CreateInput, CreateDropdown, CreateKeybind, CreateColorPicker.
        -- Reuse `box`. Create a second groupbox only when the old UI had separate sections.

        return tabApi
    end

    return windowApi
end

function Old:Notify(info)
    Boyfinity:Notify({
        Title = info.Title,
        Description = info.Content,
        Time = info.Duration,
    })
end

return Old
```

Rules for the shim:

- Create one groupbox per tab and reuse it. Do not create a new groupbox per element.
- Map every old method the script actually calls. Grep first; do not guess.
- `Old.Flags` must return raw values because old logic indexes it directly.
- Keep the shim in one file. Do not scatter compatibility code through logic.
- If the old library exposes `:Set()`, map it. If not, do not add it.

---

## 6. Library-specific mappings

These are the common surfaces. Versions differ: confirm against the calls in the actual script before mapping.

For every keybind row below, `ToggleFlag` means the feature's existing enable flag. Keep that exact string. If the old UI had no toggle, promote the flag the logic already uses to enable the feature; do not create a second enable state. Never leave a feature keybind as a standalone `AddKeyPicker` row.

### Linoria / Obsidian

Almost 1:1.

| Old | New |
|---|---|
| `local Library = loadstring(...Obsidian...)()` | `local Boyfinity = loadstring(...boyfinityUI/init.lua...)()` |
| `Library:CreateWindow(info)` | `Boyfinity:CreateWindow(info)` |
| `Library.Options` / `Library.Toggles` | `Boyfinity.Options` / `Boyfinity.Toggles` |
| `Library:Notify(info)` | `Boyfinity:Notify(info)` |
| `Library:Unload()` | `Boyfinity:Unload()` |

If the script calls `Library.*` in many places, add `local Library = Boyfinity.Library` and leave those lines alone. Add `Theme` / `User` only if wanted.

### Rayfield

| Rayfield | boyfinityUI |
|---|---|
| `Rayfield:CreateWindow{ Name = "X" }` | `Boyfinity:CreateWindow({ Title = "X" })` |
| `Window:CreateTab(name, icon)` | `Window:AddTab(name, icon)` |
| `Tab:CreateToggle{ Name, CurrentValue, Flag, Callback }` | `Box:AddToggle(Flag, { Text = Name, Default = CurrentValue, Callback = Callback })` |
| `Tab:CreateButton{ Name, Callback }` | `Box:AddButton({ Text = Name, Func = Callback })` |
| `Tab:CreateSlider{ Name, Range = {min,max}, Increment, Suffix, CurrentValue, Flag }` | `Box:AddSlider(Flag, { Text = Name, Min = min, Max = max, Rounding = 0, Suffix = Suffix, Default = CurrentValue })` — `Increment` is a step, see gotchas |
| `Tab:CreateInput{ Name, PlaceholderText, CurrentValue, RemoveTextAfterFocusLost, Flag }` | `Box:AddInput(Flag, { Text = Name, Default = CurrentValue, Placeholder = PlaceholderText, ClearTextOnFocus = RemoveTextAfterFocusLost })` |
| `Tab:CreateDropdown{ Name, Options, CurrentOption, MultipleOptions, Flag }` | `Box:AddDropdown(Flag, { Text = Name, Values = Options, Default = CurrentOption, Multi = MultipleOptions })` |
| `Tab:CreateKeybind{ Name, CurrentKeybind, HoldToInteract, Flag }` | `Box:AddKeyToggle(Flag, ToggleFlag, { Text = Name, Default = CurrentKeybind, ToggleDefault = <old toggle default>, Mode = HoldToInteract and "Hold" or "Toggle" })` |
| `Tab:CreateColorPicker{ Name, Color, Flag }` | `Box:AddLabel(Name):AddColorPicker(Flag, { Default = Color })` |
| `Rayfield:Notify{ Title, Content, Duration }` | `Boyfinity:Notify({ Title = Title, Description = Content, Time = Duration })` |
| `Rayfield.Flags.Flag` | `Boyfinity.Options.Flag.Value` |
| `element:Set(v)` | `option:SetValue(v)` |

Rayfield multi-dropdown values are a set (`{ Option = true }`), same as boyfinityUI. Single dropdown values are strings.

### Fluent

| Fluent | boyfinityUI |
|---|---|
| `Fluent:CreateWindow{ Title, SubTitle }` | `Boyfinity:CreateWindow({ Title = Title })` |
| `Window:AddTab({ Title, Icon })` | `Window:AddTab(Title, Icon)` |
| `Tab:AddGroup(name)` | `Tab:AddGroupbox({ Side = "Left", Name = name })` |
| `Group:AddToggle(flag, { Title, Default, Callback })` | `Box:AddToggle(flag, { Text = Title, Default = Default, Callback = Callback })` |
| `Group:AddButton({ Title, Callback })` | `Box:AddButton({ Text = Title, Func = Callback })` |
| `Group:AddSlider(flag, { Title, Min, Max, Default, Rounding })` | `Box:AddSlider(flag, { Text = Title, Min = Min, Max = Max, Default = Default, Rounding = Rounding })` |
| `Group:AddInput(flag, { Title, Default, Placeholder, Numeric, Finished })` | `Box:AddInput(flag, { Text = Title, Default = Default, Placeholder = Placeholder, Numeric = Numeric, Finished = Finished })` |
| `Group:AddDropdown(flag, { Title, Values, Multi, Default })` | `Box:AddDropdown(flag, { Text = Title, Values = Values, Multi = Multi, Default = Default })` |
| `Group:AddKeybind(flag, { Title, Mode, Default })` | `Box:AddKeyToggle(flag, ToggleFlag, { Text = Title, Default = Default, ToggleDefault = <old toggle default>, Mode = Mode })` |
| `Group:AddColorPicker(flag, { Title, Default })` | `Box:AddLabel(Title):AddColorPicker(flag, { Default = Default })` |
| `Fluent.Options.Flag.Value` | `Boyfinity.Options.Flag.Value` |
| `Fluent:Notify{ Title, Content, Duration }` | `Boyfinity:Notify({ Title = Title, Description = Content, Time = Duration })` |

Fluent `Mode` accepts `"Toggle"`, `"Hold"`, `"Press"` — same names as boyfinityUI.

### WindUI

| WindUI | boyfinityUI |
|---|---|
| `WindUI:CreateWindow{ Title, Icon, Size }` | `Boyfinity:CreateWindow({ Title = Title, Icon = Icon, Size = Size })` |
| `Window:Tab({ Title, Icon })` | `Window:AddTab(Title, Icon)` |
| `Tab:Section({ Title })` | `Tab:AddGroupbox({ Side = "Left", Name = Title })` |
| `Section:Toggle({ Title, Value, Callback })` | `Box:AddToggle(Title, { Text = Title, Default = Value, Callback = Callback })` |
| `Section:Button({ Title, Callback })` | `Box:AddButton({ Text = Title, Func = Callback })` |
| `Section:Slider({ Title, Value, Min, Max, Rounding })` | `Box:AddSlider(Title, { Text = Title, Default = Value, Min = Min, Max = Max, Rounding = Rounding })` |
| `Section:Input({ Title, Value, Placeholder })` | `Box:AddInput(Title, { Text = Title, Default = Value, Placeholder = Placeholder })` |
| `Section:Dropdown({ Title, Values, Value, Multi })` | `Box:AddDropdown(Title, { Text = Title, Values = Values, Default = Value, Multi = Multi })` |
| `Section:Keybind({ Title, Value })` | `Box:AddKeyToggle(Title, ToggleFlag, { Text = Title, Default = Value, ToggleDefault = <old toggle default> })` |
| `Section:Colorpicker({ Title, Value })` | `Box:AddLabel(Title):AddColorPicker(Title, { Default = Value })` |
| `WindUI:Notify({ Title, Content, Duration })` | `Boyfinity:Notify({ Title = Title, Description = Content, Time = Duration })` |

WindUI elements are often keyed by title. Check how the script reads state and keep that same key.

### Kavo

| Kavo | boyfinityUI |
|---|---|
| `KavoUI.CreateLibrary({ Title })` | `Boyfinity:CreateWindow({ Title = Title })` |
| `Window.Tab({ Title, Icon })` | `Window:AddTab(Title, Icon)` |
| `Tab.Section("Name")` | `Tab:AddGroupbox({ Side = "Left", Name = "Name" })` |
| `Section.Toggle{ Title, Default, Flag, Callback }` | `Box:AddToggle(Flag, { Text = Title, Default = Default, Callback = Callback })` |
| `Section.Button{ Title, Callback }` | `Box:AddButton({ Text = Title, Func = Callback })` |
| `Section.Slider{ Title, Default, Min, Max, Rounding, Flag }` | `Box:AddSlider(Flag, { Text = Title, Default = Default, Min = Min, Max = Max, Rounding = Rounding })` |
| `Section.Textbox{ Title, Default, Placeholder, Flag }` | `Box:AddInput(Flag, { Text = Title, Default = Default, Placeholder = Placeholder })` |
| `Section.Dropdown{ Title, Options, Default, Flag }` | `Box:AddDropdown(Flag, { Text = Title, Values = Options, Default = Default })` |
| `Section.Keybind{ Title, Default, Flag }` | `Box:AddKeyToggle(Flag, ToggleFlag, { Text = Title, Default = Default, ToggleDefault = <old toggle default> })` |
| `Window.Flags.Flag` | `Boyfinity.Options.Flag.Value` |

Kavo keybinds are usually press-based. Confirm the original callback first; use `Mode = "Press"` only when it ignored state.

### Orion

| Orion | boyfinityUI |
|---|---|
| `OrionLib:MakeWindow{ Name }` | `Boyfinity:CreateWindow({ Title = Name })` |
| `Window:MakeTab({ Name, Icon })` | `Window:AddTab(Name, Icon)` |
| `Tab:AddSection({ Name })` | `Tab:AddGroupbox({ Side = "Left", Name = Name })` |
| `Section:AddToggle({ Name, Default, Flag, Callback })` | `Box:AddToggle(Flag, { Text = Name, Default = Default, Callback = Callback })` |
| `Section:AddButton({ Name, Callback })` | `Box:AddButton({ Text = Name, Func = Callback })` |
| `Section:AddSlider({ Name, Min, Max, Default, Increment, Flag })` | `Box:AddSlider(Flag, { Text = Name, Min = Min, Max = Max, Default = Default, Rounding = Increment })` |
| `Section:AddInput({ Name, Default, Placeholder, Numeric, Finished, Flag })` | `Box:AddInput(Flag, { Text = Name, Default = Default, Placeholder = Placeholder, Numeric = Numeric, Finished = Finished })` |
| `Section:AddDropdown({ Name, Options, Default, Flag })` | `Box:AddDropdown(Flag, { Text = Name, Values = Options, Default = Default })` |
| `Section:AddKeybind({ Name, Default, Flag })` | `Box:AddKeyToggle(Flag, ToggleFlag, { Text = Name, Default = Default, ToggleDefault = <old toggle default> })` |
| `OrionLib.Flags.Flag` | `Boyfinity.Options.Flag.Value` |
| `OrionLib:MakeNotification{ Name, Content, Time }` | `Boyfinity:Notify({ Title = Name, Description = Content, Time = Time })` |

---

## 7. Semantic gotchas

**Multi dropdown shape.** boyfinityUI returns `{ [option] = true }`. If old logic expected an array, convert only at the read site:

```lua
local function asArray(set)
    local list = {}
    for value, enabled in set do
        if enabled then table.insert(list, value) end
    end
    return list
end
```

**Single dropdown default.** Can be a numeric index or a string. Prefer the string to keep configs stable.

**Sliders.** `Rounding` is decimal places, not a step size. If the old library used `Increment = 5`, do not pass `Rounding = 5`. Either keep `Rounding = 0` and round in the callback, or adapt:

```lua
Rounding = 0,
Callback = function(value)
    value = math.floor(value / 5 + 0.5) * 5
    -- original logic
end
```

**Buttons use `Func`, not `Callback`.** Passing `Callback` is accepted by the library in some versions, but `Func` is the documented key.

**Inputs.** `Finished = true` fires only on Enter. If old logic fired per keystroke, leave `Finished` off.

**Keybinds.** `Hold` means `:GetState()` is true while held. `Toggle` means the callback receives the new state. `Press` fires once per press. Do not mix them. Every feature keybind must render through `AddKeyToggle`; standalone `AddKeyPicker` is reserved for system/menu binds with no feature toggle.

**Colors.** Always `Color3`. If the old library used hex strings, convert once at creation, not in logic.

**Tooltips.** Pass `Tooltip = "..."` on any element, or `Tooltip` / `DisabledTooltip` in info tables. Pass `SetTooltip(text)` dynamically on any returned element API.

**Icons.** Lucide names (`"user"`, `"eye"`, `"settings"`) or asset ids both work.

**Window identity.** `Title` is the hub name, `Subtitle` is the map or mode line under it, and `Icon` is a Roblox asset id (or Lucide name) rendered in the topbar logo. `Font` accepts `Enum.Font.Gotham`, `"Enum.Font.Gotham"`, `"Gotham"`, or a `Font` value. `FontSize` is a base of 12; 14 scales every label up, 10 scales down. Defaults preserve the original look.

**Mobile toggle.** `ShowMobileButtons` defaults to true on touch devices and does nothing on desktop. `MobileButtonsSide` is `"Left"` or `"Right"`. The button uses the window `Icon` and toggles the window with `Library:ToggleWindow()`. Hide it with `Window:SetMobileButtonVisible(false)`.

**Config name sentinel.** `""` and `"none"` are not valid names. The Settings block warns `Choose a config name first.` `SetAutoload` and `GetAutoload` also reject them.

**Keybind menu is a toggle.** The Settings row uses flag `MenuKeybindMenu` and calls `Library.KeybindMenu:SetVisible(value)`. Do not use a one-shot button.

**Config systems.** If the old library had `SaveConfig` / `LoadConfiguration`, do not fake it. Call `Boyfinity:SaveConfig(name)` / `Boyfinity:LoadConfig(name)`, or leave the old config code disabled and note it. `Library:GetConfig()` / `Library:ApplyConfig(data)` exist when the script needs the raw table.

**Themes live on the wrapper, not the core.** `Boyfinity:SetTheme("Midnight")` or `Boyfinity:SetTheme({ AccentColor = Color3.fromRGB(255, 0, 0) })`. `Library:SetTheme` does not exist. Presets: `Boyfinity`, `Midnight`, `Sakura`, `Mint`. Sidebar, content, and muted colors are derived from the five base values.

**Profile card is opt-in per window.** `Window.ProfileBar` is always present after `CreateWindow`; call `Profile:SetUser` to fill it. Leaving it alone shows the local player's display name and membership tier.

**Keypicker fields.** `Default` is a key name (`"MB2"`, `"F"`), `Mode` is `"Toggle"` | `"Hold"` | `"Always"`. Right-click the key button cycles the mode at runtime. On a touch-only device (`Library.IsMobile`) a small chip left of the key shows the current mode and cycles it on tap, because there is no right-click; the desktop path is unchanged and `Api.ModeChip` is `nil` there. Never bind a feature to that chip — tap must not toggle the feature.

**Touch support.** Every interactive element goes through `InputBegan`/`InputChanged`/`InputEnded` with `MouseButton1` **or** `Touch`, or through a `TextButton` click, which Roblox fires for taps. Sliders get a 40px transparent hit strip on touch devices because the visible track is 4px. Drag, slider and colour picker remember the `InputObject` that started the gesture, so a second finger cannot take over, and only that touch can end it. Window drags are clamped so at least 72px of the window stays on screen, and a window taller or wider than the screen keeps its top-left corner reachable. Touch targets are not enlarged elsewhere: a 26px row scaled by a 0.55 phone `UIScale` is ~14px.

**Responsive layout (touch only).** `Library.IsMobile` switches the layout:
- The window is fitted to the viewport (`viewport - 16`, minimum 260px) and `UIScale` stays at `1`, so rows keep their real pixel size. The design box is never shrunk below readable.
- Rows are at least 40px (`Library.Touch.Row`), sidebar tab buttons 40px, slider rows 56px with a 40px hit strip, dropdown rows 40px, key button and mode chip 30px.
- `AddLeftGroupbox` / `AddRightGroupbox` stack vertically instead of splitting the width in half.
- The sidebar is 45% of the window (132-200px) and collapses to zero on tab select; the topbar gets a drawer button and the collapsed header shows the active tab name instead of the script title. `Window:SetSidebarVisible(false)` / `IsSidebarVisible()` drive the same state.
- The search box shrinks to `clamp(width * 0.34, 88, 150)` so the title is not pushed under it.

Desktop uses none of this: fixed 216px sidebar, 232px search, 26/30/46 rows, 36px tabs, `UIScale` fit and no drawer button.

**Viewport scaling.** Desktop: the window is 720x600 by design and `UIScale` fits it to the viewport, clamped to `0.4..1`. Touch: no scaling, the window is resized instead.

**Combined key row.** `Box:AddKeyToggle(keyIndex, toggleIndex, info)` is the required shape for every feature keybind. It renders `[Name] [Keybind Picker] [Toggle]` on one row. It registers the key under `Options[keyIndex]` and the enabled state under `Toggles[toggleIndex]`. `ToggleDefault`, `ToggleCallback`, `ToggleTooltip`, `ToggleDisabled`, and `ToggleVisible` configure the right-hand switch. Both values survive config save/load and autoload. The runtime listener reads the live `Options[keyIndex].Value`, so changing `K` to `O` and saving works without reloading the script.

**KeyToggle `Mode` decides key behavior.** Do not guess this:
- `Mode = "Toggle"` — key press flips the row switch even when the switch is off. Use this whenever the user expects a keybind to turn a feature on and off. The key and switch stay in sync.
- `Mode = "Hold"` — key press only reports `:GetState() == true` while held. It never flips the row switch. The feature stays gated by the switch.
- `Mode = "Always"` — fires on each press while the switch is on.

If a row is described as "keybind toggle" or "on/off key", it must use `Mode = "Toggle"`. A `Hold` row that does not toggle is correct behavior, not a bug.

**Key rebinding.** Click the key button to listen, press a key or mouse button to bind, press `Escape` or `Backspace` to cancel. While a row is listening the menu key and every feature keybind are suspended, so binding a key never fires the feature already using it. `:SetDisabled(true)` blocks rebinding.

**Config load is silent by default.** `ApplyConfig`, `LoadConfig`, `LoadAutoloadConfig` and `ImportConfig` apply every value silently; `Callback`/`Changed` fire only for changed values AND only when the trailing argument is `true` (`ApplyConfig(data, true)`, `LoadConfig(name, true)`, `LoadAutoloadConfig(true)`). `Boyfinity:OnConfigLoaded(fn)` runs after every successful load regardless, receives `(data, firedCallbacks)`, and is cleared by `Unload()` — re-register after re-init. Any widget whose state is mirrored into your own `S` table must be registered in a sync table applied after `LoadAutoloadConfig()`; see hard rule 15.

**Destroy unregisters.** Every element `:Destroy()` removes itself from `Options`/`Toggles`, from the groupbox element list, from the keybind menu, and closes any popup it owns. A destroyed element is no longer written into configs and no longer fires callbacks. `Box:Destroy()` destroys every element it owns first, so nothing stays registered. Destroying twice is safe.

**Config names.** `""`, `"none"`, names containing `/`, `\`, or `..` are rejected as `invalid config name`. Deleting a config also clears it as autoload. `GetAutoload()` returns `nil` when the stored config no longer exists.

**Menu key.** `SetMenuKey` rejects `""` and `"None"` and falls back to `RightShift`. Never save a menu key from untrusted config data without this guard.

**Unload and re-initialise.** `Unload()` disconnects every listener and destroys the window and overlays, but keeps the `ScreenGui` and its empty root layers so a later `CreateWindow` can render again in the same script. `CreateWindow` clears `Library.Unloaded` and re-attaches the global key, popup and tooltip listeners exactly once. Do not call `Unload()` and then reuse the old window object; build a new one.

**Window drag.** Drag starts from the title bar / overlay body, never from a `TextBox`; clicking the search box focuses it and leaves the window in place.

**Slider bounds.** `Default` is clamped to `[Min, Max]` at creation. Negative values round symmetrically (half away from zero).

**Multi dropdown values.** Values are filtered to the current option list and copied, never aliased. Array-shaped input (`{ "A", "B" }`) is converted to a set. Numeric single-dropdown defaults are treated as option indices.

**Migration keybind rows.** Always replace a separate master toggle plus `AddLabel(...):AddKeyPicker(...)` with `AddKeyToggle`. Keep the old flag strings as `keyIndex` and `toggleIndex`. The only allowed standalone keypicker is a system/menu bind such as `MenuKey`, which has no feature toggle.

**Notifications.** Old `Content` becomes `Description`.

**Unload.** Replace old `Library:Unload()` with `Boyfinity:Unload()`. If logic registered connections, move them to `Library:GiveSignal` only if you are already editing that area; otherwise leave them.

---

## 8. Verification checklist

- [ ] Old library loader is gone; only boyfinityUI loads.
- [ ] `rg` for the old library name returns no hits (except comments the user wants kept).
- [ ] Every flag string is identical to the old one.
- [ ] Every default value is identical.
- [ ] Every callback still runs at the same moment.
- [ ] Multi-dropdown consumers handle the set shape.
- [ ] Slider numeric behavior is unchanged (no accidental step rounding).
- [ ] Keybind modes match old behavior (hold vs toggle vs press).
- [ ] Every feature keybind uses one-row `AddKeyToggle`; no separate feature toggle + keypicker rows.
- [ ] Standalone `AddKeyPicker` appears only for a system/menu bind with no feature toggle.
- [ ] Notifications still appear with the same text.
- [ ] The logic block diff is empty, or contains only UI value reads.
- [ ] Script runs: window opens, tabs render, every element responds.
- [ ] `Subtitle` renders under the title, `Icon` replaces the logo letter, `Font`/`FontSize` change every label.
- [ ] `Boyfinity:SetConfigFolder("boyfinityUI/<MapName>")` (or `ConfigFolder`) is set before the Settings tab, and every interactive element has a `Tooltip`.
- [ ] Settings tab exists with the Menu, Themes, and Config groupboxes.
- [ ] Keybind menu toggle, custom cursor, notification side, DPI, menu bind, watermark all work.
- [ ] Save, load, delete, overwrite autoload, export, and import config all work.
- [ ] Load is silent by default; every state-backed widget is registered in the post-`LoadAutoloadConfig()` sync table (or the script uses `LoadConfig(name, true)` / `OnConfigLoaded`).
- [ ] Empty and `"none"` config names are rejected with a warning.
- [ ] No `addons/` fetch, no `ThemeManager` / `SaveManager` calls remain.
- [ ] Config goes through `Boyfinity:SaveConfig` / `LoadConfig`, not a stub.
- [ ] Themes applied with `Boyfinity:SetTheme`, never `Library:SetTheme`.
- [ ] Unload works and leaves no UI behind.
- [ ] Mobile: touch targets work, the window is not clipped, and the floating toggle opens and closes it.

---

## 9. Copy-paste prompt for an agent

```text
Migrate this Roblox script's UI to boyfinityUI.

Rules:
- Do not change game logic. Only UI construction and UI value reads may change.
- Keep every flag string, default value, and callback timing.
- Use the mapping in AGENTS.md. If a mapping is missing, inspect Example.lua or Library.d.luau; do not guess.
- Prefer the adapter shim (Path A) if the script is large. Otherwise rewrite only the UI block (Path B).
- Set `Boyfinity:SetConfigFolder("boyfinityUI/<MapName>")` before creating the window/Settings tab, and add `Tooltip` to every interactive element.
- Render every feature keybind as one row with `AddKeyToggle(keyFlag, toggleFlag, info)`. Do not create a separate toggle row plus keypicker row. Standalone `AddKeyPicker` is only for system/menu binds with no feature toggle.
- Add the required Settings tab from section 3 of AGENTS.md, unchanged except the watermark text.
- After the migration, list every changed line outside the UI block and justify it. The expected answer is none.
- Run the verification checklist in AGENTS.md and report each item.

boyfinityUI loader:
local Boyfinity = loadstring(game:HttpGet("https://raw.githubusercontent.com/Ridhohari2002/boyfinityUI/main/init.lua"))()
```

---

## 10. Do not

- Do not rename `Options` indices to prettier names.
- Do not replace `Callback` functions with new implementations.
- Do not add `OnChanged` handlers that duplicate the same callback.
- Do not move logic into UI callbacks or vice versa.
- Do not add theme/profile-card code unless the user asked for it.
- Do not skip the required Settings tab, and do not rename its flags.
- Do not split a feature keybind into a separate toggle row and keypicker row. Use `AddKeyToggle`.
- Do not use a one-shot button for the keybind menu; the Settings row is the `MenuKeybindMenu` toggle.
- Do not autoload `"none"`; use `Boyfinity:ClearAutoload()` to remove an autoload.
- Do not fetch `addons/*` or call `Library:SetTheme`. Neither exists in this version.
- Do not remove old code "because it looks unused" without checking keybinds and configs.
- Do not reformat the whole file. Keep the diff narrow.
