class_name HoldButton
extends Button
## Hold-to-confirm for costly actions: hold ui_accept (A, Enter, Space) while it has
## focus, or hold the left mouse button on it. Progress shows as a fill across the button.
## Letting go, the mouse leaving, focus moving away, or Display.focus_lost cancels.
## Emits `confirmed`, never `pressed`.

signal confirmed

## Seconds of holding needed.
@export var hold_time: float = 1.0

## 0 to 1 while held.
var progress: float = 0.0

var _holding: bool = false
var _by_mouse: bool = false
var _need_release: bool = false


func _ready() -> void:
	Display.focus_lost.connect(cancel)
	mouse_exited.connect(_on_mouse_exited)
	focus_exited.connect(_on_focus_exited)
	visibility_changed.connect(cancel)


func _gui_input(event: InputEvent) -> void:
	if not event.is_action(&"ui_accept"):
		return
	accept_event()  # Button must never emit `pressed` on its own
	if event.is_echo() or disabled:
		return
	if event.is_pressed():
		if not _holding and not _need_release:
			_holding = true
			_by_mouse = event is InputEventMouseButton
			progress = 0.0
	else:
		_need_release = false
		cancel()


func is_holding() -> bool:
	return _holding


func cancel() -> void:
	if not _holding and progress == 0.0:
		return
	_holding = false
	progress = 0.0
	queue_redraw()


func _process(delta: float) -> void:
	advance(delta)


## Moves the hold forward by `delta` seconds. Public so tests can drive time.
func advance(delta: float) -> void:
	if not _holding:
		return
	progress = minf(progress + delta / hold_time, 1.0)
	queue_redraw()
	if progress >= 1.0:
		_holding = false
		_need_release = true  # one hold, one confirm
		progress = 0.0
		queue_redraw()
		confirmed.emit()


func _draw() -> void:
	if progress <= 0.0:
		return
	var fill: StyleBox = get_theme_stylebox(&"fill", &"HoldButton")
	var rect: Rect2 = Rect2(Vector2.ZERO, Vector2(roundf(size.x * progress), size.y))
	draw_style_box(fill, rect)


func _on_mouse_exited() -> void:
	if _by_mouse:
		cancel()


func _on_focus_exited() -> void:
	# A pop-up opened by `confirmed` gets the release: do not wait for it here.
	_need_release = false
	if not _by_mouse:
		cancel()
