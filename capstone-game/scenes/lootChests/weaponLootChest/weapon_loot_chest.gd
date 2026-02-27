extends RigidBody3D

# The weaponID float variable of the weapon to give the player.
# Defaults to -1.0, which means "not initialized" and will be rejected
# when trying to give the weapon unless set explicitly.
# Example usage: -------------------------------------
# var chest = weapon_loot_chest_scene.instantiate()
# chest.initialize(4.0)
# # This chest will give the player the weapon with the weaponID of 4.0 (the homing projectile)
# ----------------------------------------------------
@export var weapon_to_give: float = -1.0
@export var pickup_radius: float = 2.5

var has_given_weapon: bool = false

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
	_make_chest_visible_through_walls()


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	# Fallback proximity check in case physics contacts are missed.
	if has_given_weapon:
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
	# Ensure the chest has been initialized with a valid weapon ID.
	if weapon_to_give < 0.0:
		push_error("weapon_loot_chest: weapon_to_give not initialized. Call initialize(weapon_id) or set it in the editor.")
		return
	
	# Find the weapon with the weaponID matching this scripts weapon_to_give variable
	var player = get_tree().get_first_node_in_group("player")
	if player == null:
		push_error("weapon_loot_chest: Player not found in 'player' group.")
		return
	
	var weapon_scene: PackedScene = _find_weapon_scene_by_id(weapon_to_give)
	if weapon_scene == null:
		push_error("weapon_loot_chest: No projectile scene found for weaponID %s" % weapon_to_give)
		return
	
	# Give it to the player by adding the projectile to their equipped_projectiles variable
	if player.has_method("add_equipped_projectile"):
		player.add_equipped_projectile(weapon_scene)
	elif not player.equipped_projectiles.has(weapon_scene):
		player.equipped_projectiles.append(weapon_scene)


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


func _get_projectile_scene_paths(dir_path: String) -> Array:
	var result: Array = []
	var dir := DirAccess.open(dir_path)
	if dir == null:
		push_error("weapon_loot_chest: Could not open directory %s" % dir_path)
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


func _give_to_player(player: Node) -> void:
	if has_given_weapon:
		return
	print("Collided with player.")
	giveWeapon()
	has_given_weapon = true
	queue_free()


# Allows this chest to be initialized at runtime with a specific weapon ID.
func initialize(weapon_id: float) -> void:
	weapon_to_give = weapon_id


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
				base_mat.emission = Color(1.0, 0.8, 0.2, 1.0)
				base_mat.emission_intensity = 2.0
	for grandchild in node.get_children():
		_configure_mesh_recursive(grandchild)
