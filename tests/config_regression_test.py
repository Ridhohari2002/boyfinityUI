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
    return failures


def main():
    failures = []
    for test in (test_library, test_button_api_declared_before_click, test_example_and_agents, test_types_and_docs):
        failures.extend(test())

    if failures:
        print("FAIL")
        for failure in failures:
            print(f"- {failure}")
        raise SystemExit(1)
    print("PASS")


if __name__ == "__main__":
    main()
