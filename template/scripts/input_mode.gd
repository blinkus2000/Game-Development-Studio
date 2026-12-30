extends Node
## Autoload InputMode: tracks whether the player is on a gamepad or on keyboard and mouse.
##
## Reacts to input events only, never to the list of connected pads: the playtest MCP's
## virtual pad is not in Input.get_connected_joypads(). See GAME_STUDIO_SPEC.md section 4.

signal mode_changed(mode: Mode)

enum Mode { GAMEPAD, KEYBOARD_MOUSE }

## Stick or trigger travel that counts as using the gamepad.
const AXIS_DEADZONE: float = 0.5
## Mouse travel, in screen pixels, that switches to keyboard and mouse on a PC...
const MOUSE_SWITCH_DISTANCE: float = 8.0
## ...when it happens within this many seconds.
const MOUSE_SWITCH_WINDOW: float = 0.2

var mode: Mode = Mode.KEYBOARD_MOUSE
## Device id of the last gamepad that sent input. Prompt uses it for the glyph family.
var last_joy_device: int = 0

var _steam_hardware: bool = false
var _steam_hardware_reason: String = ""
var _mouse_travel: float = 0.0
var _mouse_window_start: float = -INF


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_steam_hardware_reason = _detect_steam_hardware()
	_steam_hardware = not _steam_hardware_reason.is_empty()
	var pads: Array[int] = Input.get_connected_joypads()
	if not pads.is_empty():
		mode = Mode.GAMEPAD
		last_joy_device = pads[0]
	_apply_cursor()


func _input(event: InputEvent) -> void:
	handle_event(event, Time.get_ticks_msec() / 1000.0)


## True on Steam Deck and Steam Frame. The single place to change device detection;
## GodotSteam's isRunningOnSteamHardware() replaces the body once GodotSteam is added.
func is_steam_hardware() -> bool:
	return _steam_hardware


## Why is_steam_hardware() said what it did, for the test screen and DEVICES.md.
func steam_hardware_reason() -> String:
	return _steam_hardware_reason if _steam_hardware else "not detected"


## Tests use this to try the Steam hardware rules on a PC.
func set_steam_hardware_for_test(on: bool) -> void:
	_steam_hardware = on
	_steam_hardware_reason = "test override" if on else ""


func is_gamepad() -> bool:
	return mode == Mode.GAMEPAD


## Feeds one event through the switching rules. `now` is in seconds.
func handle_event(event: InputEvent, now: float) -> void:
	if event is InputEventJoypadButton:
		if event.pressed:
			_use_gamepad(event.device)
	elif event is InputEventJoypadMotion:
		if absf((event as InputEventJoypadMotion).axis_value) >= AXIS_DEADZONE:
			_use_gamepad(event.device)
	elif event is InputEventKey:
		var key: InputEventKey = event
		if key.pressed and not key.echo:
			_set_mode(Mode.KEYBOARD_MOUSE)
	elif event is InputEventMouseButton:
		if event.pressed:
			_pointer_used()
	elif event is InputEventMouseMotion:
		_mouse_moved((event as InputEventMouseMotion).screen_relative.length(), now)
	elif event is InputEventScreenTouch or event is InputEventScreenDrag:
		if _steam_hardware:
			_show_cursor(true)


func _use_gamepad(device: int) -> void:
	last_joy_device = device
	_set_mode(Mode.GAMEPAD)
	_show_cursor(false)  # also hides a cursor a Steam trackpad brought up in gamepad mode


func _mouse_moved(distance: float, now: float) -> void:
	if now - _mouse_window_start > MOUSE_SWITCH_WINDOW:
		_mouse_window_start = now
		_mouse_travel = 0.0
	_mouse_travel += distance
	if _mouse_travel >= MOUSE_SWITCH_DISTANCE:
		_mouse_travel = 0.0
		_mouse_window_start = -INF
		_pointer_used()


## A click, or enough mouse travel. On Steam hardware the trackpad and touchscreen move
## the mouse, so the pointer shows but the prompts stay on controller (spec section 4).
func _pointer_used() -> void:
	if _steam_hardware:
		_show_cursor(true)
	else:
		_set_mode(Mode.KEYBOARD_MOUSE)


func _set_mode(new_mode: Mode) -> void:
	if new_mode == mode:
		return
	mode = new_mode
	_apply_cursor()
	mode_changed.emit(mode)


func _apply_cursor() -> void:
	_show_cursor(mode == Mode.KEYBOARD_MOUSE)


func _show_cursor(visible: bool) -> void:
	var wanted: Input.MouseMode = Input.MOUSE_MODE_VISIBLE if visible else Input.MOUSE_MODE_HIDDEN
	if Input.mouse_mode != wanted:
		Input.mouse_mode = wanted


func _detect_steam_hardware() -> String:
	if OS.get_environment("STUDIO_STEAM_HARDWARE") == "1":
		return "STUDIO_STEAM_HARDWARE=1"
	if OS.get_environment("SteamDeck") == "1":
		return "SteamDeck=1"
	if OS.get_name() == "Linux" and Engine.get_architecture_name() == "arm64":
		return "Linux arm64 build"
	return ""
