extends Node
## Simple mock enemy for unit tests.
## Has take_damage method and tracks damage received.

var damage_received: float = 0.0


func take_damage(amount: float) -> void:
	damage_received = amount
