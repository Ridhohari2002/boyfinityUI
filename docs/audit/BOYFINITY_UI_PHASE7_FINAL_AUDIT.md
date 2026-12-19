# boyfinityUI 2.1.0 — Phase 7 final audit (desktop release candidate)

Full source audit, desktop regression, Studio runtime verification and documentation review for the
2.1.0 working tree. No commit, no push, no place save.

- Date: 2026-12-01
- Studio: `Place1`, local, `persistedToCloud = false`
- Runtime: source injected into `ReplicatedStorage.BOYFINITY_TEST` over a local HTTP server, executed
  in `Client` during Play through the official Roblox Studio MCP
- Viewport: 1432x793 (Studio window)
- Library: `Library.lua` 171676 bytes / 5664 lines, `Version = "2.1.0"`
- Tests: `tests/roblox/RuntimeTest.lua` 42292 bytes, `tests/roblox/StressHarness.lua`,
  `tests/config_regression_test.py` 16764 bytes

## 1. Executive summary

Desktop is clean. 168 runtime assertions pass, the 20-cycle lifecycle stress is flat, the Output log
holds only `Hello world!`, the public API is unchanged (49 global methods, nothing removed), and the
Python and stylua checks pass.

Three real defects were found by this audit and fixed, all in destroy/registry ownership:

1. `AddKeyToggle(...):Destroy()` left the key in `Options`, the enabled state in `Toggles`, and the
   row in the keybind menu, so destroyed keybinds were still serialised into configs.
2. `Box:Destroy()` destroyed the frame but left every element registered.
3. `Library.d.luau` did not describe 14 public methods, and `docs/index.html` had no entry for the
   phase-6 drawer API.

Two smaller corrections: a stale comment (26px vs 40px hit strip) and an additive `Slider.Track`
field that the audit needed to measure the real value area.

Verification boundaries are recorded rather than papered over: the MCP keyboard tool is broken in this
build (`Argument 2 missing or nil`), config storage needs an executor, and touch input does not exist
in Studio. Those items are marked unverified below, not PASS.

**Decision: `READY_WITH_KNOWN_LIMITATIONS`.** No P0/P1 open, no regression, no runtime error. The
open items are P2/P3 limitations with documented scope.

## 2. Source audit coverage

| Area | Method | Result |
|---|---|---|
| Window lifecycle | Read `CreateWindow`, `Unload`, re-init branch, persistent-root list; runtime `Unload`/re-init × 20 | No defect. Re-init re-attaches key + root signals exactly once |
| Multiple `CreateWindow` | Runtime: 4 windows created in one session | Two live windows stack; +7 signals per window. Unchanged by design (see §5) |
| Input lifecycle | Read `BindKeyInput`, keypicker listener, drag/element ownership; runtime click + drag | No duplicate listener. Focused `TextBox` blocks drag; blur restores it |
| Components | Read all 10 factories + every `Api:Destroy`; runtime click per component | Two registry leaks found and fixed (§4) |
| Popup lifecycle | Read `OpenPopup` flip logic, `ClosePopup`, catcher; runtime open/close/flip/unload | No defect. Flip verified by shrinking the layer |
| Config system | Read `GetConfig`/`ApplyConfig`/`SaveConfig`/`LoadConfig`/autoload/`NormalizeConfigName`; runtime apply | Callback semantics correct: 0 on identical, 1 per changed value, 0 when silent |
| Memory / leaks | Runtime registry and signal counts before/after destroy, unload, re-init | Fixed leaks now unregister; `Signals` returns to 0 on unload |
| Types | Compared `Library.d.luau` against the implementation | 14 methods missing, added |

## 3. Findings before changes

