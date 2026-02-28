# manages the player's hotbar ui with 5 slots for items and visual feedback

extends Control

@export var slot_count: int = 5
@export var selected_color: Color = Color(1, 1, 0, 0.8)
@export var normal_color: Color = Color(0.3, 0.3, 0.3, 0.8)
@export var empty_color: Color = Color(0.15, 0.15, 0.15, 0.8)

var current_slot: int = 0
var slots: Array = []
var slot_textures: Array = []
var items: Array = []

# sets up all slots and their textures on start
func _ready():
	# get references to all slot panels
	var container = $HBoxContainer
	for i in range(slot_count):
		var slot = container.get_child(i)
		slots.append(slot)
		
		# grab the icon display for this slot
		var texture_rect = slot.get_child(0)
		slot_textures.append(texture_rect)
		
		# make empty slots darker
		slot.self_modulate = empty_color
	
	# fill items array with nulls
	items.resize(slot_count)
	for i in range(slot_count):
		items[i] = null
	
	# start with one speed boost for testing
	add_item(0, "Speed Boost", null, "speed_boost")
	
	# highlight the first slot
	update_selection()
	
	print("hotbar initialized with ", slot_count, " slots")

# handles mouse wheel scrolling and number key selection
func _input(event):
	if event is InputEventMouseButton:
		if event.pressed:
			if event.button_index == MOUSE_BUTTON_WHEEL_UP:
				scroll_hotbar(-1)
			elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				scroll_hotbar(1)
	
	# number keys 1-5 select slots directly
	if event is InputEventKey and event.pressed:
		if event.keycode >= KEY_1 and event.keycode <= KEY_5:
			var slot_num = event.keycode - KEY_1
			if slot_num < slot_count:
				current_slot = slot_num
				update_selection()

# moves selection left or right through slots
func scroll_hotbar(direction: int):
	current_slot = (current_slot + direction) % slot_count
	# wrap around to end if going below 0
	if current_slot < 0:
		current_slot = slot_count - 1
	update_selection()
	print("selected slot: ", current_slot)

# updates visual colors for all slots based on selection and for items.
func update_selection():
	for i in range(slots.size()):
		if i == current_slot:
			# bright yellow for selected slot
			slots[i].self_modulate = selected_color
		else:
			# different colors for filled vs empty
			if items[i] != null:
				slots[i].self_modulate = normal_color
			else:
				slots[i].self_modulate = empty_color

# puts an item into a specific slot with optional icon
func add_item(slot_index: int, item_name: String, item_texture: Texture2D = null, item_type: String = ""):
	if slot_index >= 0 and slot_index < slot_count:
		# save item data as dictionary
		items[slot_index] = {
			"name": item_name,
			"type": item_type,
			"icon": item_texture
		}
		# show the icon if provided
		if item_texture != null:
			slot_textures[slot_index].texture = item_texture
		
		# update color unless it's the selected slot
		if slot_index != current_slot:
			slots[slot_index].self_modulate = normal_color
		
		print("added ", item_name, " to slot ", slot_index)
# clears an item from a slot
func remove_item(slot_index: int):
	if slot_index >= 0 and slot_index < slot_count:
		items[slot_index] = null
		slot_textures[slot_index].texture = null
		
		# make slot darker to show it's empty
		if slot_index != current_slot:
			slots[slot_index].self_modulate = empty_color
		
		print("removed item from slot ", slot_index)

# returns the currently selected item's data
func get_current_item():
	return items[current_slot]

# gets the name of the current item
func get_current_item_name() -> String:
	if items[current_slot] != null:
		return items[current_slot]["name"]
	return ""

# gets the type of the current item
func get_current_item_type() -> String:
	if items[current_slot] != null:
		return items[current_slot]["type"]
	return ""

# returns which slot is currently selected
func get_current_slot_index() -> int:
	return current_slot

# checks if a specific slot has an item in it
func has_item(slot_index: int) -> bool:
	if slot_index >= 0 and slot_index < slot_count:
		return items[slot_index] != null
	return false

# finds the first available empty slot or returns -1 if full
func get_next_empty_slot() -> int:
	for i in range(items.size()):
		if items[i] == null:
			return i
	return -1
