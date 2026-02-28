# manages all persistent save data including character progression, currency, and stats

extends Node

const SAVE_PATH: String = "user://save_data.json"

var data: Dictionary = {
	"settings": {
		"difficulty": "Normal",
		"master_volume": 1.0,
		"music_volume": 1.0,
		"sfx_volume": 1.0,
	},
	"meta_progress": {
		"total_currency": 0,
		"lifetime_experience": 0,
		"total_playtime_seconds": 0.0,
		"runs_completed": 0,
		"runs_failed": 0,
	},
	"characters": {
		"mage": {
			"unlocked": true,
			"level": 1,
			"experience": 0,
			"experience_to_next_level": 100,
			"times_played": 0,
			"best_wave": 0,
			"stat_bonuses": {
				"max_health": 0,
				"max_mana": 0,
				"max_stamina": 0,
				"base_damage": 0.0,
				"crit_chance": 0.0,
				"movement_speed": 0.0,
			}
		},
		"warrior": {
			"unlocked": false,
			"unlock_cost": 500,
			"level": 1,
			"experience": 0,
			"experience_to_next_level": 100,
			"times_played": 0,
			"best_wave": 0,
			"stat_bonuses": {
				"max_health": 20,
				"max_mana": -5,
				"max_stamina": 10,
				"base_damage": 5.0,
				"crit_chance": 0.0,
				"movement_speed": -0.5,
			}
		},
		"archer": {
			"unlocked": false,
			"unlock_cost": 500,
			"level": 1,
			"experience": 0,
			"experience_to_next_level": 100,
			"times_played": 0,
			"best_wave": 0,
			"stat_bonuses": {
				"max_health": -10,
				"max_mana": 0,
				"max_stamina": 15,
				"base_damage": 0.0,
				"crit_chance": 5.0,
				"movement_speed": 1.0,
			}
		},
	},
	"unlocks": {
		"projectiles": ["res://scenes/Projectiles/fireball/fireballProjectile.tscn"],
		"abilities": [],
		"perks": [],
	},
	"statistics": {
		"highest_wave_reached": 0,
		"total_enemies_killed": 0,
		"total_damage_dealt": 0.0,
		"total_damage_taken": 0.0,
		"total_deaths": 0,
		"bosses_defeated": 0,
	},
	"achievements": {
		"first_boss_defeated": false,
		"reached_wave_10": false,
		"reached_wave_20": false,
		"unlock_all_characters": false,
		"max_level_character": false,
	},
	"selected_character": "mage",
}

var session_start_time: float = 0.0

# loads save data and starts tracking playtime
func _ready() -> void:
	load_data()
	session_start_time = Time.get_ticks_msec() / 1000.0
	print("save file location: ", get_actual_save_path())

# saves data when game is closing
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_update_playtime()
		save_data()

# writes all game data to a json file
func save_data() -> void:
	_update_playtime()
	
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("savemanager: could not open %s for writing" % SAVE_PATH)
		return
	
	# convert data to formatted json text
	var json_text: String = JSON.stringify(data, "\t")
	file.store_string(json_text)
	file.close()
	print("savemanager: data saved to ", SAVE_PATH)

# reads game data from json file if it exists
func load_data() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		print("savemanager: no save file, using defaults")
		return
	
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		push_error("savemanager: could not open %s for reading" % SAVE_PATH)
		return
	
	var text: String = file.get_as_text()
	file.close()
	
	# parse json and merge with defaults
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) == TYPE_DICTIONARY:
		_merge_data(parsed)
		print("savemanager: loaded data from ", SAVE_PATH)
	else:
		push_error("savemanager: save file corrupted, using defaults")

# combines loaded save data with default structure
func _merge_data(loaded: Dictionary) -> void:
	for key in data.keys():
		if loaded.has(key):
			if typeof(data[key]) == TYPE_DICTIONARY and typeof(loaded[key]) == TYPE_DICTIONARY:
				_merge_dictionary(data[key], loaded[key])
			else:
				data[key] = loaded[key]

