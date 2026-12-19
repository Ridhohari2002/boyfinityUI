# boyfinityUI 2.1.0 — Phase 6 responsive refinement

Audit and refinement for 320–430px phone widths, without touching the desktop design. Touch input
itself still cannot be synthesised here, so the mobile work is verified as a code path with real
clicks, never as finger input.

- Date: 2026-12-01
- Studio: `Place1`, local, `persistedToCloud = false` (never saved)
- Library: working tree `Library.lua` (169968 bytes)
- Runtime: `Edit` for source injection, `Client` during Play, official Roblox MCP
- Viewport during tests: 1432x793 (the Studio window)

## 1. Verdict

**DESKTOP_VERIFIED_MOBILE_PENDING**

Desktop: 97/97 runtime assertions, 20/20 lifecycle cycles, identical geometry to phase 5, clean Output.
Mobile: layout, drawer, hit targets, popup clamp and the keybind flow all verified as a mobile code
path with real mouse clicks. Real finger input was **not** delivered, so mobile is not claimed as
verified.

## 2. Findings before changes

| # | Severity | Finding |
|---|---|---|
| 1 | P1 | Sidebar was a fixed 216px. At a 351px window that is 61.5% of the width, leaving 134px of content. No mobile adaptation existed. |
| 2 | P1 | Topbar was desktop-only: `SearchFrame` 232px anchored at `1,-46`, title at `x=52` with `Size = 1,-300`. At 320px the title width is 20px and the search field starts at x=42, on top of the title. |
| 3 | P1 | `UIScale` shrank the whole window to 0.4-0.55 on a phone, turning a 26px row into ~12-14px. Fit was solved by scaling instead of by layout. |
| 4 | P1 | Left/right groupbox columns were always a 50/50 split. At a 351px window each column is ~86px. |
| 5 | P1 | No minimum window size: `Size = UDim2.fromOffset(200, 300)` produced a negative content width (`1, -SidebarWidth-1`). |
| 6 | P2 | Rows were 26/30px, tab buttons 36px, dropdown rows 34px (phase 5), slider strip 26px, key button and mode chip 22px, colour swatch 22px. All below the 40px touch target. |
| 7 | P2 | KeyPicker on touch: tapping starts a capture with no feedback about why nothing binds. |
| 8 | P2 | A window taller than the screen could be pushed so its title bar sat above the top edge (GUI inset is 58px), making it undraggable. |
| 9 | P3 | Rotation resized the scale but not the window. |
| 10 | P3 | No API to open or close the sidebar, so a drawer had no public surface. |

Verified, not assumed: the phase-5 items (touch ownership, popup clamp, mode chip, off-screen clamp)
were re-checked and are correct; the "popup stuck after selecting" item stays as pre-existing
behaviour, not a regression.

## 3. Bugs fixed

1. **Title overlapped the search field below ~350px.** Fixed by a touch topbar: search width
   `clamp(w*0.34, 88, 150)` and the title starts after the drawer button.
2. **Sidebar ate 62% of a small window.** Touch sidebar is `clamp(w*0.45, 132, 200)` and can collapse
   to zero.
3. **Whole UI scaled to unreadable sizes.** Touch no longer scales; the window is fitted instead.
4. **Columns unusable below 400px.** Touch stacks them vertically.
5. **No minimum window size.** Touch clamps to `260px` minimum and `viewport - 16` maximum.
6. **Touch targets 12-22px.** Raised to 40px rows, 40px tab buttons, 40px dropdown rows, 40px slider
   strip, 30px key button and chip, 30px colour swatch.
7. **Tap-to-bind had no feedback.** One notification per session explains that a physical keyboard is
   needed and that a second tap cancels.
8. **Window could sit above the screen top.** The clamp now keeps the top-left corner reachable.
9. **Rotation left a stale window size.** Touch windows are re-fitted on `ViewportSize` change.

## 4. Responsive behaviour, side by side

| | Desktop | Touch |
|---|---|---|
| `UIScale` | `clamp(min(1,(w-24)/720,(h-24)/600), 0.4, 1)` | `1` |
| Window size | requested size (720x600 default) | `clamp(size, 260, viewport-16)` |
| Sidebar | 216px, always visible | `clamp(w*0.45, 132, 200)`, drawer, collapses on tab select |
| Topbar | title at 52, search 232 | drawer button, title at 80, search `clamp(w*0.34, 88, 150)` |
| Collapsed header | n/a | active tab name replaces the script title |
| Columns | 50/50 | stacked, 50% height each |
| Rows | 26 / 30 / 46 / 30 | 40 / 40 / 56 / 40 |
| Tab button | 36 | 40 |
| Dropdown row | 24 | 42 (entry 40) |
| Slider strip | none (4px track) | 40 |
| Key button / chip | 22 / none | 30 / 30 |
| Colour swatch | 22 | 30 |
| Clamp margin | 72 | 72 + top-left corner always reachable |

