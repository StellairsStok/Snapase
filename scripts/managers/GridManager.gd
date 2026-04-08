class_name GridManagerClass
extends Node

## Manages the AStarGrid2D pathfinding grid.
## Provides API for requesting paths and updating grid weights
## when the player connects or prunes synapses.

signal grid_updated
signal path_requested(start: Vector2i, end: Vector2i)

const DEFAULT_CELL_SIZE := Vector2(64, 64)
const DEFAULT_GRID_SIZE := Vector2i(30, 17)  # ~1920x1088 at 64px cells

var _astar := AStarGrid2D.new()
var _grid_size := DEFAULT_GRID_SIZE
var _cell_size := DEFAULT_CELL_SIZE


func _ready() -> void:
	_initialize_grid(_grid_size, _cell_size)


func _initialize_grid(grid_size: Vector2i, cell_size: Vector2) -> void:
	_astar.region = Rect2i(Vector2i.ZERO, grid_size)
	_astar.cell_size = cell_size
	_astar.offset = cell_size * 0.5
	_astar.default_compute_heuristic = AStarGrid2D.HEURISTIC_EUCLIDEAN
	_astar.default_estimate_heuristic = AStarGrid2D.HEURISTIC_EUCLIDEAN
	_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_AT_LEAST_ONE_WALKABLE
	_astar.update()
	grid_updated.emit()


func request_path(start_pos: Vector2, end_pos: Vector2) -> PackedVector2Array:
	var start_id := _pos_to_grid(start_pos)
	var end_id := _pos_to_grid(end_pos)
	if not _astar.is_in_boundsv(start_id) or not _astar.is_in_boundsv(end_id):
		return PackedVector2Array()
	if _astar.is_point_solid(start_id) or _astar.is_point_solid(end_id):
		return PackedVector2Array()
	return _astar.get_point_path(start_id, end_id)


func set_cell_solid(grid_pos: Vector2i, solid: bool = true) -> void:
	if _astar.is_in_boundsv(grid_pos):
		_astar.set_point_solid(grid_pos, solid)


func set_cell_weight(grid_pos: Vector2i, weight: float) -> void:
	if _astar.is_in_boundsv(grid_pos):
		_astar.set_point_weight_scale(grid_pos, weight)


func update_synapse_weight(grid_pos: Vector2i, is_myelinated: bool) -> void:
	var weight := 0.5 if is_myelinated else 1.0
	set_cell_weight(grid_pos, weight)


func world_to_grid(world_pos: Vector2) -> Vector2i:
	return _pos_to_grid(world_pos)


func grid_to_world(grid_pos: Vector2i) -> Vector2:
	return _astar.get_point_position(grid_pos)


func is_valid_cell(grid_pos: Vector2i) -> bool:
	return _astar.is_in_boundsv(grid_pos) and not _astar.is_point_solid(grid_pos)


func resize_grid(new_size: Vector2i) -> void:
	_grid_size = new_size
	_initialize_grid(_grid_size, _cell_size)


func _pos_to_grid(world_pos: Vector2) -> Vector2i:
	return Vector2i(
		floori(world_pos.x / _cell_size.x),
		floori(world_pos.y / _cell_size.y)
	)
