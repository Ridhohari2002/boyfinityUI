-- boyfinityUI type definitions
-- Matches Library.lua as shipped in this repo.

export type Color3 = Color3
export type Font = Font
export type GuiObject = GuiObject

export type Option = {
	Type: string,
	Value: any,
	Default: any,
	Disabled: boolean,
	Visible: boolean,
	Text: string,
	Tooltip: string?,
	DisabledTooltip: string?,
	SetValue: (self: Option, value: any, silent: boolean?) -> (),
	GetValue: (self: Option) -> any,
	OnChanged: (self: Option, callback: (value: any) -> ()) -> (),
	SetDisabled: (self: Option, disabled: boolean) -> (),
	SetVisible: (self: Option, visible: boolean) -> (),
	SetText: (self: Option, text: string) -> (),
	SetTooltip: (self: Option, text: string?, disabledText: string?) -> (),
	Destroy: (self: Option) -> (),
}

export type KeyPicker = Option & {
	Mode: "Always" | "Toggle" | "Hold",
	Toggled: boolean,
	Held: boolean,
	-- Touch devices only: the chip that shows and cycles Mode. nil on desktop.
	ModeChip: TextButton?,
	GetState: (self: KeyPicker) -> boolean,
	SetMode: (self: KeyPicker, mode: string) -> (),
	CancelListening: (self: KeyPicker) -> (),
}

export type KeyToggle = Option & {
	Key: KeyPicker,
	Toggle: Option,
	Enabled: boolean,
	ModeChip: TextButton?,
	GetState: (self: KeyToggle) -> boolean,
	SetMode: (self: KeyToggle, mode: string) -> (),
	SetEnabled: (self: KeyToggle, enabled: boolean, silent: boolean?) -> (),
	GetEnabled: (self: KeyToggle) -> boolean,
}

export type ColorPicker = Option & {
	Transparency: number,
	SetValueRGB: (self: ColorPicker, r: number, g: number, b: number) -> (),
}

export type Label = {
	Type: "Label",
	Holder: GuiObject,
	TextLabel: TextLabel,
	Tooltip: string?,
	AddKeyPicker: (self: Label, index: string, info: { [string]: any }) -> KeyPicker,
	AddColorPicker: (self: Label, index: string, info: { [string]: any }) -> ColorPicker,
	SetText: (self: Label, text: string) -> (),
	SetVisible: (self: Label, visible: boolean) -> (),
	SetTooltip: (self: Label, text: string?, disabledText: string?) -> (),
	Destroy: (self: Label) -> (),
}

export type Groupbox = {
	Type: "Groupbox",
	Holder: GuiObject,
	Container: GuiObject,
	Visible: boolean,
	Collapsed: boolean,
	AddLabel: (self: Groupbox, text: string | { [string]: any }, wrapped: boolean?, tooltip: string?) -> Label,
	AddDivider: (self: Groupbox) -> (),
	AddButton: (self: Groupbox, info: { Text: string?, Func: (() -> ())?, Tooltip: string?, DisabledTooltip: string?, Disabled: boolean? }) -> any,
	AddToggle: (self: Groupbox, index: string, info: { [string]: any }) -> Option,
	AddCheckbox: (self: Groupbox, index: string, info: { [string]: any }) -> Option,
	AddSlider: (self: Groupbox, index: string, info: { [string]: any }) -> Option,
	AddInput: (self: Groupbox, index: string, info: { [string]: any }) -> Option,
	AddDropdown: (self: Groupbox, index: string, info: { [string]: any }) -> Option,
	AddKeyPicker: (self: Groupbox, index: string, info: { [string]: any }) -> KeyPicker,
	AddKeyToggle: (self: Groupbox, keyIndex: string, toggleIndex: string | { [string]: any }, info: { [string]: any }?) -> KeyToggle,
	AddColorPicker: (self: Groupbox, index: string, info: { [string]: any }) -> ColorPicker,
	AddImage: (self: Groupbox, index: string, info: { [string]: any }) -> any,
	SetVisible: (self: Groupbox, visible: boolean) -> (),
	SetCollapsed: (self: Groupbox, collapsed: boolean) -> (),
	ToggleCollapsed: (self: Groupbox) -> (),
	SetDescription: (self: Groupbox, description: string?) -> (),
	Destroy: (self: Groupbox) -> (),
}

