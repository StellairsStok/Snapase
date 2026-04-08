class_name AxonPath
extends Line2D

## Controls axon connection behavior and visualization.
## Represents a synaptic pathway that costs ATP to maintain.

signal degradation_started(axon: AxonPath)
signal axon_pruned(axon: AxonPath)

@export var transmission_cost: float = 0.5  # ATP per second
@export var is_myelinated: bool = false
@export var base_degradation_time: float = 30.0  # seconds before pruning completes

var source_node: NeuralNode = null
var target_node: NeuralNode = null
var degradation_timer: float = 0.0
var is_degrading: bool = false
var _path_points: PackedVector2Array = PackedVector2Array()


func _ready() -> void:
	width = 5.0 if is_myelinated else 3.0
	default_color = Constants.MYELINATED_SILVER if is_myelinated else Constants.TEAL
	default_color.a = 0.9 if is_myelinated else 0.8
	# Register with GameManager for metabolic drain
	GameManager.register_axon(get_instance_id(), transmission_cost)
	_update_grid_weights()


func _process(delta: float) -> void:
	if is_degrading:
		degradation_timer -= delta
		if degradation_timer <= 0.0:
			_prune()
		else:
			modulate.a = degradation_timer / base_degradation_time


func build_path(from_node: NeuralNode, to_node: NeuralNode) -> bool:
	source_node = from_node
	target_node = to_node
	var world_path := GridManager.request_path(
		from_node.global_position, to_node.global_position
	)
	if world_path.is_empty():
		return false
	_path_points = world_path
	points = world_path
	from_node.add_connection(self)
	to_node.add_connection(self)
	return true


func start_degradation() -> void:
	is_degrading = true
	degradation_timer = base_degradation_time
	degradation_started.emit(self)


func reinforce() -> void:
	is_degrading = false
	degradation_timer = 0.0
	modulate.a = 1.0


func myelinate() -> void:
	is_myelinated = true
	width = 5.0
	default_color = Constants.MYELINATED_SILVER
	default_color.a = 0.9
	transmission_cost *= 0.5
	GameManager.register_axon(get_instance_id(), transmission_cost)
	_update_grid_weights()


func _prune() -> void:
	GameManager.unregister_axon(get_instance_id())
	if source_node:
		source_node.remove_connection(self)
	if target_node:
		target_node.remove_connection(self)
	axon_pruned.emit(self)
	queue_free()


func _update_grid_weights() -> void:
	for point in _path_points:
		var grid_pos := GridManager.world_to_grid(point)
		GridManager.update_synapse_weight(grid_pos, is_myelinated)


func _exit_tree() -> void:
	GameManager.unregister_axon(get_instance_id())
