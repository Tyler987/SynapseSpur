extends "res://scenes/Projectiles/projectileTemplateScript.gd"

# Projectile properties
@export var weaponID: float = 1.0

func _init():
	manacost = 0.0
	attack_cooldown = 1.0
	speed = 8.0
	lifetime = 3.0
	damage = 25.0

func _ready():
	
	super._ready()

func onCollision(collided_body: Node) -> void:
	# Basic arrow specific collision logic
	if collided_body.is_in_group("enemies"):
		if collided_body.has_method("take_damage"):
			var final_damage = damage * damage_multiplier
			collided_body.take_damage(final_damage)
	pass
