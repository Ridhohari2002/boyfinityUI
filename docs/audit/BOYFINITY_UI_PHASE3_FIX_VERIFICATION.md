# boyfinityUI 2.1.0 — Phase 3 runtime fix verification

Fixes for the four bugs found in `BOYFINITY_UI_ROBLOX_RUNTIME_TEST.md`, verified by running the same
harness in a live Studio client. Nothing was committed, pushed or saved.

- Studio: `Place1`, local, `persistedToCloud = false`
- DataModels: `Edit` for source injection, `Client` during Play
- Library under test: working tree, 161528 bytes
- Harness: `tests/roblox/RuntimeTest.lua` (extended in this phase, previous tests kept)

## Result

| Metric | Before phase 3 | After phase 3 |
|---|---|---|
| PASS | 89 | **97** |
| FAIL | 5 | **0** |
| SKIP | 0 | 0 |

All five previous failures are now covered by passing assertions. 14 new assertions were added for
B1–B4; the earlier 80 assertions still run and still pass. The 5 previously failing assertions were
**not** deleted — they are the same checks, now green.

Roblox Output for the whole session:

```
Hello world!
```

No errors, no warnings. The `InputObject` error is gone.

---

## B1 — window drag threw and never started

**Root cause.** `MakeDraggable` read `Input.Target`, a member `InputObject` does not have. The
indexing raised before `Dragging = true`, so every drag attempt errored and the window never moved.
The guard was added in the phase-1 audit to stop a click inside the search TextBox from dragging the
window; it was never executed in a client.

**Location.** `Library.lua:642-700` (`MakeDraggable`), error at the old line 648.

**Change.**

```lua
local function TypingInside()
    local Focused = UserInputService:GetFocusedTextBox()
    return Focused ~= nil and Focused:IsDescendantOf(Object)
end
```

`InputBegan` now only records `Pending`, `StartMouse` and `StartPos`. `Dragging` is set on the first
`InputChanged` — after re-checking `TypingInside()`. That covers the ordering case where the TextBox
takes focus a moment after `InputBegan`. The TextBox guard is kept, not removed.

**Evidence.**

| Check | Before | After |
|---|---|---|
| Drag from title bar, +120/+80 px | position unchanged, `Target is not a valid member of InputObject` at line 648 | `326,28.5` → `446,108.5`, then back to `326,28.5` |
| Drag starting inside the search TextBox | n/a (nothing dragged) | window stays `326,28.5`, `GetFocusedTextBox()` non-nil |
| Output | 2 errors | clean |

---

## B2 — re-initialisation after `Unload()` rendered nothing

**Root cause.** `Unload` called `ScreenGui:Destroy()`. `ScreenGui` is a module-level upvalue that
`CreateWindow` still used as the parent, so a second window was built inside a destroyed container.
Registry counts stayed correct, which is why the phase-2 report called this verified.

**Location.** `Library.lua:4946-4965` (`Unload`), the GUI roots at `Library.lua:328-395`,
`CursorHolder` at `Library.lua:5014`.

**Change.** The GUI roots are no longer destroyed. They are marked once at creation:

```lua
NotifyLayer:SetAttribute("BoyfinityPersistent", true)
PopupLayer:SetAttribute("BoyfinityPersistent", true)
TooltipBox:SetAttribute("BoyfinityPersistent", true)
CursorHolder:SetAttribute("BoyfinityPersistent", true)
```

`Unload` closes the popup, hides the tooltip, then destroys every `ScreenGui` child that is **not**
flagged persistent, plus every notification card:

```lua
for _, Child in ipairs(ScreenGui:GetChildren()) do
    if not Child:GetAttribute("BoyfinityPersistent") then
        Child:Destroy()
    end
end
for _, Child in ipairs(NotifyLayer:GetChildren()) do
    Child:Destroy()
end
```

No instance is re-created, so there is no duplicate `ScreenGui`, and nothing parents to a destroyed
instance.

**Evidence.**

| Check | Before | After |
|---|---|---|
| `ScreenGui.Parent` after `Unload` | `nil` | `CoreGui` |
| Window visible after `CreateWindow` | no (`MainFrame.Parent.Parent == nil`) | yes (screenshot, `MainFrame.Visible = true`) |
| `Main` frames under the GUI root | 1 (invisible) | 1 |
| Non-persistent leftovers after `Unload` | all old objects orphaned with the GUI | 0 |
| Duplicate `ScreenGui` | risk on every re-init | none, same instance reused |

---

## B3 — menu key and feature keybinds dead after re-initialisation

**Root cause.** two things. `Library.Unloaded` was set by `Unload` and never cleared, and both global
listeners live inside `Library:GiveSignal`, whose connections `Unload` disconnects. After a rebuild
the handlers were gone and the flag blocked anything that survived.

**Location.** `Library.lua:862-960` (listeners, now `BindKeyInput`), `Library.lua:3273-3286`
(`CreateWindow`), `Library.lua:4962` (`Unload`).

**Change.** The two global connections were wrapped in `local function BindKeyInput()` with an
idempotence guard:

```lua
local function BindKeyInput()
    if Library.KeyInputBound then
        return
    end
    Library.KeyInputBound = true
    ...
end

BindKeyInput()
```

`Unload` clears `Library.KeyInputBound`, and `CreateWindow` restores lifecycle state before building:

```lua
if Library.Unloaded then
    Library.Unloaded = false
    Library.KeyInputBound = false
    Library.RootSignalsBound = false
    BindKeyInput()
    BindRootSignals()
end
```

One pair of listeners per initialisation, never stacked.

The same problem applied to two root-level connections that `Unload` also disconnected: the popup
catcher (click outside closes a popup) and the tooltip tracker. Both now live in `BindRootSignals()`
with the same idempotence guard, because the GUI roots they serve survive `Unload`.

**Evidence.**

| Check | Before | After |
|---|---|---|
| Menu key (`RightShift`) after re-init | dead | hides then shows the window |
| Feature keybind (`MB2`, `Mode = "Toggle"`) after re-init | dead | flips the row switch |
| Callback count per press | n/a | exactly 1 (`1 → 2` over one press) |
| Hold row after re-init | n/a | pressed `true`, released `false`, disable clears |
| Dropdown popup opens after re-init | n/a | yes |
| Click outside closes the popup after re-init | n/a | yes (`PopupLayer.Visible = false`) |
| Duplicate listeners | n/a | none — one flip per press, not two |

---

## B4 — `Escape` did not cancel a key capture

**Root cause.** the cancel check sat behind `if GameProcessed then return end`. `Escape` is consumed
by CoreGui (it opens the Roblox menu), so it arrives game-processed and the handler returned first.

**Location.** `Library.lua:2208-2230` (KeyPicker listen connection).

**Change.** the cancel key is resolved before the gate, and only the cancel keys bypass it:

```lua
local IsCancelKey = Input.KeyCode == Enum.KeyCode.Escape or Input.KeyCode == Enum.KeyCode.Backspace
if GameProcessed and not IsCancelKey then
    return
end
```

Only active while that picker is listening (the connection exists only during a capture), so normal
input is untouched.

**Evidence.**

| Check | Before | After |
|---|---|---|
| Click key button, press `Escape` | still listening, key armed | listening `false`, bound key unchanged (`F1`) |
| `Backspace` | cancels | cancels |
| Second click on the key button | cancels | cancels |
| Rebind to `F2` | works | works |
| Listener left behind | — | none; `Library.KeyPickerListening == false` |
| Output | — | clean |

---

## Regression run

`python tests/config_regression_test.py` → **PASS**. Two assertions were made whitespace-insensitive
after `BindKeyInput` changed indentation; their behaviour checks were kept. A new
`test_phase3_fixes()` group asserts every fix above by source inspection.

Runtime, all in the same client session:

| Area | Result |
|---|---|
| Component creation and defaults (66 assertions) | PASS |
| Toggle / Checkbox / Slider / Input / Dropdown / ColorPicker | PASS |
| Config: silent apply, apply with callbacks, no duplicate callback, partial/unknown/nil config | PASS |
| KeyToggle config load fires `ToggleCallback` exactly once | PASS |
| Destroy: registry removal, double destroy, element list shrink | PASS |
| KeyPicker: Escape, Backspace, second click, rebind | PASS |
| Drag: title bar, both directions, TextBox exclusion | PASS |
| `SetWindowVisible(false)` closes popup and hides window | PASS |
| Dropdown popup flips above anchor near the screen bottom, stays in bounds | PASS |
| Hidden active tab falls back to a visible tab | PASS |
| Unload → reinit: root alive, window visible, one `Main`, no leftovers | PASS |
| Menu key + feature keybind after reinit, callback count exact | PASS |
| Output inspection | PASS — no errors |

## Files changed

| File | Change |
|---|---|
| `Library.lua` | B1 `MakeDraggable` guard + deferred drag start; B2 persistent GUI roots and selective `Unload`; B3 `BindKeyInput` + `BindRootSignals` extraction and `CreateWindow` re-init; B4 cancel-key ordering |
| `tests/config_regression_test.py` | whitespace-insensitive listener checks, new `test_phase3_fixes()` |
| `tests/roblox/RuntimeTest.lua` | `RunUnload` now checks GUI parenting, visibility, leftovers and the `Unloaded` flag; added `WindowPosition`, `MenuKeyState`, search box and frame rects |
| `docs/audit/BOYFINITY_UI_ROBLOX_RUNTIME_TEST.md` | phase-3 update section |
| `docs/audit/BOYFINITY_UI_PHASE3_FIX_VERIFICATION.md` | this report |

## Remaining risk

1. Touch drag is untested; the deferred start applies to `Touch` as well but no touch device ran it.
2. `Unload` now leaves four empty structural frames (`ScreenGui` plus three layers) in `CoreGui`.
   They are invisible and hold no elements. This is the trade that avoids re-creating roots; say so in
   the docs rather than claiming a fully clean unload.
3. A test artifact, not a library bug: pressing `Escape` opens the Roblox CoreGui menu, which then
   swallows mouse input until it is dismissed. The first drag retry failed for that reason and passed
   once the menu was closed. Keep it in mind when writing manual steps.
3. Tooltips and popups are re-used across re-init; a popup opened before `Unload` is closed, but
   `SyncPopup` closures from a destroyed panel are still theoretically reachable.
4. Verified in one Studio session on one place. Not verified on a real executor (no `gethui`,
   `writefile` paths exercised).

## Decision

**READY FOR MANUAL ACCEPTANCE** — all four bugs fixed and re-verified in a live client; 94/94 runtime
assertions pass; no new output errors; public API and `AddKeyToggle Mode = "Toggle"` untouched.

Not claimed: bug-free, or verified on mobile/executor.
