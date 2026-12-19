# boyfinityUI 2.1.0 — Phase 8 release candidate

Final smoke test, source consistency, documentation, example, release package and regression for the
2.1.0 working tree. No commit, no push, no publish, no place save.

- Date: 2026-12-01
- Studio: `Place1`, local, `persistedToCloud = false`, back in `Edit` after the run
- Runtime: source injected over a local HTTP server, executed in `Client` during Play via the official
  Studio MCP; viewport 1432x793
- Library: `Library.lua` 172805 bytes, `Version = "2.1.0"`
- Status label: **Release Candidate** (not stable)

## 1. Executive summary

Three real defects were found and fixed, all in areas phase 7 could not reach:

1. The custom cursor died after `Unload()` → `CreateWindow()`. The `RenderStepped` mover was connected
   once at load, disconnected by `Unload`, and never re-attached.
2. `NotifySide = "Left"` / `"Right"` put toast cards at the vertical centre of the screen, over the
   crosshair. They now anchor to the bottom.
3. `Tab:UpdateWarningBox` forced the desktop 50/50 column layout back onto a stacked touch tab.

One claim from the reported list was disproved by measurement (KeyPicker binding its own click), and
one (thread-capability failures inside `gethui`) could not be produced in this environment and was
left untouched rather than speculatively rewritten.

Everything available to test passes: **189 runtime assertions**, 20/20 lifecycle cycles, Python
regression, stylua parse, clean diff, public API additive only (0 removed). The README was rewritten
to a full usage guide, `examples/BasicUsage.luau` was added and executed end-to-end, and
`release/BOYFINITY-UI-2.1.0/` contains 7 files and nothing else.

**Decision: `READY_WITH_KNOWN_LIMITATIONS`** — executor storage and real touch remain unverifiable
here; no P0/P1 is open.

## 2. Final source status

| File | Size | State |
|---|---|---|
| `Library.lua` | 172805 | 3 fixes this phase; version 2.1.0 |
| `init.lua` | 17779 | unchanged, version 2.1.0 |
| `Library.d.luau` | 10144 | `BindCursor` + `CursorBound` added; zero missing declarations |
| `README.md` | 13591 | rewritten, 17 sections |
| `CHANGELOG.md` | 8229 | phase-7 and phase-8 entries under 2.1.0 → Fixed |
| `AGENTS.md` | — | destroy contract extended in phase 7 |
| `docs/index.html` | — | drawer API rows, mobile wording corrected |
| `examples/BasicUsage.luau` | 5889 | new, executed in Studio |

No local endpoints, test servers, debug prints or `BOYFINITY_TEST` references exist in `Library.lua`,
`init.lua` or `Library.d.luau` (grep for `127.0.0.1`, `localhost`, `8765`, `BOYFINITY_TEST`, `print(`,
`DZ_` returns nothing). Version strings agree across `Library.lua`, `init.lua`, README, CHANGELOG and
`docs/index.html`.

## 3. Desktop smoke test

| Area | Check | Result |
|---|---|---|
| Window | create, visible, one active tab | PASS |
| Window | drag from topbar | `120,22` → `190,82` (+70/+60) |
| Window | drag starting in a focused TextBox | window did not move |
| Window | sidebar API | `SetSidebarVisible` / `IsSidebarVisible` round-trip |
| Window | drawer + mode chip absent on desktop | both `nil` |
| Button | click | 1 callback |
| Toggle | click | `false → true`, 1 callback |
| Checkbox | click | `false → true`, 1 callback |
| Dropdown single | open, choose `C` | value `C`, 1 callback, entry 22px |
| Dropdown multi | two taps | set grew per tap, popup stayed open |
| Dropdown flip | 320px layer | opened above the field (`434 < 438`) |
| Slider | click 25% / drag 75% | `25` then `75`, callbacks follow |
| Input | focus and blur | `GetFocusedTextBox()` true, drag guard held |
| Colour picker | open | popup opened, layer visible |
| KeyPicker | click, click again | listening → cancelled, value unchanged |
| KeyToggle | switch click | enabled, exactly 1 callback |
| KeyToggle | right-click mode cycle | `Toggle → Hold` |
| Popup | outside click | closed |
| Notification | `Notify` | 1 card, bottom-anchored |
| Tabs | switch and back | state preserved |
| Destroy | element, double destroy | unregistered, no error |
| Unload | with popup open | popup closed, registries 0, signals 0 |
| Re-init | after Unload | 1 window, listeners rebound, cursor bound |

## 4. Keyboard test — SKIPPED

`user_keyboard_input` fails for every documented action shape (`keyDown`, `keyUp`, `keyPress`,
`textInput`) with `Error: Argument 2 missing or nil`, including for plain `E` and for
`KeyCode.F5`. The tool's argument schema validates and then the runtime call fails, so this is a
broken tool in this MCP build, not a bad parameter.

Not exercised this phase: menu key `RightShift`, Escape/Backspace cancellation, key press binding,
Hold press/release, Always press, rebind to a new key.

