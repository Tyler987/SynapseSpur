extends Node3D

@export var follow_height: float = 3
@export var follow_smoothing: float = 10.0
@export var rotate_speed: float = 8.0

var player: Node3D
var target_node: Node3D

func _ready() -> void:
	visible = false
	player = get_tree().get_first_node_in_group("player") as Node3D

func _process(delta: float) -> void:
	if player == null:
		player = get_tree().get_first_node_in_group("player") as Node3D
		if player == null:
			return

	var desired_pos := player.global_position + Vector3(0, follow_height, 0)
	global_position = global_position.lerp(desired_pos, clamp(follow_smoothing * delta, 0.0, 1.0))

	if target_node == null or not is_instance_valid(target_node):
		return

	var target := target_node.global_position
	target.y = global_position.y

	var to_target := target - global_position
	if to_target.length_squared() < 0.001:
		return

	var desired_yaw := atan2(to_target.x, to_target.z)
	rotation.y = lerp_angle(rotation.y, desired_yaw, clamp(rotate_speed * delta, 0.0, 1.0))

func set_target_node(node: Node3D) -> void:
	target_node = node
	visible = node != null

func clear_target() -> void:
	target_node = null
	visible = false