Touch constants live in `Library.Touch` (`Row = 40`, `SidebarMin = 132`, `SidebarMax = 200`,
`WindowMin = 260`, `Margin = 8`), so the breakpoint is a viewport measurement, not a device guess.

New API (additive, documented in `Library.d.luau` and `AGENTS.md`):
`Window:SetSidebarVisible(visible)`, `Window:IsSidebarVisible()`, `Window.DrawerButton`,
`Window.ActiveTabLabel`. Desktop defaults are unchanged.

## 5. Test results

### Desktop

| Check | Before (phase 5) | After (phase 6) |
|---|---|---|
| Runtime assertions | 97/97 | **97/97** |
| Automated group | 66/66 | **66/66** |
| Lifecycle cycles | 20/20 flat | **20/20 flat** |
| Sidebar width | 216 | 216 |
| Search width | 232 | 232 |
| Title offset | +52 | +52 |
| Tab height | 36 | 36 |
| Rows | 30/26/26/46/30 | 30/26/26/46/30 |
| Dropdown entry | 22 | 22 |
| ModeChip / drawer | absent | absent |
| `UIScale` | 1 | 1 |
| Right-click mode cycle | Toggle → Hold | Toggle → Hold |
| Drag | +70/+60 px | +70/+60 px |
| Output | clean | `Hello world!` |

Lifecycle metrics, identical in all 20 cycles: `MainFrame 0 → 1`, notifications `0 → 1`,
`Signals 0 → 11`, `BindKeyInput`/`BindRootSignals` false → true, descendants `19 → 139`,
persistent roots 4, one `ScreenGui`.

### Mobile code path (mouse clicks, `Library.IsMobile = true`)

| Size | Window | Sidebar | Content | Scale |
|---|---|---|---|---|
| 320x568 | 320x568 | 144 | 320 | 1 |
| 351x700 | 351x700 | 157 | 351 | 1 |
| 375x812 | 375x777* | 168 | 375 | 1 |
| 390x844 | 390x777* | 175 | 390 | 1 |
| 430x932 | 430x777* | 193 | 430 | 1 |

\* capped by the real 793px Studio viewport; the width, which is what this phase is about, is faithful.

| Behaviour | Result |
|---|---|
| Row heights | toggle 40, button 40, input 40, dropdown 40, keypicker 40, slider 56 |
| Hit-area collisions between adjacent rows | **0** |
| Slider strip inside its row | 40px strip, 0 overflow |
| Tab button | 40px |
| Key button / mode chip | 30px each, 4px apart |
| Drawer button tap | sidebar opens, content 320 → 519 in the 720 test |
| Tab select while drawer open | drawer collapses, content full width, active tab label `Second` |
| Component state across tab switch | toggle value preserved |
| Listener count across drawer/tab switches | 14 → 14, no duplicates |
| Mode chip tap ×2 | `Toggle → Hold → Always`, one `Changed` each, capture not started |
| Key button tap | capture starts, hint fired once (`TouchBindHintShown = true`) |
| Key button tap again | capture cancelled, bound key unchanged |
| `Unload` during a capture | ok, listening false, `Options = 0`, no error |
| TextBox focused → drag | window does not move |
| `ReleaseFocus` → drag | window moves exactly the dragged delta (+100/+80) |
| Drag clamped at the left edge | `x = 0` (layer origin) |
| Oversized `Size` (2000x2000) | clamped to 1416x777 = viewport − 16 |

Popup clamp at every requested width (layer resized to the target, window created at the target):

| Size | Popup | Inside X | Inside Y | Entry |
|---|---|---|---|---|
| 320x568 | `192,324 120x134` | yes | yes | 108x40 |
| 351x700 | `223,301 120x134` | yes | yes | 108x40 |
| 375x812 | `247,280 120x134` | yes | yes | 108x40 |
| 390x844 | `262,280 120x134` | yes | yes | 108x40 |
| 430x932 | `302,280 120x134` | yes | yes | 108x40 |

Outside tap closes the popup at every size; a tap inside the popup does not.

### Touch — SKIPPED

