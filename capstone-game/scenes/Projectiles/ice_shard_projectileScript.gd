extends "res://scenes/Projectiles/projectileTemplateScript.gd"

# Projectile properties
func _init():
	manacost = 4.0
	attack_cooldown = 0.0
	speed = 20.0
	lifetime = 10.5
	damage = 20.0

func _ready():
	super._ready()

func onCollision(collided_body: Node) -> void:
	if collided_body.is_in_group("enemies"):
		if collided_body.has_method("take_damage"):
			var final_damage = damage * damage_multiplier
			collided_body.take_damage(final_damage)
			
			if damage_multiplier > 1.0:
				print("Ice shard hit enemy for ", final_damage, " damage (", damage, " x ", damage_multiplier, ")")
			else:
				print("Ice shard hit enemy for ", final_damage, " damage")
