# Changelog

## 2.1.0

Stability pass across the whole library. No public API was renamed or removed.

### Fixed

- **Config load is silent by default, with an opt-in hook.** `ApplyConfig`, `LoadConfig`,
  `LoadAutoloadConfig` and `ImportConfig` only fire `Callback`/`Changed` when the trailing argument is
  `true` (e.g. `LoadConfig("main", true)`). `Library:OnConfigLoaded(fn)` / `Boyfinity:OnConfigLoaded(fn)`
  runs once after every successful load with `(data, firedCallbacks)`, until `Unload()` clears it.
- **Destroy unregisters.** Every element `:Destroy()` removes itself from `Options`/`Toggles`, the
  groupbox list, the keybind menu, and closes any popup it owns.
- **`AddKeyToggle` rows fully unregister.** Destroying the wrapper row used to leave the key in
  `Options`, the enabled state in `Toggles`, and the row in the keybind menu, so a destroyed keybind
  was still written into configs. It now clears both registries, removes its keybind-menu row, and
  cancels a pending capture. Destroying twice is safe.
- **`Box:Destroy()` destroys its elements.** The frame used to disappear while its toggles, sliders and
  keypickers stayed registered and kept being serialised into configs.
- **`Slider` exposes its track.** `Api.Track` is the real 4px track, so callers and tests can measure
  the value area instead of guessing geometry. Additive field only.
- **The custom cursor survives a re-initialise.** The `RenderStepped` cursor mover was registered once
  at load, so `Unload` disconnected it and a later `CreateWindow` left the crosshair frozen. It now
  lives in `Library.BindCursor()`, is re-attached with the other root signals, and `Library.CursorBound`
  tracks the state.
- **Notifications no longer sit on the crosshair.** `Left` and `Right` (the default) used
  `VerticalAlignment.Center`; both sides now anchor to the bottom. Corner names are unchanged.
- **`UpdateWarningBox` keeps the touch layout.** It used to force the desktop 50/50 columns back on a
  stacked mobile tab; the columns now stay full width and stacked when `Library.IsMobile` is set.
- **Keybind rebinding** can no longer leak: `Escape`/`Backspace` cancels, a second click cancels,
  `Destroy` and `SetDisabled(true)` cancel. Rebinding suspends the menu key and all feature keys.
- **Hold release** no longer fires `Callback(false)` for disabled or toggle-gated keybinds.
- **Unload** now disconnects the global key listeners and clears window/popup/overlay references.
- **Window drag** respects the UI scale, and no longer starts from the search box.
- **Window drag no longer throws.** The phase-1 guard read `InputObject.Target`, which does not exist,
  so every drag aborted with an error before it started. It now uses `GetFocusedTextBox()` and defers
  the drag start to the first pointer move.
- **Unload → re-initialise works.** `Unload` keeps the GUI roots alive and destroys only per-window
  objects, so a later `CreateWindow` renders instead of building inside a destroyed `ScreenGui`.
  `Library.Unloaded` is cleared and the global key listeners are re-attached exactly once.
- **`Escape` cancels a key capture.** It is consumed by CoreGui, so it used to be discarded by the
  `GameProcessed` gate. Cancel keys are now resolved before that gate.
- **Notifications survive `Unload`.** The stack that holds the toast cards is part of the GUI root, so
  it is kept and only the cards are cleared; rebuilding a window after unload still shows toasts.
- **`Unload` hides the custom cursor.** The cursor holder is part of the GUI root; leaving it visible
  pinned a crosshair at the last pointer position after unload.
- **Dropdowns:** popup is clamped to the viewport, an open popup refreshes after `SetValue`, multi
  values are copied and filtered to the current options, numeric defaults resolve to option indices.
- **Colour picker:** malformed colour values are rejected instead of throwing mid-config-apply, and
  drag listeners are disconnected instead of accumulating per open.
