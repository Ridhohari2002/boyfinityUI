# boyfinityUI 2.1.0 — Phase 2 independent verification

Verification of the working tree produced by the first audit pass. Read-only review first, then fixes
only for regressions confirmed during this pass. Nothing was committed, pushed, released or deployed.

Baseline: `main @ 7e1c093` + uncommitted working tree (7 modified files, 2 new paths).
Tooling available: Python 3, Stylua (Luau parser). No Roblox client, no Luau runtime with
`Instance`/`Enum`/`game`.

## 1. Git review

```
git status --short   7 modified, 2 untracked (CHANGELOG.md, docs/audit/)
git diff --stat      AGENTS.md | Library.d.luau | Library.lua | README.md | docs/index.html | init.lua | tests
git diff --check     clean (only CRLF conversion warnings)
```

- No user files were touched beyond the audit scope: `Library.lua`, `init.lua`, `Library.d.luau`,
  docs, AGENTS, tests, version strings.
- `DropZoneHub.lua` (outside this repo) is untouched.
- No destructive git operations, no stash access, no branch changes.
- Diff is additive; no file was reformatted wholesale (`Library.lua` +490/−86).

## 2. Was the first report accurate?

Not entirely. Verification found **4 regressions introduced by the first pass** and **2 fixes that
were claimed but not implemented**. All were fixed in this pass; the list is in section 4.

## 3. P0 / P1 status

