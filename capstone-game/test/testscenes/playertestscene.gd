class_name PlayerTestScene
extends Node

@export var player_path: NodePath
@export var terrain_path: NodePath

@onready var player: CharacterBody3D = get_node(player_path)
@onready var terrain: TerrainRoot = get_node(terrain_path)
