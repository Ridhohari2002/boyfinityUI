# boyfinityUI 2.1.0 — Roblox Studio runtime test

> **Phase 3 update (current status).** The five failures recorded below were fixed and re-verified in
> a live client: 97/97 runtime assertions now pass, console clean. Details, root causes and before/after
> evidence: `BOYFINITY_UI_PHASE3_FIX_VERIFICATION.md`. The sections below are kept as the record of the
> failing run that found the bugs.

Runtime evidence from a live Studio client. Static tests in `tests/config_regression_test.py` are not a
substitute for this file; this file is not a substitute for human acceptance testing either.

- Date: 2026-12-01
- Studio: `Place1`, local, `persistedToCloud = false` (nothing was saved)
- Mode used: `Edit` for setup, `Client` DataModel during Play for execution
- Library under test: working-tree `Library.lua` (`2.1.0`, 5216 lines, 158907 bytes), not a mock
- MCP: `Roblox_Studio` (official `%LOCALAPPDATA%\Roblox\mcp.bat`) — connection verified before and
  after each Play session

## 1. Environment and connection

| Check | Result |
|---|---|
| `list_roblox_studios` | `Place1`, `be22e941-17d7-4bce-8f1f-dbd1e87efdea` |
| `get_studio_state` (start) | `Edit` |
| `get_studio_state` (during tests) | `Play`, DataModels `Client`, `Server` |
| `execute_luau` Edit | PASS |
| `execute_luau` Client | PASS |
| `user_mouse_input` Client | PASS — real clicks reached GuiObjects |
| `user_keyboard_input` Client | PASS |
| `get_console_output` | PASS — one library error captured (see §6) |
| `screen_capture` | PASS |

## 2. Harness structure

```
ReplicatedStorage
└── BOYFINITY_TEST               (Folder, created by this test run, not saved)
    ├── Library                  (ModuleScript, verbatim Library.lua)
    └── RuntimeTest              (ModuleScript, tests/roblox/RuntimeTest.lua)
```

Why a ModuleScript instead of `loadstring`: Studio's Luau has no `loadstring`, and
`init.lua` fetches `Library.lua` over HTTP, which would pull the stale `main` (2.0.0) instead of the
working tree. So `Library.lua` is copied byte-for-byte into a ModuleScript.

How it was copied: a local `python -m http.server` serves the repo directory, and
`HttpService:GetAsync("http://127.0.0.1:8765/Library.lua")` writes the exact source into
`ModuleScript.Source`. Length verified: 158907 bytes both sides.
`HttpService.HttpEnabled` was set to `true` **in this unsaved place only**.

Tests ran through `execute_luau(datamodel_type = "Client")` during Play. That runs with plugin
identity, so `ScreenGui` can parent to `CoreGui`, which a normal LocalScript cannot do in Studio.
Mouse/keyboard events came from `user_mouse_input` / `user_keyboard_input` and are real input.

Harness file: `tests/roblox/RuntimeTest.lua` (new, not part of the library, not referenced by
`init.lua`).

Components built: Button, Toggle, Checkbox, Slider (in-range and out-of-range default), Input (text
and numeric), Dropdown single, Dropdown multi, Dropdown with numeric default, ColorPicker, standalone
KeyPicker, KeyToggle `Mode = "Toggle"`, KeyToggle `Mode = "Hold"`, Label, Divider path, Groupbox,
Tab, Notification.

## 3. Result summary

| Metric | Count |
|---|---|
| PASS | 89 |
| FAIL | 5 |
| SKIP | 0 |
| Total assertions | 94 |

Five failures, four distinct bugs (drag produces two).

## 4. Failures — new bugs found by runtime testing

Status after phase 3: all four fixed and re-verified (see `BOYFINITY_UI_PHASE3_FIX_VERIFICATION.md`).

### B1 — P0: window dragging is completely broken

`Library.lua:648`

```lua
Handle.InputBegan:Connect(function(Input)
    if Input.Target and Input.Target:IsA("TextBox") then   -- Input.Target does not exist
        return
    end
```

`InputObject` has no `Target` member. The indexing raises `Target is not a valid member of
InputObject "InputObject"` before `Dragging = true`, so the drag never starts.

Evidence: fresh Play session, drag from the title bar, position unchanged, console:

```
Target is not a valid member of InputObject "InputObject"
Stack Begin
Script 'ReplicatedStorage.BOYFINITY_TEST.Library', Line 648
Stack End
```

