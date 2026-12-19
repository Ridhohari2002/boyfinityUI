# boyfinityUI 2.1.0 — Phase 4 release readiness

Independent pre-release pass: repeated lifecycle stress, persistent-GUI investigation, input stress,
touch assessment, full regression. Ran in a live Studio client through the official Roblox MCP.

- Date: 2026-12-01
- Studio: `Place1`, local, `persistedToCloud = false` (never saved)
- DataModels: `Edit` for source injection, `Client` during Play
- Library under test: working tree `Library.lua` (162204 bytes)
- Harnesses: `tests/roblox/RuntimeTest.lua`, `tests/roblox/StressHarness.lua` (new)

## Verdict

**NEEDS FIXES → fixed during this phase → decision below.**

Two real defects were found by the stress pass and fixed:

1. `Unload` destroyed the notification stack, so notifications stopped appearing after a
   re-initialisation.
2. `Unload` left the custom cursor holder visible, pinning a crosshair at the last pointer position.

After the fixes: 20/20 stress cycles flat, 97/97 runtime assertions pass, console clean.

**Final decision: READY FOR RELEASE CANDIDATE**, with the unverified areas listed in §7.

---

## 1. Repeated lifecycle stress — 20 cycles

Each cycle, driven through real UI:

1. `CreateWindow` + Tab + Groupbox
2. Toggle, Dropdown, Slider, Input, standalone KeyPicker
3. Open the dropdown popup with a real mouse click at the computed widget rect
4. Fire a notification (`Time = 600`, so it stays)
5. `Unload()`
6. Snapshot
7. `CreateWindow` again
8. Snapshot

All 20 cycles (10 before the notification fix exposed the bug, 20 after), every row identical from
cycle 1:

| Metric | After `Unload` | After re-init |
|---|---|---|
| `ScreenGui` named `boyfinityUI` in CoreGui | 1 | 1 |
| `MainFrame` (`Main`) count | **0** | **1** |
| Persistent roots (attribute on `ScreenGui` children) | 4 | 4 |
| Active popup frames | 0 | 0 |
| Notification cards | **0** | **1** |
| Tracked listeners (`#Library.Signals`) | **0** | **11** |
| `Library.Unloaded` | `true` | `false` |
| `BindKeyInput` / `BindRootSignals` bound | `false` / `false` | `true` / `true` |
| `ScreenGui` descendants | 19 | 139 |
| `ScreenGui.Parent` | `CoreGui` | `CoreGui` |
| Custom cursor holder visible | `false` | `true` |

No growth across cycles: descendants, listeners, main frames and roots are constant from cycle 1 to
cycle 20. `StressHarness` recorded 70 snapshots with `errors = []`.

Popup opened successfully in **20/20** cycles.

### Defect A found here — notifications dead after re-init

`Unload` cleared every child of `NotifyLayer`, which included `NotifyStack` — the frame notifications
are parented to. After a re-init, `Notify` parented cards into a destroyed stack, so nothing appeared.
This is a regression introduced by the phase-3 `Unload` rewrite.

Fix: `NotifyStack` is flagged persistent like the other roots; `Unload` clears only its `GuiObject`
cards and keeps the `UIListLayout`/`UIPadding`.

### Defect B found here — cursor left visible after unload

`Unload` restored the system mouse icon but never hid `CursorHolder`, which survives as a persistent
root. After unload a crosshair stayed pinned at the last pointer position with no RenderStepped left to
move it.

Fix: `Unload` calls `Library:SetCustomCursor(false)`, which hides the holder and restores the system
cursor in one place.

## 2. Persistent GUI verification

After `Unload` the hierarchy is exactly:

```
ScreenGui 'boyfinityUI'            (CoreGui)
├── Frame                          NotifyLayer
│   └── Frame                      NotifyStack   (persistent)
│       ├── UIListLayout
│       └── UIPadding
├── Frame  (Visible=false)         PopupLayer    (persistent)
│   └── TextButton                 PopupCatcher
├── Frame  (Visible=false)         TooltipBox    (persistent)
│   ├── UICorner, UIStroke, UIPadding, UISizeConstraint
│   └── TextLabel
└── Frame                          CursorHolder  (persistent, Visible=false)
    └── Frame
        ├── 4 x Frame (crosshair arms)
        └── ImageLabel
```

19 descendants total, 13 of them `GuiObject`.

| Question | Answer |
|---|---|
| Do they have to be persistent? | `ScreenGui` yes — `CreateWindow` parents into it. The three layers hold long-lived wiring: the popup catcher connection, the tooltip position state, the notification stack and list layout. Recreating them would mean re-creating and re-binding that wiring on every cycle, which is exactly the class of bug this phase just fixed twice. |
| Can they be recreated safely? | Technically yes, but each carries a connection or layout object that would have to be rebuilt and re-bound. Keeping them is the lower-risk design. They are empty, invisible containers. |
| Do they hold old objects or connections? | No. `#Library.Signals == 0`, `#Options == 0`, `#Toggles == 0`, zero notification cards, zero popup frames beyond the catcher, no `Main` frame, tooltip hidden with no owner. |
| Is the hierarchy still correct after 20 cycles? | Yes — identical parent, child count and descendant count from cycle 1 to 20. |

No change was made just to remove the frames; they are intentional and documented in `AGENTS.md`.

## 3. Input stress

All through real MCP mouse/keyboard events on a live window.

| Scenario | Expected | Observed |
|---|---|---|
| `RightShift` menu key | hides then shows the window | off → on |
| KeyPicker rebind | captures the new key, stops listening | `F3`, listening `false` |
| KeyPicker `Escape` | cancels, key unchanged | listening `false`, key `F3` |
| KeyPicker `Backspace` | cancels, key unchanged | listening `false` |
| KeyPicker second click | cancels | listening `false` |
| KeyToggle `Mode = "Toggle"` (`MB2`) | flips the row switch | `false → true` |
| KeyToggle `Mode = "Hold"` (`H`) | pressed while held | `state = true` |
| Hold disable while held | clears held state | `state = false` |
| Hold key up | releases | `state = false` |
| Mouse drag | window follows | `+70/+60` px within a cycle |
| Drag starting on the search `TextBox` | window does not move, box focused | unchanged, `FocusLost` not needed |
| Dropdown popup | opens, closes on outside click | `Visible true → false` |
| `Unload` while a key capture is armed | no error, capture dropped | `ok`, listening `false`, `Options = 0` |
| `Unload` while a Hold key is down | no error, no stuck state | `ok`, `Options = 0`, release after unload harmless |
| Duplicate callbacks | one per press | keybind counter `+1` per flip across cycles |

Roblox Output for the session: `Hello world!` only — no errors.

## 4. Mobile / touch assessment

MCP exposes `user_mouse_input` and `user_keyboard_input` only. `VirtualInputManager` is present in
Studio but `SendMouseButtonEvent` fails with `lacking capability RobloxScript`, so no synthetic touch
input was possible. **Touch: SKIP, not verified.**

Code review of touch compatibility:

| Path | Touch-safe? |
|---|---|
| `MakeDraggable` | yes — accepts `UserInputType.Touch` in `InputBegan`, `InputChanged`, `InputEnded`; the TextBox guard is input-type agnostic |
| Toggle / Checkbox | yes — `MouseButton1Click` fires for taps |
| Slider | yes — `Track.InputBegan` accepts `Touch`, `InputChanged` follows |
| Dropdown | yes — opens on tap; items are TextButtons |
| Input | yes — FocusLost on tap-away |
| KeyPicker bind | yes — tap to listen, tap a key on the on-screen keyboard |
| KeyPicker **mode cycle** | **no** — right-click has no touch equivalent, and no long-press handler exists |
| Custom cursor | automatically hidden (`MouseEnabled == false`) |
| Mobile open/close button | `Library.IsMobile` gate |