export type Tabbox = {
	AddTab: (self: Tabbox, name: string) -> Groupbox,
}

export type Tab = {
	Type: "Tab",
	Name: string,
	Button: GuiObject,
	Container: GuiObject,
	AddGroupbox: (self: Tab, info: { [string]: any }) -> Groupbox,
	AddLeftGroupbox: (self: Tab, name: string, icon: string?, description: string?) -> Groupbox,
	AddRightGroupbox: (self: Tab, name: string, icon: string?, description: string?) -> Groupbox,
	AddLeftTabbox: (self: Tab) -> Tabbox,
	AddRightTabbox: (self: Tab) -> Tabbox,
	AddTabbox: (self: Tab, info: { [string]: any }?) -> Tabbox,
	AddKeyBox: (self: Tab, callback: ((key: string) -> boolean)?) -> Groupbox,
	UpdateWarningBox: (self: Tab, info: { [string]: any }) -> (),
	Show: (self: Tab) -> (),
	Hide: (self: Tab) -> (),
	SetVisible: (self: Tab, visible: boolean) -> (),
}

export type Dialog = Groupbox & {
	Overlay: GuiObject,
	Frame: GuiObject,
	Show: (self: Dialog) -> (),
	Close: (self: Dialog) -> (),
	Dismiss: (self: Dialog) -> (),
}

export type ProfileBar = {
	Card: GuiObject,
	NameLabel: TextLabel,
	Tag: GuiObject,
	EyeButton: GuiObject,
	User: { Name: string?, Premium: boolean? },
	NameSensor: {
		Value: boolean,
		SetValue: (self: any, value: boolean) -> (),
		OnChanged: (self: any, callback: (hidden: boolean) -> ()) -> any,
	},
	SetUser: (self: ProfileBar, user: { Name: string?, Premium: boolean?, Avatar: number? }) -> (),
	SetPremium: (self: ProfileBar, premium: boolean) -> (),
}

export type Window = {
	MainFrame: GuiObject,
	TopBar: GuiObject,
	Sidebar: GuiObject,
	Tabs: GuiObject,
	Content: GuiObject,
	ProfileBar: ProfileBar,
	Dialogs: { [string]: Dialog },
	TitleLabel: TextLabel,
	SubtitleLabel: TextLabel?,
	MobileButton: GuiObject?,
	AddTab: (self: Window, name: string, icon: string?, description: string?) -> Tab,
	AddKeyTab: (self: Window, name: string, icon: string?) -> Tab,
	AddDialog: (self: Window, index: string, info: { [string]: any }) -> Dialog,
	ChangeTitle: (self: Window, title: string) -> (),
	SetFooter: (self: Window, footer: string) -> (),
	SetCornerRadius: (self: Window, radius: number) -> (),
	SetSidebarWidth: (self: Window, width: number) -> (),
	SetSidebarVisible: (self: Window, visible: boolean) -> (),
	IsSidebarVisible: (self: Window) -> boolean,
	DrawerButton: GuiObject?,
	ActiveTabLabel: TextLabel?,
	SetMobileButtonVisible: (self: Window, visible: boolean) -> (),
}

export type Loading = {
	Frame: GuiObject,
	Sidebar: Groupbox,
	SetTitle: (self: Loading, title: string) -> (),
	SetMessage: (self: Loading, message: string) -> (),
	SetDescription: (self: Loading, description: string) -> (),
	SetCurrentStep: (self: Loading, step: number) -> (),
	SetTotalSteps: (self: Loading, total: number) -> (),
	ShowSidebarPage: (self: Loading, visible: boolean) -> (),
	ShowErrorPage: (self: Loading, visible: boolean) -> (),
	SetErrorMessage: (self: Loading, message: string) -> (),
	SetErrorButtons: (self: Loading, buttons: { { [string]: any } }) -> (),
	Finish: (self: Loading) -> (),
	Destroy: (self: Loading) -> (),
}

export type Draggable = {
	Frame: GuiObject,
	SetText: (self: Draggable, text: string) -> (),
	SetVisible: (self: Draggable, visible: boolean) -> (),
	Destroy: (self: Draggable) -> (),
}

