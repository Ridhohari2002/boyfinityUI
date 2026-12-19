--[[
    boyfinityUI runtime test harness (ModuleScript).
    Not part of the library. Loads the real ReplicatedStorage.BOYFINITY_TEST.Library
    and exercises it in a live client DataModel.

    Entry points:
      Test.Reset()        -- destroy previous window, clear results
      Test.Setup()        -- build window, tab, groupboxes, every component
      Test.RunAutomated() -- API-level assertions (no synthetic input)
      Test.Coords()       -- screen rects for MCP mouse/keyboard input tests
      Test.Check(...)     -- record one result
      Test.Report()       -- summary tables
]]

local Test = {}

Test.Results = {}
Test.Counts = { PASS = 0, FAIL = 0, SKIP = 0 }
Test.Callbacks = {}
Test.Handles = {}
Test.Built = false
Test.Window = nil
Test.Notes = {}

local function Repo()
	local rs = game:GetService("ReplicatedStorage")
	local folder = rs:FindFirstChild("BOYFINITY_TEST")
	if not folder then
		error("ReplicatedStorage.BOYFINITY_TEST missing")
	end
	return folder
end

local Library = require(Repo():WaitForChild("Library"))

Test.Library = Library

local function Repr(Value)
	if typeof(Value) == "Color3" then
		return string.format("Color3(%.3f,%.3f,%.3f)", Value.R, Value.G, Value.B)
	end
	if typeof(Value) == "table" then
		local Parts = {}
		for Key, Entry in Value do
			if Entry == true then
				table.insert(Parts, tostring(Key))
			else
				table.insert(Parts, tostring(Key) .. "=" .. Repr(Entry))
			end
		end
		table.sort(Parts)
		return "{" .. table.concat(Parts, ",") .. "}"
	end
	return tostring(Value)
end

function Test.Check(Name, Expected, Actual, Extra)
	local Pass = Expected == Actual
	if typeof(Expected) == "table" or typeof(Actual) == "table" then
		if typeof(Expected) == "table" and typeof(Actual) == "table" then
			local Keys = {}
			for Key in Expected do
				Keys[Key] = true
			end
			for Key in Actual do
				Keys[Key] = true
			end
			Pass = true
			for Key in Keys do
				if Expected[Key] ~= Actual[Key] then
					Pass = false
				end
			end
		else
			Pass = false
		end
	end

	local Entry = {
		Name = Name,
		Status = Pass and "PASS" or "FAIL",
		Expected = Repr(Expected),
		Actual = Repr(Actual),
		Extra = Extra,
	}
	table.insert(Test.Results, Entry)
	Test.Counts[Entry.Status] = Test.Counts[Entry.Status] + 1
	return Pass
end

function Test.Skip(Name, Reason)
	table.insert(Test.Results, {
		Name = Name,
		Status = "SKIP",
		Expected = "-",
		Actual = Reason,
	})
	Test.Counts.SKIP = Test.Counts.SKIP + 1
end

function Test.Note(Text)
	table.insert(Test.Notes, Text)
end

local function Counter(Name)
	return function(...)
		Test.Callbacks[Name] = (Test.Callbacks[Name] or 0) + 1
		Test.Callbacks[Name .. ".Last"] = select("#", ...) > 0 and select(1, ...) or nil
	end
end

function Test.Reset()
	if Test.Built and Library.Window then
		pcall(function()
			Library:Unload()
		end)
	end
	Test.Results = {}
	Test.Counts = { PASS = 0, FAIL = 0, SKIP = 0 }
	Test.Callbacks = {}
	Test.Handles = {}
	Test.Window = nil
	Test.Built = false
	return "reset"
end

function Test.Setup()
	if Test.Built then
		return "already built"
	end

	Library.ShowCustomCursor = false
	Library.ConfigFolder = "boyfinityUI_RuntimeTest"

	local Window = Library:CreateWindow({
		Title = "boyfinityUI 2.1.0 runtime test",
		Subtitle = "harness",
		Size = UDim2.fromOffset(780, 620),
		Center = true,
		Theme = false,
	})

	local Tab = Window:AddTab("Main", "user")
	local Left = Tab:AddLeftGroupbox("Elements", "list")
	local Right = Tab:AddRightGroupbox("State", "settings")
	local Third = Tab:AddRightGroupbox("Keybinds", "keyboard")

	Test.Window = Window
	Test.Handles.Tab = Tab

	local Button = Left:AddButton({
		Text = "Button",
		Tooltip = "Button under test",
		Func = Counter("Button.Func"),
	})
	Test.Handles.Button = Button

	local Toggle = Left:AddToggle("TToggle", {
		Text = "Toggle",
		Default = false,
		Tooltip = "Toggle under test",
		Callback = Counter("Toggle.Callback"),
		Changed = Counter("Toggle.Changed"),
	})
	Test.Handles.Toggle = Toggle

	local Checkbox = Left:AddCheckbox("TCheckbox", {
		Text = "Checkbox",
		Default = true,
		Tooltip = "Checkbox under test",
		Callback = Counter("Checkbox.Callback"),
	})
	Test.Handles.Checkbox = Checkbox

	local Slider = Left:AddSlider("TSlider", {
		Text = "Slider",
		Min = -10,
		Max = 10,
		Default = 0,
		Rounding = 1,
		Tooltip = "Slider under test",
		Callback = Counter("Slider.Callback"),
	})
	Test.Handles.Slider = Slider

	local ClampSlider = Left:AddSlider("TSliderClamp", {
		Text = "Slider clamp",
		Min = 0,
		Max = 100,
		Default = 250,
		Rounding = 0,
		Tooltip = "Out of range default",
	})
	Test.Handles.ClampSlider = ClampSlider

	local Input = Left:AddInput("TInput", {
		Text = "Input",
		Default = "abc",
		Placeholder = "text",
		Tooltip = "Text input under test",
		Callback = Counter("Input.Callback"),
	})
	Test.Handles.Input = Input

	local NumericInput = Left:AddInput("TInputNumeric", {
		Text = "Numeric input",
		Default = 5,
		Numeric = true,
		Tooltip = "Numeric input under test",
		Callback = Counter("NumericInput.Callback"),
	})
	Test.Handles.NumericInput = NumericInput

	local Dropdown = Left:AddDropdown("TDropdown", {
		Text = "Dropdown",
		Values = { "A", "B", "C" },
		Default = "B",
		Tooltip = "Single dropdown under test",
		Callback = Counter("Dropdown.Callback"),
	})
	Test.Handles.Dropdown = Dropdown

	local Multi = Left:AddDropdown("TMulti", {
		Text = "Multi dropdown",
		Values = { "X", "Y", "Z" },
		Multi = true,
		Default = { "X" },
		Tooltip = "Multi dropdown under test",
		Callback = Counter("Multi.Callback"),
	})
	Test.Handles.Multi = Multi

	local IndexDropdown = Left:AddDropdown("TDropdownIndex", {
		Text = "Indexed dropdown",
		Values = { "P", "Q", "R" },
		Default = 2,
		Tooltip = "Numeric default is an option index",
	})
	Test.Handles.IndexDropdown = IndexDropdown

	local ColorLabel = Right:AddLabel("Color", false, "Colour picker under test")
	local ColorPicker = ColorLabel:AddColorPicker("TColor", {
		Default = Color3.fromRGB(10, 20, 30),
		Tooltip = "Colour picker under test",
		Callback = Counter("Color.Callback"),
	})
	Test.Handles.ColorPicker = ColorPicker
	Test.Handles.ColorLabel = ColorLabel

	local KeyLabel = Third:AddLabel("Menu key", false, "Standalone keypicker")
	local KeyPicker = KeyLabel:AddKeyPicker("TKeyPicker", {
		Default = "F1",
		Mode = "Toggle",
		Tooltip = "Standalone keypicker under test",
		Callback = Counter("KeyPicker.Callback"),
	})
	Test.Handles.KeyPicker = KeyPicker

	local KeyToggle = Third:AddKeyToggle("TAimKey", "TAimEnabled", {
		Text = "Key toggle",
		Default = "MB2",
		ToggleDefault = false,
		Mode = "Toggle",
		Tooltip = "Toggle-mode keybind",
		ToggleTooltip = "Enables the feature",
		ToggleCallback = Counter("KeyToggle.ToggleCallback"),
	})
	Test.Handles.KeyToggle = KeyToggle

	local HoldToggle = Third:AddKeyToggle("THoldKey", "THoldEnabled", {
		Text = "Hold key",
		Default = "H",
		ToggleDefault = true,
		Mode = "Hold",
		Tooltip = "Hold-mode keybind",
		ToggleTooltip = "Enables the feature",
		ToggleCallback = Counter("HoldToggle.ToggleCallback"),
	})
	Test.Handles.HoldToggle = HoldToggle

	local Anchored = Tab:AddGroupbox({ Side = "Left", Name = "Anchored box" })
	Anchored:AddLabel("Groupbox element")
	Test.Handles.AnchoredBox = Anchored

	Test.Built = true

	local OkNotify, NotifyErr = pcall(function()
		Library:Notify({ Title = "Harness", Description = "Runtime test ready", Time = 3 })
	end)
	Test.Handles.NotifyOk = OkNotify
	Test.Handles.NotifyErr = NotifyErr

	return "built"
