extends Node

const SAVE_PATH: String = "user://save_data.json"

# All persistent data lives here
var data: Dictionary = {
	"settings": {
		"difficulty": "Normal",
		"master_volume": 1.0,
		"music_volume": 1.0,
		"sfx_volume": 1.0,
	}
}

func _ready() -> void:
	# Try to load existing save on startup
	load_data()


# ----------------- PUBLIC API -----------------

func save_data() -> void:
	# Writes `data` to disk as JSON
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("SaveManager: Could not open %s for writing" % SAVE_PATH)
		return

	var json_text: String = JSON.stringify(data)
	file.store_string(json_text)
	file.close()
	print("SaveManager: Data saved to ", SAVE_PATH)


func load_data() -> void:
	# Loads `data` from disk if file exists
	if not FileAccess.file_exists(SAVE_PATH):
		print("SaveManager: No save file, using defaults")
		return

	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		push_error("SaveManager: Could not open %s for reading" % SAVE_PATH)
		return

	var text: String = file.get_as_text()
	file.close()

	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) == TYPE_DICTIONARY:
		data = parsed
		print("SaveManager: Loaded data from ", SAVE_PATH)
	else:
		push_error("SaveManager: Save file corrupted, using defaults")


# Convenience helpers (optional but nice)

func get_settings() -> Dictionary:
	if not data.has("settings"):
		data["settings"] = {}
	return data["settings"] as Dictionary
