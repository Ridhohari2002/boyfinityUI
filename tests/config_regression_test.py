from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def source(name):
    return (ROOT / name).read_text(encoding="utf-8-sig", errors="replace")


def check(label, condition, failures):
    if not condition:
        failures.append(label)


def test_library():
    failures = []
    lib = source("Library.lua")
    check(
        "unified file storage guard",
        "local function UseFileStorage()" in lib
        and "writefile ~= nil and readfile ~= nil and isfile ~= nil and isfolder ~= nil and listfiles ~= nil and makefolder ~= nil and delfile ~= nil" in lib,
        failures,
    )
    check(
        "RefreshConfigLists forward declaration is assigned",
        "local RefreshConfigLists" in lib
        and "RefreshConfigLists = function(Selected)" in lib
        and "local function RefreshConfigLists" not in lib,
        failures,
    )
    check("SaveConfig refreshes dropdown", lib.count("RefreshConfigLists(Name)") >= 2, failures)
    check("DeleteConfig refreshes dropdown", lib.count("RefreshConfigLists()") >= 2, failures)
    check("config errors expose reason", "Library.LastConfigError = tostring(Err)" in lib, failures)
    check(
        "ImportConfig stores failure reason",
        'Library.LastConfigError = "empty string"' in lib
        and 'Library.LastConfigError = "invalid json"' in lib
        and 'Library.LastConfigError = "invalid payload"' in lib,
        failures,
    )
    return failures


def test_button_api_declared_before_click():
    failures = []
    lib = source("Library.lua")
    start = lib.index("function ElementFactory.Button(Box, Info)")
    end = lib.index("function ElementFactory.Toggle(", start)
    body = lib[start:end]

    declaration = body.find("local Api")
    click = body.find("Holder.MouseButton1Click:Connect(")
    check(
        "Button: local Api declared before MouseButton1Click",
        declaration != -1 and click != -1 and declaration < click,
        failures,
    )
    return failures


def test_key_toggle_row():
    failures = []
    lib = source("Library.lua")

    check("Library exposes AddKeyToggle", "function Box:AddKeyToggle(" in lib, failures)
    check("KeyToggle factory exists", "function ElementFactory.KeyToggle(" in lib, failures)

    start = lib.index("--// key state")
    end = lib.index("--// element factories", start)
    key_state = lib[start:end]
    check("listener reads live key value", "Option.Value == Name" in key_state, failures)
    check("listener ignores default key", "Option.Default == Name" not in key_state and "Info.Default" not in key_state, failures)
    check("key toggle respects enabled state", "Option.EnabledOption.Value" in key_state, failures)
    check("toggle mode bypasses switch gate", 'or Option.Mode == "Toggle"' in key_state, failures)

    factory_start = lib.index("function ElementFactory.KeyToggle(")
    factory_end = lib.index("function ElementFactory.ColorPicker(", factory_start)
    factory = lib[factory_start:factory_end]
    check("key toggle switch is clickable", 'local Switch = New("TextButton"' in factory, failures)
    check("key toggle switch owns click handler", "Switch.MouseButton1Click:Connect(" in factory, failures)
    check("key toggle SetValue is fully defined", "function ToggleApi:SetValue(Value, Silent)" in factory and "ToggleApi.Value = Value == true" in factory, failures)
    check("key toggle SetValue does not call nil base", "local ToggleSetValue" not in factory, failures)
    check("key toggle defines GetValue", "function ToggleApi:GetValue()" in factory, failures)
    check("key toggle defines GetState", "function ToggleApi:GetState()" in factory, failures)
    check("key toggle switch is active and topmost", "Active = true" in factory and "ZIndex = 5" in factory, failures)
    check(
        "key toggle wires key callback",
        "local KeyCallback = KeyApi.Callback" in factory
        and "KeyApi.Callback = function(State)" in factory
        and "ToggleApi:SetValue(State == true)" in factory
        and "SafeCallback(KeyCallback, State)" in factory,
        failures,
    )
    check("key callback flips switch only in toggle mode", 'if KeyApi.Mode == "Toggle" then' in factory, failures)

    example = source("Example.lua")
    check("Example uses combined key toggle", 'Aimbot:AddKeyToggle("AimbotKey", "AimbotEnabled", {' in example, failures)
    check("Example removes separate aim key row", 'Aimbot:AddLabel("Aim key"):AddKeyPicker(' not in example, failures)
    check("Example removes separate enable toggle row", 'Aimbot:AddToggle("AimbotEnabled"' not in example, failures)
    return failures


