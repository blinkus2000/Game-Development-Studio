extends GutTest
## HoldButton: confirm only after a full hold; anything else cancels.

var button: HoldButton


func before_each() -> void:
	button = HoldButton.new()
	button.text = "Hold"
	button.hold_time = 1.0
	button.set_process(false)  # the tests drive time with advance()
	add_child_autofree(button)
	watch_signals(button)


func _accept(pressed: bool) -> void:
	var e: InputEventAction = InputEventAction.new()
	e.action = &"ui_accept"
	e.pressed = pressed
	button._gui_input(e)


func _mouse(pressed: bool) -> void:
	var e: InputEventMouseButton = InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = pressed
	button._gui_input(e)


func test_full_hold_confirms_once() -> void:
	_accept(true)
	button.advance(0.5)
	assert_signal_not_emitted(button, "confirmed")
	assert_almost_eq(button.progress, 0.5, 0.01)
	button.advance(0.6)
	assert_signal_emit_count(button, "confirmed", 1)
	button.advance(2.0)
	assert_signal_emit_count(button, "confirmed", 1, "needs a release before the next hold")


func test_release_cancels() -> void:
	_accept(true)
	button.advance(0.5)
	_accept(false)
	button.advance(1.0)
	assert_signal_not_emitted(button, "confirmed")
	assert_eq(button.progress, 0.0)


func test_release_then_hold_again_confirms() -> void:
	_accept(true)
	button.advance(1.1)
	_accept(false)
	_accept(true)
	button.advance(1.1)
	assert_signal_emit_count(button, "confirmed", 2)


func test_hold_works_again_after_a_popup_took_the_release() -> void:
	button.grab_focus()
	_accept(true)
	button.advance(1.1)
	button.release_focus()  # a pop-up opened: it gets the release, the button never does
	button.grab_focus()
	_accept(true)
	button.advance(1.1)
	assert_signal_emit_count(button, "confirmed", 2)


func test_focus_lost_cancels() -> void:
	_accept(true)
	button.advance(0.5)
	Display.focus_lost.emit()
	button.advance(1.0)
	assert_signal_not_emitted(button, "confirmed")


func test_mouse_hold_confirms() -> void:
	_mouse(true)
	button.advance(1.1)
	assert_signal_emit_count(button, "confirmed", 1)


func test_mouse_leaving_cancels() -> void:
	_mouse(true)
	button.advance(0.5)
	button.mouse_exited.emit()
	button.advance(1.0)
	assert_signal_not_emitted(button, "confirmed")


func test_never_emits_pressed() -> void:
	_accept(true)
	_accept(false)
	_mouse(true)
	_mouse(false)
	assert_signal_not_emitted(button, "pressed")
