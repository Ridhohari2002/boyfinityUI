# boyfinityUI 2.1.0 — Release Candidate

A standalone Roblox UI library with its own renderer. The API is modelled after
[Obsidian](https://github.com/deividcomsono/Obsidian) (MIT, deividcomsono), with a profile card, window
identity, themes and a built-in config system on top.

![Preview](preview/preview.png)

---

## 1. What it is

boyfinityUI builds and manages a Roblox GUI from Lua. You describe a window, tabs, sections and
controls; the library renders them, stores their state and runs your callbacks. It does not touch game
logic: no remotes, no game services, no data stores. It is a UI layer only.

State lives in two tables:

```lua
Boyfinity.Options.Flag.Value   -- dropdown, slider, input, keybind, colour
Boyfinity.Toggles.Flag.Value   -- toggle, checkbox, keytoggle enable switch
```

## 2. Main features

- Window with `Title`, `Subtitle`, asset or Lucide `Icon`, `Font`, `FontSize`, drag, resize and a
  search field.
- Tabs in a sidebar, groupboxes, side-by-side or stacked columns, and tabboxes.
- Button, toggle, checkbox, dropdown (single and multi), slider, input, colour picker, key picker and
  the combined key + toggle row (`AddKeyToggle`).
- Built-in config save/load/autoload, with per-map folders.
- Notifications, dialogs, tooltips, a keybind menu, a loading screen and draggable overlays.
- Four themes plus custom palettes.
- Responsive touch layout: fitted window, 40px targets, collapsible sidebar drawer.
- `Unload()` and re-initialise support.

## 3. Requirements

- Roblox Luau, client-side.
- `loadstring` and `game:HttpGet` if you load the library from GitHub. If your environment has no
  `loadstring`, paste `Library.lua` (or `init.lua`) into a `ModuleScript` instead and `require` it.
- No executor is required for the UI itself. Config persistence needs either `writefile`/`readfile`
  (a file-capable executor) or `getgenv()`; without either, `SaveConfig` returns
  `false, "no config storage available"` and the UI keeps working with defaults.
- Touch layout is implemented but has **not** been verified on a physical device. See section 17.

## 4. Installation

From GitHub:

```lua
local Boyfinity = loadstring(game:HttpGet(
    "https://raw.githubusercontent.com/Ridhohari2002/boyfinityUI/main/init.lua"
))()
```

From a local copy: put `Library.lua` in a ModuleScript named `Library` and `require` it.

```lua
local Library = require(script.Parent.Library)
local Window = Library:CreateWindow({ Title = "My Script" })
```

`init.lua` is the wrapper that adds `SetTheme`, `SetAccent`, `Notify`, `SetMenuKey`, `SetDPIScale`,
`SetWatermark`, `SetCustomCursor` and `Unload` on top of `Library.lua`; it loads `Library.lua` from
GitHub itself. If you load `Library.lua` directly, call `Library:*` and read `Library.Scheme` for
colours. Every element API is identical either way.

## 5. Creating a window

```lua
local Window = Boyfinity:CreateWindow({
    Title = "My Script",
    Subtitle = "Map name",
    Icon = 120508213351603,        -- Roblox asset id, or a Lucide name like "user"
    Footer = "v1.0.0",
    Theme = "Boyfinity",           -- or false to keep the palette
    Font = "Gotham",               -- Enum.Font.*, Font, or a string name
    FontSize = 12,
    Size = UDim2.fromOffset(720, 600),
    Center = true,
    NotifySide = "Right",          -- Left, Right, TopLeft, TopRight, BottomLeft, BottomRight
    SidebarWidth = 216,
    CornerRadius = 6,
    ShowMobileButtons = true,      -- touch devices only
    MobileButtonsSide = "Left",
    ShowCustomCursor = false,      -- hide the crosshair cursor
})
```

Returns the `Window` object. `Window.MainFrame`, `Window.TopBar`, `Window.Sidebar`, `Window.Content`
and `Window.ProfileBar` are exposed if you need them.

## 6. Creating a tab

```lua
local Main = Window:AddTab("Main", "user")               -- name, Lucide icon or asset id
local Key  = Window:AddKeyTab("Key System", "key")       -- tab with the key box helpers
```

A tab holds a left and a right column. Switching tabs preserves every element's state.

## 7. Creating a section

```lua
local Left = Main:AddLeftGroupbox("General", "settings")
local Right = Main:AddRightGroupbox("Visuals", "eye")
local Any = Main:AddGroupbox({ Side = "Left", Name = "Custom" })

local Tabs = Main:AddLeftTabbox()
local Inner = Tabs:AddTab("Extra")
```

`AddGroupbox` accepts `Name`, `Side` (`"Left"`/`"Right"`), `IconName`, `Description`.
`Groupbox:Destroy()` destroys the frame and every element inside it.

## 8. Controls

```lua
Box:AddLabel("Status: idle")                       -- plain label
Box:AddLabel("Long text", true)                    -- wrapped
Box:AddDivider()

Box:AddButton({ Text = "Run", Func = function() end, Tooltip = "Runs it" })

Box:AddToggle("Enabled", {
    Text = "Enable feature",
    Default = false,
    Tooltip = "Enables the feature",
    Callback = function(on) end,
})

Box:AddCheckbox("Check", { Text = "Visible check", Default = true, Tooltip = "..." })

Box:AddInput("Webhook", {
    Text = "Webhook",
    Default = "",
    Placeholder = "https://...",
    Finished = false,       -- true: Callback only on Enter/blur commit
    Numeric = false,        -- true: value is a number
    Tooltip = "...",
})

Box:AddSlider("FOV", {
    Text = "FOV", Min = 10, Max = 360, Default = 80,
    Rounding = 0,           -- decimal places, NOT a step size
    Prefix = "", Suffix = "",
    Tooltip = "...",
})

Box:AddDropdown("Hitbox", {
    Text = "Hitbox", Values = { "Head", "Chest" }, Default = "Head",
    Multi = false,
    Tooltip = "...",
})

Box:AddDropdown("Flags", {
    Text = "Flags", Values = { "A", "B" }, Multi = true,
    Default = { "A" },                  -- set or array both work
    Tooltip = "...",
})

Box:AddLabel("Colour", false, "..."):AddColorPicker("Accent", {
    Default = Color3.fromRGB(139, 92, 246),
    Tooltip = "...",
})

Box:AddLabel("Menu bind", false, "..."):AddKeyPicker("MenuKey", {
    Default = "RightShift",
    Mode = "Toggle",        -- Toggle | Hold | Always
    Tooltip = "...",
})
```

Every element returns an API object with `:SetValue`, `:GetValue`, `:OnChanged`, `:SetDisabled`,
`:SetVisible`, `:SetText` and `:Destroy`, plus type-specific helpers.

## 9. Callback and Changed

`Callback` is the field you pass in the info table. `OnChanged` attaches the same kind of handler
afterwards; calling it twice replaces the handler, it does not stack them.

```lua
local Toggle = Box:AddToggle("AutoFarm", { Text = "Auto farm", Default = false })

Toggle:OnChanged(function(value)
    -- value == Toggle.Value
end)
```

- Toggle/checkbox: `(boolean)`
- Slider: `(number)`
- Input: `(string)` or `(number)` when `Numeric = true`
- Dropdown single: `(string)`; multi: `(set)` where `{ [option] = true }`
- Colour picker: `(Color3)`
- Key picker: `OnChanged` receives the key string
- Key toggle: the toggle's own handler receives `(boolean)`

Config load applies values silently. Element `Callback`/`Changed` fire **only when you ask**:
`Library:ApplyConfig(data, true)`, `LoadConfig(name, true)` or `LoadAutoloadConfig(true)`. With any
other value (including omitted) they stay silent, so a load never fires side effects by accident.

For one hook after every successful load, register `OnConfigLoaded`. It runs after all values are
applied, whether or not callbacks fired:

```lua
local Handle = Boyfinity:OnConfigLoaded(function(data, firedCallbacks)
    -- data: applied config table; firedCallbacks: how many callbacks ran
    for flag, option in Boyfinity.Options do
        -- read option.Value and sync whatever the script keeps outside the UI
    end
end)

Handle:Disconnect()
```

`OnConfigLoaded` handlers are cleared by `Unload()` together with the other listeners; re-register
after a re-init.

## 10. SetValue and GetValue

```lua
Boyfinity.Options.FOV:SetValue(120)
print(Boyfinity.Options.FOV:GetValue())

Boyfinity.Toggles.Enabled:SetValue(true)
Boyfinity.Options.Flags:SetValue({ A = true, B = false })
```

`SetValue(value)` fires the callback unless you pass a second argument: `SetValue(value, true)` is
silent. Reading `Boyfinity.Options.Flag.Value` directly is the same as `:GetValue()`. Use
`Library.Options[key]` / `Library.Toggles[key]` to reach an element you did not keep a reference to.

## 11. KeyPicker and KeyToggle

Feature keybinds use one row: key + enable switch.

```lua
local Aim = Box:AddKeyToggle("AimKey", "AimEnabled", {
    Text = "Aimbot",
    Default = "MB2",
    ToggleDefault = false,
    Mode = "Hold",                  -- Toggle | Hold | Always
    Tooltip = "Activation key",
    ToggleTooltip = "Enables aimbot",
    ToggleCallback = function(enabled) end,
})

Aim:GetState()       -- live key state (Hold) or latched state (Toggle/Always)
Aim:GetEnabled()     -- the switch
Aim:SetEnabled(true) -- silent, fires the toggle callback
Aim:SetValue("F")    -- rebind
Aim:SetMode("Always")
```

Modes:

- `Toggle` — a key press flips the switch, even when it is off.
- `Hold` — the key only reports `:GetState() == true` while held; the switch stays in control.
- `Always` — fires on each press while the switch is on.

Behaviour: click the key button to listen, press a key or mouse button to bind, `Escape` or
`Backspace` cancels, clicking the key button again also cancels. While listening, the menu key and all
feature keybinds are suspended so a rebind cannot trigger the old binding. Right-click the key button
cycles the mode on desktop; on touch a small chip left of the button does the same.

Standalone `AddKeyPicker` is for system binds with no feature switch (menu key, toggle keybind menu).

## 12. Config system

```lua
Boyfinity:SetConfigFolder("boyfinityUI/MyMap")   -- before the Settings tab; isolates per map

Boyfinity:SaveConfig("main")        -- returns ok, err
Boyfinity:LoadConfig("main")        -- silent: element callbacks do not fire
Boyfinity:LoadConfig("main", true)  -- opt in: fires Callback/Changed for changed values
Boyfinity:ListConfigs()             -- { "main", ... }
Boyfinity:DeleteConfig("main")      -- also clears it as autoload

Boyfinity:SetAutoload("main")
Boyfinity:GetAutoload()
Boyfinity:ClearAutoload()
Boyfinity:LoadAutoloadConfig()      -- call once, after every element exists (silent)
Boyfinity:LoadAutoloadConfig(true)  -- same, with callbacks

local handle = Boyfinity:OnConfigLoaded(function(data, firedCallbacks) end)

local data = Boyfinity.Library:GetConfig()
Boyfinity.Library:ApplyConfig(data)        -- silent
Boyfinity.Library:ApplyConfig(data, true)  -- with callbacks
local json = Boyfinity:ExportConfig()
Boyfinity:ImportConfig(json)               -- silent; pass true for callbacks
```

After any successful load (silent or not), `OnConfigLoaded` handlers run once with the applied table
and the number of callbacks fired. Use that hook, or the `true` argument, to resync script state.

Storage: with `writefile` the config is `<ConfigFolder>/<name>.json` and the autoload name lives in
`<ConfigFolder>/autoload.txt`; nested folders are created. Without `writefile` everything goes to
`getgenv().boyfinityUI_Configs` / `boyfinityUI_Autoload` keyed by folder. With neither, save returns
`false, "no config storage available"`.

Names that are empty, `none`, or contain `/`, `\`, `..` are rejected as `invalid config name`.

## 13. Window visibility

```lua
Boyfinity:SetMenuKey("RightShift")
Boyfinity:ToggleWindow()          -- flip
Boyfinity.Library:SetWindowVisible(true)
```

The menu key is handled by the library; do not add a second callback that toggles the window. Setting
an empty or `"None"` menu key falls back to `RightShift`.

## 14. Sidebar API

```lua
Window:SetSidebarWidth(216)       -- desktop default
Window:SetSidebarVisible(false)   -- collapse the tab sidebar
Window:IsSidebarVisible()         -- boolean
```

On desktop the sidebar starts expanded and the drawer button is `nil`. On touch the sidebar takes 45%
of the window (132–200px), a topbar drawer button toggles it, choosing a tab collapses it, and
`Window.ActiveTabLabel` shows the current tab in the collapsed header.

## 15. Destroy and Unload

```lua
Box:AddToggle("Temp", { Text = "Temp" }):Destroy()   -- this element only
Box:Destroy()                                        -- the section and its elements

Boyfinity:Unload()                                   -- everything
```

`:Destroy()` unregisters from `Options`/`Toggles`, the section list, the keybind menu, and closes any
popup it owns, so a destroyed element is no longer written into configs and never fires again.
Destroying twice is safe. `Box:Destroy()` destroys its elements first.

`Unload()` disconnects every signal, closes open popups, clears the registries and destroys the
window, overlays and notification cards. It keeps four empty GUI roots alive so a later
`CreateWindow` renders in the same `ScreenGui` and re-attaches the global listeners exactly once.

```lua
Boyfinity:Unload()
-- later, in the same script
local Window = Boyfinity:CreateWindow({ Title = "Again" })
```

Do not reuse the old window object after `Unload`; build a new one.

## 16. Complete example

A ready-to-run script covering every component, config and cleanup is in
[`examples/BasicUsage.luau`](examples/BasicUsage.luau). `Example.lua` at the repo root is the larger
demo with the full Settings tab.

## 17. Limits

- UI only. No game logic, no data handling.
- Config storage depends on the environment (see section 12). Not available in plain Studio Play.
- The library is loaded once per script. Calling `CreateWindow` twice in one script creates a second
  window; call `Unload()` first if you want to replace it.
- Notification cards are not capped; flooding `Notify` stacks cards until each one expires.
- The virtual keyboard height is not exposed by Roblox, so a focused input near the bottom of a
  window can be covered by the on-screen keyboard. A focused text box never starts a window drag.
- Touch layout exists and is exercised as a code path, but **real-device verification is pending**.
  Treat mobile as implemented, not verified.
- Executor-specific behaviour (`gethui`, `cloneref`, file APIs, clipboard) is environment-dependent
  and outside what this repo tests.
- `loadstring` is required for the GitHub loader. Use a ModuleScript if your environment lacks it.

## Files

```
Library.lua           renderer, elements, config, lifecycle
init.lua              wrapper: themes, window, profile card, menu helpers
Library.d.luau        type definitions
examples/
  BasicUsage.luau     complete worked example
Example.lua           larger demo incl. the Settings tab
docs/index.html       documentation site
preview/index.html    interactive mockup
AGENTS.md             agent-facing usage and migration guide
LICENSE               MIT license notice (upstream)
NOTICE                provenance, attribution and third-party assets
```

## License and attribution

`LICENSE` is the MIT License text, kept from the upstream work this library models:

- **Upstream:** Obsidian by deividcomsono, MIT, <https://github.com/deividcomsono/Obsidian>.
  The API surface (window, tab, groupbox, element, option tables) follows that design.
- **This project:** the renderer, layout, widgets, profile card, themes, config system,
  notifications, dialogs, tooltips, keybind menu, responsive layout, docs, examples and tests are
  original to boyfinityUI. No Obsidian source file is copied here.

`NOTICE` records the provenance and the third-party assets in detail. No separate copyright line
naming a boyfinityUI copyright holder has been declared.

Third-party assets loaded at runtime:

- Lucide icons, ISC License, <https://lucide.dev> (loaded by `Library:SetIconModule` or the default
  loader; not bundled).

The MIT terms apply to the combined distribution; keep `LICENSE` and `NOTICE` with any copy.

## Credits

- Obsidian by deividcomsono (MIT). See `LICENSE` and `NOTICE`.
- Lucide icon set, fetched at runtime by `Library:SetIconModule` or the default loader.
