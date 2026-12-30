class_name GameScreen
extends Control
## Base for every screen and pop-up.
##
## - Focuses `first_focus` on open, and restores the previous focus on close.
## - `ui_cancel` (B, Esc, Backspace, mouse back button) closes the top screen.
## - Mouse hover over a focusable control gives it focus, so there is only one highlight.
## - A screen opened over another one blocks focus and the mouse from the one below.

signal closed

## Gets focus when the screen opens, and when nothing has focus on switching to gamepad.
@export var first_focus: Control

## Open screens, oldest first. Only the last one takes input.
static var _stack: Array[GameScreen] = []

var _previous_focus: Control
var _below: GameScreen
## The screen below's own settings, given back on close: over a third screen they are
## ENABLED, and must not go back to inheriting that one's DISABLED.
var _below_focus: Control.FocusBehaviorRecursive
var _below_mouse: Control.MouseBehaviorRecursive


func _enter_tree() -> void:
	_previous_focus = get_viewport().gui_get_focus_owner()
	_below = top()
	if _below != null:
		# Opaque screens: nothing underneath can take focus or the mouse while this is open.
		_below_focus = _below.focus_behavior_recursive
		_below_mouse = _below.mouse_behavior_recursive
		_below.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
		_below.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
		focus_behavior_recursive = Control.FOCUS_BEHAVIOR_ENABLED
		mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_ENABLED
	_stack.append(self)


func _ready() -> void:
	InputMode.mode_changed.connect(_on_mode_changed)
	get_tree().node_added.connect(_on_node_added)
	for node: Node in find_children("*", "Control", true, false):
		_watch_hover(node as Control)
	focus_first.call_deferred()


func _exit_tree() -> void:
	_stack.erase(self)
	if is_instance_valid(_below):
		_below.focus_behavior_recursive = _below_focus
		_below.mouse_behavior_recursive = _below_mouse
	# Deferred through a static function with ids: this screen and the controls may be
	# freed before it runs.
	var previous_id: int = _previous_focus.get_instance_id() if is_instance_valid(_previous_focus) else 0
	var below_id: int = _below.get_instance_id() if is_instance_valid(_below) else 0
	GameScreen._restore_focus.call_deferred(previous_id, below_id)


func _input(event: InputEvent) -> void:
	if top() != self:
		return
	if event.is_action_pressed("ui_cancel") and not event.is_echo():
		get_viewport().set_input_as_handled()
		close()
	elif _is_nav(event) and get_viewport().gui_get_focus_owner() == null:
		# Something always has focus: the first press brings it back instead of acting.
		get_viewport().set_input_as_handled()
		focus_first()


## The screen that currently takes input, or null.
static func top() -> GameScreen:
	while not _stack.is_empty() and not is_instance_valid(_stack.back()):
		_stack.pop_back()
	return null if _stack.is_empty() else _stack.back()


func is_top() -> bool:
	return top() == self


## Closes this screen. A root screen (one that must not close) overrides this,
## for example to ask whether to quit.
func close() -> void:
	closed.emit()
	queue_free()


func focus_first() -> void:
	if not is_inside_tree():
		return
	if first_focus != null and first_focus.is_visible_in_tree() \
			and first_focus.focus_mode != Control.FOCUS_NONE:
		first_focus.grab_focus()
		return
	for node: Node in find_children("*", "Control", true, false):
		var control: Control = node as Control
		if control.focus_mode == Control.FOCUS_ALL and control.is_visible_in_tree():
			control.grab_focus()
			return


func _on_mode_changed(mode: InputMode.Mode) -> void:
	if mode != InputMode.Mode.GAMEPAD or not is_top():
		return
	# Focus stays where the mouse left it; only an empty focus goes back to first_focus.
	var owner_now: Control = get_viewport().gui_get_focus_owner()
	if owner_now == null or not is_ancestor_of(owner_now):
		focus_first()


func _on_node_added(node: Node) -> void:
	if node is Control and is_ancestor_of(node):
		_watch_hover(node as Control)


func _watch_hover(control: Control) -> void:
	if control.focus_mode != Control.FOCUS_ALL:
		return
	var grab: Callable = _on_hover.bind(control)
	if not control.mouse_entered.is_connected(grab):
		control.mouse_entered.connect(grab)


func _on_hover(control: Control) -> void:
	# Only a visible pointer moves focus: a hidden one under a scrolling list must not.
	if Input.mouse_mode == Input.MOUSE_MODE_VISIBLE and is_instance_valid(control) \
			and control.is_visible_in_tree() and not control.has_focus():
		control.grab_focus()


static func _restore_focus(previous_id: int, below_id: int) -> void:
	var previous: Control = instance_from_id(previous_id) as Control if previous_id != 0 else null
	if is_instance_valid(previous) and previous.is_visible_in_tree():
		previous.grab_focus()
		return
	var below: GameScreen = instance_from_id(below_id) as GameScreen if below_id != 0 else null
	if is_instance_valid(below) and below.is_inside_tree():
		below.focus_first()


static func _is_nav(event: InputEvent) -> bool:
	if event.is_echo():
		return false
	for action: StringName in [&"ui_up", &"ui_down", &"ui_left", &"ui_right", &"ui_accept"]:
		if event.is_action_pressed(action) and not event is InputEventMouseButton:
			return true
	return false
