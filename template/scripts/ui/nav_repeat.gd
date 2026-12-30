class_name NavRepeat
extends Node
## Repeats a held direction or key, getting faster the longer it is held.
##
## Godot does not repeat held gamepad input, and keyboard echo follows the OS setting, so
## every list and quantity picker uses this instead of either. The owner passes its
## input events to handle(); handle() returns true for events it took (the first press,
## and keyboard echoes it replaces), and the owner then calls accept_event().
## `step` fires once on the press, then again while held.

signal step(action: StringName, amount: int)

@export var actions: Array[StringName] = [&"ui_up", &"ui_down", &"ui_left", &"ui_right"]
## Wait after the first step before repeating.
@export var first_delay: float = 0.35
## Time between repeats at the start of a hold...
@export var slow_interval: float = 0.12
## ...shrinking to this...
@export var fast_interval: float = 0.03
## ...over this many seconds of repeating.
@export var ramp_time: float = 1.5
## After this long, each step moves `big_amount` instead of 1. INF turns it off.
@export var big_after: float = 2.5
@export var big_amount: int = 10

var _held: StringName = &""
var _held_time: float = 0.0
var _next_step: float = 0.0


func _ready() -> void:
	Display.focus_lost.connect(stop)


## Returns true if the event belongs to this repeater.
func handle(event: InputEvent) -> bool:
	for action: StringName in actions:
		if not event.is_action(action):
			continue
		if event.is_echo():
			return true  # replaced by our own repeat
		if event.is_action_pressed(action):
			if _held != action:
				_start(action)
			return true
		# A stick event is also the release of its axis's other direction: keep looking.
		if event.is_action_released(action) and _held == action:
			stop()
	return false


func is_holding() -> bool:
	return _held != &""


func stop() -> void:
	_held = &""


func _start(action: StringName) -> void:
	_held = action
	_held_time = 0.0
	_next_step = first_delay
	step.emit(action, 1)


func _process(delta: float) -> void:
	advance(delta)


## Moves the hold forward by `delta` seconds. Public so tests can drive time.
func advance(delta: float) -> void:
	if _held == &"":
		return
	# A release lost to alt-tab or the overlay must not leave the repeat running.
	if not Input.is_action_pressed(_held):
		stop()
		return
	_held_time += delta
	while _held != &"" and _held_time >= _next_step:
		var repeating: float = _next_step - first_delay
		var t: float = clampf(repeating / ramp_time, 0.0, 1.0)
		_next_step += lerpf(slow_interval, fast_interval, t)
		step.emit(_held, big_amount if _held_time >= big_after else 1)
