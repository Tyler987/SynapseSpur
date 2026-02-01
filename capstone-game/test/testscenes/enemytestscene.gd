class_name EnemyTestScene
extends Node

@export var player_path: NodePath
@export var terrain_path: NodePath
@export var enemy_spawner_path: NodePath
@export var wave_manager_path: NodePath

@onready var player: CharacterBody3D = get_node(player_path)
@onready var terrain: TerrainRoot = get_node(terrain_path)
@onready var enemy_spawner = get_node(enemy_spawner_path)
@onready var wave_manager = get_node(wave_manager_path)
