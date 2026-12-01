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


def main():
    failures = []
    for test in (test_library, test_button_api_declared_before_click, test_key_toggle_row, test_example_and_agents, test_types_and_docs):
        failures.extend(test())

    if failures:
        print("FAIL")
        for failure in failures:
            print(f"- {failure}")
        raise SystemExit(1)
    print("PASS")


if __name__ == "__main__":
    main()