| Expected | Actual |
|---|---|
| `MainFrame.Position` changes after title-bar drag | unchanged `{0.5,-390},{0.5,-310}` |
| No error | error at `Library.lua:648` |

This guard was added by the phase-1 audit (`git diff` shows it is not on `baseline`). It is the
"abort drag on TextBox" fix, implemented against a property that does not exist. Before this change
dragging worked; now it throws on every attempt.

Correct approach: `UserInputService:GetFocusedTextBox()` and check `:IsDescendantOf(Handle)`, or drop
the guard and rely on the TextBox consuming the input (TextBox does not forward `InputBegan` to the
parent button in practice).

### B2 — P1: re-initialising after `Unload()` renders nothing

`Library.lua:4900-4902` destroys `ScreenGui`; `Library:CreateWindow` (`Library.lua:3274`) still
parents every new window to that same destroyed upvalue.

| Expected | Actual |
|---|---|
| Second `CreateWindow` after `Unload` shows a window | `MainFrame.Parent.Parent == nil`, `CoreGui` has no `boyfinityUI` child |
| Elements are reachable and visible | elements exist in `Options`/`Toggles`, nothing renders |

The phase-2 report claimed unload + re-init was verified. It was verified only by reading registry
counts, which are still populated. Screenshot after re-init shows no window at all.

Fix direction: create the `ScreenGui` inside `CreateWindow` (or in a `Library:EnsureScreenGui()`
called by it), not once at module load.

### B3 — P2: `Library.Unloaded` is never cleared, so a re-initialised UI stays deaf

`Library.lua:4886` sets it; nothing resets it. Both global input handlers
(`Library.lua:845`, `Library.lua:896`) gate on it.

| Expected | Actual |
|---|---|
| Menu key and feature keybinds work after re-init | `Library.Unloaded == true`, both handlers return early |

### B4 — P2: `Escape` does not cancel key listening

`Library.lua:2178-2197` cancels on `Escape`/`Backspace`, but only after `if GameProcessed then return end`.

| Input | Result |
|---|---|
| `Backspace` | PASS — reaches the listener with `GameProcessed = false`, cancels |
| `Escape` | FAIL — never reaches `UserInputService.InputBegan`; the engine consumes it to open the CoreGui menu |

Evidence: a probe connection on `UserInputService.InputBegan` logged only `F3:false;` when Escape,
Backspace and F3 were pressed in sequence; Escape and Backspace never appeared. The screenshot after
the Escape press shows the Roblox in-game menu open, which also blocked the following mouse clicks
until "Resume" was clicked.

This contradicts `AGENTS.md` ("press `Escape` or `Backspace` to cancel") and the audit's P1-2 claim.
`Escape` cancel is unreachable in a real client. Fix direction: test `Input.KeyCode == Enum.KeyCode.Escape`
before the `GameProcessed` early-return.

## 5. What passed (grouped)

| Area | Assertions | Notes |
|---|---|---|
| Version and registration | 5 | `2.1.0`; `Options`/`Toggles` populated by every factory |
| Initial state | 13 | defaults, clamped slider default, multi dropdown as a set, numeric dropdown default resolved to the option string, KeyPicker/KeyToggle defaults |
| Toggle / Checkbox | 8 | value, `Callback` shape, `Changed`, silent `SetValue` |
| Slider | 4 | clamp to Min/Max, negative rounding half away from zero (`-2.25 → -2.3`), no callback on unchanged value |
| Input | 4 | text, numeric passthrough, TextBox mirroring, callback count |
| Dropdown | 5 | single, multi set replacement (old key dropped), callback |
| ColorPicker | 2 | `Color3` accepted, non-`Color3` ignored without corrupting state |
| Config | 12 | `GetConfig` shape, silent apply (`ApplyConfig(data,false)`) fires nothing, apply-with-callbacks fires `Callback` and `Changed` once per changed option, re-apply unchanged fires nothing, partial config, unknown keys ignored, `nil` config safe, KeyToggle load fires its `ToggleCallback` exactly once |
| Destroy | 4 | registry entry removed, groupbox list shrinks, double destroy safe |
| KeyPicker (API) | 2 | `CancelListening` idempotent, global flag cleared |
| Real mouse input | 5 | switch click flips value + fires callback, button click fires `Func`, key button starts listening, second click cancels, right-click on a `Mode = "Toggle"` row flips the row switch |
| Real keyboard input | 4 | rebind to `F2` captured and listening stopped, `Backspace` cancels, Hold row reports pressed/released, disabling a held row clears the held state |
| Layout | 3 | dropdown popup flips above the anchor near the screen bottom (popup 384–584 for anchor 599) and stays inside bounds; hidden active tab falls back to a visible tab |
| Window visibility | 2 | `SetWindowVisible(false)` closes an open popup and hides the window |

