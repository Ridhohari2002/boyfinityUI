--[[
    boyfinityUI lifecycle stress harness (ModuleScript).
    Drives repeated CreateWindow -> elements -> popup -> notify -> Unload -> reinit
    cycles against the real library and records instance / listener counts.

    Entry points, called in this order per cycle:
      Stress.BeginCycle(index)   -- build window and elements, fire a notification
      Stress.PopupCoords()       -- screen rect of the dropdown (MCP clicks here)
      Stress.Snapshot(label)     -- metrics for the current state
      Stress.Unload()            -- unload, then snapshot
      Stress.Reinit()            -- recreate, then snapshot
      Stress.Report()            -- every row collected so far
]]

local Stress = {}

Stress.Rows = {}
Stress.Errors = {}
Stress.Cycle = 0

local function Repo()
	return game:GetService("ReplicatedStorage"):WaitForChild("BOYFINITY_TEST")
end

local Library = require(Repo():WaitForChild("Library"))
Stress.Library = Library

local function Count(Lookup)
	local Total = 0
	for _ in Lookup do
		Total = Total + 1
	end
	return Total
end

local function CountName(Parent, Name)
	local Total = 0
	if not Parent then
		return 0
	end
	for _, Child in ipairs(Parent:GetChildren()) do
		if Child.Name == Name then
			Total = Total + 1
		end
	end
	return Total
end

local function PersistentRoots(Gui)
	local Total = 0
	if not Gui then
		return 0
	end
	for _, Child in ipairs(Gui:GetChildren()) do
		if Child:GetAttribute("BoyfinityPersistent") then
			Total = Total + 1
		end
	end
	return Total
end

function Stress.Snapshot(Label)
	local Gui = Library.ScreenGui
	local PopupLayer = Library.PopupLayer
	local NotifyLayer = Library.NotifyLayer
	local CoreGui = game:GetService("CoreGui")

	local Notifications = 0
	if NotifyLayer then
		for _, Descendant in ipairs(NotifyLayer:GetDescendants()) do
			if Descendant:IsA("TextButton") then
				Notifications = Notifications + 1
			end
		end
	end

	local CursorVisible = false
	if Gui then
		for _, Child in ipairs(Gui:GetChildren()) do
			if Child:GetAttribute("BoyfinityPersistent") and Child:FindFirstChildWhichIsA("ImageLabel") then
				CursorVisible = Child.Visible
			end
		end
	end

	return {
		Label = Label,
		Cycle = Stress.Cycle,
		ScreenGuis = CountName(CoreGui, "boyfinityUI"),
		MainFrames = CountName(Gui, "Main"),
		PersistentRoots = PersistentRoots(Gui),
		PopupVisible = PopupLayer and PopupLayer.Visible or false,
		PopupFrames = PopupLayer and #PopupLayer:GetChildren() or 0,
		Notifications = Notifications,
		CursorVisible = CursorVisible,
		Descendants = Gui and #Gui:GetDescendants() or 0,
		Options = Count(Library.Options),
		Toggles = Count(Library.Toggles),
		Signals = #Library.Signals,
		Unloaded = Library.Unloaded == true,
		KeyInputBound = Library.KeyInputBound == true,
		RootSignalsBound = Library.RootSignalsBound == true,
		GuiParent = Gui and (Gui.Parent and Gui.Parent.Name or "NIL") or "NOGUI",
		Window = Library.Window ~= nil,
		WindowVisible = Library.Window ~= nil and Library.Window.MainFrame.Visible,
	}
end

function Stress.Record(Label)
	table.insert(Stress.Rows, Stress.Snapshot(Label))
end

function Stress.BeginCycle(Index)
	Stress.Cycle = Index

	local Ok, Err = pcall(function()
		local Window = Library:CreateWindow({
			Title = "stress " .. tostring(Index),
			Size = UDim2.fromOffset(700, 520),
			Center = true,
			Theme = false,
		})
		local Tab = Window:AddTab("Stress", "user")
		local Box = Tab:AddLeftGroupbox("Cycle " .. tostring(Index), "list")

		Box:AddToggle("S" .. Index .. "Toggle", { Text = "Toggle", Default = Index % 2 == 0 })
		Box:AddDropdown("S" .. Index .. "Dropdown", {
			Text = "Dropdown",
			Values = { "A", "B", "C" },
			Default = "B",
		})
		Box:AddSlider("S" .. Index .. "Slider", { Text = "Slider", Min = 0, Max = 100, Default = 50, Rounding = 0 })
		Box:AddInput("S" .. Index .. "Input", { Text = "Input", Default = "x" })
		Box:AddLabel("Key", false, "key"):AddKeyPicker("S" .. Index .. "Key", {
			Default = "F1",
			Mode = "Toggle",
		})

		Library:Notify({
			Title = "cycle " .. tostring(Index),
			Description = "stress",
			Time = 600,
		})
	end)

	if not Ok then
		table.insert(Stress.Errors, "cycle " .. tostring(Index) .. " build: " .. tostring(Err))
	end

	Stress.Record("built")
	return Stress.Snapshot("built")
