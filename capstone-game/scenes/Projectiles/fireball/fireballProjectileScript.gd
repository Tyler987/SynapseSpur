extends "res://scenes/Projectiles/projectileTemplateScript.gd"

# Projectile properties
@export var weaponID: float = 3.0

func _init():
	manacost = 2.0
	attack_cooldown = 0.8
	speed = 7.0
	lifetime = 1.0
	damage = 10000.0

func _ready():
	
	super._ready()

func onCollision(collided_body: Node) -> void:
	# Fireball-specific collision logic
	if collided_body.is_in_group("enemies"):
		if collided_body.has_method("take_damage"):
			var final_damage = damage * damage_multiplier
			collided_body.take_damage(final_damage)
	pass
