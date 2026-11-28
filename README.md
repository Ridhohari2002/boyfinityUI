# boyfinityUI

A dark Roblox UI library. Own renderer, API modeled after [Obsidian](https://github.com/deividcomsono/Obsidian) (MIT, deividcomsono).

What it adds on top of that API:

- A profile card at the bottom of the sidebar: Roblox avatar, username, premium or free tag, and a name sensor button.
- Window identity: `Title`, `Subtitle`, Roblox asset `Icon`, `Font`, and `FontSize`.
- A mobile toggle button that opens and closes the window on touch devices.
- Four brand themes: Boyfinity, Midnight, Sakura, Mint.
- A wrapper API: `Boyfinity:CreateWindow`, `Boyfinity:SetTheme`, `Boyfinity:Notify`, `Boyfinity:Unload`.
- Built-in config save and load, with autoload overwrite.

![Preview](preview/preview.png)

## Quick start

```lua
local Boyfinity = loadstring(game:HttpGet("https://raw.githubusercontent.com/Ridhohari2002/boyfinityUI/main/init.lua"))()

local Window = Boyfinity:CreateWindow({
    Title = "boyfinityUI",
    Subtitle = "My Map",
    Icon = 120508213351603,
    Footer = "v2.0.0",
    Theme = "Boyfinity",
    Font = "Enum.Font.Gotham",
    FontSize = 12,
    ShowMobileButtons = true,
    MobileButtonsSide = "Left",
})

local Tab = Window:AddTab("Main", "user")
local Box = Tab:AddGroupbox({ Side = "Left", Name = "General" })

Box:AddToggle("Enabled", { Text = "Enable feature", Default = false })
```

## Profile card

```lua
local Profile = Window.ProfileBar

Profile:SetUser({
    Name = "mahi",
    Premium = true,       -- false renders the FREE tag
    Avatar = 123456789,   -- optional Roblox user id
})

Profile:SetPremium(false) -- flip the tag later

Profile.NameSensor:OnChanged(function(enabled)
    -- Hide or show player names in your renderer.
end)
```

The eye button toggles `Profile.NameSensor.Value` and masks the username on the card. The sensor is only state; your script decides what it hides.

## Themes

```lua
Boyfinity:SetTheme("Boyfinity")
Boyfinity:SetTheme("Midnight")
Boyfinity:SetTheme("Sakura")
Boyfinity:SetTheme("Mint")

Boyfinity:SetTheme({
    BackgroundColor = Color3.fromRGB(8, 8, 12),
    MainColor = Color3.fromRGB(18, 18, 26),
    AccentColor = Color3.fromRGB(255, 94, 168),
    OutlineColor = Color3.fromRGB(40, 40, 54),
    FontColor = Color3.fromRGB(255, 255, 255),
})
```

## Files

```
boyfinityUI/
  init.lua              wrapper: themes, window, profile card
  Library.lua           renderer and element API
  Example.lua           full demo script
  preview/index.html    interactive UI mockup
  docs/index.html       documentation site
```

## Config

```lua
Boyfinity:SaveConfig("main")
Boyfinity:LoadConfig("main")
```

Every option and toggle is serialized. With `writefile` the config lands in `boyfinityUI/<name>.json`; without it, in `getgenv().boyfinityUI_Configs`.

The Settings block rejects empty and `"none"` names, saves an autoload, and can overwrite the stored autoload after the user changes a feature.

## Docs and preview

Open `preview/index.html` in a browser to click through the UI. Open `docs/index.html` for the documentation site. Both are static files, no build step.

`AGENTS.md` is the agent-facing guide: usage rules plus migration tables for Rayfield, Fluent, WindUI, Kavo, Orion, and Linoria/Obsidian, with an adapter shim pattern for scripts whose logic must not change.

## Website and Vercel

The repo root is a static site:

- `/` landing page
- `/docs` documentation, clean URLs on Vercel (`/docs/profile-bar`)
- `/preview` interactive preview

To deploy: import this repo on Vercel, framework preset **Other**, no build command, output directory `.`. `vercel.json` rewrites `/docs/:path*` to the docs app. On GitHub Pages the docs fall back to hash routes automatically.

## Credits

- Obsidian by deividcomsono, MIT. The full license is in `LICENSE`.
- Lucide icon set, fetched by the library at runtime.
