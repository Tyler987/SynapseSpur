extends GutTest

## Unit tests for the basic arrow projectile.
## Run via GUT: Scene tree -> GUT -> Run All, or configure to run this script.


func before_each():
	pass


func test_basic_arrow_has_expected_default_properties():
	var scene = load("res://scenes/Projectiles/basicArrow/basicArrowProjectile.tscn") as PackedScene
	var projectile = scene.instantiate()
	add_child_autofree(projectile)
	
	assert_eq(projectile.manacost, 0.0, "Basic arrow should have 0 mana cost")
	assert_eq(projectile.speed, 8.0, "Basic arrow should have speed 8")
	assert_eq(projectile.lifetime, 3.0, "Basic arrow should have lifetime 3")
	assert_eq(projectile.damage, 6.0, "Basic arrow should have damage 6")


func test_initialize_sets_direction_and_velocity():
	var scene = load("res://scenes/Projectiles/basicArrow/basicArrowProjectile.tscn") as PackedScene
	var projectile = scene.instantiate()
	add_child_autofree(projectile)
	
	var direction = Vector3(1, 0, 0)
	projectile.initialize(null, direction)
	
	assert_eq(projectile.direction, direction, "Direction should be set")
	assert_eq(projectile.linear_velocity, direction.normalized() * projectile.speed,
		"Linear velocity should be direction * speed")


func test_initialize_with_custom_speed_overrides_default():
	var scene = load("res://scenes/Projectiles/basicArrow/basicArrowProjectile.tscn") as PackedScene
	var projectile = scene.instantiate()
	add_child_autofree(projectile)
	
	var direction = Vector3(0, 0, -1)
	var custom_speed = 15.0
	projectile.initialize(null, direction, custom_speed)
	
	assert_eq(projectile.speed, custom_speed, "Speed should be overridden")
	assert_eq(projectile.linear_velocity.length(), custom_speed,
		"Velocity magnitude should match custom speed")


func test_initialize_sets_damage_multiplier():
	var scene = load("res://scenes/Projectiles/basicArrow/basicArrowProjectile.tscn") as PackedScene
	var projectile = scene.instantiate()
	add_child_autofree(projectile)
	
	projectile.initialize(null, Vector3.FORWARD, -1.0, 2.0)
	
	assert_eq(projectile.damage_multiplier, 2.0, "Damage multiplier should be set")


func test_get_mana_cost_returns_zero():
	var scene = load("res://scenes/Projectiles/basicArrow/basicArrowProjectile.tscn") as PackedScene
	var projectile = scene.instantiate()
	add_child_autofree(projectile)
	
	assert_eq(projectile.get_mana_cost(), 0.0, "Basic arrow mana cost should be 0")


func test_on_collision_deals_damage_to_enemy():
	var scene = load("res://scenes/Projectiles/basicArrow/basicArrowProjectile.tscn") as PackedScene
	var projectile = scene.instantiate()
	add_child_autofree(projectile)
	
	var enemy = load("res://test/unit/mock_enemy.gd").new()
	enemy.add_to_group("enemies")
	add_child_autofree(enemy)
	
	projectile.damage_multiplier = 1.0
	projectile.onCollision(enemy)
	
	assert_eq(enemy.damage_received, 6.0,
		"Enemy should receive base damage (6 * 1.0)")


func test_on_collision_applies_damage_multiplier():
	var scene = load("res://scenes/Projectiles/basicArrow/basicArrowProjectile.tscn") as PackedScene
	var projectile = scene.instantiate()
	add_child_autofree(projectile)
	projectile.damage_multiplier = 2.5
	
	var enemy = load("res://test/unit/mock_enemy.gd").new()
	enemy.add_to_group("enemies")
	add_child_autofree(enemy)
	
	projectile.onCollision(enemy)
	
	assert_eq(enemy.damage_received, 15.0,
		"Enemy should receive 6 * 2.5 = 15 damage")
