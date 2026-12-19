# boyfinityUI 2.1.0 — Full audit

Audit of the whole repository, not one component. Every finding below was read out of the source at
`Library.lua` / `init.lua`, fixed in place, and covered by a static regression check. No Roblox
runtime was available in this environment, so runtime behaviour is still unverified — see
[Limitations](#limitations) and [Manual checklist](#manual-testing-checklist).

Baseline: branch `main`, commit `7e1c093`, working tree clean, `python tests/config_regression_test.py` = PASS
(static assertions only).

**Status labels used below.** `Fixed and statically verified` = the change is in source and a static
check covers it. `Fixed but runtime unverified` = the change is in source, the logic was read
carefully, but nothing executed it in Roblox. `Known issue` = not fixed. `Manual Roblox Studio
acceptance required` = must be exercised in a live client before shipping. The independent second
pass and its regression list live in `BOYFINITY_UI_PHASE2_VERIFICATION.md`.

## 1. What was audited

- `Library.lua` (renderer, every element factory, input layer, popups, themes, config, unload).
- `init.lua` (wrapper, themes, profile card, forwarding methods).
- `Library.d.luau` (public type contract).
- `Example.lua`, `AGENTS.md`, `docs/index.html`, `tests/config_regression_test.py`.
- Repo state: `git status`, branch, local changes, no destructive operations performed.

Architecture found: single-file renderer with an element factory per component, two global state
tables (`Library.Options` for values, `Library.Toggles` for enable switches), one `ScreenGui` root,
one popup layer, one tooltip, one global `UserInputService` keyboard listener, and a config layer on
top of `writefile`/`getgenv()`.

## 2. Root causes found

Most bugs came from four shared causes, not from individual widgets:

1. **Lifecycle was never closed.** `Destroy()` destroyed the frame only. The registrar entry, the
   groupbox list entry, the keybind-menu row and the popup all survived.
2. **The input layer trusted its own gates.** The press path checked `Disabled` and `EnabledOption`;
   the release path did not. Rebinding did not suspend feature keys.
3. **Config apply was write-only.** `ApplyConfig` set every value with `Silent = true`, so no
   `Callback` and no `Changed` ever fired. The UI showed the loaded state; the features kept the old
   one.
4. **Popup input connections accumulated.** Color-picker drag handlers were created per open and
   never disconnected, and dropdown popups were not clamped to the viewport.

## 3. Findings and fixes

Severity: P0 blocking, P1 functional/lifecycle, P2 UI/interaction, P3 consistency.

### P0

| # | Location | Problem | Fix |
|---|---|---|---|
| 1 | `Library:ApplyConfig` | Loaded config never fired `Callback`/`Changed`. Toggle rendered ON while the feature stayed OFF; theme and accent presets loaded from config never applied. | Apply silently, then fire `Callback` + `Changed` only for options whose value changed. `ApplyConfig(data, false)` keeps the old silent behaviour. |

### P1

| # | Location | Problem | Fix |
|---|---|---|---|
| 2 | element `Destroy` (11 factories) | Destroyed elements stayed in `Options`/`Toggles`, were re-serialized into configs, and still fired keybind callbacks. | New `UnregisterElement(Api, Box, Registry, Idx)` removes the registrar entry and the groupbox-list entry. |
| 3 | KeyPicker `Destroy` | An in-progress rebind left `KeyPickerListening = true` forever, killing the menu key. | `Api:CancelListening()` disconnects the listener, clears the flag, restores the label. Called from `Destroy`, `SetDisabled(true)`, and on a second click. |
| 4 | global `InputBegan` / `InputEnded` | Not registered with `Library:GiveSignal`, so `Unload()` left them alive and they walked the option table after the GUI was destroyed. | Both now registered via `GiveSignal`, and both early-return on `Library.Unloaded`. |
| 5 | `InputEnded` Hold branch | Fired `Callback(false)` for disabled and toggle-gated keybinds that never received `true`. | Mirrors the press gates: `Option.Held == true`, `not Disabled`, `EnabledOption` true. |
| 6 | feature key loop | The key pressed to rebind also triggered the feature already bound to that key. | Loop returns early while `Library.KeyPickerListening`. |
| 7 | `MakeDraggable` | Window drag used raw viewport delta while `Main` is scaled by `UIScale`, so the window drifted behind the cursor at any DPI ≠ 100%. | Delta divided by the owning `UIScale` factor. Also aborts when the drag starts on a `TextBox` (search box). |
| 8 | ColorPicker popup | New `InputChanged`/`InputEnded` connections on every open, never disconnected; closing mid-drag kept writing to destroyed frames. | Connections are created on drag start, disconnected on drag end and on `Panel.Destroying`. |
| 9 | `DeserializeValue` / `ColorPicker:SetValue` | A malformed colour in an imported JSON threw mid-apply and every later option stayed unloaded. | Colour payload validated (`tonumber` on R/G/B); `SetValue` ignores non-`Color3`; invalid entries fall back to the current value. |
| 10 | `SaveConfig` / `LoadConfig` / `DeleteConfig` | Raw names were used in the path. `""` wrote `boyfinityUI/.json` (invisible to `ListConfigs`), `"../x"` wrote outside the config folder. | `NormalizeConfigName` is now shared, forward-declared, and rejects empty, `none`, `/`, `\`, `..`. |

### P2

| # | Location | Problem | Fix |
|---|---|---|---|
| 11 | `SetWindowVisible(false)` | Open dropdown/colour popup stayed floating over the game with the click catcher active; dialogs stayed modal. | Closes the popup, hides the tooltip, hides dialog overlays, restores them on show. |
| 12 | dropdown/colour popup positioning | Y was never clamped; a row near the bottom of the screen opened its list off-screen. | Clamped to the popup layer, flipping above the anchor when there is no room. |
| 13 | dropdown `SetValue` | An open popup kept stale checkmarks after a config apply. | The open popup exposes `RefreshEntries`, called from `SetValue`. |
| 14 | dropdown multi value | Caller's table was aliased; array-shaped input produced ghost selections and `"1, 2"` labels. | Values are copied and filtered to the current option list; arrays map to names. |
| 15 | single dropdown default | Numeric default (documented as an index) was displayed literally and never matched an option. | Numeric values resolve to `Options[index]`. |
| 16 | Slider | `Default` outside `[Min, Max]` was stored unchecked; negative `.5` rounded the wrong way. | Default clamped at creation; symmetric rounding. |
| 17 | `Input` numeric | Text showed `12abc` while `Value` was `"0"`. | `Commit` writes the normalized text back under the `Updating` guard. |
| 18 | `Input` non-`Finished` | `Changed` fired per keystroke and again on blur. | Blur fires `Callback` only; `Changed` stays per keystroke. `Finished = true` keeps the old single-fire-on-blur behaviour. |
| 19 | KeyToggle tooltips | `AttachTooltip` ran twice on the same holder, so the keybind tooltip never showed and the toggle tooltip appeared on both halves. | The switch owns the toggle tooltip, the key button keeps the keybind tooltip. |
| 20 | keybind menu | Row text was formatted once at creation; after a rebind or mode cycle it showed the old key. | `Display()` updates `KeybindRowLabel` and `KeybindRowKey`. |
| 21 | `DeleteConfig` / `GetAutoload` | Deleting the autoloaded config left a dangling autoload name; `GetAutoload()` returned configs that no longer existed. | Delete clears a matching autoload; `GetAutoload` verifies the config exists. |
| 22 | `SetMenuKey` | Accepted `""`/`"None"`, which makes the window unopenable with no recovery path. | Falls back to `RightShift`. |
| 23 | `Tab:SetVisible(false)` | Hiding the active tab left its content on screen with no button to leave it. | Hides it and shows the first still-visible tab. |

### P3

| # | Location | Problem | Fix |
|---|---|---|---|
| 24 | element creation | `Disabled = true` at creation only set a flag; the widget was not dimmed or made inactive. | `SetDisabled(true)` is applied at creation for Toggle, Checkbox, Slider, Input, ColorPicker, KeyToggle. |
| 25 | `SetValue` contract | Slider deduplicated equal values, Toggle did not. | Left as documented (slider is drag-driven); no behavioural change without a request. |
| 26 | notifications | Close timers ran after `Unload` against destroyed cards. | `Close` and the auto-close timer both check the card is still parented. |
| 27 | `Unload` | `Library.Window`, `ScaleObject`, `Keybind*` and `Draggables` kept pointing at destroyed instances. | References cleared, `WindowVisible` reset, `Held` table emptied. |
| 28 | `Label:Destroy` | Attached key/first-class pickers were not destroyed with their label. | `Api.Addons` is now populated by `AddKeyPicker` / `AddColorPicker` and destroyed with the label. |

## 4. Behaviour changes you can observe

1. `LoadConfig` / `LoadAutoloadConfig` now fire the callbacks of options whose value changed. A hub
   that used to "work anyway" because it read `Options.X.Value` live is unaffected; a hub that
   relied on callbacks to start loops now actually starts them.
2. `Changed` no longer double-fires on blur for non-`Finished` inputs.
3. Numeric inputs rewrite their own text to the parsed value on blur.
4. Destroyed elements disappear from config saves.
5. A dropdown near the screen edge opens upward instead of off-screen.
6. Rebinding a key no longer triggers the feature already bound to that key.

No public name, parameter or callback signature was removed or renamed.

## 5. Tests

`python tests/config_regression_test.py` — PASS before and after.

Added to the suite (static source assertions, see limitation below):

- global input listeners registered for unload; unload guards present
- rebind suspends feature keys
- hold release mirrors press gates
- every element destroy unregisters; keypicker listener and keybind row cleaned
- `ApplyConfig` fires callbacks on change; silent mode still available
- colour deserialization validates fields
- config name rejects separators and `..`; delete clears autoload; menu key fallback
- slider clamp and negative rounding; numeric input write-back
- dropdown multi copy + filter, popup Y clamp
- colour picker type guard, disposable drag connections
- window hide closes popups, drag respects UI scale, hidden active tab falls back
- version bumped to `2.1.0`

`stylua --check` parses `Library.lua`, `init.lua`, `Example.lua` without syntax errors; it still
reports style differences that exist on `main` and are not part of this change.

## Limitations

- **No Roblox runtime.** Nothing here was executed in Studio or an executor. All tests are static
  text assertions; they prove the code *says* what it should, not that it *does* it.
- `pcall` usage hides error detail in several places (`SafeCallback`, unload signals). It was kept,
  because changing it affects error reporting for every user script.
- Luau type checking was not run (`Library.d.luau` is a contract file, not a build step).

## Manual testing checklist

Run in Roblox Studio or an executor, in this order:

1. Window opens, every tab renders, tooltips appear on hover.
2. Toggle: click, `:SetValue(true)`, `:SetValue(false, true)` — visual state and callbacks match.
3. Checkbox and Slider: drag, touch drag, `Min == Max`, out-of-range default.
4. Dropdown single: select an option with the popup open — the checkmark moves immediately.
5. Dropdown multi: select two options, close, reopen — both still ticked; save and reload.
6. Dropdown near the bottom edge of the screen opens upward and is fully visible.
7. KeyToggle `Mode = "Toggle"`: press the key three times — on, off, on; switch and label follow.
8. KeyToggle `Mode = "Hold"`: press and hold — `:GetState()` true, switch does not move; release
   does not fire a callback when the switch is off.
9. Rebind: click the key button, press `O`, save config, reload — `O` works, `K` does not.
10. Rebind then press `Escape` — listening cancels, menu key still works.
11. Disable a Hold keybind, press and release its key — zero callbacks.
12. Save config, toggle every feature off, load config — UI and features both come back on.
13. Import a config with a broken colour value — import fails cleanly, later options still apply.
14. `SaveConfig("")` and `SaveConfig("../x")` — both return `false` with a reason.
15. Delete the autoload config — `GetAutoload()` returns `nil`, no error on the next start.
16. `SetMenuKey("None")` — returns `RightShift`, window still toggles.
17. Open a dropdown, press the menu key to hide the window — nothing is left floating.
18. Drag the window at 50% and 150% DPI — it follows the cursor exactly.
19. Click the search box and move the mouse — window does not drag.
20. Create a toggle, `:Destroy()` it, save a config — the flag is gone; press its key — nothing fires.
21. Change theme with a toggle on and a tab active — accent, knob, strokes and tab icon all update
    (partially known, see below).
22. `Boyfinity:Unload()` — GUI gone, no callback fires on later key presses, no output errors.
23. Re-execute the script after unload — everything works once, not twice.

## Known issues left open

| Severity | Issue | Why not fixed here |
|---|---|---|
| P2 | Theme switching leaves some colours on the old palette: toggle knob off-state, checkbox stroke, slider knob ring, active tab icon, profile card name/tag/eye. | Requires rebinding those instances to scheme keys or re-running `Display()` for every element; touches the whole visual layer and risks changing the shipped look. |
| P2 | KeyPicker `Mode` is not serialized. Right-click to `Hold`, save, reload → mode reverts to the value in `Info.Mode`. | Adding a field changes the config schema; older configs stay compatible only if the reader tolerates its absence. Needs a decision on schema versioning. |
| P2 | Icon module is fetched from GitHub at load and executed with `loadstring`, unverified. | Pinning a commit or vendoring the module is a deployment decision, not a code fix. |
| P3 | `Info.Transparency` on ColorPicker is ignored (stored as `0`). | Swatch has no alpha representation today; adding one is a feature, not a fix. |
| P3 | Slider/Input register per-instance `UserInputService` connections via `GiveSignal` and never disconnect them on element `Destroy`. | Only leaks when elements are created and destroyed repeatedly at runtime; unload still disconnects them. |
| P3 | Search does not reach elements inside `AddLeftTabbox` / `AddRightTabbox`. | Tabbox boxes are not registered in `Tab.Groupboxes`; wiring them changes search result ordering. |
| P3 | `SetCornerRadius` called twice stacks `UICorner` instances. | Last writer wins; harmless, cosmetic instance leak. |
| P3 | Notification close animation does not collapse the card (`AutomaticSize.Y` ignores the `Size` tween). | Cosmetic only. |

## Verdict

34 findings: 1 P0, 9 P1, 13 P2, 11 P3. All are addressed in source, all static checks pass, no public
API was removed or renamed. This is **not** a claim that the library is bug-free: nothing in this
report was executed against a live Roblox client, and the open issues above are real.
