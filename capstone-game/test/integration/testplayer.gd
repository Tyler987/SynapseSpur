extends GutTest

var test_scene: PlayerTestScene
var player: CharacterBody3D

func before_each():
	test_scene = load("res://test/testscenes/playertestscene.tscn").instantiate()
	add_child_autofree(test_scene)
	
	await get_tree().create_timer(0.5).timeout
	
	player = test_scene.player
	
	player.process_mode = Node.PROCESS_MODE_INHERIT
	player.global_position = Vector3(0, 5, 0)
	player.velocity = Vector3.ZERO

func test_player_exists():
	assert_not_null(player, "Player should exist in test scene")
	assert_true(player is CharacterBody3D, "Player should be a CharacterBody3D")

func test_player_can_move_forward():
	var start_pos = player.global_position
	
	var input = InputEventAction.new()
	input.action = "move_forward"
	input.pressed = true
	Input.parse_input_event(input)
	
	await wait_seconds(0.5)
	
	assert_lt(player.global_position.z, start_pos.z, 
		"Player should move forward (negative Z) when move_forward is pressed")
	
	input.pressed = false
	Input.parse_input_event(input)

func test_player_can_move_backward():
	var start_pos = player.global_position
	
	var input = InputEventAction.new()
	input.action = "move_backward"
	input.pressed = true
	Input.parse_input_event(input)
	
	await wait_seconds(0.5)
	
	assert_gt(player.global_position.z, start_pos.z, 
		"Player should move backward (positive Z) when move_backward is pressed")
	
	input.pressed = false
	Input.parse_input_event(input)

func test_player_can_jump():
	player.global_position = Vector3(0, 5, 0)
	await wait_frames(10)
	
	var start_y = player.global_position.y
	
	var input = InputEventAction.new()
	input.action = "jump"
	input.pressed = true
	Input.parse_input_event(input)
	
	await wait_seconds(0.2)
	
	assert_gt(player.global_position.y, start_y, 
		"Player Y position should increase after jump")
	
	input.pressed = false
	Input.parse_input_event(input)

func test_player_has_correct_initial_health():
	assert_eq(player.current_health, player.max_health, 
		"Player should start at max health")
	assert_eq(player.max_health, 100, "Max health should be 100")

func test_player_can_take_damage():
	var initial_health = player.current_health
	
	player.take_damage(25)
	
	assert_eq(player.current_health, initial_health - 25, 
		"Player health should decrease by damage amount")

func test_player_dash_requires_stamina():
	player.current_stamina = 0
	
	var start_pos = player.global_position
	
	var input = InputEventAction.new()
	input.action = "dash"
	input.pressed = true
	Input.parse_input_event(input)
	
	await wait_seconds(0.3)
	
	var distance_moved = start_pos.distance_to(player.global_position)
	assert_lt(distance_moved, 2.0, 
		"Player should not dash far without stamina")
