# aidan hadley
# builder that connect chunk array data into an actual mesh

extends Node
class_name Builder

class MeshBones:
	## Base set of information for meshes, including a counter
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idxs := PackedInt32Array()
	var vi = 0
	var name
	
	func _init(namer: String) -> void:
		name = namer

func build_from_heightmap(hm: Dictionary, cfg: TerrainConfig, height_key: String = "terrain", wall_only: bool = false) -> Dictionary:
	## Entrypoint to build a physical and visual terrain based on heightmap (note: only supports lowpoly)
	## Returns dictionary of visual and collision bodies
	#var mode := cfg.mode
	# rn only focus on lowpoly
	return _build_lowpoly(hm, cfg, height_key, wall_only)

func _which_walls(xs: Array, hm: Dictionary) -> Array:
	## Helper function to determine if this chunk has any walls, and returns an array of which
	var result = []
	# we need any of the 4 xs to be in the wall to continue
	for x in xs:
		if hm["walls"].has(x):
			break
	# all 4 are in the walls... but which wall?
	var nesw = [0,0,0,0]
	for x in xs:
		if hm["north"].has(x):
			nesw[0] += 1
		if hm["east"].has(x):
			nesw[1] += 1
		if hm["south"].has(x):
			nesw[2] += 1
		if hm["west"].has(x):
			nesw[3] += 1
	# if any has value 4, it is valid
	# inefficient now who gaf
	if nesw[0] > 0: result.append("north")
	if nesw[1] > 0: result.append("east")
	if nesw[2] > 0: result.append("south")
	if nesw[3] > 0: result.append("west")
	
	return result
	

# robust lowpoly builder replacement for Builder.gd
func _build_lowpoly(heightmap: Dictionary, cfg: TerrainConfig, height_key: String = "terrain", wall_only: bool = false) -> Dictionary:
	# Stip 1 of lopoly builder. Generates low-poly mesh verticies before sending it to part 2. Returns a dictionary of visual and collision meshes
	var hm = heightmap[height_key]
	var size := int(cfg.chunk_size)
	# sanity check
	var expected_len := size * size
	if hm.size() != expected_len:
		push_error("Builder: heightmap length mismatch. expected %d but got %d (cfg.chunk_size=%d)" % [expected_len, hm.size(), cfg.chunk_size])
		# return an empty MeshInstance3D and no collision so caller doesn't crash
		var empty_mi = MeshInstance3D.new()
		return {"visual": empty_mi, "collision_body": null}
	var tile := float(cfg.tile_size)

	# we need to make one for each side, via a class?
	#var verts := PackedVector3Array()
	#var normals := PackedVector3Array()
	#var uvs := PackedVector2Array()
	#var idxs := PackedInt32Array()
	var terrain := MeshBones.new("terrain")
	var northt := MeshBones.new("north")
	var eastt := MeshBones.new("east")
	var southt := MeshBones.new("south")
	var westt := MeshBones.new("west")
	
	# terrain
	var tex_layers := cfg.textures.size()
	var layers: Array[MeshBones] = []
	for i in range (tex_layers):
		layers.append(MeshBones.new("terrain_%d" % i))
	


	var vi := 0
	# We generate two triangles per cell (no shared verts -> flat shading)
	for z in range(size - 1):
		for x in range(size - 1):
			var x00 = x + z * size
			var x10 = (x + 1) + z * size
			var x01 = x + (z + 1) * size
			var x11 = (x + 1) + (z + 1) * size
			var xs = [x00, x10, x01, x11]
			var h00 = hm[x00]
			var h10 = hm[x10]
			var h01 = hm[x01]
			var h11 = hm[x11]

			var v0 = Vector3(x * tile, h00, z * tile)
			var v1 = Vector3((x + 1) * tile, h10, z * tile)
			var v2 = Vector3(x * tile, h01, (z + 1) * tile)
			var v3 = Vector3((x + 1) * tile, h11, (z + 1) * tile)
			var walls = _which_walls(xs, heightmap)
			#wall checking for efficiency
			if wall_only and walls == []:
				continue
			# if walls == []:
			if not wall_only and walls == []:
				# not as stupid
				# _vertex_append(terrain, v0, v1, v2, v3)
				
				var tex = heightmap["texture"]
				# averagenoise value for quad, 0,1
				var t: float = (tex[x00] + tex[x10] + tex[x01] + tex[x11]) * 0.25 #what is this?
				# var idx: float = clamp(int(floor(t * float(tex_layers))), 0, tex_layers - 1)
				var idx: int = _pick_weighted_index(t, cfg.texture_weights)
				_vertex_append(layers[idx], v0, v1, v2, v3)
				
			# is this stupid and a lot of 
			if walls.has("north"):
				_vertex_append(northt, v0, v1, v2, v3)
			if walls.has("east"):
				_vertex_append(eastt, v0, v1, v2, v3)
			if walls.has("south"):
				_vertex_append(southt, v0, v1, v2, v3)
			if walls.has("west"):
				_vertex_append(westt, v0, v1, v2, v3)
	var terrains = [northt, eastt, southt, westt]
	var result = {}
	# walls
	for t in terrains:
		if t.verts.is_empty():
			continue
		result[t.name] = _build_lowpoly_2(t, size)
	# terrains
	for i in range(layers.size()):
		var t = layers[i]
		if t.verts.is_empty():
			continue
		var out = _build_lowpoly_2(t, size)
		# assign teture
		if cfg.textures.size() > i and out.has("visual") and out.visual:
			var mi := out.visual as MeshInstance3D
			var mat := StandardMaterial3D.new()
			mat.albedo_texture = cfg.textures[i]
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			mi.material_override = mat
		result[t.name] = out
	
	return result

