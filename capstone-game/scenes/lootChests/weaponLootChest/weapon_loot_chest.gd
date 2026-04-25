extends RigidBody3D

# The weaponID/potionID float variable of the item to give the player
# Defaults to -1.0, which means "not initialized" and will be rejected
# when trying to give the item unless set explicitly.
# Example usage for weapons: ---------------------------------
# var chest = weapon_loot_chest_scene.instantiate()
# chest.initialize(4.0, false)
# # This chest will give the player the weapon with the weaponID of 4.0 (the homing projectile)
# Example usage for potions: ---------------------------------
# var chest = weapon_loot_chest_scene.instantiate()
# chest.initialize(1.0, true, 3)  # Drops 3 speed boost potions (ID 1.0)
# ----------------------------------------------------
# renamed from weapon_to_give to support both weapons and potions
@export var item_id: float = -1.0
# true drops potions, false gives weapon
@export var is_potion_chest: bool = false
@export var min_potions: int = 1
@export var max_potions: int = 4
@export var pickup_radius: float = 2.5

@export var can_be_seen_through_walls: bool = false

var has_been_opened: bool = false
var speed_potion_scene = preload("res://scenes/items/PickupItem.tscn")

# Potion ID
const POTION_SPEED_BOOST: float = 1.0
const POTION_HEALTH: float = 2.0
const POTION_DAMAGE_BOOST: float = 3.0

const PROJECTILE_ROOTS_LIST_PATH := "res://scenes/Projectiles/list_of_projectile_roots.txt"

# The random chance to give the player a new weapon instead of giving them speed potions
@export var new_weapon_chance: float = 0.1

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	gravity_scale = 0.0
	# Ensure we actually detect physics contacts.
	contact_monitor = true
	max_contacts_reported = 4
	# Make sure we collide with the player layer (layer 1 by convention).
	collision_layer = 1
	collision_mask = 1
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	if can_be_seen_through_walls:
		_make_chest_visible_through_walls()


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	# Fallback proximity check in case physics contacts are missed.
	if has_been_opened:
		return
	var player = get_tree().get_first_node_in_group("player")
	if player == null:
		return
	if global_position.distance_to(player.global_position) <= pickup_radius:
		_give_to_player(player)


func _on_body_entered(body: Node) -> void:
	if body == null:
		return
	if not body.is_in_group("player"):
		return
	_give_to_player(body)


func giveWeapon() -> void:
	# Ensure the chest has been initialized with a valid item ID.
	if item_id < 0.0:
		push_error("weapon_loot_chest: item_id not initialized. call initialize(item_id) or set it in the editor")
		return
	
	# Find the weapon with the weaponID matching this scripts item_id variable
	var player = get_tree().get_first_node_in_group("player")
	if player == null:
		push_error("weapon_loot_chest: player not found in 'player' group")
		return
	
	var weapon_scene: PackedScene = _find_weapon_scene_by_id(item_id)
	if weapon_scene == null:
		push_error("weapon_loot_chest: no projectile scene found for weaponid %s" % item_id)
		return
	
	print("gave player weapon: ", weapon_scene.resource_name)
	# Give it to the player by adding the projectile to their equipped_projectiles variable
	if player.has_method("add_equipped_projectile"):
		player.add_equipped_projectile(weapon_scene)
	elif not player.equipped_projectiles.has(weapon_scene):
		player.equipped_projectiles.append(weapon_scene)

# spawns random amount of pickup items in circle pattern
func dropPotions() -> void:
	# ensure the chest has been initialized with a valid potion id
	if item_id < 0.0:
		push_error("weapon_loot_chest: item_id not initialized for potion. call initialize(potion_id, true) or set it in the editor")
		return
	
	print("chest opened! dropping potions...")
	
	# drop random amount of potions
	var potion_count = randi_range(min_potions, max_potions)
	
	for i in range(potion_count):
		_spawn_potion(i, potion_count)

# creates single potion pickup and positions it in circle formation
func _spawn_potion(index: int, total: int):
	var potion = speed_potion_scene.instantiate()
	
	# get potion data based on id
	var potion_data = _get_potion_data_by_id(item_id)
	if potion_data.is_empty():
		push_error("weapon_loot_chest: unknown potion id %s" % item_id)
		potion.queue_free()
		return
	
	# set item properties
	potion.item_name = potion_data["name"]
	potion.item_type = potion_data["type"]
	
	# load icon if it exists
	if ResourceLoader.exists(potion_data["icon_path"]):
		potion.item_icon = load(potion_data["icon_path"])
	
	# add to scene
	var main_node = get_tree().root.get_node_or_null("Main")
	if main_node:
		main_node.add_child(potion)
	else:
		get_tree().root.add_child(potion)
	
	# position in a circle around chest
	# spread evenly in circle
	var angle = (TAU / total) * index
	var offset = Vector3(cos(angle) * 1.5, 1.5, sin(angle) * 1.5)
	potion.global_position = global_position + offset
	
	# give slight outward velocity
	if potion is RigidBody3D:
		var direction = Vector3(cos(angle), 0.5, sin(angle))
		potion.linear_velocity = direction * 3.0

# maps potion ids to their name, type, and icon path
func _get_potion_data_by_id(potion_id: float) -> Dictionary:
	# returns potion data based on id
	if is_equal_approx(potion_id, POTION_SPEED_BOOST):
		return {
			"name": "Speed Boost",
			"type": "speed_boost",
			"icon_path": "res://Assets/Icons/speed_boost_icon.png"
		}
	elif is_equal_approx(potion_id, POTION_HEALTH):
		return {
			"name": "Health Potion",
			"type": "health_potion",
			"icon_path": "res://Assets/Icons/health_potion_icon.png"
		}
	elif is_equal_approx(potion_id, POTION_DAMAGE_BOOST):
		return {
			"name": "Damage Boost",
			"type": "damage_boost",
			"icon_path": "res://Assets/Icons/damage_boost_icon.png"
		}
	else:
		return {}


