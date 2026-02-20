# Authored by Codex (GPT-5) on 2026-02-10.
extends Node3D
class_name RoomManager

signal room_spawned(room: Node3D, index: int)
signal room_advanced(new_room: Node3D, old_room: Node3D)

@export var room_scene: PackedScene = load("res://Terrain/TerrainRoot.tscn")
@export var room_config: TerrainConfig
@export var room_parent_path: NodePath
@export var player_path: NodePath
@export var start_on_ready: bool = true
@export var move_player_on_start: bool = false
@export var max_rooms_to_keep: int = 2
@export var room_gap: float = 0
@export var player_spawn_local: Vector3 = Vector3(0, 10, 0)

var _rooms: Array[Node3D] = []
var _room_index: int = -1

#debug
#func _ready() -> void:
	#print(room_scene)


func _ready() -> void:
	if start_on_ready:
		_initialize()
	await get_tree().process_frame
	advance_room()

func _initialize() -> void:
	print("WE SHOULD BE MAKING SOMETHING NOW")
	room_scene = load("res://Terrain/TerrainRoot.tscn") # terrible duct tape. WHY is preloading not working dude idk
	room_config = TerrainConfig.new()
	var existing = _find_existing_room()
	if existing:
		_rooms.append(existing)
		_room_index = 0
		_apply_config_if_available(existing)
		if move_player_on_start:
			_move_player_to_room(existing)
	else:
		var room = _spawn_room_at_index(0)
		_room_index = 0
		#if move_player_on_start:
			#_move_player_to_room(room)

func advance_room() -> Node3D:
	print("new one INBOUND")
	var old_room = get_current_room()
	var new_room = _spawn_room_at_index(_room_index + 1)
	_room_index += 1
	#_move_player_to_room(new_room)
	_cleanup_old_rooms()
	emit_signal("room_advanced", new_room, old_room)
	return new_room

func get_current_room() -> Node3D:
	if _room_index < 0 or _room_index >= _rooms.size():
		return null
	return _rooms[_room_index]

func get_room_count() -> int:
	return _rooms.size()

func _find_existing_room() -> Node3D:
	var parent = _get_room_parent()
	if parent == null:
		return null
	for child in parent.get_children():
		if child is TerrainRoot or child.name == "TerrainRoot":
			return child
	return null

func _get_room_parent() -> Node:
	if room_parent_path != NodePath():
		return get_node_or_null(room_parent_path)
	return get_parent()

func _spawn_room_at_index(index: int) -> Node3D:
	if room_scene == null:
		push_error("RoomManager: room_scene is not set.")
		return null
	var room = room_scene.instantiate()
	if room == null:
		push_error("RoomManager: failed to instantiate room_scene.")
		return null
	var parent = _get_room_parent()
	if parent == null:
		push_error("RoomManager: room parent is not available.")
		return null
	if "config" in room and room_config:
		room.config = room_config
	room.name = "TerrainRoom_%d" % index
	room.position = Vector3(_compute_room_spacing(room) * index, 0, 0)
	# Deferred add avoids "parent is busy setting up children" during _ready().
	parent.add_child.call_deferred(room)
	_rooms.append(room)
	emit_signal("room_spawned", room, index)
	return room

func _apply_config_if_available(room: Node) -> void:
	if "config" in room and room_config:
		room.config = room_config

func _compute_room_spacing(room: Node) -> float:
	var cfg = _get_room_config(room)
	if cfg == null:
		print("no cfg")
		return room_gap
	var chunk_world = (cfg.chunk_size - 1) * cfg.tile_size
	var grid_chunks = cfg.arena_size * 2
	var room_world_size = chunk_world * grid_chunks
	return room_world_size + room_gap

func _get_room_config(room: Node) -> TerrainConfig:
	if room_config:
		print("config")
		return room_config
	#if "config" in room:
		#print(".config")
		#print(room.config)
		#return room.config
	return null
	#print("yay!")
	#return TerrainConfig.new()

func _move_player_to_room(room: Node3D) -> void:
	if room == null:
		return
	var player = _get_player()
	if player == null:
		push_warning("RoomManager: player not found; cannot move.")
		return
	player.global_transform.origin = room.global_transform.origin + player_spawn_local

func _get_player() -> Node3D:
	if player_path != NodePath():
		return get_node_or_null(player_path) as Node3D
	var players = get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		return players[0] as Node3D
	return null

func _cleanup_old_rooms() -> void:
	if max_rooms_to_keep <= 0:
		return
	while _rooms.size() > max_rooms_to_keep:
		var removed = _rooms[0]
		_rooms.remove_at(0)
		_room_index -= 1
		if is_instance_valid(removed):
			removed.queue_free()
