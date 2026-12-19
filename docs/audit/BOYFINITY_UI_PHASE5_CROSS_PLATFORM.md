# boyfinityUI 2.1.0 — Phase 5 cross-platform support

Product decision: desktop and mobile both first-class. This pass audits every input path, adds
touch-safe gestures and a touch mode control for keybindings, and re-runs the whole regression.

- Date: 2026-12-01
- Studio: `Place1`, local, `persistedToCloud = false` (never saved)
- Library under test: working tree `Library.lua` (168987 bytes)
- Runtime: `Edit` for source injection, `Client` during Play, official Roblox MCP

## Verdict

**DESKTOP_VERIFIED_MOBILE_PENDING**

Desktop: 97/97 runtime assertions, 20/20 lifecycle cycles, no output errors.
Mobile: the code path is implemented and exercised with real clicks, but **no real finger input was
delivered in this pass**. Studio cannot synthesise touch (`VirtualInputManager:SendMouseButtonEvent`
fails with `lacking capability RobloxScript`) and the MCP exposes mouse and keyboard only. Touch stays
a manual device test; nothing here claims otherwise.

Eight defects were found and fixed; two of them (colour-picker drag end, window dragged off screen)
affect desktop as well.

---

## 1. Input architecture audit

Every interactive element, before this pass:

| Element | Mechanism | Touch before | Problem |
|---|---|---|---|
| Button | `Holder.MouseButton1Click` | works | none — Roblox fires click for taps |
| Toggle / Checkbox | `Holder.MouseButton1Click` | works | none |
| Tab button | `Button.MouseButton1Click` | works | none |
| Groupbox header | `Header.MouseButton1Click` | works | none |
| Dropdown select | `Select.MouseButton1Click` | works | none |
| Dropdown entry | `Entry.MouseButton1Click` | works | 24px row → ~13px once scaled |
| Slider | `Track.InputBegan` + UIS `InputChanged`/`InputEnded` | accepted `Touch` | hit box is the 4px track |
| Input | native `TextBox` | works | keyboard overlap not handled (see §7) |
| ColorPicker | `Square`/`HueBar.InputBegan` + UIS listeners | accepted `Touch` | drag ended by *any* `InputEnded`, including a key release |
| KeyPicker bind | `KeyButton.MouseButton1Click` | works | listener ignores `Touch`, so a tap cannot bind |
| KeyPicker mode | `KeyButton.MouseButton2Click` | **unavailable** | no right-click on touch |
| Window drag | `Handle.InputBegan` + UIS listeners | accepted `Touch` | no input identity (multi-touch), not clamped |
| Popup dismiss | `PopupCatcher.MouseButton1Click` | works | none |
| Mobile button | `Activated` | works | none |

Duplicated input paths: none found. Each element owns exactly one handler; the toggle row and its
switch do not both flip the value. Verified with callback counters — one callback per press.

Abstraction added: `ScreenPoint(Input)` (touch uses `Input.Position`, mouse keeps
`UserInputService:GetMouseLocation()`), `ScaleOf(Object)` shared by drag and clamp, and gesture
ownership via a stored `DragInput` used by drag, slider and colour picker.

## 2. Touch support implemented

| Area | Change |
|---|---|
| Window drag | Stores the `InputObject` that started the drag; only that touch may move or end it. Touch coordinates come from the input itself. Drag is clamped by `KeepOnScreen`. |
| Slider | Transparent 26px `TextButton` strip over the 4px track on touch devices; the drag owns its touch. |
| Colour picker | Owns its touch; only `MouseButton1`/`Touch` release ends the drag. |
| Dropdown | Row height 34px instead of 24px on touch devices. |
| Popup dismissal | Unchanged `PopupCatcher` click — taps already produce it. Verified closing by clicking outside. |
| KeyPicker mode | Chip (§3). |
| Multi-touch | Second touch is ignored for drag/slider/colour; never ends another gesture. |
| Off-screen recovery | `KeepOnScreen` keeps 72px of the window reachable. |

`KeepOnScreen` uses `PopupLayer.AbsolutePosition/AbsoluteSize` as the viewport rect, not
`ScreenGui.AbsoluteSize`. In this client the GUI space starts at `y = -58` (top bar inset) while
`ScreenGui.AbsoluteSize` reports the full 1432x793, so a raw compare is 58px wrong. Measured:
`PopupLayer` origin `0,-58`, size `1432,793`.

## 3. KeyPicker mobile affordance

- Desktop unchanged: right-click on the key button cycles `Toggle → Hold → Always → Toggle`.
  Verified with a real right-click: `Toggle → Hold`.
- On `Library.IsMobile` a 40x22 chip sits 4px left of the key button, shows the current mode, and
  cycles it on tap. Both the chip and the right-click call one shared `CycleMode`, so they cannot
  drift apart.
