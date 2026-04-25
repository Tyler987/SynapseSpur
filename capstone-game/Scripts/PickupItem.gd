# a pickup item the player auto-grabs by walking near it

extends RigidBody3D

@export var item_name: String = "Speed Boost"
@export var item_icon: Texture2D
@export var item_type: String = "speed_boost"

# how fast the item flies toward the player once magnet kicks in
@export var magnet_speed: float = 14.0
# distance at which the auto-pickup actually fires
@export var pickup_distance: float = 0.6
# brief delay after spawn so chest's outward toss isn't interrupted
@export var pickup_delay: float = 0.25

var player_nearby: bool = false
var player_ref: Node = null
var is_collected: bool = false
var can_pickup: bool = false
var magnet_active: bool = false

# sets up collision detection and adds to pickupable group
func _ready():
	# keep pickups stationary so character collisions cant push them around
	gravity_scale = 0.0
	freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	freeze = true
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	
	var detection_area := get_node_or_null("DetectionArea") as Area3D
	if detection_area:
		if not detection_area.body_entered.is_connected(_on_body_entered):
			detection_area.body_entered.connect(_on_body_entered)
		if not detection_area.body_exited.is_connected(_on_body_exited):
			detection_area.body_exited.connect(_on_body_exited)
	
	add_to_group("pickupable")
	
	await get_tree().create_timer(pickup_delay).timeout
	can_pickup = true

# magnet behavior
func _physics_process(_delta: float) -> void:
	if is_collected or not magnet_active or not can_pickup:
		return
	if player_ref == null or not is_instance_valid(player_ref):
		return
	
	# unfreeze so we can move
	if freeze:
		freeze = false
	
	var dir = (player_ref.global_position - global_position).normalized()
	linear_velocity = dir * magnet_speed
	
	if global_position.distance_to(player_ref.global_position) <= pickup_distance:
		_attempt_auto_pickup()

# detects when player gets close to the item
func _on_body_entered(body):
	if is_collected:
		return
	if not body.is_in_group("player"):
		return
	
	player_nearby = true
	player_ref = body
	
	if can_pickup:
		magnet_active = true
		_attempt_auto_pickup()
	else:
		await get_tree().create_timer(pickup_delay).timeout
		if not is_collected and player_nearby:
			magnet_active = true

func _on_body_exited(body):
	if is_collected:
		return
	if not body.is_in_group("player"):
		return
	player_nearby = false
	player_ref = null
	magnet_active = false

	freeze = true
	linear_velocity = Vector3.ZERO


func _attempt_auto_pickup() -> void:
	if is_collected or player_ref == null:
		return
	
	var inventory = player_ref.get_node_or_null("Inventory")
	if inventory == null:

		for child in player_ref.get_children():
			if child.name == "Inventory":
				inventory = child
				break
	
	if inventory == null:
		push_warning("PickupItem: no Inventory node found on player")
		return
	
	if inventory.has_method("auto_pickup_item"):
		var picked = inventory.auto_pickup_item(self)
		if picked:
			pickup()
	else:
		push_warning("PickupItem: PlayerInventory missing auto_pickup_item() method")

# removes the item from the world when picked up
func pickup():
	if is_collected:
		return
	is_collected = true
	magnet_active = false
	ShowText.show_text("You got:\n" + str(item_name), Color.YELLOW, 3.0, 20)
	queue_free()

# returns all the item's data for storing in inventory
func get_item_data() -> Dictionary:
	return {
		"name": item_name,
		"icon": item_icon,
		"type": item_type
	}
