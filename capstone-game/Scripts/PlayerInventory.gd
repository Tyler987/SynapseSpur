# handles player item pickup, dropping and use with hotbar

extends Node

var player: CharacterBody3D
var hotbar: Control
var nearby_items: Array = []

@export var pickup_range: float = 4.0
@export var drop_force: float = 5.0
@export var drop_offset: Vector3 = Vector3(0, 0.5, 1.5)

@export var speed_boost_amount: float = 5.0
@export var speed_boost_duration: float = 5.0

var original_speed: float = 0.0
var original_sprint_speed: float = 0.0
var is_speed_boosted: bool = false

var pickup_item_scene = preload("res://scenes/items/PickupItem.tscn")

func _ready():
	player = get_parent()
	
	# check which speed property the player uses (just in case its changed)
	if "movement_speed" in player:
		original_speed = player.movement_speed
	elif "SPEED" in player:
		original_speed = player.SPEED
	elif "speed" in player:
		original_speed = player.speed
	else:
		original_speed = 5.0
		print("warning: could not find speed property on player")

	if "sprint_speed" in player:
		original_sprint_speed = player.sprint_speed
	else:
		original_sprint_speed = original_speed
	
	print("playerinventory: original speed stored: ", original_speed)
	
	player.add_to_group("player")
	
	# wait for scene to be ready before finding hotbar
	await get_tree().process_frame
	
	# try multiple ways to find the hotbar
	hotbar = get_node_or_null("/root/Main/UI/HotBar")
	if hotbar == null:
		hotbar = get_tree().get_first_node_in_group("hotbar")
	
	if hotbar == null:
		var root = get_tree().root
		hotbar = find_node_by_type(root, "HotBar")
	
	if hotbar == null:
		print("error: hotbar not found! check the path")
	else:
		print("playerinventory: hotbar found!")
		
		# add test item to first slot for testing
		var test_icon = load("res://Assets/Icons/speed_boost_icon.png")
		hotbar.add_item(0, "Speed Boost", test_icon, "speed_boost")
		print("test item added to slot 0")

# searches the scene tree for a node with matching name
func find_node_by_type(node: Node, node_name: String) -> Node:
	if node.name == node_name:
		return node
	for child in node.get_children():
		var result = find_node_by_type(child, node_name)
		if result:
			return result
	return null

# listens for pickup and drop and use item inputs
func _input(event):
	if event.is_action_pressed("pickup"):
		try_pickup()
	elif event.is_action_pressed("drop"):
		try_drop()
	elif event.is_action_pressed("use_item"):
		use_current_item()

func auto_pickup_item(item) -> bool:
	if hotbar == null:
		push_warning("playerinventory: hotbar reference missing during auto_pickup_item")
		return false
	if item == null or not is_instance_valid(item):
		return false
	
	var item_data = item.get_item_data()
	var slot = hotbar.get_next_empty_slot()
	
	if slot == -1:
		# hotbar full leave the item on the ground for now
		print("hotbar full, can't pick up ", item_data["name"])
		return false
	
	hotbar.add_item(slot, item_data["name"], item_data.get("icon"), item_data.get("type", ""))
	print("auto-picked up ", item_data["name"], " into slot ", slot)
	return true

# finds and picks up the closest item within range (manual pickup key)
func try_pickup():
	var items = get_tree().get_nodes_in_group("pickupable")
	var closest_item = null
	var closest_distance = pickup_range
	
	# Prefer items that are currently in their detection area (prompt is visible),
	# then fall back to raw distance for pickups without detection state.
	for item in items:
		var in_detection_area := false
		if "player_nearby" in item:
			in_detection_area = item.player_nearby
		
		var distance = player.global_position.distance_to(item.global_position)
		if in_detection_area and distance <= closest_distance:
			closest_item = item
			closest_distance = distance
		elif closest_item == null and distance <= closest_distance:
			closest_item = item
			closest_distance = distance
	
	if closest_item:
		var item_data = closest_item.get_item_data()
		
		# find an empty slot in hotbar
		var slot = hotbar.get_next_empty_slot()
		
		if slot != -1:
			# add item to hotbar
			hotbar.add_item(slot, item_data["name"], item_data.get("icon"), item_data.get("type", ""))
			
			# remove from world
			closest_item.pickup()
			
			print("picked up ", item_data["name"], " into slot ", slot)
		else:
			print("hotbar is full!")
	else:
		print("no items nearby to pick up")

