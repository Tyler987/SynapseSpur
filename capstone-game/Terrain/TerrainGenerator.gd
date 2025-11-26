# aidan hadley
# generates an array based on noise to build terrain from

extends Node
class_name TerrainGenerator

# TerrainGenerator.gd  — replace the generate_heightmap implementation with this
#func generate_heightmap(chunk_x: int, chunk_z: int, cfg: TerrainConfig) -> PackedFloat32Array:
	#var size := cfg.chunk_size
	#var out := PackedFloat32Array()
	#out.resize(size * size)
#
	#var noise := FastNoiseLite.new()
	## noise_type: use simplex/simplex_smooth/perlin, etc — see docs. TYPE_SIMPLEX_SMOOTH is a good starting point.
	#noise.noise_type = FastNoiseLite.NoiseType.TYPE_SIMPLEX_SMOOTH
	#noise.seed = cfg.noise_seed
	## frequency controls the scale (how "zoomed" the noise is). Typical values: 0.005..0.05
	#noise.frequency = cfg.noise_scale
	#noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	#noise.fractal_octaves = cfg.octaves
	#noise.fractal_lacunarity = cfg.lacunarity
	#noise.fractal_gain = cfg.persistence
	#
	## set chunk size right
	#var cell_stride := cfg.chunk_size
	#var height_mul := cfg.height_scale
#
#
	#var tile_size := cfg.chunk_size
	## Sample
	#for z in range(size):
		#for x in range(size):
			## sample coordinates should be continuous across chunks:
			##var sx = float((chunk_x * cell_stride * x * cfg.tile_size))
			##var sz = float((chunk_z * cell_stride * z * cfg.tile_size))
			#var sx = ((chunk_x * tile_size) + x) + 1
			#var sz = ((chunk_z * tile_size) + z) + 1
			## Feed scaled coordinates into the noise generator. Use larger scales for smoother low-frequency terrain.
			#var n = noise.get_noise_2d(sx, sz)
			## FastNoiseLite usually returns roughly in [-1, 1] (depending on options) — normalize to 0..1
			#var normalized = (n * 0.5) + 0.5
			#print("DEBUG global vals: ",sx,", ",sz, ". Noise value: ", normalized * height_mul)
			#out[x + z * size] = normalized * height_mul
#
	##DEBUG
	#var sx1 = (chunk_x * tile_size) - 1
	#var sz1 = (chunk_z * tile_size) - 1
	#var debug_val = ((noise.get_noise_2d(sx1, sz1)* 0.5) + 0.5) * height_mul
	##print("DEBUG: bottom right: ", out[tile_size*tile_size], ", top left - 1: ", debug_val)
	##print("size of array: ", out.size())
	#print("GRID:\n", out)
	#
#
	#return out
func generate_heightmap(chunk_x: int, chunk_z: int, cfg: TerrainConfig) -> PackedFloat32Array:
	var size := int(cfg.chunk_size)                    # verts per side (e.g. 11)
	var out := PackedFloat32Array()
	out.resize(size * size)

	# Noise setup (same seed so different chunks are consistent)
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.NoiseType.TYPE_SIMPLEX_SMOOTH
	noise.seed = int(cfg.noise_seed)
	noise.frequency = float(cfg.noise_scale)
	noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	noise.fractal_octaves = int(cfg.octaves)
	noise.fractal_lacunarity = float(cfg.lacunarity)
	noise.fractal_gain = float(cfg.persistence)

	# correct stride and tile usage
	var stride := size - 1                      # IMPORTANT: adjacent chunks step by stride
	var tile_world := float(cfg.tile_size)      # physical spacing between samples (world units)
	var height_mul := float(cfg.height_scale)

	for z in range(size):
		for x in range(size):
			# global integer sample coordinates (shared between neighbours)
			var gx_i := (chunk_x * stride) + x
			var gz_i := (chunk_z * stride) + z

			# convert to world coords for noise (optional; frequency already scales)
			var sx := float(gx_i) * tile_world
			var sz := float(gz_i) * tile_world

			var n := noise.get_noise_2d(sx, sz)          # returns roughly -1..1
			var normalized := (n * 0.5) + 0.5            # now 0..1
			out[x + z * size] = normalized * height_mul

			# debug (prints integer global sample coords so you can confirm adjacency)
			#print_debug("DEBUG global vals: %d, %d. Noise value: %f" % [gx_i, gz_i, out[x + z * size]])

	# optional: small grid dump for debugging
	#print_debug("GRID:\n", out)
	return out
