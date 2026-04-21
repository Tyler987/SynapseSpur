extends "res://scenes/Projectiles/projectileTemplateScript.gd"

# Projectile properties
@export var weaponID: float = 5.0

func _init():
	manacost = 4.0
	attack_cooldown = 0.5
	speed = 5.0
	lifetime = 10.5
	damage = 90.0

func _ready():
	
	super._ready()

func onCollision(collided_body: Node) -> void:
	# Ice shard-specific collision logic
	if collided_body.is_in_group("enemies"):
		if collided_body.has_method("take_damage"):
			var final_damage = damage * damage_multiplier
			collided_body.take_damage(final_damage)
			
		# Apply a 35% slow (enemy moves at 65% speed) for 3 seconds
		if collided_body.has_method("apply_slow"):
			collided_body.apply_slow(0.65, 3.0)
	pass