# drops the currently selected item in front of the player
func try_drop():
	if hotbar == null:
		return
	
	var current_slot = hotbar.get_current_slot_index()
	var item_data = hotbar.get_current_item()
	
	if item_data == null:
		print("no item to drop")
		return
	
	# create new item instance
	var item = pickup_item_scene.instantiate()
	item.item_name = item_data["name"]
	item.item_type = item_data.get("type", "")
	if item_data.has("icon") and item_data["icon"] != null:
		item.item_icon = item_data["icon"]
	
	# add to scene
	var main_node = get_tree().root.get_node_or_null("Main")
	if main_node:
		main_node.add_child(item)
	else:
		get_tree().root.add_child(item)
		
	# position in front of player
	var drop_direction = -player.global_transform.basis.z
	var drop_position = player.global_position + drop_direction * -drop_offset.z + Vector3(0, drop_offset.y, 0)
	item.global_position = drop_position
	# throws it!
	if item is RigidBody3D:
		item.linear_velocity = drop_direction * drop_force + Vector3(0, 2, 0)
	
	# remove from hotbar
	hotbar.remove_item(current_slot)
	
	print("dropped ", item_data["name"])

# uses the currently selected item and applies its effect
func use_current_item():
	if hotbar == null:
		return
	
	var item_data = hotbar.get_current_item()
	
	if item_data == null:
		print("no item to use")
		return
	
	var item_type = item_data.get("type", "")
	var item_name = item_data["name"]
	
	print("using item: ", item_name, " (", item_type, ")")
	
	# apply different effects based on item type
	match item_type:
		"speed_boost":
			apply_speed_boost()
		"health_potion":
			apply_health_potion()
		"damage_boost":
			apply_damage_boost()
		_:
			print("unknown item type: ", item_type)
	
	# consume the item
	hotbar.remove_item(hotbar.get_current_slot_index())

# increases player movement speed temporarily
func apply_speed_boost():
	if is_speed_boosted:
		print("already have speed boost active!")
		return
	
	is_speed_boosted = true
	player.is_speed_boosted = true
	
	# boost the player's speed property
	if "movement_speed" in player:
		player.movement_speed += speed_boost_amount
		if "sprint_speed" in player:
			player.sprint_speed += speed_boost_amount
		print("speed boosted! new movement_speed: ", player.movement_speed)
	elif "SPEED" in player:
		player.SPEED += speed_boost_amount
		print("speed boosted! new speed: ", player.SPEED)
	elif "speed" in player:
		player.speed += speed_boost_amount
		print("speed boosted! new speed: ", player.speed)
	
	# wait then remove boost
	await get_tree().create_timer(speed_boost_duration).timeout
	remove_speed_boost()

# returns player speed back to normal
func remove_speed_boost():
	if not is_speed_boosted:
		return
	
	is_speed_boosted = false
	player.is_speed_boosted = false
	
	# restore original speed
	if "movement_speed" in player:
		player.movement_speed = original_speed
		if "sprint_speed" in player:
			player.sprint_speed = original_sprint_speed
		print("speed boost ended. movement_speed: ", player.movement_speed)
	elif "SPEED" in player:
		player.SPEED = original_speed
		print("speed boost ended. speed: ", player.SPEED)
	elif "speed" in player:
		player.speed = original_speed
		print("speed boost ended. speed: ", player.speed)

# restores player health by 50 points(future)
func apply_health_potion():
	if "current_health" in player and "max_health" in player:
		var heal_amount = 50
		player.current_health = min(player.current_health + heal_amount, player.max_health)
		print("health restored! current health: ", player.current_health)
	elif player.has_method("heal"):
		player.heal(50)

# increases player damage by 50% for 10 seconds(Future)
func apply_damage_boost():
	if player.has_method("apply_damage_boost"):
		player.apply_damage_boost(1.5, 10.0)
		print("damage boost applied!")
