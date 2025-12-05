extends "res://scenes/Projectiles/projectileTemplateScript.gd"

# Projectile properties

func _init():
	manacost = 0.0
	speed = 8.0
	lifetime = 3.0
	damage = 6.0

func _ready():
	
	super._ready()

func onCollision(collided_body: Node) -> void:
	# explosive arrow specific collision logic
	pass
