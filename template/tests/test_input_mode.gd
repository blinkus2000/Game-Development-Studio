extends GutTest
## InputMode switching rules (GAME_STUDIO_SPEC.md sections 4 and 8).


func before_each() -> void:
	InputMode.set_steam_hardware_for_test(false)
	_key(KEY_A)  # start every test in keyboard and mouse mode
	watch_signals(InputMode)


func after_all() -> void:
	InputMode.set_steam_hardware_for_test(false)
	_key(KEY_A)


func _key(code: Key, echo: bool = false) -> void:
	var e: InputEventKey = InputEventKey.new()
	e.physical_keycode = code
	e.pressed = true
	e.echo = echo
	InputMode.handle_event(e, 0.0)


func _pad_button(pressed: bool = true, device: int = 0) -> void:
	var e: InputEventJoypadButton = InputEventJoypadButton.new()
	e.button_index = JOY_BUTTON_A
	e.pressed = pressed
	e.device = device
	InputMode.handle_event(e, 0.0)


func _axis(axis: JoyAxis, value: float) -> void:
	var e: InputEventJoypadMotion = InputEventJoypadMotion.new()
	e.axis = axis
	e.axis_value = value
	InputMode.handle_event(e, 0.0)


func _move(pixels: float, at: float) -> void:
	var e: InputEventMouseMotion = InputEventMouseMotion.new()
	e.screen_relative = Vector2(pixels, 0.0)
	e.relative = e.screen_relative
	InputMode.handle_event(e, at)


func _click() -> void:
	var e: InputEventMouseButton = InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	InputMode.handle_event(e, 0.0)


func test_gamepad_button_switches_to_gamepad() -> void:
	_pad_button(true, 3)
	assert_true(InputMode.is_gamepad())
	assert_eq(InputMode.last_joy_device, 3)
	assert_signal_emitted_with_parameters(InputMode, "mode_changed", [InputMode.Mode.GAMEPAD])


func test_gamepad_button_release_alone_does_not_switch() -> void:
	_pad_button(false)
	assert_false(InputMode.is_gamepad())


func test_stick_inside_deadzone_does_not_switch() -> void:
	_axis(JOY_AXIS_LEFT_X, 0.3)
	assert_false(InputMode.is_gamepad())


func test_stick_past_deadzone_switches() -> void:
	_axis(JOY_AXIS_LEFT_Y, -0.8)
	assert_true(InputMode.is_gamepad())


func test_trigger_past_deadzone_switches() -> void:
	_axis(JOY_AXIS_TRIGGER_RIGHT, 0.9)
	assert_true(InputMode.is_gamepad())


func test_key_press_switches_back() -> void:
	_pad_button()
	_key(KEY_W)
	assert_false(InputMode.is_gamepad())


func test_key_echo_does_not_switch() -> void:
	_pad_button()
	_key(KEY_W, true)
	assert_true(InputMode.is_gamepad())


func test_small_mouse_movement_does_not_switch() -> void:
	_pad_button()
	_move(5.0, 10.0)
	assert_true(InputMode.is_gamepad())


func test_mouse_movement_within_window_switches() -> void:
	_pad_button()
	_move(5.0, 20.0)
	_move(4.0, 20.1)
	assert_false(InputMode.is_gamepad())


func test_slow_mouse_drift_does_not_switch() -> void:
	_pad_button()
	_move(5.0, 30.0)
	_move(5.0, 30.5)
	assert_true(InputMode.is_gamepad())


func test_click_switches_on_pc() -> void:
	_pad_button()
	_click()
	assert_false(InputMode.is_gamepad())


func test_steam_hardware_pointer_does_not_switch() -> void:
	_pad_button()
	InputMode.set_steam_hardware_for_test(true)
	_click()
	_move(50.0, 40.0)
	assert_true(InputMode.is_gamepad(), "trackpad and touch keep controller prompts")


func test_steam_hardware_key_still_switches() -> void:
	_pad_button()
	InputMode.set_steam_hardware_for_test(true)
	_key(KEY_E)
	assert_false(InputMode.is_gamepad())


func test_no_signal_when_mode_unchanged() -> void:
	_key(KEY_B)
	assert_signal_not_emitted(InputMode, "mode_changed")


func test_override_variable_detects_steam_hardware() -> void:
	OS.set_environment("STUDIO_STEAM_HARDWARE", "1")
	assert_eq(InputMode._detect_steam_hardware(), "STUDIO_STEAM_HARDWARE=1")
	OS.unset_environment("STUDIO_STEAM_HARDWARE")
	assert_eq(InputMode._detect_steam_hardware(), "", "a Windows PC is not Steam hardware")
