extends Node3D

func _ready() -> void:
	var selected = SaveManager.get_selected_character()
	
	var mage   = $MageCharacter
	var knight = $KnightCharacter
	
	if selected == "knight":
		_deactivate(mage)
	else:
		_deactivate(knight)

func _deactivate(character: Node) -> void:
	character.process_mode = Node.PROCESS_MODE_DISABLED
	character.visible = false
	character.global_position = Vector3(0, -1000, 0)
	var col = character.get_node_or_null("CollisionShape3D")
	if col:
		col.disabled = true
