# an item that can be picked up by the current pickup binding

extends RigidBody3D

@export var item_name: String = "Speed Boost"
@export var item_icon: Texture2D
@export var item_type: String = "speed_boost"

var player_nearby: bool = false
var player_ref = null
var is_collected: bool = false

# sets up collision detection and adds to pickupable group
func _ready():
	# Keep pickups stationary so character collisions cannot push them around.
	gravity_scale = 0.0
	freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	freeze = true
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO

	var detection_area := get_node_or_null("DetectionArea") as Area3D
	if detection_area:
		detection_area.body_entered.connect(_on_body_entered)
		detection_area.body_exited.connect(_on_body_exited)
	
	add_to_group("pickupable")

# detects when player gets close to the item
func _on_body_entered(body):
	if is_collected:
		return
	if body.is_in_group("player"):
		player_nearby = true
		player_ref = body
		show_pickup_prompt()

# detects when player walks away from the item
func _on_body_exited(body):
	if is_collected:
		return
	if body.is_in_group("player"):
		player_nearby = false
		player_ref = null
		hide_pickup_prompt()

# shows message telling player they can pick this up
func show_pickup_prompt():
	var pickup_key := InputPromptUtils.action_text("pickup")
	ShowText.show_text("Press %s to pick up item" % pickup_key, Color.BLUE, 4.0, 20)
	print("press %s to pick up %s" % [pickup_key, item_name])

# hides the pickup message
func hide_pickup_prompt():
	ShowText.show_text("",Color.BLUE,0.1,20)
	pass

# removes the item from the world when picked up
func pickup():
	is_collected = true
	ShowText.show_text("You got:\n" + str(item_name),Color.YELLOW,3.0,20)
	queue_free()

# returns all the item's data for storing in inventory
func get_item_data() -> Dictionary:
	return {
		"name": item_name,
		"icon": item_icon,
		"type": item_type
	}
