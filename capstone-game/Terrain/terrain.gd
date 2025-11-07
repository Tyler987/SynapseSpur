# aidan hadley
# initial code taken from research
extends Node3D

@export var grid_size_x: int = 20
@export var grid_size_z: int = 20
@export var tile_spacing: float = 5.0
@export var min_height: float = 0
@export var max_height: float = 1
@export var seed: int = 0

var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.seed = randi() if seed == 0 else seed
	# create a parent for cleanliness
	var tiles_root = Node3D.new()
	tiles_root.name = "TilesRoot"
	add_child(tiles_root)

	for zi in range(grid_size_z):
		for xi in range(grid_size_x):
			var h = rng.randf_range(min_height, max_height)
			# create visual mesh
			var mesh_inst = MeshInstance3D.new()
			var bm = BoxMesh.new()
			bm.size = Vector3(tile_spacing, max(0.1, h), tile_spacing)
			mesh_inst.mesh = bm
			# position: center the tile on grid cell; lift by half height so top is at y = h/2
			var x = (xi - grid_size_x / 2.0) * tile_spacing
			var z = (zi - grid_size_z / 2.0) * tile_spacing
			mesh_inst.transform.origin = Vector3(x, h * 0.5, z)
			# give a simple material color based on height
			var mat = StandardMaterial3D.new()
			mat.albedo_color = Color(0.2 + float(h)/float(max_height+1)*0.6, 0.6, 0.2)
			mesh_inst.material_override = mat
			tiles_root.add_child(mesh_inst)

			# static collider
			var staticb = StaticBody3D.new()
			staticb.transform.origin = mesh_inst.transform.origin
			var cs = CollisionShape3D.new()
			var boxshape = BoxShape3D.new()
			boxshape.size = bm.size
			cs.shape = boxshape
			staticb.add_child(cs)
			tiles_root.add_child(staticb)
