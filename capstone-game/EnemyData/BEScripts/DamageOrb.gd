extends Orb

# damage boost configuration
@export var damage_multiplier: float = 3.0
@export var boost_duration: float = 20.0

func apply_effect(player: Node):
	# apply temporary damage boost to player
	if player.has_method("apply_damage_boost"):
		player.apply_damage_boost(damage_multiplier, boost_duration)
		print("applied ", damage_multiplier, "x damage boost for ", boost_duration, " seconds")
