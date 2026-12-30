extends GutTest
## GameScreen: focus on open, pop-ups block what is below, cancel closes, focus returns.


func _screen(names: Array[String], first: int = 0) -> GameScreen:
	var screen: GameScreen = GameScreen.new()
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	var box: VBoxContainer = VBoxContainer.new()
	screen.add_child(box)
	for button_name: String in names:
		var button: Button = Button.new()
		button.name = button_name
		button.text = button_name
		box.add_child(button)
	screen.first_focus = box.get_child(first) as Control
	return screen


func _focus() -> Control:
	return get_viewport().gui_get_focus_owner()


func _cancel() -> InputEventAction:
	var e: InputEventAction = InputEventAction.new()
	e.action = &"ui_cancel"
	e.pressed = true
	return e


func test_first_focus_on_open() -> void:
	var screen: GameScreen = add_child_autofree(_screen(["One", "Two"], 1))
	await wait_process_frames(2)
	assert_eq(_focus().name, &"Two")


func test_popup_blocks_below_and_returns_focus() -> void:
	var screen: GameScreen = add_child_autofree(_screen(["One", "Two"], 1))
	await wait_process_frames(2)
	var popup: GameScreen = _screen(["Popup"])
	screen.add_child(popup)
	await wait_process_frames(2)
	assert_eq(_focus().name, &"Popup")
	assert_true(popup.is_top())
	var below: Button = screen.find_child("One", true, false) as Button
	assert_eq(below.get_focus_mode_with_override(), Control.FOCUS_NONE,
		"controls under a pop-up cannot take focus")
	popup._input(_cancel())
	await wait_process_frames(3)
	assert_false(is_instance_valid(popup))
	assert_eq(_focus().name, &"Two", "focus returns to where it was")
	assert_true(screen.is_top())


func test_cancel_only_closes_the_top_screen() -> void:
	var screen: GameScreen = add_child_autofree(_screen(["One"]))
	await wait_process_frames(2)
	var popup: GameScreen = _screen(["Popup"])
	screen.add_child(popup)
	await wait_process_frames(2)
	watch_signals(screen)
	screen._input(_cancel())
	assert_signal_not_emitted(screen, "closed")


func test_switch_to_gamepad_with_no_focus_focuses_first() -> void:
	var screen: GameScreen = add_child_autofree(_screen(["One", "Two"]))
	await wait_process_frames(2)
	get_viewport().gui_release_focus()
	var key: InputEventKey = InputEventKey.new()
	key.physical_keycode = KEY_A
	key.pressed = true
	InputMode.handle_event(key, 0.0)
	var pad: InputEventJoypadButton = InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_A
	pad.pressed = true
	InputMode.handle_event(pad, 0.0)
	assert_eq(_focus().name, &"One")
	InputMode.handle_event(key, 0.0)


func test_switch_to_gamepad_keeps_mouse_focus() -> void:
	var screen: GameScreen = add_child_autofree(_screen(["One", "Two"]))
	await wait_process_frames(2)
	var two: Button = screen.find_child("Two", true, false) as Button
	two.grab_focus()
	var pad: InputEventJoypadButton = InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_A
	pad.pressed = true
	InputMode.handle_event(pad, 0.0)
	assert_eq(_focus().name, &"Two")
	var key: InputEventKey = InputEventKey.new()
	key.physical_keycode = KEY_A
	key.pressed = true
	InputMode.handle_event(key, 0.0)


func test_hover_gives_focus_when_cursor_shows() -> void:
	var screen: GameScreen = add_child_autofree(_screen(["One", "Two"]))
	await wait_process_frames(2)
	var two: Button = screen.find_child("Two", true, false) as Button
	screen._on_hover(two)
	if Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
		assert_eq(_focus().name, &"Two")
	else:
		assert_eq(_focus().name, &"One", "a hidden cursor never moves focus")


func test_nav_with_no_focus_restores_focus_first() -> void:
	var screen: GameScreen = add_child_autofree(_screen(["One", "Two"], 1))
	await wait_process_frames(2)
	get_viewport().gui_release_focus()
	var down: InputEventAction = InputEventAction.new()
	down.action = &"ui_down"
	down.pressed = true
	screen._input(down)
	assert_eq(_focus().name, &"Two")


func test_middle_screen_works_again_after_its_popup_closes() -> void:
	var bottom: GameScreen = add_child_autofree(_screen(["Bottom"]))
	await wait_process_frames(2)
	var middle: GameScreen = _screen(["One", "Two"], 1)
	bottom.add_child(middle)
	await wait_process_frames(2)
	var popup: GameScreen = _screen(["Popup"])
	middle.add_child(popup)
	await wait_process_frames(2)
	popup._input(_cancel())
	await wait_process_frames(3)
	var two: Button = middle.find_child("Two", true, false) as Button
	assert_eq(two.get_focus_mode_with_override(), Control.FOCUS_ALL, "the middle screen takes focus again")
	assert_eq(_focus(), two)