| # | Item | Status | Evidence |
|---|---|---|---|
| P0-1 | `ApplyConfig` silent apply never fired callbacks (features stayed on old state after load) | **Fixed, statically verified** | `Apply` applies with `SetValue(Value, true)`, then fires once per changed option |
| P0-2 | **New:** `ConfigExists` called `NormalizeConfigName` before the `local` that binds it → `GetAutoload()` / `DeleteConfig()` threw `attempt to call a nil value` at runtime | **Fixed, statically verified** | `local NormalizeConfigName` now declared before `ConfigExists` |
| P1-1 | Element `Destroy` did not unregister from `Options`/`Toggles`/groupbox | **Fixed, statically verified** | 13 `UnregisterElement` call sites; label destroy included |
| P1-2 | KeyPicker rebind leaked a listener and left `KeyPickerListening = true` forever | **Fixed, statically verified** | `CancelListening` called from `Destroy`, `SetDisabled(true)`, second click, `Escape`/`Backspace`, `Unload` |
| P1-3 | Global key listeners survived `Unload` | **Fixed, statically verified** | both wrapped in `Library:GiveSignal`; `Library.Unloaded` guard inside both |
| P1-4 | `InputEnded` fired `Callback(false)` for disabled/gated Hold rows | **Fixed, statically verified** | guard now requires `Held == true`, not `Disabled`, `EnabledOption` true |
| P1-5 | Rebinding fired the feature already bound to the captured key | **Fixed, statically verified** | option loop returns while `KeyPickerListening` |
| P1-6 | Window drag drifted at DPI ≠ 100% | **Fixed, logic verified statically** | delta divided by owning `UIScale`; drag also aborts on `TextBox` |
| P1-7 | Colour-picker drag connections accumulated per open | **Fixed, statically verified** | per-drag connect/disconnect + `Panel.Destroying` |
| P1-8 | Malformed colour in imported JSON aborted the whole apply | **Fixed, statically verified** | R/G/B `tonumber` validation, `Color3` type guard, fallback to current value |
| P1-9 | Config names allowed `../` escape and `""` | **Fixed, statically verified** | shared `NormalizeConfigName` rejects empty, `none`, `/`, `\`, `..` |
| P1-10 | **New:** config load fired a KeyToggle row's `Callback` with the key **string**, so the wrapper set the switch to `false` and fired `ToggleCallback(false)` before the Toggles pass set `true` — double callback on load | **Fixed, statically verified** | `Apply` fires `Changed` only for `Option.Type == "KeyPicker"` |

## 4. Regressions found in this pass

| # | Severity | Where | What | Fix |
|---|---|---|---|---|
| R1 | **P0** | config layer | `ConfigExists` (defined before the `local NormalizeConfigName` declaration line) resolved the name to a global that was never assigned, because the later `function NormalizeConfigName` binds to the local. Any `GetAutoload()` — including `DeleteConfig`, `LoadAutoloadConfig`, and the Settings "Overwrite autoload" button — raised `attempt to call a nil value`. | declaration moved above `ConfigExists`; duplicate declaration removed |
| R2 | P1 | `ApplyConfig` / `KeyToggle` | two `ToggleCallback` invocations per load (false, then true) because the `KeyPicker.Callback` wrapper interpreted the key string as state | `Apply` skips `Callback` for `KeyPicker`, keeps `Changed` (so `MenuBind:OnChanged` still restores the menu key) |
| R3 | P2 | dropdown | numeric `Default` (option index) was still rendered literally — the claimed fix existed only in `SetValue`, not at creation | resolved to `Api.Options[Default]` after `Refresh`, before the first `DisplayValue` |
| R4 | P2 | `KeyPicker:SetDisabled` | a held Hold row stayed `Held = true` forever when disabled mid-hold | disabling clears `Held` and fires `Callback(false)` once |
| R5 | P3 | `KeyToggle:Destroy` | destroyed only the inner keypicker; the shared label row stayed in `Box.Elements` with a dead holder | destroys the label (which destroys its addons) |
| R6 | P3 | `UnregisterElement` | `Library.Registry` kept entries for destroyed instances until the next theme update | prunes nil-parent entries on every unregister |
| R7 | P3 | `Unload` | `Held` was cleared by deleting keys during `next` traversal (undefined ordering) | `Held = {}` (upvalue rebind, closures see the new table) |
| R8 | P3 | `ApplyConfig` | multi-dropdown tables always compared unequal → `Changed`/`Callback` fired on every load even when unchanged | shallow set comparison (`SameValue`) |

R1–R8 are fixed in the working tree and covered by `test_phase2_regressions` plus the new
`test_no_use_before_local_declaration`.

## 5. Checklist verification detail

### A. ApplyConfig
- Silent path: `FireCallbacks == false` returns immediately after `SetValue(Value, true)` — no
  `Callback`, no `Changed`. ✔ static
- Change detection: `SameValue` (scalar `==`, shallow set compare). Fires only when different. ✔ static
- No double fire: `SetValue(..., true)` is silent, the explicit calls are the only ones. `KeyPicker`
  fires `Changed` only. ✔ static
- All types accept `Silent`: Toggle, Checkbox, Slider, Input, Dropdown, KeyPicker, ColorPicker,
  KeyToggle (delegates to its toggle API). ✔ static
- Old configs: no schema key was added or renamed; missing keys are skipped (`Option == nil`),
  `Value == nil` is skipped. ✔ static

### B. Destroy and registry
- 13 `UnregisterElement` call sites: Label, Divider, Button, Toggle, Checkbox, Slider, Input,
  Dropdown, KeyPicker, KeyToggle, ColorPicker, Image, plus the label path inside KeyToggle.
- Double `Destroy`: registry nil-guarded by identity; `table.find` returns nil; `Instance:Destroy()`
  is idempotent; `CancelListening` is idempotent. ✔ static
- Config and keybind paths read `Library.Options`/`Toggles`, which no longer contain the element. ✔ static

### C. Input and lifecycle
- Every `UserInputService`/`RunService`/camera connection is wrapped in `GiveSignal`; the only
  exceptions are explicitly owned and disconnected (`Api.ListenConnection`, colour-picker drag pair).
- `Unload` cancels active key capture, disconnects signals, clears `Options`/`Toggles`, resets
  references, empties `Held`. ✔ static
- `CancelListening` repeated: flag set false, nil-guarded disconnect, redraw. ✔ static
- Rebind does not fire features: early return in the press loop. ✔ static
- Hold release on blur: `InputEnded` has no `GameProcessed` gate, so focus loss still releases. ✔ static
- Hold on disable/unload: fixed in R4 / `Unload`. ✔ static

### D. Drag and UI
- `ScaleFactor` reads the object's own `UIScale`, else the parent's; used for the drag delta only.
  Resize already divided by the same scale, so both paths now agree. **Logic verified, not measured
  in a running client.**
- Dropdown Y: clamped, flips above the anchor when the list would overflow the bottom; X clamped to
  the layer width. Height bounded to 8 rows with a scrolling frame. ✔ static
- `SetWindowVisible(false)`: closes the popup, hides the tooltip, hides dialog overlays, restores
  them on show. ✔ static
- Hidden active tab: hides the tab and shows the first still-visible tab. ✔ static

### E. Components and config
- Slider: `Min`/`Max` swapped if inverted, default clamped, negative rounding away from zero,
  `SetValue` clamps every write, disabled track stops input. ✔ static
- Input: numeric commit writes the normalized text back under the `Updating` guard; blur fires
  `Callback` (and `Changed` only when `Finished = true`, which already fired per keystroke). ✔ static
- ColorPicker: non-`Color3` writes ignored, open popup resynced via `SyncPopup`, destroy during drag
  stops drag through `Panel.Destroying`. ✔ static
- Config: empty/`none`/separator/`..` names rejected; delete clears a matching autoload;
  `GetAutoload` returns `nil` for a missing file and reads the memory store as fallback. ✔ static
- **KeyPicker.Mode is still not serialized.** Right-click to `Hold`, save, reload → reverts to the
  mode passed in `Info.Mode`. Documented as a known limitation in AGENTS.md, docs and the audit
  report; fixing it changes the config schema, so it needs an explicit decision.

## 6. Tests actually run

| Command | Result |
|---|---|
| `python tests/config_regression_test.py` (before fixes) | **PASS** — the suite did not catch R1–R8, which is why this phase exists |
| `python tests/config_regression_test.py` (mid-pass, stale assertion) | **FAIL** — `apply config fires callbacks on change` still expected the old `typeof(Old)` line |
| `python tests/config_regression_test.py` (final) | **PASS** — 7 test groups, ~90 assertions |
| `stylua --check --syntax Luau Library.lua init.lua Example.lua` | parses cleanly; **reports style differences** that exist on `main` too (exit 1, not a syntax error) |
| `git diff --check` | clean |
| identifier-order scan (`test_no_use_before_local_declaration`) | 0 findings after R1 fix |

New assertions added in this pass:

- scope: `NormalizeConfigName` declared before `ConfigExists`
- `ApplyConfig` skips `KeyPicker.Callback`, keeps `Changed`
- `SameValue` table comparison used
- dropdown numeric default resolved after `Refresh`
- disabling a picker clears `Held`
- `Unload` cancels active key capture
- silent apply path preserved (`FireCallbacks == false`)
- generic no-use-before-local-declaration scan over `Library.lua`

**Limitation:** every assertion is a static text/structure check. Nothing here executes Luau. The
tests prove the code contains the intended constructs; they do not prove Roblox behaviour. No claim
of runtime verification is made.

## 7. Files changed

| File | Change |
|---|---|
| `Library.lua` | all fixes above (+490/−86 vs baseline) |
| `init.lua` | version `2.1.0` |
| `Library.d.luau` | `ApplyConfig(..., fireCallbacks?)`, `KeyPicker.CancelListening` |
| `README.md` | footer version |
| `AGENTS.md` | stability contracts (rebind, apply, destroy, config names, menu key, bounds) |
| `docs/index.html` | same contracts, user-facing |
| `tests/config_regression_test.py` | phase-1 and phase-2 contract checks, scope scan |
| `CHANGELOG.md` | new, 2.1.0 |
| `docs/audit/BOYFINITY_UI_FULL_AUDIT.md` | new, phase-1 findings |
| `docs/audit/BOYFINITY_UI_PHASE2_VERIFICATION.md` | this report |

## 8. Remaining risks

1. **No runtime execution.** Everything is static. Misuse of an API not exercised here (e.g. a
   groupbox destroyed while a colour popup is open, touch-only paths) is unproven.
2. `KeyPicker.Mode` not persisted — user-visible after reload.
3. Theme switching still leaves some derived colours stale (toggle knob off-state, checkbox stroke,
   slider knob ring, active tab icon, profile card). P2, unfixed by design.
4. `SyncPopup` keeps a closure over a destroyed panel after the popup closes; writes are harmless in
   Roblox but this is untested.
5. Icon module is still fetched from GitHub and executed without a hash pin.
6. Two pickers listening at once is impossible for the UI, but `CancelListening` clears the global
   flag even if another picker owned it — only reachable through direct API misuse.
7. Static tests are substring-based; a rename or a refactor can make a test pass/fail without the
   behaviour changing.

## 9. Decision

**READY FOR MANUAL ROBLOX TEST** — with the conditions below.

Rationale: the P0 (nil-call in `GetAutoload`/`DeleteConfig`) is fixed and verified by reading the
binding order plus an automated order check; all P1 items are fixed; the regression that would have
broken config load twice is fixed; no public API was removed or renamed; static checks pass.

Conditions before shipping:

1. Run the 23-step manual checklist in `BOYFINITY_UI_FULL_AUDIT.md` in Roblox Studio, prioritising
   steps 11–15 (hold release, rebind, save/load, invalid config) and step 22–23 (unload/re-exec).
2. Do not merge without a second reviewer looking at `ApplyConfig` and the keybind state machine.
3. `KeyPicker.Mode` persistence and theme completeness remain known issues; they are not blockers for
   this stability pass.

Do not describe 2.1.0 as bug-free. It is: statically verified, not crash-tested in a live client.
