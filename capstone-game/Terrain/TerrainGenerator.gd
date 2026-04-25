# aidan hadley
# generates an array based on noise to build terrain from
extends Node
class_name TerrainGenerator
func generate_heightmap(chunk_x: int, chunk_z: int, cfg: TerrainConfig, edge: Array = []) -> Dictionary:
	## Generates an array (or a set of arrays) for height values to turn into a mesh. Returns a dictionary of given heights and walls.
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
	# system to zero out for carving
	var zeroed := PackedFloat32Array()
	zeroed.resize(size * size)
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
	# obstacles
	result["obstacle"] = {}
	result["avoid"] = {}
	
	# texture
	var texture: Array[float] = []
	texture.resize(size * size)
	var tex_noise = FastNoiseLite.new()
	tex_noise.seed = cfg.noise_seed
	tex_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	tex_noise.frequency = 0.01
	
	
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
			zeroed[idx] = out[idx] # match heights
			var midpoint = cfg.height_scale / 2
			var wall_scale := float(cfg.wall_scale)
			var fraction := float(cfg.fraction)
			# create natural walls
			var wall_width: float = max(1.0, float(size - 1) * fraction) # width of the wall band (tiles)
			var max_idx := float(size - 1)
			if 'n' in edge and float(z) > max_idx - wall_width:
				var dist := max_idx - float(z)
				out[idx] = _wall_height(out[idx], dist, wall_width, wall_scale, n)
				zeroed[idx] = _wall_height(zeroed[idx], dist, wall_width, midpoint, n)
				result["north"][idx] = true
				result["walls"][idx] = true
			if 'e' in edge and float(x) < wall_width:
				var dist := float(x)
				out[idx] = _wall_height(out[idx], dist, wall_width, wall_scale, n)
				zeroed[idx] = _wall_height(zeroed[idx], dist, wall_width, midpoint, n)
				result["east"][idx] = true
				result["walls"][idx] = true
			if 's' in edge and float(z) < wall_width:
				var dist := float(z)
				out[idx] = _wall_height(out[idx], dist, wall_width, wall_scale, n)
				zeroed[idx] = _wall_height(zeroed[idx], dist, wall_width, midpoint, n)
				result["south"][idx] = true
				result["walls"][idx] = true
			if 'w' in edge and float(x) > max_idx - wall_width:
				var dist := max_idx - float(x)
				out[idx] = _wall_height(out[idx], dist, wall_width, wall_scale, n)
				zeroed[idx] = _wall_height(zeroed[idx], dist, wall_width, midpoint, n)
				result["west"][idx] = true
				result["walls"][idx] = true
			
			# random generator for placing a plant here
			var rarity = cfg.obstacle_rarity
			if ((randi() % rarity) == 1):
				var random = randf()
				var total = 0.0
				var obstacle: PackedScene
				var avoid = false
				for i in len(cfg.obstacle_weights):
					var total_old = total
					total += cfg.obstacle_weights[i]
					if total_old <= random and random <= total:
						obstacle = cfg.obstacles[i]
						avoid = cfg.avoid[i]
					
				# print(obstacle.resource_path)
				result["obstacle"][idx] = (obstacle)
				result["avoid"][idx] = avoid
			
			# texture collector
			texture[idx] = (tex_noise.get_noise_2d(sx, sz) + 1) / 2
				
	result["texture"] = texture		
	result["terrain"] = out
	result["zeroed"] = zeroed
	return result

func _wall_height(base_height: float, dist_from_edge: float, wall_width: float, wall_top: float, noise: float) -> float:
	## Helper function to determine wall height to set to a certain boundery
	# Note: Math assisted by ChatGPT Codex 5.3
	# dist_from_edge = 0 at boundary; wall fades inward
	var t: float = 1.0 - clamp(dist_from_edge / wall_width, 0.0, 1.0)
	var bump = noise * (1.0 - t) * (wall_top * 0.25)
	return (base_height + (wall_top - base_height) * t) + bump
	
