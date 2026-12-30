extends SceneTree
## Saves a picture of a scene. Needs a real window: never run with --headless.
## Usage: godot --path . --resolution 1280x800 --script res://tools/shot.gd -- res://scenes/ui/x.tscn res://shots/x.png
## Give the output as res:// so it lands in the game folder, not the current directory.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	root.add_child((load(args[0]) as PackedScene).instantiate())
	for i: int in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(args[1].get_base_dir())
	print("SHOT window=%s viewport=%s image=%s" % [DisplayServer.window_get_size(), root.get_visible_rect().size, image.get_size()])
	quit(0 if image.save_png(args[1]) == OK else 1)
