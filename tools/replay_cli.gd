extends SceneTree
## Replays a bug report headless: godot --headless -s res://tools/replay_cli.gd -- <folder>
## Prints the state hash every 60 ticks and whether every recorded hash matched.


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.is_empty():
		printerr("usage: tools/replay.sh <bug report folder or replay.json>")
		quit(2)
		return
	var path: String = args[0]
	if DirAccess.dir_exists_absolute(path):
		path = path.path_join("replay.json")
	if not FileAccess.file_exists(path):
		printerr("replay: no file at %s" % path)
		quit(2)
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		printerr("replay: %s is not a replay" % path)
		quit(2)
		return
	var replay: Dictionary = parsed
	var err: String = ReplayRecorder.play(
		replay,
		func(t: int, h: int) -> void:
			print("tick %6d  hash %s" % [t, String.num_uint64(h, 16).lpad(16, "0")])
	)
	if err.is_empty():
		print("replay: all recorded hashes match")
		quit(0)
	else:
		printerr("replay: %s" % err)
		quit(1)
