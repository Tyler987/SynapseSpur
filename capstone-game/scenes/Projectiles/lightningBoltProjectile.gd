extends "res://scenes/Projectiles/projectileTemplateScript.gd"

# Projectile properties

func _init():
	manacost = 3.0
	speed = 35.0
	lifetime = 0.7
	damage = 10.0

func _ready():
	
	super._ready()

func onCollision(collided_body: Node) -> void:
	# Lightning bolt-specific collision logic
	pass
