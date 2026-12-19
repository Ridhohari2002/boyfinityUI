# boyfinityUI 2.1.0 — Phase 9 final open-source release

Final distribution audit for the 2.1.0 working tree. No commit, no push, no publish, no tag, no
place save, no executor install.

- Date: 2026-12-19
- Status label: **OPEN-SOURCE RELEASE CANDIDATE — provisional package**
- Owner decision (2026-12-19): no separate boyfinityUI copyright line; keep the upstream MIT notice.
  Provisional ZIP status stands because the holder is intentionally unclaimed and phase-9 source has
  not had a runtime pass.
- Branch: `main`, work tree uncommitted (everything from phase 1–9 is uncommitted modifications or new files)
- Runtime session: **not available this phase** — the Roblox Studio MCP server was removed from the
  session catalog mid-phase, so no Studio run could be performed. Runtime evidence quoted below is
  from phase 8 and predates the phase-9 config change (see §7).

## 1. Executive summary

Phase 9 carried two jobs.

**A. A requested API addition, made mid-phase.** The owner asked for a config-load hook so scripts do
not need a hand-maintained flag-mapping table:

- Config loads are now **silent by default**. `Library:ApplyConfig`, `LoadConfig`,
  `LoadAutoloadConfig` and `ImportConfig` fire element `Callback`/`Changed` only when the trailing
  `FireCallbacks` argument is `true`. Previously any call without `false` fired them. This is a
  deliberate behaviour change, not additive; it is documented in README §9/§12, AGENTS.md hard rules
  15–16, CHANGELOG and `Library.d.luau`.
- New `Library:OnConfigLoaded(fn)` and `Boyfinity:OnConfigLoaded(fn)` return `{ Disconnect() }`. They
  run once after every successful `ApplyConfig` (silent or not) with `(Data, FiredCallbacks)`. They
  are cleared by `Unload()` together with the other listeners.
- `LoadConfig(name, fireCallbacks?)`, `LoadAutoloadConfig(fireCallbacks?)` and
  `ImportConfig(json, fireCallbacks?)` pass the flag through.
- AGENTS.md gained hard rules 15 and 16 and a sync-table pattern (`flags` / `numbers` applied after
  `LoadAutoloadConfig()`), plus an updated verification checklist.

**B. Packaging and license work.** `NOTICE` was added to record provenance without touching the
upstream MIT notice; README gained a license/attribution section; the release folder was rebuilt,
every file hashed, and a **provisional** ZIP was produced and round-tripped.

No P0/P1 defect is open. The package is complete and verified except for two things that are not
mine to decide or cannot be checked without an executor/device:

1. A boyfinityUI copyright holder has not been declared (owner chose not to add a name line yet).
2. The phase-9 library change has only static coverage — no runtime pass was possible this phase.

**Decision: `OPEN_SOURCE_RC_READY_WITH_LIMITATIONS`** (see §15). Owner confirmed no copyright line is
claimed; the remaining limitation is that the phase-9 source change has static checks only and the
owner will run the Studio/keyboard verification himself.

## 2. Source freeze status

All phase 1–8 work is intact; nothing from earlier phases was reverted or dropped.

| File | Change in phase 9 |
|---|---|
| `Library.lua` | config-load semantics + 2 new methods (see §7) |
| `init.lua` | wrapper `OnConfigLoaded`, pass-through params |
| `Library.d.luau` | new declarations + optional params |
| `README.md` | §9 and §12 rewritten; license/attribution section added; files list includes `NOTICE`; two mangled section references (`§17`, `§12`) repaired to plain "section N" |
| `AGENTS.md` | hard rules 15–16, config block, sync-table pattern, checklist, refreshed gotcha |
| `CHANGELOG.md` | old "config load fires" bullet replaced |
| `NOTICE` | new |
| `LICENSE` | unchanged (see §3) |
| `examples/BasicUsage.luau` | unchanged |
| `tests/` | unchanged asserts left; two assertions updated for the new apply condition + 18 new static checks |

Version stays `2.1.0` in `Library.lua`, `init.lua`, README and `docs/index.html`.

## 3. License provenance

- `LICENSE` (unchanged, 1091 bytes) is the MIT License text with `Copyright (c) 2025 deividcomsono`.
- `Library.lua` header: "Own renderer, inspired by Obsidian (deividcomsono, MIT). API-compatible with
  the Obsidian surface documented in docs/." `init.lua` header similar.
- The initial commit (`b86f58b`) already shipped `LICENSE` alongside `Library.lua`, i.e. the upstream
  notice has been present from the start and is preserved verbatim.
- No Obsidian source file is copied into this repository. The shared material is the public API
  shape (window/tab/groupbox/element naming, option-table keys, call signatures). The implementation
  is independent.
- Lucide is fetched at runtime (not bundled) and is ISC-licensed; recorded in `NOTICE`.
- No other third-party source, binary or font is included.

## 4. Copyright and attribution

