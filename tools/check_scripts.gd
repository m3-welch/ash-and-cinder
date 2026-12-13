extends Node
## Loads every project script so that any parse or type error (warnings are errors in this
## project) is printed and fails CI. Runs as a scene so the autoloads exist. Usage:
##   godot --headless --path . res://tools/check_scripts.tscn

const SCRIPT_ROOTS: Array[String] = [
	"res://core", "res://data", "res://input", "res://services", "res://tests", "res://tools"
]


func _ready() -> void:
	var failed: int = 0
	var count: int = 0
	for dir_path: String in SCRIPT_ROOTS:
		for path: String in _scripts_under(dir_path):
			count += 1
			var s: GDScript = load(path) as GDScript
			if s == null or not s.can_instantiate():
				failed += 1
				printerr("Script failed to load: %s" % path)
	print("check_scripts: %d scripts, %d failed" % [count, failed])
	get_tree().quit(1 if failed > 0 else 0)


func _scripts_under(dir_path: String) -> PackedStringArray:
	var out := PackedStringArray()
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return out
	for f: String in dir.get_files():
		if f.ends_with(".gd"):
			out.append(dir_path.path_join(f))
	for d: String in dir.get_directories():
		out.append_array(_scripts_under(dir_path.path_join(d)))
	return out
