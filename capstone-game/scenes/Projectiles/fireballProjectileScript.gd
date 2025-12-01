extends "res://scenes/Projectiles/projectileTemplateScript.gd"

# Projectile properties

func _init():
	manacost = 2.0
	speed = 6.0
	lifetime = 1.0
	damage = 10.0

func _ready():
	
	super._ready()

func onCollision(collided_body: Node) -> void:
	# Fireball-specific collision logic
	pass
