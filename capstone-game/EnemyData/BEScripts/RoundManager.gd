extends Node
class_name RoundManager

@onready var round_indicator: Label = $"../RoundIndicator"
# Round configuration
@export var waves_per_round: int = 6
@export var time_between_waves: float = 5.0
@export var time_between_rounds: float = 2.0 # make it faster
@export var map_transition_time: float = 3.0

# State tracking
var current_round: int = 0
var is_round_active: bool = false

# References to game systems
var enemy_spawner
var wave_manager
var terrain_root: TerrainRoot
var room_manager: RoomManager
var player: Node3D
var directional_arrow: Node3D

signal round_starting(round_number)
signal round_started(round_number)
signal round_completed(round_number)
signal boss_defeated()
signal game_over()
signal preparing_next_round()
signal map_changing()

func _ready():
	# Find required nodes
	enemy_spawner = get_node_or_null("../EnemySpawner")
	wave_manager = get_node_or_null("../WaveManager")
	terrain_root = get_node_or_null("../TerrainRoot")
	player = get_tree().get_first_node_in_group("player")
	
	# === AIDAN TERRAIN CODE ===
	room_manager = get_node_or_null("../RoomManager")
	if not room_manager:
		await get_tree().create_timer(5.0).timeout
	await get_tree().create_timer(2.0).timeout
	terrain_root = room_manager.get_current_room()
	#=
	
	if not enemy_spawner:
		push_error("RoundManager: EnemySpawner not found!")
		return
	if not wave_manager:
		push_error("RoundManager: WaveManager not found!")
		return
	if not terrain_root:
		push_error("RoundManager: TerrainRoot not found!")
		return
	directional_arrow = terrain_root.get_node_or_null("../DirectionalArrow")
	
	# Connect signals
	enemy_spawner.all_enemies_defeated.connect(_on_all_enemies_defeated)
	wave_manager.wave_completed.connect(_on_wave_completed)
	
	# Wait for initialization then start first round
	await get_tree().create_timer(2.0).timeout
	start_round()

# Start a new round
func start_round():
	current_round += 1
	update_round_indicator(current_round)
	is_round_active = true
	
	emit_signal("round_starting", current_round)
	
	# Handle map transition for rounds after the first
	if current_round > 1:
		emit_signal("map_changing")
		print("\n=== ROUND %d STARTING (Same terrain) ===" % current_round)
		await get_tree().create_timer(map_transition_time).timeout
	
	print("\n=== ROUND %d STARTING ===" % current_round)
	emit_signal("round_started", current_round)
	
	await get_tree().create_timer(1.0).timeout
	start_next_wave()

# Start the next wave in the current round
func start_next_wave():
	var wave_number = wave_manager.get_current_wave()
	
	# Check if round is complete
	if wave_number > waves_per_round:
		complete_round()
		return
	
	# Final wave is boss wave
	var is_boss = (wave_number == waves_per_round)
	
	await wave_manager.start_wave(wave_number, current_round, is_boss)

# Called when a wave is completed
func _on_wave_completed(wave_number: int):
	print("Wave %d/%d completed!" % [wave_number, waves_per_round])
	
	# Check if boss wave was completed
	if wave_number == waves_per_round:
		# boss defeated! go ahead and advance the room
		terrain_root = await room_manager.advance_room() # async, wait to ensure we get the right thing
		# let the enemyspawner know
		enemy_spawner.set_current_room(terrain_root)
		emit_signal("boss_defeated")
		complete_round()
	else:
		print("Next wave in %.1f seconds..." % time_between_waves)
		await get_tree().create_timer(time_between_waves).timeout
		
		wave_manager.current_wave += 1
		
		start_next_wave()

# Called when all enemies in a wave are defeated
func _on_all_enemies_defeated():
	if wave_manager.is_wave_active():
		wave_manager.complete_wave()

# Complete the current round and prepare for next
func complete_round():
	is_round_active = false
	
	print("\n=== ROUND %d COMPLETED! ===" % current_round)
	emit_signal("round_completed", current_round)
	
	emit_signal("preparing_next_round")
	print("Preparing next round...")
	# print("Next round in %.1f seconds..." % time_between_rounds)
	
	print("Waiting for player to enter the room to start...")

	if directional_arrow and terrain_root:
		# var tunnel = terrain_root.get_next_tunnel()
		directional_arrow.set_target_node(terrain_root)

	# hacky but wait
	while not is_player_inside_room(terrain_root):
		await get_tree().create_timer(0.1).timeout
	if directional_arrow:
		directional_arrow.clear_target()
	
	print("Player is inside room! Continuing...")
	room_manager.cleanup_old_rooms()
	# Reset wave counter
	wave_manager.current_wave = 1
	
	await get_tree().create_timer(time_between_rounds).timeout
	
	start_round()
	
func update_round_indicator(round_number: int) -> void:
	if round_indicator:
		round_indicator.text = "Round %d" % round_number
	else:
		push_warning("RoundIndicator not found")

func get_current_round() -> int:
	return current_round

func get_current_wave() -> int:
	return wave_manager.get_current_wave()

func get_total_waves() -> int:
	return waves_per_round

func get_wave_progress() -> String:
	return "Round %d - Wave %d/%d" % [current_round, wave_manager.get_current_wave(), waves_per_round]

func get_enemies_remaining() -> int:
	return enemy_spawner.get_active_enemy_count()

func is_player_inside_room(room: TerrainRoot) -> bool:
	# checks if the player is inside a given room
	var cfg = room.config
	var chunk_world = (cfg.chunk_size - 1) * cfg.tile_size
	var grid_chunks = cfg.arena_size * 2
	var room_world_size = chunk_world * grid_chunks
	var half_size = room_world_size * 0.5
	
	var player_pos = player.global_position
	var room_pos = room.global_position
	
	return (
		player_pos.x >= room_pos.x - half_size and
		player_pos.x <= room_pos.x + half_size and
		player_pos.z >= room_pos.z - half_size and
		player_pos.z <= room_pos.z + half_size
	)

func skip_to_boss_wave():
	# function designed to cleanely skip to the boss wave for testing/dev purposes
	if enemy_spawner == null or wave_manager == null:
		return
	
	print("=== SKIPPING TO BOSS WAVE ===")
	if current_round <= 0:
		current_round = 1 # make sure that the current round is not 0 so boss wave doesn't explode
	# stop current wave
	enemy_spawner.clear_all_enemies()
	wave_manager.fail_wave()
	# cleanely start the boss wave
	await wave_manager.start_wave(waves_per_round, current_round, true)
	
	return


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("check_in_room"):
		print("is player inside room? %s" % is_player_inside_room(terrain_root))
	if event.is_action_pressed("advance_room"):
		# kinda a hack to wait
		await get_tree().create_timer(1.0).timeout
		terrain_root = room_manager.get_current_room()
		
# End the game and clean up
func end_game():
	is_round_active = false
	wave_manager.fail_wave()
	enemy_spawner.clear_all_enemies()
	emit_signal("game_over")
	print("\n=== GAME OVER ===")
