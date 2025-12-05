extends "res://scenes/Projectiles/projectileTemplateScript.gd"

# Projectile properties

func _init():
	manacost = 1.0
	speed = 20.0
	lifetime = 10.5
	damage = 20.0

func _ready():
	
	super._ready()

func onCollision(collided_body: Node) -> void:
	if collided_body.is_in_group("enemies"):
		if collided_body.has_method("take_damage"):
			collided_body.take_damage(damage)
			print("Ice shard hit enemy for ", damage, " damage")
	pass
