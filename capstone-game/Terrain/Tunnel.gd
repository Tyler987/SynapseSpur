# aidan hadley 2026
extends Node3D
class_name Tunnel

@export var width_tiles: int
@export var height: float
@export var depth_tiles: int
@export var tile_size: float = 1.0
@export var thickness: float = 0.25

@onready var left_mesh: MeshInstance3D = $Left
@onready var right_mesh: MeshInstance3D = $Right
@onready var top_mesh: MeshInstance3D = $Top
@onready var bottom_mesh: MeshInstance3D = $Bottom

@onready var left_col: CollisionShape3D = $LeftBody/CollisionShape3D
@onready var right_col: CollisionShape3D = $RightBody/CollisionShape3D
@onready var top_col: CollisionShape3D = $TopBody/CollisionShape3D
@onready var bottom_col: CollisionShape3D = $BottomBody/CollisionShape3D

func _ready() -> void:
	_build()

func _build() -> void:
	# Positions and resizes the 4 boxes in the Tunnel to match the 1 chink gap.
	var w = width_tiles * tile_size
	var d = depth_tiles * tile_size
	var h = height
	var t = thickness
	# this math made by chatGPT
	_set_box(left_mesh, left_col, Vector3(t, h, d), Vector3(-w * 0.5 - t * 0.5, h * 0.5, 0))
	_set_box(right_mesh, right_col, Vector3(t, h, d), Vector3(w * 0.5 + t * 0.5, h * 0.5, 0))
	_set_box(top_mesh, top_col, Vector3(w + t * 2.0, t, d), Vector3(0, h + t * 0.5, 0))
	_set_box(bottom_mesh, bottom_col, Vector3(w + t * 2.0, t, d), Vector3(0, t * 0.5, 0))	
   
func _set_box(mesh_node: MeshInstance3D, col_node: CollisionShape3D, size: Vector3, pos: Vector3) -> void:
	# Actually makes the box (visual and collision) and places it in the world
	var box = BoxMesh.new()
	box.size = size
	mesh_node.mesh = box
	mesh_node.position = pos
	
	var shape = BoxShape3D.new()
	shape.size = size
	col_node.shape = shape
	col_node.position = pos