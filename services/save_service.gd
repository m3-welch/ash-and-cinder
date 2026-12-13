extends Node
## SaveService (SVC-04, autoload): loads and saves the profile (PAT-RES-01, PAT-RES-02).
##
## Load order: profile.save, then profile.save.bak, then defaults. A rejected main file is
## copied to profile.save.damaged (replacing any earlier copy) before falling back, and the
## title screen shows a notice (BR-SAVE-07, BR-SAVE-08). Saves run on the main thread at safe
## moments only (NFR design Q4); a "saving" indicator shows for at least half a second.

signal saving_started
signal saving_finished(ok: bool)
signal notice(key: String)

const FILE_NAME: String = "profile.save"
const DAMAGED_SUFFIX: String = ".damaged"

var fs: SaveFs = SaveFs.new()
## Folder holding the profile; tests point this at their own folder.
var dir_path: String = "user://"
var profile: ProfileData = ProfileData.defaults()
var last_load: SaveLoadResult = null


func profile_path() -> String:
	return dir_path.path_join(FILE_NAME)


func backup_path() -> String:
	return profile_path() + SaveWriter.BAK_SUFFIX


func damaged_path() -> String:
	return profile_path() + DAMAGED_SUFFIX


## Reads the profile and makes it current. Never fails: problems fall back to the backup or
## defaults, with a notice key in the result.
func load_profile() -> SaveLoadResult:
	var result: SaveLoadResult = _load()
	profile = result.profile
	last_load = result
	if not result.reason.is_empty():
		print("SaveService: %s (%s)" % [SaveLoadResult.Status.keys()[result.status], result.reason])
	return result


func _load() -> SaveLoadResult:
	var main_path: String = profile_path()
	if not fs.exists(main_path):
		var bak_only: SaveLoadResult = _decode_file(backup_path())
		if bak_only.status == SaveLoadResult.Status.OK:
			bak_only.from_backup = true
			return bak_only
		return SaveLoadResult.make(SaveLoadResult.Status.MISSING)
	var main: SaveLoadResult = _decode_file(main_path)
	if main.status == SaveLoadResult.Status.OK:
		return main
	fs.remove(damaged_path())
	fs.copy(main_path, damaged_path())
	main.notice_key = (
		SaveLoadResult.NOTICE_TOO_NEW
		if main.status == SaveLoadResult.Status.TOO_NEW
		else SaveLoadResult.NOTICE_DAMAGED
	)
	var bak: SaveLoadResult = _decode_file(backup_path())
	if bak.status == SaveLoadResult.Status.OK:
		main.profile = bak.profile
		main.from_backup = true
	else:
		main.profile = ProfileData.defaults()
	return main


func _decode_file(path: String) -> SaveLoadResult:
	if not fs.exists(path):
		return SaveLoadResult.make(SaveLoadResult.Status.MISSING)
	return SaveCodec.decode(fs.read(path))


## Writes [param p] crash-safely. On failure the old file stays and a notice is raised.
func save_profile(p: ProfileData) -> Error:
	saving_started.emit()
	fs.ensure_dir(dir_path)
	var err: Error = SaveWriter.write(fs, profile_path(), SaveCodec.encode(p))
	if err != OK:
		printerr("SaveService: write failed (%s)" % error_string(err))
		notice.emit(SaveLoadResult.NOTICE_WRITE_FAILED)
	saving_finished.emit(err == OK)
	return err


func save_current() -> Error:
	return save_profile(profile)
