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

var left_lower_profile := PackedVector3Array()
var left_upper_profile := PackedVector3Array()
var right_lower_profile := PackedVector3Array()
var right_upper_profile := PackedVector3Array()

func _ready() -> void:
	_build()

func set_boundary_profiles(
	left_lower: PackedVector3Array,
	left_upper: PackedVector3Array,
	right_lower: PackedVector3Array,
	right_upper: PackedVector3Array
) -> void:
	## Receives the carved/non-carved opening boundary lines from TerrainRoot.
	left_lower_profile = left_lower
	left_upper_profile = left_upper
	right_lower_profile = right_lower
	right_upper_profile = right_upper
	if is_inside_tree():
		_build()

func set_tunnel_enabled(active: bool) -> void:
	## Enables visuals/collision without destroying the reused tunnel instance.
	left_mesh.visible = active and left_mesh.mesh != null
	right_mesh.visible = active and right_mesh.mesh != null
	top_mesh.visible = false
	bottom_mesh.visible = false
	left_col.disabled = not active or left_col.shape == null
	right_col.disabled = not active or right_col.shape == null
	top_col.disabled = true
	bottom_col.disabled = true

func _build() -> void:
	# ChatGPT Codex 5.4: build only the two tunnel side walls from the opening boundary
	# profiles, leaving floor/ceiling ownership with the terrain system.
	top_mesh.visible = false
	bottom_mesh.visible = false
	top_col.disabled = true
	bottom_col.disabled = true
	_build_side(left_mesh, left_col, left_lower_profile, left_upper_profile)
	_build_side(right_mesh, right_col, right_lower_profile, right_upper_profile)
	set_tunnel_enabled(visible)

func _build_side(
	mesh_node: MeshInstance3D,
	col_node: CollisionShape3D,
	lower_profile: PackedVector3Array,
	upper_profile: PackedVector3Array
) -> void:
	## Builds one side wall as a strip between the carved and uncarved profile lines.
	if lower_profile.size() < 2 or lower_profile.size() != upper_profile.size():
		mesh_node.mesh = null
		col_node.shape = null
		col_node.disabled = true
		return

	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idxs := PackedInt32Array()
	var vi := 0

	for i in range(lower_profile.size() - 1):
		var lower_a := lower_profile[i]
		var upper_a := upper_profile[i]
		var lower_b := lower_profile[i + 1]
		var upper_b := upper_profile[i + 1]
		vi = _append_quad(verts, normals, uvs, idxs, vi, lower_a, upper_a, lower_b, upper_b)

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = idxs

	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh_node.mesh = mesh
	mesh_node.position = Vector3.ZERO

	var mat := StandardMaterial3D.new()
	mat.albedo_texture = preload("res://MapResouces/low_poly_low_faces_a_1107191944_texture_0.jpg")
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh_node.material_override = mat

	var shape := mesh.create_trimesh_shape()
	if shape != null:
		shape.backface_collision = true
	col_node.shape = shape
	col_node.position = Vector3.ZERO
	col_node.disabled = shape == null

func _append_quad(
	verts: PackedVector3Array,
	normals: PackedVector3Array,
	uvs: PackedVector2Array,
	idxs: PackedInt32Array,
	vi: int,
	v0: Vector3,
	v1: Vector3,
	v2: Vector3,
	v3: Vector3
) -> int:
	## Adds two triangles for a quad with per-face normals, matching the terrain builder style.
	var tri_a := [v0, v1, v2]
	var normal_a := ((v1 - v0).cross(v2 - v0)).normalized()
	for v in tri_a:
		verts.append(v)
		normals.append(normal_a)
	uvs.append(Vector2(0, 0))
	uvs.append(Vector2(0, 1))
	uvs.append(Vector2(1, 0))
	idxs.append(vi)
	idxs.append(vi + 1)
	idxs.append(vi + 2)
	vi += 3

	var tri_b := [v1, v3, v2]
	var normal_b := ((v3 - v1).cross(v2 - v1)).normalized()
	for v in tri_b:
		verts.append(v)
		normals.append(normal_b)
	uvs.append(Vector2(0, 1))
	uvs.append(Vector2(1, 1))
	uvs.append(Vector2(1, 0))
	idxs.append(vi)
	idxs.append(vi + 1)
	idxs.append(vi + 2)
	return vi + 3
