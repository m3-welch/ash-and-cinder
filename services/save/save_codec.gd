class_name SaveCodec
extends RefCounted
## Pure encode and decode of the profile file (SVC-04; BR-SAVE-01, 02, 04, 07 to 09).
##
## File layout, one line of canonical JSON:
##   {"magic":"ASHC","format_version":N,"checksum":"<sha256 hex>","data":<data>}
## where <data> is the profile as JSON with sorted keys, and the checksum is SHA-256 of
## exactly that <data> text. The checksum catches accidental damage only; editing your own
## save is allowed (NFR Q7). Only JSON is parsed: never str_to_var or resources, so a crafted
## file cannot run code (U1-NFR-SEC-02).

const MAGIC: String = "ASHC"
const CURRENT_VERSION: int = 1
const DATA_MARKER: String = "\"data\":"


static func encode(profile: ProfileData) -> PackedByteArray:
	var data_text: String = JSON.stringify(profile.to_dict(), "", true)
	var text: String = (
		'{"magic":"%s","format_version":%d,"checksum":"%s",%s%s}'
		% [MAGIC, CURRENT_VERSION, data_text.sha256_text(), DATA_MARKER, data_text]
	)
	return text.to_utf8_buffer()


## Migrations: version n -> Callable(data: Dictionary) -> Dictionary of version n + 1.
## Version 1 is the first format, so there are none yet.
static func default_migrations() -> Dictionary:
	return {}


static func decode(
	bytes: PackedByteArray,
	migrations: Dictionary = default_migrations(),
	current_version: int = CURRENT_VERSION
) -> SaveLoadResult:
	if bytes.is_empty():
		return SaveLoadResult.make(SaveLoadResult.Status.DAMAGED, "empty file")
	if not is_valid_utf8(bytes):
		return SaveLoadResult.make(SaveLoadResult.Status.DAMAGED, "not UTF-8 text")
	var text: String = bytes.get_string_from_utf8()
	var json := JSON.new()
	if json.parse(text) != OK or not json.data is Dictionary:
		return SaveLoadResult.make(SaveLoadResult.Status.DAMAGED, "not a JSON object")
	var root: Dictionary = json.data
	if root.get("magic") != MAGIC:
		return SaveLoadResult.make(SaveLoadResult.Status.DAMAGED, "wrong magic")
	var version: int = _whole_number(root.get("format_version"))
	if version < 1:
		return SaveLoadResult.make(SaveLoadResult.Status.DAMAGED, "bad format_version")
	var checksum: Variant = root.get("checksum")
	var data: Variant = root.get("data")
	if not checksum is String or not data is Dictionary:
		return SaveLoadResult.make(SaveLoadResult.Status.DAMAGED, "missing fields")
	var raw: String = _raw_data_text(text)
	if raw.is_empty() or raw.sha256_text() != checksum:
		return SaveLoadResult.make(SaveLoadResult.Status.DAMAGED, "checksum mismatch")
	if version > current_version:
		var too_new := SaveLoadResult.make(SaveLoadResult.Status.TOO_NEW, "newer format")
		too_new.file_version = version
		return too_new
	var migrated: Dictionary = data
	var v: int = version
	while v < current_version:
		if not migrations.has(v):
			return SaveLoadResult.make(SaveLoadResult.Status.DAMAGED, "no migration from %d" % v)
		var step: Callable = migrations[v]
		var next: Variant = step.call(migrated)
		if not next is Dictionary:
			return SaveLoadResult.make(SaveLoadResult.Status.DAMAGED, "migration %d failed" % v)
		migrated = next
		v += 1
	var counts: Array = []
	var result := SaveLoadResult.make(SaveLoadResult.Status.OK)
	result.profile = ProfileData.from_dict(migrated, counts)
	result.repaired_values = counts[0]
	result.file_version = version
	return result


## The exact text of the "data" value, as written by encode().
static func _raw_data_text(text: String) -> String:
	var at: int = text.find(DATA_MARKER)
	if at < 0 or not text.ends_with("}"):
		return ""
	var start: int = at + DATA_MARKER.length()
	return text.substr(start, text.length() - start - 1)


static func _whole_number(v: Variant) -> int:
	if v is int:
		return v
	if v is float:
		var f: float = v
		if f == roundf(f) and absf(f) < 1e9:
			return roundi(f)
	return 0


## Strict UTF-8 check, so damaged bytes are rejected without engine decoding errors.
static func is_valid_utf8(bytes: PackedByteArray) -> bool:
	var i: int = 0
	var n: int = bytes.size()
	while i < n:
		var b: int = bytes[i]
		var extra: int = 0
		var min_cp: int = 0
		var cp: int = 0
		if b < 0x80:
			i += 1
			continue
		if b >= 0xC2 and b <= 0xDF:
			extra = 1
			min_cp = 0x80
			cp = b & 0x1F
		elif b >= 0xE0 and b <= 0xEF:
			extra = 2
			min_cp = 0x800
			cp = b & 0x0F
		elif b >= 0xF0 and b <= 0xF4:
			extra = 3
			min_cp = 0x10000
			cp = b & 0x07
		else:
			return false
		if i + extra >= n:
			return false
		for k: int in range(1, extra + 1):
			var c: int = bytes[i + k]
			if (c & 0xC0) != 0x80:
				return false
			cp = (cp << 6) | (c & 0x3F)
		if cp < min_cp or cp > 0x10FFFF or (cp >= 0xD800 and cp <= 0xDFFF):
			return false
		i += extra + 1
	return true
