extends GutTest

# create customicable 1 chunk config
func _cfg(size:int) -> TerrainConfig:
	var cfg := TerrainConfig.new()
	cfg.mode = "lowpoly"
	cfg.chunk_size = size
	cfg.tile_size = 1.0
	return cfg
	
func test_lowpoly_builder_counts():
	var size := 4
	var cfg := _cfg(size)
	
	# control heightmap
	var hm := PackedFloat32Array()
	hm.resize(size * size)
	for i in range(hm.size()):
		hm[i] = 0.0
		
	var b := Builder.new()
	var out := b.build_from_heightmap(hm, cfg)
	
	assert_true(out.has("visual")) # ensure it's built right
	
	var mi := out.visual as MeshInstance3D
	assert_not_null(mi)
	assert_not_null(mi.mesh)
	
	var mesh := mi.mesh as ArrayMesh
	assert_not_null(mesh)
	assert_gt(mesh.get_surface_count(), 0) # since it's flat
	
	var arrays := mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	
	var expected_tri := 2 * (size - 1) * (size - 1)
	var expected_verts := expected_tri * 3
	
	assert_eq(verts.size(), expected_verts, "vertex count should match 2 tries per cell, no shared verts")
