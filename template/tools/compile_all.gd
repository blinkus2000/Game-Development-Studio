extends Node
## Loads every script and scene outside addons so errors in untested files show up.
## Runs as a scene, not with --script, so autoloads exist.


func _ready() -> void:
	var count: int = _load_folder("res://")
	print("COMPILE_ALL DONE files=%d" % count)
	get_tree().quit()


func _load_folder(folder: String) -> int:
	var count: int = 0
	for file: String in DirAccess.get_files_at(folder):
		if file.get_extension() in ["gd", "tscn", "tres"]:
			count += 1
			if load(folder.path_join(file)) == null:
				printerr("Failed to load script or scene ", folder.path_join(file))
	for child: String in DirAccess.get_directories_at(folder):
		if not child.begins_with(".") and child != "addons":
			count += _load_folder(folder.path_join(child))
	return count