- Upstream notice preserved untouched: `deividcomsono, 2025, MIT`.
- The owner was asked how to fill a boyfinityUI copyright line and chose **not to add a name line**,
  then confirmed again on 2026-12-19: keep it unclaimed. Therefore `LICENSE` contains only the
  upstream copyright line, and `NOTICE` states explicitly that no boyfinityUI copyright holder is
  declared and none is claimed.
- `NOTICE` separates: (1) upstream Obsidian attribution and what is shared; (2) original boyfinityUI
  work and the unclaimed holder line; (3) third-party assets; (4) combined distribution.
- README §"License and attribution" describes the same split and calls `NOTICE` the detailed record.
- **License is not declared final.** Per the phase brief, with the holder line undecided the release
  cannot be labelled public-open-source-ready.

## 5. README status

The 17 sections from phase 8 remain (overview, features, requirements, installation, window, tab,
section, controls, callbacks, SetValue/GetValue, KeyPicker/KeyToggle, config, window visibility,
sidebar API, Destroy/Unload, complete example, limits) with the new §9/§12 content and the
license/attribution section. No executor is promised; storage is described by capability; mobile is
"implemented, not device-verified"; `loadstring`/ModuleScript requirement stated. No badges or
unprovable statistics were added.

## 6. Example validation

`examples/BasicUsage.luau` is unchanged since it executed successfully in Studio during phase 8
(created 2 tabs, 8 options, 3 toggles, config folder `boyfinityUI/Example`, sidebar API true, no
runtime error; the only console line was its own `print`). It still matches the final API: its
config buttons call `SaveConfig`/`LoadConfig` without relying on load callbacks (they only notify),
so the phase-9 default change does not alter its behaviour. Not re-executed this phase — Studio
tooling was unavailable.

## 7. Regression results

Static checks run this phase (actual output):

| Check | Result |
|---|---|
| `python tests/config_regression_test.py` | **PASS** (now 12 test groups incl. `test_phase9_config_hook`) |
| stylua parse, `--syntax Luau`, on Library/init/types/example/RuntimeTest | parsed, no syntax errors |
| `git diff --check` | clean (LF/CRLF notices only) |
| Public method diff vs HEAD | 49 → **51**, removed `[]`, added `['Library:BindCursor', 'Library:OnConfigLoaded']` |
| Type file vs implementation | impl 49, declared 51, missing `[]`; declared-not-impl `['BindCursor', 'SetTheme']` (both expected: `BindCursor` is defined with `.`, `SetTheme` lives in the facade) |

Change in config semantics, to be exact:

```lua
-- before
if FireCallbacks == false or Same then return end
-- now
if FireCallbacks ~= true or Same then return end
```

So `ApplyConfig(data)` / `LoadConfig(name)` / `LoadAutoloadConfig()` / `ImportConfig(json)` are silent
unless `true` is passed. `Fired` counts the options whose `Callback`/`Changed` fired (KeyPicker
counts `Changed` only, as before). `OnConfigLoaded` handlers run at the end of every `ApplyConfig`
that returns `true`, in `pcall`, with `(Data, Fired)`.

**Not re-run this phase:** the Studio runtime suites (`RunAutomated` 66, `RunUnload` 80, `RunPhase7`
22, `RunPhase8` 7, `MobileCheck` 14 = the 189 assertions) and the 20-cycle stress. Those ran on the
phase-8 source and are therefore **not evidence for the phase-9 edits**. No part of the phase-9
change is covered by a runtime test yet.

## 8. Keyboard validation status

Unchanged from phase 8: **SKIPPED**. The MCP keyboard tool failed for every action shape. Manual
checklist for a real session, in order:

1. `RightShift` hides the window; `RightShift` again shows it.
2. Click a KeyPicker key button, press `F` → value becomes `F`, listening clears.
3. Repeat, press `Escape` → listening clears, value unchanged.
4. Repeat, press `Backspace` → same.
5. `Mode = "Toggle"`: press the bound key with the switch off → switch flips on, one callback.
6. `Mode = "Hold"`: hold → `GetState()` true; release → false; switch unchanged.
7. `Mode = "Always"`: switch on, press → one callback per press.
8. Focus a TextBox, press `RightShift` → typing is not intercepted as a menu toggle.
9. While a KeyPicker is listening, trigger `Unload()` → no stuck listener, no error.
10. Re-initialise (`CreateWindow` again) → keys and menu key work again.

Keyboard manual validation is still pending on the user.

## 9. API compatibility

- Removed methods: **none**.
- Added: `Library:OnConfigLoaded`, `Boyfinity:OnConfigLoaded`. Existing `ImportConfig`,
  `LoadConfig`, `LoadAutoloadConfig` gained optional trailing parameters (call-compatible).
- **Behavioural change:** config load no longer fires element callbacks unless `true` is passed.
  Scripts that relied on the phase-8 default must pass `true` or move their sync into
  `OnConfigLoaded`. This is documented in CHANGELOG/README/AGENTS. Owner requested this change.

## 10. Release package contents