- **Sliders** clamp their default to `Min`/`Max` and round negative values symmetrically.
- **Inputs** rewrite their text to the parsed numeric value, and no longer fire `Changed` twice on blur.
- **Config names** reject empty, `none`, `/`, `\`, `..`. Deleting the autoloaded config clears the
  autoload, and `GetAutoload()` no longer returns configs that do not exist.
- **`SetMenuKey`** rejects empty and `None`, falling back to `RightShift`.
- **Tabs:** hiding the active tab switches to the next visible tab instead of leaving orphaned content.
- **KeyToggle:** the keybind tooltip and the switch tooltip no longer overwrite each other; the
  floating keybind menu shows the current key and mode; destroying the row also removes its label.
- **Notifications** no longer run close timers against destroyed cards after unload.
- Elements created with `Disabled = true` are dimmed and inactive from the start.
- **Disabling or unloading a Hold keybind** releases its held state instead of leaving it latched.
- `UnregisterElement` prunes `Library.Registry` entries whose instances were destroyed.
- Config apply skips `KeyPicker.Callback` (it carries the key string, not a state), so a KeyToggle
  switch no longer flips itself off before the saved toggle value is applied.

### Touch and mobile

- **Every gesture remembers its input.** Window drag, sliders and the colour picker track the
  `InputObject` that started them. A second finger no longer steers or cancels someone else's drag.
- **Colour picker drag ended by a key press.** Any `InputEnded` used to stop it, including a keyboard
  release. Only a pointer release stops it now.
- **Window drag is clamped.** A flick can no longer push the window fully off screen; 72px stays
  reachable. Bounds come from the popup layer, the only root in the same space as `AbsolutePosition`
  (a raw `ScreenGui.AbsoluteSize` compare is 58px off because of the top bar inset).
- **KeyPicker mode on touch.** A chip left of the key shows `Toggle`/`Hold`/`Always` and cycles on tap.
  Right-click still cycles on desktop, and `Api.ModeChip` is `nil` there.
- **Slider hit area.** The 4px track gets a transparent 26px strip on touch devices.
- **Dropdown rows** are 34px instead of 24px on touch devices.
- **Viewport scale** floor is 0.4 instead of 0.55, so the 720x600 window fits a 375pt phone instead of
  being clipped. Rotation or a resize re-clamps the window back on screen. (Touch no longer scales at
  all — see *Responsive layout* below.)

### Responsive layout

- **Touch does not scale the UI down.** `UIScale` stays at 1 and the window is fitted to the viewport
  (minimum 260px), so a 26px row no longer becomes 12px on a phone.
- **Rows are 40px on touch** (slider 56px with a 40px hit strip, dropdown rows 40px, key button and
  mode chip 30px, tab buttons 40px). Desktop keeps 26/30/46 and 36px tabs.
- **Sidebar drawer.** On touch the sidebar is 45% of the window (132-200px) and collapses on tab
  select; a topbar button toggles it, and the collapsed header shows the active tab name. New
  `Window:SetSidebarVisible` / `Window:IsSidebarVisible`. Desktop defaults are unchanged.
- **Columns stack on touch** instead of splitting the window width in half.
- **Topbar:** the search box shrinks to fit and a drawer button is inserted, so the title no longer
  runs under the search field on a 320px window.
- **Window clamp keeps the top-left corner reachable** when a window is taller or wider than the
  screen, and is applied once at creation on touch.
- **KeyPicker on touch** explains the limitation once: tapping starts a capture, tapping again
  cancels, and choosing a new key needs a physical keyboard.

### Tests

`python tests/config_regression_test.py` extended with contract checks for the above. See
`docs/audit/BOYFINITY_UI_FULL_AUDIT.md` for the full finding list, behaviour changes, limitations and
the Roblox manual test checklist.

Runtime verification runs in a live Studio client through the official Roblox MCP:
`tests/roblox/RuntimeTest.lua` plus `docs/audit/BOYFINITY_UI_ROBLOX_RUNTIME_TEST.md` (failing run that
found four more bugs) and `docs/audit/BOYFINITY_UI_PHASE3_FIX_VERIFICATION.md` (fixes, 94/94 pass).

### Known issues

Theme switching does not recolour every derived element yet; `KeyPicker.Mode` is not serialized;
the icon module is fetched unverified from GitHub. Details in the audit report.
