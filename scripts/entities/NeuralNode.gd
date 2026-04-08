class_name NeuralNode
extends Node2D

## Base class for all neuron hub nodes.
## Manages activation state, charge accumulation, and signal firing.

signal activated(node: NeuralNode)
signal charge_changed(new_charge: float)

enum NodeType { SENSORY, MOTOR, INTERNEURON }

@export var node_type: NodeType = NodeType.INTERNEURON
@export var activation_threshold: float = 1.0
@export var charge_decay_rate: float = 0.1
@export var max_connections: int = 6

var current_charge: float = 0.0
var is_activated: bool = false
var grid_position: Vector2i = Vector2i.ZERO
var connected_axons: Array[Node] = []


func _ready() -> void:
	grid_position = GridManager.world_to_grid(global_position)


func _process(delta: float) -> void:
	if current_charge > 0.0 and not is_activated:
		current_charge = maxf(current_charge - charge_decay_rate * delta, 0.0)
		charge_changed.emit(current_charge)


func receive_charge(amount: float) -> void:
	current_charge = minf(current_charge + amount, activation_threshold * 1.5)
	charge_changed.emit(current_charge)
	if current_charge >= activation_threshold and not is_activated:
		_fire()


func _fire() -> void:
	is_activated = true
	activated.emit(self)
	# Reset after a brief refractory period
	await get_tree().create_timer(0.2).timeout
	is_activated = false
	current_charge = 0.0
	charge_changed.emit(current_charge)


func can_accept_connection() -> bool:
	return connected_axons.size() < max_connections


func add_connection(axon: Node) -> void:
	if can_accept_connection():
		connected_axons.append(axon)


func remove_connection(axon: Node) -> void:
	connected_axons.erase(axon)
