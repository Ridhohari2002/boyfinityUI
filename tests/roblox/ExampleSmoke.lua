local RS = game:GetService("ReplicatedStorage")
local Library = require(RS:WaitForChild("BOYFINITY_TEST"):WaitForChild("Library"))
local Boyfinity = setmetatable({ Library = Library }, { __index = Library })
function Boyfinity:SetTheme() end
function Boyfinity:SetAccent() end
Boyfinity.Loaded = true
--[[
	boyfinityUI 2.1.0 — complete basic example

	Every API used here exists in Library.lua / init.lua. Nothing is pseudo-code.
	Load it from GitHub (needs loadstring) or require the modules locally and drop
	the loader block below for the module form:

		local Boyfinity = require(script.Parent.init)  -- or require a Library ModuleScript
]]


-- Per-map config and autoload. Call before building the Settings tab.
Boyfinity:SetConfigFolder("boyfinityUI/Example")

local Window = Boyfinity:CreateWindow({
	Title = "boyfinityUI example",
	Subtitle = "BasicUsage.luau",
	Footer = "v2.1.0",
	Theme = "Boyfinity",
	Size = UDim2.fromOffset(720, 600),
	Center = true,
	ShowCustomCursor = false,
})

--// tabs \\--

local Main = Window:AddTab("Main", "user")
local Settings = Window:AddTab("Settings", "settings")

local Demo = Main:AddLeftGroupbox("Controls", "list")
local State = Main:AddRightGroupbox("State", "activity")

--// a helper to echo values into the state column \\--

local function Report(Label)
	return function(Value)
		State:AddLabel(("%s = %s"):format(Label, tostring(Value)))
	end
end

--// button \\--

Demo:AddButton({
	Text = "Send a notification",
	Tooltip = "Shows a toast in the corner.",
	Func = function()
		Boyfinity:Notify({
			Title = "Hello",
			Description = "This is a notification.",
			Time = 4,
		})
	end,
})

--// toggle and checkbox \\--

Demo:AddToggle("DemoToggle", {
	Text = "Enable something",
	Default = false,
	Tooltip = "Example boolean stored in Toggles.DemoToggle.Value.",
	Callback = Report("toggle"),
})

Demo:AddCheckbox("DemoCheck", {
	Text = "Checkbox option",
	Default = true,
	Tooltip = "Second boolean form, same value shape.",
	Callback = Report("checkbox"),
})

--// slider \\--

Demo:AddSlider("DemoSlider", {
	Text = "Slider",
	Min = 0,
	Max = 100,
	Default = 50,
	Rounding = 0, -- decimal places, not a step
	Suffix = "%",
	Tooltip = "Example number stored in Options.DemoSlider.Value.",
	Callback = Report("slider"),
})

--// input \\--

Demo:AddInput("DemoInput", {
	Text = "Input",
	Default = "hello",
	Placeholder = "type here",
	Tooltip = "String value, committed on focus loss.",
	Callback = Report("input"),
})

--// dropdowns \\--

Demo:AddDropdown("DemoMode", {
	Text = "Mode",
	Values = { "Low", "Medium", "High" },
	Default = "Medium",
	Tooltip = "Single select; value is a string.",
	Callback = Report("mode"),
})

Demo:AddDropdown("DemoFlags", {
	Text = "Flags",
	Values = { "Speed", "Jump", "Fly" },
	Multi = true,
	Default = { "Speed" },
	Tooltip = "Multi select; value is a set, { Flag = true }.",
	Callback = function(Set)
		local Names = {}
		for Name, On in pairs(Set) do
			if On then
				table.insert(Names, Name)
			end
		end
		table.sort(Names)
		State:AddLabel("flags = " .. table.concat(Names, ", "))
	end,
})

--// colour picker \\--

Demo:AddLabel("Accent colour", false, "Returns a Color3."):AddColorPicker("DemoColor", {
	Default = Color3.fromRGB(139, 92, 246),
	Tooltip = "Example colour stored in Options.DemoColor.Value.",
	Callback = function(Color)
		State:AddLabel("colour = " .. tostring(Color))
	end,
})

--// feature keybind + toggle in one row \\--

local KeyRow = Demo:AddKeyToggle("DemoKey", "DemoEnabled", {
	Text = "Feature keybind",
	Default = "F",
	ToggleDefault = false,
	Mode = "Hold", -- Toggle | Hold | Always
	Tooltip = "Held key reports GetState() == true.",
	ToggleTooltip = "Master switch for the example feature.",
	ToggleCallback = Report("feature enabled"),
})

State:AddButton({
	Text = "Read keybind state",
	Func = function()
		State:AddLabel(("key %s · enabled %s · state %s"):format(
			tostring(KeyRow.Value),
			tostring(KeyRow:GetEnabled()),
			tostring(KeyRow:GetState())
		))
	end,
})

--// menu bind (system keypicker, no feature toggle) \\--

local MenuBind = Settings:AddLeftGroupbox("Menu", "menu"):AddLabel(
	"Menu key",
	false,
	"Opens and closes the window."
):AddKeyPicker("ExampleMenuKey", {
	Default = Boyfinity.Library.MenuKey,
	Mode = "Toggle",
	Tooltip = "Key used to show or hide the window.",
})

MenuBind:OnChanged(function()
	Boyfinity:SetMenuKey(MenuBind.Value)
end)

--// sidebar API \\--

Window:SetSidebarVisible(true) -- desktop starts expanded anyway
print("sidebar visible:", Window:IsSidebarVisible())

--// config \\--

local ConfigBox = Settings:AddRightGroupbox("Config", "save")

ConfigBox:AddInput("DemoConfigName", {
	Text = "Config name",
	Default = "example",
	Placeholder = "example",
	Tooltip = "File name used by save and load.",
})

ConfigBox:AddButton({
	Text = "Save",
	Tooltip = "Writes every option and toggle.",
	Func = function()
		local Ok, Err = Boyfinity:SaveConfig(Boyfinity.Options.DemoConfigName.Value)
		Boyfinity:Notify({
			Title = "Config",
			Description = Ok and "Saved." or ("Failed: " .. tostring(Err)),
		})
	end,
})

ConfigBox:AddButton({
	Text = "Load",
	Tooltip = "Applies a saved config; callbacks fire for changed values.",
	Func = function()
		local Ok, Err = Boyfinity:LoadConfig(Boyfinity.Options.DemoConfigName.Value)
		Boyfinity:Notify({
			Title = "Config",
			Description = Ok and "Loaded." or ("Failed: " .. tostring(Err)),
		})
	end,
})

--// destroy and unload \\--

State:AddButton({
	Text = "Destroy the Flags row",
	Tooltip = "Removes the element and its config entry.",
	Func = function()
		local Flags = Boyfinity.Options.DemoFlags
		if Flags then
			Flags:Destroy()
			State:AddLabel("Flags destroyed; it is no longer saved.")
		end
	end,
})

State:AddButton({
	Text = "Unload everything",
	Tooltip = "Closes the UI, disconnects signals, clears registries.",
	Func = function()
		Boyfinity:Unload()
	end,
})

--[[
	After Unload the script can build again:

		Window = Boyfinity:CreateWindow({ Title = "Back" })

	Do not reuse the previous Window object.
]]

return Boyfinity