func _find_weapon_scene_by_id(target_id: float) -> PackedScene:
	var base_dir := "res://scenes/Projectiles"
	var scene_paths := _get_projectile_scene_paths(base_dir)
	
	for scene_path in scene_paths:
		var scene: PackedScene = load(scene_path)
		if scene == null:
			continue
		
		var instance = scene.instantiate()
		if instance == null:
			continue
		
		var weapon_id_found := false
		var weapon_id_value: float = 0.0
		
		for prop in instance.get_property_list():
			if prop.name == "weaponID":
				weapon_id_found = true
				weapon_id_value = instance.weaponID
				break
		
		instance.free()
		
		if weapon_id_found and is_equal_approx(weapon_id_value, target_id):
			return scene
	
	return null


func _extract_projectile_paths_from_list_file() -> PackedStringArray:
	var out := PackedStringArray()
	var f := FileAccess.open(PROJECTILE_ROOTS_LIST_PATH, FileAccess.READ)
	if f == null:
		push_error("weapon_loot_chest: could not open %s" % PROJECTILE_ROOTS_LIST_PATH)
		return out
	var text := f.get_as_text()
	f.close()
	var rx := RegEx.new()
	if rx.compile("res://[^\\s\"]+\\.tscn") != OK:
		push_error("weapon_loot_chest: failed to compile path regex for projectile list")
		return out
	for m in rx.search_all(text):
		var p := m.get_string()
		if out.find(p) == -1:
			out.append(p)
	return out


## Returns true if a weapon from list_of_projectile_roots.txt was added (not already equipped).
func _try_give_random_new_weapon(player: Node) -> bool:
	var paths := _extract_projectile_paths_from_list_file()
	if paths.is_empty():
		return false
	var candidates: Array[PackedScene] = []
	for p in paths:
		var sc: PackedScene = load(p) as PackedScene
		if sc == null:
			push_warning("weapon_loot_chest: failed to load %s" % p)
			continue
		if not player.equipped_projectiles.has(sc):
			candidates.append(sc)
	if candidates.is_empty():
		return false
	var chosen: PackedScene = candidates[randi() % candidates.size()]
	if player.has_method("add_equipped_projectile"):
		player.add_equipped_projectile(chosen)
	else:
		if not player.equipped_projectiles.has(chosen):
			player.equipped_projectiles.append(chosen)
	var swap_weapon_key := InputPromptUtils.action_text("swap_weapon")
	ShowText.show_text("You got a new attack!\nPress %s to swap attacks." % swap_weapon_key, Color.YELLOW, 4.0, 35)
	print("chest opened! granted a new weapon")
	return true


func _get_projectile_scene_paths(dir_path: String) -> Array:
	var result: Array = []
	var dir := DirAccess.open(dir_path)
	if dir == null:
		push_error("weapon_loot_chest: could not open directory %s" % dir_path)
		return result
	
	dir.list_dir_begin()
	while true:
		var file_name := dir.get_next()
		if file_name == "":
			break
		if file_name.begins_with("."):
			continue
		
		if dir.current_is_dir():
			result.append_array(_get_projectile_scene_paths(dir_path + "/" + file_name))
		else:
			if file_name.ends_with(".tscn"):
				result.append(dir_path + "/" + file_name)
	
	dir.list_dir_end()
	return result

# triggers weapon or potion drop based on chest type
func _give_to_player(player: Node) -> void:
	if has_been_opened:
		return
	
	print("collided with player")
	
	# check if this is a potion chest or weapon chest
	if is_potion_chest:
		var rolled_weapon := randf() < new_weapon_chance
		if not rolled_weapon or not _try_give_random_new_weapon(player):
			dropPotions()
	else:
		giveWeapon()
		
	
	has_been_opened = true
	
	# destroy chest after short delay
	await get_tree().create_timer(0.5).timeout
	queue_free()


# Allows this chest to be initialized at runtime with a specific item ID
# For weapons: initialize(4.0, false)
# For potions: initialize(1.0, true, 3) - drops 3 potions
# sets up chest at runtime for weapon or potion mode
func initialize(item_id_value: float, is_potion: bool = false, potion_count: int = -1) -> void:
	item_id = item_id_value
	is_potion_chest = is_potion
	# if specific count provided, use that for both min and max
	if potion_count > 0:
		min_potions = potion_count
		max_potions = potion_count

func _make_chest_visible_through_walls() -> void:
	for child in get_children():
		_configure_mesh_recursive(child)
func _configure_mesh_recursive(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh := node as MeshInstance3D
		var surface_count := mesh.get_surface_override_material_count()
		for i in range(surface_count):
			var mat := mesh.get_surface_override_material(i)
			if mat == null:
				continue
			if mat is BaseMaterial3D:
				var base_mat := mat as BaseMaterial3D
				base_mat.set_flag(BaseMaterial3D.FLAG_DISABLE_DEPTH_TEST, true)
				base_mat.emission_enabled = true
				# use brighter color since physical light units isn't enabled
				base_mat.emission = Color(3.0, 2.4, 0.6, 1.0)
	for grandchild in node.get_children():
		_configure_mesh_recursive(grandchild)
