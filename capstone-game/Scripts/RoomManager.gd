# aidan hadley 2026, sections assisted by ChatGPT Codex 5.3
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
@export var room_seed: int = 12345
@export var player_spawn_local: Vector3 = Vector3(0, 10, 0)

var _rooms: Array[Node3D] = []
var _room_index: int = -1
var _room_coords: Array[Vector2i] = []
var _occupied := {}


func _ready() -> void:
	if start_on_ready:
		_initialize()
	await get_tree().process_frame
	# advance_room()

func _initialize() -> void:
	## Sets up initial room state, reuses existing room, or speans the first room.
	# print("WE SHOULD BE MAKING SOMETHING NOW")
	room_scene = load("res://Terrain/TerrainRoot.tscn") # terrible duct tape. WHY is preloading not working dude idk
	room_config = TerrainConfig.new()
	var existing = _find_existing_room()
	if existing:
		_rooms.append(existing)
		_room_index = 0
		_room_coords.append(Vector2i.ZERO)
		_occupied[Vector2i.ZERO] = true
		_apply_config_if_available(existing)
		if move_player_on_start:
			_move_player_to_room(existing)
	else:
		var room = _spawn_room_at_index(0)
		_room_index = 0
		#if move_player_on_start:
		_move_player_to_room(room)

func advance_room() -> Node3D:
	## Creates a new room connected to the current room.
	# print("new one INBOUND")
	var old_room = get_current_room()
	var new_room = _spawn_room_at_index(_room_index + 1)
	if new_room == null:
		push_error("RoomManager: no available placement; stopping room generation.")
		return null
	_room_index += 1
	#_move_player_to_room(new_room)
	if old_room and new_room:
		var dir := _dir_from_delta(new_room.position - old_room.position)
		if dir != "": # make sure we have a direction
			if "carve_tunnel" in old_room:
				old_room.carve_tunnel(dir)
			# bro wait
			await new_room.ready
			await get_tree().process_frame # extra one for good luck!z
			if "carve_tunnel" in new_room:
				new_room.carve_tunnel(_opposite_dir(dir))
	_cleanup_old_rooms()
	emit_signal("room_advanced", new_room, old_room)
	return new_room

func get_current_room() -> Node3D:
	# Determines the current room.
	if _room_index < 0 or _room_index >= _rooms.size():
		return null
	return _rooms[_room_index]

func get_room_count() -> int:
	## Detemines how many rooms are active
	return _rooms.size()

func _find_existing_room() -> Node3D:
	## Searches the room parent for an existing TerrainRoot to use.
	var parent = _get_room_parent()
	if parent == null:
		return null
	for child in parent.get_children():
		if child is TerrainRoot or child.name == "TerrainRoot":
			return child
	return null

func _get_room_parent() -> Node:
	## Resolves parent node to add new rooms.
	if room_parent_path != NodePath():
		return get_node_or_null(room_parent_path)
	return get_parent()

func _spawn_room_at_index(index: int) -> Node3D:
	## Instantiates and spawns room ad the next coordinate.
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
	var spacing := _compute_room_spacing(room)
	var prev_coord := Vector2i.ZERO
	if _room_coords.size() > 0:
		prev_coord = _room_coords[_room_coords.size() - 1]
	var dir := _pick_next_dir(index, prev_coord)
	if dir == "":
		push_error("RoomManager: no available direction from %s" % [str(prev_coord)])
		return null
	var next_coord := prev_coord + _dir_to_grid(dir)
	if _occupied.has(next_coord):
		push_error("RoomManager: target coord already occupied: %s" % [str(next_coord)])
		return null
	if "next_dir" in room:
		room.next_dir = dir
	if _rooms.size() == 0:
		room.position = Vector3.ZERO
	else:
		var prev := _rooms[_rooms.size() - 1]
		room.position = prev.position + (_dir_to_vec(dir) * spacing)
	# Deferred add avoids "parent is busy setting up children" during _ready().
	parent.add_child.call_deferred(room)
	_rooms.append(room)
	_room_coords.append(next_coord)
	_occupied[next_coord] = true
	emit_signal("room_spawned", room, index)
	return room