end

function Stress.PopupCoords()
	local Dropdown = Library.Options["S" .. tostring(Stress.Cycle) .. "Dropdown"]
	if not Dropdown or not Dropdown.Select then
		return nil
	end
	local Position = Dropdown.Select.AbsolutePosition
	local Size = Dropdown.Select.AbsoluteSize
	return {
		x = Position.X + Size.X / 2,
		y = Position.Y + Size.Y / 2,
	}
end

function Stress.Unload()
	local Ok, Err = pcall(function()
		Library:Unload()
	end)
	if not Ok then
		table.insert(Stress.Errors, "cycle " .. tostring(Stress.Cycle) .. " unload: " .. tostring(Err))
	end
	Stress.Record("unloaded")
	return Stress.Snapshot("unloaded")
end

function Stress.Reinit()
	local Ok, Err = pcall(function()
		local Window = Library:CreateWindow({
			Title = "stress reinit " .. tostring(Stress.Cycle),
			Size = UDim2.fromOffset(620, 480),
			Center = true,
			Theme = false,
		})
		local Tab = Window:AddTab("Main", "user")
		local Box = Tab:AddLeftGroupbox("Reinit", "list")
		Box:AddToggle("R" .. Stress.Cycle .. "Toggle", { Text = "Toggle", Default = false })
		Box:AddLabel("Key", false, "key"):AddKeyPicker("R" .. Stress.Cycle .. "Key", {
			Default = "F2",
			Mode = "Toggle",
		})
		Library:Notify({ Title = "reinit " .. tostring(Stress.Cycle), Description = "alive", Time = 600 })
	end)
	if not Ok then
		table.insert(Stress.Errors, "cycle " .. tostring(Stress.Cycle) .. " reinit: " .. tostring(Err))
	end
	Stress.Record("reinit")
	return Stress.Snapshot("reinit")
end

function Stress.Report()
	return {
		rows = Stress.Rows,
		errors = Stress.Errors,
		cycles = Stress.Cycle,
	}
end

-- Used by the input stress pass.
function Stress.InputState()
	local Key = Library.Options["S" .. tostring(Stress.Cycle) .. "Key"]
	local Toggle = Library.Toggles["S" .. tostring(Stress.Cycle) .. "Toggle"]
	return {
		menuVisible = Library.WindowVisible,
		menuKey = Library.MenuKey,
		keyValue = Key and Key.Value or nil,
		keyListening = Library.KeyPickerListening,
		toggleValue = Toggle and Toggle.Value or nil,
		unloaded = Library.Unloaded == true,
	}
end

function Stress.BuildInteractionRig(Index)
	-- One window with the interactive pieces used by the input stress pass.
	local Window = Library:CreateWindow({
		Title = "input stress",
		Size = UDim2.fromOffset(760, 600),
		Center = true,
		Theme = false,
	})
	local Tab = Window:AddTab("Main", "user")
	local Box = Tab:AddLeftGroupbox("Inputs", "list")

	local Counter = { Toggle = 0, Key = 0 }
	Box:AddToggle("I" .. Index .. "Toggle", {
		Text = "Toggle",
		Default = false,
		Callback = function()
			Counter.Toggle = Counter.Toggle + 1
		end,
	})
	Box:AddLabel("Key", false, "key"):AddKeyPicker("I" .. Index .. "Key", {
		Default = "F1",
		Mode = "Toggle",
		Callback = function()
			Counter.Key = Counter.Key + 1
		end,
	})
	local KeyToggle = Box:AddKeyToggle("I" .. Index .. "Hold", "I" .. Index .. "HoldEnabled", {
		Text = "Hold",
		Default = "H",
		ToggleDefault = true,
		Mode = "Hold",
	})
	Box:AddDropdown("I" .. Index .. "Dropdown", {
		Text = "Dropdown",
		Values = { "A", "B", "C" },
		Default = "A",
	})

	return {
		window = Window,
		keyToggle = KeyToggle,
		counter = Counter,
		dropdown = Library.Options["I" .. Index .. "Dropdown"],
		key = Library.Options["I" .. Index .. "Key"],
		toggle = Library.Toggles["I" .. Index .. "Toggle"],
	}
end

return Stress