Manual touch checklist (Studio device emulator or a phone):

1. Device tab → iPhone / iPad. Toggle a switch, drag a slider, open a dropdown, type in an input.
2. Drag the window by the title bar; then drag starting inside the search box (must not move).
3. Tap the key button, bind a key with the on-screen keyboard, then tap it again to cancel.
4. Confirm the crosshair cursor does not appear and the system tap indicator does.
5. Note: changing a keybind's mode currently requires a mouse right-click. Decide whether a
   long-press handler is needed.

## 5. Full regression

| Check | Result |
|---|---|
| `python tests/config_regression_test.py` | **PASS** (added assertions for the notification stack and cursor hide) |
| Stylua Luau parse (`--check`) | parses `Library.lua`, `RuntimeTest.lua`, `StressHarness.lua`; style differences remain (pre-existing on `main` for `Library.lua`) |
| `git diff --check` | clean (only LF/CRLF warnings) |
| Runtime suite | **97/97 PASS**, 0 FAIL, 0 SKIP |
| Output inspection | clean |
| Public API surface | 49 methods on baseline, 49 now, **none removed, none renamed** |
| Version consistency | `Library.lua`, `init.lua`, `README.md` = `2.1.0`; `docs/index.html` footer/example were still `2.0.0` → updated to `2.1.0` |
| `Library.d.luau` | documents `ApplyConfig(..., fireCallbacks?)` and `KeyPicker.CancelListening` |

Stress after the two fixes: 20/20 cycles flat, 0 errors, no instance growth.

## 6. Files changed in this phase

| File | Change |
|---|---|
| `Library.lua` | `NotifyStack` marked persistent; `Unload` clears notification cards only and hides the cursor via `SetCustomCursor(false)` |
| `tests/roblox/StressHarness.lua` | new — cycle driver + metrics |
| `tests/config_regression_test.py` | assertions for the notification stack and cursor hide |
| `CHANGELOG.md` | notification and cursor fixes |
| `docs/index.html` | version strings `2.0.0` → `2.1.0` |
| `docs/audit/BOYFINITY_UI_PHASE4_RELEASE_READINESS.md` | this report |

No API, visual design, or `AddKeyToggle Mode = "Toggle"` change.

## 7. Risks not covered

1. **Touch is unverified.** Everything touch-related in §4 is code reading, not execution.
2. **One place, one session.** All evidence is from a stock Baseplate in Studio with plugin identity
   GUI parenting. Executor-only paths (`gethui`, `writefile`, clipboard) were not exercised.
3. **Executors parent to a hidden GUI.** With `gethui`, `ScreenGui` lives there; the persistent-root
   design is unchanged but that parent was never tested.
4. **A four-frame residue after unload** (`ScreenGui` + three layers + cursor holder) is by design.
   It shows in a "print all children of CoreGui" audit of an unloaded script. Documented in
   `AGENTS.md`.
5. **KeyPicker mode cycling needs a right-click** — no touch path.
6. **No long-running soak.** 20 cycles in ~1 minute is not a 30-minute session. No memory sampling
   beyond instance and listener counts.
7. **`docs/index.html` example footer** is documentation text, not generated from the library.

## 8. Decision

**READY FOR RELEASE CANDIDATE.**

Grounds: 97/97 runtime assertions, 20/20 lifecycle cycles flat with zero errors, no API surface change,
no output errors, both defects found during this phase fixed and re-verified, documentation version
consistent.

Conditions before tagging, not blockers for the candidate:

- Manual touch pass on a device emulator using the checklist in §4.
- One real-executor smoke test (load `init.lua` from the repo, open the window, save/load a config).
- Decide whether KeyPicker mode cycling needs a touch affordance.

Not claimed: bug-free, mobile-verified, or executor-verified.