#merges two dictionaries together
func _merge_dictionary(target: Dictionary, source: Dictionary) -> void:
	for key in source.keys():
		if target.has(key):
			if typeof(target[key]) == TYPE_DICTIONARY and typeof(source[key]) == TYPE_DICTIONARY:
				_merge_dictionary(target[key], source[key])
			else:
				target[key] = source[key]
		else:
			target[key] = source[key]

# returns the actual file path where saves are stored
func get_actual_save_path() -> String:
	return ProjectSettings.globalize_path(SAVE_PATH)

# wipes all progress but keeps settings
func reset_all_progress() -> void:
	var saved_settings = data["settings"].duplicate(true)
	_ready()
	data["settings"] = saved_settings
	save_data()

# gets all data for a specific character
func get_character_data(character_id: String) -> Dictionary:
	if data["characters"].has(character_id):
		return data["characters"][character_id]
	return {}

# returns the full character roster
func get_all_characters() -> Dictionary:
	return data["characters"]

# checks if a character has been unlocked yet
func is_character_unlocked(character_id: String) -> bool:
	var char_data = get_character_data(character_id)
	return char_data.get("unlocked", false)

# spends currency to unlock a new character
func unlock_character(character_id: String) -> bool:
	var char_data = get_character_data(character_id)
	if char_data.is_empty():
		return false
	
	if char_data.get("unlocked", false):
		print("character already unlocked: ", character_id)
		return false
	
	var cost = char_data.get("unlock_cost", 0)
	var currency = data["meta_progress"]["total_currency"]
	
	# check if player has enough money
	if currency < cost:
		print("not enough currency! need %d, have %d" % [cost, currency])
		return false
	
	# deduct cost and unlock
	data["meta_progress"]["total_currency"] -= cost
	char_data["unlocked"] = true
	save_data()
	print("character unlocked: ", character_id)
	
	# check for achievement
	if _check_all_characters_unlocked():
		unlock_achievement("unlock_all_characters")
	
	return true

# checks if every character has been unlocked
func _check_all_characters_unlocked() -> bool:
	for char_id in data["characters"]:
		if not data["characters"][char_id].get("unlocked", false):
			return false
	return true

# sets which character the player wants to use
func select_character(character_id: String) -> bool:
	if not is_character_unlocked(character_id):
		print("cannot select locked character: ", character_id)
		return false
	
	data["selected_character"] = character_id
	save_data()
	print("selected character: ", character_id)
	return true

# returns which character is currently selected
func get_selected_character() -> String:
	return data.get("selected_character", "mage")

# adds xp to a character and handles level ups
func add_character_experience(character_id: String, amount: int) -> Dictionary:
	var char_data = get_character_data(character_id)
	if char_data.is_empty():
		return {"leveled_up": false, "new_level": 1, "levels_gained": 0}
	
	char_data["experience"] += amount
	data["meta_progress"]["lifetime_experience"] += amount
	
	# process multiple level ups if enough xp
	var levels_gained = 0
	while char_data["experience"] >= char_data["experience_to_next_level"]:
		char_data["experience"] -= char_data["experience_to_next_level"]
		char_data["level"] += 1
		levels_gained += 1
		
		# calculate next level requirement and apply bonuses
		char_data["experience_to_next_level"] = _calculate_xp_for_level(char_data["level"])
		_apply_level_up_bonuses(char_data)
		
		print("character %s leveled up to %d!" % [character_id, char_data["level"]])
	
	if levels_gained > 0:
		save_data()
		
		# check for max level achievement
		if char_data["level"] >= 20:
			unlock_achievement("max_level_character")
	
	return {
		"leveled_up": levels_gained > 0,
		"new_level": char_data["level"],
		"levels_gained": levels_gained
	}