Covered elsewhere: Escape/Backspace cancellation and the rebind flow have static assertions
(`test_phase3_fixes`) and were verified in the phase-3 runtime pass; the click-to-cancel path was
re-verified this phase with the mouse.

Manual steps for a real session:

1. Press `RightShift` — window hides; press again — shows.
2. Click the key button of a `KeyToggle`, press `F` — value becomes `F`, listening clears.
3. Repeat, press `Escape` — listening clears, value unchanged. Repeat with `Backspace`.
4. `Mode = "Toggle"`: press the bound key with the switch off — switch flips on, 1 callback.
5. `Mode = "Hold"`: hold the key — `GetState()` true; release — false, switch unchanged.
6. `Mode = "Always"`: switch on, press the key — 1 callback per press.
7. Press `RightShift` while the window is focused inside a TextBox — typing must not toggle it.

## 5. Config storage test — SKIPPED (end-to-end)

Runtime capability probe in Studio Play:

```
writefile nil  readfile nil  isfile nil  delfile nil  isfolder nil
makefolder nil listfiles nil getgenv nil gethui nil    cloneref nil
```

No file API and no `getgenv`, so `SaveConfig` correctly returns
`false, "no config storage available"`. No executor was installed and no third-party script was run,
per the brief.

Verified instead, and still valid:

- `GetConfig()` shape: `{ Options = {...}, Toggles = {...} }`, colour serialised as
  `{ __type = "Color3", R, G, B }`, multi-dropdown as a set copy.
- `ApplyConfig` semantics: identical value → 0 callbacks; changed value → 1 `Callback` + 1 `Changed`;
  `ApplyConfig(data, false)` → 0 callbacks.
- Name validation: empty / `none` / `bad/name` rejected as `invalid config name`.
- KeyPicker `Callback` is skipped on load so a KeyToggle does not flip its own switch.

## 6. Regression results

| Suite | Result | Phase 7 |
|---|---|---|
| `Test.RunAutomated` | **66/66 PASS** | 66/66 |
| `Test.RunUnload` | **80/80 PASS** | 80/80 |
| `Test.RunPhase7` | **22/22 PASS** | 22/22 |
| `Test.RunPhase8` | **7/7 PASS** | — |
| Mobile code path (`BuildMobile` + `MobileCheck`) | **14/14 PASS** | 14/14 |
| Total runtime assertions | **189** | 182 |

New phase-8 assertions: cursor bound at load, released on unload, rebound after reinit, notification
stack bottom-anchored, warning box keeps full-width left column, stacks the right column, and does not
revert to side-by-side.

Static:

| Check | Result |
|---|---|
| `python tests/config_regression_test.py` | **PASS**, now 11 phase-7 + 8 phase-8 assertions |
| stylua parse (`Library`, `init`, `Library.d`, `example`, `RuntimeTest`) | parses; formatting diffs pre-existing |
| `git diff --check` | clean (LF/CRLF warnings only) |
| Output log | `Hello world!` only |

## 7. Lifecycle results

20 cycles, build → open popup by click → `Unload` → re-init, identical every cycle:

| Metric | Value |
|---|---|
| Popup opened before unload | 20/20 |
| Main frames after unload | 0 |
| Cursor visible after unload | false |
| Signals after unload | 0 |
| Persistent roots | 4 |
| Descendants after unload | 19 |
| Main frames after re-init | 1 |
| Signals after re-init | **12** (was 11 — the cursor mover is now rebound, which is the fix) |
| Descendants after re-init | 154 |
| Key / root listeners after re-init | true / true |
| Notifications after re-init | 1 |

## 8. Public API status

| Surface | Before (HEAD) | Now | Removed |
|---|---|---|---|
| Global methods | 49 | 50 | none |
| `Window` | 11 | 13 | none |
| Element `Api` | 28 | 29 | none |

The single new global method is `Library.BindCursor()`, the rebinder described in §1. It is additive
and internal-leaning; it is declared in `Library.d.luau` together with `Library.CursorBound`.

Type comparison: implementation 48 → declarations 49, `MISSING IN TYPES = []`.
`DECLARED NOT IMPL = ['SetTheme']` is intentional — the type file describes the `Boyfinity` facade,
whose `SetTheme` lives in `init.lua`. Documented in the phase-7 report.

## 9. Documentation status

README now covers all 17 requested topics: what it is, features, requirements, installation, window,
tab, section, every control, `Callback`/`Changed`, `SetValue`/`GetValue`, KeyPicker + KeyToggle modes,
config, window visibility, sidebar API, `Destroy`/`Unload`, a complete example pointer, and limits.

Mobile is described as implemented with **real-device verification pending**; no claim of full mobile
support. No executor is named or promised; storage behaviour is described by capability (`writefile`
or `getgenv`), not by executor brand.

`CHANGELOG.md` gained the three phase-8 fixes. `docs/index.html` keeps the drawer API from phase 7.

## 10. Example status

`examples/BasicUsage.luau` covers: `CreateWindow`, two tabs, left/right groupboxes, button, toggle,
checkbox, slider, input, single and multi dropdown, colour picker, `AddKeyToggle`, standalone
`AddKeyPicker` for the menu key, notifications, `SetMenuKey`, sidebar API, config name + save + load,
element `Destroy`, `Unload`, and a commented re-init block.