| ID | Sev | Location | Impact | Repro |
|---|---|---|---|---|
| F1 | P2 | `Library.lua` KeyToggle `Api:Destroy` (~L2703) | A destroyed keybind stayed in `Options`/`Toggles`, kept a live row in the keybind menu, and was still written into saved configs | Build a KeyToggle, `:Destroy()`, then read `Options`/`Toggles`/`GetConfig()` → all still held the row |
| F2 | P2 | `Library.lua` `Box:Destroy` | Groupbox destroyed visually while its toggles/sliders/keypickers stayed registered | `Box:Destroy()` then read `Toggles` → row still present |
| F3 | P2 (docs) | `Library.d.luau` | 14 public methods undeclared (`AddToRegistry`, `RemoveFromRegistry`, `UpdateColorsUsingRegistry`, `GetIcon`, `GetCustomIcon`, `CreateIcon`, `ClosePopup`, `SetIconModule`, `SetBackgroundImage`, `SetAlwaysOnTop`, `SetSnapping`, `GetBetterColor`, `GetLighterColor`, `GetDarkerColor`) | Compare `function Library:X` against the type file |
| F4 | P2 (docs) | `docs/index.html` | Window methods table lacked `SetSidebarVisible`, `IsSidebarVisible`, `DrawerButton`, `ActiveTabLabel`; body text still said "mobile scaling" | Open the Window page |
| F5 | P3 | `Library.lua` slider comment | Comment claimed a 26px hit strip; the code uses `Library.Touch.Row` (40) | Read the comment |
| F6 | P3 | `Library.lua` `ElementFactory.Slider` | `Api.Track` not exposed, so callers could not address the real value area | `Test.Handles.Slider.Track` → `nil` |

Evidence for F1 before the fix, captured in Studio:

```
{ keyInOptions: true, toggleInToggles: true, keyRowParented: true,
  cfgHasKey: true, cfgHasToggle: true }
```

`plainAfter: false` in the same probe proved plain toggles already unregistered correctly, so the
defect was specific to the `KeyToggle` wrapper.

## 4. Findings fixed

All four code/doc fixes are narrow and additive apart from the two destroy paths, which now honour the
contract `AGENTS.md` already documented.

1. KeyToggle destroy clears both registries and the keybind row:
```lua
pcall(KeyApi.CancelListening, KeyApi)
if KeyApi.KeybindRow then ... end
if Library.Options[KeyIdx] == KeyApi then Library.Options[KeyIdx] = nil end
if Library.Toggles[ToggleIdx] == ToggleApi then Library.Toggles[ToggleIdx] = nil end
ToggleApi:Destroy()
Label:Destroy()
```
2. `Box:Destroy` clones `Box.Elements`, empties it, and calls `Destroy` on each element before removing
   the frame.
3. `Library.d.luau`: 14 declarations added; nothing renamed or removed.
4. `docs/index.html`: drawer API rows added; "mobile scaling" replaced with the fit-to-viewport
   behaviour; `Slider.Track` added to the type surface.

Not changed, deliberately:

- Multiple `CreateWindow` still stacks windows. Auto-destroying the previous window would silently
  discard caller state and shift destructive behaviour onto a public API; documented instead.
- Notification cards remain unbounded. Capping them changes a documented visual behaviour.
- The 58px inset between CoreGui GUI space and the real screen edge is untouched; `KeepOnScreen`
  already clamps inside that space.

## 5. Findings still open

| ID | Sev | Status | Note |
|---|---|---|---|
| O1 | P2 (limitation) | Open | Two `CreateWindow` calls produce two live windows; each adds 7 signal bindings. Measured with 4 windows: `windows 1→4`, `signals 11→18→25→32`. Use one window per script, or `Unload` first |
| O2 | P2 (limitation) | Open | Config storage requires `writefile`/`getgenv`. In Studio Play `SaveConfig` returns `false, "no config storage available"`, so the storage layer itself is unverified here; `GetConfig` → `ApplyConfig` round-trip is verified |
| O3 | P3 (limitation) | Open | Notification cards are not capped: 12 `Notify` calls left 12 cards |
| O4 | P3 (limitation) | Open | CoreGui parenting puts the GUI origin at `y = -58`; the bottom 58px strip has no UI and outside-clicks there are inert. `KeepOnScreen` clamps to the same rect, so nothing lands off-screen |
| O5 | Known limitation | Open | Virtual keyboard height is not exposed by Roblox; no repositioning is attempted (phase 6) |
| O6 | Known limitation | Open | Real touch input unverified (phase 6) |

## 6. Desktop runtime results

Interactive, mouse-driven, in a live Studio Play session:

| # | Check | Result |
|---|---|---|
| 1 | `CreateWindow` + visibility | window 720x600, visible, one active tab |
| 2 | Window drag from the topbar | `120,22` → `190,82` (+70/+60) |
| 3 | Drag starting inside a focused `TextBox` | window did not move |
| 4 | Button | 1 callback |
| 5 | Toggle | `false → true`, 1 callback |
| 6 | Checkbox | `false → true`, 1 callback |
| 7 | Dropdown single-select | `A → C`, 1 callback, entries 22px |
| 8 | Dropdown multi-select | `{} → {X,Y,Z}`, 1 callback per tap, popup stayed open |
| 9 | Slider | click at 25% → `25` (1 callback); drag to 75% → `75` |
| 10 | Input | focus reported by `GetFocusedTextBox()`; blur restored dragging |
| 11 | Colour picker | popup opened, layer visible, value preserved |
| 12 | KeyPicker | click starts capture, second click cancels, value unchanged |
| 13 | KeyToggle toggle switch | enabled `true`, exactly 1 callback |
| 14 | KeyToggle Hold row | row rendered with its switch; state behaviour needs a key press (O7) |
| 15 | KeyPicker mode cycle | right-click `Toggle → Hold` |
| 16 | Menu key (`RightShift`) | not exercised — keyboard tool unavailable (O7) |
| 17 | Popup open/close | open on `Select`, outside click at (200,400) closed it |
| 18 | Dropdown flip near the edge | with a 320px layer, popup moved above the field (`popupBottom 434 < selectTop 438`) |
| 19 | Notification | card created, 1 card, side `Right` |
| 20 | Tab switching | `Main → Second → Main`, toggle and key state preserved |
| 21 | Sidebar drawer absent on desktop | `Window.DrawerButton = nil` |
| 22 | ModeChip absent on desktop | `ModeChip = nil` on both key rows |
| 23 | Touch strip absent on desktop | slider uses the 4px track |
| 24 | Config save/load | storage unavailable in Studio (O2); `ApplyConfig` semantics verified |
| 25 | Destroy | registry cleared, double destroy safe |
| 26 | Unload | popup closed, `Options` 0, `Toggles` 0, `Signals` 0, windows 0, 4 persistent roots |
| 27 | Re-initialise | 1 window, 11 signals, key + root listeners rebound, elements register |

O7: keyboard simulation. `user_keyboard_input` fails for every action shape with
`Argument 2 missing or nil`, including `keyPress`/`keyDown`. Key-driven behaviour (menu key, Hold
state, Escape/Backspace cancellation, feature keybinds) is therefore **SKIPPED** this phase. It stays
covered by the phase-3 fixes and the static assertions, not by a fresh runtime pass.

## 7. Regression results

| Suite | Result |
|---|---|
| `Test.RunAutomated` | **66/66 PASS** |
| `Test.RunUnload` (lifecycle + behaviour group) | **80/80 PASS** |
| `Test.RunPhase7` (new destroy/registry group) | **22/22 PASS** |
| Phase-5 mobile code path (`Test.BuildMobile` + `MobileCheck`) | **14/14 PASS** |
| Total runtime assertions | **182** (66 + 80 + 22 + 14) |

New phase-7 assertions (all PASS):

- key row and toggle row registered before destroy; keybind menu row exists
- key removed from `Options`, toggle removed from `Toggles`, keybind row destroyed
- destroyed key and toggle absent from `GetConfig()`
- double `Destroy` does not error
- plain toggle unregisters
- destroying a dropdown does not error, unregisters, popup layer closed
- `Box:Destroy` leaves 0 elements, unregisters slider and keypicker
- `Unload` clears `Options`/`Toggles`, closes the popup layer
- re-init registers the key and toggle, one global input binding

Static checks:

| Check | Result |
|---|---|
| `python tests/config_regression_test.py` | **PASS** (now includes 11 phase-7 assertions) |
| stylua Luau parse (`Library.lua`, `RuntimeTest.lua`, `Example.lua`, `init.lua`, `Library.d.luau`) | parses; formatting diffs are pre-existing |
| `git diff --check` | clean (LF/CRLF warnings only) |
| Output log | `Hello world!` only |

## 8. Lifecycle results

20 cycles of build → open popup by click → `Unload` → re-init, identical every cycle:

| Metric | Value across 20 cycles |
|---|---|
| Popup opened before unload | 20/20 |
| Main frames after unload | 0 |
| Notifications after unload | 0 |
| Cursor visible after unload | false |
| Signals after unload | 0 |
| ScreenGuis after unload | 1 |
| Persistent roots | 4 |
| Descendants after unload | 19 |
| Main frames after re-init | 1 |
| Signals after re-init | 11 |
| Descendants after re-init | 154 |
| Key/root listeners after re-init | true / true |

