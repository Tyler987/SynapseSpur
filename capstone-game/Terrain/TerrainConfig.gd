# aidan hadley
# configuration values for terrain
extends Resource
class_name TerrainConfig

@export var tile_size: float = 1.0
@export var chunk_size: int = 10
@export var height_scale: float = 4
@export var arena_size: int = 10

# parameters for noise
@export var noise_seed: int = 0
@export var noise_scale :float = 0.05
@export var octaves: int = 4
# not sure if these are needed, just following instructions
@export var persistence: float = 0.5
@export var lacunarity: float = 2.0

# determine mode (debugging and testing)
@export var mode: String = "lowpoly"

# wall config
@export var fraction: float = 0.5
@export var wall_scale : float = 10
