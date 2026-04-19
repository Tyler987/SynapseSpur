extends "res://scenes/Projectiles/projectileTemplateScript.gd"

# Projectile properties
@export var weaponID: float = 6.0

func _init():
	manacost = 3.0
	attack_cooldown = 0.2
	speed = 35.0
	lifetime = 0.7
	damage = 60.0

func _ready():
	
	super._ready()

func onCollision(collided_body: Node) -> void:
	# Lightning bolt-specific collision logic
	if collided_body.is_in_group("enemies"):
		if collided_body.has_method("take_damage"):
			var final_damage = damage * damage_multiplier
			collided_body.take_damage(final_damage)
	pass