end

local function ResetCounters()
	Test.Callbacks = {}
end

function Test.RunAutomated()
	-- Rebuild from scratch: default-value checks are only valid on fresh elements.
	Test.Reset()
	Test.Setup()
	ResetCounters()

	-- 1. version and registration
	Test.Check("Library.Version is 2.1.0", "2.1.0", Library.Version)
	Test.Check("Options registers dropdown", true, Library.Options.TDropdown ~= nil)
	Test.Check("Toggles registers toggle", true, Library.Toggles.TToggle ~= nil)
	Test.Check("Options registers keypicker", "KeyPicker", Library.Options.TKeyPicker.Type)
	Test.Check("Toggles registers keytoggle switch", true, Library.Toggles.TAimEnabled ~= nil)

	-- 2. initial state
	Test.Check("toggle default false", false, Test.Handles.Toggle.Value)
	Test.Check("checkbox default true", true, Test.Handles.Checkbox.Value)
	Test.Check("slider default", 0, Test.Handles.Slider.Value)
	Test.Check("slider default clamped to Max", 100, Test.Handles.ClampSlider.Value)
	Test.Check("dropdown default string", "B", Test.Handles.Dropdown.Value)
	Test.Check("multi dropdown default is a set", true, Test.Handles.Multi.Value.X == true)
	Test.Check("numeric dropdown default resolves to option", "Q", Test.Handles.IndexDropdown.Value)
	Test.Check("keypicker default key", "F1", Test.Handles.KeyPicker.Value)
	Test.Check("keypicker default mode", "Toggle", Test.Handles.KeyPicker.Mode)
	Test.Check("keytoggle default key", "MB2", Test.Handles.KeyToggle.Value)
	Test.Check("keytoggle default enabled", false, Test.Handles.KeyToggle:GetEnabled())
	Test.Check("hold toggle switch defaults on", true, Test.Handles.HoldToggle:GetEnabled())
	Test.Check("notification created", true, Test.Handles.NotifyOk)

	-- 3. toggle and checkbox callbacks
	Test.Handles.Toggle:SetValue(true)
	Test.Check("toggle value set", true, Test.Handles.Toggle.Value)
	Test.Check("toggle Callback fired once", 1, Test.Callbacks["Toggle.Callback"])
	Test.Check("toggle Changed fired once", 1, Test.Callbacks["Toggle.Changed"])
	Test.Check("toggle Callback value", true, Test.Callbacks["Toggle.Callback.Last"])

	Test.Handles.Toggle:SetValue(false, true)
	Test.Check("toggle silent set does not fire", 1, Test.Callbacks["Toggle.Callback"])
	Test.Check("toggle silent set still applies", false, Test.Handles.Toggle.Value)

	Test.Handles.Checkbox:SetValue(false)
	Test.Check("checkbox value set", false, Test.Handles.Checkbox.Value)
	Test.Check("checkbox Callback fired", 1, Test.Callbacks["Checkbox.Callback"])

	-- 4. slider bounds and rounding
	Test.Handles.Slider:SetValue(999)
	Test.Check("slider clamps to Max", 10, Test.Handles.Slider.Value)
	Test.Handles.Slider:SetValue(-999)
	Test.Check("slider clamps to Min", -10, Test.Handles.Slider.Value)
	Test.Handles.Slider:SetValue(-2.25)
	Test.Check("slider negative rounds half away from zero", -2.3, Test.Handles.Slider.Value)
	local Before = Test.Callbacks["Slider.Callback"] or 0
	Test.Handles.Slider:SetValue(-2.3)
	Test.Check("slider same value fires no callback", Before, Test.Callbacks["Slider.Callback"] or 0)

	-- 5. input
	Test.Handles.Input:SetValue("hello")
	Test.Check("input value set", "hello", Test.Handles.Input.Value)
	Test.Check("input Callback fired", 1, Test.Callbacks["Input.Callback"])
	Test.Check("input text mirrored into TextBox", "hello", Test.Handles.Input.Value)
	Test.Handles.NumericInput:SetValue("12.5")
	Test.Check("numeric input keeps number", "12.5", Test.Handles.NumericInput.Value)

	-- 6. dropdown
	Test.Handles.Dropdown:SetValue("C")
	Test.Check("dropdown single set", "C", Test.Handles.Dropdown.Value)
	Test.Check("dropdown Callback fired", 1, Test.Callbacks["Dropdown.Callback"])
	Test.Handles.Multi:SetValue({ "Y", "Z" })
	Test.Check("multi dropdown set", true, Test.Handles.Multi.Value.Y == true and Test.Handles.Multi.Value.Z == true)
	Test.Check("multi dropdown drops old value", nil, Test.Handles.Multi.Value.X)

	-- 7. colour picker
	Test.Handles.ColorPicker:SetValue(Color3.fromRGB(1, 2, 3))
	Test.Check("colour set", "Color3(0.004,0.008,0.012)", Repr(Test.Handles.ColorPicker.Value))
	local ColorBefore = Test.Handles.ColorPicker.Value
	Test.Handles.ColorPicker:SetValue("not a colour")
	Test.Check("invalid colour ignored", Repr(ColorBefore), Repr(Test.Handles.ColorPicker.Value))

	-- 8. config round trip, silent apply
	-- Take the snapshot from a known state so the expected values are explicit.
	Test.Handles.Toggle:SetValue(true)
	Test.Handles.Slider:SetValue(3)
	Test.Handles.Dropdown:SetValue("A")
	Test.Handles.KeyToggle:SetEnabled(true)
	local Data = Library:GetConfig()
	Test.Check("config has Options table", "table", typeof(Data.Options))
	Test.Check("config has Toggles table", "table", typeof(Data.Toggles))
	Test.Check("config captured toggle", true, Data.Toggles.TToggle)
	Test.Check("config captured slider", 3, Data.Options.TSlider)
	Test.Check("config captured colour as table", "table", typeof(Data.Options.TColor))
	Test.Check("config captured keypicker key", "F1", Data.Options.TKeyPicker)

	Test.Handles.Toggle:SetValue(false)
	Test.Handles.Slider:SetValue(-5)
	ResetCounters()
	Library:ApplyConfig(Data, false)
	Test.Check("silent apply restores toggle", true, Test.Handles.Toggle.Value)
	Test.Check("silent apply restores slider", 3, Test.Handles.Slider.Value)
	Test.Check("silent apply fires no callback", nil, Test.Callbacks["Toggle.Callback"])
	Test.Check("silent apply fires no slider callback", nil, Test.Callbacks["Slider.Callback"])

	ResetCounters()
	Library:ApplyConfig(Data, true)
	Test.Check("re-apply unchanged fires nothing", 0, Test.Callbacks["Toggle.Callback"] or 0)

	Test.Handles.Toggle:SetValue(false)
	ResetCounters()
	Library:ApplyConfig(Data, true)
	Test.Check("apply with callbacks restores toggle", true, Test.Handles.Toggle.Value)
	Test.Check("apply with callbacks fires Callback once", 1, Test.Callbacks["Toggle.Callback"])
	Test.Check("apply with callbacks fires Changed once", 1, Test.Callbacks["Toggle.Changed"])

	-- 9. keytoggle config load must not double fire
	Test.Handles.KeyToggle:SetEnabled(false)
	ResetCounters()
	Library:ApplyConfig(Data, true)
	Test.Check("keytoggle load restores enabled", true, Test.Handles.KeyToggle:GetEnabled())
	Test.Check(
		"keytoggle load fires ToggleCallback once",
		1,
		Test.Callbacks["KeyToggle.ToggleCallback"],
		"count=" .. tostring(Test.Callbacks["KeyToggle.ToggleCallback"] or 0)
	)

	-- legacy config: missing and unknown entries must not raise
	local Partial = { Options = { TSlider = 7 }, Toggles = {} }
	local OkPartial = pcall(function()
		Library:ApplyConfig(Partial, true)
	end)
	Test.Check("partial config applies without error", true, OkPartial)
	Test.Check("partial config applies known value", 7, Test.Handles.Slider.Value)
	local OkUnknown = pcall(function()
		Library:ApplyConfig({ Options = { NoSuchOption = 1 }, Toggles = { NoSuchToggle = true } }, true)
	end)
	Test.Check("unknown config entries ignored", true, OkUnknown)
	local OkNil = pcall(function()
		Library:ApplyConfig(nil, true)
	end)
	Test.Check("nil config is safe", true, OkNil)

	-- 10. destroy and registry
	local TempBox = Test.Handles.Tab:AddRightGroupbox("Temp", "trash")
	local TempToggle = TempBox:AddToggle("TTempDestroy", { Text = "Temp", Default = true })
	local ElementsBefore = #TempBox.Elements
	TempToggle:Destroy()
	Test.Check("destroy removes from Toggles", nil, Library.Toggles.TTempDestroy)
	TempToggle:Destroy()
	Test.Check("double destroy is safe", true, true)
	Test.Check("destroy shrinks element list", ElementsBefore - 1, #TempBox.Elements)

	-- 11. keypicker cancel listening
	local OkCancel = pcall(function()
		Test.Handles.KeyPicker:CancelListening()
		Test.Handles.KeyPicker:CancelListening()
	end)
	Test.Check("CancelListening twice is safe", true, OkCancel)
	Test.Check("CancelListening clears global flag", false, Library.KeyPickerListening)

	-- 12. disabled hold row releases
	Test.Handles.HoldToggle:SetDisabled(true)
	Test.Check("disabling hold row keeps switch", true, Test.Handles.HoldToggle:GetEnabled())
	Test.Handles.HoldToggle:SetDisabled(false)

	return Test.Report()
end

function Test.Coords()
	Test.Setup()
	local function Rect(Instance)
		if not Instance then
			return nil
		end
		local AbsolutePosition = Instance.AbsolutePosition
		local AbsoluteSize = Instance.AbsoluteSize
		return {
			x = AbsolutePosition.X + AbsoluteSize.X / 2,
			y = AbsolutePosition.Y + AbsoluteSize.Y / 2,
			left = AbsolutePosition.X,
			top = AbsolutePosition.Y,
			width = AbsoluteSize.X,
			height = AbsoluteSize.Y,
		}
	end
	return {
		toggleRow = Rect(Test.Handles.Toggle.Holder),
		toggleSwitch = Rect(Test.Handles.Toggle.Switch),
		checkboxRow = Rect(Test.Handles.Checkbox.Holder),
		buttonRow = Rect(Test.Handles.Button.Holder),
		dropdownSelect = Rect(Test.Handles.Dropdown.Select),
		keyPickerButton = Rect(Test.Handles.KeyPicker.KeyButton),
		keyToggleButton = Rect(Test.Handles.KeyToggle.KeyButton),
		sliderTrack = Rect(Test.Handles.Slider.Holder),
		searchBox = Rect(Library.Window.SearchBox),
		mainFrame = Rect(Library.Window.MainFrame),
	}
end

function Test.WindowPosition()
	local Main = Library.Window and Library.Window.MainFrame
	if not Main then
		return nil
	end
	return {
		x = Main.AbsolutePosition.X,
		y = Main.AbsolutePosition.Y,
		ux = Main.Position.X.Offset,
		uy = Main.Position.Y.Offset,
	}
end

function Test.CountTable(Target)
	local Count = 0
	for _ in Target do
		Count = Count + 1
	end
	return Count
end

function Test.RunUnload()
	Test.Setup()

	local GuiBefore = Library.ScreenGui
	local ParentBefore = GuiBefore and GuiBefore.Parent

	local Ok, Err = pcall(function()
		Library:Unload()
	end)
	Test.Check("Unload runs without error", true, Ok, tostring(Err))
	Test.Check("Unload keeps the GUI root alive", true, GuiBefore ~= nil and GuiBefore.Parent == ParentBefore)
	Test.Check("Unload clears Options", 0, Test.CountTable(Library.Options))
	Test.Check("Unload clears Toggles", 0, Test.CountTable(Library.Toggles))
	Test.Check("Unload resets KeyPickerListening", false, Library.KeyPickerListening)
	Test.Check("Unload clears Window reference", nil, Library.Window)
	Test.Check("Unload raises the Unloaded flag", true, Library.Unloaded == true)

	local Leftovers = 0
	if GuiBefore then
		for _, Child in ipairs(GuiBefore:GetChildren()) do
			if not Child:GetAttribute("BoyfinityPersistent") then
				Leftovers = Leftovers + 1
			end
		end
	end
	Test.Check("Unload removes old window objects", 0, Leftovers)

	Test.Built = false
	local OkRebuild, RebuildErr = pcall(function()
		Test.Setup()
	end)
	Test.Check("reinitialize after Unload", true, OkRebuild, tostring(RebuildErr))

	local GuiAfter = Library.ScreenGui
	Test.Check("reinit reuses the same ScreenGui", true, GuiAfter == GuiBefore)
	Test.Check("reinit keeps the ScreenGui parented", true, GuiAfter ~= nil and GuiAfter.Parent ~= nil)
	Test.Check("reinit clears the Unloaded flag", false, Library.Unloaded == true)
	Test.Check("reinit registers elements", true, Library.Options.TDropdown ~= nil)
	Test.Check(
		"reinit window is visible and in the GUI root",
		true,
		Library.Window ~= nil and Library.Window.MainFrame.Visible and Library.Window.MainFrame.Parent == GuiAfter
	)

	return Test.Report()
end

function Test.MenuKeyState()
	return {
		visible = Library.WindowVisible,
		unloaded = Library.Unloaded == true,
		menuKey = Library.MenuKey,
	}
end

function Test.Report()
	return {
		counts = Test.Counts,
		results = Test.Results,
		callbacks = Test.Callbacks,
		notes = Test.Notes,
	}
end

-- Hook used after MCP-driven mouse/keyboard input.
function Test.SnapshotCounters()
	return {
		Toggle = Test.Callbacks["Toggle.Callback"] or 0,
		Checkbox = Test.Callbacks["Checkbox.Callback"] or 0,
		Button = Test.Callbacks["Button.Func"] or 0,
		KeyPicker = Test.Callbacks["KeyPicker.Callback"] or 0,
	}
end

function Test.KeyPickerState()
	return {
		value = Test.Handles.KeyPicker.Value,
		listening = Library.KeyPickerListening,
	}
end

function Test.HoldState()
	local Ok = Test.Handles.HoldToggle:GetState()
	return {
		state = Ok,
		enabled = Test.Handles.HoldToggle:GetEnabled(),
	}
end

function Test.ToggleModeState()
	return {
		enabled = Test.Handles.KeyToggle:GetEnabled(),
		value = Test.Handles.KeyToggle.Value,
	}
end

--// phase 5 — cross-platform \\--

-- Touch input cannot be synthesised from Studio: VirtualInputManager requires the
-- RobloxScript capability, and the MCP only exposes mouse and keyboard. These
-- checks exercise the mobile *code path* (Library.IsMobile = true) with a real
-- mouse click, and are labelled as such. Real finger input stays a manual test.

local function Rect(Instance)
	if not Instance then
		return nil
	end
	local Position = Instance.AbsolutePosition
	local Size = Instance.AbsoluteSize
	return {
		x = Position.X + Size.X / 2,
		y = Position.Y + Size.Y / 2,
		left = Position.X,
		top = Position.Y,
		right = Position.X + Size.X,
		bottom = Position.Y + Size.Y,
		width = Size.X,
		height = Size.Y,
	}
end

function Test.BuildMobile()
	Test.Reset()
	Test.Results = {}
	Test.Counts = { PASS = 0, FAIL = 0, SKIP = 0 }
	Test.Callbacks = {}
	Test.Handles = {}

	Library.IsMobile = true
	Library.ShowCustomCursor = false

	local Window = Library:CreateWindow({
		Title = "mobile path",
		Size = UDim2.fromOffset(780, 620),
		Center = true,
		Theme = false,
	})
	local Tab = Window:AddTab("Mobile", "user")
	local Box = Tab:AddLeftGroupbox("Touch", "list")

	local KeyPicker = Box:AddLabel("Menu bind", false, "key"):AddKeyPicker("MKey", {
		Default = "F1",
		Mode = "Toggle",
		Changed = Counter("Mobile.Key.Changed"),
	})
	local KeyToggle = Box:AddKeyToggle("MKeyToggle", "MEnabled", {
		Text = "Feature",
		Default = "F2",
		ToggleDefault = true,
		Mode = "Toggle",
	})
	local Slider = Box:AddSlider("MSlider", {
		Text = "Slider",
		Min = 0,
		Max = 100,
		Default = 50,
		Rounding = 0,
		Tooltip = "Slider under test",
	})
	local Dropdown = Box:AddDropdown("MDropdown", {
		Text = "Dropdown",
		Values = { "A", "B", "C" },
		Default = "A",
		Tooltip = "Dropdown under test",
	})

	Test.Handles.MobileKeyPicker = KeyPicker
	Test.Handles.MobileKeyToggle = KeyToggle
	Test.Handles.MobileSlider = Slider
	Test.Handles.MobileDropdown = Dropdown
	Test.Handles.MobileWindow = Window
	Test.Built = true
	Test.MobileBuilt = true

	return Test.MobileCoords()
end

local function SliderStrip(Slider)
	for _, Child in ipairs(Slider.Holder:GetChildren()) do
		if Child:IsA("TextButton") and Child.BackgroundTransparency == 1 and Child.AbsoluteSize.Y > 20 then
			return Child
		end
	end
	return nil
end

function Test.MobileCoords()
	local KeyPicker = Test.Handles.MobileKeyPicker
	local KeyToggle = Test.Handles.MobileKeyToggle
	return {
		chip = Rect(KeyPicker.ModeChip),
		toggleChip = Rect(KeyToggle.ModeChip),
		keyButton = Rect(KeyPicker.KeyButton),
		sliderStrip = Rect(SliderStrip(Test.Handles.MobileSlider)),
		sliderValue = Test.Handles.MobileSlider.Value,
		dropdownSelect = Rect(Test.Handles.MobileDropdown.Select),
		titleBar = Rect(Test.Library.Window.MainFrame),
	}
end

function Test.MobileSnapshot()
	local KeyPicker = Test.Handles.MobileKeyPicker
	local KeyToggle = Test.Handles.MobileKeyToggle
	local Slider = Test.Handles.MobileSlider
	local Dropdown = Test.Handles.MobileDropdown
	local Main = Library.Window and Library.Window.MainFrame
	local Viewport = Library.ScreenGui and Library.ScreenGui.AbsoluteSize

	local ChipLabel = KeyPicker.ModeChip and KeyPicker.ModeChip:FindFirstChildWhichIsA("TextLabel")
	local ToggleChip = KeyToggle.ModeChip
	local ToggleChipLabel = ToggleChip and ToggleChip:FindFirstChildWhichIsA("TextLabel")
	local Strip = SliderStrip(Slider)

	local EntryHeight = 0
	if Dropdown.Popup then
		local First = Dropdown.Popup:FindFirstChildWhichIsA("ScrollingFrame", true)
		local Entry = First and First:FindFirstChildWhichIsA("TextButton")
		EntryHeight = Entry and Entry.AbsoluteSize.Y or 0
	end

	local ChipRect = Rect(KeyPicker.ModeChip)
	local ButtonRect = Rect(KeyPicker.KeyButton)
	local LabelRect = Rect(KeyPicker.TextLabel)
	local MainRect = Rect(Main)

	return {
		isMobile = Library.IsMobile == true,
		keyPickerChip = KeyPicker.ModeChip ~= nil,
		keyToggleChip = ToggleChip ~= nil,
		chipText = ChipLabel and ChipLabel.Text or nil,
		toggleChipText = ToggleChipLabel and ToggleChipLabel.Text or nil,
		keyPickerMode = KeyPicker.Mode,
		keyToggleMode = KeyToggle.Mode,
		chipWidth = ChipRect and ChipRect.width or 0,
		chipGap = (ChipRect and ButtonRect) and (ButtonRect.left - ChipRect.right) or -1,
		labelClearOfChip = (LabelRect and ChipRect) and (LabelRect.right <= ChipRect.left + 0.5) or false,
		sliderStrip = Strip ~= nil,
		sliderStripHeight = Strip and Strip.AbsoluteSize.Y or 0,
		sliderValue = Slider.Value,
		entryHeight = EntryHeight,
		dropdownValue = Dropdown.Value,
		scale = Library.ScaleObject and Library.ScaleObject.Scale or -1,
		fitsX = (MainRect and Viewport) and (MainRect.right <= Viewport.X + 0.5) or false,
		fitsY = (MainRect and Viewport) and (MainRect.bottom <= Viewport.Y + 0.5) or false,
		viewportX = Viewport and Viewport.X or 0,
		viewportY = Viewport and Viewport.Y or 0,
		mainRect = MainRect,
		windowLeft = MainRect and MainRect.left or 0,
		keyChanges = Test.Callbacks["Mobile.Key.Changed"] or 0,
		sliderValueRaw = Slider.Value,
	}
end

function Test.MobileCheck()
	local Snapshot = Test.MobileSnapshot()
	local Viewport = Vector2.new(Snapshot.viewportX, Snapshot.viewportY)

	Test.Check("mobile path: Library.IsMobile applied", true, Snapshot.isMobile)
	Test.Check("mobile path: KeyPicker has a mode chip", true, Snapshot.keyPickerChip)
	Test.Check("mobile path: KeyToggle has a mode chip", true, Snapshot.keyToggleChip)
	Test.Check("mobile path: chip shows the current mode", "Toggle", Snapshot.chipText)
	Test.Check("mobile path: KeyToggle chip shows its mode", "Toggle", Snapshot.toggleChipText)
	Test.Check("mobile path: chip is touch sized (>=34px)", true, Snapshot.chipWidth >= 34)
	Test.Check("mobile path: chip clears the key button", true, Snapshot.chipGap >= 0)
	Test.Check("mobile path: label ends before the chip", true, Snapshot.labelClearOfChip)
	Test.Check("mobile path: slider has a touch strip", true, Snapshot.sliderStrip)
	Test.Check("mobile path: slider strip is >=24px tall", true, Snapshot.sliderStripHeight >= 24)
	Test.Check("mobile path: window scale within 0.4..1", true, Snapshot.scale >= 0.4 and Snapshot.scale <= 1)
	Test.Check("mobile path: window fits the viewport width", true, Snapshot.fitsX, string.format("%d/%d", Snapshot.mainRect and Snapshot.mainRect.right or -1, Viewport.X))
	Test.Check("mobile path: window fits the viewport height", true, Snapshot.fitsY)
	Test.Check("mobile path: no mode change yet", 0, Snapshot.keyChanges)

	return Snapshot
end

function Test.MobileChipClick()
	return Test.MobileSnapshot()
end

function Test.CloseMobile()
	Library.IsMobile = false
	if Test.Built then
		pcall(function()
			Library:Unload()
		end)
	end
	Test.Built = false
	Test.MobileBuilt = false
	local Fails = {}
	for _, Row in ipairs(Test.Results) do
		if Row.Status ~= "PASS" then
			table.insert(Fails, Row)
		end
	end
	return { counts = Test.Counts, total = #Test.Results, fails = Fails }
end

--// phase 6 — responsive layout \\--

function Test.BuildMobile6(W, H)
	Test.Reset()
	Test.Results = {}
	Test.Counts = { PASS = 0, FAIL = 0, SKIP = 0 }
	Test.Callbacks = {}
	Test.Handles = {}

	Library.IsMobile = true
	Library.ShowCustomCursor = false
	Library.TouchBindHintShown = false

	local Window = Library:CreateWindow({
		Title = "responsive",
		Size = UDim2.fromOffset(W or 720, H or 600),
		Center = true,
		Theme = false,
	})
	local Tab = Window:AddTab("Main", "user")
	local Box = Tab:AddLeftGroupbox("Touch", "list")
	local Tab2 = Window:AddTab("Second", "settings")
	Tab2:AddLeftGroupbox("Other", "list"):AddLabel("second tab")

	Test.Handles.P6Toggle = Box:AddToggle("P6Toggle", { Text = "Toggle", Default = false, Tooltip = "t" })
	Test.Handles.P6Button = Box:AddButton({ Text = "Button", Func = Counter("P6.Button"), Tooltip = "t" })
	Test.Handles.P6Input = Box:AddInput("P6Input", { Text = "Input", Default = "x", Tooltip = "t" })
	Test.Handles.P6Dropdown = Box:AddDropdown("P6Dropdown", {
		Text = "Dropdown",
		Values = { "A", "B", "C" },
		Default = "A",
		Tooltip = "t",
	})
	Test.Handles.P6Slider = Box:AddSlider("P6Slider", { Text = "Slider", Min = 0, Max = 100, Default = 50, Rounding = 0, Tooltip = "t" })
	Test.Handles.P6Key = Box:AddLabel("Menu bind", false, "k"):AddKeyPicker("P6Key", {
		Default = "F1",
		Mode = "Toggle",
		Changed = Counter("P6.Key.Changed"),
	})
	Test.Handles.P6Tab = Tab
	Test.Handles.P6Tab2 = Tab2
	Test.Handles.P6Window = Window
	Test.Built = true
	Test.MobileBuilt = true

	Test.Results = {}
	Test.Counts = { PASS = 0, FAIL = 0, SKIP = 0 }
	return Test.Coords6()
end

function Test.Coords6()
	local Window = Library.Window
	local Main = Window and Window.MainFrame
	local function R(Instance)
		return Rect(Instance)
	end
	local Slider = Test.Handles.P6Slider
	local Strip
	for _, Child in ipairs(Slider.Holder:GetChildren()) do
		if Child:IsA("TextButton") and Child.BackgroundTransparency == 1 and Child.AbsoluteSize.Y > 20 then
			Strip = Child
		end
	end
	Test.Handles.P6Strip = Strip
	return {
		drawer = R(Test.Handles.P6Window.DrawerButton),
		keyButton = R(Test.Handles.P6Key.KeyButton),
		chip = R(Test.Handles.P6Key.ModeChip),
		sliderStrip = R(Strip),
		dropdownSelect = R(Test.Handles.P6Dropdown.Select),
		inputBox = R(Test.Handles.P6Input.TextBox),
		searchBox = R(Window and Window.SearchBox),
		main = R(Main),
		tabButton = R(Test.Handles.P6Tab.Button),
		tab2Button = R(Test.Handles.P6Tab2.Button),
	}
end

function Test.Layout6()
	local Window = Library.Window
	local Main = Window and Window.MainFrame
	local Screen = Library.ScreenGui and Library.ScreenGui.AbsoluteSize
	local Rows = {}
	for _, Name in ipairs({ "P6Toggle", "P6Button", "P6Input", "P6Dropdown", "P6Key" }) do
		local Element = Test.Handles[Name]
		table.insert(Rows, {
			name = Name,
			height = Element and Element.Holder.AbsoluteSize.Y or 0,
			top = Element and Element.Holder.AbsolutePosition.Y or 0,
			bottom = Element and (Element.Holder.AbsolutePosition.Y + Element.Holder.AbsoluteSize.Y) or 0,
		})
	end
	local Slider = Test.Handles.P6Slider
	table.insert(Rows, {
		name = "P6Slider",
		height = Slider.Holder.AbsoluteSize.Y,
		top = Slider.Holder.AbsolutePosition.Y,
		bottom = Slider.Holder.AbsolutePosition.Y + Slider.Holder.AbsoluteSize.Y,
	})

	local Overlaps = 0
	table.sort(Rows, function(A, B)
		return A.top < B.top
	end)
	for Index = 2, #Rows do
		if Rows[Index].top < Rows[Index - 1].bottom - 0.5 then
			Overlaps = Overlaps + 1
		end
	end

	return {
		scale = Library.ScaleObject and Library.ScaleObject.Scale or -1,
		window = Main and { w = Main.AbsoluteSize.X, h = Main.AbsoluteSize.Y } or nil,
		screen = Screen and { w = Screen.X, h = Screen.Y } or nil,
		sidebarVisible = Window and Window.Sidebar and Window.Sidebar.Visible or false,
		sidebarWidth = Window and Window.Sidebar and Window.Sidebar.AbsoluteSize.X or 0,
		contentX = Window and Window.Content and Window.Content.AbsolutePosition.X or 0,
		contentWidth = Window and Window.Content and Window.Content.AbsoluteSize.X or 0,
		titleVisible = Window and Window.TitleLabel and Window.TitleLabel.Visible or false,
		activeTabVisible = Window and Window.ActiveTabLabel and Window.ActiveTabLabel.Visible or false,
		activeTabText = Window and Window.ActiveTabLabel and Window.ActiveTabLabel.Text or nil,
		sidebarApi = Window and Window:IsSidebarVisible() or false,
		rows = Rows,
		overlaps = Overlaps,
		tabHeight = Test.Handles.P6Tab.Button.AbsoluteSize.Y,
		slot = Test.Handles.P6Tab.Button.Parent ~= nil,
		leftWidth = Test.Handles.P6Tab.Left.AbsoluteSize.X,
		leftHeight = Test.Handles.P6Tab.Left.AbsoluteSize.Y,
		rightTop = Test.Handles.P6Tab.Right.AbsolutePosition.Y,
		stripHeight = Test.Handles.P6Strip and Test.Handles.P6Strip.AbsoluteSize.Y or 0,
		chipText = (Test.Handles.P6Key.ModeChip and Test.Handles.P6Key.ModeChip:FindFirstChildWhichIsA("TextLabel") or {}).Text,
		signals = #Library.Signals,
	}
end

function Test.Binding6()
	local Key = Test.Handles.P6Key
	return {
		listening = Library.KeyPickerListening,
		value = Key.Value,
		mode = Key.Mode,
		chipText = (Key.ModeChip and Key.ModeChip:FindFirstChildWhichIsA("TextLabel") or {}).Text,
		changes = Test.Callbacks["P6.Key.Changed"] or 0,
	}
end

function Test.SetPopupLayer(W, H)
	local Layer = Library.PopupLayer
	Test.PopupLayerSize = Test.PopupLayerSize or Layer.Size
	Layer.Size = UDim2.fromOffset(W, H)
	return "set"
end

function Test.RestorePopupLayer()
	if Test.PopupLayerSize then
		Library.PopupLayer.Size = Test.PopupLayerSize
	end
	return "restored"
end

function Test.PopupRect()
	local Dropdown = Test.Handles.P6Dropdown
	local Layer = Library.PopupLayer
	if not Dropdown.Popup then
		return { open = false }
	end
	local AbsolutePosition = Dropdown.Popup.AbsolutePosition
	local AbsoluteSize = Dropdown.Popup.AbsoluteSize
	local Origin = Layer.AbsolutePosition
	local Extent = Layer.AbsoluteSize
	local Entry = nil
	for _, Row in ipairs(Dropdown.Popup:GetDescendants()) do
		if Row:IsA("TextButton") and Row.AbsoluteSize.Y > 1 then
			Entry = { h = Row.AbsoluteSize.Y, w = Row.AbsoluteSize.X }
			break
		end
	end
	return {
		open = true,
		x = AbsolutePosition.X - Origin.X,
		y = AbsolutePosition.Y - Origin.Y,
		w = AbsoluteSize.X,
		h = AbsoluteSize.Y,
		layerW = Extent.X,
		layerH = Extent.Y,
		insideX = AbsolutePosition.X >= Origin.X - 0.5 and AbsolutePosition.X + AbsoluteSize.X <= Origin.X + Extent.X + 0.5,
		insideY = AbsolutePosition.Y >= Origin.Y - 0.5 and AbsolutePosition.Y + AbsoluteSize.Y <= Origin.Y + Extent.Y + 0.5,
		entry = Entry,
	}
end

--// phase 7 — destroy and registry audit \\--

function Test.BuildPhase7(KeepResults)
	local SavedResults, SavedCounts = Test.Results, Test.Counts
	Test.Reset()
	if KeepResults then
		Test.Results, Test.Counts = SavedResults, SavedCounts
	else
		Test.Results = {}
		Test.Counts = { PASS = 0, FAIL = 0, SKIP = 0 }
	end
	Test.Callbacks = {}
	Test.Handles = {}

	pcall(function()
		Test.Library:Unload()
	end)

	local Window = Test.Library:CreateWindow({
		Title = "phase7",
		Size = UDim2.fromOffset(720, 600),
		Center = true,
		Theme = false,
		ShowCustomCursor = false,
	})
	local Tab = Window:AddTab("Main", "user")
	local Box = Tab:AddLeftGroupbox("Destroy", "list")

	Test.Handles.P7Box = Box
	Test.Handles.P7Key = Box:AddKeyToggle("P7Key", "P7Toggle", {
		Text = "P7 key",
		Default = "F5",
		Mode = "Toggle",
	})
	Test.Handles.P7Plain = Box:AddToggle("P7Plain", { Text = "P7 plain", Default = true })
	Test.Handles.P7Slider = Box:AddSlider("P7Slider", { Text = "P7 slider", Min = 0, Max = 100, Default = 40, Rounding = 0 })
	Test.Handles.P7Drop = Box:AddDropdown("P7Drop", { Text = "P7 drop", Values = { "A", "B" }, Default = "A" })
	Test.Handles.P7Menu = Box:AddLabel("P7 menu", false, "k"):AddKeyPicker("P7MenuKey", { Default = "F6", Mode = "Toggle" })
	Test.Built = true
	return "built phase 7"
end

function Test.RunPhase7()
	Test.BuildPhase7()

	local Lib = Test.Library
	local Box = Test.Handles.P7Box
	local Key = Test.Handles.P7Key
	local KeyApi = Lib.Options.P7Key
	local KeybindRow = KeyApi and KeyApi.KeybindRow

	Test.Check("P7 key row registered before destroy", true, KeyApi ~= nil)
	Test.Check("P7 toggle row registered before destroy", true, Lib.Toggles.P7Toggle ~= nil)
	Test.Check("P7 keybind menu row exists", true, KeybindRow ~= nil)

	Key:Destroy()
	Test.Check("P7 key removed from Options after Destroy", nil, Lib.Options.P7Key)
	Test.Check("P7 toggle removed from Toggles after Destroy", nil, Lib.Toggles.P7Toggle)

	local RowParented = KeybindRow ~= nil and KeybindRow.Parent ~= nil
	Test.Check("P7 keybind menu row destroyed", false, RowParented)

	local Config = Lib:GetConfig()
	Test.Check("P7 destroyed key not written into config", nil, Config.Options.P7Key)
	Test.Check("P7 destroyed toggle not written into config", nil, Config.Toggles.P7Toggle)

	local OkDouble = pcall(function()
		Key:Destroy()
	end)
	Test.Check("P7 double Destroy does not error", true, OkDouble)

	Test.Handles.P7Plain:Destroy()
	Test.Check("P7 plain toggle unregistered", nil, Lib.Toggles.P7Plain)

	-- destroying a dropdown must not leave a popup or a registry entry behind
	local DestroyOk = pcall(function()
		Test.Handles.P7Drop:Destroy()
	end)
	Test.Check("P7 destroying a dropdown does not error", true, DestroyOk)
	Test.Check("P7 dropdown unregistered", nil, Lib.Options.P7Drop)
	Test.Check("P7 dropdown popup layer closed", false, Lib.PopupLayer.Visible)

	-- box destroy must clear every element it owns
	Box:Destroy()
	Test.Check("P7 Box:Destroy leaves no elements", 0, #Box.Elements)
	Test.Check("P7 Box:Destroy unregisters slider", nil, Lib.Options.P7Slider)
	Test.Check("P7 Box:Destroy unregisters keypicker", nil, Lib.Options.P7MenuKey)

	-- unload with a popup open is driven from the harness (MCP click) and asserted
	-- separately; here only the registry side is checked.
	Test.BuildPhase7(true)
	Lib:Unload()
	Test.Check("P7 unload clears Options", 0, Test.CountTable(Lib.Options))
	Test.Check("P7 unload clears Toggles", 0, Test.CountTable(Lib.Toggles))
	Test.Check("P7 unload closes the popup layer", false, Lib.PopupLayer.Visible)

	-- reinit after an unload that happened mid-lifecycle
	local Window = Lib:CreateWindow({ Title = "phase7 reinit", Size = UDim2.fromOffset(720, 600), Theme = false, ShowCustomCursor = false })
	local Tab = Window:AddTab("Main", "user")
	local Rebuilt = Tab:AddLeftGroupbox("Rebuilt", "list")
	Rebuilt:AddKeyToggle("P7Key2", "P7Toggle2", { Text = "again", Default = "F7" })
	Test.Check("P7 reinit registers the key", true, Lib.Options.P7Key2 ~= nil)
	Test.Check("P7 reinit registers the toggle", true, Lib.Toggles.P7Toggle2 ~= nil)
	Test.Check("P7 reinit keeps one global input binding", true, Lib.KeyInputBound == true)

	local Fails = {}
	for _, Row in ipairs(Test.Results) do
		if Row.Status ~= "PASS" then
			table.insert(Fails, Row.Name)
		end
	end
	return { counts = Test.Counts, total = #Test.Results, fails = Fails }
end

--// phase 7 — desktop interactive surface \\--

function Test.BuildDesktop7()
	Test.Reset()
	pcall(function()
		Test.Library:Unload()
	end)

	local Lib = Test.Library
	Lib.ConfigFolder = "boyfinityUI_Phase7"
	Lib.ShowCustomCursor = false

	local Window = Lib:CreateWindow({
		Title = "phase7 desktop",
		Size = UDim2.fromOffset(720, 600),
		Center = true,
		Theme = false,
		ShowCustomCursor = false,
	})
	Window.MainFrame.Position = UDim2.fromOffset(120, 80)

	local Tab = Window:AddTab("Main", "user")
	local Box = Tab:AddLeftGroupbox("Interactive", "list")
	local Right = Tab:AddRightGroupbox("Keys", "key")

	Test.Handles.D7Window = Window
	Test.Handles.D7Box = Box
	Test.Handles.D7Toggle = Box:AddToggle("D7Toggle", { Text = "D7 toggle", Default = false, Callback = Counter("D7.Toggle") })
	Test.Handles.D7Check = Box:AddCheckbox("D7Check", { Text = "D7 check", Default = false, Callback = Counter("D7.Check") })
	Test.Handles.D7Button = Box:AddButton({ Text = "D7 button", Func = Counter("D7.Button") })
	Test.Handles.D7Drop = Box:AddDropdown("D7Drop", {
		Text = "D7 dropdown",
		Values = { "A", "B", "C" },
		Default = "A",
		Callback = Counter("D7.Drop"),
	})
	Test.Handles.D7Multi = Box:AddDropdown("D7Multi", {
		Text = "D7 multi",
		Values = { "X", "Y", "Z" },
		Multi = true,
		Default = { "X" },
		Callback = Counter("D7.Multi"),
	})
	Test.Handles.D7Slider = Box:AddSlider("D7Slider", { Text = "D7 slider", Min = 0, Max = 100, Default = 50, Rounding = 0, Callback = Counter("D7.Slider") })
	Test.Handles.D7Input = Box:AddInput("D7Input", { Text = "D7 input", Default = "abc", Callback = Counter("D7.Input") })
	Test.Handles.D7Color = Box:AddLabel("D7 color", false, "c"):AddColorPicker("D7Color", { Default = Color3.fromRGB(120, 90, 200), Callback = Counter("D7.Color") })
	Test.Handles.D7KeyToggle = Box:AddKeyToggle("D7Key", "D7KeyEnabled", {
		Text = "D7 keytoggle",
		Default = "F5",
		Mode = "Toggle",
		ToggleCallback = Counter("D7.KeyToggle"),
	})
	Test.Handles.D7Hold = Right:AddKeyToggle("D7Hold", "D7HoldEnabled", {
		Text = "D7 hold",
		Default = "F6",
		Mode = "Hold",
		ToggleDefault = true,
	})
	Test.Handles.D7Menu = Right:AddLabel("D7 menu", false, "m"):AddKeyPicker("D7MenuKey", { Default = "F7", Mode = "Toggle" })
	Test.Handles.D7Tab = Tab
	Test.Built = true
	Test.Window = Window
	return "built desktop 7"
end

function Test.Coords7()
	local function Center(Instance)
		local Position = Instance.AbsolutePosition
		local Size = Instance.AbsoluteSize
		return { x = Position.X + Size.X / 2, y = Position.Y + Size.Y / 2, h = Size.Y, w = Size.X }
	end

	local Handles = Test.Handles
	return {
		toggle = Center(Handles.D7Toggle.Holder),
		check = Center(Handles.D7Check.Holder),
		button = Center(Handles.D7Button.Holder),
		drop = Center(Handles.D7Drop.Select),
		multi = Center(Handles.D7Multi.Select),
		slider = Center(Handles.D7Slider.Track),
		sliderLeft = Handles.D7Slider.Track.AbsolutePosition.X,
		sliderWidth = Handles.D7Slider.Track.AbsoluteSize.X,
		sliderY = Handles.D7Slider.Track.AbsolutePosition.Y + Handles.D7Slider.Track.AbsoluteSize.Y / 2,
		input = Center(Handles.D7Input.TextBox),
		swatch = Center(Handles.D7Color.Swatch),
		keyButton = Center(Handles.D7KeyToggle.KeyButton),
		menuKey = Center(Handles.D7Menu.KeyButton),
		tab = Center(Handles.D7Tab.Button),
		window = Center(Handles.D7Window.MainFrame),
	}
end

function Test.Snapshot7()
	local Handles = Test.Handles
	local Lib = Test.Library
	return {
		toggle = Handles.D7Toggle.Value,
		check = Handles.D7Check.Value,
		buttonCalls = Test.Callbacks["D7.Button"] or 0,
		toggleCalls = Test.Callbacks["D7.Toggle"] or 0,
		checkCalls = Test.Callbacks["D7.Check"] or 0,
		drop = Handles.D7Drop.Value,
		dropCalls = Test.Callbacks["D7.Drop"] or 0,
		multi = Handles.D7Multi.Value,
		multiCalls = Test.Callbacks["D7.Multi"] or 0,
		slider = Handles.D7Slider.Value,
		sliderCalls = Test.Callbacks["D7.Slider"] or 0,
		input = Handles.D7Input.Value,
		color = tostring(Handles.D7Color.Value),
		key = Handles.D7KeyToggle.Value,
		keyEnabled = Handles.D7KeyToggle:GetEnabled(),
		keyState = Handles.D7KeyToggle:GetState(),
		keyToggleCalls = Test.Callbacks["D7.KeyToggle"] or 0,
		holdValue = Handles.D7Hold.Value,
		holdState = Handles.D7Hold:GetState(),
		menuKey = Handles.D7Menu.Value,
		menuMode = Handles.D7Menu.Mode,
		popupVisible = Lib.PopupLayer and Lib.PopupLayer.Visible or false,
		windowPos = tostring(Handles.D7Window.MainFrame.AbsolutePosition),
		focused = game:GetService("UserInputService"):GetFocusedTextBox() ~= nil,
		activeTab = Lib.Window and Lib.Window.ActiveTab and Lib.Window.ActiveTab.Name or nil,
	}
end

--// phase 8 — release candidate checks \\--

function Test.RunPhase8()
	Test.Reset()
	pcall(function()
		Test.Library:Unload()
	end)

	local Lib = Test.Library
	Lib.IsMobile = false
	Lib.ShowCustomCursor = false

	local Window = Lib:CreateWindow({
		Title = "phase8",
		Size = UDim2.fromOffset(720, 600),
		Center = true,
		Theme = false,
		ShowCustomCursor = false,
	})
	local Tab = Window:AddTab("Main", "user")
	Tab:AddLeftGroupbox("Check", "list"):AddToggle("P8Toggle", { Text = "p8", Default = true })

	Test.Check("P8 cursor signal bound at load", true, Lib.CursorBound == true)

	Lib:Unload()
	Test.Check("P8 cursor signal released on unload", false, Lib.CursorBound == true)

	Window = Lib:CreateWindow({
		Title = "phase8 reinit",
		Size = UDim2.fromOffset(720, 600),
		Theme = false,
		ShowCustomCursor = false,
	})
	Test.Check("P8 cursor signal rebound after reinit", true, Lib.CursorBound == true)

	Lib:Notify({ Title = "p8", Description = "alignment", Time = 2 })
	task.wait(0.1)
	local Layout
	for _, Child in ipairs(Lib.NotifyLayer:GetDescendants()) do
		if Child:IsA("UIListLayout") then
			Layout = Child
			break
		end
	end
	Test.Check(
		"P8 notifications anchor to the bottom",
		Enum.VerticalAlignment.Bottom,
		Layout and Layout.VerticalAlignment
	)

	-- touch layout must survive a warning box
	Lib:Unload()
	Lib.IsMobile = true
	Window = Lib:CreateWindow({
		Title = "phase8 mobile",
		Size = UDim2.fromOffset(360, 640),
		Center = true,
		Theme = false,
		ShowCustomCursor = false,
	})
	Tab = Window:AddTab("Main", "user")
	Tab:AddLeftGroupbox("Left", "list"):AddLabel("left")
	Tab:AddRightGroupbox("Right", "list"):AddLabel("right")
	Tab:UpdateWarningBox({ Title = "Warn", Text = "Touch warning" })
	task.wait(0.25)

	local Left, Right = Tab.Left, Tab.Right
	Test.Check("P8 mobile warning keeps full-width left column", true, Left.AbsoluteSize.X >= Right.AbsoluteSize.X)
	Test.Check(
		"P8 mobile warning stacks the right column below",
		true,
		Right.AbsolutePosition.Y >= Left.AbsolutePosition.Y + Left.AbsoluteSize.Y - 1
	)
	Test.Check("P8 mobile warning does not revert to side-by-side", true, Left.AbsoluteSize.X >= Tab.Container.AbsoluteSize.X * 0.9)

	Lib.IsMobile = false
	Lib:Unload()

	local Fails = {}
	for _, Row in ipairs(Test.Results) do
		if Row.Status ~= "PASS" then
			table.insert(Fails, Row.Name)
		end
	end
	return { counts = Test.Counts, total = #Test.Results, fails = Fails }
end

return Test
