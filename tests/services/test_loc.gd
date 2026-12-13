extends GdUnitTestSuite
## Localisation table and lookups (SVC-05, BR-SET-05).


func test_keys_translate_to_english() -> void:
	assert_str(Loc.t("pause.heading")).is_equal("Paused")
	assert_str(Loc.t("pause.disconnected", {"n": 3})).is_equal("Player 3: reconnect a controller")


func test_every_notice_key_exists() -> void:
	for key: String in [
		SaveLoadResult.NOTICE_DAMAGED,
		SaveLoadResult.NOTICE_TOO_NEW,
		SaveLoadResult.NOTICE_WRITE_FAILED
	]:
		assert_bool(Loc.has_key(key)).override_failure_message("missing " + key).is_true()


func test_text_with_commas_is_read_whole() -> void:
	assert_str(Loc.t("notice.save_damaged")).contains("A copy was kept, and")
