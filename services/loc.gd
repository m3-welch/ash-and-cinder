class_name Loc
extends RefCounted
## Localisation (SVC-05). All player-facing text comes from translation keys (BR-SET-05,
## NFR-L10N-01). The table is a plain CSV (keys, then one column per locale), kept as text in
## the repository and the export, and loaded into Godot's TranslationServer at boot.

const TABLE_PATH: String = "res://locale/strings.csv"

static var _loaded: bool = false
static var _keys: Dictionary = {}


## Loads the table once. Safe to call again.
static func load_tables(locale: String = "en") -> void:
	if _loaded:
		TranslationServer.set_locale(locale)
		return
	var f: FileAccess = FileAccess.open(TABLE_PATH, FileAccess.READ)
	if f == null:
		printerr("Loc: cannot open %s" % TABLE_PATH)
		return
	var header: PackedStringArray = f.get_csv_line()
	var translations: Array[Translation] = []
	for col: int in range(1, header.size()):
		var tr_table := Translation.new()
		tr_table.locale = header[col]
		translations.append(tr_table)
	while not f.eof_reached():
		var row: PackedStringArray = f.get_csv_line()
		if row.size() < 2 or row[0].is_empty():
			continue
		_keys[row[0]] = true
		for col: int in range(1, mini(row.size(), header.size())):
			translations[col - 1].add_message(row[0], row[col])
	for tr_table: Translation in translations:
		TranslationServer.add_translation(tr_table)
	TranslationServer.set_locale(locale)
	_loaded = true


static func has_key(key: String) -> bool:
	load_tables()
	return _keys.has(key)


## Translated text for [param key], with {name} placeholders filled from [param args].
static func t(key: String, args: Dictionary = {}) -> String:
	load_tables()
	var text: String = String(TranslationServer.translate(key))
	return text.format(args) if not args.is_empty() else text