export type Library = {
	Version: string,
	Options: { [string]: Option },
	Toggles: { [string]: Option },
	Tabs: { Tab },
	Dialogs: { [string]: Dialog },
	Scheme: { [string]: any },
	ConfigFolder: string,
	LastConfigError: string?,
	ConfigLoadedHandlers: { (any, number) -> () },
	FontSize: number,
	KeybindFrame: GuiObject,
	KeybindMenu: { [string]: any },
	CreateWindow: (self: Library, info: { [string]: any }) -> Window,
	Notify: (self: Library, info: { [string]: any } | string, time: number?) -> any,
	CreateLoading: (self: Library, info: { [string]: any }?) -> Loading,
	AddDraggableLabel: (self: Library, text: string, icon: string?, position: string?) -> Draggable,
	AddDraggableButton: (self: Library, text: string, callback: () -> (), icon: string?) -> Draggable,
	AddDraggableMenu: (self: Library, name: string) -> (GuiObject, GuiObject, GuiObject, GuiObject, TextLabel),
	SaveConfig: (self: Library, name: string?) -> (boolean, string?),
	LoadConfig: (self: Library, name: string?, fireCallbacks: boolean?) -> (boolean, string?),
	DeleteConfig: (self: Library, name: string?) -> (boolean, string?),
	ListConfigs: (self: Library) -> { string },
	SetAutoload: (self: Library, name: string?) -> (boolean, string?),
	SetConfigFolder: (self: Library, folder: string) -> string,
	GetAutoload: (self: Library) -> string?,
	ClearAutoload: (self: Library) -> boolean,
	LoadAutoloadConfig: (self: Library, fireCallbacks: boolean?) -> (boolean, string?),
	ExportConfig: (self: Library) -> string?,
	ImportConfig: (self: Library, encoded: string, fireCallbacks: boolean?) -> (boolean, string?),
	GetConfig: (self: Library) -> { [string]: any },
	ApplyConfig: (self: Library, data: { [string]: any }, fireCallbacks: boolean?) -> boolean,
	OnConfigLoaded: (self: Library, handler: (any, number) -> ()) -> { Disconnect: (self: any) -> () },
	SetTheme: (self: Library, theme: string | { [string]: any }) -> (),
	SetCustomCursor: (self: Library, enabled: boolean) -> boolean,
	SetDPIScale: (self: Library, scale: number) -> number,
	SetMenuKey: (self: Library, key: string) -> string,
	SetWindowVisible: (self: Library, visible: boolean) -> boolean,
	ToggleWindow: (self: Library) -> boolean,
	SetNotifySide: (self: Library, side: string) -> (),
	SetWatermark: (self: Library, text: string?) -> Draggable,
	RegisterWatermark: (self: Library, label: Draggable) -> Draggable?,
	SetWatermarkVisibility: (self: Library, visible: boolean) -> boolean,
	SetFont: (self: Library, font: EnumItem | Font | string) -> Font,
	SetFontSize: (self: Library, size: number) -> number,
	ScaleText: (self: Library, size: number) -> number,
	GiveSignal: (self: Library, connection: any) -> any,
	OnUnload: (self: Library, callback: () -> ()) -> (),
	AddToRegistry: (self: Library, instance: GuiObject, properties: { [string]: any }) -> (),
	RemoveFromRegistry: (self: Library, instance: GuiObject) -> (),
	UpdateColorsUsingRegistry: (self: Library) -> (),
	GetIcon: (self: Library, name: string?) -> any?,
	GetCustomIcon: (self: Library, name: string?) -> any?,
	CreateIcon: (self: Library, name: any, props: { [string]: any }?, isButton: boolean?) -> any?,
	ClosePopup: (self: Library) -> (),
	BindCursor: (self: Library) -> (),
	CursorBound: boolean?,
	SetIconModule: (self: Library, module: any) -> any?,
	SetBackgroundImage: (self: Library, ...any) -> any?,
	SetAlwaysOnTop: (self: Library, ...any) -> any?,
	SetSnapping: (self: Library, ...any) -> any?,
	GetBetterColor: (self: Library, color: Color3, add: number?) -> Color3,
	GetLighterColor: (self: Library, color: Color3) -> Color3,
	GetDarkerColor: (self: Library, color: Color3) -> Color3,
	Unload: (self: Library) -> (),
}

return nil