def test_example_and_agents():
    failures = []
    for name in ("Example.lua", "AGENTS.md"):
        text = source(name)
        check(f"{name}: no manual dropdown refresh", "Boyfinity.Options.ConfigList:Refresh(" not in text, failures)
        check(f"{name}: save errors reported", text.count("local Ok, Err = Boyfinity:SaveConfig(Name)") >= 3, failures)
        check(f"{name}: delete errors reported", "local Ok, Err = Boyfinity:DeleteConfig(" in text, failures)
        check(f"{name}: import errors reported", "local Ok, Err = Boyfinity:ImportConfig(Data)" in text, failures)

    example = source("Example.lua")
    check("overwrite autoload reuses stored name", "local Name = Boyfinity:GetAutoload()" in example, failures)
    return failures


def test_types_and_docs():
    failures = []
    types = source("Library.d.luau")
    check("LastConfigError typed", "LastConfigError: string?," in types, failures)
    check("DeleteConfig return typed", "DeleteConfig: (self: Library, name: string?) -> (boolean, string?)," in types, failures)
    check("SetAutoload return typed", "SetAutoload: (self: Library, name: string?) -> (boolean, string?)," in types, failures)

    docs = source("docs/index.html")
    check("docs: dropdown feedback", "<h2>Dropdown feedback</h2>" in docs, failures)
    check("docs: unified storage", "and <code>delfile</code> all exist" in docs, failures)
    check("types: key toggle declared", "AddKeyToggle: (self: Groupbox" in types, failures)
    check("docs: key toggle documented", "AddKeyToggle" in docs, failures)
    agents = source("AGENTS.md")
    check("agents: key toggle documented", "AddKeyToggle" in agents, failures)
    check(
        "agents: key toggle modes documented",
        'Mode = "Toggle"' in agents and "never flips the row switch" in agents and "must use `Mode = \"Toggle\"`" in agents,
        failures,
    )
    return failures


def test_runtime_contracts():
    failures = []
    lib = source("Library.lua")
    flat = "\n".join(line.strip() for line in lib.splitlines())

    check("version bumped to 2.1.0", 'Version = "2.1.0"' in lib, failures)

    check(
        "global input listeners are tracked for unload",
        "Library:GiveSignal(UserInputService.InputBegan:Connect(" in flat
        and "Library:GiveSignal(UserInputService.InputEnded:Connect(" in flat,
        failures,
    )
    check("input handlers stop after unload", "if GameProcessed or Library.Unloaded then" in flat, failures)
    check("key capture blocks feature firing", "if Library.KeyPickerListening then\nreturn\nend" in flat, failures)
    check(
        "hold release mirrors press gates",
        "Option.Held == true" in lib and "and not Option.Disabled" in lib,
        failures,
    )

    check("destroy unregisters option", "local function UnregisterElement(" in lib, failures)
    check(
        "every element destroy unregisters",
        lib.count("UnregisterElement(Api, Box") >= 10,
        failures,
    )
    check("keypicker destroy closes listener", "Api:CancelListening()" in lib, failures)
    check("destroyed keypicker row cleaned", "Api.KeybindRow:Destroy()" in lib, failures)

    check(
        "apply config fires callbacks on change",
        "function Library:ApplyConfig(Data, FireCallbacks)" in lib
        and "local Same = SameValue(Option.Value, Value)" in lib
        and "SafeCallback(Option.Callback, Option.Value)" in lib,
        failures,
    )
    check(
        "color deserialize validates fields",
        "local R, G, B = tonumber(Value.R), tonumber(Value.G), tonumber(Value.B)" in lib,
        failures,
    )
    check(
        "config names reject path separators",
        'Name:find("[/\\\\]")' in lib and 'Name:find("%.%.")' in lib,
        failures,
    )
    check("delete clears autoload", "if Library:GetAutoload() == Name then" in lib, failures)
    check("menu key rejects empty and none", 'string.lower(Name) == "none"' in lib, failures)

    check("slider default is clamped", "Value = math.clamp(DefaultValue, MinValue, MaxValue)" in lib, failures)
    check("slider rounds negatives symmetrically", "return math.ceil(Scaled - 0.5) / Mult" in lib, failures)
    check("numeric input writes back", "TextBox.Text ~= Value" in lib, failures)

    check(
        "dropdown copies multi values",
        "local function CopySet(Source, Filter)" in lib and "Api.Value = CopySet(Value, Filter)" in lib,
        failures,
    )
    check("dropdown clamps popup Y", "PopupY = math.max(8, Position.Y - PopupHeight - 4)" in lib, failures)
    check("color picker guards value type", 'if typeof(Color) ~= "Color3" then' in lib, failures)
    check(
        "color picker drag connections are disposable",
        "local function StartDrag(Input)" in lib and "Panel.Destroying:Connect(StopDrag)" in lib,
        failures,
    )
    check("window hide closes popups", "HideTooltip()\n        Library:ClosePopup()" in lib, failures)
    check("drag respects ui scale", "local function ScaleOf(Object)" in lib, failures)
    check("drag clamps to the viewport", "KeepOnScreen(Object)" in lib, failures)
    check(
        "drag ignores a second touch",
        "Input.UserInputType == Enum.UserInputType.Touch and Input ~= DragInput" in lib,
        failures,
    )
    check("mobile mode chip exists", "Api.ModeChip = ModeChip" in lib, failures)
    check("mobile slider hit area", "local TouchTarget = Track" in lib, failures)
    check("viewport scale floor fits a phone", "math.clamp(Scale, 0.4, 1)" in lib, failures)
    check("hidden active tab falls back", "NextTab:Show()" in lib, failures)
    return failures


