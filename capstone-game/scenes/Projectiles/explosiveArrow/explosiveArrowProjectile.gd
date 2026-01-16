extends "res://scenes/Projectiles/projectileTemplateScript.gd"

# Projectile properties

func _init():
	manacost = 0.0
	speed = 8.0
	lifetime = 3.0
	damage = 6.0

func _ready():
	
	super._ready()

func onCollision(collided_body: Node) -> void:
	# explosive arrow specific collision logic
	# Spawn explosion at collision point
	var explosion_scene = load("res://scenes/Projectiles/explodingArrowExplosion.tscn")
	var explosion_instance = explosion_scene.instantiate()
	
	# Add explosion to the scene tree at the projectile's position
	get_tree().current_scene.add_child(explosion_instance)
	explosion_instance.global_position = global_position
