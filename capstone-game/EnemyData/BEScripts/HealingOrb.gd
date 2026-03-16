extends Orb

# healing configuration
@export var heal_amount: int = 10

func apply_effect(player: Node):
	# restore player health
	if player.has_method("heal"):
		player.heal(heal_amount)
		print("healed player for ", heal_amount, " hp")
		ShowText.show_text("You've been healed!",Color.GREEN,2.0,50)
