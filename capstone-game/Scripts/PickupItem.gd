# a item that a player can pick up by pressing 6

extends RigidBody3D

@export var item_name: String = "Speed Boost"
@export var item_icon: Texture2D
@export var item_type: String = "speed_boost"

var player_nearby: bool = false
var player_ref = null

# sets up collision detection and adds to pickupable group
func _ready():
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	
	add_to_group("pickupable")

# detects when player gets close to the item
func _on_body_entered(body):
	if body.is_in_group("player"):
		player_nearby = true
		player_ref = body
		show_pickup_prompt()

# detects when player walks away from the item
func _on_body_exited(body):
	if body.is_in_group("player"):
		player_nearby = false
		player_ref = null
		hide_pickup_prompt()

# shows message telling player they can pick this up
func show_pickup_prompt():
	print("press t to pick up ", item_name)

# hides the pickup message
func hide_pickup_prompt():
	pass

# removes the item from the world when picked up
func pickup():
	queue_free()

# returns all the item's data for storing in inventory
func get_item_data() -> Dictionary:
	return {
		"name": item_name,
		"icon": item_icon,
		"type": item_type
	}