`Mode = "Toggle"` KeyToggle was exercised with real input and behaves as documented: it flipped the
row switch even while the switch was off/on state changed by config.

## 6. Roblox Output

Full console for the final session (drag test included):

```
Hello world!
Target is not a valid member of InputObject "InputObject"
Stack Begin
Script 'ReplicatedStorage.BOYFINITY_TEST.Library', Line 648
Stack End
```

No other errors, no warnings, no `Infinite yield possible`. `Hello world!` is the default Baseplate
print, not the harness.

## 7. Screenshots

`screen_capture` returned image data twice and both were inspected.

- Capture 1: taken right after the `Escape` press — the Roblox in-game menu is open over the
  game, evidence for B4 and for why the next clicks were swallowed.
- Capture 2: after clicking "Resume" and after the unload/re-init test — no boyfinityUI window is
  visible, evidence for B2.

Images were not written to disk; the report describes what they show instead of embedding them.

## 8. Safety review

- Nothing was published, uploaded, or saved. `save_place` was never called. The place is still
  `persistedToCloud = false`.
- No Baseplate or pre-existing object was modified or deleted. Only a new `ReplicatedStorage`
  folder with two ModuleScripts was added.
- `HttpService.HttpEnabled` was flipped to `true` in this unsaved place.
- Library source was not modified for the tests. `tests/roblox/RuntimeTest.lua` is a new file.
- No commit and no push.
- Studio was returned to `Edit` mode at the end.

## 9. What could not be tested here

| Scenario | Why | Status |
|---|---|---|
| `Escape` cancel | engine swallows the key | FAIL, reproducible, not skipped |
| Touch / mobile input | no touch device in Studio | SKIP |
| Multi-window and popup while a groupbox is destroyed | needs scripted UI edits mid-popup | SKIP |
| Theme completeness (knob, checkbox stroke, slider ring, active tab icon) | visual judgement | manual |
| `KeyPicker.Mode` persistence across reload | known schema issue, not a runtime test | manual |
| Executor-only paths (`writefile`, `gethui`, clipboard) | not available in Studio | SKIP |
| Long-session leak behaviour | needs minutes of runtime | manual |

## 10. Recommendations

1. **Fix B1 first.** It is a hard regression that makes the window immovable — worse than the DPI
   offset it was meant to fix. Replace `Input.Target` with `UserInputService:GetFocusedTextBox()`.
2. **Fix B2/B3 together**: create the `ScreenGui` per window and reset `Library.Unloaded = false` in
   `CreateWindow`. Either that, or document `Unload` as terminal and remove re-init claims.
3. **Fix B4**: move the `Escape` check above the `GameProcessed` guard.
4. Re-run this harness after the fixes; the assertion list is already in the module.
5. Add the drag check to the manual checklist permanently — static review called it fixed and it was
   not.

## 11. Decision

**SUPERSEDED BY PHASE 3 — now READY FOR MANUAL ACCEPTANCE.**

Original decision (failing run): **NEEDS FIXES.**

- 89 of 94 runtime assertions pass against the real library.
- 4 distinct bugs remain: one P0 (drag), one P1 (re-init invisible), two P2 (deaf after re-init,
  `Escape` cancel).
- The phase-2 claim "READY FOR MANUAL ROBLOX TEST" is **not** confirmed: a P0 was found on the first
  interaction a user normally performs.

After phase 3: 97/97 pass, console clean, all four bugs fixed with before/after evidence.

Not claimed: that everything else is bug-free. Untested paths are listed in §9.

---

### Reproducing this run

```bash
# from the repo root
python -m http.server 8765 --bind 127.0.0.1
```

Then, in Studio with the MCP bridge connected:

1. Edit mode: create `ReplicatedStorage/BOYFINITY_TEST/{Library,RuntimeTest}` ModuleScripts and fill
   `.Source` from `http://127.0.0.1:8765/Library.lua` and
   `http://127.0.0.1:8765/tests/roblox/RuntimeTest.lua`.
2. Start Play.
3. `execute_luau` (Client): `require(ReplicatedStorage.BOYFINITY_TEST.RuntimeTest).RunAutomated()`.
4. Drive input with `user_mouse_input` / `user_keyboard_input`, assert with `Test.Check`.
5. `Test.RunUnload()` last; it destroys the window.
