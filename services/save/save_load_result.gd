class_name SaveLoadResult
extends RefCounted
## Outcome of reading a profile (domain-entities §3).

enum Status { OK, MISSING, DAMAGED, TOO_NEW }

const NOTICE_DAMAGED: String = "notice.save_damaged"
const NOTICE_TOO_NEW: String = "notice.save_too_new"
const NOTICE_WRITE_FAILED: String = "notice.save_write_failed"

var status: Status = Status.OK
var profile: ProfileData = ProfileData.defaults()
## Translation key of the notice to show at the title screen, or "".
var notice_key: String = ""
## Individual values replaced by defaults while loading (BR-SAVE-09).
var repaired_values: int = 0
## True when the main file was rejected and the backup was loaded instead.
var from_backup: bool = false
## Format version found in the file (0 when unreadable).
var file_version: int = 0
## Why the file was rejected, for logs and tests.
var reason: String = ""


static func make(p_status: Status, p_reason: String = "") -> SaveLoadResult:
	var r := SaveLoadResult.new()
	r.status = p_status
	r.reason = p_reason
	return r