`descRe` moved from 139 (phase 5) to 154 because the harness window now carries the phase-7 rows; the
value is identical in all 20 cycles, so it is a constant, not growth.

## 9. Public API comparison

| Surface | Before | After | Removed |
|---|---|---|---|
| Global `function X:Y` methods (`Library`, `Window`, `Tab`, `Box`, `Dialog`, `Loading`, `Label`, `Api`, `Cursor`, `Profile`) | 49 | 49 | none |
| `Window` methods | 11 | 13 | none | 
| `Api` (element) methods | 28 | 29 | none |
| All counted method names | 126 | 129 | none |

Additions only: `Window:SetSidebarVisible`, `Window:IsSidebarVisible` (phase 6), `Api.CancelListening`
(phase 3), plus the additive `Slider.Track` field and the type declarations. No signature changed,
no default changed, `Example.lua` untouched.

`Library.d.luau` compatibility notes:

- `SetTheme` is declared on the `Library` type although the core table has no `SetTheme`. This is
  intentional: the file types the `Boyfinity` facade, whose `SetTheme` comes from `init.lua`. Not a
  defect, but worth knowing when reading the file.
- The 14 added declarations match the implementation signature-by-signature, including the no-op
  `SetBackgroundImage` / `SetAlwaysOnTop` / `SetSnapping` stubs.

## 10. Documentation review

| File | State |
|---|---|
| `README.md` | Versions consistent (2.1.0). No device-verified claim. Unchanged this phase |
| `CHANGELOG.md` | Added phase-7 entries for the two destroy fixes and `Slider.Track` under 2.1.0 → Fixed |
| `AGENTS.md` | Destroy paragraph extended with `Box:Destroy` owning its elements and the double-destroy guarantee |
| `Library.d.luau` | 14 declarations added; drawer fields already present from phase 6 |
| `docs/index.html` | Drawer API rows added, "mobile scaling" corrected to fit-to-viewport, footer version 2.1.0 |
| `Example.lua` | Parses, no deprecated calls, `AddKeyToggle` used for feature keybinds |
| Audit reports | Phase 1–6 untouched |
| Version | `2.1.0` in `Library.lua`, `init.lua`, README, docs. Not bumped |

No documentation promises an unverified capability: mobile is described as implemented, never as
device-verified.

## 11. Known limitations

1. Virtual keyboard size is not exposed by Roblox → no keyboard-avoidance logic (phase 6).
2. Touch input cannot be synthesised here → mobile stays unverified (phase 6).
3. Config storage needs `writefile` or `getgenv`; Studio Play has neither → storage unverified (§6 O2).
4. Keyboard simulation is broken in this MCP build → key-driven paths unverified this phase (§6 O7).
5. `CreateWindow` twice stacks windows (§5 O1).
6. Notification cards are unbounded (§5 O3).
7. Bottom-most 58px of CoreGui space has no UI; outside-clicks there are inert (§5 O4).
8. Label text stays 11–12px even on the 40px touch rows.
9. No soak run beyond 20 cycles.

## 12. Mobile status

Unchanged since phase 6: `DESKTOP_VERIFIED_MOBILE_PENDING`. Phase-5 mobile code path still passes
14/14 after the destroy fixes; the phase-6 layout (fit-to-viewport, 40px rows, drawer, stacked
columns) is intact. No new mobile work was done in this phase, per the brief. Real touch verification
still requires a device pass using `BOYFINITY_UI_PHASE6_RESPONSIVE.md` §7.

## 13. Release recommendation

**`READY_WITH_KNOWN_LIMITATIONS`**

- No P0, no P1.
- Desktop runtime PASS on every item that this environment can drive (27 checks, keyboard rows
  explicitly SKIPPED).
- Automated regression PASS: 182 runtime assertions, static suite PASS, stylua parses, diff clean.
- Lifecycle PASS: 20/20 identical cycles, no growth, no orphaned window.
- API backward compatible: 49 → 49 global methods, additions only.
- Documentation consistent with the implementation after this phase's corrections.

Remaining blockers for a *fully* verified release are environmental, not code: an executor to exercise
config storage, a working keyboard simulation (or a device) for key paths, and a touch device for
mobile. None of them is a desktop defect.

This recommendation is not permission to commit, push, publish or save the place. All changes are
uncommitted in the working tree and await explicit approval.