`release/BOYFINITY-UI-2.1.0/` — 8 files, source copies byte-identical to the working tree:

| File | Bytes |
|---|---|
| `Library.lua` | 174154 |
| `init.lua` | 17954 |
| `Library.d.luau` | 10368 |
| `README.md` | 15978 |
| `CHANGELOG.md` | 8398 |
| `LICENSE` | 1091 |
| `NOTICE` | 2046 |
| `examples/BasicUsage.luau` | 5889 |

Excluded (kept in repo for developers): `tests/`, `docs/`, `preview/`, `Example.lua`, `assets/`,
`components/`, `themes/`, `opencode.jsonc`, `vercel.json`, audit reports, local files. Forbidden-file
scan (tests, logs, env, opencode/vercel, caches) returned nothing.

## 11. SHA-256 verification

Working tree vs release folder — all 8 **MATCH**:

```
9360DED26CA6F5E1F5637DEA8113B043EDEA5410516A57980AFFA51E1CCFF885  Library.lua
FE33B6DF04721F0CCA9411CEF4D2AC8C84DDB217D75773DAAF301EEA78FFC4ED  init.lua
7731D789753AE80ED0D8B09358E7FF48BADA4572342418579C6D63F1E48AB217  Library.d.luau
442DD0C647A80C5E11484BE0432844C41FB959D92E742D0F337081F2641E8559  README.md
0AAC59F415A5F39B8A709EBEF52E9916662D0756E7BD4901B608CFC6C93B258E  CHANGELOG.md
2B33DB907689768D158F43CE264F355558DC20AA379AD435D48C40D25A141210  LICENSE
09373C8806990BC8B9EA73CDFB55E7536F550836B3609C1A04E469874EB24346  NOTICE
5479B1322E8CD1F8AFC7EE2D6F46CB8A2D21FA29A5420EB6ADC879D06CF8A3CC  examples/BasicUsage.luau
```

## 12. ZIP verification

`release/BOYFINITY-UI-2.1.0.zip` — **provisional**, 52104 bytes, SHA-256
`E759AA19D86C14C791A66C12506E2547513F7EE521B785B5EF5AE272BC4D420A`.

- Entries: 8 files under `BOYFINITY-UI-2.1.0/` (root folder present, no stray files, no duplicates).
- Extracted to a temp directory and compared: 8/8 hashes match the release folder; 0 mismatches.
- Status: **provisional** — not signed off as a public distribution because the holder line is
  undeclared and the phase-9 source has no runtime pass.

## 13. Known limitations

- Config load is silent by default; callers relying on phase-8 load callbacks must pass `true` or
  use `OnConfigLoaded`.
- No runtime execution of phase-9 edits (Studio MCP unavailable) — static checks only.
- Executor file storage (`writefile` family) and `getgenv` storage cannot be tested in Studio.
- `gethui`/capability failures reported earlier not reproducible here.
- Keyboard input via MCP broken (phase 8); key-driven paths SKIPPED.
- Real touch devices unverified; Studio emulator reports `MouseEnabled = true`.
- Virtual keyboard height unknown; bottom inputs can be obscured.
- `CreateWindow` twice stacks windows (documented, not changed).
- Notification cards unbounded.
- CoreGui `y = -58` inset means the bottom 58px strip is UI-free.
- No boyfinityUI copyright line declared; `LICENSE` is the preserved upstream MIT notice.

## 14. Skipped tests

| Skipped | Reason |
|---|---|
| Studio runtime suites + 20-cycle stress | Studio MCP server unavailable this phase |
| Keyboard paths | MCP keyboard tool broken (phase 8) |
| Executor storage end-to-end | no `writefile`/`getgenv` in Studio |
| Real touch device pass | no device |
| Example re-execution | Studio MCP unavailable; phase-8 execution stands for the unchanged file |

## 15. Final recommendation

**`OPEN_SOURCE_RC_READY_WITH_LIMITATIONS`**

- Owner confirmed (2026-12-19) the holder line stays unclaimed. `LICENSE` keeps the upstream MIT
  notice unchanged; `NOTICE` and README record the separation. No copyright is claimed over upstream
  or over the project's own name.
- Provenance is clear (initial commit, headers, no Obsidian source files copied, Lucide via runtime).
- Static regression, type/API diff, README, AGENTS, example, package hashes and the provisional ZIP
  are verified.
- Open limitation: the phase-9 config change (`ApplyConfig` silent default, `OnConfigLoaded`) has
  static coverage only; Studio runtime suites and the keyboard checklist were not re-run because the
  Studio MCP server is unavailable. Owner will test.

What the user still needs to do:

1. Run the Studio runtime suites on this source and the manual keyboard checklist (§8).
2. If the silent-load default breaks a script that relied on phase-8 load callbacks, pass `true` or
   move the sync into `OnConfigLoaded`.
3. Nothing else is pending; commit/push were done only on the owner's explicit instruction.

Pushed commits are not a licence sign-off; the repository state is the same tree described here.
