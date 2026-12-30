extends Node
## Autoload Display: window mode and focus loss.
##
## Exported builds start borderless fullscreen; runs from the editor stay windowed.
## Alt+Enter and F11 toggle. The choice is saved in exported builds only, so testing in
## the editor never changes how the shipped game starts.

## The game lost the player's input: the window lost focus, or a controller was
## unplugged. Anything held (repeats, hold-to-confirm) must cancel.
signal focus_lost
signal fullscreen_changed(on: bool)

const SETTINGS_PATH: String = "user://settings.cfg"

## Where the choice is stored. Tests point this somewhere else.
var settings_path: String = SETTINGS_PATH


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	if _is_exported_window():
		set_fullscreen(load_fullscreen(), false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		focus_lost.emit()


func _input(event: InputEvent) -> void:
	if is_toggle_event(event):
		get_viewport().set_input_as_handled()  # keeps Alt+Enter from also confirming
		toggle_fullscreen()


## Alt+Enter or F11, pressed (not an echo).
static func is_toggle_event(event: InputEvent) -> bool:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return false
	if key.physical_keycode == KEY_F11:
		return true
	return key.alt_pressed and key.physical_keycode in [KEY_ENTER, KEY_KP_ENTER]


func is_fullscreen() -> bool:
	return DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN


func toggle_fullscreen() -> void:
	set_fullscreen(not is_fullscreen(), not OS.has_feature("editor_runtime"))


func set_fullscreen(on: bool, save: bool) -> void:
	if DisplayServer.get_name() != "headless":
		# WINDOW_MODE_FULLSCREEN is borderless; EXCLUSIVE_FULLSCREEN is not used.
		DisplayServer.window_set_mode(
			DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)
	if save:
		save_fullscreen(on)
	fullscreen_changed.emit(on)


## The saved choice; fullscreen if nothing is saved yet.
func load_fullscreen() -> bool:
	var config: ConfigFile = ConfigFile.new()
	if config.load(settings_path) != OK:
		return true
	return bool(config.get_value("display", "fullscreen", true))


func save_fullscreen(on: bool) -> void:
	var config: ConfigFile = ConfigFile.new()
	config.load(settings_path)  # keep other settings; a missing file is fine
	config.set_value("display", "fullscreen", on)
	config.save(settings_path)


func _is_exported_window() -> bool:
	return not OS.has_feature("editor_runtime") and not OS.has_feature("editor") \
		and DisplayServer.get_name() != "headless"


func _on_joy_connection_changed(_device: int, connected: bool) -> void:
	if not connected:
		focus_lost.emit()
