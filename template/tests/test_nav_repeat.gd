extends GutTest
## NavRepeat: one step on press, then faster repeats while held.

var repeat: NavRepeat
var steps: Array[int] = []


func before_each() -> void:
	repeat = NavRepeat.new()
	repeat.set_process(false)  # the tests drive time with advance()
	add_child_autofree(repeat)
	steps.clear()
	repeat.step.connect(func(_action: StringName, amount: int) -> void: steps.append(amount))


func after_each() -> void:
	Input.action_release(&"ui_down")


func _press(pressed: bool = true, echo: bool = false) -> bool:
	var e: InputEventAction = InputEventAction.new()
	e.action = &"ui_down"
	e.pressed = pressed
	if pressed:
		Input.action_press(&"ui_down")
	else:
		Input.action_release(&"ui_down")
	if echo:
		var key: InputEventKey = InputEventKey.new()
		key.physical_keycode = KEY_DOWN
		key.pressed = true
		key.echo = true
		return repeat.handle(key)
	return repeat.handle(e)


func test_press_steps_once() -> void:
	assert_true(_press())
	assert_eq(steps, [1] as Array[int])


func test_no_repeat_before_delay() -> void:
	_press()
	repeat.advance(repeat.first_delay - 0.05)
	assert_eq(steps.size(), 1)


func test_repeats_while_held() -> void:
	_press()
	repeat.advance(repeat.first_delay + 0.01)
	assert_eq(steps.size(), 2)


func test_gets_faster() -> void:
	_press()
	var early: int = 0
	var late: int = 0
	for i: int in 50:  # first 0.5 s
		repeat.advance(0.01)
	early = steps.size()
	for i: int in 150:  # skip to well into the hold
		repeat.advance(0.01)
	var before: int = steps.size()
	for i: int in 50:  # a later 0.5 s
		repeat.advance(0.01)
	late = steps.size() - before
	assert_gt(late, early, "a later half second has more steps than the first")


func test_big_steps_after_long_hold() -> void:
	_press()
	for i: int in 300:
		repeat.advance(0.01)
	assert_eq(steps.back(), repeat.big_amount)


func test_release_stops() -> void:
	_press()
	_press(false)
	repeat.advance(2.0)
	assert_eq(steps.size(), 1)
	assert_false(repeat.is_holding())


func test_lost_release_still_stops() -> void:
	_press()
	Input.action_release(&"ui_down")  # the release event never reaches handle()
	repeat.advance(2.0)
	assert_eq(steps.size(), 1)


func test_focus_lost_stops() -> void:
	_press()
	Display.focus_lost.emit()
	repeat.advance(2.0)
	assert_eq(steps.size(), 1)


func test_keyboard_echo_is_swallowed() -> void:
	_press()
	assert_true(_press(true, true), "echo taken")
	assert_eq(steps.size(), 1, "echo does not step")


func test_other_actions_are_ignored() -> void:
	var e: InputEventAction = InputEventAction.new()
	e.action = &"ui_accept"
	e.pressed = true
	assert_false(repeat.handle(e))
	assert_eq(steps.size(), 0)


## A stick event matches both directions of its axis, so these send real ones.
func _stick(axis: JoyAxis, value: float) -> bool:
	var event: InputEventJoypadMotion = InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	return repeat.handle(event)


func _watch_actions() -> Array[StringName]:
	var seen: Array[StringName] = []
	repeat.step.connect(func(action: StringName, _amount: int) -> void: seen.append(action))
	return seen


func test_stick_steps_in_all_four_directions() -> void:
	var seen: Array[StringName] = _watch_actions()
	for axis: JoyAxis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
		for value: float in [-1.0, 1.0]:
			assert_true(_stick(axis, value), "taken")
			_stick(axis, 0.0)
			assert_false(repeat.is_holding(), "back in the middle stops it")
	assert_eq(seen, [&"ui_left", &"ui_right", &"ui_up", &"ui_down"] as Array[StringName])


func test_stick_flicked_across_changes_direction() -> void:
	var seen: Array[StringName] = _watch_actions()
	for value: float in [-1.0, 1.0, -1.0]:
		assert_true(_stick(JOY_AXIS_LEFT_X, value))
	assert_eq(seen, [&"ui_left", &"ui_right", &"ui_left"] as Array[StringName])


func test_stick_wobble_while_held_does_not_step_again() -> void:
	_stick(JOY_AXIS_LEFT_X, 1.0)
	assert_true(_stick(JOY_AXIS_LEFT_X, 0.9), "still taken, so focus does not move either")
	assert_eq(steps.size(), 1)