Validation was execution, not inspection: the loader block was swapped for a local shim and the file
was run as a ModuleScript in Studio Play. Result — 2 tabs (`Main`, `Settings`), 8 options
(`DemoColor`, `DemoConfigName`, `DemoFlags`, `DemoInput`, `DemoKey`, `DemoMode`, `DemoSlider`,
`ExampleMenuKey`), 3 toggles (`DemoCheck`, `DemoEnabled`, `DemoToggle`), config folder
`boyfinityUI/Example`, sidebar API true, and no runtime error. The only console line is the example's
own `print("sidebar visible:", ...)`.

## 11. Release package contents

`release/BOYFINITY-UI-2.1.0/`

| File | Bytes |
|---|---|
| `Library.lua` | 172805 |
| `init.lua` | 17779 |
| `Library.d.luau` | 10144 |
| `README.md` | 13591 |
| `CHANGELOG.md` | 8229 |
| `LICENSE` | 1091 |
| `examples/BasicUsage.luau` | 5889 |

Excluded on purpose: `tests/`, `docs/`, `preview/`, `assets/`, `components/`, `themes/`, audit reports,
`opencode.jsonc`, `vercel.json`, `Example.lua` (the large demo stays in the repo), and every Studio or
local file. A stray-file scan for `test`, `.log`, `.json`, `.env`, `secret`, `key.` inside the release
folder returns nothing.

`LICENSE` is the Obsidian MIT license (© deividcomsono) that covers the inherited portions. A separate
license for boyfinityUI itself is **not declared** anywhere in the repo. Nothing was invented to fill
that gap; the release ships the inherited license and nothing more.

No ZIP was produced. The folder is ready for one after review.

## 12. Known limitations

- Config persistence needs `writefile`/`readfile` or `getgenv`; unavailable in plain Studio Play (§5).
- Keyboard-driven paths unverified this phase because the MCP keyboard tool is broken (§4).
- Real touch input unverified; Studio's emulator reports `MouseEnabled = true`, so the touch layout
  does not even render there.
- Virtual keyboard height is not exposed by Roblox; a focused input near the bottom can be covered.
- Two `CreateWindow` calls in one script stack two windows (phase 7, measured: 2 windows, +7 signals).
- Notification cards are unbounded; flooding `Notify` stacks until each card expires.
- CoreGui parenting puts GUI space at `y = -58`, so the bottom 58px strip carries no UI.
- Executor-specific behaviour (`gethui`, `cloneref`, file APIs) is outside what this repo can test.
- No project-level license.

## 13. Skipped tests

| Skipped | Reason |
|---|---|
| Keybind capture, Escape/Backspace, menu key, Hold/Always presses | MCP keyboard tool fails for every action shape |
| `SaveConfig` / `LoadConfig` / autoload / delete end-to-end | no `writefile`, no `getgenv` in Studio |
| Capability error inside `gethui` (`lacking capability Plugin`) | not reproducible here; reported stack also points at `Library.lua` line 707, which is `KeepOnScreen` in this tree, not `SetText` |
| Real touch device pass | no device; mouse input is not touch evidence |

## 14. Claims from the reported audit

| # | Claim | Verdict | Action |
|---|---|---|---|
| 1 | `SetText` / `RenderStepped` fail with `lacking capability Plugin` | **Not reproducible.** Line 707 is `KeepOnScreen` here; `SetText` is a plain assignment with no `task.spawn`. A UI command queue would be a speculative rewrite | Not changed; documented |
| 2 | Cursor dies after `Unload` → `CreateWindow` | **True** — `RenderStepped` was bound once at load | Fixed: `Library.BindCursor()` + `CursorBound`, rebound with the root signals; 3 assertions |
| 3 | `Left`/`Right` notifications sit in the middle of the screen | **True** — the `else` branch used `VerticalAlignment.Center` | Fixed: bottom anchor; 1 assertion |
| 4 | KeyPicker binds its own left click (MB1) | **False** — click starts listening, value stays `F5`, second click cancels | No change; measured |
| 5 | `UpdateWarningBox` overwrites the mobile 1-column layout | **True** — `ApplyOffset` always wrote 50/50 | Fixed: mobile branch; 3 assertions |

## 15. Release recommendation

**`READY_WITH_KNOWN_LIMITATIONS`**

- No P0/P1 open. Three P2 defects found this phase were fixed and covered by tests.
- Desktop runtime, regression and lifecycle all pass; Output clean.
- API additive only: 49 → 50, 0 removed; types have no missing declaration.
- Documentation and example are complete and the example was executed.
- Release package is assembled and inspected, with the license caveat recorded.

Not `READY_FOR_RELEASE_CANDIDATE` in the strict sense because executor storage and real-device touch
are untested, and one claim about thread capability is unverified. Neither is a desktop defect.

This is not permission to commit, push, publish, tag or archive. Everything is uncommitted in the
working tree.