func _apply_config_if_available(room: Node) -> void:
	## Finds config and sets it if needed.
	if "config" in room and room_config:
		room.config = room_config

func _compute_room_spacing(room: Node) -> float:
	## Calculates spacing between rooms based on config.
	var cfg = _get_room_config(room)
	if cfg == null:
		print("no cfg")
		return room_gap
	var chunk_world = (cfg.chunk_size - 1) * cfg.tile_size
	var grid_chunks = cfg.arena_size * 2
	var room_world_size = chunk_world * grid_chunks
	return room_world_size + room_gap

func _dir_to_vec(dir: String) -> Vector3:
	## Helper function to take a human-readable direction and turns it into a Vector3.
	print(dir)
	match dir:
		"north":
			return Vector3(0, 0, -1)
		"south":
			return Vector3(0, 0, 1)
		"west":
			return Vector3(-1, 0, 0)
		"east":
			return Vector3(1, 0, 0)
		_:
			return Vector3(1, 0, 0)

func _dir_to_grid(dir: String) -> Vector2i:
	## Converts a human-readable string into a Vector2I for directions
	match dir:
		"north":
			return Vector2i(0, -1)
		"south":
			return Vector2i(0, 1)
		"west":
			return Vector2i(-1, 0)
		"east":
			return Vector2i(1, 0)
		_:
			return Vector2i(1, 0)

func _pick_next_dir(index: int, from_coord: Vector2i) -> String:
	## Finds the next direction randomly that is not taken up.
	var rng := RandomNumberGenerator.new()
	rng.seed = room_seed + index
	var dirs := ["north", "east", "south", "west"]
	dirs.shuffle()
	for dir in dirs:
		var next_coord := from_coord + _dir_to_grid(dir)
		if not _occupied.has(next_coord):
			return dir
	return ""

func _opposite_dir(dir: String) -> String:
	## Produces the opposide human direction that is given.
	match dir:
		"north":
			return "south"
		"south":
			return "north"
		"east":
			return "west"
		"west":
			return "east"
		_:
			return ""

func _dir_from_delta(delta: Vector3) -> String:
	## Infers a cardinal direction from a given Vector3
	if abs(delta.x) >= abs(delta.z):
		return "east" if delta.x >= 0.0 else "west"
	return "south" if delta.z >= 0.0 else "north"

func _get_room_config(_room: Node) -> TerrainConfig:
	## Finds the config of the room.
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
	## Moves the player into the bounds of a given room. Useful for teleportation systems.
	if room == null:
		return
	if not room.is_inside_tree():
		await room.ready
	var player = _get_player()
	if player == null:
		push_warning("RoomManager: player not found; cannot move.")
		return
	player.global_transform.origin = room.global_transform.origin + player_spawn_local

func _get_player() -> Node3D:
	## Finds player node and returns it
	if player_path != NodePath():
		return get_node_or_null(player_path) as Node3D
	var players = get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		return players[0] as Node3D
	return null

func _cleanup_old_rooms() -> void:
	## Removes oldest rooms and updates state.
	if max_rooms_to_keep <= 0:
		return
	while _rooms.size() > max_rooms_to_keep:
		var removed = _rooms[0]
		var survivor = _rooms[1] if _rooms.size() > 1 else null
		#uncarve survivor
		if is_instance_valid(removed) and is_instance_valid(survivor):
			var dir := _dir_from_delta(removed.position - survivor.position) # opposite side
			if "carve_tunnel" in survivor:
				survivor.carve_tunnel(dir, true)
		
		_rooms.remove_at(0)
		var removed_coord := _room_coords[0]
		_room_coords.remove_at(0)
		_occupied.erase(removed_coord)
		_room_index -= 1
		if is_instance_valid(removed):
			removed.queue_free()

func _input(event: InputEvent) -> void:
	## Debug key to make a new room
	if event.is_action_pressed("advance_room"):
		# print("ADVAAAANCE!!!")
		advance_room()
