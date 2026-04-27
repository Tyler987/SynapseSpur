extends "res://addons/gut/test.gd"

const SETTINGS_SCRIPT_PATH := "res://Scripts/Settings.gd"

var settings: Object

func before_each() -> void:
	assert_true(ResourceLoader.exists(SETTINGS_SCRIPT_PATH), "Settings.gd not found at: %s" % SETTINGS_SCRIPT_PATH)

	var settings_script: Script = load(SETTINGS_SCRIPT_PATH) as Script
	settings = settings_script.new()

func test_update_volume_label_formats_percent_correctly() -> void:
	var lbl := Label.new()

	# 0%
	settings._update_volume_label(lbl, 0.0)
	assert_eq(lbl.text, "0%")

	# 100%
	settings._update_volume_label(lbl, 1.0)
	assert_eq(lbl.text, "100%")

	# rounding checks
	settings._update_volume_label(lbl, 0.755) # 75.5 -> 76
	assert_eq(lbl.text, "76%")

	settings._update_volume_label(lbl, 0.754) # 75.4 -> 75
	assert_eq(lbl.text, "75%")

func test_update_volume_label_handles_null_label_safely() -> void:
	# Should not crash when label is null
	settings._update_volume_label(null, 0.5)
	assert_true(true)

func test_find_difficulty_index_returns_correct_index() -> void:
	var ob := OptionButton.new()
	ob.add_item("Easy")
	ob.add_item("Normal")
	ob.add_item("Hard")

	settings.difficulty_option = ob

	assert_eq(settings._find_difficulty_index("Easy"), 0)
	assert_eq(settings._find_difficulty_index("Normal"), 1)
	assert_eq(settings._find_difficulty_index("Hard"), 2)

func test_find_difficulty_index_returns_minus_one_when_missing() -> void:
	var ob := OptionButton.new()
	ob.add_item("Easy")
	ob.add_item("Normal")

	settings.difficulty_option = ob

	assert_eq(settings._find_difficulty_index("Impossible"), -1)

func test_should_show_action_hides_pickup_and_ui_actions() -> void:
	assert_false(settings._should_show_action(&"pickup"))
	assert_false(settings._should_show_action(&"ui_cancel"))
	assert_true(settings._should_show_action(&"shoot"))