def test_phase2_regressions():
    failures = []

    lib = source("Library.lua")
    check(
        "scope: NormalizeConfigName declared before ConfigExists",
        lib.index("local NormalizeConfigName") < lib.index("local function ConfigExists("),
        failures,
    )
    check(
        "apply config skips KeyPicker callback",
        'if Option.Type ~= "KeyPicker" then' in lib
        and "SafeCallback(Option.Callback, Option.Value)" in lib,
        failures,
    )
    check(
        "apply config compares table values",
        "local function SameValue(A, B)" in lib and "return SameValue(Option.Value, Value)" not in lib,
        failures,
    )
    check(
        "dropdown resolves numeric default after refresh",
        "Api.Value = Api.Options[Api.Value] or Api.Value" in lib,
        failures,
    )
    check(
        "disabled picker releases held state",
        "Api.Held = false\n                SafeCallback(Api.Callback, false)" in lib,
        failures,
    )
    check(
        "unload cancels active key capture",
        "pcall(Option.CancelListening, Option)" in lib,
        failures,
    )
    check(
        "silent apply path is preserved",
        "if FireCallbacks ~= true or Same then" in lib and "Option:SetValue(Value, true)" in lib,
        failures,
    )
    return failures


def test_no_use_before_local_declaration():
    """Catches the ConfigExists / NormalizeConfigName class of bug: a call to a
    name that is only bound to a local further down the file."""
    import re

    failures = []
    lines = source("Library.lua").splitlines()
    declared = {}
    for number, line in enumerate(lines, 1):
        match = (
            re.match(r"local function (\w+)", line)
            or re.match(r"local (\w+)\s*$", line)
            or re.match(r"local (\w+)\s*=", line)
        )
        if match:
            declared.setdefault(match.group(1), number)

    for name, declared_at in declared.items():
        pattern = re.compile(r"(?<![\w.])" + re.escape(name) + r"\s*\(")
        for number, line in enumerate(lines[: declared_at - 1], 1):
            if pattern.search(line) and not line.strip().startswith("--"):
                failures.append(f"scope: {name} called at L{number} but declared at L{declared_at}")
                break
    return failures


