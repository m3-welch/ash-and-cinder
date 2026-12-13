class_name FakeSaveFs
extends SaveFs
## In-memory SaveFs that can fail at a chosen step, to test crash safety.

var files: Dictionary = {}
## One of "", "write", "copy", "rename".
var fail_on: String = ""


func exists(path: String) -> bool:
	return files.has(path)


func read(path: String) -> PackedByteArray:
	var b: PackedByteArray = files.get(path, PackedByteArray())
	return b


func write(path: String, bytes: PackedByteArray) -> Error:
	if fail_on == "write":
		files[path] = bytes.slice(0, bytes.size() >> 1)
		return ERR_FILE_CANT_WRITE
	files[path] = bytes.duplicate()
	return OK


func copy(from_path: String, to_path: String) -> Error:
	if fail_on == "copy" or not files.has(from_path):
		return ERR_FILE_CANT_WRITE
	var b: PackedByteArray = files[from_path]
	files[to_path] = b.duplicate()
	return OK


func rename(from_path: String, to_path: String) -> Error:
	if fail_on == "rename" or not files.has(from_path):
		return ERR_FILE_CANT_WRITE
	files[to_path] = files[from_path]
	files.erase(from_path)
	return OK


func remove(path: String) -> Error:
	files.erase(path)
	return OK


func ensure_dir(_dir_path: String) -> Error:
	return OK
