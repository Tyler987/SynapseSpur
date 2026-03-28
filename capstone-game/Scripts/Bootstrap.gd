# aidan hadley 2026
# bootstrap system to both show a countdown and to start the actual game
# note: initial code is reused from Countdown.gd
extends Control

const GAME_SCENE := "res://Map1/World1.tscn"
const READY_TIMEOUT := 12.0
const COUNTDOWN := 1

@onready var label: Label = %CountdownLabel
@onready var timer: Timer = %TickTimer
@onready var background: ColorRect = %Background
@onready var world: Node3D = %WorldContainer


var count: int = COUNTDOWN
var world_instance: Node = null
var enemy_spawner: Node = null
var wave_manager: Node = null
var player_ref: CharacterBody3D = null #?

# current status of loading system
var loading_requested: bool = false
var world_loaded: bool = false
var world_ready: bool = false
var countdown_done: bool = false
var gameplay_paused: bool = false
var spawner_ready: bool = false
var initial_wave_finished: bool = false

var boot_started_at_sec: float = 0.0

func _cache_world_nodes() -> void:
	if world_instance == null:
		return
	enemy_spawner = world_instance.get_node_or_null("EnemySpawner")
	wave_manager = world_instance.get_node_or_null("WaveManager")

func _ready() -> void:
	# global timer
	process_mode = Node.PROCESS_MODE_ALWAYS
	timer.process_mode = Node.PROCESS_MODE_ALWAYS
	
	# start time
	boot_started_at_sec = Time.get_ticks_msec() / 1000.0
	
	# start visual countdown
	_update_label()
	timer.timeout.connect(_on_timer_timeout)
	timer.start()
	
	# start background
	_request_world_load()

func _process(delta: float) -> void:
	_poll_world_load() # check the loading process
	if world_loaded and not world_ready:
		_check_world_ready()
	
	if world_ready and not countdown_done and not gameplay_paused:
		# _pause_gameplay()
		pass
	
	if world_ready and countdown_done:
		_release_to_gameplay()
	
	if not world_ready:
		var elapsed := (Time.get_ticks_msec() / 1000.0) - boot_started_at_sec
		if elapsed >= READY_TIMEOUT:
			push_warning("Bootstrap timeout: forcing world ready")
			world_ready = true

func _request_world_load() -> void:
	# load in a world
	if loading_requested:
		return # no double loads
	loading_requested = true
	var err := ResourceLoader.load_threaded_request(GAME_SCENE)
	if err != OK:
		push_error("unable to load for %s (err=%d)" % [GAME_SCENE, err])

func _poll_world_load() -> void:
	# check the current status of the world, load the world when we get it
	if not loading_requested or world_loaded:
		return
	
	var progress = []
	var status := ResourceLoader.load_threaded_get_status(GAME_SCENE, progress)
	
	if status == ResourceLoader.THREAD_LOAD_LOADED:
		# got it, add it as a child!!
		var packed := ResourceLoader.load_threaded_get(GAME_SCENE) as PackedScene
		if packed == null:
			push_error("Threaded load returned non-PackedScene for %s" % GAME_SCENE)
			return
		
		world_instance = packed.instantiate()
		world.add_child(world_instance)
		# get info
		_cache_world_nodes()
		world_loaded = true
	
	elif status == ResourceLoader.THREAD_LOAD_FAILED:
		push_error("Thread load failed for %s" % GAME_SCENE)

func _check_world_ready() -> void:
	# check if it's ready to continue

	# # get the player
	# if player_ref == null and world_instance != null:
	# 	player_ref = world_instance.get_node_or_null("MageCharacter") as CharacterBody3D
	
	
	# # fallback: first node in player group
	# if player_ref == null:
	# 	player_ref = get_tree().get_first_node_in_group("player") as CharacterBody3D
	
	# # we have the player, is the player on the ground?
	# if player_ref != null and player_ref.is_on_floor():
	# 	world_ready = true
	
	# ensure that we have the sparners and such
	if enemy_spawner == null or wave_manager == null:
		return
	
	# is spawner ready?
	spawner_ready = bool(enemy_spawner.get("is_ready"))
	if not spawner_ready:
		return
	
	#awesome. has the wave finished?
	var total_to_spawn = 0
	var spawned = 0
	var wave_active = false
	
	if wave_manager.has_method("get_total_enemies_to_spawn"):
		total_to_spawn = int(wave_manager.get_total_enemies_to_spawn())
	if wave_manager.has_method("get_enemies_spawned"):
		spawned = int(wave_manager.get_enemies_spawned())
	if wave_manager.has_method("is_wave_active"):
		wave_active = int(wave_manager.is_wave_active())
		
	
	initial_wave_finished = (total_to_spawn > 0 and spawned >= total_to_spawn)
	if not initial_wave_finished:
		return
	
	# clear for go
	world_ready = true
	

func _pause_gameplay() -> void:
	# used to pause the game until the countdown ends
	if gameplay_paused:
		return
	
	get_tree().paused = true #! ENTIRE TREE IS PAUSED. should be fine... right?
	gameplay_paused = true

func _release_to_gameplay() -> void:
	# unpause everything to start the game
	if not visible:
		return #?
	
	if gameplay_paused:
		get_tree().paused = false
		gameplay_paused = false
	
	# remove countdown
	background.hide()
	label.hide()
	hide()


func _on_timer_timeout() -> void:
	count -= 1

	if count > 0:
		_update_label()
	elif count == 0:
		label.text = "GO!"
	else:
		# After GO, stop timer and change to game scene
		timer.stop()
		countdown_done = true
		# if ResourceLoader.exists(GAME_SCENE):
		# 	get_tree().change_scene_to_file(GAME_SCENE)
		# else:
		# 	push_warning("Game scene not found at: %s" % GAME_SCENE)


func _update_label() -> void:
	label.text = str(count)