func _vertex_append(terrain: MeshBones, v0, v1, v2, v3) -> int:
	## Helper function to add vertex logic to a given MeshBones. Returns vi (unused)
	# i love reusing stuff!!!
	# triangle A: v0, v2, v1
	terrain.verts.append(v0); terrain.verts.append(v2); terrain.verts.append(v1)
	var nA = ((v2 - v0).cross(v1 - v0)).normalized()
	terrain.normals.append(nA); terrain.normals.append(nA); terrain.normals.append(nA)
	terrain.uvs.append(Vector2(0,0)); terrain.uvs.append(Vector2(0,1)); terrain.uvs.append(Vector2(1,0))
	terrain.idxs.append(terrain.vi); terrain.idxs.append(terrain.vi + 1); terrain.idxs.append(terrain.vi + 2)
	terrain.vi += 3

	# triangle B: v2, v3, v1
	terrain.verts.append(v2); terrain.verts.append(v3); terrain.verts.append(v1)
	var nB = ((v3 - v2).cross(v1 - v2)).normalized()
	terrain.normals.append(nB); terrain.normals.append(nB); terrain.normals.append(nB)
	terrain.uvs.append(Vector2(0,1)); terrain.uvs.append(Vector2(1,1)); terrain.uvs.append(Vector2(1,0))
	terrain.idxs.append(terrain.vi); terrain.idxs.append(terrain.vi + 1); terrain.idxs.append(terrain.vi + 2)

	terrain.vi += 3
	
	return terrain.vi

func _build_lowpoly_2(terrain: MeshBones, size) -> Dictionary:
	## Part 2 of creating meshes, turns complete MeshBones object into visual and collision meshes. Returns said meshes.
	# this is a stupid and terrible hack but this makes this section of the code reusable
	var verts := terrain.verts
	var idxs := terrain.idxs
	var normals := terrain.normals
	var uvs := terrain.uvs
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

func _pick_weighted_index(t: float, weights: Array[float]) -> int:
	# print(t)
	## Helper function to properly get an index based on weights
	var total := 0.0
	for w in weights:
		total += w
	if total <= 0.0:
		return 0
	var acc := 0.0
	var target := t * total # scaled
	for i in range(weights.size()):
		acc += weights[i] # add weight to index and check
		if target <= acc:
			return i
	return weights.size() - 1 # maximum index
	