def test_phase3_fixes():
    failures = []
    lib = source("Library.lua")
    flat = "\n".join(line.strip() for line in lib.splitlines())

    # B1: InputObject has no Target member.
    check("drag: no InputObject.Target", "Input.Target" not in lib, failures)
    check(
        "drag: typing guard uses GetFocusedTextBox",
        "UserInputService:GetFocusedTextBox()" in lib and "TypingInside" in lib,
        failures,
    )
    check("drag: drag still starts after guard", "Dragging = true" in flat, failures)

    # B2: Unload must not destroy the GUI root that CreateWindow reuses.
    check("unload: ScreenGui is no longer destroyed", "ScreenGui:Destroy()" not in lib, failures)
    check("unload: hides the custom cursor", "Library:SetCustomCursor(false)" in flat, failures)
    check("unload: notification stack survives", 'NotifyStack:SetAttribute("BoyfinityPersistent", true)' in flat, failures)
    check("unload: persistent roots marked", 'BoyfinityPersistent' in lib, failures)
    check(
        "unload: non-persistent children are destroyed",
        'if not Child:GetAttribute("BoyfinityPersistent") then' in flat,
        failures,
    )

    # B3: re-initialisation restores lifecycle state and key listeners.
    check("reinit: Unloaded flag cleared on CreateWindow", "Library.Unloaded = false" in flat, failures)
    check(
        "reinit: key listeners rebind once",
        "Library.KeyInputBound = true" in flat and "if Library.KeyInputBound then" in flat,
        failures,
    )
    check("reinit: key binding invoked", "BindKeyInput()" in flat, failures)
    check(
        "reinit: root signals rebound once",
        "Library.RootSignalsBound = true" in flat and "if Library.RootSignalsBound then" in flat,
        failures,
    )

    # B4: Escape cancels a capture even when CoreGui consumed the key.
    check(
        "keypicker: escape handled before GameProcessed gate",
        "if GameProcessed and not IsCancelKey then" in flat,
        failures,
    )
    check("keypicker: backspace still cancels", "Enum.KeyCode.Backspace" in flat, failures)
    return failures


def test_phase7_fixes():
    failures = []
    lib = source("Library.lua")
    flat = "\n".join(line.strip() for line in lib.splitlines())
    types = source("Library.d.luau")

    # P7-1: destroying a KeyToggle row must clear both registries and the keybind row.
    check(
        "keytoggle destroy clears Options",
        "if Library.Options[KeyIdx] == KeyApi then" in flat,
        failures,
    )
    check(
        "keytoggle destroy clears Toggles",
        "if Library.Toggles[ToggleIdx] == ToggleApi then" in flat,
        failures,
    )
    check("keytoggle destroy drops the keybind row", "KeyApi.KeybindRow:Destroy()" in flat, failures)
    check("keytoggle destroy cancels listening", "pcall(KeyApi.CancelListening, KeyApi)" in flat, failures)

    # P7-2: a groupbox owns its elements, so Destroy must unregister them too.
    check("box destroy detaches elements", "local Elements = table.clone(Box.Elements)" in flat, failures)
    check("box destroy calls element Destroy", "pcall(Element.Destroy, Element)" in flat, failures)

    # P7-3: the slider exposes its track so callers do not guess geometry.
    check("slider exposes Track", "Track = Track," in flat, failures)

    # P7-4: the type surface must describe the registry and icon helpers.
    for name in ("AddToRegistry", "RemoveFromRegistry", "UpdateColorsUsingRegistry", "CreateIcon", "ClosePopup"):
        check(f"types declare {name}", f"{name}: (self: Library" in types, failures)

    return failures


def test_phase8_fixes():
    failures = []
    lib = source("Library.lua")
    flat = "\n".join(line.strip() for line in lib.splitlines())
    types = source("Library.d.luau")

    # P8-1: the cursor signal must be rebindable after Unload.
    check("cursor binder exists", "function Library.BindCursor()" in flat, failures)
    check("cursor binder guarded", "if Library.CursorBound then" in flat, failures)
    check("unload clears the cursor flag", "Library.CursorBound = false" in flat, failures)
    check("reinit rebinds the cursor", "Library.BindCursor()" in flat, failures)

    # P8-2: Left/Right notification stacks must not sit on the crosshair.
    check(
        "side notifications anchor to the bottom",
        "NotifyList.VerticalAlignment = Enum.VerticalAlignment.Bottom" in flat,
        failures,
    )

    # P8-3: the warning box must keep the touch column layout.
    check("warning box checks IsMobile", "if Library.IsMobile then" in flat, failures)
    check("warning box keeps full-width touch columns", "Left.Size = UDim2.new(1, 0, 0.5, -Offset / 2 - 3)" in flat, failures)

    check("types declare BindCursor", "BindCursor: (self: Library)" in types, failures)

    return failures


