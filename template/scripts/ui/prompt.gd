class_name Prompt
extends Label
## Shows the control for an action in the input mode in use, e.g. "[A] Confirm" or "[Esc] Back".
##
## Glyphs are text for now. Real glyph art, or GodotSteam's Steam Input glyphs, replace
## controller_glyph() and nothing else.

enum Family { XBOX, PLAYSTATION, NINTENDO }

const VENDOR_SONY: int = 0x054C
const VENDOR_NINTENDO: int = 0x057E

var _shown_device: int = -1

## The action to show, e.g. &"ui_accept".
@export var action: StringName = &"ui_accept":
	set(value):
		action = value
		refresh()
## Text after the glyph, e.g. "Confirm".
@export var caption: String = "":
	set(value):
		caption = value
		refresh()


func _ready() -> void:
	InputMode.mode_changed.connect(_on_input_changed)
	Input.joy_connection_changed.connect(_on_joy_changed)
	refresh()


func _input(event: InputEvent) -> void:
	# A different pad in gamepad mode can change the family without changing the mode.
	if (event is InputEventJoypadButton or event is InputEventJoypadMotion) \
			and event.device != _shown_device:
		refresh()



func refresh() -> void:
	if not is_inside_tree():
		return
	_shown_device = InputMode.last_joy_device
	var family: Family = glyph_family(InputMode.last_joy_device)
	var glyph: String = glyph_for(action, InputMode.is_gamepad(), family)
	text = "[%s] %s" % [glyph, caption] if not caption.is_empty() else "[%s]" % glyph


## The glyph text for an action: controller glyph in gamepad mode, otherwise the first
## keyboard key or mouse button bound to it.
static func glyph_for(for_action: StringName, gamepad: bool, family: Family) -> String:
	var events: Array[InputEvent] = InputMap.action_get_events(for_action) \
		if InputMap.has_action(for_action) else []
	for event: InputEvent in events:
		if gamepad and (event is InputEventJoypadButton or event is InputEventJoypadMotion):
			return controller_glyph(event, family)
		if not gamepad and event is InputEventKey:
			return key_glyph(event as InputEventKey)
	if not gamepad:
		for event: InputEvent in events:
			if event is InputEventMouseButton:
				return mouse_glyph((event as InputEventMouseButton).button_index)
	return "?"


## Glyph family from the pad's vendor. Pads behind Steam Input show Xbox glyphs.
static func glyph_family(device: int) -> Family:
	if not device in Input.get_connected_joypads():
		return Family.XBOX
	var info: Dictionary = Input.get_joy_info(device)
	if info.has("steam_input_index"):
		return Family.XBOX
	var vendor: int = int(info.get("vendor_id", 0))
	var name: String = Input.get_joy_name(device).to_lower()
	if vendor == VENDOR_SONY or name.contains("playstation") or name.contains("dualshock") \
			or name.contains("dualsense") or name.contains("ps4") or name.contains("ps5"):
		return Family.PLAYSTATION
	if vendor == VENDOR_NINTENDO or name.contains("nintendo") or name.contains("switch") \
			or name.contains("joy-con"):
		return Family.NINTENDO
	return Family.XBOX


## Replace this one function to use real glyph art or Steam Input glyphs.
## Buttons are by position (Godot's A is the bottom face button on every pad).
static func controller_glyph(event: InputEvent, family: Family) -> String:
	if event is InputEventJoypadMotion:
		var axis: JoyAxis = (event as InputEventJoypadMotion).axis
		match axis:
			JOY_AXIS_TRIGGER_LEFT:
				return ["LT", "L2", "ZL"][family]
			JOY_AXIS_TRIGGER_RIGHT:
				return ["RT", "R2", "ZR"][family]
			_:
				return "Stick"
	var button: JoyButton = (event as InputEventJoypadButton).button_index
	match button:
		JOY_BUTTON_A:
			return ["A", "Cross", "B"][family]
		JOY_BUTTON_B:
			return ["B", "Circle", "A"][family]
		JOY_BUTTON_X:
			return ["X", "Square", "Y"][family]
		JOY_BUTTON_Y:
			return ["Y", "Triangle", "X"][family]
		JOY_BUTTON_LEFT_SHOULDER:
			return ["LB", "L1", "L"][family]
		JOY_BUTTON_RIGHT_SHOULDER:
			return ["RB", "R1", "R"][family]
		JOY_BUTTON_BACK:
			return ["View", "Share", "-"][family]
		JOY_BUTTON_START:
			return ["Menu", "Options", "+"][family]
		JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT:
			return "D-pad"
	return "?"


## The label printed on the bound physical key in the current keyboard layout,
## so WASD shows as ZQSD on AZERTY.
static func key_glyph(event: InputEventKey) -> String:
	var code: Key = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
	# The headless server used by checks cannot read the layout; it shows the US label.
	var label: Key = DisplayServer.keyboard_get_label_from_physical(code) \
		if event.physical_keycode != KEY_NONE and DisplayServer.get_name() != "headless" else code
	if label == KEY_NONE:
		label = code
	return OS.get_keycode_string(label)


static func mouse_glyph(button: MouseButton) -> String:
	match button:
		MOUSE_BUTTON_LEFT:
			return "Click"
		MOUSE_BUTTON_RIGHT:
			return "Right click"
		MOUSE_BUTTON_MIDDLE:
			return "Middle click"
		MOUSE_BUTTON_XBUTTON1:
			return "Mouse back"
		MOUSE_BUTTON_XBUTTON2:
			return "Mouse forward"
	return "Mouse"


func _on_input_changed(_mode: InputMode.Mode) -> void:
	refresh()


func _on_joy_changed(_device: int, _connected: bool) -> void:
	refresh()
