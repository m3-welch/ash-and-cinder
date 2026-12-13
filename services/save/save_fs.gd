class_name SaveFs
extends RefCounted
## The file operations saving needs, behind one seam so tests can inject failures at each
## step (U1-NFR-REL-01). This is the real implementation, on Godot's file API.


func exists(path: String) -> bool:
	return FileAccess.file_exists(path)


## File contents, or an empty array when the file is missing or unreadable.
func read(path: String) -> PackedByteArray:
	if not FileAccess.file_exists(path):
		return PackedByteArray()
	return FileAccess.get_file_as_bytes(path)


## Writes, flushes and closes.
func write(path: String, bytes: PackedByteArray) -> Error:
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_buffer(bytes)
	f.flush()
	var err: Error = f.get_error()
	f.close()
	return err


func copy(from_path: String, to_path: String) -> Error:
	return DirAccess.copy_absolute(from_path, to_path)


## Replaces [param to_path] in one step (rename(2) on Linux and the Steam Deck).
func rename(from_path: String, to_path: String) -> Error:
	return DirAccess.rename_absolute(from_path, to_path)


func remove(path: String) -> Error:
	if not FileAccess.file_exists(path):
		return OK
	return DirAccess.remove_absolute(path)


func ensure_dir(dir_path: String) -> Error:
	if DirAccess.dir_exists_absolute(dir_path):
		return OK
	return DirAccess.make_dir_recursive_absolute(dir_path)
