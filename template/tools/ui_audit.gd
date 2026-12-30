extends SceneTree
## Input audit. Usage:
## godot --headless --path . --script res://tools/ui_audit.gd -- res://scenes/ui
## Opens every .tscn directly in the folder (not subfolders) at each target size and
## reports controls a gamepad cannot reach, buttons the mouse cannot click, controls
## off screen, and text below the size floor.
## A control with an "audit_action" meta (an InputMap action name) counts as reached when
## that action exists and has a controller button: for buttons a direction cannot reach
## without taking focus from a walk view (e.g. Pause, opened by Start).

const SIZES: Array[Vector2i] = [Vector2i(640, 400), Vector2i(640, 360), Vector2i(860, 360), Vector2i(1280, 360)]
const MIN_FONT_SIZE: int = 8
const SIDES: Array[Side] = [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]

var problems: PackedStringArray = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var folder: String = args[0] if args.size() > 0 else "res://scenes/ui"
	var count: int = 0
	for file: String in DirAccess.get_files_at(folder):
		if file.ends_with(".tscn"):
			count += 1
			for size: Vector2i in SIZES:
				await _audit(folder.path_join(file), size)
	for problem: String in problems:
		print("UI_AUDIT FAIL: ", problem)
	if count == 0:
		print("UI_AUDIT FAIL: no scenes found in ", folder)
	print("UI_AUDIT DONE scenes=%d problems=%d" % [count, problems.size()])
	quit(1 if count == 0 or not problems.is_empty() else 0)


func _audit(path: String, size: Vector2i) -> void:
	var scene: PackedScene = load(path) as PackedScene
	if scene == null:
		problems.append("%s does not load" % path)
		return
	var viewport: SubViewport = SubViewport.new()
	viewport.size = size
	root.add_child(viewport)
	var node: Node = scene.instantiate()
	viewport.add_child(node)
	await process_frame
	await process_frame

	var tag: String = "%s @%dx%d" % [path.get_file(), size.x, size.y]
	var screen: Rect2 = Rect2(Vector2.ZERO, Vector2(size))
	var focusable: Array[Control] = []
	for item: Node in node.find_children("*", "Control", true, false):
		var control: Control = item as Control
		if not control.is_visible_in_tree():
			continue
		if control is Label or control is BaseButton or control is RichTextLabel:
			var key: String = "normal_font_size" if control is RichTextLabel else "font_size"
			var font_size: int = control.get_theme_font_size(key)
			if font_size < MIN_FONT_SIZE:
				problems.append("%s: %s font size %d" % [tag, control.name, font_size])
		if control is BaseButton:
			if control.focus_mode != Control.FOCUS_ALL:
				problems.append("%s: %s is mouse-only" % [tag, control.name])
			if control.mouse_filter == Control.MOUSE_FILTER_IGNORE:
				problems.append("%s: %s cannot be clicked" % [tag, control.name])
		if control.focus_mode == Control.FOCUS_ALL:
			focusable.append(control)
			if not _in_scroll(control) and not screen.encloses(control.get_global_rect()):
				problems.append("%s: %s is off screen" % [tag, control.name])

	if not focusable.is_empty():
		var start: Control = viewport.gui_get_focus_owner()
		if start == null:
			problems.append("%s: nothing has focus on open" % tag)
			start = focusable[0]
		var seen: Dictionary[Control, bool] = {start: true}
		var queue: Array[Control] = [start]
		while not queue.is_empty():
			var current: Control = queue.pop_back()
			for side: Side in SIDES:
				var next: Control = current.find_valid_focus_neighbor(side)
				if next != null and not seen.has(next):
					seen[next] = true
					queue.append(next)
		for control: Control in focusable:
			if not seen.has(control) and not _reached_by_action(control, tag):
				problems.append("%s: %s cannot be reached" % [tag, control.name])
	viewport.queue_free()
	await process_frame


func _reached_by_action(control: Control, tag: String) -> bool:
	if not control.has_meta(&"audit_action"):
		return false
	var action: StringName = StringName(str(control.get_meta(&"audit_action")))
	if InputMap.has_action(action):
		for event: InputEvent in InputMap.action_get_events(action):
			if event is InputEventJoypadButton:
				return true
	problems.append("%s: %s audit_action %s has no controller button" % [tag, control.name, action])
	return true


func _in_scroll(control: Control) -> bool:
	var parent: Node = control.get_parent()
	while parent != null:
		if parent is ScrollContainer:
			return true
		parent = parent.get_parent()
	return false
