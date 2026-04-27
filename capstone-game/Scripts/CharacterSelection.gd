extends Control

const GAME_SCENE := "res://Map1/World1.tscn"
const MAIN_MENU_SCENE := "res://scenes/MainMenu.tscn"




@onready var back_button: Button = $BackButton
@onready var start_game_btn:  Button      = _safe("%StartGame")
@onready var portrait:        TextureRect = _safe("%Portrait")
@onready var character_name:  Label       = _safe("%CharacterName")
@onready var class_and_level: Label       = _safe("%ClassAndLevel")
@onready var stat_magic:      Label       = _safe("%StatMagic")
@onready var stat_health:     Label       = _safe("%StatHealth")
@onready var stat_speed:      Label       = _safe("%StatSpeed")
@onready var stat_defense:    Label       = _safe("%StatDefense")

@onready var mage_card_name:   Label  = _safe("%MageCardName")
@onready var mage_card_status: Label  = _safe("%MageCardStatus")
@onready var mage_select_btn:  Button = _safe("%MageSelectBtn")

@onready var knight_unlock_cond:  Label       = _safe("%KnightUnlockCondition")
@onready var knight_progress_bar: ProgressBar = _safe("%KnightProgress")
@onready var knight_select_btn:   Button      = _safe("%KnightSelectBtn")

@export var mage_portrait:   Texture2D
@export var knight_portrait: Texture2D

const CHAR_DATA: Dictionary = {
	"mage": {
		"display_name": "Mage",
		"subtitle":     "Spellcaster",
		"magic":   5,
		"health":  4,
		"speed":   3,
		"defense": 2,
	},
	"knight": {
		"display_name": "KNIGHT",
		"subtitle":     "Melee Fighter",
		"magic":   1,
		"health":  5,
		"speed":   3,
		"defense": 5,
	},
}

var selected_character: String = "mage"

func _ready() -> void:
	MusicManager.play_title_music()
	selected_character = SaveManager.get_selected_character()
	if selected_character.is_empty() or not SaveManager.is_character_unlocked(selected_character):
		selected_character = "mage"
		SaveManager.set_selected_character(selected_character)

	if start_game_btn:
		start_game_btn.pressed.connect(_on_start_game_pressed)
		start_game_btn.grab_focus()
	else:
		push_error("CharacterSelection: StartGame button not found.")

	if mage_select_btn:
		mage_select_btn.pressed.connect(_on_mage_selected)
	if knight_select_btn:
		knight_select_btn.pressed.connect(_on_knight_selected)

	_refresh_ui()
	
	back_button.pressed.connect(_on_back_pressed)

func _on_back_pressed() -> void:
	print("Back pressed")  # for testing
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)
	
func _refresh_ui() -> void:
	_refresh_left_panel()
	_refresh_mage_card()
	_refresh_knight_card()
	_refresh_start_button()

func _refresh_left_panel() -> void:
	var data      = CHAR_DATA.get(selected_character, CHAR_DATA["mage"])
	var char_data = SaveManager.get_character_data(selected_character)
	var level: int = char_data.get("level", 1)

	if portrait:
		match selected_character:
			"knight": portrait.texture = knight_portrait
			_:        portrait.texture = mage_portrait

	if character_name:
		character_name.text = data["display_name"]

	if class_and_level:
		class_and_level.text = "%s  •  LEVEL %d" % [data["subtitle"], level]

	if stat_magic:   stat_magic.text   = _stars(data["magic"])
	if stat_health:  stat_health.text  = _stars(data["health"])
	if stat_speed:   stat_speed.text   = _stars(data["speed"])
	if stat_defense: stat_defense.text = _stars(data["defense"])

func _refresh_mage_card() -> void:
	var char_data   = SaveManager.get_character_data("mage")
	var level: int  = char_data.get("level", 1)
	var is_selected = selected_character == "mage"

	if mage_card_name:
		mage_card_name.text = "Mage"
	if mage_card_status:
		mage_card_status.text = "LEVEL %d" % level

	if mage_select_btn:
		if is_selected:
			mage_select_btn.text     = "✔  SELECTED"
			mage_select_btn.disabled = true
			mage_select_btn.modulate = Color(0.4, 1.0, 0.4)
		else:
			mage_select_btn.text     = "SELECT"
			mage_select_btn.disabled = false
			mage_select_btn.modulate = Color.WHITE

func _refresh_knight_card() -> void:
	var progress      = SaveManager.get_unlock_progress("knight")
	var unlocked: bool = progress.get("unlocked", false)
	var current: int   = progress.get("current",  0)
	var required: int  = progress.get("required", 3)
	var is_selected    = selected_character == "knight"

	if knight_progress_bar:
		knight_progress_bar.max_value = required
		knight_progress_bar.value     = current

	if unlocked:
		if knight_unlock_cond:
			knight_unlock_cond.text = "UNLOCKED"
		if knight_select_btn:
			if is_selected:
				knight_select_btn.text     = "✔  SELECTED"
				knight_select_btn.disabled = true
				knight_select_btn.modulate = Color(0.4, 1.0, 0.4)
			else:
				knight_select_btn.text     = "SELECT"
				knight_select_btn.disabled = false
				knight_select_btn.modulate = Color.WHITE
	else:
		if knight_unlock_cond:
			knight_unlock_cond.text = "%d / %d runs" % [current, required]
		if knight_select_btn:
			knight_select_btn.text     = "🔒  LOCKED"
			knight_select_btn.disabled = true
			knight_select_btn.modulate = Color(0.5, 0.5, 0.5)

func _refresh_start_button() -> void:
	if not start_game_btn:
		return
	match selected_character:
		"knight": start_game_btn.text = "PLAY AS KNIGHT"
		_:        start_game_btn.text = "START GAME"

func _on_mage_selected() -> void:
	_select("mage")

func _on_knight_selected() -> void:
	if not SaveManager.is_character_unlocked("knight"):
		return
	_select("knight")

func _select(class_id: String) -> void:
	selected_character = class_id
	SaveManager.set_selected_character(class_id)
	_refresh_ui()

func _on_start_game_pressed() -> void:
	SaveManager.set_selected_character(selected_character)
	if ResourceLoader.exists(GAME_SCENE):
		get_tree().change_scene_to_file(GAME_SCENE)
	else:
		push_warning("Game scene not found at: %s" % GAME_SCENE)

func _stars(count: int) -> String:
	count = clamp(count, 0, 5)
	return "★".repeat(count) + "☆".repeat(5 - count)

func _safe(unique_path: String) -> Node:
	var n = unique_path.trim_prefix("%")
	if has_node("%" + n):
		return get_node("%" + n)
	return null
