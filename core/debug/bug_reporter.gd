class_name BugReporter
extends RefCounted
## Writes playtest bug reports (PAT-RES-04) to user://bug_reports/<date-time>/:
## replay.json, log.txt (last 2 000 lines), previous.log (after an unclean exit),
## settings.json, screenshot.png (when a window exists) and build.json.
##
## session.lock marks a running session: if it is still there at start-up, the last session
## did not exit cleanly, and the overlay offers a report.

const REPORTS_DIR: String = "bug_reports"
const LOCK_FILE: String = "session.lock"
const LOG_LINES: int = 2000
const COMMIT_FILE: String = "res://build_commit.txt"

var root_dir: String = "user://"


func _init(p_root_dir: String = "user://") -> void:
	root_dir = p_root_dir


## Creates the lock. Returns true if a lock was already there (the last session did not exit
## cleanly).
func begin_session() -> bool:
	var path: String = root_dir.path_join(LOCK_FILE)
	var unclean: bool = FileAccess.file_exists(path)
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(Time.get_datetime_string_from_system(true))
		f.close()
	return unclean


## Removes the lock on a clean exit.
func end_session() -> void:
	var path: String = root_dir.path_join(LOCK_FILE)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


## Writes a report and returns its folder, or "" on failure.
func write_report(
	replay: Dictionary,
	settings: Dictionary,
	screenshot: Image = null,
	include_previous_log: bool = false,
	folder_name: String = ""
) -> String:
	var stamp: String = folder_name
	if stamp.is_empty():
		stamp = Time.get_datetime_string_from_system(false).replace(":", "-").replace("T", "_")
	var folder: String = root_dir.path_join(REPORTS_DIR).path_join(stamp)
	if DirAccess.make_dir_recursive_absolute(folder) != OK:
		printerr("BugReporter: cannot create %s" % folder)
		return ""
	var ok: bool = true
	if not replay.is_empty():
		ok = _write(folder.path_join("replay.json"), JSON.stringify(replay)) and ok
	ok = _write(folder.path_join("settings.json"), JSON.stringify(settings, "\t", true)) and ok
	ok = _write(folder.path_join("build.json"), JSON.stringify(build_info(), "\t", true)) and ok
	ok = (
		_write(folder.path_join("log.txt"), "\n".join(log_tail(current_log_path(), LOG_LINES)))
		and ok
	)
	if include_previous_log:
		var prev: String = previous_log_path()
		if not prev.is_empty():
			ok = (
				_write(folder.path_join("previous.log"), "\n".join(log_tail(prev, LOG_LINES)))
				and ok
			)
	if screenshot != null and not screenshot.is_empty():
		ok = screenshot.save_png(folder.path_join("screenshot.png")) == OK and ok
	return folder if ok else ""


static func build_info() -> Dictionary:
	var commit: String = "unknown"
	if FileAccess.file_exists(COMMIT_FILE):
		commit = FileAccess.get_file_as_string(COMMIT_FILE).strip_edges()
	return {
		"version": str(ProjectSettings.get_setting("application/config/version", "")),
		"commit": commit,
		"engine": Engine.get_version_info().get("string", ""),
		"os": OS.get_name(),
		"debug_build": OS.is_debug_build(),
		"playtest": OS.has_feature("playtest"),
	}


static func current_log_path() -> String:
	return str(ProjectSettings.get_setting("debug/file_logging/log_path", "user://logs/godot.log"))


## Newest rotated log other than the current one, or "".
static func previous_log_path() -> String:
	var current: String = current_log_path()
	var dir_path: String = current.get_base_dir()
	var best: String = ""
	var best_time: int = -1
	for name: String in DirAccess.get_files_at(dir_path):
		var path: String = dir_path.path_join(name)
		if path == current or not name.ends_with(".log"):
			continue
		var t: int = FileAccess.get_modified_time(path)
		if t > best_time:
			best_time = t
			best = path
	return best


## The last [param lines] lines of a text file.
static func log_tail(path: String, lines: int) -> PackedStringArray:
	if not FileAccess.file_exists(path):
		return PackedStringArray()
	var all: PackedStringArray = FileAccess.get_file_as_string(path).split("\n")
	var start: int = maxi(0, all.size() - lines)
	return all.slice(start)


static func _write(path: String, text: String) -> bool:
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		printerr("BugReporter: cannot write %s" % path)
		return false
	f.store_string(text)
	f.close()
	return true