- Verified with real clicks on the chip: `Toggle → Hold → Always → Toggle`, `Changed` fired exactly
  once per cycle (counter 1, 2, 3), chip label updated each time.
- Layout: chip clears the key button by 4px and the label ends before the chip (`labelClear = true`).
  Both the standalone `AddKeyPicker` and the `AddKeyToggle` row (which repositions the key button)
  were measured. `AddKeyToggle` re-runs the layout after overriding the label width.
- `Api.ModeChip` is `nil` on desktop; element visuals there are byte-identical (no chip, no stray
  hit strips — measured `strayStrips = 0`).
- Tap on the chip does not toggle the feature: the handler only calls `SetMode`.

## 4. Mobile viewport

| Item | Finding | Action |
|---|---|---|
| ScreenGui | `IgnoreGuiInset = true`, sized by the client | none |
| UIScale | floor was `0.55`; 720x600 at 0.55 is 396x330, wider than a 375pt phone | floor `0.4`, margins 24 → fits with room |
| Window size | fixed 720x600, scaled | unchanged (layout preserved) |
| Drag bounds | none | clamped, 72px always visible |
| Rotation / resize | only `UIScale` updated | also re-clamps the window back on screen |
| Popup | already clamped on X and Y | none |
| Dropdown placement | clamped to layer | none |
| Slider targets | 4px track | 26px touch strip |
| TextBox keyboard overlap | not handled | documented risk |
| Notification placement | layers scale with the GUI | none |

Arithmetic for the smallest common phone (375x667 portrait): `min(1, 351/720, 643/600) = 0.487` →
351x292, inside the viewport. Desktop at 1432x793 keeps `scale = 1`.

## 5. Runtime evidence

### Desktop regression — 97/97 PASS

```
RunAutomated           66/66 PASS
RunUnload              PASS
17 documented checks   PASS
console                "Hello world!"
```

Includes the previously fixed B1–B4 behaviours (drag from a TextBox, `Escape`/`Backspace` cancel,
listener re-bind after unload, popup close on outside click).

Desktop drag after the rewrite: position `{0.5,-390},{0.5,-310}` → `{0.5,-320},{0.5,-250}` = **+70/+60
px**, identical to phase 4. Desktop dropdown entry height **22px** (unchanged). Desktop KeyPicker has
**no chip** and right-click still cycles the mode.

### Lifecycle — 20/20 identical

| Metric | After `Unload` | After re-init |
|---|---|---|
| ScreenGuis | 1 | 1 |
| MainFrame | 0 | 1 |
| Persistent roots | 4 | 4 |
| Notification cards | 0 | 1 |
| `#Library.Signals` | 0 | 11 |
| `BindKeyInput`/`BindRootSignals` | false/false | true/true |
| Descendants | 19 | 139 |
| Cursor visible | false | true |

Popup opened in 20/20 cycles. No growth, no errors.

### Mobile path — 14/14 PASS (mouse click, touch code path)

`Library.IsMobile = true`, then elements are created and measured:

```
KeyPicker chip exists / KeyToggle chip exists        PASS
chip shows "Toggle", KeyToggle chip shows "Toggle"   PASS
chip >= 34px wide (40)                               PASS
chip clears the key button (gap 4px)                 PASS
label ends before the chip                           PASS
slider touch strip exists, height 26px               PASS
window scale in 0.4..1                               PASS
window fits viewport X / Y                           PASS
no mode change before interaction                     PASS
```

Interaction with the same build:

| Action | Result |
|---|---|
| Click chip | `Toggle → Hold`, label `Hold`, 1 callback |
| Click chip | `Hold → Always`, label `Always`, 2 callbacks |
| Click chip | `Always → Toggle`, label `Toggle`, 3 callbacks |
| Click slider at 25% | value `50 → 25` |
| Open dropdown | entry height **32px** (desktop 22px) |
| Select entry `C` | value `"C"` |
| Click outside | popup dismissed (`Visible = false`) |
| Drag right past the edge | clamped at `x = 1360` = 1432 − 72 |
| Drag down past the edge | clamped at `y = 663` = 735 − 72 |

### Touch — SKIP

- `VirtualInputManager:SendMouseButtonEvent` → `The current thread cannot call
  'SendMouseButtonEvent' (lacking capability RobloxScript)`.
- MCP tool surface for input: `user_mouse_input`, `user_keyboard_input` only.
- No mouse simulation is used as a substitute for touch evidence. The mobile path above is a code
  path exercised with a mouse; it proves layout and logic, not finger delivery.

## 6. Regression

