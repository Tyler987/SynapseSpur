# a item that a player can pick up by pressing 6

extends RigidBody3D

@export var item_name: String = "Speed Boost"
@export var item_icon: Texture2D
@export var item_type: String = "speed_boost"

var player_nearby: bool = false
var player_ref = null

# sets up collision detection and adds to pickupable group
func _ready():
	var detection_area := get_node_or_null("DetectionArea") as Area3D
	if detection_area:
		detection_area.body_entered.connect(_on_body_entered)
		detection_area.body_exited.connect(_on_body_exited)
	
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
	ShowText.show_text("Press 6 to pick up item",Color.BLUE,4.0,20)
	print("press t to pick up ", item_name)

# hides the pickup message
func hide_pickup_prompt():
	ShowText.show_text("",Color.BLUE,0.1,20)
	pass

# removes the item from the world when picked up
func pickup():
	ShowText.show_text("You got:\n" + str(item_name),Color.YELLOW,3.0,20)
	queue_free()

# returns all the item's data for storing in inventory
func get_item_data() -> Dictionary:
	return {
		"name": item_name,
		"icon": item_icon,
		"type": item_type
	}
