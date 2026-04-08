class_name LevelController
extends Node2D

## Orchestrates level lifecycle: procedural map generation, visual rendering,
## neuron spawning, and action potential propagation along axons.

const NEURON_SCENE := preload("res://scenes/entities/neurons/NeuralNode.tscn")
const ACTION_POTENTIAL_SCENE := preload("res://scenes/entities/signals/ActionPotential.tscn")
const CELL_SIZE := 64.0

@onready var _axon_layer: Node2D = $AxonDrawLayer
@onready var _neuron_container: Node2D = $NeuronContainer
@onready var _signal_container: Node2D = $SignalContainer

var _generator := ProceduralGenerator.new()
var _map_data: Dictionary = {}
var spawned_neurons: Array[NeuralNode] = []


func _ready() -> void:
	add_child(_generator)
	_generate_level()


func _draw() -> void:
	if _map_data.is_empty():
		return
	var cells: Array = _map_data["cells"]
	var grid_size: Vector2i = _map_data["grid_size"]
	for x in range(grid_size.x):
		for y in range(grid_size.y):
			var cell_type: int = cells[x][y]
			var rect := Rect2(
				Vector2(x * CELL_SIZE, y * CELL_SIZE),
				Vector2(CELL_SIZE, CELL_SIZE)
			)
			match cell_type:
				ProceduralGenerator.CELL_GREY_MATTER:
					draw_rect(rect, Color(0.1, 0.18, 0.32, 0.85))
				ProceduralGenerator.CELL_OBSTACLE:
					draw_rect(rect, Color(0.04, 0.06, 0.1, 1.0))


func _generate_level() -> void:
	var stress := NeurotransmitterManager.get_stress_level()
	var plasticity := NeurotransmitterManager.get_plasticity_bonus()
	_map_data = _generator.generate_map(
		GameManager.current_stage, stress, plasticity
	)
	_apply_map_to_grid()
	_spawn_initial_neurons()
	queue_redraw()


func _apply_map_to_grid() -> void:
	var cells: Array = _map_data["cells"]
	var grid_size: Vector2i = _map_data["grid_size"]
	for x in range(grid_size.x):
		for y in range(grid_size.y):
			if cells[x][y] == ProceduralGenerator.CELL_OBSTACLE:
				GridManager.set_cell_solid(Vector2i(x, y), true)


func _spawn_initial_neurons() -> void:
	var spawn_list: Array = _map_data["neuron_spawns"]
	for grid_pos in spawn_list:
		_instantiate_neuron_at(grid_pos as Vector2i)


func _instantiate_neuron_at(grid_pos: Vector2i) -> NeuralNode:
	var world_pos := GridManager.grid_to_world(grid_pos)
	var neuron: NeuralNode = NEURON_SCENE.instantiate()
	neuron.position = world_pos
	_neuron_container.add_child(neuron)
	neuron.activated.connect(_on_neuron_activated)
	spawned_neurons.append(neuron)
	return neuron


func _on_neuron_activated(neuron: NeuralNode) -> void:
	for axon_node in neuron.connected_axons:
		if axon_node is AxonPath:
			var axon := axon_node as AxonPath
			if axon.source_node == neuron and not axon.is_degrading:
				_fire_action_potential(axon)


func _fire_action_potential(axon: AxonPath) -> void:
	if axon.points.is_empty() or not is_instance_valid(axon.target_node):
		return
	var ap: ActionPotential = ACTION_POTENTIAL_SCENE.instantiate()
	_signal_container.add_child(ap)
	ap.initialize(axon.points, axon.target_node)


# --- Public API for InputHandler ---

func add_neuron(world_pos: Vector2) -> NeuralNode:
	var grid_pos := GridManager.world_to_grid(world_pos)
	if not GridManager.is_valid_cell(grid_pos):
		return null
	# Prevent stacking neurons on same cell
	for n in spawned_neurons:
		if is_instance_valid(n) and GridManager.world_to_grid(n.global_position) == grid_pos:
			return null
	return _instantiate_neuron_at(grid_pos)


func get_neuron_at_world_pos(world_pos: Vector2, radius: float = 40.0) -> NeuralNode:
	for neuron in spawned_neurons:
		if is_instance_valid(neuron) and neuron.global_position.distance_to(world_pos) < radius:
			return neuron
	return null


func get_axon_layer() -> Node2D:
	return _axon_layer


func get_signal_container() -> Node2D:
	return _signal_container
