extends GutTest
## Prompt: glyphs follow the input mode and the controller family.


func after_each() -> void:
	InputMode.set_steam_hardware_for_test(false)
	var e: InputEventKey = InputEventKey.new()
	e.physical_keycode = KEY_A
	e.pressed = true
	InputMode.handle_event(e, 0.0)


func test_confirm_by_family() -> void:
	assert_eq(Prompt.glyph_for(&"ui_accept", true, Prompt.Family.XBOX), "A")
	assert_eq(Prompt.glyph_for(&"ui_accept", true, Prompt.Family.PLAYSTATION), "Cross")
	assert_eq(Prompt.glyph_for(&"ui_accept", true, Prompt.Family.NINTENDO), "B")


func test_triggers_and_bumpers() -> void:
	assert_eq(Prompt.glyph_for(&"tab_next", true, Prompt.Family.XBOX), "RB")
	assert_eq(Prompt.glyph_for(&"tab_prev", true, Prompt.Family.PLAYSTATION), "L1")


func test_keyboard_glyphs() -> void:
	assert_eq(Prompt.glyph_for(&"ui_cancel", false, Prompt.Family.XBOX), "Escape")
	assert_eq(Prompt.glyph_for(&"ui_accept", false, Prompt.Family.XBOX), "Enter")


func test_physical_key_shows_a_label() -> void:
	var e: InputEventKey = InputEventKey.new()
	e.physical_keycode = KEY_W
	assert_ne(Prompt.key_glyph(e), "", "some printed label for the W position")


func test_mouse_only_action_shows_mouse() -> void:
	InputMap.add_action(&"test_mouse_only")
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_XBUTTON1
	InputMap.action_add_event(&"test_mouse_only", click)
	assert_eq(Prompt.glyph_for(&"test_mouse_only", false, Prompt.Family.XBOX), "Mouse back")
	InputMap.erase_action(&"test_mouse_only")


func test_unknown_pad_is_xbox() -> void:
	assert_eq(Prompt.glyph_family(97), Prompt.Family.XBOX)


func test_label_follows_mode() -> void:
	var prompt: Prompt = Prompt.new()
	prompt.action = &"ui_accept"
	prompt.caption = "OK"
	add_child_autofree(prompt)
	assert_eq(prompt.text, "[Enter] OK")
	var pad: InputEventJoypadButton = InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_A
	pad.pressed = true
	pad.device = 97
	InputMode.handle_event(pad, 0.0)
	assert_eq(prompt.text, "[A] OK")


func test_steam_hardware_trackpad_keeps_controller_prompt() -> void:
	var prompt: Prompt = Prompt.new()
	prompt.action = &"ui_cancel"
	add_child_autofree(prompt)
	var pad: InputEventJoypadButton = InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_A
	pad.pressed = true
	InputMode.handle_event(pad, 0.0)
	InputMode.set_steam_hardware_for_test(true)
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	InputMode.handle_event(click, 0.0)
	assert_eq(prompt.text, "[B]")
