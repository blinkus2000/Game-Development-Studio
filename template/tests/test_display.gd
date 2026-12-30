extends GutTest
## Display: the fullscreen toggle keys, the saved choice, and focus loss.

const TEST_PATH: String = "user://test_settings.cfg"


func before_each() -> void:
	Display.settings_path = TEST_PATH
	DirAccess.remove_absolute(TEST_PATH)


func after_each() -> void:
	DirAccess.remove_absolute(TEST_PATH)
	Display.settings_path = Display.SETTINGS_PATH


func _key(code: Key, alt: bool = false, echo: bool = false) -> InputEventKey:
	var e: InputEventKey = InputEventKey.new()
	e.physical_keycode = code
	e.alt_pressed = alt
	e.pressed = true
	e.echo = echo
	return e


func test_toggle_keys() -> void:
	assert_true(Display.is_toggle_event(_key(KEY_F11)))
	assert_true(Display.is_toggle_event(_key(KEY_ENTER, true)))
	assert_true(Display.is_toggle_event(_key(KEY_KP_ENTER, true)))
	assert_false(Display.is_toggle_event(_key(KEY_ENTER)), "plain Enter confirms")
	assert_false(Display.is_toggle_event(_key(KEY_F11, false, true)), "echo")


func test_fullscreen_is_the_default() -> void:
	assert_true(Display.load_fullscreen())


func test_choice_is_remembered() -> void:
	Display.save_fullscreen(false)
	assert_false(Display.load_fullscreen())
	Display.save_fullscreen(true)
	assert_true(Display.load_fullscreen())


func test_save_keeps_other_settings() -> void:
	var config: ConfigFile = ConfigFile.new()
	config.set_value("audio", "volume", 0.5)
	config.save(TEST_PATH)
	Display.save_fullscreen(false)
	config.load(TEST_PATH)
	assert_eq(config.get_value("audio", "volume"), 0.5)


func test_unplugged_controller_counts_as_focus_lost() -> void:
	watch_signals(Display)
	Display._on_joy_connection_changed(0, false)
	assert_signal_emitted(Display, "focus_lost")


func test_plugged_controller_does_not() -> void:
	watch_signals(Display)
	Display._on_joy_connection_changed(0, true)
	assert_signal_not_emitted(Display, "focus_lost")