# calculates how much xp is needed for next level
func _calculate_xp_for_level(level: int) -> int:
	return int(100 * pow(1.15, level - 1))
# increases character stats when they level up
func _apply_level_up_bonuses(char_data: Dictionary) -> void:
	var bonuses = char_data.get("stat_bonuses", {})
	bonuses["max_health"] = bonuses.get("max_health", 0) + 10
	bonuses["max_mana"] = bonuses.get("max_mana", 0) + 1
	bonuses["max_stamina"] = bonuses.get("max_stamina", 0) + 5
	bonuses["base_damage"] = bonuses.get("base_damage", 0.0) + 0.5

# saves all progress after a run
func complete_run(character_id: String, wave_reached: int, currency_earned: int, xp_earned: int, enemies_killed: int, damage_dealt: float, damage_taken: float, bosses_killed: int = 0) -> void:
	var char_data = get_character_data(character_id)
	if not char_data.is_empty():
		char_data["times_played"] += 1
		# update personal best
		if wave_reached > char_data.get("best_wave", 0):
			char_data["best_wave"] = wave_reached
		
		add_character_experience(character_id, xp_earned)
	
	# update progression
	var meta = data["meta_progress"]
	meta["total_currency"] += currency_earned
	meta["runs_completed"] += 1
	
	# update lifetime stats
	var stats = data["statistics"]
	if wave_reached > stats["highest_wave_reached"]:
		stats["highest_wave_reached"] = wave_reached
	stats["total_enemies_killed"] += enemies_killed
	stats["total_damage_dealt"] += damage_dealt
	stats["total_damage_taken"] += damage_taken
	stats["bosses_defeated"] += bosses_killed
	
	# check for achievements
	if wave_reached >= 10:
		unlock_achievement("reached_wave_10")
	if wave_reached >= 20:
		unlock_achievement("reached_wave_20")
	if bosses_killed > 0:
		unlock_achievement("first_boss_defeated")
	
	save_data()
	print("run completed! currency: +%d, xp: +%d, wave: %d" % [currency_earned, xp_earned, wave_reached])

# tracks when a run fails
func fail_run() -> void:
	data["meta_progress"]["runs_failed"] += 1
	data["statistics"]["total_deaths"] += 1
	save_data()

# marks an achievement as completed
func unlock_achievement(achievement_name: String) -> bool:
	var achievements = data["achievements"]
	if achievements.has(achievement_name):
		if not achievements[achievement_name]:
			achievements[achievement_name] = true
			save_data()
			print("achievement unlocked: ", achievement_name)
			return true
	return false

# increases a statistic by a given amount
func increment_stat(stat_name: String, amount: float = 1.0) -> void:
	var stats = data["statistics"]
	if stats.has(stat_name):
		stats[stat_name] += amount

# adds time played this session to total playtime
func _update_playtime() -> void:
	var current_time = Time.get_ticks_msec() / 1000.0
	var session_duration = current_time - session_start_time
	data["meta_progress"]["total_playtime_seconds"] += session_duration
	session_start_time = current_time

# returns total playtime as a formatted string
func get_playtime_formatted() -> String:
	var total_seconds: float = data["meta_progress"]["total_playtime_seconds"]
	var hours = int(total_seconds / 3600)
	var minutes = int((total_seconds - hours * 3600) / 60)
	var seconds = int(total_seconds - hours * 3600 - minutes * 60)
	return "%02d:%02d:%02d" % [hours, minutes, seconds]

# returns how much currency the player has
func get_currency() -> int:
	return data["meta_progress"]["total_currency"]

# removes currency if player has enough
func spend_currency(amount: int) -> bool:
	if data["meta_progress"]["total_currency"] >= amount:
		data["meta_progress"]["total_currency"] -= amount
		save_data()
		return true
	return false

# returns all game settings
func get_settings() -> Dictionary:
	if not data.has("settings"):
		data["settings"] = {}
	return data["settings"] as Dictionary
