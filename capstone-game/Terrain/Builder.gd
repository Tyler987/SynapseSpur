# aidan hadley
# builder that connect chunk array data into an actual mesh

extends Node
class_name Builder

func build_from_heightmap(heightmap: PackedFloat32Array, cfg: TerrainConfig) -> Dictionary:
	var mode := cfg.mode
	# rn only focus on lowpoly
	return _build_lowpoly(heightmap, cfg)
	
# robust lowpoly builder replacement for Builder.gd
func _build_lowpoly(hm: PackedFloat32Array, cfg: Resource) -> Dictionary:
	var size := int(cfg.chunk_size)
	# sanity check
	var expected_len := size * size
	if hm.size() != expected_len:
		push_error("Builder: heightmap length mismatch. expected %d but got %d (cfg.chunk_size=%d)" % [expected_len, hm.size(), cfg.chunk_size])
		# return an empty MeshInstance3D and no collision so caller doesn't crash
		var empty_mi = MeshInstance3D.new()
		return {"visual": empty_mi, "collision_body": null}
	var tile := float(cfg.tile_size)

	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idxs := PackedInt32Array()

	var vi := 0
	# We generate two triangles per cell (no shared verts -> flat shading)
	for z in range(size - 1):
		for x in range(size - 1):
			var h00 = hm[x + z * size]
			var h10 = hm[(x + 1) + z * size]
			var h01 = hm[x + (z + 1) * size]
			var h11 = hm[(x + 1) + (z + 1) * size]

			var v0 = Vector3(x * tile, h00, z * tile)
			var v1 = Vector3((x + 1) * tile, h10, z * tile)
			var v2 = Vector3(x * tile, h01, (z + 1) * tile)
			var v3 = Vector3((x + 1) * tile, h11, (z + 1) * tile)

			# triangle A: v0, v2, v1
			verts.append(v0); verts.append(v2); verts.append(v1)
			var nA = ((v2 - v0).cross(v1 - v0)).normalized()
			normals.append(nA); normals.append(nA); normals.append(nA)
			uvs.append(Vector2(0,0)); uvs.append(Vector2(0,1)); uvs.append(Vector2(1,0))
			idxs.append(vi); idxs.append(vi + 1); idxs.append(vi + 2)
			vi += 3

			# triangle B: v2, v3, v1
			verts.append(v2); verts.append(v3); verts.append(v1)
			var nB = ((v3 - v2).cross(v1 - v2)).normalized()
			normals.append(nB); normals.append(nB); normals.append(nB)
			uvs.append(Vector2(0,1)); uvs.append(Vector2(1,1)); uvs.append(Vector2(1,0))
			idxs.append(vi); idxs.append(vi + 1); idxs.append(vi + 2)
			vi += 3

	# debug: make sure we produced data
	#print("LOWPOLY builder debug: verts:", verts.size(), "normals:", normals.size(), "uvs:", uvs.size(), "indices:", idxs.size())
	if verts.size() == 0 or idxs.size() == 0:
		push_error("Builder: no geometry generated for chunk (size=%d). Check chunk_size and heightmap contents." % size)
		# return an empty MeshInstance3D so caller still gets a Node3D
		var empty_mi = MeshInstance3D.new()
		return {"visual": empty_mi, "collision_body": null}

	# prepare arrays structure for ArrayMesh
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = idxs

	var am := ArrayMesh.new()
	# add surface; wrap in a try/catch style guard
	# (no try/catch in GDScript — but we check after)
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)

	# verify surface count
	if am.get_surface_count() == 0:
		push_error("ArrayMesh.add_surface_from_arrays failed; surface_count == 0")
		var empty_mi2 = MeshInstance3D.new()
		return {"visual": empty_mi2, "collision_body": null}

	# build MeshInstance3D
	var mi := MeshInstance3D.new()
	mi.mesh = am

	# simple visible material (unlit) so you can see the mesh while debugging
	var mat := StandardMaterial3D.new()
	#mat.albedo_color = Color(0.648, 0.0, 0.511, 1.0)
	mat.albedo_texture = preload("res://MapResouces/low_poly_low_faces_a_1107191944_texture_0.jpg")
	# ensure material is visible even without complicated lighting
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat

	# after creating your ArrayMesh `am` and verifying am.get_surface_count() > 0:

	var shape: Shape3D = null

	# Preferred: create the trimesh shape directly (works on Mesh/ArrayMesh)
	if am.get_surface_count() > 0:
		# create_trimesh_shape must be called on the Mesh (ArrayMesh inherits Mesh)
		shape = am.create_trimesh_shape()

	# Fallback: if create_trimesh_shape() returned null, create a convex approximation
	if shape == null:
		push_warning("create_trimesh_shape() returned null — falling back to convex shape.")
		shape = am.create_convex_shape(true, true) # clean=true, simplify=true

	# Create the collision body
	var body = null
	if shape != null:
		shape.backface_collision = true
		body = StaticBody3D.new()
		
		# Set terrain to Layer 3
		body.collision_layer = 4  # Layer 3 (bit value: 2^2 = 4)
		body.collision_mask = 3   # Collide with Layer 1 (player) and Layer 2 (enemies) (1 + 2 = 3)
		
		var cs = CollisionShape3D.new()
		cs.shape = shape
		body.add_child(cs)
		
		# DEBUG: Print collision info
		#print("Created terrain collision - Layer: ", body.collision_layer, " Mask: ", body.collision_mask)
	else:
		push_error("Failed to create any collision shape from mesh.")

	return {"visual": mi, "collision_body": body}