| Check | Result |
|---|---|
| `python tests/config_regression_test.py` | PASS (assertions renamed, not deleted; 6 new contract checks) |
| Stylua Luau parse | parses `Library.lua`, `RuntimeTest.lua`, `StressHarness.lua` (style diffs pre-existing) |
| `git diff --check` | clean |
| Desktop runtime | 97/97 PASS |
| Lifecycle stress | 20/20 flat |
| Desktop right-click mode cycle | PASS (`Toggle → Hold`) |
| Touch tests | SKIP |
| Public API surface | 49 methods before, 49 after, none removed or renamed |
| `Example.lua` compatibility | untouched; no call shape changed |
| Version strings | 2.1.0 everywhere |

## 7. Files changed

| File | Change |
|---|---|
| `Library.lua` | `ViewportScale` floor 0.4 + `ViewportSize()`; `ScaleOf`/`ScreenPoint`/`KeepOnScreen`; drag, slider, colour picker own their `InputObject`; colour drag ends on pointer release only; mobile slider hit strip; mobile dropdown row height; KeyPicker mode chip + `CycleMode`; `ModeChip` on KeyToggle; viewport change re-clamps |
| `tests/roblox/RuntimeTest.lua` | phase-5 group: `BuildMobile`, `MobileCoords`, `MobileSnapshot`, `MobileCheck`, `CloseMobile`, `Rect` |
| `tests/config_regression_test.py` | 2 assertions renamed to the new helpers, 6 new |
| `Library.d.luau` | `ModeChip: TextButton?` on `KeyPicker` and `KeyToggle` |
| `AGENTS.md` | touch support, viewport scaling, keypicker chip |
| `CHANGELOG.md` | "Touch and mobile" section |
| `docs/audit/BOYFINITY_UI_PHASE5_CROSS_PLATFORM.md` | this report |

No public API added or removed. No visual redesign on desktop. `AddKeyToggle Mode = "Toggle"` path
untouched except for the `ModeChip` field pass-through (desktop `nil`).

## 8. Manual real-device checklist

Studio can emulate a device, but the emulator reports `MouseEnabled = true`, so `Library.IsMobile`
stays `false` there and the chip never renders. To test the mobile build properly:

1. Run the script on a phone (`TouchEnabled = true`, `MouseEnabled = false`).
2. Confirm the floating open/close button appears and toggles the window.
3. Confirm the window fits without clipping; rotate the device in both directions and confirm the
   window comes back on screen.
4. Drag the window by its title bar. Then press and hold with one finger and drag with another —
   the window must not jump.
5. Drag the window hard to each edge; 72px must stay visible.
6. Drag a slider both from the thin track and from just above/below it.
7. Open a dropdown, scroll it, select an item, then tap outside to dismiss.
8. Open a colour picker, drag in the square and on the hue bar, then release outside the panel.
9. On a `AddKeyToggle` row: tap the mode chip three times and confirm `Toggle → Hold → Always →
   Toggle` with the label following; confirm the feature did not toggle.
10. Right-click is not testable on a phone — confirm desktop still cycles the mode.
11. Tap a key button, then press a key on the on-screen keyboard. Report whether rebinding works
    (expected: yes for keyboard keys, no for taps — see risks).
12. Tap the search box: the keyboard must not push the window off screen; drag must not start.

## 9. Remaining risks

1. **Real touch input is unverified.** §5 mobile numbers come from a mouse on the mobile code path.
2. **Tap cannot bind a key.** The key-capture listener accepts keyboard and mouse buttons only, so a
   tap is ignored by design; on a phone only on-screen-keyboard keys bind. Changing that would let an
   accidental tap rebind a feature, so it was left alone.
3. **Touch target size at small scale.** A 26px row at 0.487 scale is ~13px. Rows were not resized
   because every element above them uses absolute offsets; only sliders and dropdown rows got bigger
   hit areas.
4. **Narrow-window layout.** The sidebar is a fixed 216px. On a 351px-wide window it takes 62% of the
   width. The layout stays correct (content is scrollable) but it is cramped. Not redesigned.
5. **TextBox keyboard overlap** is not handled. On a phone the on-screen keyboard can cover a focused
   input near the bottom of the window.
6. **Single-select dropdown stays open after choosing.** Pre-existing on desktop and mobile, unchanged
   here; an outside tap dismisses it.
7. **Long labels truncate on touch devices** when the chip is present (`TextTruncate = AtEnd`).
8. **One place, one session.** Stock Baseplate in Studio, plugin identity GUI parenting. Executor
   paths (`gethui`, `writefile`, clipboard) were not exercised; `gethui` parenting with the persistent
   roots is still untested.
9. **No soak.** 20 cycles, no memory sampling beyond instance and listener counts.
10. **Rotation changes scale but not window size.** The window is re-clamped, not re-laid-out.

## 10. Decision

**DESKTOP_VERIFIED_MOBILE_PENDING.**

Desktop is verified by execution. Mobile logic, layout and the touch affordance are implemented and
exercised as far as this environment allows, but real touch delivery was not possible, so mobile is
not verified. Run §8 on a device before calling this cross-platform verified.
