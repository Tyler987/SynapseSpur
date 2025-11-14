# aidan hadley
# generates an array based on noise to build terrain from

extends Node
class_name TerrainGenerator

# TerrainGenerator.gd  — replace the generate_heightmap implementation with this
func generate_heightmap(chunk_x: int, chunk_z: int, cfg: TerrainConfig) -> PackedFloat32Array:
	var size := cfg.chunk_size + 1
	var out := PackedFloat32Array()
	out.resize(size * size)

	var noise := FastNoiseLite.new()
	# noise_type: use simplex/simplex_smooth/perlin, etc — see docs. TYPE_SIMPLEX_SMOOTH is a good starting point.
	noise.noise_type = FastNoiseLite.NoiseType.TYPE_SIMPLEX_SMOOTH
	noise.seed = cfg.noise_seed
	# frequency controls the scale (how "zoomed" the noise is). Typical values: 0.005..0.05
	noise.frequency = cfg.noise_scale
	noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	noise.fractal_octaves = cfg.octaves
	noise.fractal_lacunarity = cfg.lacunarity
	noise.fractal_gain = cfg.persistence

	# Sample
	for z in range(size):
		for x in range(size):
			# sample coordinates should be continuous across chunks:
			var sx = (chunk_x * size + x)
			var sz = (chunk_z * size + z)

			# Feed scaled coordinates into the noise generator. Use larger scales for smoother low-frequency terrain.
			var n = noise.get_noise_2d(sx, sz)
			# FastNoiseLite usually returns roughly in [-1, 1] (depending on options) — normalize to 0..1
			var normalized = (n * 0.5) + 0.5
			out[x + z * size] = normalized * cfg.height_scale

	return out
