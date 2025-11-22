extends "res://scenes/Projectiles/projectileTemplateScript.gd"

# Projectile properties

func _init():
	manacost = 4.0
	speed = 5.0
	lifetime = 10.5
	damage = 3.0

func _ready():
	
	super._ready()

func onCollision(collided_body: Node) -> void:
	# Ice shard-specific collision logic
	pass