`VirtualInputManager:SendMouseButtonEvent` fails with `lacking capability RobloxScript`; the MCP
exposes `user_mouse_input` and `user_keyboard_input` only. No mouse simulation is used as touch
evidence. Real finger tests remain manual (§7).

## 6. Static checks

| Check | Result |
|---|---|
| `python tests/config_regression_test.py` | **PASS** (no assertion removed; 6 phase-5 contracts kept) |
| Stylua Luau parse | parses `Library.lua`, `RuntimeTest.lua` (style diffs pre-existing) |
| `git diff --check` | clean (LF/CRLF warnings only) |
| Public API | 48 top-level `Library` methods unchanged, 11 `Window` → 13 (2 additive), 28 → 29 `Api` (phase-3 `CancelListening`), **nothing removed** |
| `Example.lua` | untouched, no call shape changed |
| Version strings | 2.1.0 everywhere |

## 7. Real device checklist

Studio's device emulator reports `MouseEnabled = true`, so `Library.IsMobile` stays false there and
the touch layout never renders. Physical devices only:

**Both platforms (Android 320-430dp, iOS 320-430pt, portrait and landscape)**

1. Window fits the screen with 8px margins; nothing clipped; no horizontal scroll.
2. Drawer button opens the sidebar (45% width) and closes it. Active tab highlighted when open.
3. Choosing a tab collapses the drawer and the header shows the tab name.
4. Rotate portrait → landscape → portrait. Window stays inside the screen, top bar reachable.
5. Tap every row: toggle, checkbox, button, dropdown, slider, input, colour swatch, key button, chip.
   Confirm the response is the control, not its neighbour.
6. Slider: drag from directly above and below the thin track. Value must follow the finger.
7. Dropdown near the bottom edge: opens upward, entry rows ~40px, tap outside closes.
8. Multi-select dropdown: each tap updates immediately, popup stays open.
9. Colour picker: drag inside the square and on the hue bar, release outside the panel.
10. Focus an input near the bottom: the on-screen keyboard must not hide the field (§8.2).
11. KeyPicker: tap the key button (hint appears), tap again (cancels). Chip cycles Toggle/Hold/Always
    and does not start a capture.
12. Drag the window by the title bar; drag again starting inside a text field (must not move).
13. Open a popup, then close/unload the script: no popup or card left behind.

## 8. Known limitations

1. **Real touch input unverified.** Everything in §5 is a code path driven by a mouse.
2. **Virtual keyboard height is not available.** Roblox exposes no API for the on-screen keyboard
   size, so no repositioning is attempted. A focused input near the bottom of a window can be covered.
   The library only guarantees that a focused `TextBox` blocks window dragging (verified on both
   platforms) and that focus is released correctly.
3. **Tap cannot bind a key.** A tap produces `Touch`, never a keycode; simulating one would create
   fake binds. The flow is start → cancel, or use a physical keyboard. Documented in the hint.
4. **Rotation changes the window size, not the layout.** The drawer and stacked columns are already
   width-driven, so they follow; nothing re-flows per orientation beyond the fit.
5. **Studio cannot render the touch layout.** `Library.IsMobile` requires a touch-only device; the
   emulator keeps `MouseEnabled = true`. Verification of appearance must be done on hardware.
6. **Desktop drag is now stricter.** The window keeps its top-left corner on screen when it is taller
   or wider than the screen, so a very tall window can no longer be dragged to reveal its bottom. The
   72px contract still holds.
7. **Tabs and rows below the fold are clipped by the scroll frame** (normal scrolling), so automated
   clicks must scroll first — this bit the harness during this phase and is not a library bug.

## 9. Unresolved risks

1. Phone-safe-area/notch: nothing checks `GuiService.TopbarInset`; the 58px inset observed in this
   client is handled only by the clamp, not by a layout offset.
2. Text scaling: at 40px rows the label text is still 11-12px. Not increased, to avoid re-measuring
   every label's offsets.
3. A single 320px window with the sidebar open leaves ~175px of content; the drawer mitigates it but
   the layout is tight by design.
4. Executor paths (`gethui`, `writefile`, clipboard) are still untested; the drawer and persistent
   roots are unaffected but unverified under `gethui` parenting.
5. No soak run. 20 cycles only.

## 10. Decision

**DESKTOP_VERIFIED_MOBILE_PENDING.**

Desktop is verified by execution and unchanged. The mobile layout is implemented and exercised as far
as this environment allows, but no finger input was delivered, so mobile remains pending a real
device pass using §7.