def test_phase9_config_hook():
    failures = []
    lib = source("Library.lua")
    init = source("init.lua")
    types = source("Library.d.luau")
    flat = "\n".join(line.strip() for line in lib.splitlines())
    init_flat = "\n".join(line.strip() for line in init.splitlines())

    # Callbacks are opt-in on load; the hook runs regardless.
    check("apply is silent unless fireCallbacks == true", "if FireCallbacks ~= true or Same then" in flat, failures)
    check("config hook fires at end of apply", "FireConfigLoaded(Data, Fired)" in flat, failures)
    check("apply counts fired callbacks", "Fired = Fired + 1" in flat, failures)
    check("config loaded handlers table exists", "Library.ConfigLoadedHandlers = {}" in flat, failures)
    check("OnConfigLoaded registers and disconnects", "function Library:OnConfigLoaded(Func)" in flat and "table.find(Library.ConfigLoadedHandlers, Func)" in flat, failures)
    check("hook runs in pcall", "pcall(Handler, Data, FiredCallbacks)" in flat, failures)
    check("unload clears config hooks", "Library.ConfigLoadedHandlers = {}" in flat, failures)
    check("invalid config does not fire hook", "if typeof(Data) ~= \"table\" then" in flat, failures)

    # Pass-through on every config entry point.
    check("LoadConfig accepts fireCallbacks", "function Library:LoadConfig(Name, FireCallbacks)" in flat, failures)
    check("ImportConfig accepts fireCallbacks", "function Library:ImportConfig(Encoded, FireCallbacks)" in flat, failures)
    check("LoadAutoloadConfig accepts fireCallbacks", "function Library:LoadAutoloadConfig(FireCallbacks)" in flat, failures)
    check("LoadAutoloadConfig forwards it", "Library:LoadConfig(Name, FireCallbacks)" in flat, failures)

    # Wrapper surface.
    check("wrapper forwards OnConfigLoaded", "function Boyfinity:OnConfigLoaded(Func)" in init_flat, failures)
    check("wrapper LoadConfig forwards fireCallbacks", "function Boyfinity:LoadConfig(Name, FireCallbacks)" in init_flat, failures)
    check("wrapper LoadAutoloadConfig forwards fireCallbacks", "function Boyfinity:LoadAutoloadConfig(FireCallbacks)" in init_flat, failures)

    # Types.
    check("types declare OnConfigLoaded", "OnConfigLoaded: (self: Library, handler:" in types, failures)
    check("types declare ConfigLoadedHandlers", "ConfigLoadedHandlers:" in types, failures)
    check("types fireCallbacks on LoadConfig", "LoadConfig: (self: Library, name: string?, fireCallbacks: boolean?)" in types, failures)
    check("types fireCallbacks on LoadAutoloadConfig", "LoadAutoloadConfig: (self: Library, fireCallbacks: boolean?)" in types, failures)
    check("types fireCallbacks on ImportConfig", "ImportConfig: (self: Library, encoded: string, fireCallbacks: boolean?)" in types, failures)

    return failures


def main():
    failures = []
    for test in (
        test_library,
        test_button_api_declared_before_click,
        test_key_toggle_row,
        test_example_and_agents,
        test_types_and_docs,
        test_runtime_contracts,
        test_phase2_regressions,
        test_no_use_before_local_declaration,
        test_phase3_fixes,
        test_phase7_fixes,
        test_phase8_fixes,
        test_phase9_config_hook,
    ):
        failures.extend(test())

    if failures:
        print("FAIL")
        for failure in failures:
            print(f"- {failure}")
        raise SystemExit(1)
    print("PASS")


if __name__ == "__main__":
    main()
