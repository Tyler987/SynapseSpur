# aidan hadley
# generates an array based on noise to build terrain from
extends Node
class_name TerrainGenerator
func generate_heightmap(chunk_x: int, chunk_z: int, cfg: TerrainConfig, edge: Array = []) -> Dictionary:
	'''
	north = positive x
	west = positive z
	
	edge can be ["n","e","s","w","ne","se","sw","nw"]
	
	note: Dictionary contains the terrain as a PackedFloat32Array, and the walls as dicts, and finall a "walls" one for quicker access
	this is called in TerrainRoot!
	'''
	var size := int(cfg.chunk_size)
	var out := PackedFloat32Array()
	out.resize(size * size)
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.NoiseType.TYPE_SIMPLEX_SMOOTH
	noise.seed = int(cfg.noise_seed)
	noise.frequency = float(cfg.noise_scale)
	noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	noise.fractal_octaves = int(cfg.octaves)
	noise.fractal_lacunarity = float(cfg.lacunarity)
	noise.fractal_gain = float(cfg.persistence)
	
	# dict for wall detection
	var result := {}
	result["north"] = {}
	result["south"] = {}
	result["east"] = {}
	result["west"] = {}
	# bonus for speed
	result["walls"] = {}
	
	
	var stride := size - 1	# proper sizing to get accurate coords
	var tile_world := float(cfg.tile_size)
	var height_mul := float(cfg.height_scale)
	for z in range(size):
		for x in range(size):
			# global coords
			var gx_i := (chunk_x * stride) + x
			var gz_i := (chunk_z * stride) + z
			# world coords
			var sx := float(gx_i) * tile_world
			var sz := float(gz_i) * tile_world
			# get noise
			var n := noise.get_noise_2d(sx, sz)
			var normalized := (n * 0.5) + 0.5
			#if edge == []:
			var idx = x + z * size
			out[idx] = normalized * height_mul
			var wall_scale := float(cfg.wall_scale)
			var fraction := float(cfg.fraction)
			# create natural walls
			if 'n' in edge and float(z)/float(size) > fraction:
				out[idx] += wall_scale * (z - int(fraction*size)) # at z, start at 0 and increase there
				result["north"][idx] = true
				result["walls"][idx] = true
			if 'e' in edge and float(x)/float(size) < fraction:
				out[idx] += -wall_scale * (x - int(fraction*size))
				result["east"][idx] = true
				result["walls"][idx] = true
			if 's' in edge and float(z)/float(size) < fraction:
				out[idx] += -wall_scale * (z - int(fraction*size))
				result["south"][idx] = true
				result["walls"][idx] = true
			if 'w' in edge and float(x)/float(size) > fraction:
				out[idx] += wall_scale * (x - int(fraction*size))
				result["west"][idx] = true
				result["walls"][idx] = true
			# debug test
			#if x == size - 1:
				#out[x + z * size] = normalized * 1000
	result["terrain"] = out
	return result
