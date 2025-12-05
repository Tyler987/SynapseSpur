extends "res://scenes/Projectiles/phasingProjectileTemplateScript.gd"

# Projectile properties

func _init():
	manacost = 0.0
	speed = 6.0
	lifetime = 5.0
	damage = 10.0

func _ready():
	
	super._ready()

func onCollision(collided_body: Node) -> void:
	# wallPierce-specific collision logic
	pass
